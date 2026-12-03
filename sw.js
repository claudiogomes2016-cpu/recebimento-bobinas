/* Service worker do app Metal Chinês.
   A CADA ATUALIZAÇÃO no GitHub, aumente o número da VERSAO abaixo (v18 → v19 → v20...). */
const VERSAO = "v49";
const CACHE = "metal-chines-" + VERSAO;
const CDN = "metal-chines-cdn-1"; // bibliotecas com versão fixa (Supabase, leitor de etiquetas): não precisam baixar de novo a cada versão
const ARQUIVOS = ["./", "./index.html", "./manifest.webmanifest",
  "./icon-192.png", "./icon-512.png", "./icon-maskable-512.png", "./apple-touch-icon.png"];

self.addEventListener("install", e => {
  // Salva um por um: se algum arquivo faltar no GitHub, o app instala mesmo assim.
  e.waitUntil(caches.open(CACHE)
    .then(c => Promise.all(ARQUIVOS.map(a => c.add(a).catch(() => {}))))
    .then(() => self.skipWaiting()));
});

self.addEventListener("activate", e => {
  e.waitUntil(caches.keys()
    .then(ks => Promise.all(ks.filter(k => k !== CACHE && k !== CDN).map(k => caches.delete(k))))
    .then(() => self.clients.claim()));
});

self.addEventListener("fetch", e => {
  const req = e.request, url = new URL(req.url);
  if (req.method !== "GET") return;
  // Bibliotecas (Supabase e leitor de etiquetas; endereço com versão fixa, nunca muda): guarda no aparelho e abre na hora
  if (url.hostname === "cdn.jsdelivr.net") {
    e.respondWith(caches.open(CDN).then(c => c.match(req).then(r => r || fetch(req).then(res => {
      if (res.ok || res.type === "opaque") c.put(req, res.clone());
      return res;
    }))));
    return;
  }
  if (url.origin !== location.origin) return; // Supabase (dados e fotos): sempre online
  if (req.mode === "navigate") {
    e.respondWith(fetch(req)
      .then(r => { if (r.ok) { const cp = r.clone(); caches.open(CACHE).then(c => c.put("./index.html", cp)); } return r; })
      .catch(() => caches.match("./index.html")));
    return; // só guarda a página se ela veio certa (nunca guarda erro 404)
  }
  e.respondWith(caches.match(req).then(r => r || fetch(req)));
});
