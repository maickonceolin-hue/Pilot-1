// Cache simples para o jogo funcionar offline depois da primeira visita.
const V = 'fabrica-v1';
const FILES = ['./', 'index.html', 'style.css', 'game.js', 'scene.js', 'ui.js', 'manifest.webmanifest', 'icon-192.png', 'icon-512.png',
  'art/fundo.png', 'art/broca1.png', 'art/broca2.png', 'art/broca3.png', 'art/broca4.png'];
self.addEventListener('install', e => { e.waitUntil(caches.open(V).then(c => c.addAll(FILES)).then(() => self.skipWaiting())); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== V).map(k => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET') return;
  e.respondWith(fetch(e.request).then(r => { const c = r.clone(); caches.open(V).then(ca => ca.put(e.request, c)); return r; }).catch(() => caches.match(e.request)));
});
