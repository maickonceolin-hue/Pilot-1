'use strict';
/* Cenário em canvas: mina, túnel com broca, recepção, torre de 11 andares, esteiras e a base do foguete.
   Mundo lógico de 1320x540; a câmera rola na horizontal (arrastar) e se ajusta à altura da tela. */

const W = 1320, H = 540, GY = 470, FH = 38, BG_Y0 = GY - 415;
const TX = 960, AX = 1230;     // centro da torre e da montagem
const COL = ['', '#8a4a30', '#6a7480', '#4a6a8a', '#587a5a', '#5a8a8f', '#7a6a9a', '#8a6a3a', '#2f6a4a', '#a04a4a', '#7a5a3a', '#4a5a8a'];
const TR = ['', '#5a2a1a', '#3a4450', '#2a3a4a', '#34503a', '#2a4a4f', '#4a3a6a', '#4a3a1a', '#1a3a2a', '#6a2a2a', '#4a3018', '#2a3a5a'];
const ACC = ['', '#ff8a3a', '#5ab0ff', '#9aa8ff', '#5affd1', '#3adfff', '#ffd86b', '#7a9cff', '#5aff8a', '#ff5a7a', '#ff9a3a', '#c78aff'];
const SKY_KEYS = [
  [0, [6, 8, 28], [18, 22, 60], [.30, .36, .60]], [5, [12, 14, 45], [40, 36, 80], [.32, .38, .62]],
  [6.5, [74, 100, 170], [255, 170, 110], [1, .80, .68]], [8, [60, 140, 225], [150, 212, 252], [1, 1, 1]],
  [16.5, [60, 140, 225], [170, 212, 250], [1, 1, 1]], [18, [70, 90, 170], [255, 150, 90], [1, .78, .62]],
  [19.5, [25, 25, 70], [120, 60, 90], [.50, .45, .65]], [21, [8, 10, 32], [20, 24, 62], [.30, .36, .60]],
  [24, [6, 8, 28], [18, 22, 60], [.30, .36, .60]],
];
const BROCA_S = 0.38, PORTAL_X = 285, RECEP_X = 650, DRILL_V = 95;

const Scene = {
  cv: null, ctx: null, dpr: 1, cw: 0, ch: 0, scale: 1, camX: 0, viewW: W, camTarget: null,
  t: 0, shake: 0, pops: [], parts: [], smoke: [], anim: zeros(NF), flash: zeros(NF), lastSt: [], launched: false, hit: 0,
  stars: [], img: {}, brocaL: [], tintCv: null, tintKey: '',
};
const _rgbCache = {};
function hexRgb(h) {
  let v = _rgbCache[h];
  if (!v) { const n = parseInt(h.slice(1), 16); v = _rgbCache[h] = [n >> 16 & 255, n >> 8 & 255, n & 255]; }
  return v;
}
function rgba(h, a) { const c = hexRgb(h); return `rgba(${c[0]},${c[1]},${c[2]},${a})`; }
const hash = n => { const s = Math.sin(n * 127.1) * 43758.5; return s - Math.floor(s); };
const rnd = (a, b) => a + Math.random() * (b - a);
const lerp = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, x) => { const u = Math.min(1, Math.max(0, (x - a) / (b - a))); return u * u * (3 - 2 * u); };

let cx_ = null;   // contexto atual (atalho)
function R(x, y, w, h, c) { cx_.fillStyle = c; cx_.fillRect(x, y, w, h); }
function line(x1, y1, x2, y2, c, w = 3) { cx_.strokeStyle = c; cx_.lineWidth = w; cx_.beginPath(); cx_.moveTo(x1, y1); cx_.lineTo(x2, y2); cx_.stroke(); }
function tri(a, b, c, d, e, f, col) { cx_.fillStyle = col; cx_.beginPath(); cx_.moveTo(a, b); cx_.lineTo(c, d); cx_.lineTo(e, f); cx_.fill(); }
function circ(x, y, r, c) { cx_.fillStyle = c; cx_.beginPath(); cx_.arc(x, y, r, 0, 6.2832); cx_.fill(); }
function strokeRect(x, y, w, h, c, lw = 1) { cx_.strokeStyle = c; cx_.lineWidth = lw; cx_.strokeRect(x, y, w, h); }
function txt(s, x, y, size, c) { cx_.fillStyle = c; cx_.font = `${size}px system-ui, sans-serif`; cx_.textAlign = 'center'; cx_.fillText(s, x, y); }
function glow(x, y, r, col, a) { circ(x, y, r, rgba(col, a * .5)); circ(x, y, r * .55, rgba(col, a)); }
function gear(x, y, r, a) {
  cx_.save(); cx_.translate(x, y); cx_.fillStyle = '#b8c0cc';
  for (let i = 0; i < 4; i++) { cx_.save(); cx_.rotate(a + i * Math.PI / 4); cx_.fillRect(-r - 3, -2, 2 * r + 6, 4); cx_.restore(); }
  cx_.restore(); circ(x, y, r, '#b8c0cc'); circ(x, y, r / 3, '#333');
}
function hexa(x, y, r) { cx_.fillStyle = '#ccd'; cx_.beginPath(); for (let k = 0; k < 6; k++) cx_.lineTo(x + Math.cos(k * Math.PI / 3) * r, y + Math.sin(k * Math.PI / 3) * r); cx_.fill(); }
function puff(x, y, ch) { if (Math.random() < ch) Scene.smoke.push({ x, y, r: 5, l: 1 }); }
const P = (ix, iy) => [ix, BG_Y0 + iy];   // coordenadas da imagem de fundo -> mundo
function fl(f) { const j = f - 1, w = 300 - j * 4; return { w, y: GY - (j + 1) * FH, x0: TX - w / 2 }; }

