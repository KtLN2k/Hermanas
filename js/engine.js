import { drawCharacter, parseAnim, makePortraits } from './chars.js';
// Canvas, assets, sprite drawing, camera, particles and night lighting.
export const E = {
  canvas: null, ctx: null, dpr: 1, W: 0, H: 0,
  cam: { x: 0, y: 0, zoom: 1, userZoom: 1, shake: 0 },
  img: {}, time: 0,
  particles: [],
};

export const SPRITE_SCALE = 0.5; // character units -> world px

export function initCanvas() {
  E.canvas = document.getElementById('game');
  E.ctx = E.canvas.getContext('2d');
  resize();
  window.addEventListener('resize', resize);
  window.addEventListener('orientationchange', () => setTimeout(resize, 200));
}

export function resize() {
  E.dpr = Math.min(window.devicePixelRatio || 1, 2);
  E.W = window.innerWidth; E.H = window.innerHeight;
  E.canvas.width = Math.round(E.W * E.dpr);
  E.canvas.height = Math.round(E.H * E.dpr);
  // base zoom: show roughly 480 world px of height
  const base = E.H / 480;
  E.cam.zoom = Math.max(0.55, Math.min(1.6, base)) * E.cam.userZoom;
  lightCanvas = null;
}

export function setUserZoom(z) {
  E.cam.userZoom = Math.max(0.7, Math.min(1.35, z));
  resize();
}

function loadImage(src) {
  return new Promise((res, rej) => {
    const i = new Image();
    i.onload = () => res(i);
    i.onerror = () => rej(new Error('image ' + src));
    i.src = src;
  });
}

export async function loadAssets(progress) {
  // Characters are drawn in code (chars.js); only portraits are prepared here.
  progress && progress(0.3);
  await new Promise((r) => setTimeout(r, 0));
  E.portraits = makePortraits();
  for (const k of Object.keys(E.portraits)) E.img['portrait_' + k] = await loadImage(E.portraits[k]);
  progress && progress(1);
}

// Draw a character with the feet at (x, y). anim uses the old sprite names
// (idle_down, walk_side, hover, ...) or pass opts.act / opts.yaw directly.
export function drawSprite(ctx, who, anim, t, x, y, opts = {}) {
  const o = Object.assign({}, parseAnim(who, anim), opts);
  if (o.scale == null) o.scale = SPRITE_SCALE;
  if (who !== 'dudidu' && o.flip && o.yaw === 90) { o.yaw = -90; o.flip = false; }
  drawCharacter(ctx, who, t, x, y, o);
}

// ---- camera ----
export function camFollow(tx, ty, mapW, mapH, dt, snap = false) {
  const vw = E.W / E.cam.zoom, vh = E.H / E.cam.zoom;
  let cx = tx - vw / 2, cy = ty - vh / 2 - 20;
  cx = mapW <= vw ? (mapW - vw) / 2 : Math.max(0, Math.min(mapW - vw, cx));
  cy = mapH <= vh ? (mapH - vh) / 2 : Math.max(0, Math.min(mapH - vh, cy));
  if (snap) { E.cam.x = cx; E.cam.y = cy; return; }
  const k = 1 - Math.pow(0.0015, dt);
  E.cam.x += (cx - E.cam.x) * k;
  E.cam.y += (cy - E.cam.y) * k;
}

export function worldTransform(ctx) {
  const z = E.cam.zoom * E.dpr;
  let sx = 0, sy = 0;
  if (E.cam.shake > 0) { sx = (Math.random() - 0.5) * E.cam.shake; sy = (Math.random() - 0.5) * E.cam.shake; }
  ctx.setTransform(z, 0, 0, z, (-E.cam.x + sx) * z, (-E.cam.y + sy) * z);
}
export function screenTransform(ctx) { ctx.setTransform(E.dpr, 0, 0, E.dpr, 0, 0); }
export function toScreen(x, y) { return [(x - E.cam.x) * E.cam.zoom, (y - E.cam.y) * E.cam.zoom]; }

