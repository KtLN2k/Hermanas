// Boot, title screen, main loop and the bag / map / journal / settings panels.
import { E, initCanvas, loadAssets, setUserZoom, screenTransform } from './engine.js';
import { input, initTouch, pollInput, endFrame, onPress } from './input.js';
import { initAudio, playMusic, setVolumes, sfx } from './audio.js';
import { settings, loadSettings, saveSettings, newState, hasSave, readSave, writeSave, SISTERS, SIS_INFO, xpFor } from './state.js';
import * as UI from './ui.js';
import { G, updateWorld, renderWorld } from './game.js';
import { startBattle, SPECIES } from './battle.js';
import { QUESTS, ITEMS, CLOTHES, MEMORIES, currentTarget } from './story.js';

G.startBattle = (species, opts) => startBattle(G, species, opts);

// ---------------- boot ----------------
async function boot() {
  loadSettings();
  UI.applySettings();
  setVolumes(settings.music, settings.sfx);
  initCanvas();
  initTouch();
  UI.initDialog();
  UI.initPanels();
  const ld = document.getElementById('ld-text');
  try {
    await loadAssets((p) => { ld.textContent = `טוענים חלומות… ${Math.round(p * 100)}%`; });
    await document.fonts.ready;
  } catch (e) {
    ld.textContent = 'משהו לא נטען. נסו לרענן את הדף.';
    console.error(e);
    return;
  }
  UI.setPortraits(E.portraits);
  UI.buildSisterButtons((k) => G.switchTo(k));
  document.getElementById('loading').classList.add('done');
  // unlock audio on the first touch or key
  const unlock = () => { initAudio(); window.removeEventListener('pointerdown', unlock); window.removeEventListener('keydown', unlock); };
  window.addEventListener('pointerdown', unlock);
  window.addEventListener('keydown', unlock);
  // desktop zoom with the wheel, phones with pinch (two fingers on the canvas)
  window.addEventListener('wheel', (e) => { if (G.scene === 'world') setUserZoom(E.cam.userZoom * (e.deltaY > 0 ? 0.93 : 1.07)); }, { passive: true });
  setupPinch();
  showTitle();
  requestAnimationFrame(loop);
  try { if ('serviceWorker' in navigator && location.protocol.startsWith('http')) navigator.serviceWorker.register('sw.js').catch(() => {}); } catch (e) { /* sandboxed */ }
}

function setupPinch() {
  const pts = new Map();
  let start = 0, z0 = 1;
  const c = E.canvas;
  c.addEventListener('pointerdown', (e) => { pts.set(e.pointerId, [e.clientX, e.clientY]); if (pts.size === 2) { start = dist(); z0 = E.cam.userZoom; } });
  c.addEventListener('pointermove', (e) => {
    if (!pts.has(e.pointerId)) return;
    pts.set(e.pointerId, [e.clientX, e.clientY]);
    if (pts.size === 2 && start > 0 && G.scene === 'world') setUserZoom(z0 * dist() / start);
  });
  const up = (e) => { pts.delete(e.pointerId); if (pts.size < 2) start = 0; };
  c.addEventListener('pointerup', up); c.addEventListener('pointercancel', up);
  function dist() { const [a, b] = [...pts.values()]; return Math.hypot(a[0] - b[0], a[1] - b[1]); }
}

// ---------------- title ----------------
function showTitle() {
  G.scene = 'title';
  UI.showHUD(false);
  UI.showTitle(true);
  playMusic('title');
  const save = hasSave() ? readSave() : null;
  UI.titleMenu([
    { label: 'משחק חדש', primary: !save, fn: () => confirmNew(save) },
    { label: save ? 'המשך' : 'המשך', primary: !!save, disabled: !save, fn: () => startGame(save) },
    { label: 'אלבום זיכרונות', fn: () => openAlbum(save) },
    { label: 'ארון בגדים', fn: () => openWardrobe(save) },
    { label: 'הגדרות', fn: () => openSettings(false) },
  ]);
}

