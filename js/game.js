// The world: sisters, followers, collisions, interactions, powers, map changes and drawing.
import { E, drawSprite, camFollow, worldTransform, screenTransform, toScreen, drawParticles, updateParticles, drawLighting, emit, burst, drawStarShape, SPRITE_SCALE } from './engine.js';
import { input, consume } from './input.js';
import { sfx, playMusic } from './audio.js';
import { SISTERS, SIS_INFO, settings, writeSave, addLight } from './state.js';
import * as UI from './ui.js';
import { buildMap } from './maps.js';
import { QUESTS, currentTarget } from './story.js';

const FOOT_W = 26, FOOT_H = 12;
const SPEED = 165;
const GRAV = 1100;

export const G = {
  state: null,
  map: null,
  scene: 'title',      // title | world | battle
  rt: {},              // runtime per sister: z, vz, moving, t, dashT, sinkT, target
  trail: [],
  scripts: 0,          // running cutscenes
  camTarget: null,
  dudi: { x: 0, y: 0, t: 0, mode: 'follow', anim: 'hover', flip: false, tx: 0, ty: 0, cool: 0 },
  weather: 'clear', weatherName: '', weatherT: 0,
  wind: 0,
  t: 0,
  saveTimer: 0,
  battle: null,
  hintArrow: true,
  nearest: null,
};

// ---------------- helpers used by story scripts ----------------
G.say = (who, text) => UI.say(who, text);
G.touchHint = (touchText, keyText) => (input.touch ? touchText : keyText);
G.choice = (who, text, opts) => UI.choice(who, text, opts);
G.end = () => UI.closeDialog();
G.wait = (ms) => new Promise((r) => setTimeout(r, ms));
G.toast = UI.toast;
G.flag = (k) => !!G.state.flags[k];
G.set = (k, v = true) => { G.state.flags[k] = v; };
G.active = () => G.state.active;
G.sis = (k) => G.state.sisters[k || G.state.active];
G.step = () => G.state.step;
G.at = (quest, step) => G.state.quest === quest && G.state.step === step;
G.atLeast = (quest, step) => {
  const order = ['prologue', 'ch1', 'ch1done'];
  const qi = order.indexOf(G.state.quest), ti = order.indexOf(quest);
  return qi > ti || (qi === ti && G.state.step >= step);
};

G.run = async (fn) => {
  G.scripts++;
  try { await fn(); } catch (e) { console.error(e); }
  finally {
    G.scripts--;
    if (G.scripts === 0) { UI.closeDialog(); G.camTarget = null; }
  }
};

G.setStep = (quest, step, quiet = false) => {
  const s = G.state;
  const changedQuest = s.quest !== quest;
  s.quest = quest; s.step = step;
  if (!quiet) {
    const q = QUESTS[quest];
    const st = q && q.steps[step];
    if (st) UI.toast((changedQuest ? q.title + ': ' : 'משימה: ') + st.short, 3000);
    if (G.map && !changedQuest) G.emote(null, 'cheer', 1.3);
    sfx('soft');
  }
  G.autosave();
  UI.updateHUD(G);
};

G.questLine = () => {
  const q = QUESTS[G.state.quest];
  if (!q) return '';
  const st = q.steps[G.state.step];
  if (!st) return '';
  return typeof st.line === 'function' ? st.line(G) : (st.line || st.short);
};

G.give = (cat, id, n = 1) => {
  const b = G.state.bag[cat];
  if (Array.isArray(b)) { if (!b.includes(id)) b.push(id); }
  else b[id] = (b[id] || 0) + n;
};
G.has = (cat, id) => { const b = G.state.bag[cat]; return Array.isArray(b) ? b.includes(id) : (b[id] || 0) > 0; };
G.take = (cat, id, n = 1) => { const b = G.state.bag[cat]; if ((b[id] || 0) >= n) { b[id] -= n; if (!b[id]) delete b[id]; return true; } return false; };

