// Offline cache: network first, falling back to the cached copy.
const CACHE = 'hermanas-v1';
const CORE = ['./', 'index.html', 'css/style.css', 'manifest.webmanifest',
  'js/main.js', 'js/engine.js', 'js/input.js', 'js/audio.js', 'js/state.js', 'js/ui.js', 'js/art.js', 'js/game.js', 'js/maps.js', 'js/story.js', 'js/battle.js',
  'assets/sprites/atlas.json', 'assets/sprites/abigail.png', 'assets/sprites/arbel.png', 'assets/sprites/aviya.png', 'assets/sprites/dudidu.png',
  'assets/img/title.jpg', 'assets/img/portrait_abigail.png', 'assets/img/portrait_arbel.png', 'assets/img/portrait_aviya.png', 'assets/img/portrait_dudidu.png',
  'assets/img/icon-192.png', 'assets/img/battle_abigail.png', 'assets/img/battle_arbel.png', 'assets/img/battle_aviya.png', 'assets/fonts/rubik-hebrew.woff2', 'assets/fonts/rubik-latin.woff2'];
self.addEventListener('install', (e) => { e.waitUntil(caches.open(CACHE).then((c) => c.addAll(CORE)).then(() => self.skipWaiting())); });
self.addEventListener('activate', (e) => { e.waitUntil(caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener('fetch', (e) => {
  if (e.request.method !== 'GET') return;
  e.respondWith(fetch(e.request).then((r) => { const copy = r.clone(); caches.open(CACHE).then((c) => c.put(e.request, copy)); return r; }).catch(() => caches.match(e.request)));
});
