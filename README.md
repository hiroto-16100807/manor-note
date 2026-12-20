# manor-note

**荘園手帖** は第五人格の攻略画像と4人編成を管理する個人用の非公式PWAです。GitHub Pages用にビルドしたファイルをこのリポジトリに配置しています。

**「お試し」と表示される間は再読み込みで入力が消えます。** 保存・端末間同期には次の初期設定が必要です。

## GitHub Pages

Settings → Pages → Deploy from a branch で main の /(root) を選択して保存します。公開URLは Pages 画面に表示されます。

## 1. Supabase に自分のアカウントを1つだけ作る

1. [Supabase Dashboard](https://supabase.com/dashboard) の **New project** で専用プロジェクトを作ります。Free を選び、データベース用パスワードをパスワード管理アプリへ保存します。このパスワードをサイトのコードに書くことはありません。
2. **Authentication → Sign In / Providers** でメール認証を有効にし、**Allow new users to sign up** と匿名ログインをオフにします。既存の Supabase アカウントとは別に、このアプリのログインユーザーが必要です。
3. **Authentication → Users → Add user → Create new user** で、自分のメールアドレスと専用の強いパスワードを入力します。**Auto Confirm User** をオンにします。ユーザー詳細から **UID** をコピーします。
4. **SQL Editor → New query** で `supabase/setup.sql` 全文を貼り付けます。先頭付近にある `00000000-0000-0000-0000-000000000000` の1か所を本人の UID に置き換え、シングルクォートを残して **Run**。ユーザーが存在しない場合は処理が中止されます。実際のUIDを入れたコピーは端末内に留めます。
5. **Storage** で `manor-private` が非公開、**Table Editor** で `manor_shots`、`manor_teams`、`manor_icons` が RLS 有効であることを確認します。Data API で public スキーマが使える設定にしてください。専用プロジェクトを使い、他の全員許可ポリシーは追加しないでください。
6. **Connect** または **Project Settings → API Keys** から Project URL と **Publishable key**（`sb_publishable_` で始まる公開キー）を控えます。接続文字列・DBパスワード・ログインパスワード・Secret key・service_role はサイト、GitHub、チャットに載せないでください。

## 2. 接続先を設定する

[設定SQL](supabase/setup.sql) の実行後、[config.js](config.js) の空欄に公式ダッシュボードの公開値だけを入れ、main に反映します。

```js
window.MANOR_CONFIG = {
  url: "https://プロジェクトID.supabase.co",
  publishableKey: "sb_publishable_公開キー"
};
```

Supabase の Authentication → URL Configuration → Site URL に HTTPS の公開URLを登録します。公開用ビルドでは環境変数の指定は不要です。ソースから再ビルドする場合は VITE_SUPABASE_URL と VITE_SUPABASE_PUBLISHABLE_KEY でも指定できます。

## 3. iPhone・iPad

Safari で同じ公開URLを開き、共有 → ホーム画面に追加 を選択します。ホーム画面から起動し、両方で同じアプリ用アカウントにログインしてください。

- キャラ・人格のアイコンは歯車 → 画像ZIPを一括登録 から取り込めます。利用できる画像のみを使用し、個人用ZIPやスクリーンショットはGitHubに追加しないでください。
- iPhoneで画像を追加し、iPadで同じキャラとマップを選んで確認できます。選択中の組み合わせは端末ごとに保持します。
- 更新時は config.js の公開設定を維持してください。登録内容は Supabase のデータベースと非公開バケットに保存されます。
