// Procedural art for places, props, friends and creatures. Everything is drawn in world units,
// with (0,0) at the bottom-centre of the object unless a painter says otherwise.
import { drawStarShape, rng } from './engine.js';

export const INK = '#2b1b4a';

export function rr(g, x, y, w, h, r) {
  r = Math.min(r, w / 2, h / 2);
  g.beginPath();
  g.moveTo(x + r, y);
  g.arcTo(x + w, y, x + w, y + h, r);
  g.arcTo(x + w, y + h, x, y + h, r);
  g.arcTo(x, y + h, x, y, r);
  g.arcTo(x, y, x + w, y, r);
  g.closePath();
}
function fillStroke(g, fill, lw = 2, stroke = INK) {
  g.fillStyle = fill; g.fill();
  if (lw) { g.lineWidth = lw; g.strokeStyle = stroke; g.stroke(); }
}
function lin(g, x0, y0, x1, y1, stops) {
  const gr = g.createLinearGradient(x0, y0, x1, y1);
  stops.forEach((c, i) => gr.addColorStop(i / (stops.length - 1), c));
  return gr;
}
function shadow(g, w, h = w * 0.28, a = 0.25) {
  g.fillStyle = `rgba(20,10,50,${a})`;
  g.beginPath(); g.ellipse(0, 0, w / 2, h / 2, 0, 0, Math.PI * 2); g.fill();
}
function eyes(g, x, y, gap, r, blink = false, look = 0) {
  for (const s of [-1, 1]) {
    if (blink) { g.strokeStyle = INK; g.lineWidth = 2; g.beginPath(); g.arc(x + s * gap, y, r, 0.15 * Math.PI, 0.85 * Math.PI); g.stroke(); continue; }
    g.fillStyle = INK; g.beginPath(); g.ellipse(x + s * gap + look, y, r * 0.8, r, 0, 0, Math.PI * 2); g.fill();
    g.fillStyle = '#fff'; g.beginPath(); g.arc(x + s * gap + look - r * 0.25, y - r * 0.35, r * 0.32, 0, Math.PI * 2); g.fill();
  }
}
function blush(g, x, y, gap, r) {
  g.fillStyle = 'rgba(255,120,160,.45)';
  for (const s of [-1, 1]) { g.beginPath(); g.ellipse(x + s * gap, y, r, r * 0.6, 0, 0, Math.PI * 2); g.fill(); }
}
function smile(g, x, y, w, open = false) {
  g.strokeStyle = INK; g.lineWidth = 2; g.beginPath();
  if (open) { g.fillStyle = '#7a2c4a'; g.arc(x, y, w, 0, Math.PI); g.closePath(); g.fill(); g.stroke(); return; }
  g.arc(x, y - w * 0.4, w, 0.2 * Math.PI, 0.8 * Math.PI); g.stroke();
}

// ================== ground painters ==================

export function paintRoom(g, W, H) {
  // floor
  g.fillStyle = '#9c6b4e'; g.fillRect(0, 0, W, H);
  const r = rng(7);
  for (let y = 150; y < H; y += 26) {
    for (let x = ((y / 26) % 2) * -60; x < W; x += 120) {
      g.fillStyle = `hsl(${22 + r() * 6}, ${38 + r() * 8}%, ${40 + r() * 7}%)`;
      g.fillRect(x + 1, y + 1, 118, 24);
    }
  }
  g.strokeStyle = 'rgba(60,30,20,.35)'; g.lineWidth = 1;
  for (let y = 150; y < H; y += 26) { g.beginPath(); g.moveTo(0, y); g.lineTo(W, y); g.stroke(); }
  // wall
  g.fillStyle = lin(g, 0, 0, 0, 150, ['#3b2d7a', '#5b4aa6']); g.fillRect(0, 0, W, 150);
  // wallpaper stars
  g.fillStyle = 'rgba(255,230,160,.35)';
  for (let i = 0; i < 40; i++) drawStarShape(g, r() * W, 10 + r() * 120, 4, 1.6, 5, r());
  // trim + baseboard
  g.fillStyle = '#2a1f5c'; g.fillRect(0, 0, W, 10);
  g.fillStyle = '#efe2c8'; g.fillRect(0, 140, W, 12);
  g.fillStyle = 'rgba(0,0,0,.18)'; g.fillRect(0, 152, W, 10);
  // side walls
  g.fillStyle = '#2a1f5c'; g.fillRect(0, 0, 18, H); g.fillRect(W - 18, 0, 18, H); g.fillRect(0, H - 16, W, 16);
  // round rug
  g.save(); g.translate(W * 0.46, 430);
  g.fillStyle = '#d98cb3'; g.beginPath(); g.ellipse(0, 0, 170, 82, 0, 0, Math.PI * 2); g.fill();
  g.fillStyle = '#f3b7d2'; g.beginPath(); g.ellipse(0, 0, 140, 64, 0, 0, Math.PI * 2); g.fill();
  g.fillStyle = '#ffe6a8'; for (let i = 0; i < 10; i++) { const a = i / 10 * Math.PI * 2; drawStarShape(g, Math.cos(a) * 110, Math.sin(a) * 50, 8, 3.5, 5, a); }
  g.fillStyle = '#ffd76a'; drawStarShape(g, 0, 0, 30, 13, 5, 0);
  g.restore();
}

export function paintStreet(g, W, H) {
  const r = rng(11);
  // sky band behind houses
  g.fillStyle = lin(g, 0, 0, 0, 240, ['#141045', '#3a2a86']); g.fillRect(0, 0, W, 240);
  for (let i = 0; i < 70; i++) { g.fillStyle = `rgba(255,255,230,${0.3 + r() * 0.6})`; g.beginPath(); g.arc(r() * W, r() * 150, r() * 1.6 + 0.4, 0, 7); g.fill(); }
  // sidewalk top
  g.fillStyle = '#8e86b0'; g.fillRect(0, 330, W, 90);
  g.strokeStyle = 'rgba(40,30,80,.25)'; g.lineWidth = 1.5;
  for (let x = 0; x < W; x += 44) { g.beginPath(); g.moveTo(x, 330); g.lineTo(x, 420); g.stroke(); }
  g.beginPath(); g.moveTo(0, 375); g.lineTo(W, 375); g.stroke();
  // road: cobbles
  g.fillStyle = '#4e4778'; g.fillRect(0, 420, W, 170);
  for (let y = 424; y < 586; y += 18) {
    for (let x = ((y / 18) % 2) * 14; x < W; x += 28) {
      g.fillStyle = `hsl(${248 + r() * 10}, ${16 + r() * 8}%, ${30 + r() * 8}%)`;
      rr(g, x + 1, y + 1, 25, 15, 5); g.fill();
    }
  }
  // curbs
  g.fillStyle = '#b9b2d6'; g.fillRect(0, 414, W, 8); g.fillRect(0, 586, W, 8);
  // bottom sidewalk
  g.fillStyle = '#8e86b0'; g.fillRect(0, 594, W, 70);
  for (let x = 0; x < W; x += 44) { g.beginPath(); g.moveTo(x, 594); g.lineTo(x, 664); g.stroke(); }
  // garden lawn (bottom-left) and lower grass
  g.fillStyle = '#2f6b5a'; g.fillRect(0, 664, W, H - 664);
  for (let i = 0; i < 900; i++) {
    g.strokeStyle = `rgba(${90 + r() * 60},${160 + r() * 60},${120 + r() * 40},.5)`;
    const x = r() * W, y = 670 + r() * (H - 680);
    g.beginPath(); g.moveTo(x, y); g.lineTo(x + (r() - 0.5) * 4, y - 6 - r() * 5); g.stroke();
  }
  // garden path
  g.fillStyle = '#d8c9a6';
  g.beginPath(); g.ellipse(560, 780, 260, 60, 0, 0, Math.PI * 2); g.fill();
  g.fillRect(520, 664, 80, 120);
  g.fillStyle = '#cbb88f'; for (let i = 0; i < 40; i++) { g.beginPath(); g.arc(340 + r() * 440, 750 + r() * 60, 3 + r() * 4, 0, 7); g.fill(); }
}

