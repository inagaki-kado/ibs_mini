// 会場のネット不調への備え（管理アプリ専用のサービスワーカー）
//
// 目的: 一度開いた端末なら、ネットが切れても・遅くても管理アプリの画面が開くようにする。
// 対象: APP_PAGES の画面と、その画面が読む部品だけ。score.html や公開ページには手を出さない。
//   - 同じサイトのファイル … ネットを先に読む。失敗するか NETWORK_WAIT_MS を超えたら保存分を使う
//   - 外部の部品（CDN・書体）… 保存分をすぐ使い、裏で取り直す
//   - 上のどれでもない通信（Google Sheets・GAS・PeerJS の接続など）… 何もしない
// 保存する仕組みを変えたときは CACHE_NAME の番号を上げる（古い保存分は消える）。

const CACHE_NAME = 'tbh-app-v1';
const NETWORK_WAIT_MS = 4000;

const APP_PAGES = [
  'tournament', 'tournament_de', 'tournament_de_sub',
  'souatari', 'sit_battle', 'freebattle', 'tag'
];

const CDN_HOSTS = [
  'cdn.tailwindcss.com', 'unpkg.com', 'cdnjs.cloudflare.com',
  'fonts.googleapis.com', 'fonts.gstatic.com'
];

// 公開サイト（Cloudflare Pages）は「foo.html」を「foo」へ転送するので、拡張子を外して比べる
function isAppPage(url) {
  const u = new URL(url);
  if (u.origin !== self.location.origin) return false;
  const scope = new URL(self.registration.scope).pathname;
  if (!u.pathname.startsWith(scope)) return false;
  return APP_PAGES.includes(u.pathname.slice(scope.length).replace(/\.html$/, ''));
}

// 同じサイトのファイルは ?以降 と .html を外した形で保存する
function localKey(url) {
  const u = new URL(url);
  return u.origin + u.pathname.replace(/\.html$/, '');
}

async function fetchAndStoreLocal(url) {
  const res = await fetch(url, { cache: 'no-cache', credentials: 'same-origin' });
  if (!res.ok) return res;
  // 転送を経た応答はそのまま画面の読み込みに使えないので、中身だけで作り直す
  const body = await res.blob();
  const clean = new Response(body, { status: res.status, statusText: res.statusText, headers: res.headers });
  const cache = await caches.open(CACHE_NAME);
  await cache.put(localKey(url), clean.clone()).catch(() => {});
  return clean;
}

async function networkFirst(event, url) {
  const cache = await caches.open(CACHE_NAME);
  const cached = await cache.match(localKey(url), { ignoreVary: true });
  const network = fetchAndStoreLocal(url);
  if (!cached) return network;
  event.waitUntil(network.catch(() => {}));
  const slow = new Promise(resolve => setTimeout(() => resolve(cached), NETWORK_WAIT_MS));
  return Promise.race([network.then(res => (res.ok ? res : cached), () => cached), slow]);
}

async function fetchAndStoreCdn(url, original) {
  let res;
  try {
    // 中身が正しいか確かめられる形で取る。許可していない配信元（Tailwind）は元の形で取る
    res = await fetch(url, { mode: 'cors', credentials: 'omit' });
  } catch (e) {
    res = await fetch(original || new Request(url, { mode: 'no-cors' }));
  }
  if (res.ok || res.type === 'opaque') {
    const cache = await caches.open(CACHE_NAME);
    await cache.put(url, res.clone()).catch(() => {});
  }
  return res;
}

async function cacheFirst(event) {
  const req = event.request;
  const cache = await caches.open(CACHE_NAME);
  const cached = await cache.match(req.url, { ignoreVary: true });
  const network = fetchAndStoreCdn(req.url, req.clone());
  if (!cached) return network;
  event.waitUntil(network.catch(() => {}));
  return cached;
}

self.addEventListener('install', () => self.skipWaiting());

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const names = await caches.keys();
    await Promise.all(names.filter(n => n.startsWith('tbh-app-') && n !== CACHE_NAME).map(n => caches.delete(n)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', event => {
  const req = event.request;
  if (req.method !== 'GET' || req.headers.has('range')) return;
  const url = new URL(req.url);
  const isLocal = url.origin === self.location.origin;
  const isCdn = CDN_HOSTS.includes(url.hostname);
  if (!isLocal && !isCdn) return;
  if (isLocal && url.pathname.includes('/api/')) return;

  if (req.mode === 'navigate') {
    if (isLocal && isAppPage(req.url)) event.respondWith(networkFirst(event, req.url));
    return;
  }

  event.respondWith((async () => {
    const client = event.clientId ? await self.clients.get(event.clientId) : null;
    if (!client || !isAppPage(client.url)) return fetch(req);
    return isLocal ? networkFirst(event, req.url) : cacheFirst(event);
  })());
});

// 画面が最初に読み込まれた時点ではまだ通信を仲介できないので、読んだものを教えてもらって保存する
self.addEventListener('message', event => {
  const data = event.data;
  if (!data || data.type !== 'TBH_CACHE_PAGE' || !Array.isArray(data.urls)) return;
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    let failed = 0;
    for (const href of new Set(data.urls)) {
      try {
        const u = new URL(href);
        const isLocal = u.origin === self.location.origin;
        if (!isLocal && !CDN_HOSTS.includes(u.hostname)) continue;
        if (isLocal && u.pathname.includes('/api/')) continue;
        // タブのアイコンは画面に要らない。無いサーバーでは失敗扱いになり、通知が出なくなる
        if (isLocal && u.pathname === '/favicon.ico') continue;
        const key = isLocal ? localKey(href) : href;
        if (await cache.match(key, { ignoreVary: true })) continue;
        const res = isLocal ? await fetchAndStoreLocal(href) : await fetchAndStoreCdn(href);
        if (!res.ok && res.type !== 'opaque') failed++;
      } catch (e) {
        failed++;
      }
    }
    if (event.source) event.source.postMessage({ type: 'TBH_CACHE_DONE', failed });
  })());
});
