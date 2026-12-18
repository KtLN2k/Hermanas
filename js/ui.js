// DOM interface: dialogue, choices, toasts, banners, fades, HUD and panels. All text is Hebrew, RTL.
import { input, onPress } from './input.js';
import { sfx } from './audio.js';
import { E } from './engine.js';
import { settings } from './state.js';
import * as art from './art.js';

const $ = (id) => document.getElementById(id);
export const UI = { dialogOpen: false, panelOpen: false, speaker: null, typing: false };

// ---------- portraits ----------
const portraitCache = {};
function drawnPortrait(kind) {
  if (portraitCache[kind]) return portraitCache[kind];
  const c = document.createElement('canvas');
  c.width = c.height = 160;
  const g = c.getContext('2d');
  const grd = g.createRadialGradient(80, 70, 10, 80, 80, 90);
  grd.addColorStop(0, '#6b58c4'); grd.addColorStop(1, '#2a1f63');
  g.fillStyle = grd; g.fillRect(0, 0, 160, 160);
  g.translate(80, 140);
  const t = 0.3;
  if (kind === 'nona') { g.scale(1.9, 1.9); g.translate(0, 8); art.nona(g, {}, t); }
  else if (kind === 'lili' || kind === 'lili_weak') { g.scale(2.2, 2.2); g.translate(0, 0); art.lili(g, { weak: kind === 'lili_weak' }, t); }
  else if (kind === 'cat') { g.scale(2.6, 2.6); g.translate(10, -4); art.cat(g, {}, t); }
  else if (kind === 'bouncer' || kind === 'blanky' || kind === 'puff' || kind === 'feathery') { g.scale(1.8, 1.8); g.translate(0, -6); art.creature(g, kind, t, { calm: true }); }
  else if (kind === 'neighbor' || kind === 'shop' || kind === 'baker' || kind === 'gardener') {
    g.translate(0, -60);
    g.fillStyle = '#ffcf6a'; g.beginPath(); g.arc(0, 0, 60, 0, 7); g.fill();
    g.fillStyle = '#4a2f6a'; g.beginPath(); g.arc(0, -12, 20, 0, 7); g.fill();
    g.beginPath(); g.ellipse(0, 40, 34, 36, 0, Math.PI, 0); g.fill();
    if (kind === 'baker') { g.fillStyle = '#fff'; g.beginPath(); g.ellipse(0, -36, 22, 12, 0, 0, 7); g.fill(); }
    if (kind === 'shop') { g.fillStyle = '#ffd76a'; g.fillRect(24, 0, 12, 16); }
  } else if (kind === 'narrator') {
    g.fillStyle = '#ffd76a'; g.translate(0, -60);
    const s = (r1, r2) => { g.beginPath(); for (let i = 0; i < 10; i++) { const r = i % 2 ? r2 : r1, a = i * Math.PI / 5 - Math.PI / 2; g.lineTo(Math.cos(a) * r, Math.sin(a) * r); } g.closePath(); g.fill(); };
    s(36, 16);
  }
  portraitCache[kind] = c.toDataURL();
  return portraitCache[kind];
}

export const SPEAKERS = {
  abigail: { name: 'אביגיל', img: '' },
  arbel: { name: 'ארבל', img: '' },
  aviya: { name: 'אביה', img: '' },
  dudidu: { name: 'דודידו', img: '' },
  nona: { name: 'נונה כרית', draw: 'nona' },
  lili: { name: 'לילי הכוכבית', draw: 'lili' },
  lili_weak: { name: 'לילי הכוכבית', draw: 'lili_weak' },
  neighbor: { name: 'השכנה', draw: 'neighbor' },
  shop: { name: 'המוכרת בחנות הפנסים', draw: 'shop' },
  baker: { name: 'האופה', draw: 'baker' },
  cat: { name: 'פתיתה', draw: 'cat' },
  narrator: { name: '', draw: 'narrator' },
  bouncer: { name: 'כרית קופצת', draw: 'bouncer' },
  blanky: { name: 'שמיכי', draw: 'blanky' },
  puff: { name: 'פור־פור', draw: 'puff' },
};

// ---------- dialogue ----------
let advance = null;
let typing = null;
onPress((a) => {
  if (!UI.dialogOpen) return;
  if (a === 'action' || a === 'jump') { tapDialog(); input.pressed.delete(a); }
  if (choiceKeys && /^sis[123]$/.test(a)) { choiceKeys(+a[3] - 1); }
});

function tapDialog() {
  if (typing) { typing.finish(); return; }
  if (advance) { const f = advance; advance = null; f(); }
}

export function initDialog() {
  $('dialog').addEventListener('pointerdown', (e) => {
    if (e.target.closest('#dlg-choices button')) return;
    e.preventDefault();
    tapDialog();
  });
}