// Forest: soft lavender ground, cream paths, a pastel stream, a soft canyon and a blanket path.
export function paintForest(g, W, H, F) {
  const r = rng(23);
  g.fillStyle = lin(g, 0, 0, 0, H, ['#4b3f97', '#5d4fae', '#6a5bb8']); g.fillRect(0, 0, W, H);
  // quilted patches
  for (let i = 0; i < 160; i++) {
    const x = r() * W, y = r() * H, s = 30 + r() * 90;
    g.fillStyle = `hsla(${250 + r() * 40}, 45%, ${45 + r() * 15}%, .35)`;
    g.beginPath(); g.ellipse(x, y, s, s * 0.55, 0, 0, Math.PI * 2); g.fill();
  }
  // tufts
  for (let i = 0; i < 1600; i++) {
    const x = r() * W, y = r() * H;
    g.fillStyle = `hsla(${255 + r() * 50}, 60%, ${70 + r() * 15}%, ${0.25 + r() * 0.3})`;
    g.beginPath(); g.ellipse(x, y, 3 + r() * 3, 2, 0, 0, Math.PI * 2); g.fill();
  }
  // tiny flowers
  for (let i = 0; i < 260; i++) {
    const x = r() * W, y = r() * H;
    g.fillStyle = ['#ffd1ec', '#fff2b3', '#c6f1ff', '#ffc2d6'][i % 4];
    for (let k = 0; k < 5; k++) { const a = k / 5 * 6.28; g.beginPath(); g.arc(x + Math.cos(a) * 2.6, y + Math.sin(a) * 2.6, 1.8, 0, 7); g.fill(); }
    g.fillStyle = '#ffb347'; g.beginPath(); g.arc(x, y, 1.4, 0, 7); g.fill();
  }
  // paths
  const path = (pts, w) => {
    g.lineCap = 'round'; g.lineJoin = 'round';
    g.strokeStyle = '#cdb8e8'; g.lineWidth = w + 10; g.beginPath(); pts.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y)); g.stroke();
    g.strokeStyle = '#efe2f7'; g.lineWidth = w; g.beginPath(); pts.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y)); g.stroke();
    g.setLineDash([2, 18]); g.strokeStyle = 'rgba(180,150,220,.8)'; g.lineWidth = 3; g.beginPath(); pts.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y)); g.stroke(); g.setLineDash([]);
  };
  for (const p of F.paths) path(p.pts, p.w);
  // stream
  const s = F.stream;
  g.fillStyle = '#8fb8f0';
  g.beginPath(); g.moveTo(0, s.y0);
  for (let x = 0; x <= W; x += 40) g.lineTo(x, s.y0 + Math.sin(x / 140) * 18);
  for (let x = W; x >= 0; x -= 40) g.lineTo(x, s.y1 + Math.sin(x / 140 + 1) * 18);
  g.closePath(); g.fill();
  g.strokeStyle = '#e8f3ff'; g.lineWidth = 6; g.stroke();
  g.strokeStyle = 'rgba(255,255,255,.55)'; g.lineWidth = 2;
  for (let i = 0; i < 90; i++) {
    const x = r() * W, y = s.y0 + 20 + r() * (s.y1 - s.y0 - 40) + Math.sin(x / 140) * 18;
    g.beginPath(); g.moveTo(x, y); g.quadraticCurveTo(x + 14, y - 5, x + 28, y); g.stroke();
  }
  // soft canyon (west)
  const c = F.canyon;
  g.fillStyle = '#231a52';
  rr(g, c.x, c.y, c.w, c.h, 40); g.fill();
  g.fillStyle = lin(g, 0, c.y, 0, c.y + c.h, ['#120c36', '#2d2266']);
  rr(g, c.x + 10, c.y + 14, c.w - 20, c.h - 24, 34); g.fill();
  g.fillStyle = 'rgba(255,255,255,.12)';
  for (let i = 0; i < 25; i++) { g.beginPath(); g.arc(c.x + 20 + r() * (c.w - 40), c.y + 30 + r() * (c.h - 50), 1 + r() * 2, 0, 7); g.fill(); }
  // blanket path (east): quilted squares
  const b = F.blanket;
  for (let x = b.x; x < b.x + b.w; x += 40) {
    for (let y = b.y; y < b.y + b.h; y += 40) {
      g.fillStyle = ((x + y) / 40) % 2 ? '#f3a6c9' : '#c9a2f3';
      rr(g, x + 1, y + 1, 38, 38, 8); g.fill();
      g.strokeStyle = 'rgba(255,255,255,.6)'; g.setLineDash([4, 4]); g.lineWidth = 1.5; rr(g, x + 5, y + 5, 30, 30, 6); g.stroke(); g.setLineDash([]);
    }
  }
  // hill top glow
  const h = F.hill;
  const gr = g.createRadialGradient(h.x, h.y, 10, h.x, h.y, h.r);
  gr.addColorStop(0, 'rgba(255,225,160,.35)'); gr.addColorStop(1, 'rgba(255,225,160,0)');
  g.fillStyle = gr; g.beginPath(); g.arc(h.x, h.y, h.r, 0, 7); g.fill();
}

// ================== room props ==================

export function bed(g, o) {
  const w = o.w, h = o.h; // footprint, drawn from top-left at (-w/2, -h)
  g.save(); g.translate(-w / 2, -h);
  g.fillStyle = 'rgba(20,10,40,.25)'; rr(g, 4, 10, w, h, 12); g.fill();
  rr(g, 0, 0, w, h, 12); fillStroke(g, '#7a4b33');
  rr(g, 6, 6, w - 12, h - 12, 10); fillStroke(g, '#fff6e8', 1.5);
  // pillow
  rr(g, 14, 12, w - 28, 34, 14); fillStroke(g, '#ffffff', 1.5);
  // blanket
  const bl = o.blanket || '#ff8fc8';
  rr(g, 6, 52, w - 12, h - 58, 10); fillStroke(g, bl, 1.5);
  g.save(); rr(g, 6, 52, w - 12, h - 58, 10); g.clip();
  if (o.pattern === 'stripes') { g.fillStyle = 'rgba(120,110,100,.35)'; for (let x = 10; x < w; x += 14) g.fillRect(x, 52, 5, h); }
  if (o.pattern === 'hearts' || o.pattern === 'stars') { g.fillStyle = 'rgba(255,255,255,.55)'; for (let y = 64; y < h; y += 26) for (let x = 18; x < w - 6; x += 26) drawStarShape(g, x + (y % 52 ? 10 : 0), y, 6, 2.6, 5, 0); }
  g.restore();
  g.fillStyle = 'rgba(255,255,255,.25)'; rr(g, 6, 52, w - 12, 10, 6); g.fill();
  if (o.lump) { g.fillStyle = 'rgba(0,0,0,.12)'; g.beginPath(); g.ellipse(w * 0.55, h * 0.66, 20, 12, 0, 0, 7); g.fill(); g.fillStyle = bl; g.beginPath(); g.ellipse(w * 0.55, h * 0.64, 18, 11, 0, 0, 7); g.fill(); }
  // headboard
  rr(g, -4, -26, w + 8, 34, 12); fillStroke(g, '#8b5a3c');
  g.fillStyle = '#ffd76a'; drawStarShape(g, w / 2, -10, 9, 4, 5, 0);
  g.restore();
}

