-- 新規の専用プロジェクトで実行。下の UUID を Authentication > Users の本人の UID に置換。
begin;
create schema if not exists manor_private;
revoke all on schema manor_private from public, anon;
grant usage on schema manor_private to authenticated;
create or replace function manor_private.owner_id() returns uuid language sql immutable
set search_path='' as $$ select '00000000-0000-0000-0000-000000000000'::uuid $$;
do $$ begin
 if not exists(select 1 from auth.users where id=manor_private.owner_id()) then
  raise exception '先に本人の Auth ユーザーを追加し、SQL の UUID を書き換えてください';
 end if;
end $$;
create or replace function manor_private.valid_team(m jsonb) returns boolean
language plpgsql immutable set search_path='' as $$
declare slot jsonb; t jsonb;
begin
 if jsonb_typeof(m) <> 'array' or jsonb_array_length(m)<>4 then return false; end if;
 for slot in select value from jsonb_array_elements(m) loop
   t:=slot->'traits';
   if coalesce(slot->>'character','') !~ '^[a-zA-Z0-9_-]{1,64}$'
      or jsonb_typeof(t) is distinct from 'array' or jsonb_array_length(t)>2
      or (t->>0=t->>1) is true
      or not (t <@ '["t1","t2","t3","t4",null]'::jsonb)
   then return false; end if;
 end loop;
 return true;
end $$;
create table if not exists public.manor_shots(
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null default auth.uid() references auth.users(id),
 character_id text not null, map_id text not null,
 path text not null unique check (path=owner_id::text||'/shots/'||id::text),
 memo text not null default '' check (length(memo)<=4000),
 favorite boolean not null default false,
 created_at timestamptz not null default now()
);
create index if not exists manor_lookup on public.manor_shots(owner_id,character_id,map_id,favorite desc,created_at desc,id);
create table if not exists public.manor_teams(
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null default auth.uid() references auth.users(id),
 title text not null check (length(trim(title)) between 1 and 80),
 members jsonb not null check (manor_private.valid_team(members)),
 memo text not null default '' check (length(memo)<=4000),
 created_at timestamptz not null default now()
);
create table if not exists public.manor_icons(
 id text primary key check (id ~ '^[a-zA-Z0-9_-]{1,64}$'),
 owner_id uuid not null default auth.uid() references auth.users(id),
 path text not null check(path=owner_id::text||'/icons/'||id),
 revision uuid not null default gen_random_uuid()
);
do $$
declare tab text;
begin
 foreach tab in array array['manor_shots','manor_teams','manor_icons'] loop
  execute format('alter table public.%I enable row level security',tab);
  execute format('revoke all on public.%I from public, anon, authenticated',tab);
  execute format('grant select,insert,update,delete on public.%I to authenticated',tab);
  execute format('drop policy if exists only_me on public.%I',tab);
  execute format('create policy only_me on public.%I for all to authenticated
    using (owner_id=(select auth.uid()) and owner_id=manor_private.owner_id())
    with check (owner_id=(select auth.uid()) and owner_id=manor_private.owner_id())',tab);
  if exists(select from pg_publication where pubname='supabase_realtime') and
     not exists(select from pg_publication_tables where pubname='supabase_realtime'
      and schemaname='public' and tablename=tab) then
   execute format('alter publication supabase_realtime add table public.%I',tab);
  end if;
 end loop;
end $$;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
 values ('manor-private','manor-private',false,52428800,
 array['image/png','image/jpeg','image/webp','image/gif','image/heic','image/heif','image/avif'])
 on conflict (id) do update set public=false, file_size_limit=excluded.file_size_limit,
 allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists manor_files on storage.objects;
create policy manor_files on storage.objects for all to authenticated
 using (bucket_id='manor-private' and (select auth.uid())=manor_private.owner_id()
   and split_part(name,'/',1)=(select auth.uid())::text)
 with check (bucket_id='manor-private' and (select auth.uid())=manor_private.owner_id()
   and split_part(name,'/',1)=(select auth.uid())::text);
commit;