// ---------- dia e noite ----------
function skyAt(h) {
  for (let i = 0; i < SKY_KEYS.length - 1; i++) {
    const a = SKY_KEYS[i], b = SKY_KEYS[i + 1];
    if (h >= a[0] && h <= b[0]) {
      const u = (h - a[0]) / (b[0] - a[0]), m = (p, q) => p.map((v, k) => lerp(v, q[k], u));
      return { top: m(a[1], b[1]), bot: m(a[2], b[2]), tint: m(a[3], b[3]) };
    }
  }
  return { top: [0, 0, 0], bot: [0, 0, 0], tint: [1, 1, 1] };
}
function lightAt(h) { return (h < 6 || h > 18) ? 0 : Math.min(1, Math.max(0, Math.sin((h - 6) / 12 * Math.PI) * 2.4)); }

Scene.init = function (cv, onReady) {
  this.cv = cv; this.ctx = cv.getContext('2d');
  for (let i = 0; i < 110; i++) this.stars.push([hash(i) * 2000, hash(i + 99) * (GY - 120), hash(i + 7) * 1.6 + .4]);
  this.lastSt = S.lv.map(stageOf);
  let pending = 5;
  const done = () => { if (--pending === 0) { onReady && onReady(); } };
  const ld = (key, src) => { const im = new Image(); im.onload = () => { this.img[key] = im; done(); }; im.onerror = done; im.src = (window.ART && window.ART[key]) || src; };   // ART: imagens embutidas (arquivo único)
  ld('fundo', 'art/fundo.png');
  for (let i = 1; i <= 4; i++) ld('b' + i, `art/broca${i}.png`);
};
Scene.prepare = function () {   // versões viradas para a esquerda das brocas e buffer da paisagem tingida
  for (let i = 1; i <= 4; i++) {
    const im = this.img['b' + i], c = document.createElement('canvas');
    c.width = im.width; c.height = im.height;
    const x = c.getContext('2d'); x.translate(im.width, 0); x.scale(-1, 1); x.drawImage(im, 0, 0);
    this.brocaL[i - 1] = c;
  }
  this.tintCv = document.createElement('canvas'); this.tintCv.width = 2000; this.tintCv.height = 667;
};
Scene.resize = function () {
  const r = this.cv.getBoundingClientRect();
  this.dpr = Math.min(2, window.devicePixelRatio || 1);
  this.cw = r.width; this.ch = r.height;
  this.cv.width = Math.round(r.width * this.dpr); this.cv.height = Math.round(r.height * this.dpr);
  this.scale = this.ch / H; this.viewW = this.cw / this.scale;
  this.clampCam();
};
Scene.clampCam = function () {
  if (this.viewW >= W) this.camX = (W - this.viewW) / 2;
  else this.camX = Math.min(W - this.viewW, Math.max(0, this.camX));
};
Scene.focus = function (x) { this.camTarget = Math.min(W - this.viewW, Math.max(0, x - this.viewW / 2)); };   // centraliza x (animado)
Scene.toWorld = function (px, py) { return [px / this.scale + this.camX, py / this.scale]; };

// clique/toque em coordenadas do mundo: devolve a fábrica atingida (ou -1)
Scene.hitFactory = function (x, y) {
  if (x < 340 && y > 230) return 0;
  if (x > AX - 75) return ASM;
  for (let k = 1; k < ASM; k++) { const g = fl(k); if (x >= g.x0 && x <= g.x0 + g.w && y >= g.y && y <= g.y + FH) return k; }
  return -1;
};
Scene.tap = function (x, y) {
  const f = this.hitFactory(x, y); if (f < 0) return;
  const res = clickFactory(f); if (!res) return;
  hooks.sfx('click');
  this.shake = res === 'sem material' ? 1.5 : 3;
  this.pops.push({ x, y, t: 0, v: res });
  if (f === 0) { this.hit = .25; for (let i = 0; i < 8; i++) this.parts.push({ x: 200 + rnd(-30, 30), y: GY + 40, vx: rnd(-3, 3), vy: rnd(-5, -1.5), l: 1, c: i % 2 ? '#6b4a2e' : '#7a7a82' }); }
};
Scene.reset = function () { this.anim = zeros(NF); this.flash = zeros(NF); this.lastSt = S.lv.map(stageOf); this.launched = false; this.pops = []; this.parts = []; this.smoke = []; };

Scene.update = function (dt) {
  this.t += dt;
  for (let f = 0; f < NF; f++) {
    if (run[f] > 0) this.anim[f] += dt;
    const s = stageOf(S.lv[f]);
    if (s > this.lastSt[f] && this.lastSt[f] >= 0) { this.flash[f] = 1; this.shake = 6; hooks.sfx('stage'); }
    this.lastSt[f] = s;
  }
  for (const s of this.smoke) { s.x += .2 * 60 * dt; s.y -= .4 * 60 * dt; s.r += 3.6 * dt; s.l -= .48 * dt; }
  this.smoke = this.smoke.filter(s => s.l > 0);
  for (const p of this.parts) { p.x += p.vx * 60 * dt; p.y += p.vy * 60 * dt; p.vy += 15 * dt; p.l -= 1.8 * dt; }
  this.parts = this.parts.filter(p => p.l > 0);
  for (const p of this.pops) p.t += dt;
  this.pops = this.pops.filter(p => p.t < 1);
  this.hit = Math.max(0, this.hit - dt);
  this.shake *= Math.pow(.8, dt * 60); if (this.shake < .3) this.shake = 0;
  if (this.camTarget != null) {   // câmera deslizando até o alvo
    this.camX += (this.camTarget - this.camX) * Math.min(1, dt * 6);
    if (Math.abs(this.camTarget - this.camX) < .5) this.camTarget = null;
  }
};