export function windowArt(g, o, t, state) {
  // a window on the wall; o.x,o.y = bottom-centre of the frame
  const w = o.w, h = o.h;
  g.save(); g.translate(-w / 2, -h);
  rr(g, -8, -8, w + 16, h + 16, 10); fillStroke(g, '#efe2c8');
  const sky = g.createLinearGradient(0, 0, 0, h);
  sky.addColorStop(0, '#0f0b3a'); sky.addColorStop(1, '#3b2a8a');
  rr(g, 0, 0, w, h, 6); g.fillStyle = sky; g.fill();
  g.fillStyle = '#fff';
  for (let i = 0; i < 14; i++) { const x = (i * 37) % w, y = (i * 23) % (h * 0.7); g.globalAlpha = 0.4 + 0.4 * Math.sin(t * 2 + i); g.fillRect(x, y, 2, 2); }
  g.globalAlpha = 1;
  // moon
  g.fillStyle = '#fff3c4'; g.beginPath(); g.arc(w * 0.78, h * 0.25, 14, 0, 7); g.fill();
  // rooftops outside
  g.fillStyle = '#1d1550'; g.beginPath(); g.moveTo(0, h); g.lineTo(0, h * 0.72); g.lineTo(w * 0.2, h * 0.6); g.lineTo(w * 0.4, h * 0.72); g.lineTo(w * 0.55, h * 0.66); g.lineTo(w * 0.75, h * 0.78); g.lineTo(w, h * 0.68); g.lineTo(w, h); g.fill();
  g.fillStyle = '#ffd76a'; g.fillRect(w * 0.15, h * 0.78, 5, 6); g.fillRect(w * 0.62, h * 0.82, 5, 6);
  // star drawing stuck on the glass
  const bright = o.starLight ?? 1;
  const flick = bright < 1 ? (0.5 + 0.5 * Math.sin(t * 9) * Math.sin(t * 3.3)) * (1 - bright) : 0;
  const L = Math.max(0.15, bright - flick * 0.5);
  g.save(); g.translate(w * 0.32, h * 0.42);
  g.shadowColor = `rgba(255,215,106,${L})`; g.shadowBlur = 24 * L;
  g.fillStyle = `rgba(255,${180 + 50 * L},${70 + 40 * L},${0.45 + 0.55 * L})`;
  drawStarShape(g, 0, 0, 22, 10, 5, 0);
  g.shadowBlur = 0; g.strokeStyle = 'rgba(120,70,20,.7)'; g.lineWidth = 1.5; g.stroke();
  g.fillStyle = INK; g.beginPath(); g.arc(-5, -2, 1.8, 0, 7); g.arc(5, -2, 1.8, 0, 7); g.fill();
  g.restore();
  // frame bars
  g.fillStyle = '#efe2c8'; g.fillRect(w / 2 - 3, 0, 6, h); g.fillRect(0, h / 2 - 3, w, 6);
  // curtains
  g.fillStyle = '#c86fa8';
  g.beginPath(); g.moveTo(-14, -12); g.quadraticCurveTo(14, h * 0.4, -4, h + 8); g.lineTo(-18, h + 8); g.closePath(); g.fill();
  g.beginPath(); g.moveTo(w + 14, -12); g.quadraticCurveTo(w - 14, h * 0.4, w + 4, h + 8); g.lineTo(w + 18, h + 8); g.closePath(); g.fill();
  g.fillStyle = '#efe2c8'; g.fillRect(-10, h + 6, w + 20, 8);
  g.restore();
}

export function shelf(g, o, t) {
  g.save();
  g.translate(0, -o.h);
  g.fillStyle = '#8b5a3c'; rr(g, -60, 0, 120, 12, 4); fillStroke(g, '#8b5a3c');
  // books
  const cols = ['#e86f8f', '#7fb3ff', '#ffd76a', '#9be3b5'];
  cols.forEach((c, i) => { rr(g, -54 + i * 13, -38 + (i % 2) * 6, 11, 38 - (i % 2) * 6, 2); fillStroke(g, c, 1.2); });
  // the toy that moves by itself: a spinning top
  const wob = o.wobble ? Math.sin(t * 7) * 0.35 : 0;
  g.save(); g.translate(30 + (o.wobble ? Math.sin(t * 2) * 6 : 0), 0); g.rotate(wob);
  g.beginPath(); g.moveTo(0, 0); g.lineTo(-14, -16); g.quadraticCurveTo(0, -30, 14, -16); g.closePath(); fillStroke(g, '#ff8fc8', 1.5);
  g.fillStyle = '#ffd76a'; g.fillRect(-12, -18, 24, 4);
  g.fillStyle = INK; g.fillRect(-1.5, -34, 3, 8);
  g.restore();
  g.restore();
}

export function door(g, o, t, open) {
  // door set in the top wall; (0,0) = bottom-centre
  const w = o.w, h = o.h;
  g.save(); g.translate(-w / 2, -h);
  rr(g, -8, -8, w + 16, h + 8, 6); fillStroke(g, '#efe2c8');
  rr(g, 0, 0, w, h, 4); fillStroke(g, open ? '#1a1240' : '#a8714f');
  if (!open) {
    g.strokeStyle = 'rgba(60,30,20,.4)'; g.lineWidth = 2; rr(g, 10, 12, w - 20, h * 0.38, 4); g.stroke(); rr(g, 10, h * 0.55, w - 20, h * 0.36, 4); g.stroke();
    g.fillStyle = '#ffd76a'; g.beginPath(); g.arc(w - 14, h * 0.52, 4, 0, 7); g.fill();
  }
  g.restore();
}

export function scooter(g) {
  shadow(g, 46, 10);
  g.strokeStyle = INK; g.lineWidth = 2;
  g.fillStyle = '#ff6fb0'; rr(g, -22, -10, 40, 7, 3); g.fill(); g.stroke();
  g.fillStyle = '#e8e3f0'; g.fillRect(14, -50, 4, 42); g.strokeRect(14, -50, 4, 42);
  g.fillStyle = '#ff6fb0'; rr(g, 6, -54, 22, 6, 3); g.fill(); g.stroke();
  g.fillStyle = INK; g.beginPath(); g.arc(-18, -3, 5, 0, 7); g.arc(18, -3, 5, 0, 7); g.fill();
}
export function book(g) {
  shadow(g, 30, 8);
  g.save(); g.rotate(-0.2);
  rr(g, -14, -12, 28, 18, 3); fillStroke(g, '#6f8fe8');
  g.fillStyle = '#fff6e2'; g.fillRect(-12, -10, 24, 3);
  g.fillStyle = '#ffd76a'; drawStarShape(g, 0, -3, 5, 2, 5, 0);
  g.restore();
}
export function nightstand(g) {
  shadow(g, 50, 12);
  rr(g, -24, -40, 48, 40, 5); fillStroke(g, '#8b5a3c');
  g.strokeStyle = 'rgba(40,20,10,.5)'; g.beginPath(); g.moveTo(-20, -20); g.lineTo(20, -20); g.stroke();
  g.fillStyle = '#ffd76a'; g.beginPath(); g.arc(0, -12, 2.5, 0, 7); g.fill();
  // little lamp
  g.fillStyle = '#ffe9b3'; g.beginPath(); g.moveTo(-10, -58); g.lineTo(10, -58); g.lineTo(14, -46); g.lineTo(-14, -46); g.closePath(); g.fill(); g.strokeStyle = INK; g.stroke();
  g.fillStyle = INK; g.fillRect(-1.5, -46, 3, 6);
}
export function toybox(g) {
  shadow(g, 76, 16);
  rr(g, -36, -42, 72, 42, 6); fillStroke(g, '#7fb3ff');
  rr(g, -38, -50, 76, 12, 5); fillStroke(g, '#5c8fe0');
  g.fillStyle = '#ffd76a'; drawStarShape(g, 0, -22, 10, 4.5, 5, 0);
  g.fillStyle = '#ff8fc8'; g.beginPath(); g.arc(-22, -54, 8, 0, 7); g.fill(); g.strokeStyle = INK; g.stroke();
  g.fillStyle = '#9be3b5'; rr(g, 12, -64, 14, 16, 3); g.fill(); g.stroke();
}
export function perch(g, o, t) {
  shadow(g, 40, 10);
  g.fillStyle = '#8b5a3c'; g.fillRect(-3, -70, 6, 70); g.strokeStyle = INK; g.lineWidth = 1.5; g.strokeRect(-3, -70, 6, 70);
  rr(g, -26, -74, 52, 7, 3); fillStroke(g, '#a8714f', 1.5);
}

// ================== street props ==================

