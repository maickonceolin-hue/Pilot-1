'use strict';
/* Fábrica Clicker — regras do jogo (mesmas da versão Godot).
   Mina -> Fundição -> Chapas/Parafusos/Engrenagens -> ... -> foguete.
   Tudo que uma fábrica produz vai para a esteira (consumido pela próxima) ou para o estoque (para vender). */

const ITEMS = [
  { id: 'ferro', n: 'Minério de ferro', p: 1 },
  { id: 'barra', n: 'Barras de ferro', p: 3 },
  { id: 'chapa', n: 'Chapas', p: 8 },
  { id: 'parafuso', n: 'Parafusos', p: 1.2 },
  { id: 'engrenagem', n: 'Engrenagens', p: 8 },
  { id: 'tanque', n: 'Tanques', p: 30 },
  { id: 'casco', n: 'Seções de casco', p: 80 },
  { id: 'motor', n: 'Motores', p: 90 },
  { id: 'avionica', n: 'Aviônica', p: 20 },
  { id: 'aleta', n: 'Aletas estabilizadoras', p: 45 },
  { id: 'escudo', n: 'Escudos térmicos', p: 70 },
  { id: 'cabine', n: 'Cabines de comando', p: 120 },
];
const IX = {}; ITEMS.forEach((it, i) => IX[it.id] = i);
// base = custo do nível 1; rate = ciclos/s por nível; in/out = [item, quantidade] por ciclo
const F = [
  { n: 'Mina de ferro', short: 'Mina', base: 15, rate: 10, in: [], out: [['ferro', 1]] },
  { n: 'Fundição', short: 'Fundição', base: 100, rate: 4, in: [['ferro', 2]], out: [['barra', 1]] },
  { n: 'Fábrica de chapas', short: 'Chapas', base: 350, rate: 1, in: [['barra', 2]], out: [['chapa', 1]] },
  { n: 'Fábrica de parafusos', short: 'Parafusos', base: 800, rate: 0.3, in: [['barra', 1]], out: [['parafuso', 4]] },
  { n: 'Fábrica de engrenagens', short: 'Engrenagens', base: 1600, rate: 0.15, in: [['barra', 2]], out: [['engrenagem', 1]] },
  { n: 'Fábrica de tanques', short: 'Tanques', base: 3500, rate: 0.06, in: [['chapa', 3]], out: [['tanque', 1]] },
  { n: 'Fábrica de casco', short: 'Casco', base: 8000, rate: 0.06, in: [['chapa', 4], ['parafuso', 8]], out: [['casco', 1]] },
  { n: 'Fábrica de motores', short: 'Motores', base: 15000, rate: 0.04, in: [['engrenagem', 3], ['parafuso', 6], ['barra', 2]], out: [['motor', 1]] },
  { n: 'Eletrônica', short: 'Eletrônica', base: 18000, rate: 0.1, in: [['barra', 3]], out: [['avionica', 1]] },
  { n: 'Fábrica de aletas', short: 'Aletas', base: 12000, rate: 0.06, in: [['chapa', 2], ['parafuso', 4]], out: [['aleta', 1]] },
  { n: 'Escudo térmico', short: 'Escudo', base: 18000, rate: 0.05, in: [['chapa', 4], ['barra', 2]], out: [['escudo', 1]] },
  { n: 'Cabine de comando', short: 'Cabine', base: 28000, rate: 0.03, in: [['chapa', 3], ['avionica', 2]], out: [['cabine', 1]] },
  { n: 'Montagem do foguete', short: 'Montagem', base: 50000, rate: 0.2, in: [], out: [] },
];
const NF = 13, ASM = 12;
const REQ = { casco: 10, tanque: 8, motor: 6, avionica: 4, aleta: 8, escudo: 6, cabine: 3 };
const DAY_SECS = 60;      // segundos de jogo por dia (um ciclo completo de dia e noite)
const COST_K = 60, UP_K = 3, GROW = 1.15, BELT = 100;
const UPS = [
  { n: 'Ferramentas melhores', d: 'Clique x2', cost: 60, kind: 'click', v: 2 },
  { n: 'Armazém maior', d: 'Estoque máx. x2', cost: 150, kind: 'cap', v: 2 },
  { n: 'Ferramentas de aço', d: 'Clique x2', cost: 250, kind: 'click', v: 2 },
  { n: 'Martelo pneumático', d: 'Clique x2', cost: 1000, kind: 'click', v: 2 },
  { n: 'Armazém industrial', d: 'Estoque máx. x2', cost: 1500, kind: 'cap', v: 2 },
  { n: 'Eficiência I', d: 'Todas as fábricas +50%', cost: 2500, kind: 'eff', v: 1.5 },
  { n: 'Luvas hidráulicas', d: 'Clique x2', cost: 4000, kind: 'click', v: 2 },
  { n: 'Exoesqueleto', d: 'Clique x2', cost: 15000, kind: 'click', v: 2 },
  { n: 'Armazém automatizado', d: 'Estoque máx. x2', cost: 15000, kind: 'cap', v: 2 },
  { n: 'Eficiência II', d: 'Todas as fábricas +50%', cost: 25000, kind: 'eff', v: 1.5 },
  { n: 'Braço robótico', d: 'Clique x2', cost: 60000, kind: 'click', v: 2 },
  { n: 'Eficiência III', d: 'Todas as fábricas +50%', cost: 120000, kind: 'eff', v: 1.5 },
  { n: 'Ferramentas de titânio', d: 'Clique x2', cost: 250000, kind: 'click', v: 2 },
  { n: 'Ferramentas de plasma', d: 'Clique x2', cost: 1000000, kind: 'click', v: 2 },
];
const ERAS = ['Mina abandonada', 'Mina e fundição', 'Linha de produção', 'Complexo industrial', 'Rumo ao espaço'];
const SAVE_KEY = 'fabrica-clicker-celular-v3';

