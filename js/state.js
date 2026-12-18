// Game state, settings and saving.
const SAVE_KEY = 'hermanas.save.v1';
const SET_KEY = 'hermanas.settings.v1';

export const SISTERS = ['abigail', 'arbel', 'aviya'];
export const SIS_INFO = {
  abigail: { name: 'אביגיל', color: '#f4efe4', role: 'הגדולה', speed: 1.0, jump: 1.0, battleType: 'רך' },
  arbel: { name: 'ארבל', color: '#ff8fc8', role: 'האמצעית', speed: 1.12, jump: 1.15, battleType: 'רוח' },
  aviya: { name: 'אביה', color: '#e8406f', role: 'הקטנה', speed: 0.9, jump: 0.55, battleType: 'חלום' },
};

export const settings = {
  textSize: 1, music: 0.6, sfx: 0.8, hints: true, buttons: 1, follow: true,
};

export function loadSettings() {
  try { Object.assign(settings, JSON.parse(localStorage.getItem(SET_KEY) || '{}')); } catch (e) { /* ignore */ }
  return settings;
}
export function saveSettings() {
  try { localStorage.setItem(SET_KEY, JSON.stringify(settings)); } catch (e) { /* ignore */ }
}

export function newState() {
  const sis = (x, y) => ({ map: 'room', x, y, dir: 'down', hp: 30, maxHp: 30, lvl: 1, xp: 0, pw: 0, holding: null, stay: false });
  return {
    version: 1,
    map: 'room',
    active: 'abigail',
    sisters: { abigail: sis(250, 330), arbel: sis(390, 350), aviya: sis(520, 330) },
    quest: 'prologue', step: 0,
    flags: {},
    taken: {},           // ids of collected pickups
    calmedIds: {},       // creatures on the map that were calmed or tired (do not respawn this visit)
    sparkles: 0, threads: 0, starButtons: 0, hearts: 0,
    feathers: 0,
    memory: [],          // album pages
    bag: { items: { bread: 1 }, materials: {}, gifts: {}, clothes: [], calmed: {} },
    powers: { abigail: 0, arbel: 0, aviya: 0 },
    dudidu: false,
    stars: {},
    lastLamp: null,       // { map, x, y }
    playtime: 0,
    savedAt: 0,
  };
}

export function hasSave() {
  try { return !!localStorage.getItem(SAVE_KEY); } catch (e) { return false; }
}
export function writeSave(state) {
  state.savedAt = Date.now();
  try { localStorage.setItem(SAVE_KEY, JSON.stringify(state)); return true; } catch (e) { return false; }
}
export function readSave() {
  try {
    const s = JSON.parse(localStorage.getItem(SAVE_KEY));
    if (!s || s.version !== 1) return null;
    return Object.assign(newState(), s);
  } catch (e) { return null; }
}

// Levels: light points needed for the next level grow slowly. Max 20.
export function xpFor(lvl) { return 20 + lvl * 12; }
export function addLight(state, sis, amount) {
  const s = state.sisters[sis];
  let ups = 0;
  s.xp += amount;
  while (s.lvl < 20 && s.xp >= xpFor(s.lvl)) {
    s.xp -= xpFor(s.lvl);
    s.lvl++; ups++;
    s.maxHp += 4; s.hp = s.maxHp;
  }
  return ups;
}