export function houseFront(g, o, t) {
  // o.w wide, o.h tall facade; bottom-centre at (0,0)
  const w = o.w, h = o.h;
  g.save(); g.translate(-w / 2, -h);
  g.fillStyle = 'rgba(10,5,30,.3)'; g.fillRect(6, 8, w, h);
  g.fillStyle = o.color || '#e9c7a8'; g.fillRect(0, 0, w, h); g.strokeStyle = INK; g.lineWidth = 2; g.strokeRect(0, 0, w, h);
  // roof
  g.fillStyle = o.roof || '#b0476a';
  g.beginPath(); g.moveTo(-16, 4); g.lineTo(w / 2, -o.roofH); g.lineTo(w + 16, 4); g.closePath(); g.fill(); g.stroke();
  // brick hints
  g.strokeStyle = 'rgba(80,40,40,.15)'; g.lineWidth = 1;
  for (let y = 10; y < h; y += 14) { g.beginPath(); g.moveTo(0, y); g.lineTo(w, y); g.stroke(); }
  // windows
  for (const wd of o.windows || []) {
    const lit = wd.lit ?? true;
    rr(g, wd.x - 2, wd.y - 2, wd.w + 4, wd.h + 4, 4); fillStroke(g, '#f5ead2', 1.5);
    g.fillStyle = lit ? '#ffcf6a' : '#2a2160'; rr(g, wd.x, wd.y, wd.w, wd.h, 3); g.fill();
    if (lit) { g.fillStyle = 'rgba(255,255,255,.35)'; g.fillRect(wd.x + 3, wd.y + 3, wd.w * 0.3, wd.h - 6); }
    g.fillStyle = '#f5ead2'; g.fillRect(wd.x + wd.w / 2 - 1.5, wd.y, 3, wd.h); g.fillRect(wd.x, wd.y + wd.h / 2 - 1.5, wd.w, 3);
    if (wd.box) { rr(g, wd.x - 4, wd.y + wd.h, wd.w + 8, 9, 3); fillStroke(g, '#7a4b33', 1.5); g.fillStyle = '#ff8fc8'; for (let i = 0; i < 4; i++) { g.beginPath(); g.arc(wd.x + 4 + i * (wd.w / 3.4), wd.y + wd.h - 1, 4, 0, 7); g.fill(); } }
  }
  // door
  if (o.door) {
    const d = o.door;
    rr(g, d.x - 4, d.y - 4, d.w + 8, h - d.y + 4, 6); fillStroke(g, '#f5ead2', 1.5);
    rr(g, d.x, d.y, d.w, h - d.y, 4); fillStroke(g, d.color || '#6f3f9e', 1.5);
    g.fillStyle = '#ffd76a'; g.beginPath(); g.arc(d.x + d.w - 9, d.y + (h - d.y) * 0.55, 3, 0, 7); g.fill();
    if (d.num) { g.fillStyle = '#fff'; g.font = '700 12px Rubik'; g.textAlign = 'center'; g.fillText(d.num, d.x + d.w / 2, d.y - 8); }
  }
  // sign
  if (o.sign) {
    rr(g, w / 2 - o.sign.w / 2, o.sign.y, o.sign.w, 30, 8); fillStroke(g, o.sign.bg || '#2a1f63', 2);
    g.fillStyle = o.sign.fg || '#ffd76a'; g.font = '700 17px Rubik, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.direction = 'rtl'; g.fillText(o.sign.text, w / 2, o.sign.y + 16); g.direction = 'inherit';
  }
  // awning
  if (o.awning) {
    const a = o.awning;
    for (let i = 0; i < a.n; i++) {
      g.fillStyle = i % 2 ? '#fff6e2' : a.color;
      g.beginPath(); const x = a.x + i * a.w / a.n; g.moveTo(x, a.y); g.lineTo(x + a.w / a.n, a.y); g.lineTo(x + a.w / a.n, a.y + 22); g.quadraticCurveTo(x + a.w / a.n / 2, a.y + 32, x, a.y + 22); g.closePath(); g.fill();
    }
    g.strokeStyle = INK; g.lineWidth = 1.5; g.strokeRect(a.x, a.y, a.w, 22);
  }
  // balcony
  if (o.balcony) {
    const b = o.balcony;
    g.fillStyle = '#2a2160'; rr(g, b.x, b.y, b.w, 46, 4); g.fill();
    g.fillStyle = '#ffcf6a'; rr(g, b.x + 6, b.y + 4, b.w - 12, 38, 3); g.fill();
    // neighbour silhouette, waving gently
    g.fillStyle = '#4a2f6a';
    const bx = b.x + b.w / 2, wv = Math.sin(t * 3) * 0.3;
    g.beginPath(); g.arc(bx, b.y + 16, 8, 0, 7); g.fill();
    g.beginPath(); g.ellipse(bx, b.y + 40, 13, 16, 0, Math.PI, 0); g.fill();
    if (b.wave) { g.save(); g.translate(bx + 10, b.y + 28); g.rotate(-1 + wv); g.fillRect(0, -3, 16, 5); g.restore(); }
    g.strokeStyle = '#2b1b4a'; g.lineWidth = 2; g.fillStyle = '#c9bfe6';
    g.fillRect(b.x - 6, b.y + 40, b.w + 12, 6);
    for (let x = b.x - 4; x <= b.x + b.w + 4; x += 8) g.fillRect(x, b.y + 46, 3, 16);
    g.fillRect(b.x - 6, b.y + 62, b.w + 12, 4);
  }
  g.restore();
}

export function streetLamp(g, o, t) {
  const on = o.on !== false;
  const fl = o.flicker ? (Math.sin(t * 23) > 0.3 ? 1 : 0.25) : 1;
  shadow(g, 36, 10);
  g.fillStyle = '#2f2a55'; rr(g, -9, -14, 18, 14, 3); g.fill();
  g.fillStyle = '#3d3670'; g.fillRect(-3.5, -130, 7, 118);
  g.strokeStyle = INK; g.lineWidth = 1.5; g.strokeRect(-3.5, -130, 7, 118);
  g.beginPath(); g.moveTo(-14, -128); g.lineTo(14, -128); g.lineTo(9, -160); g.lineTo(-9, -160); g.closePath();
  g.fillStyle = on ? `rgba(255,${200 + 30 * fl},${110 * fl},${0.6 + 0.4 * fl})` : '#4b4670'; g.fill(); g.stroke();
  g.fillStyle = '#3d3670'; g.beginPath(); g.moveTo(-16, -160); g.lineTo(16, -160); g.lineTo(0, -174); g.closePath(); g.fill(); g.stroke();
}

export function dreamLantern(g, o, t) {
  // save lantern in the dream world
  shadow(g, 30, 9);
  const b = Math.sin(t * 2 + (o.x || 0)) * 2;
  g.strokeStyle = INK; g.lineWidth = 1.5;
  g.fillStyle = '#8a74d6'; g.fillRect(-2.5, -70, 5, 70); g.strokeRect(-2.5, -70, 5, 70);
  g.save(); g.translate(0, -78 + b);
  rr(g, -13, -22, 26, 30, 8);
  g.fillStyle = o.lit ? '#ffe28a' : '#9a8fd0'; g.fill(); g.stroke();
  g.fillStyle = o.lit ? '#fff7d6' : '#c8bff0'; drawStarShape(g, 0, -7, 7, 3, 5, t);
  g.fillStyle = '#5b3aa8'; rr(g, -15, -27, 30, 7, 3); g.fill(); g.stroke();
  g.restore();
}

export function bush(g, o, t) {
  const s = o.s || 1;
  shadow(g, 80 * s, 18 * s);
  const shake = o.shake ? Math.sin(t * 30) * 2 : 0;
  g.save(); g.translate(shake, 0); g.scale(s, s);
  const c = o.c || ['#3f8a6c', '#56a884', '#7cc79f'];
  g.fillStyle = c[0]; g.beginPath(); g.ellipse(0, -24, 40, 26, 0, 0, 7); g.fill(); g.strokeStyle = INK; g.lineWidth = 2; g.stroke();
  g.fillStyle = c[1]; g.beginPath(); g.ellipse(-14, -32, 20, 15, 0, 0, 7); g.ellipse(14, -30, 22, 16, 0, 0, 7); g.fill();
  g.fillStyle = c[2]; g.beginPath(); g.ellipse(-6, -40, 12, 7, 0, 0, 7); g.fill();
  if (o.flowers) { g.fillStyle = o.flowers; for (let i = 0; i < 6; i++) { g.beginPath(); g.arc(-28 + i * 11, -22 - (i % 2) * 14, 3.5, 0, 7); g.fill(); } }
  g.restore();
}

