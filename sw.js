// Cache only the static application shell. Never cache private API responses.
const prefix = "manor:" + self.registration.scope + ":";
const version = prefix + "1798035828792";
self.addEventListener("install", (event) =>
  event.waitUntil(
    caches
      .open(version)
      .then((c) =>
        c.addAll([
          "./",
          "./config.js?v=2",
          "./icon.svg",
          "./apple-touch-icon.png?v=6025",
          "./icon-152.png?v=6025",
          "./icon-167.png?v=6025",
          "./icon-192.png?v=6025",
          "./icon-512.png?v=6025",
          "./manifest.webmanifest?v=6025",
        ]),
      ),
  ),
);
self.addEventListener("activate", (event) =>
  event.waitUntil(
    (async () => {
      await Promise.all(
        (await caches.keys())
          .filter((k) => k.startsWith(prefix) && k !== version)
          .map((k) => caches.delete(k)),
      );
      await self.clients.claim();
    })(),
  ),
);
self.addEventListener("fetch", (event) => {
  const r = event.request;
  if (
    r.method !== "GET" ||
    !r.url.startsWith(self.registration.scope) ||
    r.headers.has("Authorization")
  )
    return;
  const rel = r.url.slice(self.registration.scope.length).split("?")[0];
  if (
    !/^(?:assets\/|apple-touch-icon\.png$|icon[.-]|manifest\.|config\.js$|index\.html$|$)/.test(
      rel,
    )
  )
    return;
  event.respondWith(
    (async () => {
      const c = await caches.open(version);
      if (rel.startsWith("assets/") && !rel.startsWith("assets/maps/")) {
        const match = await c.match(r);
        if (match) return match;
      }
      try {
        const response = await fetch(r);
        if (response.ok && response.type === "basic" && !response.redirected)
          await c.put(r, response.clone()).catch(() => {});
        return response;
      } catch (e) {
        return (await c.match(r)) || Response.error();
      }
    })(),
  );
});