Scene.draw = function () {
  const c = cx_ = this.ctx, d = this.dpr, s = this.scale;
  c.setTransform(1, 0, 0, 1, 0, 0); c.fillStyle = '#000'; c.fillRect(0, 0, this.cv.width, this.cv.height);
  const sx = this.shake ? rnd(-this.shake, this.shake) : 0, sy = this.shake ? rnd(-this.shake, this.shake) : 0;
  c.setTransform(d * s, 0, 0, d * s, d * (-this.camX * s + sx), d * sy);
  this.vx0 = this.camX; this.vx1 = this.camX + this.viewW;
  c.imageSmoothingEnabled = true;
  this.background(); this.mine(); this.belts();
  for (let f = ASM - 1; f >= 1; f--) this.floor(f);
  this.roof(); this.assembly();
  for (const p of this.smoke) circ(p.x, p.y, p.r, `rgba(204,204,204,${Math.max(0, p.l) * .5})`);
  for (const p of this.parts) { c.globalAlpha = Math.max(0, p.l); R(p.x, p.y, 3, 3, p.c); }
  c.globalAlpha = 1;
  this.nightOverlay();
  for (const p of this.pops) txt(p.v, p.x, p.y - p.t * 50, 18, p.v === 'sem material' ? `rgba(255,138,138,${1 - p.t})` : `rgba(255,181,71,${1 - p.t})`);
};

Scene.background = function () {
  const c = cx_, h = tod(), k = skyAt(h), light = lightAt(h);
  const g = c.createLinearGradient(0, -40, 0, GY + 10);
  g.addColorStop(0, `rgb(${k.top.map(Math.round)})`); g.addColorStop(1, `rgb(${k.bot.map(Math.round)})`);
  c.fillStyle = g; c.fillRect(this.vx0 - 4, -40, this.vx1 - this.vx0 + 8, GY + 60);
  if (light < .95) for (const st of this.stars) R(st[0], st[1], st[2], st[2], `rgba(255,255,255,${(1 - light) * (.6 + .4 * Math.sin(this.t * 2 + st[0]))})`);
  if (h >= 5.5 && h <= 18.5) {   // sol
    const u = (h - 6) / 12, x = lerp(60, 900, u) + 0, y = 300 - Math.sin(Math.min(1, Math.max(0, u)) * Math.PI) * 230;
    const sxp = lerp(this.vx0 + 40, this.vx1 - 40, u);
    circ(sxp, y, 34, 'rgba(255,230,100,.12)'); circ(sxp, y, 27, 'rgba(255,230,100,.22)'); circ(sxp, y, 20, '#ffe066'); circ(sxp, y, 15, '#fff3a8');
  }
  if (h >= 17.5 || h <= 6.5) {   // lua
    const mh = h >= 17.5 ? h : h + 24, um = (mh - 18) / 12;
    const mx = lerp(this.vx0 + 40, this.vx1 - 40, um), my = 300 - Math.sin(Math.min(1, Math.max(0, um)) * Math.PI) * 230;
    circ(mx, my, 22, 'rgba(217,230,255,.12)'); circ(mx, my, 16, '#e8ecf5');
    circ(mx - 5, my - 3, 3, '#c2c8d8'); circ(mx + 5, my + 4, 4, '#c2c8d8'); circ(mx + 2, my - 7, 2, '#c2c8d8');
  }
  if (era() >= 4 && light < .7) { circ(TX - 360, 130, 30, `rgba(176,89,59,${1 - light})`); circ(TX - 368, 122, 22, `rgba(232,135,89,${1 - light})`); }
  const cc = `rgba(${k.tint.map(v => Math.round(v * 255))},${(.35 + .5 * light).toFixed(2)})`;   // nuvens
  for (let i = 0; i < 6; i++) {
    const cx = this.vx0 + ((i * 260 + this.t * 6) % ((this.vx1 - this.vx0) + 240)) - 120, cy = 60 + (i % 3) * 34 + hash(i + 4) * 20;
    R(cx, cy, 90, 12, cc); R(cx + 14, cy - 8, 50, 10, cc); R(cx + 34, cy - 14, 28, 8, cc);
  }
  // paisagem (sem céu), tingida conforme a hora (reconstruída só quando a cor muda de fato)
  if (this.img.fundo) {
    const key = k.tint.map(v => Math.round(v * 24)).join(',');
    if (key !== this.tintKey) {
      this.tintKey = key;
      const t = this.tintCv.getContext('2d');
      t.globalCompositeOperation = 'source-over'; t.clearRect(0, 0, 2000, 667); t.drawImage(this.img.fundo, 0, 0);
      t.globalCompositeOperation = 'multiply'; t.fillStyle = `rgb(${k.tint.map(v => Math.round(v * 255))})`; t.fillRect(0, 0, 2000, 667);
      t.globalCompositeOperation = 'destination-in'; t.drawImage(this.img.fundo, 0, 0);
      t.globalCompositeOperation = 'source-over';
    }
    c.drawImage(this.tintCv, 0, BG_Y0);
    if (this.vx0 < 0) c.drawImage(this.tintCv, 0, 0, 2, 667, this.vx0 - 4, BG_Y0, -this.vx0 + 4, 667);   // tela mais larga que o mundo
    if (this.vx1 > 2000) c.drawImage(this.tintCv, 1998, 0, 2, 667, 2000, BG_Y0, this.vx1 - 2000 + 4, 667);
  }
};
Scene.nightOverlay = function () {
  const dark = 1 - lightAt(tod());
  if (dark <= .01) return;
  R(this.vx0 - 4, -40, this.vx1 - this.vx0 + 8, H + 80, `rgba(5,10,41,${dark * .30})`);
  for (const lp of [[138, 372], [262, 382], [343, 450], [666, 452]]) glow(lp[0], BG_Y0 + lp[1], 14, '#ffb347', (.10 + .22 * dark) * (1 + .3 * Math.sin(this.t * 7 + lp[0])));
};