export function tree(g, o, t) {
  shadow(g, 90, 22);
  g.fillStyle = '#6b4a3a'; rr(g, -10, -90, 20, 90, 6); fillStroke(g, '#6b4a3a');
  const sway = Math.sin(t * 0.8 + (o.x || 0)) * 2;
  g.save(); g.translate(sway, 0);
  const c = o.c || ['#2f7a63', '#3f9478', '#5fb895'];
  g.fillStyle = c[0]; g.beginPath(); g.arc(0, -120, 52, 0, 7); g.arc(-34, -96, 32, 0, 7); g.arc(34, -96, 32, 0, 7); g.fill();
  g.strokeStyle = INK; g.lineWidth = 2; g.stroke();
  g.fillStyle = c[1]; g.beginPath(); g.arc(-12, -132, 30, 0, 7); g.arc(18, -112, 26, 0, 7); g.fill();
  g.fillStyle = c[2]; g.beginPath(); g.arc(-18, -142, 12, 0, 7); g.fill();
  g.restore();
}

export function bench(g) {
  shadow(g, 90, 14);
  g.strokeStyle = INK; g.lineWidth = 2;
  g.fillStyle = '#8b5a3c';
  rr(g, -44, -34, 88, 9, 3); g.fill(); g.stroke();
  rr(g, -44, -54, 88, 9, 3); g.fill(); g.stroke();
  g.fillStyle = '#3d3670'; g.fillRect(-38, -25, 5, 25); g.fillRect(33, -25, 5, 25);
}
export function fence(g, o) {
  g.fillStyle = '#efe2f7'; g.strokeStyle = INK; g.lineWidth = 1.5;
  for (let x = -o.w / 2; x <= o.w / 2; x += 16) { rr(g, x - 4, -34, 9, 34, 3); g.fill(); g.stroke(); }
  g.fillRect(-o.w / 2, -24, o.w, 5); g.strokeRect(-o.w / 2, -24, o.w, 5);
}
export function flowerbed(g, o) {
  shadow(g, o.w, 16, 0.18);
  rr(g, -o.w / 2, -18, o.w, 18, 6); fillStroke(g, '#7a4b33', 1.5);
  const cols = ['#ff8fc8', '#ffd76a', '#b7a2ff', '#fff'];
  for (let i = 0; i < o.w / 12; i++) { g.fillStyle = cols[i % 4]; g.beginPath(); g.arc(-o.w / 2 + 8 + i * 12, -20 - (i % 2) * 5, 4.5, 0, 7); g.fill(); }
}
export function shopCounter(g, o, t) {
  // small display of lanterns in front of the lantern shop
  shadow(g, 110, 16);
  rr(g, -55, -34, 110, 34, 5); fillStroke(g, '#7a4b33');
  for (let i = 0; i < 4; i++) {
    const x = -40 + i * 27, c = ['#ffd76a', '#ff8fc8', '#9fd7ff', '#c9a2f3'][i];
    g.fillStyle = c; g.globalAlpha = 0.8 + 0.2 * Math.sin(t * 3 + i);
    rr(g, x - 8, -56, 16, 20, 5); g.fill(); g.globalAlpha = 1; g.strokeStyle = INK; g.stroke();
  }
}

export function cat(g, o, t) {
  shadow(g, 36, 9);
  const tail = Math.sin(t * 4) * 0.4;
  g.strokeStyle = INK; g.lineWidth = 2; g.fillStyle = '#f0a24a';
  g.save(); g.translate(14, -12); g.rotate(-0.8 + tail); rr(g, -3, -22, 6, 24, 3); g.fill(); g.stroke(); g.restore();
  g.beginPath(); g.ellipse(0, -12, 17, 12, 0, 0, 7); g.fill(); g.stroke();
  g.beginPath(); g.arc(-12, -26, 11, 0, 7); g.fill(); g.stroke();
  g.beginPath(); g.moveTo(-21, -31); g.lineTo(-19, -42); g.lineTo(-13, -35); g.closePath(); g.fill(); g.stroke();
  g.beginPath(); g.moveTo(-9, -36); g.lineTo(-3, -42); g.lineTo(-2, -31); g.closePath(); g.fill(); g.stroke();
  g.fillStyle = '#fff'; g.beginPath(); g.ellipse(-12, -21, 6, 4, 0, 0, 7); g.fill();
  eyes(g, -12, -28, 4.2, 2.2, Math.sin(t * 1.3) > 0.97);
  g.fillStyle = '#ff8fc8'; g.beginPath(); g.arc(-12, -23.5, 1.6, 0, 7); g.fill();
  g.strokeStyle = '#c46b20'; g.lineWidth = 2; g.beginPath(); g.moveTo(-2, -16); g.lineTo(2, -8); g.moveTo(5, -18); g.lineTo(8, -10); g.stroke();
}

// ================== dream forest props ==================

export function pillowTree(g, o, t) {
  const s = o.s || 1;
  shadow(g, 100 * s, 24 * s);
  g.save(); g.scale(s, s);
  // soft striped trunk
  rr(g, -12, -100, 24, 100, 10); fillStroke(g, '#f2e4ff');
  g.save(); rr(g, -12, -100, 24, 100, 10); g.clip();
  g.fillStyle = '#d9c2f5'; for (let y = -96; y < 0; y += 18) g.fillRect(-12, y, 24, 8);
  g.restore();
  const sway = Math.sin(t * 0.7 + (o.x || 0) * 0.01) * 3;
  g.translate(sway, 0);
  const hue = o.hue ?? 320;
  const pill = (x, y, w, h, l) => {
    rr(g, x - w / 2, y - h / 2, w, h, h * 0.45); fillStroke(g, `hsl(${hue}, 75%, ${l}%)`);
    g.fillStyle = 'rgba(255,255,255,.35)'; rr(g, x - w / 2 + 8, y - h / 2 + 5, w * 0.45, 6, 3); g.fill();
    g.strokeStyle = 'rgba(80,30,90,.25)'; g.lineWidth = 1.5; g.beginPath(); g.moveTo(x - w / 2 + 10, y); g.lineTo(x + w / 2 - 10, y); g.stroke();
  };
  pill(-30, -104, 70, 46, 80);
  pill(30, -110, 70, 46, 82);
  pill(0, -142, 84, 52, 86);
  g.fillStyle = '#ffd76a';
  for (let i = 0; i < 3; i++) { g.globalAlpha = 0.5 + 0.5 * Math.sin(t * 2 + i * 2 + (o.x || 0)); drawStarShape(g, -30 + i * 30, -160 + (i % 2) * 40, 4, 1.6, 4, 0); }
  g.globalAlpha = 1;
  g.restore();
}

export function cushion(g, o, t) {
  // a round floor cushion / pillow rock
  const s = o.s || 1;
  shadow(g, 70 * s, 18 * s);
  g.save(); g.scale(s, s);
  const hue = o.hue ?? 270;
  g.beginPath(); g.ellipse(0, -16, 34, 20, 0, 0, 7); fillStroke(g, `hsl(${hue}, 60%, 78%)`);
  g.fillStyle = `hsl(${hue}, 60%, 68%)`; g.beginPath(); g.arc(0, -16, 4, 0, 7); g.fill();
  g.strokeStyle = 'rgba(80,40,100,.3)'; g.lineWidth = 1.5;
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + 0.6; g.beginPath(); g.moveTo(Math.cos(a) * 6, -16 + Math.sin(a) * 4); g.lineTo(Math.cos(a) * 28, -16 + Math.sin(a) * 16); g.stroke(); }
  g.restore();
}

export function mushroom(g, o, t) {
  const s = o.s || 1;
  shadow(g, 40 * s, 10 * s);
  g.save(); g.scale(s, s);
  rr(g, -7, -26, 14, 26, 6); fillStroke(g, '#fff6e2', 1.5);
  g.beginPath(); g.ellipse(0, -28, 24, 15, 0, Math.PI, 0); g.closePath(); fillStroke(g, o.c || '#ff8fc8', 1.5);
  g.fillStyle = '#fff'; g.beginPath(); g.arc(-9, -34, 3, 0, 7); g.arc(6, -38, 2.5, 0, 7); g.arc(12, -31, 2, 0, 7); g.fill();
  if (o.glow) { g.globalAlpha = 0.25 + 0.15 * Math.sin(t * 2); g.fillStyle = '#fff3b0'; g.beginPath(); g.arc(0, -30, 30, 0, 7); g.fill(); g.globalAlpha = 1; }
  g.restore();
}