G.addSparkles = (n, x, y) => {
  G.state.sparkles += n;
  if (x !== undefined) emit({ kind: 'text', text: '+' + n, x, y: y - 40, vy: -40, life: 1, size: 18, color: '#ffd76a' });
  UI.updateHUD(G);
};
G.addHearts = (n) => { G.state.hearts += n; UI.toast(`לבבות אחריות +${n} ❤`); sfx('heal'); };
G.addLightAll = (n) => {
  let ups = [];
  for (const k of SISTERS) { if (addLight(G.state, k, n)) ups.push(k); }
  if (ups.length) { sfx('level'); UI.toast(ups.map((k) => SIS_INFO[k].name).join(', ') + ' עלו רמה! ✦'); }
  UI.updateHUD(G);
};

G.autosave = () => { if (G.state && G.scene !== 'title') { writeSave(G.state); } };

G.isBusy = (k) => {
  const s = G.state.sisters[k];
  if (s.holding) return true;
  if (G.map) for (const e of G.map.entities) if (e.kind === 'plate' && !e.hidden?.(G) && onPlate(s, e)) return true;
  return false;
};
function onPlate(s, e) { return s.map === G.map.id && Math.abs(s.x - e.x) < 30 && Math.abs(s.y - e.y) < 22; }
G.plateDown = (e) => SISTERS.some((k) => onPlate(G.state.sisters[k], e));

G.powerName = () => {
  const k = G.state.active;
  if (!G.state.powers[k]) return null;
  return { abigail: 'חוט קצר', arbel: 'נסיעה', aviya: 'צליל סוד' }[k];
};

// ---------------- map changes ----------------
G.enterMap = async (id, spawn, { fadeOut = true, keepBusy = false, restore = false } = {}) => {
  if (fadeOut) await UI.fade(true, 450);
  const s = G.state;
  const prev = G.map ? G.map.id : null;
  G.map = buildMap(id, G);
  s.map = id;
  const sp = G.map.spawns[spawn] || G.map.spawns.default;
  // everyone who is not busy comes along
  const offs = [[0, 0], [-46, 14], [46, 14]];
  let i = 0;
  const order = [s.active, ...SISTERS.filter((k) => k !== s.active)];
  for (const k of order) {
    const st = s.sisters[k];
    if (restore && st.map === id) continue;
    if (keepBusy && st.map === prev && (st.holding)) continue;
    st.map = id; st.holding = null;
    st.x = sp.x + offs[i][0]; st.y = sp.y + offs[i][1]; st.dir = sp.dir || 'down';
    i++;
  }
  G.resetRuntime();
  G.trail = [];
  const a = G.sis();
  G.dudi.x = a.x - 40; G.dudi.y = a.y - 90;
  camFollow(a.x, a.y, G.map.w, G.map.h, 1, true);
  playMusic(G.map.music);
  G.setWeather(G.map.weather || 'clear');
  UI.updateHUD(G);
  if (prev !== id && G.map.onEnter) G.run(() => G.map.onEnter(G));
  await UI.fade(false, 450);
};

G.resetRuntime = () => {
  for (const k of SISTERS) G.rt[k] = { z: 0, vz: 0, moving: false, t: Math.random(), dashT: 0, sinkT: 0, target: null, speed: 0, anim: 'idle_down', bounce: null };
};

G.setWeather = (w) => {
  G.weather = w;
  G.weatherName = { clear: 'לילה בהיר ✦', wind: 'רוח כריות 🍃', room: 'ערב בבית', city: 'ערב רך' }[w] || '';
  UI.updateHUD(G);
};

// ---------------- switching ----------------
G.switchTo = (k) => {
  const s = G.state;
  if (s.active === k || G.scripts || G.scene !== 'world') return;
  const st = s.sisters[k];
  if (st.map !== s.map) { UI.toast(`${SIS_INFO[k].name} לא נמצאת כאן`); return; }
  s.active = k;
  sfx('switch');
  burst(st.x, st.y - 40, 10, { color: '#ffd76a', speed: 70 });
  G.trail = [];
  UI.updateHUD(G);
  G.map.onSwitch && G.map.onSwitch(G, k);
};