// ---- particles ----
export function emit(p) { E.particles.push(Object.assign({ t: 0, life: 1, vx: 0, vy: 0, g: 0, size: 3, color: '#ffd76a', kind: 'dot', drag: 0 }, p)); }
export function burst(x, y, n, opts = {}) {
  for (let i = 0; i < n; i++) {
    const a = Math.random() * Math.PI * 2, s = (opts.speed || 80) * (0.4 + Math.random() * 0.8);
    emit(Object.assign({ x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s - (opts.up || 0), life: 0.6 + Math.random() * 0.6, size: 2 + Math.random() * 3, kind: 'star' }, opts));
  }
}
export function updateParticles(dt) {
  const ps = E.particles;
  for (let i = ps.length - 1; i >= 0; i--) {
    const p = ps[i];
    p.t += dt;
    if (p.t >= p.life) { ps.splice(i, 1); continue; }
    p.vy += p.g * dt;
    if (p.drag) { p.vx *= 1 - p.drag * dt; p.vy *= 1 - p.drag * dt; }
    p.x += p.vx * dt; p.y += p.vy * dt;
  }
}
export function drawParticles(ctx) {
  for (const p of E.particles) {
    const k = 1 - p.t / p.life;
    ctx.globalAlpha = Math.min(1, k * 1.5);
    ctx.fillStyle = p.color;
    if (p.kind === 'star') drawStarShape(ctx, p.x, p.y, p.size * (0.6 + k * 0.6), p.size * 0.35, 4, p.t * 3);
    else if (p.kind === 'feather') {
      ctx.save(); ctx.translate(p.x, p.y); ctx.rotate(Math.sin(p.t * 3 + p.x) * 0.8);
      ctx.beginPath(); ctx.ellipse(0, 0, p.size * 2.2, p.size * 0.8, 0, 0, Math.PI * 2); ctx.fill(); ctx.restore();
    } else if (p.kind === 'ring') {
      ctx.strokeStyle = p.color; ctx.lineWidth = 3 * k;
      ctx.beginPath(); ctx.arc(p.x, p.y, p.size + (1 - k) * (p.grow || 80), 0, Math.PI * 2); ctx.stroke();
    } else if (p.kind === 'text') {
      ctx.font = `700 ${p.size}px Rubik, sans-serif`; ctx.textAlign = 'center';
      ctx.strokeStyle = 'rgba(27,20,70,.9)'; ctx.lineWidth = 4; ctx.strokeText(p.text, p.x, p.y); ctx.fillText(p.text, p.x, p.y);
    } else { ctx.beginPath(); ctx.arc(p.x, p.y, p.size * k, 0, Math.PI * 2); ctx.fill(); }
  }
  ctx.globalAlpha = 1;
}

export function drawStarShape(ctx, x, y, r1, r2, n = 5, rot = 0) {
  ctx.beginPath();
  for (let i = 0; i < n * 2; i++) {
    const r = i % 2 ? r2 : r1;
    const a = rot + (i * Math.PI) / n - Math.PI / 2;
    ctx.lineTo(x + Math.cos(a) * r, y + Math.sin(a) * r);
  }
  ctx.closePath();
  ctx.fill();
}

// ---- lighting: darken the scene, then cut soft holes where lights are ----
let lightCanvas = null, lctx = null;
export function drawLighting(ctx, darkness, tint, lights) {
  if (darkness <= 0) return;
  const s = 0.5; // half resolution is plenty for soft light
  const w = Math.ceil(E.W * s), h = Math.ceil(E.H * s);
  if (!lightCanvas || lightCanvas.width !== w || lightCanvas.height !== h) {
    lightCanvas = document.createElement('canvas');
    lightCanvas.width = w; lightCanvas.height = h;
    lctx = lightCanvas.getContext('2d');
  }
  lctx.globalCompositeOperation = 'source-over';
  lctx.clearRect(0, 0, w, h);
  lctx.fillStyle = tint;
  lctx.globalAlpha = darkness;
  lctx.fillRect(0, 0, w, h);
  lctx.globalAlpha = 1;
  lctx.globalCompositeOperation = 'destination-out';
  const z = E.cam.zoom * s;
  for (const L of lights) {
    const x = (L.x - E.cam.x) * z, y = (L.y - E.cam.y) * z, r = L.r * z;
    if (x < -r || y < -r || x > w + r || y > h + r) continue;
    const g = lctx.createRadialGradient(x, y, 0, x, y, r);
    const a = L.a ?? 1;
    g.addColorStop(0, `rgba(0,0,0,${a})`);
    g.addColorStop(0.5, `rgba(0,0,0,${a * 0.6})`);
    g.addColorStop(1, 'rgba(0,0,0,0)');
    lctx.fillStyle = g;
    lctx.fillRect(x - r, y - r, r * 2, r * 2);
  }
  screenTransform(ctx);
  ctx.drawImage(lightCanvas, 0, 0, E.W, E.H);
  // additive warm glows
  ctx.globalCompositeOperation = 'lighter';
  for (const L of lights) {
    if (!L.glow) continue;
    const [x, y] = toScreen(L.x, L.y);
    const r = L.r * E.cam.zoom * 0.6;
    const g = ctx.createRadialGradient(x, y, 0, x, y, r);
    g.addColorStop(0, L.glow);
    g.addColorStop(1, 'rgba(0,0,0,0)');
    ctx.fillStyle = g;
    ctx.fillRect(x - r, y - r, r * 2, r * 2);
  }
  ctx.globalCompositeOperation = 'source-over';
}

// cache of pre-rendered static props
const cache = new Map();
export function cached(key, w, h, paint) {
  let c = cache.get(key);
  if (!c) {
    c = document.createElement('canvas');
    const r = 2; // render at 2x for crispness
    c.width = Math.ceil(w * r); c.height = Math.ceil(h * r);
    const g = c.getContext('2d');
    g.scale(r, r);
    paint(g);
    c._w = w; c._h = h;
    cache.set(key, c);
  }
  return c;
}

export function rng(seed) {
  let s = seed >>> 0 || 1;
  return () => { s ^= s << 13; s ^= s >>> 17; s ^= s << 5; return ((s >>> 0) % 100000) / 100000; };
}