// ---------- mina ----------
Scene.plate = function (text, x, y) {
  cx_.font = '12px system-ui, sans-serif'; const w = cx_.measureText(text).width;
  R(x - w / 2 - 8, y - 13, w + 16, 20, 'rgba(5,13,23,.75)'); txt(text, x, y, 12, '#e8eaf0');
};
Scene.mine = function () {
  const l = S.lv[0], [px, py] = P(178, 338);
  R(px - 27, py - 9, 54, 18, '#6b4a2b'); R(px - 27, py - 9, 54, 3, '#8a6238');   // placa de madeira com o nível
  strokeRect(px - 27, py - 9, 54, 18, '#3d2a16'); R(px - 24, py - 6, 2, 2, '#c8b48a'); R(px + 22, py - 6, 2, 2, '#c8b48a');
  txt('Nv ' + l, px, py + 4, 11, '#f2e3bf');
  if (l < 1) this.plate('Toque na mina para minerar', 178, BG_Y0 + 300); else this.drill(l);
  this.reception();
};
Scene.drill = function (l) {
  const st = Math.max(0, stageOf(l)), img = this.img['b' + (st + 1)]; if (!img) return;
  const w = img.width * BROCA_S, h = img.height * BROCA_S, railY = BG_Y0 + 478, cl = PORTAL_X, cr = RECEP_X;
  const tt = (cr - (cl - w)) / DRILL_V, tIn = 3, tOut = 2, ph = this.anim[0] % (2 * tt + tIn + tOut);
  let x = cr, left = true;
  if (ph < tt) x = lerp(cr, cl - w, ph / tt);               // sai da recepção de frente e vai para a mina
  else if (ph < tt + tIn) { x = cl - w; if (Math.random() < .25) this.parts.push({ x: cl + 4, y: railY - 14, vx: rnd(.5, 2.5), vy: rnd(-2, 0), l: .5, c: '#8a6a44' }); }
  else if (ph < 2 * tt + tIn) { left = false; x = lerp(cl - w, cr, (ph - tt - tIn) / tt); }   // volta de frente
  else { x = cr; left = false; }
  const src = left ? this.brocaL[st] : img, vl = Math.max(x, cl), vr = Math.min(x + w, cr);
  if (vr - vl > .5) cx_.drawImage(src, (vl - x) / BROCA_S, 0, (vr - vl) / BROCA_S, src.height, vl, railY - h, vr - vl, h);
};
Scene.reception = function () {   // recepção: a broca descarrega aqui; o silo mostra o estoque de minério
  const c = cx_, st = S.st[0], cap = capMax(), fill = Math.min(1, Math.max(0, st / cap)), dark = 1 - lightAt(tod());
  const [hx, hy] = P(644, 424);
  R(hx, hy, 104, 56, '#4a505c');
  for (let r = 0; r < 4; r++) for (let q = 0; q < 6; q++) { c.strokeStyle = (r + q) % 2 ? '#555c69' : '#4a505c'; c.lineWidth = 1; c.strokeRect(hx + q * 18 + (r % 2 ? 9 : 0), hy + r * 14, 17, 13); }
  R(hx, hy - 3, 104, 4, '#6b4a2b');
  const [dx, dy] = P(650, 446);
  R(dx - 4, dy, 38, 34, '#0d1117'); circ(dx + 15, dy, 19, '#0d1117');
  c.strokeStyle = '#3d2a16'; c.lineWidth = 3; c.beginPath(); c.arc(dx + 15, dy, 20, Math.PI, 2 * Math.PI); c.stroke();
  const [bx, by] = P(656, 384);
  R(bx, by, 80, 40, '#6a5a48'); for (let k = 0; k < 80; k += 10) R(bx + k, by, 1, 40, 'rgba(0,0,0,.18)');
  const a = P(650, 384), b = P(696, 360), d = P(742, 384);
  c.fillStyle = '#3a3f4a'; c.beginPath(); c.moveTo(...a); c.lineTo(...b); c.lineTo(...d); c.fill();
  c.strokeStyle = '#6b4a2b'; c.lineWidth = 3; c.beginPath(); c.moveTo(...a); c.lineTo(...b); c.lineTo(...d); c.stroke();
  R(bx + 8, by + 7, 64, 12, '#2d2418'); txt('FERRO', bx + 40, by + 17, 9, '#ffd86b');
  const wx = bx + 8, wy = by + 22, ww = 64, wh = 17;
  R(wx, wy, ww, wh, '#0b1016');
  const fh = wh * fill;
  if (fh > .5) {
    R(wx, wy + wh - fh, ww, fh, '#6a5a4a');
    for (let k = 0; k < Math.floor(fill * 40); k++) R(wx + hash(k * 1.7) * (ww - 4), wy + wh - 2 - hash(k * 3.1 + 5) * Math.max(1, fh - 3), 3, 2, k % 3 ? '#b8c0cc' : '#c9793a');
  }
  strokeRect(wx, wy, ww, wh, '#8a97ab');
  txt(`${Math.floor(st)} / ${fmt(cap)}`, bx + 40, by + 34, 9, '#fff');
  const c1 = P(736, 408), c2 = P(764, 408), c3 = P(764, 419), c4 = P(742, 419);
  c.fillStyle = '#555a64'; c.beginPath(); c.moveTo(...c1); c.lineTo(...c2); c.lineTo(...c3); c.lineTo(...c4); c.fill();
  glow(...P(696, 372), 14, '#ffb347', .10 + .22 * dark);
};

