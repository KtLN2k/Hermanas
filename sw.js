// Offline cache: network first, falling back to the cached copy.
const CACHE = 'hermanas-v2';
const CORE = ['./', 'index.html', 'css/style.css', 'manifest.webmanifest',
  'js/main.js', 'js/engine.js', 'js/input.js', 'js/audio.js', 'js/state.js', 'js/ui.js', 'js/art.js', 'js/game.js', 'js/maps.js', 'js/story.js', 'js/battle.js', 'js/chars.js',
  'assets/img/title.jpg', 'assets/img/icon-192.png', 'assets/fonts/rubik-hebrew.woff2', 'assets/fonts/rubik-latin.woff2'];
self.addEventListener('install', (e) => { e.waitUntil(caches.open(CACHE).then((c) => c.addAll(CORE)).then(() => self.skipWaiting())); });
self.addEventListener('activate', (e) => { e.waitUntil(caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener('fetch', (e) => {
  if (e.request.method !== 'GET') return;
  e.respondWith(fetch(e.request).then((r) => { const copy = r.clone(); caches.open(CACHE).then((c) => c.put(e.request, copy)); return r; }).catch(() => caches.match(e.request)));
});