// ---------------- collisions ----------------
function rectsFor(k) {
  const out = [];
  const m = G.map;
  const activeK = G.state.active;
  for (const r of m.solids) {
    if (r.when && !r.when(G)) continue;
    if (r.type === 'small' && k === 'aviya') continue;
    if (r.type === 'sink' && k === activeK) continue;
    out.push(r);
  }
  for (const e of m.entities) {
    if (!e.solid || (e.hidden && e.hidden(G))) continue;
    const [w, h] = typeof e.solid === 'function' ? e.solid(G) : e.solid;
    if (!w) continue;
    out.push({ x: e.x - w / 2 + (e.sox || 0), y: e.y - h + (e.soy || 0), w, h, type: e.solidType || 'wall' });
  }
  return out;
}
function hits(x, y, rects, z) {
  const x0 = x - FOOT_W / 2, x1 = x + FOOT_W / 2, y0 = y - FOOT_H, y1 = y;
  for (const r of rects) {
    if (r.type === 'low' && z > 14) continue;
    if (x1 > r.x && x0 < r.x + r.w && y1 > r.y && y0 < r.y + r.h) return r;
  }
  return null;
}
function moveWithCollide(st, dx, dy, rects, z = 0) {
  const m = G.map;
  let hitR = null;
  if (dx) { const nx = Math.max(16, Math.min(m.w - 16, st.x + dx)); const h = hits(nx, st.y, rects, z); if (!h) st.x = nx; else hitR = h; }
  if (dy) { const ny = Math.max(20, Math.min(m.h - 6, st.y + dy)); const h = hits(st.x, ny, rects, z); if (!h) st.y = ny; else hitR = hitR || h; }
  return hitR;
}
G.blocked = (x, y, k) => !!hits(x, y, rectsFor(k || G.state.active), 0);