const S = {};   // estado do jogo (tudo aqui é salvo)
const hooks = { sfx() {}, onWin() {} };   // a interface pluga som e tela final aqui
let run, acc, prodR, consR, demR, scR, facEff, facLim;   // medidores (não precisam ser salvos)

function zeros(n, v = 0) { return Array.from({ length: n }, () => v); }
function resetState() {
  Object.assign(S, {
    money: 0, st: zeros(ITEMS.length), belt: zeros(ITEMS.length), bp: zeros(ITEMS.length, 100),
    lv: zeros(NF), ups: [], inst: { casco: 0, tanque: 0, motor: 0, avionica: 0, aleta: 0, escudo: 0, cabine: 0 },
    launch: -1, won: false, play: 0, autoSold: 0,
  });
  run = zeros(NF); acc = zeros(NF); prodR = zeros(ITEMS.length); consR = zeros(ITEMS.length);
  demR = zeros(ITEMS.length); scR = zeros(ITEMS.length, 1); facEff = zeros(NF, 1); facLim = zeros(NF, '');
}

// ---------- regras ----------
const stageOf = l => l < 1 ? -1 : l < 5 ? 0 : l < 15 ? 1 : l < 30 ? 2 : 3;   // evoluções visuais: níveis 1, 5, 15, 30
const prodUps = k => S.ups.reduce((a, i) => UPS[i].kind === k ? a * UPS[i].v : a, 1);
const clickPow = () => prodUps('click');
const clickUpgrades = () => S.ups.filter(i => UPS[i].kind === 'click').length;
const capMax = () => 100 * prodUps('cap');
const effMult = () => prodUps('eff');
const stMult = f => Math.pow(2, Math.max(0, stageOf(S.lv[f])));           // cada evolução do prédio dobra a produção
const rateOf = f => S.lv[f] * F[f].rate * effMult() * stMult(f);
const clickCycles = f => clickPow() + (S.lv[f] > 0 ? rateOf(f) * 0.03 * clickUpgrades() : 0);
const upCost = i => UPS[i].cost * UP_K;
const fcost = f => Math.ceil(F[f].base * (f === 0 ? 1 : COST_K) * Math.pow(GROW, S.lv[f]));
const isUnlocked = f => f === 0 || S.lv[f - 1] >= 1 || S.lv[f] >= 1;
function hasConsumer(i) {
  const id = ITEMS[i].id;
  for (let k = 0; k < NF; k++) if (S.lv[k] >= 1 && F[k].in.some(a => a[0] === id)) return true;
  return S.lv[ASM] >= 1 && id in REQ;
}
const rocketDone = () => Object.keys(REQ).every(k => S.inst[k] >= REQ[k] - 1e-6);
const beltCap = i => Math.max(BELT, 3 * Math.max(demR[i], prodR[i]));   // a esteira cresce com o fluxo