function setSpeaker(who) {
  const sp = SPEAKERS[who] || { name: who || '' };
  $('dlg-name').textContent = sp.name || '';
  const p = $('dlg-portrait');
  if (who === 'narrator' || !who) { p.classList.add('none'); return; }
  p.classList.remove('none');
  p.style.backgroundImage = `url(${sp.img || drawnPortrait(sp.draw)})`;
}

function typeText(text) {
  const el = $('dlg-text');
  el.textContent = '';
  UI.typing = true;
  return new Promise((res) => {
    let i = 0, done = false;
    const speed = 28; // chars per second * ~1.5
    const iv = setInterval(() => {
      if (done) return;
      i += 2;
      el.textContent = text.slice(0, i);
      if (i % 6 === 0) sfx('blip');
      if (i >= text.length) finish();
    }, 1000 / speed);
    function finish() { done = true; clearInterval(iv); el.textContent = text; typing = null; UI.typing = false; res(); }
    typing = { finish };
  });
}

export async function say(who, text) {
  UI.dialogOpen = true;
  $('dialog').classList.remove('hidden');
  $('dlg-choices').innerHTML = '';
  $('dlg-next').style.visibility = 'hidden';
  setSpeaker(who);
  UI.speaker = who;
  await typeText(text);
  $('dlg-next').style.visibility = 'visible';
  await new Promise((res) => { advance = res; });
}

let choiceKeys = null;
export async function choice(who, text, options) {
  UI.dialogOpen = true;
  $('dialog').classList.remove('hidden');
  $('dlg-next').style.visibility = 'hidden';
  setSpeaker(who);
  UI.speaker = who;
  const box = $('dlg-choices');
  box.innerHTML = '';
  await typeText(text);
  return new Promise((res) => {
    const pick = (i) => { choiceKeys = null; box.innerHTML = ''; sfx('blip'); res(i); };
    options.forEach((o, i) => {
      const b = document.createElement('button');
      b.textContent = (!input.touch ? `${i + 1}. ` : '') + o;
      b.addEventListener('pointerdown', (e) => { e.preventDefault(); e.stopPropagation(); pick(i); });
      box.appendChild(b);
    });
    choiceKeys = (i) => { if (i < options.length) pick(i); };
  });
}

export function closeDialog() {
  UI.dialogOpen = false;
  UI.speaker = null;
  $('dialog').classList.add('hidden');
}

// ---------- toast / banner / fade ----------
let toastT = null;
export function toast(msg, ms = 2200) {
  const t = $('toast');
  t.textContent = msg;
  t.classList.add('show');
  clearTimeout(toastT);
  toastT = setTimeout(() => t.classList.remove('show'), ms);
}

export function banner(title, sub = '', ms = 2600) {
  const b = $('banner');
  b.innerHTML = '';
  b.append(title);
  if (sub) { const s = document.createElement('small'); s.textContent = sub; b.append(s); }
  b.classList.add('on');
  return new Promise((r) => setTimeout(() => { b.classList.remove('on'); setTimeout(r, 700); }, ms));
}

export function fade(on, ms = 600) {
  const f = $('fade');
  f.style.transitionDuration = ms + 'ms';
  f.classList.toggle('on', on);
  return new Promise((r) => setTimeout(r, ms + 30));
}

// ---------- settings that affect CSS ----------
export function applySettings() {
  document.documentElement.style.setProperty('--ts', settings.textSize);
  document.documentElement.style.setProperty('--bs', settings.buttons);
}

// ---------- HUD ----------
export function showHUD(on) { $('hud').classList.toggle('hidden', !on); }

// portraits are drawn in code at start-up (chars.js); hook them up everywhere
export function setPortraits(map) {
  for (const [k, url] of Object.entries(map)) if (SPEAKERS[k]) SPEAKERS[k].img = url;
  const d = document.querySelector('#btn-dudidu img');
  if (d) d.src = map.dudidu;
}

export function buildSisterButtons(onPick) {
  const box = $('sisters');
  box.innerHTML = '';
  ['abigail', 'arbel', 'aviya'].forEach((k, i) => {
    const b = document.createElement('button');
    b.className = 'sis';
    b.id = 'sis-' + k;
    b.style.backgroundImage = `url(${SPEAKERS[k].img})`;
    b.innerHTML = `<span class="key">${i + 1}</span><span class="hpbar"><i></i></span><span class="lvl"></span>`;
    b.setAttribute('aria-label', SPEAKERS[k].name);
    b.addEventListener('pointerdown', (e) => { e.preventDefault(); e.stopPropagation(); onPick(k); });
    box.appendChild(b);
  });
}