async function confirmNew(save) {
  if (save) {
    const c = await UI.choice('narrator', 'להתחיל משחק חדש? השמירה הקודמת תימחק.', ['כן, מתחילות מחדש', 'לא, חזרה']);
    UI.closeDialog();
    if (c) return;
  }
  startGame(null);
}

async function startGame(save) {
  initAudio();
  goFullscreen();
  await UI.fade(true, 500);
  UI.showTitle(false);
  G.state = save || newState();
  G.scene = 'world';
  G.resetRuntime();
  UI.showHUD(true);
  const s = G.state;
  if (!save) writeSave(s);
  await G.enterMap(s.map, 'start', { fadeOut: false, restore: !!save });
  if (save) UI.toast('ממשיכות מאיפה שעצרנו ✦');
  UI.updateHUD(G);
}

function goFullscreen() {
  if (!input.touch) return;
  const el = document.documentElement;
  const req = el.requestFullscreen || el.webkitRequestFullscreen;
  if (req && !document.fullscreenElement) {
    Promise.resolve(req.call(el, { navigationUI: 'hide' })).then(() => screen.orientation && screen.orientation.lock && screen.orientation.lock('landscape').catch(() => {})).catch(() => {});
  }
}

// ---------------- main loop ----------------
let last = performance.now();
function loop(now) {
  const dt = Math.min(0.05, (now - last) / 1000);
  last = now;
  E.time += dt;
  pollInput();
  if (G.scene === 'world' && G.map) {
    if (!UI.UI.panelOpen) updateWorld(dt);
    renderWorld();
  } else if (G.scene === 'battle' && G.battle) {
    G.battle.update(dt);
    G.battle.render();
  } else {
    screenTransform(E.ctx);
    E.ctx.fillStyle = '#0c0824';
    E.ctx.fillRect(0, 0, E.W, E.H);
  }
  endFrame();
  requestAnimationFrame(loop);
}

// ---------------- buttons that open panels ----------------
onPress((a) => {
  if (UI.UI.dialogOpen) return;
  if (UI.UI.panelOpen) { if (['menu', 'bag', 'map', 'journal'].includes(a)) UI.closePanel(); return; }
  if (G.scene !== 'world' || G.scripts) return;
  if (a === 'bag') openBag();
  if (a === 'map') openMap();
  if (a === 'journal') openJournal();
  if (a === 'menu') openPause();
});

function afterBagOpened() {
  if (G.at('prologue', 0)) {
    if (!G.flag('walked')) G.set('walked');
    G.run(async () => {
      await G.wait(150);
      await G.say('abigail', 'בתיק יש מקום לכל מה שנמצא בדרך. אבל קודם, כל אחת צריכה את החפץ שלה לפני השינה.');
      await G.say('narrator', G.touchHint('מחליפים אחות בלחיצה על הדיוקנאות בצד ימין.', 'מחליפים אחות במקשים 1, 2, 3, או בלחיצה על הדיוקנאות.'));
      G.setStep('prologue', 1);
    });
  }
}