// ---------- andares ----------
Scene.unit = function (f, px, b, a, j, on) {
  const acc = ACC[f];
  switch (f) {
    case 1: R(px - 12, b - 20, 24, 20, '#2f2a2e'); R(px - 12, b - 20, 24, 3, '#555a66');
      R(px - 8, b - 16, 16, 11, on ? (Math.sin(a * 8 + j) > 0 ? '#ff8a2a' : '#ff6a1a') : '#553322');
      if (on) glow(px, b - 10, 10, acc, .22); R(px - 3, b - 24, 6, 4, '#555a66'); break;
    case 2: { const d = on ? Math.abs(Math.sin(a * 3 + j)) * 8 : 0;
      R(px - 13, b - 22, 3, 22, '#4a5568'); R(px + 10, b - 22, 3, 22, '#4a5568'); R(px - 10, b - 22, 20, 4, '#8fb8ff'); R(px - 2, b - 18, 4, 4 + d, '#aab0bb');
      R(px - 9, b - 10, 18, 3, '#cfd8e2'); R(px - 12, b - 3, 24, 3, '#2f3a4a'); break; }
    case 3: { R(px - 11, b - 4, 22, 4, '#2f3a4a');
      const pvx = px - 6, pvy = b - 6, a1 = -1.1 + Math.sin(a * 2 + j) * .5, ex = pvx + Math.cos(a1) * 12, ey = pvy + Math.sin(a1) * 12;
      const a2 = a1 + 1.3 + Math.sin(a * 3) * .3, hx = ex + Math.cos(a2) * 10, hy = ey + Math.sin(a2) * 10;
      line(pvx, pvy, ex, ey, acc, 3); line(ex, ey, hx, hy, '#c8ccff', 3); circ(pvx, pvy, 3, '#556'); circ(ex, ey, 2.5, '#556'); hexa(hx, hy, 3);
      for (let m = 0; m < 2; m++) hexa(px + 4 + m * 6, b - 6, 2.5); break; }
    case 4: if (on) glow(px, b - 12, 13, acc, .12); gear(px - 7, b - 12, 7, a * 2); gear(px + 8, b - 12, 6, -a * 2 + .4); break;
    case 5: { R(px - 7, b - 22, 14, 22, '#16313c'); const lv = on ? 12 + 4 * Math.sin(a * 2 + j) : 12;
      R(px - 6, b - 1 - lv, 12, lv, 'rgba(59,222,255,.8)'); R(px - 6, b - 21, 2, 18, 'rgba(255,255,255,.25)'); R(px - 8, b - 24, 16, 3, '#6a7a82'); R(px - 8, b - 2, 16, 2, '#6a7a82'); break; }
    case 6: { R(px - 14, b - 14, 28, 6, '#9aa4b4'); R(px - 14, b - 8, 28, 3, '#6a7384'); for (let m = 0; m < 4; m++) R(px - 12 + m * 8, b - 12, 2, 2, '#556');
      const wx = on ? px + Math.sin(a * 3 + j) * 10 : px; line(px, b - 23, wx, b - 15, '#c8ccd6', 2);
      if (on) { glow(wx, b - 14, 4, acc, .8); if (Math.random() < .25) this.parts.push({ x: wx, y: b - 14, vx: rnd(-2, 2), vy: rnd(-3, -1), l: .4, c: '#ffd86b' }); } break; }
    case 7: R(px - 5, b - 23, 10, 10, '#8a94a8'); tri(px - 7, b - 13, px + 7, b - 13, px + 10, b - 4, '#555a66'); tri(px - 7, b - 13, px - 10, b - 4, px + 10, b - 4, '#555a66');
      if (on) { R(px - 3, b - 4, 6, 4 + Math.random() * 4, '#7ab0ff'); glow(px, b - 2, 9, acc, .25); } break;
    case 8: { R(px - 10, b - 22, 20, 22, '#1d2733'); R(px - 10, b - 22, 20, 2, '#3a4556');
      for (let m = 0; m < 3; m++) for (let k = 0; k < 2; k++) R(px - 7 + k * 8, b - 18 + m * 6, 4, 3, on && Math.sin(a * 6 + m * 2 + k + j) > 0 ? '#5aff8a' : '#1f3a2a');
      const chx = px + 15, chy = b - 13 + Math.sin(a * 2) * 2, an = a * 2, cc = Math.cos(an), ss = Math.sin(an);
      cx_.fillStyle = rgba(acc, on ? .6 : .2); cx_.beginPath();
      [[0, -5], [5, 0], [0, 5], [-5, 0]].forEach(([x, y], i) => { const X = chx + x * cc - y * ss, Y = chy + x * ss + y * cc; i ? cx_.lineTo(X, Y) : cx_.moveTo(X, Y); }); cx_.fill(); break; }
    case 9: { R(px - 15, b - 4, 30, 4, '#2f3a4a'); tri(px - 8, b - 4, px + 8, b - 4, px - 8, b - 16, '#d04a5a'); R(px - 15, b - 21, 30, 3, '#4a5568');
      const lx = on ? px - 12 + ((Math.sin(a * 2 + j) + 1) / 2) * 24 : px; R(lx - 2, b - 20, 4, 4, '#ff5a7a');
      if (on) line(lx, b - 16, lx, b - 5, 'rgba(255,89,115,.85)', 1); break; }
    case 10: { R(px - 15, b - 13, 30, 11, '#3a3a40'); R(px - 15, b - 15, 30, 3, '#555560');
      R(px - 13, b - 9, 26, 2, on && Math.sin(a * 5 + j) > 0 ? '#ff9a3a' : '#7a3a1a');
      if (on) for (let m = 0; m < 3; m++) R(px - 10 + m * 9 + Math.sin(a * 4 + m) * 2, b - 21 + (m % 2) * 2, 2, 5, 'rgba(255,153,64,.25)'); break; }
    case 11: R(px - 10, b - 8, 20, 8, '#b8c0cc'); tri(px - 10, b - 8, px + 10, b - 8, px, b - 22, '#dde2ea');
      circ(px, b - 6, 4, on ? '#7ac0ff' : '#3a5a7a'); R(px + 13, b - 18, 8, 10, rgba(acc, on ? .25 : .08)); break;
  }
};
Scene.floor = function (f) {
  const l = S.lv[f], st = stageOf(l), g = fl(f), w = g.w, y = g.y, x0 = g.x0, acc = ACC[f], built = l >= 1, on = built && run[f] > 0, gold = st >= 3, t = this.t;
  R(x0, y, w, FH, '#222a36'); R(x0, y, 10, FH, '#3a4556'); R(x0 + w - 10, y, 10, FH, '#3a4556');
  R(x0 + 2, y + 2, 2, FH - 4, 'rgba(255,255,255,.12)'); R(x0 + w - 8, y + 2, 2, FH - 4, 'rgba(255,255,255,.12)');
  for (let k = 0; k < 2; k++) { R(x0 + 5, y + 10 + k * 14, 2, 2, '#8a97ab'); R(x0 + w - 7, y + 10 + k * 14, 2, 2, '#8a97ab'); }
  const ix = x0 + 10, iw = w - 20, iy = y + 6, ih = FH - 10;
  R(ix, iy, iw, ih, '#0d1219');
  for (let k = 0; k < iw; k += 26) R(ix + k, iy, 1, ih, 'rgba(255,255,255,.04)');
  R(ix, iy + 1, iw, 3, '#26313f'); R(x0, y, w, 6, '#3a4556');
  if (built) R(x0 + 12, y + 3, w - 24, 2, gold ? '#ffd86b' : rgba(acc, on ? .55 + .3 * Math.sin(t * 3 + f) : .22)); else R(x0 + 12, y + 3, w - 24, 2, 'rgba(90,102,122,.5)');
  R(ix, y + FH - 5, iw, 4, '#3a4556'); for (let k = 0; k < iw; k += 6) R(ix + k, y + FH - 4, 3, 1, '#1a212c');
  for (let k = 0; k < 3; k++) { const lx = ix + iw * (k + .5) / 3; R(lx, iy + 3, 1, 4, '#556070'); R(lx - 3, iy + 7, 7, 2, '#c8d4e4'); if (built) glow(lx, iy + 10, 9, acc, on ? .14 : .05); }
  const ex = x0 + w - 30; R(ex, iy, 14, ih, 'rgba(77,153,204,.12)'); strokeRect(ex, iy, 14, ih, 'rgba(128,204,255,.35)');
  const cab = built ? iy + (ih - 10) * (.5 + .5 * Math.sin(t * 1.2 + f * 1.7)) : iy + ih - 10;
  R(ex + 2, cab, 10, 8, rgba(acc, .85)); R(ex + 2, cab, 10, 2, 'rgba(255,255,255,.4)');
  const ax0 = x0 + 126, ax1 = x0 + w - 42, n = 1 + st;
  if (built) for (let j = 0; j < n; j++) this.unit(f, ax0 + (ax1 - ax0) * (j + .5) / n, y + FH - 5, this.anim[f], j, on);
  if (built && st >= 2) strokeRect(x0 + 10, y + 6, w - 20, FH - 10, gold ? '#ffd86b' : 'rgba(191,204,230,.5)', 1.5);
  if (!on) R(ix, iy, iw, ih, `rgba(0,0,0,${built ? .5 : .68})`);
  const eff = Math.min(1, Math.max(0, facEff[f]));
  R(x0 + 14, y + 9, 106, 22, 'rgba(5,13,23,.85)'); strokeRect(x0 + 14, y + 9, 106, 22, rgba(acc, built ? .5 : .2));
  const fs = F[f].short.length > 8 ? 10 : 11;
  if (built) {
    txt(`${F[f].short} · Nv ${l}`, x0 + 67, y + 19, fs, on ? '#fff' : '#ff8a8a');
    R(x0 + 18, y + 24, 98, 4, 'rgba(255,255,255,.15)'); R(x0 + 18, y + 24, 98 * eff, 4, eff > .9 ? '#5ad19a' : eff > .5 ? '#ffd86b' : '#ff6b6b');
  } else { txt(F[f].short, x0 + 67, y + 18, fs, '#99a6b8'); txt('inativo', x0 + 67, y + 28, 9, '#738294'); }
  if (this.flash[f] > 0) { R(x0 - 6, y - 2, w + 12, FH + 4, `rgba(255,255,255,${this.flash[f] * .6})`); this.flash[f] = Math.max(0, this.flash[f] - .03); }
};
Scene.roof = function () {
  const t = this.t, rt = GY - (ASM - 1) * FH;
  R(TX - 160, rt - 6, 320, 6, '#2b3340'); R(TX - 160, rt - 7, 320, 1, 'rgba(89,217,255,.6)');
  for (let k = 0; k < 2; k++) { const ax = TX - 120 + k * 40; line(ax, rt - 6, ax, rt - 38, '#8a97ab', 2); if (Math.sin(t * 3 + k * 2) > 0) R(ax - 2, rt - 42, 4, 4, '#ff4a4a'); }
  const dx = TX + 100, dy = rt - 12; line(dx, dy + 6, dx, dy, '#8a97ab', 3);
  line(dx - 12 * Math.cos(t * 1.5), dy - 12 * Math.sin(t * 1.5), dx + 12 * Math.cos(t * 1.5), dy + 12 * Math.sin(t * 1.5), '#c8d4e4', 3);
  if (run.slice(1, ASM).some(v => v > 0)) puff(TX - 60, rt - 8, .04);
};