// ---------------- per-frame update ----------------
let blockMsgT = 0;
export function updateWorld(dt) {
  G.frameDt = dt;
  const s = G.state;
  const m = G.map;
  G.t += dt;
  s.playtime += dt;
  blockMsgT -= dt;
  const k = s.active;
  const st = s.sisters[k];
  const rt = G.rt[k];
  const controlling = !G.scripts && !UI.UI.panelOpen && G.scene === 'world';

  // --- input: switching & menus ---
  if (controlling) {
    if (consume('sis1')) G.switchTo('abigail');
    if (consume('sis2')) G.switchTo('arbel');
    if (consume('sis3')) G.switchTo('aviya');
  }

  // --- active sister movement ---
  let ix = 0, iy = 0;
  if (controlling) { ix = input.x; iy = input.y; }
  const info = SIS_INFO[k];
  let speed = SPEED * info.speed * (input.run ? 1.35 : 1);
  if (rt.dashT > 0) {
    rt.dashT -= dt;
    const d = dirVec(st.dir);
    ix = d[0]; iy = d[1];
    speed = 520;
    if (Math.random() < 0.7) emit({ x: st.x - d[0] * 20, y: st.y - 6, vx: -d[0] * 60 + (Math.random() - 0.5) * 30, vy: -10 - Math.random() * 20, life: 0.4, size: 3, color: '#ff8fc8' });
  }
  if (st.holding && (ix || iy)) { st.holding = null; UI.toast(`${info.name} עזבה את ${G.holdName || 'החפץ'}`); }
  if (rt.bounce) {
    // scripted bounce arc (trampoline)
    const b = rt.bounce;
    b.t += dt;
    const p = Math.min(1, b.t / b.dur);
    st.x = b.x0 + (b.x1 - b.x0) * p;
    st.y = b.y0 + (b.y1 - b.y0) * p;
    rt.z = Math.sin(p * Math.PI) * b.h;
    rt.moving = false;
    if (p >= 1) { rt.bounce = null; rt.z = 0; sfx('land'); burst(st.x, st.y, 8, { color: '#fff', speed: 60 }); b.done && b.done(); }
  } else if (rt.target) {
    // scripted walking
    const tx = rt.target.x - st.x, ty = rt.target.y - st.y;
    const d = Math.hypot(tx, ty);
    const sp = (rt.target.speed || SPEED) * dt;
    if (d <= sp) { st.x = rt.target.x; st.y = rt.target.y; const f = rt.target.done; rt.target = null; rt.moving = false; f && f(); }
    else { st.x += (tx / d) * sp; st.y += (ty / d) * sp; rt.moving = true; setDir(st, tx, ty); }
  } else if (ix || iy) {
    const rects = rectsFor(k);
    const mag = Math.min(1, Math.hypot(ix, iy));
    const vx = ix * speed * dt, vy = iy * speed * dt;
    setDir(st, ix, iy);
    const before = [st.x, st.y];
    const hit = moveWithCollide(st, vx, vy, rects, rt.z);
    rt.moving = mag > 0.05;
    rt.speed = mag * speed;
    if (hit && blockMsgT <= 0 && hit.msg) { blockMsgT = 2.5; UI.toast(hit.msg(G, k)); sfx('deny'); }
    if (hit && hit.type === 'low' && blockMsgT <= 0) { blockMsgT = 2.5; UI.toast(info.jump < 0.9 ? 'זה גבוה מדי לאביה. אחות אחרת תקפוץ' : 'אפשר לקפוץ מעל זה! (קפיצה)'); }
    if (hit && hit.type === 'small' && blockMsgT <= 0) { blockMsgT = 2.5; UI.toast('צר מדי. רק אביה קטנה מספיק כדי לעבור'); sfx('deny'); }
    // trail for followers
    const last = G.trail[G.trail.length - 1];
    if (!last || Math.hypot(last[0] - st.x, last[1] - st.y) > 7) { G.trail.push([st.x, st.y]); if (G.trail.length > 120) G.trail.shift(); }
    if (before[0] === st.x && before[1] === st.y) rt.moving = false;
  } else rt.moving = false;

  // jump
  if (controlling && consume('jump') && rt.z === 0 && !rt.bounce) {
    if (m.onJump && m.onJump(G, k)) { /* map handled it (trampoline) */ }
    else { rt.vz = 330 * Math.max(0.6, info.jump); sfx('jump'); st.holding = null; }
  }
  for (const kk of SISTERS) {
    const r = G.rt[kk];
    if (r.bounce || !(r.vz || r.z > 0)) continue;
    r.vz -= GRAV * dt; r.z += r.vz * dt;
    if (r.z <= 0) { r.z = 0; r.vz = 0; if (kk === k) sfx('land'); }
  }

  // action / power / dudidu
  G.nearest = controlling ? findInteract(st) : null;
  UI.setActionLabel(G.nearest ? G.nearest.label : null, !!G.nearest);
  if (controlling && consume('action') && G.nearest) {
    sfx('blip');
    const n = G.nearest;
    G.run(() => n.ent.act(G, n.ent));
  } else consume('action');
  if (controlling && consume('power')) usePower(k);
  if (controlling && consume('dudidu')) dudiduHelp();

  // map logic (zones, sinking path, plates, ...)
  m.update && m.update(G, dt);
  for (const e of m.entities) if (e.update && !(e.hidden && e.hidden(G))) e.update(G, e, dt);

  // followers
  updateFollowers(dt);

  // anim time
  for (const kk of SISTERS) {
    const r = G.rt[kk];
    r.t += dt * (r.moving ? Math.max(0.6, (r.speed || SPEED) / SPEED) : 1);
  }

  updateDudidu(dt);
  updateParticles(dt);
  updateWeather(dt);
  E.cam.shake = Math.max(0, E.cam.shake - dt * 30);

  const ct = G.camTarget || { x: st.x, y: st.y - rt.z * 0.3 };
  camFollow(ct.x, ct.y, m.w, m.h, dt);

  G.saveTimer += dt;
  if (G.saveTimer > 45) { G.saveTimer = 0; G.autosave(); }
}

function dirVec(d) { return { left: [-1, 0], right: [1, 0], up: [0, -1], down: [0, 1] }[d]; }
function setDir(st, dx, dy) {
  if (Math.abs(dx) > Math.abs(dy) * 1.05) st.dir = dx < 0 ? 'left' : 'right';
  else if (dy) st.dir = dy < 0 ? 'up' : 'down';
}