// ---------------- bag ----------------
function openBag() {
  sfx('blip');
  const s = G.state;
  const tabs = [
    { label: 'פריטים', cat: 'items' }, { label: 'חומרים', cat: 'materials' }, { label: 'מתנות', cat: 'gifts' },
    { label: 'משימות', cat: 'quests' }, { label: 'בגדים', cat: 'clothes' }, { label: 'יצורים שהורגעו', cat: 'calmed' },
  ];
  UI.openPanel('התיק', tabs, (box, tab, refresh) => {
    const stats = UI.el('div', {},
      UI.el('span', { class: 'stat' }, `✦ ניצוצות ${s.sparkles}`),
      UI.el('span', { class: 'stat' }, `🧵 חוטי חלום ${s.bag.materials.thread || 0}`),
      UI.el('span', { class: 'stat' }, `⭐ כפתורי כוכב ${s.bag.materials.starbutton || 0}`),
      UI.el('span', { class: 'stat' }, `❤ לבבות אחריות ${s.hearts}`),
      UI.el('span', { class: 'stat' }, `🪶 נוצות ${s.feathers}/5`),
    );
    box.append(stats);
    const grid = UI.el('div', { class: 'grid' });
    box.append(grid);
    if (tab.cat === 'quests') {
      const q = QUESTS[s.quest];
      grid.append(UI.card('📖', q.title, G.questLine()));
      return;
    }
    if (tab.cat === 'clothes') {
      if (!s.bag.clothes.length) grid.append(UI.el('div', { class: 'empty' }, 'עוד אין בגדים מיוחדים. הם מגיעים ממשימות, מחנויות ומתיבות במפות.'));
      for (const id of s.bag.clothes) { const c = CLOTHES[id]; grid.append(UI.card(c.icon, c.name, `${c.text} · מתאים ל: ${c.who}`)); }
      return;
    }
    if (tab.cat === 'calmed') {
      const entries = Object.entries(s.bag.calmed);
      if (!entries.length) grid.append(UI.el('div', { class: 'empty' }, 'עוד לא הרגעתן יצורים. בקרב, מורידים פחד ואביה מרגיעה.'));
      for (const [k, n] of entries) grid.append(UI.card('🌙', SPECIES[k].name, `סוג: ${SPECIES[k].type} · פגשנו ${n} פעמים`));
      return;
    }
    const bag = s.bag[tab.cat];
    const list = Object.entries(bag).filter(([, n]) => n > 0);
    if (!list.length) grid.append(UI.el('div', { class: 'empty' }, 'ריק בינתיים.'));
    for (const [id, n] of list) {
      const it = ITEMS[tab.cat][id] || { icon: '✦', name: id, text: '' };
      const opts = {};
      if (tab.cat === 'items' && id === 'bread') opts.button = { label: 'לתת לאחות שהכי צריכה', fn: () => { const k = SISTERS.slice().sort((a, b) => s.sisters[a].hp / s.sisters[a].maxHp - s.sisters[b].hp / s.sisters[b].maxHp)[0]; const st = s.sisters[k]; if (st.hp >= st.maxHp) { UI.toast('כולן מלאות כוח'); return; } G.take('items', 'bread'); st.hp = Math.min(st.maxHp, st.hp + 15); sfx('heal'); UI.toast(`${SIS_INFO[k].name} אכלה לחם חם`); UI.updateHUD(G); refresh(); } };
      grid.append(UI.card(it.icon, `${it.name}${n > 1 ? ' ×' + n : ''}`, it.text, opts));
    }
  }, afterBagOpened);
}

// ---------------- map ----------------
function openMap() {
  sfx('blip');
  UI.openPanel('מפה: ' + G.map.name, null, (box) => {
    const wrap = UI.el('div', { class: 'map-wrap' });
    const c = document.createElement('canvas');
    c.id = 'map-canvas';
    wrap.append(c);
    box.append(wrap);
    box.append(UI.el('div', { style: 'margin-top:.5em;opacity:.85' }, '★ המשימה  ·  ● האחיות  ·  🏮 פנסי שמירה'));
    requestAnimationFrame(() => drawMap(c));
  });
}