export function bigPillow(g, o, t) {
  // the landing pillow / trampoline: o.w, o.h
  const w = o.w, h = o.h, sq = o.squash || 0;
  shadow(g, w * 1.05, h * 0.5);
  g.save(); g.scale(1 + sq * 0.15, 1 - sq * 0.3);
  rr(g, -w / 2, -h, w, h, h * 0.42); fillStroke(g, o.c || '#f7c6e0', 2.5);
  g.fillStyle = 'rgba(255,255,255,.4)'; rr(g, -w / 2 + 16, -h + 8, w * 0.5, 9, 5); g.fill();
  g.strokeStyle = 'rgba(120,50,100,.35)'; g.lineWidth = 2; g.setLineDash([5, 5]);
  rr(g, -w / 2 + 10, -h + 10, w - 20, h - 20, h * 0.35); g.stroke(); g.setLineDash([]);
  if (o.tassels) { g.fillStyle = '#ffd76a'; for (const sx of [-1, 1]) for (const sy of [-1, 0]) { g.beginPath(); g.arc(sx * (w / 2 - 6), sy ? -h + 6 : -6, 6, 0, 7); g.fill(); } }
  if (o.slack) { g.strokeStyle = 'rgba(80,40,100,.4)'; g.lineWidth = 2; for (let i = 0; i < 3; i++) { g.beginPath(); g.moveTo(-w / 3 + i * w / 3 - 10, -h * 0.5); g.quadraticCurveTo(-w / 3 + i * w / 3, -h * 0.5 + 8, -w / 3 + i * w / 3 + 10, -h * 0.5); g.stroke(); } }
  g.restore();
}

export function nonaHouse(g, o, t) {
  shadow(g, 230, 40);
  // a big pillow house
  rr(g, -110, -150, 220, 150, 50); fillStroke(g, '#f6d7ea', 2.5);
  g.fillStyle = 'rgba(255,255,255,.35)'; rr(g, -90, -140, 120, 14, 7); g.fill();
  // roof: a folded blanket
  g.beginPath(); g.moveTo(-130, -120); g.quadraticCurveTo(0, -230, 130, -120); g.quadraticCurveTo(0, -160, -130, -120); fillStroke(g, '#b07ad8', 2.5);
  g.fillStyle = '#ffd76a'; for (let i = 0; i < 5; i++) drawStarShape(g, -80 + i * 40, -150 - Math.sin(i / 4 * Math.PI) * 30, 6, 2.6, 5, 0);
  // round door
  g.beginPath(); g.ellipse(0, -40, 30, 40, 0, Math.PI, 0); g.lineTo(30, 0); g.lineTo(-30, 0); g.closePath(); fillStroke(g, '#8a5cc8', 2.5);
  g.fillStyle = '#ffd76a'; g.beginPath(); g.arc(18, -34, 3.5, 0, 7); g.fill();
  // windows
  for (const sx of [-1, 1]) {
    g.beginPath(); g.arc(sx * 70, -80, 20, 0, 7); fillStroke(g, '#ffcf6a', 2.5);
    g.strokeStyle = '#f6d7ea'; g.lineWidth = 3; g.beginPath(); g.moveTo(sx * 70 - 20, -80); g.lineTo(sx * 70 + 20, -80); g.moveTo(sx * 70, -100); g.lineTo(sx * 70, -60); g.stroke();
  }
  // chimney with a soft puff
  rr(g, 60, -205, 22, 40, 6); fillStroke(g, '#c99be8', 2);
  g.fillStyle = 'rgba(255,255,255,.6)';
  for (let i = 0; i < 3; i++) { const k = (t * 0.4 + i / 3) % 1; g.globalAlpha = 1 - k; g.beginPath(); g.arc(71 + Math.sin(k * 6) * 6, -212 - k * 50, 6 + k * 10, 0, 7); g.fill(); }
  g.globalAlpha = 1;
}

export function nona(g, o, t) {
  // Nona Krit: a wise old pillow with glasses and a knitted shawl
  const b = Math.sin(t * 2) * 1.5;
  shadow(g, 60, 14);
  g.save(); g.translate(0, b);
  rr(g, -28, -70, 56, 66, 20); fillStroke(g, '#fbe3c2', 2.5);
  g.fillStyle = '#ffd76a'; for (const sx of [-1, 1]) for (const y of [-66, -8]) { g.beginPath(); g.arc(sx * 26, y, 5, 0, 7); g.fill(); }
  // shawl
  g.beginPath(); g.moveTo(-30, -34); g.quadraticCurveTo(0, -14, 30, -34); g.lineTo(26, -22); g.quadraticCurveTo(0, -2, -26, -22); g.closePath(); fillStroke(g, '#a66ad1', 2);
  g.fillStyle = '#ffd76a'; g.beginPath(); g.arc(0, -16, 3.5, 0, 7); g.fill();
  // face
  eyes(g, 0, -50, 9, 3, Math.sin(t * 0.9) > 0.96);
  g.strokeStyle = INK; g.lineWidth = 1.8; g.beginPath(); g.arc(-9, -50, 7, 0, 7); g.moveTo(9 + 7, -50); g.arc(9, -50, 7, 0, 7); g.moveTo(-2, -50); g.lineTo(2, -50); g.stroke();
  blush(g, 0, -41, 15, 4);
  smile(g, 0, -38, 5);
  // knitting needles
  g.strokeStyle = '#ffd76a'; g.lineWidth = 2; g.beginPath(); g.moveTo(-34, -30); g.lineTo(-20, -46); g.moveTo(-36, -36); g.lineTo(-16, -40); g.stroke();
  g.restore();
}

export function lili(g, o, t) {
  // Lili the little star: o.weak makes her dim
  const weak = o.weak ? 0.45 : 1;
  const b = Math.sin(t * 2.5) * 4;
  g.save(); g.translate(0, -50 + b);
  const glow = g.createRadialGradient(0, 0, 4, 0, 0, 44);
  glow.addColorStop(0, `rgba(255,230,150,${0.7 * weak})`); glow.addColorStop(1, 'rgba(255,230,150,0)');
  g.fillStyle = glow; g.beginPath(); g.arc(0, 0, 44, 0, 7); g.fill();
  g.rotate(Math.sin(t * 1.5) * 0.12);
  g.fillStyle = o.weak ? '#e8d59a' : '#ffd76a'; drawStarShape(g, 0, 0, 22, 11, 5, 0);
  g.strokeStyle = '#b07a20'; g.lineWidth = 2; g.stroke();
  eyes(g, 0, -1, 5.5, 2.2, Math.sin(t * 1.1) > 0.95);
  blush(g, 0, 4, 9, 2.6);
  smile(g, 0, 6, 3);
  g.restore();
}

export function lever(g, o, t) {
  shadow(g, 40, 10);
  rr(g, -18, -14, 36, 14, 5); fillStroke(g, '#c9a2f3');
  g.save(); g.translate(0, -12); g.rotate(o.on ? 0.7 : -0.7);
  g.fillStyle = '#efe2f7'; g.fillRect(-2.5, -36, 5, 36); g.strokeStyle = INK; g.lineWidth = 1.5; g.strokeRect(-2.5, -36, 5, 36);
  g.fillStyle = '#ff8fc8'; g.beginPath(); g.arc(0, -38, 8, 0, 7); g.fill(); g.stroke();
  g.restore();
}

export function post(g, o, t) {
  shadow(g, 30, 8);
  rr(g, -8, -56, 16, 56, 6); fillStroke(g, '#c9a2f3');
  g.fillStyle = '#ffd76a'; g.beginPath(); g.arc(0, -56, 9, 0, 7); g.fill(); g.strokeStyle = INK; g.stroke();
  if (o.knot) { g.strokeStyle = '#ffd76a'; g.lineWidth = 3; g.beginPath(); g.arc(0, -40, 10, 0, 7); g.stroke(); }
  if (o.glint) { g.globalAlpha = 0.5 + 0.5 * Math.sin(t * 5); g.fillStyle = '#fff'; drawStarShape(g, 10, -62, 6, 2, 4, t); g.globalAlpha = 1; }
}

export function softBridge(g, o) {
  // horizontal pillow bridge across the stream: drawn from (x0..x1) at y, o.len
  const L = o.len;
  g.fillStyle = 'rgba(20,10,50,.25)'; rr(g, -L / 2, -6, L, 52, 16); g.fill();
  for (let i = 0; i < L / 44; i++) {
    rr(g, -L / 2 + i * 44 + 2, -40, 40, 70, 14); fillStroke(g, i % 2 ? '#f7c6e0' : '#e2c6f7');
  }
}