G.walk = (k, x, y, speed = SPEED) => new Promise((res) => { G.rt[k].target = { x, y, speed, done: res }; });
G.face = (k, dir) => { G.state.sisters[k].dir = dir; };
G.bounce = (k, x1, y1, h = 200, dur = 1.1) => new Promise((res) => {
  const st = G.state.sisters[k];
  G.rt[k].bounce = { t: 0, dur, x0: st.x, y0: st.y, x1, y1, h, done: res };
  sfx('boing');
});

function updateFollowers(dt) {
  const s = G.state;
  if (!settings.follow) return;
  const a = s.sisters[s.active];
  const rects = {};
  let idx = 0;
  for (const k of SISTERS) {
    if (k === s.active) continue;
    const st = s.sisters[k];
    const rt = G.rt[k];
    if (st.map !== s.map || rt.target || rt.bounce) { continue; }
    idx++;
    if (G.isBusy(k)) { rt.moving = false; continue; }
    const dist = Math.hypot(a.x - st.x, a.y - st.y);
    if (dist > 900) { rt.moving = false; continue; }
    const back = idx * 9;
    const tp = G.trail.length > back ? G.trail[G.trail.length - 1 - back] : null;
    let tx, ty;
    if (tp) { tx = tp[0]; ty = tp[1]; }
    else { tx = a.x + (idx === 1 ? -40 : 40); ty = a.y + 14; }
    const dx = tx - st.x, dy = ty - st.y;
    const d = Math.hypot(dx, dy);
    if (d < 10 || dist < 50 + idx * 10) { rt.moving = false; continue; }
    const sp = Math.min(d, SPEED * (d > 120 ? 1.6 : 1.05) * dt);
    rects[k] = rects[k] || rectsFor(k);
    setDir(st, dx, dy);
    const bx = st.x, by = st.y;
    moveWithCollide(st, (dx / d) * sp, (dy / d) * sp, rects[k]);
    rt.moving = bx !== st.x || by !== st.y;
    rt.speed = sp / dt;
  }
}

// ---------------- interactions ----------------
function findInteract(st) {
  const [fx, fy] = dirVec(st.dir);
  const px = st.x + fx * 16, py = st.y + fy * 10 - 6;
  let best = null, bd = 1e9;
  for (const e of G.map.entities) {
    if (!e.act || (e.hidden && e.hidden(G))) continue;
    const label = typeof e.label === 'function' ? e.label(G, e) : e.label;
    if (!label) continue;
    const ex = e.ax ?? e.x, ey = e.ay ?? e.y;
    const d = Math.hypot(ex - px, (ey - py) * 1.2);
    if (d < (e.r || 64) && d < bd) { bd = d; best = { ent: e, label }; }
  }
  return best;
}

// ---------------- powers ----------------
function usePower(k) {
  const st = G.sis(k), rt = G.rt[k];
  if (!G.state.powers[k]) {
    UI.toast(`הכוח של ${SIS_INFO[k].name} עוד לא התעורר. הוא נחשף לאט, לאורך המסע`);
    sfx('deny');
    return;
  }
  // a map can take over (e.g. Abigail tying a thread at a post)
  if (G.map.onPower && G.map.onPower(G, k)) return;
  if (k === 'arbel') {
    if (rt.dashT > 0) return;
    rt.dashT = 1.0;
    sfx('zoom');
  } else if (k === 'aviya') {
    sfx('whisper');
    for (let i = 0; i < 3; i++) emit({ kind: 'ring', x: st.x, y: st.y - 30, size: 10, grow: 200 + i * 40, life: 1 + i * 0.25, color: 'rgba(255,240,180,.9)' });
    let found = 0;
    for (const e of G.map.entities) {
      if (e.secret && !G.flag(e.secret) && Math.hypot(e.x - st.x, e.y - st.y) < (e.secretR || 240)) {
        G.set(e.secret); found++;
        burst(e.x, e.y - 30, 18, { color: '#fff6c8', speed: 90 });
        e.onReveal && G.run(() => e.onReveal(G, e));
      }
    }
    if (!found) UI.toast('אביה מקשיבה… שקט כאן. אין סוד קרוב');
    else sfx('pickup');
  } else if (k === 'abigail') {
    UI.toast('חוט קצר קושר שני דברים. צריך למצוא עמוד קשירה ✦');
    sfx('thread');
  }
}

