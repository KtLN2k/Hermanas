// Keyboard, touch joystick and on-screen buttons, merged into one state.
export const input = {
  x: 0, y: 0,            // movement vector, -1..1
  pressed: new Set(),     // one-shot actions this frame: action, jump, power, sis1..3, bag, map, journal, dudidu, menu, back
  held: new Set(),
  touch: false,
  enabled: true,
};

const keys = new Set();
const KEYMAP = {
  ArrowLeft: 'left', KeyA: 'left', ArrowRight: 'right', KeyD: 'right',
  ArrowUp: 'up', KeyW: 'up', ArrowDown: 'down', KeyS: 'down',
};
const ACTIONS = {
  Space: 'jump', KeyE: 'action', Enter: 'action', KeyQ: 'power', KeyF: 'dudidu',
  Digit1: 'sis1', Digit2: 'sis2', Digit3: 'sis3', Numpad1: 'sis1', Numpad2: 'sis2', Numpad3: 'sis3',
  KeyI: 'bag', KeyB: 'bag', KeyM: 'map', KeyJ: 'journal', Escape: 'menu', KeyP: 'menu', ShiftLeft: 'run', ShiftRight: 'run',
};
const listeners = [];
export function onPress(fn) { listeners.push(fn); }
function fire(a) {
  input.pressed.add(a);
  for (const fn of listeners) fn(a);
}

window.addEventListener('keydown', (e) => {
  if (e.repeat) { if (KEYMAP[e.code]) e.preventDefault(); return; }
  if (KEYMAP[e.code]) { keys.add(KEYMAP[e.code]); e.preventDefault(); }
  const a = ACTIONS[e.code];
  if (a) { input.held.add(a); fire(a); e.preventDefault(); }
  if (input.touch) setTouch(false);
});
window.addEventListener('keyup', (e) => {
  if (KEYMAP[e.code]) keys.delete(KEYMAP[e.code]);
  const a = ACTIONS[e.code];
  if (a) input.held.delete(a);
});
window.addEventListener('blur', () => { keys.clear(); input.held.clear(); stick.id = null; stick.x = stick.y = 0; });

// ---- touch joystick ----
const stick = { id: null, ox: 0, oy: 0, x: 0, y: 0 };
let zone, base, knob;

function setTouch(on) {
  input.touch = on;
  document.body.classList.toggle('no-touch', !on);
}

export function initTouch() {
  zone = document.getElementById('stick-zone');
  base = document.getElementById('stick-base');
  knob = document.getElementById('stick-knob');
  const isTouch = matchMedia('(pointer: coarse)').matches || 'ontouchstart' in window;
  setTouch(isTouch);
  window.addEventListener('pointerdown', (e) => { if (e.pointerType === 'touch' && !input.touch) setTouch(true); }, true);

  const baseRect = () => base.getBoundingClientRect();
  zone.addEventListener('pointerdown', (e) => {
    if (stick.id !== null) return;
    stick.id = e.pointerId;
    zone.setPointerCapture(e.pointerId);
    // the stick jumps to where the thumb lands
    const zr = zone.getBoundingClientRect();
    const r = baseRect();
    base.style.left = (e.clientX - zr.left - r.width / 2) + 'px';
    base.style.bottom = (zr.bottom - e.clientY - r.height / 2) + 'px';
    stick.ox = e.clientX; stick.oy = e.clientY;
    moveStick(e);
    e.preventDefault();
  });
  zone.addEventListener('pointermove', (e) => { if (e.pointerId === stick.id) moveStick(e); });
  const end = (e) => {
    if (e.pointerId !== stick.id) return;
    stick.id = null; stick.x = stick.y = 0;
    knob.style.transform = '';
    base.style.left = ''; base.style.bottom = '';
  };
  zone.addEventListener('pointerup', end);
  zone.addEventListener('pointercancel', end);

  function moveStick(e) {
    const r = baseRect();
    const max = r.width * 0.42;
    let dx = e.clientX - stick.ox, dy = e.clientY - stick.oy;
    const d = Math.hypot(dx, dy);
    if (d > max) { dx *= max / d; dy *= max / d; }
    knob.style.transform = `translate(${dx}px, ${dy}px)`;
    stick.x = dx / max; stick.y = dy / max;
  }

  // on-screen buttons
  const bind = (id, action) => {
    const el = document.getElementById(id);
    el.addEventListener('pointerdown', (e) => {
      e.preventDefault(); e.stopPropagation();
      el.classList.add('down');
      input.held.add(action);
      fire(action);
    });
    const up = () => { el.classList.remove('down'); input.held.delete(action); };
    el.addEventListener('pointerup', up);
    el.addEventListener('pointercancel', up);
    el.addEventListener('pointerleave', up);
  };
  bind('btn-action', 'action');
  bind('btn-jump', 'jump');
  bind('btn-power', 'power');
  bind('btn-dudidu', 'dudidu');
  bind('btn-bag', 'bag');
  bind('btn-map', 'map');
  bind('btn-journal', 'journal');
  bind('btn-menu', 'menu');
}

export function pollInput() {
  let x = 0, y = 0;
  if (keys.has('left')) x -= 1;
  if (keys.has('right')) x += 1;
  if (keys.has('up')) y -= 1;
  if (keys.has('down')) y += 1;
  if (x || y) {
    const d = Math.hypot(x, y);
    x /= d; y /= d;
    if (!input.held.has('run')) { x *= 0.999; y *= 0.999; }
    input.run = input.held.has('run');
  } else if (stick.id !== null) {
    x = stick.x; y = stick.y;
    const m = Math.hypot(x, y);
    if (m < 0.18) { x = y = 0; }
    input.run = m > 0.85;
  } else input.run = false;
  input.x = input.enabled ? x : 0;
  input.y = input.enabled ? y : 0;
}

export function endFrame() { input.pressed.clear(); }
export function consume(a) { if (input.pressed.has(a)) { input.pressed.delete(a); return true; } return false; }