function drawMap(c) {
  const r = c.getBoundingClientRect();
  const dpr = Math.min(2, devicePixelRatio || 1);
  c.width = r.width * dpr; c.height = r.height * dpr;
  const g = c.getContext('2d');
  const m = G.map;
  if (!m.groundCanvas) m.buildGround();
  const sc = Math.min(c.width / m.w, c.height / m.h);
  const ox = (c.width - m.w * sc) / 2, oy = (c.height - m.h * sc) / 2;
  g.save(); g.translate(ox, oy); g.scale(sc, sc);
  g.drawImage(m.groundCanvas, 0, 0);
  g.fillStyle = 'rgba(12,8,36,.25)'; g.fillRect(0, 0, m.w, m.h);
  const dot = (x, y, col, rad) => { g.fillStyle = col; g.beginPath(); g.arc(x, y, rad / sc * dpr, 0, 7); g.fill(); g.strokeStyle = '#1b1446'; g.lineWidth = 2 / sc * dpr; g.stroke(); };
  for (const e of m.entities) {
    if (e.hidden && e.hidden(G)) continue;
    if (e.id && e.id.startsWith('lamp')) { g.font = `${16 / sc * dpr}px sans-serif`; g.textAlign = 'center'; g.fillText('🏮', e.x, e.y); }
    if (e.kind === 'feather') dot(e.x, e.y, '#ff9a8a', 4);
  }
  const tg = (G.questTarget && G.questTarget()) || null;
  if (tg && tg.map === m.id) { g.fillStyle = '#ffd76a'; g.font = `${26 / sc * dpr}px sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('★', tg.x, tg.y); }
  for (const k of SISTERS) { const st = G.state.sisters[k]; if (st.map === m.id) dot(st.x, st.y, SIS_INFO[k].color, G.state.active === k ? 8 : 6); }
  g.restore();
}

// ---------------- journal ----------------
function openJournal() {
  sfx('blip');
  const s = G.state;
  UI.openPanel('היומן', [{ label: 'משימות' }, { label: 'האחיות' }, { label: 'אלבום' }], (box, tab) => {
    if (tab.label === 'משימות') {
      for (const [qid, q] of Object.entries(QUESTS)) {
        const order = ['prologue', 'ch1', 'ch1done'];
        if (order.indexOf(qid) > order.indexOf(s.quest)) continue;
        box.append(UI.el('h3', { style: 'color:var(--gold);margin:.6em 0 .3em' }, q.title));
        const ul = UI.el('ul', { class: 'steps' });
        q.steps.forEach((st, i) => {
          const done = qid !== s.quest || i < s.step;
          const now = qid === s.quest && i === s.step;
          if (!done && !now) return;
          ul.append(UI.el('li', { class: done ? 'done' : 'now' }, done ? '✓' : '✦', now ? G.questLine() : st.short));
        });
        box.append(ul);
      }
    } else if (tab.label === 'האחיות') {
      const grid = UI.el('div', { class: 'grid wide' });
      const powers = { abigail: ['חוט קצר', 'גשר קטן', 'חבל לטיפוס', 'מנוף', 'שלושה חיבורים'], arbel: ['נסיעה קצרה', 'קפיצה מעל פער', 'זרם רוח', 'מסלול מהיר', 'קפיצת רוח גבוהה'], aviya: ['צליל ליד סוד', 'הערת פרח', 'מעבר במנהרה', 'דיבור עם חלום', 'הערת יצור גדול'] };
      for (const k of SISTERS) {
        const st = s.sisters[k];
        const p = s.powers[k];
        const txt = `${SIS_INFO[k].role} · רמה ${st.lvl}\nחיים ${Math.ceil(st.hp)}/${st.maxHp} · אור ${st.xp}/${xpFor(st.lvl)}\nכוחות: ${powers[k].map((n, i) => (i < p ? n : '???')).join(' · ')}`;
        const c = UI.card('', SIS_INFO[k].name, txt);
        c.querySelector('.ic').innerHTML = `<img src="${E.portraits[k]}" style="width:2.6em;height:2.6em;border-radius:50%">`;
        c.querySelector('p').style.whiteSpace = 'pre-line';
        grid.append(c);
      }
      box.append(grid);
    } else {
      albumGrid(box, s);
    }
  });
}

function albumGrid(box, s) {
  const grid = UI.el('div', { class: 'grid' });
  for (const m of MEMORIES) {
    const has = s && s.memory.includes(m.id);
    grid.append(UI.card(has ? '🖼️' : '🔒', has ? m.title : 'דף זיכרון', has ? m.text : 'עוד לא נמצא', { locked: !has }));
  }
  box.append(grid);
}
function openAlbum(save) { UI.openPanel('אלבום זיכרונות', null, (box) => albumGrid(box, save)); }
function openWardrobe(save) {
  UI.openPanel('ארון בגדים', null, (box) => {
    const grid = UI.el('div', { class: 'grid' });
    for (const [id, c] of Object.entries(CLOTHES)) {
      const has = save && save.bag.clothes.includes(id);
      grid.append(UI.card(has ? c.icon : '🔒', has ? c.name : '???', has ? `${c.text} · ${c.who}` : 'נמצא במשימות, בחנויות ובתיבות במפות', { locked: !has }));
    }
    box.append(grid);
  });
}

// ---------------- pause & settings ----------------
function openPause() {
  sfx('blip');
  UI.openPanel('תפריט', null, (box) => {
    const s = G.state;
    const mins = Math.floor(s.playtime / 60);
    box.append(UI.el('p', { style: 'text-align:center;opacity:.85' }, `${G.map.name} · זמן משחק ${Math.floor(mins / 60)}:${String(mins % 60).padStart(2, '0')}`));
    const b = UI.el('div', { class: 'big-btns' });
    const btn = (label, fn) => { const x = UI.el('button', {}, label); x.addEventListener('pointerdown', (e) => { e.preventDefault(); sfx('blip'); fn(); }); b.append(x); };
    btn('להמשיך לשחק', () => UI.closePanel());
    btn('לשמור עכשיו', () => { writeSave(G.state); UI.toast('נשמר ✦'); sfx('save'); UI.closePanel(); });
    btn('הגדרות', () => openSettings(true));
    btn('למסך הפתיחה', () => { writeSave(G.state); UI.closePanel(); G.map = null; showTitle(); });
    box.append(b);
  });
}

function openSettings(inGame) {
  UI.openPanel('הגדרות', null, (box) => {
    const row = (label, ctrl) => box.append(UI.el('div', { class: 'setting' }, UI.el('span', {}, label), ctrl));
    row('גודל טקסט', UI.seg([[0.85, 'קטן'], [1, 'רגיל'], [1.2, 'גדול']], settings.textSize, (v) => { settings.textSize = v; UI.applySettings(); saveSettings(); }));
    row('מוזיקה', UI.seg([[0, 'כבויה'], [0.3, 'שקטה'], [0.6, 'רגילה'], [1, 'חזקה']], settings.music, (v) => { settings.music = v; setVolumes(settings.music, settings.sfx); saveSettings(); }));
    row('צלילים', UI.seg([[0, 'כבויים'], [0.4, 'שקטים'], [0.8, 'רגילים']], settings.sfx, (v) => { settings.sfx = v; setVolumes(settings.music, settings.sfx); saveSettings(); sfx('blip'); }));
    row('רמזים של דודידו', UI.seg([[true, 'כן'], [false, 'לא']], settings.hints, (v) => { settings.hints = v; saveSettings(); }));
    row('גודל כפתורים בנייד', UI.seg([[0.85, 'קטנים'], [1, 'רגילים'], [1.2, 'גדולים']], settings.buttons, (v) => { settings.buttons = v; UI.applySettings(); saveSettings(); }));
    row('האחיות הולכות אחריי', UI.seg([[true, 'כן'], [false, 'נשארות במקום']], settings.follow, (v) => { settings.follow = v; saveSettings(); }));
    row('מרחק מצלמה', UI.seg([[0.8, 'רחוק'], [1, 'רגיל'], [1.2, 'קרוב']], Math.round(E.cam.userZoom * 10) / 10, (v) => setUserZoom(v)));
    box.append(UI.el('p', { style: 'opacity:.75;margin-top:1em;line-height:1.5' }, 'שמירה אוטומטית אחרי משימה, אחרי קרב ובכניסה לאזור. אפשר לשמור גם ליד פנס. מקלדת: חצים או WASD, רווח קפיצה, E פעולה, Q כוח, F דודידו, 1 2 3 החלפת אחות, I תיק, M מפה, J יומן.'));
  });
}

G.questTarget = () => currentTarget(G);
if (location.search.includes('debug')) Object.assign(window, { G, E, UI, newState });

boot();