// ---------------- Dudidu ----------------
function updateDudidu(dt) {
  const D = G.dudi;
  D.t += dt;
  D.cool = Math.max(0, D.cool - dt);
  if (!G.state.dudidu || G.map.noDudidu) return;
  const a = G.sis();
  let tx, ty;
  if (D.mode === 'hint') {
    tx = D.tx; ty = D.ty - 60;
    D.hintT -= dt;
    if (Math.random() < 0.5) emit({ x: D.x + (Math.random() - 0.5) * 30, y: D.y - 20 + (Math.random() - 0.5) * 20, vy: 20, life: 0.8, size: 2.5, color: '#ffd76a', kind: 'star' });
    if (D.hintT <= 0) D.mode = 'follow';
  } else {
    const side = a.dir === 'left' ? 1 : -1;
    tx = a.x + side * 46; ty = a.y - 92 + Math.sin(D.t * 2) * 6;
  }
  const dx = tx - D.x, dy = ty - D.y, d = Math.hypot(dx, dy);
  const sp = Math.min(d, (D.mode === 'hint' ? 520 : 260 + d * 2) * dt);
  if (d > 1) { D.x += dx / d * sp; D.y += dy / d * sp; }
  D.anim = d > 30 ? 'fly' : 'hover';
  if (Math.abs(dx) > 4) D.flip = dx > 0; // sheet faces left
}

function dudiduHelp() {
  if (!G.state.dudidu) return;
  const D = G.dudi;
  if (D.cool > 0) { UI.toast('דודידו נח רגע…'); return; }
  D.cool = 4;
  sfx('parrot');
  const tg = currentTarget(G);
  const q = QUESTS[G.state.quest];
  const st = q && q.steps[G.state.step];
  if (tg && tg.map === G.map.id) {
    D.mode = 'hint'; D.tx = tg.x; D.ty = tg.y; D.hintT = 3;
    G.camTarget = null;
  }
  if (settings.hints) G.run(async () => { await G.say('dudidu', (st && st.hint) || 'דודידו! הכול נראה טוב. אפשר לטייל ולחפש ניצוצות ונוצות.'); });
}

// ---------------- weather ----------------
function updateWeather(dt) {
  if (!G.map.weatherCycle) { G.wind = 0; return; }
  G.weatherT += dt;
  if (G.weatherT > 70) {
    G.weatherT = 0;
    G.setWeather(G.weather === 'clear' ? 'wind' : 'clear');
    if (G.weather === 'wind') UI.toast('רוח כריות נושבת. נוצות עפות באוויר 🍃');
  }
  G.wind += ((G.weather === 'wind' ? 1 : 0) - G.wind) * dt * 0.8;
  if (G.wind > 0.05 && Math.random() < G.wind * 0.6) {
    const vw = E.W / E.cam.zoom, vh = E.H / E.cam.zoom;
    emit({ kind: 'feather', x: E.cam.x - 20, y: E.cam.y + Math.random() * vh, vx: 120 + Math.random() * 80, vy: (Math.random() - 0.5) * 30, life: vw / 150, size: 3 + Math.random() * 2, color: 'rgba(255,255,255,.75)' });
  }
}

// ---------------- drawing ----------------
const DIR_YAW = { down: 0, right: 90, up: 180, left: -90 };

// short celebrations and reactions: G.emote('arbel', 'cheer', 1.5) or G.emote(null, ...) for everyone
G.emote = (k, act, dur = 1.4) => {
  for (const kk of k ? [k] : SISTERS) if (G.rt[kk]) G.rt[kk].emote = { act, until: G.t + dur };
};