function emit(i, amt) {
  let toBelt = hasConsumer(i) ? amt * S.bp[i] / 100 : 0;
  toBelt = Math.min(toBelt, beltCap(i) - S.belt[i]);
  S.belt[i] += toBelt;
  const total = S.st[i] + amt - toBelt;
  const over = Math.max(0, total - capMax());        // estoque cheio: o excedente é vendido sozinho
  S.st[i] = Math.max(0, Math.min(capMax(), total));
  if (over > 0) { S.money += over * ITEMS[i].p; S.autoSold += over * ITEMS[i].p; }
}
function installOne() {   // instala 1 peça (a mais atrasada que já chegou pela esteira)
  let best = '', bestNeed = -1;
  for (const k in REQ) {
    if (S.inst[k] < REQ[k] - 1e-6 && S.belt[IX[k]] >= 1) {
      const need = (REQ[k] - S.inst[k]) / REQ[k];
      if (need > bestNeed) { bestNeed = need; best = k; }
    }
  }
  if (!best) return '';
  S.belt[IX[best]] -= 1;
  S.inst[best] = Math.min(REQ[best], S.inst[best] + 1);
  return best;
}
function work(f, c) {    // ciclos manuais (clique)
  if (f === ASM) { let n = 0; while (n < c && installOne()) n++; return n; }
  const d = F[f];
  for (const a of d.in) c = Math.min(c, S.belt[IX[a[0]]] / a[1]);
  if (c <= 1e-9) return 0;
  for (const a of d.in) S.belt[IX[a[0]]] -= c * a[1];
  for (const a of d.out) emit(IX[a[0]], c * a[1]);
  return c;
}
function partNeeded(id) {   // a peça (ou algo que a usa) ainda é necessária para terminar o foguete?
  if (id in REQ && S.inst[id] < REQ[id] - 1e-6) return true;
  for (let f = 0; f < NF; f++) for (const a of F[f].in) if (a[0] === id)
    for (const o of F[f].out) if (o[0] in REQ && partNeeded(o[0])) return true;
  return false;
}
function factoryIdle(f) {   // fábrica de peça do foguete que já cumpriu sua parte fica em espera
  if (f === ASM || S.lv[ASM] < 1 || S.lv[f] < 1 || !F[f].out.length) return false;
  for (const o of F[f].out) if (!(o[0] in REQ) || partNeeded(o[0])) return false;
  return true;
}

function step(dt) {
  if (!(dt > 0)) return;   // quadro sem tempo decorrido: nada a fazer (evita 0/0)
  S.play += dt;
  const n = ITEMS.length;
  const prodNow = zeros(n), consNow = zeros(n), dem = zeros(n);
  const want = [];
  for (let f = 0; f < NF; f++) {
    want.push(S.lv[f] >= 1 && f !== ASM && !factoryIdle(f) ? Math.max(0, rateOf(f) * dt) : 0);
    for (const a of F[f].in) dem[IX[a[0]]] += want[f] * a[1];
  }
  const asmDem = {};
  if (S.lv[ASM] >= 1) {   // a montagem pede as peças que faltam, repartidas conforme o que falta de cada uma
    let totalLeft = 0;
    for (const k in REQ) totalLeft += Math.max(0, REQ[k] - S.inst[k]);
    if (totalLeft > 1e-6) {
      const w = rateOf(ASM) * dt;
      for (const k in REQ) {
        const left = Math.max(0, REQ[k] - S.inst[k]);
        const d = Math.min(left, w * left / totalLeft);
        asmDem[k] = d; dem[IX[k]] += d;
      }
    }
  }
  const sc = dem.map((v, i) => v > S.belt[i] ? S.belt[i] / v : 1);
  for (let f = 0; f < NF; f++) {
    if (S.lv[f] < 1) { run[f] = 0; facEff[f] = 1; facLim[f] = ''; continue; }
    let did = 0, eff = 1, lim = '';
    if (factoryIdle(f)) { run[f] = 0; facEff[f] = 1; facLim[f] = 'peça completa · em espera'; continue; }
    if (f === ASM) {
      let wanted = 0; const names = [];
      for (const k in asmDem) {
        const take = asmDem[k] * sc[IX[k]];
        wanted += asmDem[k];
        if (take > 0) {
          S.belt[IX[k]] = Math.max(0, S.belt[IX[k]] - take);
          S.inst[k] = Math.min(REQ[k], S.inst[k] + take);
          consNow[IX[k]] += take; did += take;
        }
        if (sc[IX[k]] < 0.98) names.push(ITEMS[IX[k]].n);
      }
      if (wanted > 0) { eff = did / wanted; lim = eff < 0.98 ? names.join(', ') : ''; }
    } else {
      let s = 1, worst = -1;
      for (const a of F[f].in) if (sc[IX[a[0]]] < s) { s = sc[IX[a[0]]]; worst = IX[a[0]]; }
      did = want[f] * s; eff = s;
      if (s < 0.98 && worst >= 0) lim = ITEMS[worst].n;
      if (did > 1e-12) {
        for (const a of F[f].in) { S.belt[IX[a[0]]] = Math.max(0, S.belt[IX[a[0]]] - did * a[1]); consNow[IX[a[0]]] += did * a[1]; }
        for (const a of F[f].out) { emit(IX[a[0]], did * a[1]); prodNow[IX[a[0]]] += did * a[1]; }
      } else did = 0;
    }
    run[f] = did > 1e-9 ? 0.4 : Math.max(0, run[f] - dt);
    facEff[f] += (eff - facEff[f]) * Math.min(1, dt / 1);
    facLim[f] = lim;
  }
  const a2 = Math.min(1, dt / 1.5);
  for (let i = 0; i < n; i++) {
    prodR[i] += (prodNow[i] / dt - prodR[i]) * a2;
    consR[i] += (consNow[i] / dt - consR[i]) * a2;
    demR[i] += (dem[i] / dt - demR[i]) * a2;
    scR[i] += ((dem[i] > 0 ? sc[i] : 1) - scR[i]) * a2;
  }
  if (S.launch < 0 && rocketDone()) { S.launch = 0; hooks.sfx('stage'); }
  if (S.launch >= 0) {
    S.launch += dt;
    if (S.launch > 9 && !S.won) { S.won = true; hooks.sfx('win'); hooks.onWin(); }
  }
}
// diagnóstico: o consumo pedido é maior que a produção E a esteira não tem estoque para cobrir
const itemShort = i => demR[i] > 0.05 && prodR[i] < demR[i] * 0.97 && scR[i] < 0.98;
const itemSurplus = i => hasConsumer(i) && S.belt[i] >= beltCap(i) * 0.95 && !itemShort(i);
function bottleneck() { for (let i = 0; i < ITEMS.length; i++) if (itemShort(i)) return i; return -1; }

