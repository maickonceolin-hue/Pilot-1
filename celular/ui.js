'use strict';
/* Interface do celular: painéis, toque/arrastar no cenário, som e laço principal. */

// ---------- som (sintetizado no navegador, sem arquivos) ----------
let AC = null, muted = false;
try { muted = localStorage.getItem('fabrica-mudo') === '1'; } catch (e) { }
function ac() {
  if (!AC) { try { AC = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { } }
  if (AC && AC.state === 'suspended') AC.resume();
  return AC;
}
function tone(f0, f1, dur, vol, delay = 0, type = 'sine') {
  const t0 = AC.currentTime + delay, o = AC.createOscillator(), g = AC.createGain();
  o.type = type; o.frequency.setValueAtTime(f0, t0); o.frequency.linearRampToValueAtTime(f1, t0 + dur);
  g.gain.setValueAtTime(0, t0); g.gain.linearRampToValueAtTime(vol, t0 + .004); g.gain.exponentialRampToValueAtTime(.0005, t0 + dur);
  o.connect(g).connect(AC.destination); o.start(t0); o.stop(t0 + dur + .02);
}
function noise(dur, vol, fc, fc2, delay = 0) {
  const n = Math.floor(AC.sampleRate * dur), b = AC.createBuffer(1, n, AC.sampleRate), d = b.getChannelData(0);
  for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
  const t0 = AC.currentTime + delay, s = AC.createBufferSource(), f = AC.createBiquadFilter(), g = AC.createGain();
  s.buffer = b; f.type = 'lowpass'; f.frequency.setValueAtTime(fc, t0); f.frequency.linearRampToValueAtTime(fc2, t0 + dur);
  g.gain.setValueAtTime(vol, t0); g.gain.exponentialRampToValueAtTime(.0005, t0 + dur);
  s.connect(f).connect(g).connect(AC.destination); s.start(t0);
}
const SFX = {
  click() { tone(190, 90, .12, .5); noise(.05, .5, 3500, 3500); tone(1250, 1100, .09, .15); },
  buy() { tone(660, 660, .1, .3); tone(990, 990, .22, .3, .07); tone(1980, 1980, .2, .08, .07); },
  sell() { tone(1200, 1500, .08, .25); tone(1800, 1800, .18, .2, .06); },
  stage() { tone(80, 50, .3, .6); [523, 659, 784, 1047].forEach((f, i) => tone(f, f, .3, .28, .09 * i)); tone(1568, 1568, .5, .18, .36); },
  launch() { noise(3, .9, 500, 2500); tone(45, 90, 3, .4); noise(.4, .25, 4000, 4000); },
  win() { [523, 659, 784, 1047, 784, 1047, 1319].forEach((f, i) => tone(f, f, .5, .25, .15 * i)); [1047, 1319, 1568].forEach(f => tone(f, f, 1, .2, 1.05)); },
};
let lastClickSfx = 0;
hooks.sfx = n => {
  if (muted || !ac()) return;
  if (n === 'click') { const now = performance.now(); if (now - lastClickSfx < 70) return; lastClickSfx = now; }
  try { SFX[n](); } catch (e) { }
};

// ---------- DOM ----------
const $ = id => document.getElementById(id);
const el = (tag, cls, html) => { const e = document.createElement(tag); if (cls) e.className = cls; if (html != null) e.innerHTML = html; return e; };
const money = n => '$' + fmt(n);

const facEls = [], itemEls = [], upEls = [], rocEls = {};
function buildUI() {
  const pf = $('p-fab');
  F.forEach((f, i) => {
    const b = el('button', 'card fac', `<div class="row"><b>${f.n} <span class="nv"></span></b><span class="cost"></span></div><small class="rate"></small><div class="bar"><i></i></div><small class="stat"></small>`);
    b.onclick = () => buyLevel(i);
    pf.appendChild(b);
    facEls.push({ b, nv: b.querySelector('.nv'), cost: b.querySelector('.cost'), rate: b.querySelector('.rate'), bar: b.querySelector('.bar i'), stat: b.querySelector('.stat') });
  });
  const ps = $('stock');
  ITEMS.forEach((it, i) => {
    const d = el('div', 'card item', `<div class="top"><b>${it.n}</b><span class="nums"></span></div><div class="nums flow"></div>
      <div class="sellrow"><button class="btn sell">Vender</button><input type="range" min="0" max="100" step="5"><span class="pct"></span></div>`);
    const sl = d.querySelector('input'), sell_ = d.querySelector('.sell');
    sell_.onclick = () => sell(i);
    sl.oninput = () => { S.bp[i] = +sl.value; };
    ps.appendChild(d);
    itemEls.push({ d, nums: d.querySelector('.top .nums'), flow: d.querySelector('.flow'), sell: sell_, sl, pct: d.querySelector('.pct'), row: d.querySelector('.sellrow') });
  });
  const pu = $('p-upg');
  pu.appendChild(el('div', 'h', 'Todas as melhorias (somem quando compradas)'));
  UPS.forEach((u, i) => {
    const b = el('button', 'card up', `<div class="row"><b>${u.n}</b><span class="cost"></span></div><small>${u.d}</small>`);
    b.onclick = () => buyUp(i); pu.appendChild(b);
    upEls.push({ b, cost: b.querySelector('.cost') });
  });
  pu.appendChild(el('div', 'okc', '')).id = 'upempty';
  const pr = $('p-roc');
  pr.appendChild(el('div', 'h', 'Peças do foguete'));
  for (const k in REQ) {
    const d = el('div', 'rq', `<div class="row"><span>${ITEMS[IX[k]].n}</span><b></b></div><div class="bar"><i></i></div>`);
    pr.appendChild(d); rocEls[k] = { v: d.querySelector('b'), bar: d.querySelector('.bar i') };
  }
  const rm = el('small', '', ''); rm.id = 'rmsg'; rm.style.color = 'var(--dim)'; pr.appendChild(rm);
}
function syncSliders() { itemEls.forEach((e, i) => e.sl.value = S.bp[i]); }

let uiT = 0;
function refresh() {
  $('day').textContent = `Dia ${day()} · ${clock()}`;
  $('money').textContent = '💰 ' + money(S.money);
  $('clickinfo').textContent = 'Clique: +' + fmt(clickPow());
  $('era').textContent = (S.lv[0] >= 1 && era() === 0) ? 'Mina em funcionamento' : ERAS[era()];
  F.forEach((f, i) => {
    const e = facEls[i], c = fcost(i), u = isUnlocked(i), built = S.lv[i] > 0;
    e.b.style.display = u ? '' : 'none'; if (!u) return;
    e.nv.textContent = built ? `· Nv ${S.lv[i]}` : (i ? '(desbloquear)' : '(comprar)');
    e.cost.textContent = money(c); e.b.disabled = S.money < c;
    e.rate.textContent = rateText(i);
    e.bar.parentElement.style.display = built ? '' : 'none'; e.stat.style.display = built ? '' : 'none';
    if (built) {
      const eff = Math.max(0, Math.min(1, facEff[i])), idle = factoryIdle(i);
      e.bar.style.width = (idle ? 100 : eff * 100) + '%'; e.bar.style.background = eff > .9 || idle ? 'var(--ok)' : eff > .5 ? 'var(--warn)' : 'var(--bad)';
      e.stat.textContent = idle ? '● em espera: peças desta fábrica já completas' : facLim[i] ? `● ${Math.round(eff * 100)}% · falta: ${facLim[i]}` : `● ${Math.round(eff * 100)}% · trabalhando`;
      e.b.classList.toggle('low', !idle && eff < .7);
    }
  });
  const bn = bottleneck(), dg = $('diag');
  if (bn >= 0) { dg.textContent = `Gargalo: ${ITEMS[bn].n} — quem depende dele pede ${demR[bn] > .05 ? fmt(demR[bn]) : 'mais'}/s e só recebe ${fmt(consR[bn])}/s. Melhore quem produz esse item.`; dg.className = 'bad'; }
  else { dg.textContent = 'Sem gargalos: a produção está fluindo.'; dg.className = 'okc'; }
  ITEMS.forEach((it, i) => {
    const e = itemEls[i], pf = F.findIndex(d => d.out.some(a => a[0] === it.id)), vis = (pf >= 0 && S.lv[pf] >= 1) || S.st[i] >= 1;
    e.d.style.display = vis ? '' : 'none'; if (!vis) return;
    const hc = hasConsumer(i), full = S.st[i] >= capMax() - .5;
    e.nums.textContent = `estoque ${Math.floor(S.st[i])}/${fmt(capMax())}${full ? ' · AUTO-VENDA' : ''}`;
    let flow = '▲ produz ' + fmt(prodR[i]) + '/s'; let cls = 'okc';
    if (hc) flow += '   ▼ consome ' + fmt(consR[i]) + '/s   esteira ' + Math.floor(S.belt[i]) + '/' + Math.floor(beltCap(i));
    if (itemShort(i)) { flow += '   ● GARGALO: quem consome está esperando'; cls = 'bad'; }
    else if (itemSurplus(i)) { flow += '   ● sobrando (esteira cheia)'; cls = 'warnc'; }
    e.flow.textContent = flow; e.flow.className = 'nums flow ' + cls;
    e.sell.textContent = 'Vender ' + money(S.st[i] * it.p); e.sell.disabled = S.st[i] < 1;
    e.sl.style.visibility = hc ? '' : 'hidden'; e.pct.style.visibility = hc ? '' : 'hidden';
    if (document.activeElement !== e.sl) e.sl.value = S.bp[i];
    e.pct.textContent = `${S.bp[i]}% → esteira`;
  });
  let left = 0;
  UPS.forEach((u, i) => {
    const e = upEls[i], own = S.ups.includes(i);
    e.b.style.display = own ? 'none' : ''; if (own) return; left++;
    e.cost.textContent = money(upCost(i)); e.b.disabled = S.money < upCost(i);
  });
  $('upempty').textContent = left ? '' : '✔ Todas as melhorias compradas!';
  for (const k in REQ) { rocEls[k].v.textContent = `${Math.floor(S.inst[k] + 1e-6)} / ${REQ[k]}`; rocEls[k].bar.style.width = 100 * S.inst[k] / REQ[k] + '%'; }
  $('rmsg').textContent = S.lv[ASM] < 1 ? 'Desbloqueie a Montagem do foguete (em Fábricas) para instalar as peças.' : S.launch >= 0 ? 'Foguete completo!' : 'A montagem instala as peças que chegarem pela esteira.';
}
function showEnd() {
  $('endtxt').textContent = `Foram ${day()} dias de trabalho (${Math.floor(S.play / 60)} min ${Math.floor(S.play % 60)} s).`;
  $('end').hidden = false;
}
hooks.onWin = showEnd;
function newGame() { resetState(); Scene.reset(); syncSliders(); $('end').hidden = true; save(); Scene.focus(340); }

// ---------- menus e abas ----------
function setupControls() {
  $('tabs').onclick = e => {
    const t = e.target.closest('button'); if (!t) return;
    document.querySelectorAll('#tabs button').forEach(b => b.classList.toggle('on', b === t));
    document.querySelectorAll('.panel').forEach(p => p.classList.toggle('on', p.id === 'p-' + t.dataset.tab));
    $('panels').scrollTop = 0;
  };
  $('sellall').onclick = () => ITEMS.forEach((_, i) => sell(i));
  $('menubtn').onclick = e => { e.stopPropagation(); $('menu').hidden = !$('menu').hidden; };
  document.addEventListener('pointerdown', e => { if (!e.target.closest('#menu') && e.target.id !== 'menubtn') $('menu').hidden = true; });
  const setSnd = () => { $('snd').textContent = muted ? '🔇 Som: desligado' : '🔊 Som: ligado'; };
  $('snd').onclick = () => { muted = !muted; try { localStorage.setItem('fabrica-mudo', muted ? '1' : '0'); } catch (e) { } setSnd(); ac(); };
  setSnd();
  $('how').onclick = () => { $('howbox').hidden = false; $('menu').hidden = true; };
  $('howclose').onclick = () => { $('howbox').hidden = true; try { localStorage.setItem('fabrica-how', '1'); } catch (e) { } };
  $('reset').onclick = () => { $('menu').hidden = true; if (confirm('Apagar todo o progresso?')) newGame(); };
  $('again').onclick = newGame;
  $('cam').onclick = e => { const b = e.target.closest('button'); if (b) Scene.focus(+b.dataset.x); };
}

// ---------- toque e arrastar no cenário ----------
function setupInput() {
  const cv = $('c'); let down = null;
  cv.addEventListener('pointerdown', e => {
    ac(); cv.setPointerCapture(e.pointerId);
    down = { x: e.clientX, y: e.clientY, cam: Scene.camX, moved: false, id: e.pointerId };
    Scene.camTarget = null;
  });
  cv.addEventListener('pointermove', e => {
    if (!down || e.pointerId !== down.id) return;
    const dx = e.clientX - down.x;
    if (Math.abs(dx) > 8) down.moved = true;
    if (down.moved) { Scene.camX = down.cam - dx / Scene.scale; Scene.clampCam(); $('hint').style.opacity = 0; }
  });
  const end = e => {
    if (!down || e.pointerId !== down.id) return;
    if (!down.moved && e.type === 'pointerup') {
      const r = cv.getBoundingClientRect(), [wx, wy] = Scene.toWorld(e.clientX - r.left, e.clientY - r.top);
      Scene.tap(wx, wy);
    }
    down = null;
  };
  cv.addEventListener('pointerup', end); cv.addEventListener('pointercancel', end);
  cv.addEventListener('contextmenu', e => e.preventDefault());
}

// ---------- laço principal ----------
let last = 0, saveT = 0, hiddenAt = 0;
function frame(now) {
  const dt = Math.min(.1, (now - (last || now)) / 1000); last = now;
  step(dt); Scene.update(dt); Scene.draw();
  uiT += dt; if (uiT > .2) { uiT = 0; refresh(); }
  saveT += dt; if (saveT > 5) { saveT = 0; save(); }
  requestAnimationFrame(frame);
}
document.addEventListener('visibilitychange', () => {
  if (document.hidden) { hiddenAt = Date.now(); save(); return; }
  if (hiddenAt) {   // voltou para o app: a fábrica trabalhou enquanto isso (até 10 min)
    const away = Math.min(600, (Date.now() - hiddenAt) / 1000), keep = S.play, hs = hooks.sfx;
    if (away > 5) { hooks.sfx = () => { }; for (let i = 0; i < away; i++) step(1); hooks.sfx = hs; S.play = keep; }
    hiddenAt = 0; last = 0;
  }
});
window.addEventListener('pagehide', save);
window.addEventListener('resize', () => Scene.resize());
window.addEventListener('orientationchange', () => setTimeout(() => Scene.resize(), 250));

function start() {
  load(); buildUI(); syncSliders(); setupControls(); setupInput();
  Scene.prepare(); Scene.resize(); Scene.reset(); Scene.lastSt = S.lv.map(stageOf);
  Scene.focus(S.lv[1] >= 1 ? 960 : 340); Scene.camX = Scene.camTarget != null ? Scene.camTarget : Scene.camX; Scene.camTarget = null; Scene.clampCam();
  if (S.won) showEnd();
  try { if (!localStorage.getItem('fabrica-how')) $('howbox').hidden = false; } catch (e) { }
  setTimeout(() => { $('hint').style.opacity = 0; }, 7000);
  refresh(); requestAnimationFrame(frame);
  if ('serviceWorker' in navigator && location.protocol.startsWith('http')) navigator.serviceWorker.register('sw.js').catch(() => { });
}
Scene.init($('c'), start);