function sisterLook(k, dt) {
  const st = G.state.sisters[k], rt = G.rt[k];
  // turn smoothly toward the facing direction
  let target = rt.faceYaw ?? DIR_YAW[st.dir] ?? 0;
  // the one who speaks turns a little toward the camera
  if (UI.UI.dialogOpen && UI.UI.speaker === k && !rt.moving && rt.faceYaw == null) target = { down: 0, up: 0, left: -35, right: 35 }[st.dir] ?? 0;
  if (rt.yaw == null) rt.yaw = target;
  let d = ((target - rt.yaw + 540) % 360) - 180;
  rt.yaw += d * Math.min(1, dt * 14);
  const talk = UI.UI.speaker === k && UI.UI.typing;
  const o = { yaw: rt.yaw, talk };
  if (rt.dashT > 0 && k === 'arbel') return Object.assign(o, { act: 'scooter' });
  if (rt.bounce) return Object.assign(o, { act: 'jump', rising: rt.bounce.t / rt.bounce.dur < 0.5 });
  if (rt.z > 0) return Object.assign(o, { act: 'jump', rising: rt.vz > 0 });
  if (rt.sinkT > 0) return Object.assign(o, { act: 'scared' });
  if (st.holding) return Object.assign(o, { act: 'hold' });
  if (rt.emote && rt.emote.until > G.t) return Object.assign(o, { act: rt.emote.act });
  if (rt.moving) return Object.assign(o, { act: (rt.speed || 0) > SPEED * 1.25 ? 'run' : 'walk' });
  return Object.assign(o, { act: 'idle' });
}

function drawSister(g, k) {
  const st = G.state.sisters[k], rt = G.rt[k];
  const active = G.state.active === k;
  // shadow
  const sh = Math.max(0.35, 1 - rt.z / 220);
  g.fillStyle = 'rgba(20,10,50,.28)';
  g.beginPath(); g.ellipse(st.x, st.y, 20 * sh, 6 * sh, 0, 0, Math.PI * 2); g.fill();
  if (active) {
    g.strokeStyle = `rgba(255,215,106,${0.55 + 0.25 * Math.sin(G.t * 4)})`; g.lineWidth = 2;
    g.beginPath(); g.ellipse(st.x, st.y, 24, 8, 0, 0, Math.PI * 2); g.stroke();
  }
  const a = sisterLook(k, G.frameDt || 0.016);
  let sink = 0;
  if (rt.sinkT > 0) sink = Math.min(18, rt.sinkT * 40);
  g.save();
  if (sink) { g.beginPath(); g.rect(st.x - 60, st.y - 200, 120, 200 - 2); g.clip(); }
  drawSprite(g, k, null, rt.t, st.x, st.y - rt.z + sink, a);
  g.restore();
  if (G.isBusy(k) && !active) {
    // little hand: she is holding something / keeping a plate pressed
    g.fillStyle = 'rgba(27,20,70,.85)';
    const y = st.y - (k === 'aviya' ? 70 : 88);
    g.beginPath(); g.arc(st.x, y, 11, 0, 7); g.fill();
    g.font = '13px sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('✋', st.x, y + 1);
  }
}

function drawDudidu(g) {
  if (!G.state.dudidu || G.map.noDudidu) return;
  const D = G.dudi;
  g.fillStyle = 'rgba(20,10,50,.18)';
  g.beginPath(); g.ellipse(D.x, D.y + 92, 14, 4, 0, 0, 7); g.fill();
  drawSprite(g, 'dudidu', D.anim, D.t, D.x, D.y, { flip: D.flip, scale: SPRITE_SCALE * 0.95, talk: UI.UI.speaker === 'dudidu' && UI.UI.typing });
}