export function updateHUD(G) {
  const s = G.state;
  $('area-name').textContent = G.map ? G.map.name : '';
  $('weather').textContent = G.weatherName || '';
  $('sparkle-count').textContent = s.sparkles;
  $('quest-line').textContent = G.questLine();
  for (const k of ['abigail', 'arbel', 'aviya']) {
    const b = $('sis-' + k);
    if (!b) continue;
    const st = s.sisters[k];
    b.classList.toggle('active', s.active === k);
    b.classList.toggle('busy', G.isBusy(k) && s.active !== k);
    b.querySelector('.hpbar i').style.width = Math.max(0, (st.hp / st.maxHp) * 100) + '%';
    b.querySelector('.lvl').textContent = st.lvl;
  }
  const pw = $('btn-power');
  const powerName = G.powerName();
  pw.querySelector('.lbl').textContent = powerName || 'כוח';
  pw.classList.toggle('locked', !powerName);
  $('btn-dudidu').classList.toggle('hidden', !s.dudidu);
}

export function setActionLabel(label, glow) {
  const b = $('btn-action');
  b.querySelector('.lbl').textContent = label || 'פעולה';
  b.classList.toggle('glow', !!glow);
}
export function setPowerGlow(on) { $('btn-power').classList.toggle('glow', !!on); }
export function setDudiduPing(on) { $('btn-dudidu').classList.toggle('ping', !!on); }

// ---------- panels ----------
let panelClose = null;
export function openPanel(title, tabs, render, onClose) {
  UI.panelOpen = true;
  $('panel').classList.remove('hidden');
  $('panel-title').textContent = title;
  const tabBox = $('panel-tabs');
  tabBox.innerHTML = '';
  const content = $('panel-content');
  let current = 0;
  const show = (i) => {
    current = i;
    [...tabBox.children].forEach((b, j) => b.classList.toggle('on', i === j));
    content.innerHTML = '';
    render(content, tabs ? tabs[i] : null, () => show(current));
    content.scrollTop = 0;
  };
  if (tabs && tabs.length > 1) {
    tabs.forEach((t, i) => {
      const b = document.createElement('button');
      b.textContent = t.label;
      b.addEventListener('pointerdown', (e) => { e.preventDefault(); sfx('blip'); show(i); });
      tabBox.appendChild(b);
    });
    tabBox.style.display = '';
  } else tabBox.style.display = 'none';
  panelClose = onClose || null;
  show(0);
}
export function closePanel() {
  if (!UI.panelOpen) return;
  UI.panelOpen = false;
  $('panel').classList.add('hidden');
  const f = panelClose; panelClose = null;
  f && f();
}
export function initPanels() {
  $('panel-close').addEventListener('pointerdown', (e) => { e.preventDefault(); sfx('blip'); closePanel(); });
  $('panel').addEventListener('pointerdown', (e) => { if (e.target.id === 'panel') closePanel(); });
}

export function el(tag, attrs = {}, ...kids) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) {
    if (k === 'class') e.className = v;
    else if (k.startsWith('on')) e.addEventListener(k.slice(2), v);
    else if (k === 'html') e.innerHTML = v;
    else e.setAttribute(k, v);
  }
  for (const k of kids) if (k != null) e.append(k);
  return e;
}

export function card(icon, title, text, opts = {}) {
  const c = el('div', { class: 'card' + (opts.locked ? ' locked' : '') }, el('div', { class: 'ic' }, icon), el('div', {}, el('h4', {}, title), el('p', {}, text)));
  if (opts.button) {
    const b = el('button', {}, opts.button.label);
    b.addEventListener('pointerdown', (e) => { e.preventDefault(); opts.button.fn(); });
    c.lastChild.append(b);
  }
  return c;
}

export function seg(options, value, onPick) {
  const box = el('div', { class: 'seg' });
  options.forEach(([v, label]) => {
    const b = el('button', { class: v === value ? 'on' : '' }, label);
    b.addEventListener('pointerdown', (e) => { e.preventDefault(); sfx('blip'); onPick(v); [...box.children].forEach((x) => x.classList.remove('on')); b.classList.add('on'); });
    box.append(b);
  });
  return box;
}

export function titleMenu(items) {
  const box = $('title-menu');
  box.innerHTML = '';
  for (const it of items) {
    const b = el('button', { class: it.primary ? 'primary' : '' }, it.label);
    if (it.disabled) b.disabled = true;
    b.addEventListener('click', (e) => { e.preventDefault(); sfx('blip'); it.fn(); });
    box.append(b);
  }
}
export function showTitle(on) { $('title').classList.toggle('hidden', !on); }

export function battleUI(on) { $('battle-ui').classList.toggle('hidden', !on); }

export { $ };