export function threadBridge(g, o, t) {
  // a thread rope bridge across the canyon (vertical span, o.len)
  const L = o.len;
  g.strokeStyle = '#ffd76a'; g.lineWidth = 3;
  for (const sx of [-22, 22]) { g.beginPath(); g.moveTo(sx, 0); g.quadraticCurveTo(sx + 6, L / 2, sx, L); g.stroke(); }
  for (let y = 10; y < L; y += 18) { rr(g, -24, y, 48, 11, 4); fillStroke(g, '#f2e4ff', 1.5); }
}

export function hedge(g, o, t) {
  const w = o.w;
  shadow(g, w, 24);
  g.strokeStyle = INK; g.lineWidth = 2;
  for (let x = -w / 2 + 20; x <= w / 2 - 20; x += 34) {
    g.fillStyle = '#8b6fd6'; g.beginPath(); g.arc(x, -34, 26, 0, 7); g.fill(); g.stroke();
  }
  for (let x = -w / 2 + 34; x <= w / 2 - 34; x += 34) { g.fillStyle = '#a58cf0'; g.beginPath(); g.arc(x, -52, 18, 0, 7); g.fill(); }
  g.fillStyle = '#ffd1ec'; for (let x = -w / 2 + 20; x < w / 2; x += 23) { g.beginPath(); g.arc(x, -28 - (x % 3) * 8, 3, 0, 7); g.fill(); }
  if (o.gap) {
    // a little archway that only a small girl fits through
    g.fillStyle = '#1a1240'; g.beginPath(); g.ellipse(o.gap, -10, 18, 26, 0, Math.PI, 0); g.lineTo(o.gap + 18, 0); g.lineTo(o.gap - 18, 0); g.fill();
  }
  if (o.glimmer) {
    g.globalAlpha = 0.4 + 0.4 * Math.sin(t * 3);
    g.fillStyle = '#fff6c8'; drawStarShape(g, o.glimmer, -40, 7, 2.4, 4, t * 0.7);
    g.globalAlpha = 1;
  }
}

export function cave(g, o, t) {
  // Aviya's little cave: a heap of pillows with a small opening
  shadow(g, 200, 40);
  g.strokeStyle = INK; g.lineWidth = 2.5;
  g.fillStyle = '#8f78d8'; g.beginPath(); g.ellipse(0, -60, 100, 64, 0, Math.PI, 0); g.lineTo(100, 0); g.lineTo(-100, 0); g.closePath(); g.fill(); g.stroke();
  g.fillStyle = '#a990ee'; g.beginPath(); g.ellipse(-40, -86, 40, 22, -0.3, 0, 7); g.ellipse(40, -90, 44, 22, 0.3, 0, 7); g.fill();
  g.fillStyle = '#1a1240'; g.beginPath(); g.ellipse(0, -18, 20, 26, 0, Math.PI, 0); g.lineTo(20, 0); g.lineTo(-20, 0); g.fill();
  g.fillStyle = 'rgba(255,215,106,.7)'; g.globalAlpha = 0.5 + 0.3 * Math.sin(t * 2); g.beginPath(); g.arc(0, -16, 6, 0, 7); g.fill(); g.globalAlpha = 1;
}

export function nestTree(g, o, t) {
  shadow(g, 170, 40);
  rr(g, -22, -230, 44, 230, 16); fillStroke(g, '#f2e4ff', 2.5);
  g.save(); rr(g, -22, -230, 44, 230, 16); g.clip();
  g.fillStyle = '#d9c2f5'; for (let y = -226; y < 0; y += 26) g.fillRect(-22, y, 44, 11);
  g.restore();
  const sway = Math.sin(t * 0.6) * 3;
  g.save(); g.translate(sway, 0);
  const pill = (x, y, w, h, c) => { rr(g, x - w / 2, y - h / 2, w, h, h * 0.45); fillStroke(g, c, 2.5); g.fillStyle = 'rgba(255,255,255,.35)'; rr(g, x - w / 2 + 10, y - h / 2 + 6, w * 0.4, 7, 3); g.fill(); };
  pill(-70, -240, 110, 64, '#d7a8f0'); pill(70, -250, 110, 64, '#e8b6e6'); pill(0, -300, 140, 74, '#f3c6f0');
  // nest
  if (o.nest) {
    g.fillStyle = '#c9925f'; g.beginPath(); g.ellipse(0, -262, 34, 14, 0, 0, Math.PI); g.fill(); g.strokeStyle = INK; g.stroke();
    g.strokeStyle = '#ffd76a'; g.lineWidth = 2; g.beginPath(); g.ellipse(0, -262, 30, 8, 0, 0.2, Math.PI - 0.2); g.stroke();
    g.fillStyle = '#fff'; g.beginPath(); g.ellipse(0, -262, 26, 5, 0, Math.PI, 0); g.fill();
  } else {
    g.strokeStyle = 'rgba(140,90,60,.8)'; g.lineWidth = 2; g.setLineDash([3, 4]); g.beginPath(); g.ellipse(0, -262, 30, 10, 0, 0, Math.PI); g.stroke(); g.setLineDash([]);
  }
  g.restore();
}

export function starPedestal(g, o, t) {
  shadow(g, 120, 30);
  g.strokeStyle = INK; g.lineWidth = 2.5;
  rr(g, -46, -30, 92, 30, 10); fillStroke(g, '#c9a2f3', 2.5);
  rr(g, -30, -80, 60, 54, 12); fillStroke(g, '#e2c6f7', 2.5);
  const lit = o.lit;
  g.save(); g.translate(0, -126 + Math.sin(t * 1.6) * 4);
  if (lit) {
    const gl = g.createRadialGradient(0, 0, 6, 0, 0, 90); gl.addColorStop(0, 'rgba(255,230,140,.85)'); gl.addColorStop(1, 'rgba(255,230,140,0)');
    g.fillStyle = gl; g.beginPath(); g.arc(0, 0, 90, 0, 7); g.fill();
  }
  g.rotate(t * (lit ? 0.4 : 0.05));
  g.fillStyle = lit ? '#ffd76a' : '#7a6fa8'; drawStarShape(g, 0, 0, 34, 15, 5, 0);
  g.strokeStyle = lit ? '#b07a20' : '#4a3f7a'; g.lineWidth = 2.5; g.stroke();
  g.restore();
}

export function plate(g, o, t) {
  // pressure plate shaped like a flat star cushion
  const on = o.on;
  g.save(); g.scale(1, 0.5);
  g.fillStyle = on ? 'rgba(255,215,106,.35)' : 'rgba(0,0,0,.18)';
  g.beginPath(); g.arc(0, 0, 34, 0, 7); g.fill();
  g.fillStyle = on ? '#ffd76a' : '#b9a6ea';
  drawStarShape(g, 0, on ? 0 : -4, 28, 13, 5, 0);
  g.strokeStyle = INK; g.lineWidth = 2; g.stroke();
  g.restore();
}

export function sign(g, o) {
  shadow(g, 30, 8);
  g.fillStyle = '#c9a2f3'; g.fillRect(-3, -48, 6, 48);
  rr(g, -44, -74, 88, 30, 8); fillStroke(g, '#f2e4ff', 2);
  g.fillStyle = INK; g.font = '600 13px Rubik, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.direction = 'rtl'; g.fillText(o.text, 0, -59); g.direction = 'inherit';
}

export function stoneDoor(g, o, t) {
  shadow(g, 120, 24);
  rr(g, -60, -110, 120, 110, 50); fillStroke(g, '#7c6bc4', 2.5);
  rr(g, -40, -84, 80, 84, 36); fillStroke(g, o.open ? '#1a1240' : '#a58cf0', 2.5);
  if (!o.open) { g.fillStyle = '#ffd76a'; for (let i = 0; i < 3; i++) drawStarShape(g, -22 + i * 22, -50, 7, 3, 5, 0); }
}

// ================== pickups ==================