export function renderWorld() {
  const g = E.ctx;
  const m = G.map;
  screenTransform(g);
  g.fillStyle = m.bg || '#1b1446';
  g.fillRect(0, 0, E.W, E.H);
  worldTransform(g);
  // ground
  if (!m.groundCanvas) m.buildGround();
  g.drawImage(m.groundCanvas, 0, 0, m.w, m.h);
  // ground-layer entities
  const t = G.t;
  for (const e of m.entities) if (e.layer === 'ground' && e.draw && !(e.hidden && e.hidden(G))) { g.save(); g.translate(e.x, e.y); e.draw(g, t, e, G); g.restore(); }
  // sorted
  const list = [];
  for (const e of m.entities) if (e.layer !== 'ground' && e.layer !== 'top' && e.draw && !(e.hidden && e.hidden(G))) list.push({ y: e.sortY ?? e.y, e });
  for (const k of SISTERS) if (G.state.sisters[k].map === m.id) list.push({ y: G.state.sisters[k].y + (G.state.active === k ? 0.1 : 0), k });
  list.sort((a, b) => a.y - b.y);
  for (const it of list) {
    if (it.k) drawSister(g, it.k);
    else { g.save(); g.translate(it.e.x, it.e.y); it.e.draw(g, t, it.e, G); g.restore(); }
  }
  for (const e of m.entities) if (e.layer === 'top' && e.draw && !(e.hidden && e.hidden(G))) { g.save(); g.translate(e.x, e.y); e.draw(g, t, e, G); g.restore(); }
  drawDudidu(g);
  drawParticles(g);
  // interaction bubble
  if (G.nearest && !G.scripts) {
    const e = G.nearest.ent;
    const bx = e.ax ?? e.x, by = (e.ay ?? e.y) - (e.bubbleH || 70) + Math.sin(t * 4) * 3;
    g.save();
    g.font = '600 14px Rubik, sans-serif';
    g.direction = 'rtl';
    const w = g.measureText(G.nearest.label).width + 22;
    g.fillStyle = 'rgba(27,20,70,.9)'; g.strokeStyle = '#ffd76a'; g.lineWidth = 1.5;
    rrPath(g, bx - w / 2, by - 13, w, 26, 13); g.fill(); g.stroke();
    g.fillStyle = '#fff6e2'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(G.nearest.label, bx, by + 1);
    g.restore();
  }
  // night light
  if (m.dark) {
    const lights = [];
    for (const e of m.entities) {
      if (!e.light || (e.hidden && e.hidden(G))) continue;
      const L = typeof e.light === 'function' ? e.light(G, e) : e.light;
      if (L) lights.push({ x: e.x + (L.dx || 0), y: e.y + (L.dy || 0), r: L.r, glow: L.glow, a: L.a });
    }
    for (const k of SISTERS) { const st = G.state.sisters[k]; if (st.map === m.id) lights.push({ x: st.x, y: st.y - 40, r: 150, a: 0.55 }); }
    if (G.state.dudidu) lights.push({ x: G.dudi.x, y: G.dudi.y, r: 120, a: 0.5, glow: 'rgba(255,215,106,.25)' });
    drawLighting(g, m.dark, m.darkTint || '#0b0830', lights);
  }
  screenTransform(g);
  drawObjectiveArrow(g);
  if (m.overlay) m.overlay(g, G);
}

function rrPath(g, x, y, w, h, r) { g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r); g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath(); }

function drawObjectiveArrow(g) {
  if (G.scripts) return;
  const tg = currentTarget(G);
  if (!tg || tg.map !== G.map.id) return;
  const [sx, sy] = toScreen(tg.x, tg.y - 40);
  const pad = 70;
  const inView = sx > pad && sy > pad && sx < E.W - pad && sy < E.H - pad;
  const t = G.t;
  if (inView) {
    g.save(); g.translate(sx, sy - 40 + Math.sin(t * 4) * 5);
    g.fillStyle = 'rgba(255,215,106,.95)'; drawStarShape(g, 0, 0, 10, 4.5, 5, t);
    g.restore();
    return;
  }
  const cx = E.W / 2, cy = E.H / 2;
  const ang = Math.atan2(sy - cy, sx - cx);
  const rx = E.W / 2 - pad, ry = E.H / 2 - pad;
  const k = Math.min(rx / Math.abs(Math.cos(ang) || 1e-6), ry / Math.abs(Math.sin(ang) || 1e-6));
  const x = cx + Math.cos(ang) * k, y = cy + Math.sin(ang) * k;
  g.save(); g.translate(x, y); g.rotate(ang);
  g.globalAlpha = 0.75 + 0.25 * Math.sin(t * 5);
  g.fillStyle = '#ffd76a'; g.strokeStyle = '#3b1f5e'; g.lineWidth = 2;
  g.beginPath(); g.moveTo(16, 0); g.lineTo(-8, -11); g.lineTo(-3, 0); g.lineTo(-8, 11); g.closePath(); g.fill(); g.stroke();
  g.restore();
}