// ---------- esteiras ----------
function beltDots(x1, y1, x2, y2, on, col, spacing = 34) {
  const dx = x2 - x1, dy = y2 - y1, len = Math.hypot(dx, dy); if (len < 2) return;
  const n = Math.max(1, Math.floor(len / spacing));
  for (let m = 0; m < n; m++) { const u = ((on ? Scene.t * 35 : 0) + m * len / n) % len; R(x1 + dx / len * u - 2, y1 + dy / len * u - 2, 5, 5, col); }
}
Scene.belts = function () {
  const w0 = 300, bc = '#333a45', gy = GY - 10, bx0 = 764, tl = TX - w0 / 2;
  R(bx0, gy, tl - bx0, 6, bc); R(bx0, gy - 1, tl - bx0, 1, 'rgba(255,255,255,.12)');   // estoque da mina -> fundição
  beltDots(bx0, gy + 3, tl, gy + 3, S.lv[1] >= 1 && run[1] > 0, '#9a8f80');
  const rx = TX + w0 / 2 + 8;   // barras: esteira vertical à direita, saindo da fundição e entrando na chapa
  let top = 1; for (let f = 2; f < ASM; f++) if (S.lv[f] >= 1) top = f;
  const y1 = fl(1).y + FH / 2, yTop = fl(Math.max(top, 2)).y + FH / 2;
  R(rx, yTop, 5, y1 - yTop, bc); R(rx - 12, y1 - 2, 12, 5, bc);
  beltDots(rx + 2, y1, rx + 2, yTop, S.lv[1] >= 1 && run[1] > 0, '#c8ccd6', 22);
  for (let f = 2; f < ASM; f++) { const g = fl(f), ym = g.y + FH / 2; if (S.lv[f] >= 1 || f === 2) R(g.x0 + g.w - 2, ym - 2, rx - (g.x0 + g.w) + 2, 5, bc); }
  if (S.lv[ASM] >= 1) {   // peças para a montagem do foguete
    let any = false, topP = 5; for (let f = 5; f < ASM; f++) if (S.lv[f] >= 1) { any = true; topP = f; }
    if (any) {
      const fx = rx + 18, ys = fl(topP).y + FH / 2, ax = AX - 70, on = run[ASM] > 0;
      R(fx, ys, 5, gy - ys, bc);
      for (let f = 5; f < ASM; f++) if (S.lv[f] >= 1) { const g2 = fl(f); R(g2.x0 + g2.w - 2, g2.y + FH / 2 - 2, fx - (g2.x0 + g2.w) + 2, 5, bc); }
      R(fx, gy, ax - fx, 6, bc);
      beltDots(fx + 2, ys, fx + 2, gy + 3, on, '#c8ccd6', 26); beltDots(fx, gy + 3, ax, gy + 3, on, '#c8ccd6', 30);
    }
  }
};