export function sparklePickup(g, o, t) {
  const b = Math.sin(t * 3 + (o.x || 0)) * 3;
  g.save(); g.translate(0, -16 + b);
  const gl = g.createRadialGradient(0, 0, 1, 0, 0, 16); gl.addColorStop(0, 'rgba(255,240,180,.9)'); gl.addColorStop(1, 'rgba(255,240,180,0)');
  g.fillStyle = gl; g.beginPath(); g.arc(0, 0, 16, 0, 7); g.fill();
  g.fillStyle = '#fff'; drawStarShape(g, 0, 0, 8, 2.6, 4, t * 1.5);
  g.restore();
}
export function featherPickup(g, o, t) {
  const b = Math.sin(t * 2 + (o.x || 0)) * 4;
  g.save(); g.translate(0, -22 + b); g.rotate(Math.sin(t * 1.5) * 0.3 - 0.4);
  const gl = g.createRadialGradient(0, 0, 1, 0, 0, 22); gl.addColorStop(0, 'rgba(255,200,200,.7)'); gl.addColorStop(1, 'rgba(255,200,200,0)');
  g.fillStyle = gl; g.beginPath(); g.arc(0, 0, 22, 0, 7); g.fill();
  g.fillStyle = '#8f8f9a'; g.beginPath(); g.ellipse(0, 0, 5, 16, 0, 0, 7); g.fill();
  g.fillStyle = '#d23a2a'; g.beginPath(); g.ellipse(0, 10, 4, 7, 0, 0, 7); g.fill();
  g.strokeStyle = INK; g.lineWidth = 1.2; g.beginPath(); g.moveTo(0, -16); g.lineTo(0, 20); g.stroke();
  g.restore();
}
export function nestPiece(g, o, t) {
  const b = Math.sin(t * 2.2 + (o.x || 0)) * 3;
  g.save(); g.translate(0, -20 + b);
  const gl = g.createRadialGradient(0, 0, 1, 0, 0, 28); gl.addColorStop(0, 'rgba(255,215,106,.6)'); gl.addColorStop(1, 'rgba(255,215,106,0)');
  g.fillStyle = gl; g.beginPath(); g.arc(0, 0, 28, 0, 7); g.fill();
  g.strokeStyle = INK; g.lineWidth = 1.5;
  if (o.piece === 'twigs') { g.strokeStyle = '#a06a3c'; g.lineWidth = 4; for (let i = 0; i < 3; i++) { g.beginPath(); g.moveTo(-14, -6 + i * 6); g.lineTo(14, -10 + i * 7); g.stroke(); } }
  if (o.piece === 'ribbon') { g.strokeStyle = '#ffd76a'; g.lineWidth = 4; g.beginPath(); g.moveTo(-14, 4); g.bezierCurveTo(-6, -16, 6, 16, 14, -4); g.stroke(); }
  if (o.piece === 'down') { g.fillStyle = '#fff'; for (let i = 0; i < 4; i++) { g.beginPath(); g.arc(-9 + i * 6, Math.sin(i) * 4, 6, 0, 7); g.fill(); } }
  g.restore();
}
export function itemGlint(g, o, t) {
  g.globalAlpha = 0.5 + 0.5 * Math.sin(t * 4);
  g.fillStyle = '#fff'; drawStarShape(g, 0, -14, 6, 2, 4, t);
  g.globalAlpha = 1;
}

// ================== creatures ==================

export function creature(g, kind, t, { mood = 'scared', scale = 1, flash = 0, calm = false } = {}) {
  g.save(); g.scale(scale, scale);
  const blink = Math.sin(t * 1.7) > 0.96 || calm;
  if (kind === 'bouncer') {
    // Bouncy Pillow
    const hop = Math.abs(Math.sin(t * 4)) * (calm ? 2 : 14);
    shadow(g, 56 - hop, 14);
    g.translate(0, -hop);
    const sq = Math.cos(t * 8) * 0.06;
    g.scale(1 + sq, 1 - sq);
    rr(g, -30, -50, 60, 48, 18); fillStroke(g, calm ? '#ffd9ec' : '#f7a6cf', 2.5);
    g.fillStyle = '#ffd76a'; for (const sx of [-1, 1]) for (const y of [-48, -6]) { g.beginPath(); g.arc(sx * 28, y, 5, 0, 7); g.fill(); }
    eyes(g, 0, -30, 10, 4, blink, mood === 'scared' ? Math.sin(t * 6) * 1.5 : 0);
    if (mood === 'scared' && !calm) { g.strokeStyle = INK; g.lineWidth = 2; g.beginPath(); g.moveTo(-16, -40); g.lineTo(-6, -37); g.moveTo(16, -40); g.lineTo(6, -37); g.stroke(); g.beginPath(); g.moveTo(-6, -17); for (let i = 0; i < 4; i++) g.lineTo(-6 + i * 4 + 2, -17 + (i % 2 ? -3 : 0)); g.stroke(); }
    else { blush(g, 0, -22, 16, 4); smile(g, 0, -18, 5); }
  } else if (kind === 'blanky') {
    // Shmichi: a little rolling blanket
    const roll = calm ? 0 : t * 3;
    shadow(g, 60, 14);
    g.save(); g.translate(0, -26);
    g.fillStyle = calm ? '#bfe3ff' : '#8fc8f5';
    g.beginPath(); g.arc(0, 0, 26, 0, 7); g.fill(); g.strokeStyle = INK; g.lineWidth = 2.5; g.stroke();
    g.save(); g.rotate(roll); g.strokeStyle = 'rgba(255,255,255,.7)'; g.lineWidth = 3;
    g.beginPath(); for (let a = 0; a < 12; a += 0.2) { const r = 3 + a * 1.8; g.lineTo(Math.cos(a) * r, Math.sin(a) * r); } g.stroke(); g.restore();
    g.fillStyle = 'rgba(255,255,255,.9)'; rr(g, -18, -6, 36, 20, 8); g.fill();
    eyes(g, 0, 2, 8, 3.2, blink);
    if (calm) smile(g, 0, 10, 4); else { g.strokeStyle = INK; g.lineWidth = 2; g.beginPath(); g.arc(0, 13, 3, 0, 7); g.stroke(); }
    g.restore();
    g.fillStyle = calm ? '#bfe3ff' : '#8fc8f5'; g.strokeStyle = INK; g.lineWidth = 2;
    g.beginPath(); g.moveTo(10, -6); g.quadraticCurveTo(36, -2, 44, 2 + Math.sin(t * 5) * 3); g.lineTo(40, 6); g.quadraticCurveTo(28, 4, 8, 0); g.closePath(); g.fill(); g.stroke();
  } else if (kind === 'puff') {
    // Pur-Pur: puffs up when scared
    const puff = calm ? 0.85 : 1 + 0.15 * Math.sin(t * 5) + (mood === 'scared' ? 0.15 : 0);
    shadow(g, 50, 12);
    g.translate(0, -30);
    g.scale(puff, puff);
    g.fillStyle = calm ? '#fff0c8' : '#ffd98a';
    g.beginPath();
    for (let i = 0; i < 18; i++) { const a = i / 18 * Math.PI * 2, r = i % 2 ? 26 : 30; g.lineTo(Math.cos(a) * r, Math.sin(a) * r); }
    g.closePath(); g.fill(); g.strokeStyle = INK; g.lineWidth = 2.5; g.stroke();
    eyes(g, 0, -4, 9, 3.5, blink);
    blush(g, 0, 5, 15, 4);
    if (calm) smile(g, 0, 8, 4); else { g.fillStyle = INK; g.beginPath(); g.ellipse(0, 9, 3, 4, 0, 0, 7); g.fill(); }
  } else if (kind === 'feathery') {
    // a lonely feather sprite, rare on windy nights
    const fl = Math.sin(t * 2) * 6;
    shadow(g, 40, 10);
    g.translate(0, -40 + fl); g.rotate(Math.sin(t * 1.4) * 0.3);
    g.fillStyle = calm ? '#e6fbff' : '#cfe8ff'; g.beginPath(); g.ellipse(0, 0, 14, 32, 0, 0, 7); g.fill(); g.strokeStyle = INK; g.lineWidth = 2; g.stroke();
    g.beginPath(); g.moveTo(0, -32); g.lineTo(0, 38); g.stroke();
    eyes(g, 0, -6, 6, 2.6, blink); smile(g, 0, 4, 3);
  }
  if (flash > 0) { g.globalCompositeOperation = 'source-atop'; g.fillStyle = `rgba(255,255,255,${flash})`; g.fillRect(-60, -120, 120, 130); }
  g.restore();
}