function tod() { return (6 + 24 * (S.play % DAY_SECS) / DAY_SECS) % 24; }     // o dia começa às 06:00
function clock() { const h = tod(); return String(Math.floor(h)).padStart(2, '0') + ':' + String(Math.floor((h % 1) * 60)).padStart(2, '0'); }
const day = () => Math.floor(S.play / DAY_SECS) + 1;

function sell(i) { const v = S.st[i] * ITEMS[i].p; if (v > 0) { S.money += v; S.st[i] = 0; hooks.sfx('sell'); } return v; }
function buyLevel(f) { const c = fcost(f); if (S.money >= c && isUnlocked(f)) { S.money -= c; S.lv[f]++; hooks.sfx('buy'); save(); return true; } return false; }
function buyUp(i) { if (!S.ups.includes(i) && S.money >= upCost(i)) { S.money -= upCost(i); S.ups.push(i); hooks.sfx('buy'); save(); } }
function clickFactory(f) {   // devolve o texto flutuante ('' = nada)
  if (f === 0) { const n0 = clickCycles(0); emit(0, n0); return '+' + fmt(n0) + ' ferro'; }
  if (S.lv[f] < 1) return '';
  const n = work(f, clickCycles(f));
  if (n <= 0) return 'sem material';
  return '+' + fmt(f === ASM ? n : n * F[f].out[0][1]);
}
function era() {
  let h = -1; for (let i = 0; i < NF; i++) if (S.lv[i] > 0) h = i;
  return h < 1 ? 0 : h <= 2 ? 1 : h <= 4 ? 2 : h <= 9 ? 3 : 4;
}
function fmt(n) {
  if (n < 1000) return (n < 10 && n % 1 > 0) ? n.toFixed(1) : String(Math.floor(n));
  if (n < 1e6) return (n / 1e3).toFixed(1) + 'K';
  if (n < 1e9) return (n / 1e6).toFixed(1) + 'M';
  return (n / 1e9).toFixed(1) + 'B';
}
function rateText(f) {
  const d = F[f], per = S.lv[f] > 0 ? rateOf(f) : d.rate;
  if (f === ASM) return 'instala ' + per.toFixed(2) + ' peças/s';
  const s = l => l.map(a => fmt(a[1] * per) + ' ' + ITEMS[IX[a[0]]].n.toLowerCase()).join(' + ');
  return (d.in.length ? s(d.in) + ' → ' : '') + s(d.out) + ' /s';
}

// ---------- save ----------
function save() {
  try { localStorage.setItem(SAVE_KEY, JSON.stringify({ ver: 3, S, t: Date.now() })); } catch (e) { }
}
function load() {
  try {
    const d = JSON.parse(localStorage.getItem(SAVE_KEY) || 'null');
    if (!d || d.ver !== 3) return;
    const s = d.S;
    S.money = +s.money || 0;
    for (const k of ['st', 'belt', 'bp']) (s[k] || []).forEach((v, i) => { if (i < S[k].length) S[k][i] = +v; });
    (s.lv || []).forEach((v, i) => { if (i < NF) S.lv[i] = v | 0; });
    S.ups = (s.ups || []).map(v => v | 0);
    for (const k in S.inst) S.inst[k] = +((s.inst || {})[k]) || 0;
    S.launch = s.launch == null ? -1 : +s.launch; S.won = !!s.won; S.play = +s.play || 0;
    const away = Math.min(600, (Date.now() - d.t) / 1000);      // progresso offline: até 10 min
    if (away > 10) { const keep = S.play; const hs = hooks.sfx; hooks.sfx = () => { }; for (let i = 0; i < away; i++) step(1); hooks.sfx = hs; S.play = keep; }
  } catch (e) { }
}
resetState();