// ---------- base de lançamento e foguete ----------
Scene.padBase = function () {
  const t = this.t, dark = 1 - lightAt(tod());
  R(AX - 78, GY - 6, 156, 6, '#4a505c'); R(AX - 72, GY - 14, 144, 9, '#6b7382'); R(AX - 72, GY - 14, 144, 2, '#8a94a6');
  for (let k = 0; k < 14; k++) R(AX - 70 + k * 10, GY - 10, 5, 4, k % 2 ? '#20242c' : '#ffb547');
  R(AX - 16, GY - 15, 32, 4, '#12151b');
  for (const side of [-1, 1]) {
    const cx = AX + side * 98;
    circ(cx, GY - 30, 15, '#b8c0cc'); circ(cx - 4, GY - 34, 6, '#e8ecf5');
    cx_.strokeStyle = '#6a7384'; cx_.lineWidth = 2; cx_.beginPath(); cx_.arc(cx, GY - 30, 15, 0, 6.2832); cx_.stroke();
    line(cx - 8, GY - 16, cx - 10, GY - 6, '#6a7384'); line(cx + 8, GY - 16, cx + 10, GY - 6, '#6a7384');
    line(cx - side * 15, GY - 24, AX + side * 60, GY - 10, '#8a94a6');
    line(cx + side * 26, GY, cx + side * 26, GY - 80, '#6a7384', 2);
    if (Math.sin(t * 3 + side) > 0) R(cx + side * 26 - 2, GY - 84, 4, 4, '#ff4a4a');
    glow(cx + side * 26, GY - 74, 10, '#fff3a8', .04 + .22 * dark);
  }
};
Scene.claw = function (x, y, dir, ext, open) {
  const reach = 26 * ext, tx = x + dir * reach, o = 3 + 4 * open;
  line(x, y, tx, y, '#9aa4b4', 4); line(x, y - 3, tx, y - 3, 'rgba(255,255,255,.25)', 1);
  line(tx, y, tx + dir * 7, y - o, '#ffb547', 3); line(tx, y, tx + dir * 7, y + o, '#ffb547', 3);
};
Scene.assembly = function () {
  const l = S.lv[ASM], t = this.t, c = cx_;
  this.padBase();
  if (l < 1) { txt('Montagem do foguete · bloqueada', AX, GY + 18, 11, 'rgba(255,255,255,.45)'); return; }
  const py = GY - 14, fr = k => S.inst[k] / REQ[k], launch = S.launch, working = run[ASM] > 0 && launch < 0;
  for (const side of [-1, 1]) {   // colunas de treliça com garras que montam o foguete
    const cx = AX + side * 56;
    line(cx - 5, py, cx - 5, py - 280, '#5a6474'); line(cx + 5, py, cx + 5, py - 280, '#5a6474');
    for (let yy = py - 10; yy > py - 280; yy -= 10) { line(cx - 5, yy, cx + 5, yy - 10, '#4a5464', 1.5); line(cx + 5, yy, cx - 5, yy - 10, '#4a5464', 1.5); }
    R(cx - 8, py - 284, 16, 5, '#7a8494'); if (Math.sin(t * 4 + side) > 0) R(cx - 2, py - 290, 4, 4, '#ffb547');
    for (let a = 0; a < 4; a++) {
      const ay = py - 40 - a * 62, ext = working ? .35 + .65 * (.5 + .5 * Math.sin(t * 2.2 + a * 1.4 + side)) : (launch >= 3 ? 0 : .12);
      this.claw(cx - side * 5, ay, -side, ext, .5 + .5 * Math.sin(t * 6 + a));
      if (working && ext > .8 && Math.random() < .12) this.parts.push({ x: cx - side * (5 + 26 * ext), y: ay, vx: rnd(-2, 2), vy: rnd(-3, -1), l: .4, c: '#ffd86b' });
    }
  }
  const dy = launch > 6 ? Math.pow(launch - 6, 2) * 70 : 0;
  if (launch >= 6 && !this.launched) { this.launched = true; hooks.sfx('launch'); }
  c.save(); c.translate(0, -dy);
  const bx = AX - 20, bw = 40, eng = 48, hull = 130, nose = 52, hy = py - eng - hull, oc = 'rgba(255,255,255,.33)';
  c.strokeStyle = oc; c.lineWidth = 1.5; c.setLineDash([4, 4]);
  c.strokeRect(bx, hy, bw, hull); c.beginPath(); c.moveTo(bx, hy); c.lineTo(AX, hy - nose); c.lineTo(bx + bw, hy); c.stroke(); c.strokeRect(bx + 4, py - eng, bw - 8, eng); c.setLineDash([]);
  const hc = hull * fr('casco');
  if (hc > 0) { R(bx, hy + hull - hc, bw, hc, '#eef0f4'); R(bx, hy + hull - hc, 5, hc, '#fff'); }
  if (hc > 10) for (let y = hy + hull - 8; y > hy + hull - hc; y -= 22) R(bx, y, bw, 3, '#cc3333');
  const tc = hull * .55 * fr('tanque');
  if (tc > 0) { R(bx + 8, hy + hull - 8 - tc, bw - 16, tc, '#5aa0e0'); R(bx + 8, hy + hull - 8 - tc, 4, tc, '#88aacc'); }
  const fm = fr('motor');
  for (let k = 0; k < 3; k++) { const ex = bx + 8 + k * 12; if (fm > k / 3) { tri(ex - 2, py - eng + 8, ex + 10, py - eng + 8, ex + 4, py - 2, fm >= (k + 1) / 3 ? '#888899' : '#666677'); R(ex, py - eng, 8, 10, '#aaaabb'); } }
  tri(bx, hy, bx + bw, hy, AX, hy - nose, `rgba(204,51,51,${.15 + .85 * fr('avionica')})`);
  const fa = fr('aleta');
  for (const poly of [[[bx, py - 30], [bx - 14, py - eng + 10], [bx, py - eng + 10]], [[bx + bw, py - 30], [bx + bw + 14, py - eng + 10], [bx + bw, py - eng + 10]]]) {
    c.fillStyle = `rgba(204,51,51,${.08 + .92 * fa})`; c.beginPath(); poly.forEach((p, i) => i ? c.lineTo(...p) : c.moveTo(...p)); c.fill();
    c.strokeStyle = oc; c.lineWidth = 1; c.stroke();
  }
  const fe = fr('escudo'); R(bx - 3, py - eng - 3, bw + 6, 8, 'rgba(255,255,255,.12)'); R(bx - 3, py - eng - 3, (bw + 6) * fe, 8, '#3a3a40'); if (fe > 0) R(bx - 3, py - eng + 3, (bw + 6) * fe, 2, '#ff8a2a');
  const fcab = fr('cabine');
  for (let k = 0; k < 3; k++) { const wy = hy + 16 + k * 20; c.strokeStyle = oc; c.lineWidth = 1.5; c.beginPath(); c.arc(AX, wy, 6, 0, 6.2832); c.stroke(); if (fcab > k / 3) circ(AX, wy, 5, '#7ac0ff'); }
  if (launch >= 3) {
    const p = launch > 6 ? 1 : (launch - 3) / 3;
    R(AX - 8, py, 16, 8 + p * 40 * (Math.random() + .5), '#ffb547'); R(AX - 4, py, 8, 4 + p * 30 * (Math.random() + .5), '#fff3b0');
    for (let i = 0; i < 2; i++) this.parts.push({ x: AX + rnd(-8, 8), y: py + 20 - dy, vx: rnd(-3, 3), vy: rnd(1, 3), l: .9, c: '#c8ccd6' });
  }
  c.restore();
  if (launch >= 0 && launch < 6) txt(String(Math.max(1, Math.ceil(6 - launch))), AX, GY - 330, 26, '#ffb547');
  txt(`Montagem · Nv ${l}`, AX, GY + 18, 11, '#ddd');
  if (this.flash[ASM] > 0) { R(AX - 70, GY - 330, 140, 330, `rgba(255,255,255,${this.flash[ASM] * .6})`); this.flash[ASM] = Math.max(0, this.flash[ASM] - .03); }
};
