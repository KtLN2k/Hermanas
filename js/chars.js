// Hand-built characters: the three sisters and Dudidu, drawn in code.
// Each sister is a small 3D skeleton (hips, legs, shoulders, arms, head) seen from any
// yaw angle and drawn with outlined vector shapes, so every animation works in every
// direction and stays sharp at any size. Units match the old sprite pixels: Abigail is
// about 150 tall, feet at (0, 0), y grows downward.

const INK = '#3a2230';
const OL = 2.4; // outline width
const D2R = Math.PI / 180;

const SKIN = {
  abigail: ['#f6cba8', '#e6ad88'],
  arbel: ['#f5c7a2', '#e5aa84'],
  aviya: ['#e9b38c', '#d49a72'],
};

export const LOOK = {
  abigail: {
    body: { legL1: 25, legL2: 23, hipY: -52, hipW: 8, legW: 15, shY: -95, shW: 15, armL1: 20, armL2: 19, armW: 7.2, hemY: -57, hemW: 15, headCY: -122, headR: 24, torsoD: 9, hand: 4.2, shoe: 9 },
    hair: ['#6b4632', '#8d6247', '#523424'],
    shirt: ['#fbf8f1', '#e4ddd0'],
    pants: ['#f4f1ea', '#dcd7cd'],
    shoes: ['#ffffff', '#d9dde3'],
    sleeves: false,
  },
  arbel: {
    body: { legL1: 21, legL2: 21, hipY: -46, hipW: 7.5, legW: 12.5, shY: -85, shW: 14, armL1: 17, armL2: 16, armW: 8.6, hemY: -42, hemW: 15, headCY: -110, headR: 24, torsoD: 8, hand: 4, shoe: 9 },
    hair: ['#6a432d', '#8c5e41', '#4f3020'],
    shirt: ['#fcd5e7', '#f0b6d1'],
    pants: ['#f59ac1', '#e07ea9'],
    shoes: ['#f7a8d1', '#c9a2f0'],
    sleeves: true,
  },
  aviya: {
    body: { legL1: 11, legL2: 11, hipY: -26, hipW: 7, legW: 11.5, shY: -56, shW: 13, armL1: 12, armL2: 11, armW: 8.4, hemY: -20, hemW: 17, headCY: -81, headR: 24, torsoD: 9, hand: 3.8, shoe: 8.5 },
    hair: ['#4b3022', '#6c4733', '#37231a'],
    shirt: ['#d7375f', '#b92a4f'],
    pants: ['#3c4573', '#2d355d'],
    shoes: ['#f3eee8', '#f2b6c8'],
    sleeves: true,
  },
};

// ---------- small helpers ----------
const lerp = (a, b, k) => a + (b - a) * k;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

function dirVec(sw, out, s) {
  const th = sw * D2R, ph = out * D2R;
  return [s * Math.sin(ph) * Math.cos(th), Math.cos(ph) * Math.cos(th), Math.sin(th)];
}
function add(p, v, l) { return [p[0] + v[0] * l, p[1] + v[1] * l, p[2] + v[2] * l]; }

function tube(g, pts, w, fill, ink = INK) {
  g.lineCap = 'round'; g.lineJoin = 'round';
  g.beginPath();
  g.moveTo(pts[0][0], pts[0][1]);
  for (let i = 1; i < pts.length; i++) g.lineTo(pts[i][0], pts[i][1]);
  g.strokeStyle = ink; g.lineWidth = w + OL * 2; g.stroke();
  g.strokeStyle = fill; g.lineWidth = w; g.stroke();
}
function blob(g, fill, stroke = INK, lw = OL) {
  g.fillStyle = fill; g.fill();
  if (stroke) { g.strokeStyle = stroke; g.lineWidth = lw; g.lineJoin = 'round'; g.stroke(); }
}
function ell(g, x, y, rx, ry, rot = 0) { g.beginPath(); g.ellipse(x, y, Math.max(0.01, rx), Math.max(0.01, ry), rot, 0, Math.PI * 2); }

// ---------- poses ----------
function limb(sw = 0, out = 6, bend = 0) { return { sw, out, bend }; }

function basePose() {
  return {
    bob: 0, lean: 0, roll: 0, turn: 0, tilt: 0, nod: 0,
    legs: [limb(0, 3, 2), limb(0, 3, 2)],
    arms: [limb(0, 9, 10), limb(0, 9, 10)],
    eyes: 'open', mouth: 'smile', brows: 0, squash: 1, lift: 0,
  };
}

// Pose for an action at time t. o carries extra state (rising, k, talk...).
export function pose(who, act, t, o = {}) {
  const P = basePose();
  const tod = who === 'aviya';
  const blinkT = (t * 0.29 + (who === 'arbel' ? 0.37 : who === 'aviya' ? 0.71 : 0)) % 1;
  if (blinkT < 0.035) P.eyes = 'closed';
  const breathe = Math.sin(t * 2.3);
  switch (act) {
    case 'walk': {
      const p = t * Math.PI * 2 * (tod ? 1.9 : 1.6);
      const A = tod ? 20 : 26;
      for (let i = 0; i < 2; i++) {
        const ph = p + i * Math.PI;
        P.legs[i] = limb(A * Math.sin(ph), 3, 6 + 32 * Math.max(0, Math.cos(ph)));
        P.arms[i] = limb(-A * 0.85 * Math.sin(ph), tod ? 20 : 9, 14);
      }
      P.bob = -(tod ? 2.2 : 2.6) * Math.abs(Math.cos(p));
      if (tod) P.roll = 4 * Math.sin(p);
      P.nod = Math.sin(p * 2) * 1;
      break;
    }
    case 'run': {
      const p = t * Math.PI * 2 * 2.4;
      for (let i = 0; i < 2; i++) {
        const ph = p + i * Math.PI;
        P.legs[i] = limb(36 * Math.sin(ph), 4, 12 + 62 * Math.max(0, Math.cos(ph)));
        P.arms[i] = limb(-42 * Math.sin(ph), 12, 78);
      }
      P.bob = -4.5 * Math.abs(Math.cos(p));
      P.lean = 11;
      P.mouth = 'open';
      break;
    }
    case 'jump': {
      if (o.rising !== false) {
        P.legs = [limb(40, 4, 78), limb(-8, 4, 50)];
        P.arms = [limb(10, 150, 18), limb(10, 150, 18)];
        P.mouth = 'open';
      } else {
        P.legs = [limb(14, 6, 22), limb(-6, 6, 16)];
        P.arms = [limb(0, 112, 16), limb(0, 112, 16)];
        P.eyes = 'wide'; P.mouth = 'o';
      }
      break;
    }
    case 'hold': {
      const tr = Math.sin(t * 24) * 0.8;
      P.arms = [limb(72 + tr, 3, 22), limb(72 - tr, 3, 22)];
      P.legs = [limb(14, 5, 12), limb(-12, 5, 6)];
      P.lean = -7; P.mouth = 'flat'; P.brows = 1;
      break;
    }
    case 'push': {
      const p = t * Math.PI * 2 * 0.9;
      for (let i = 0; i < 2; i++) P.legs[i] = limb(-18 + 14 * Math.sin(p + i * Math.PI), 4, 18 + 14 * Math.max(0, Math.cos(p + i * Math.PI)));
      P.arms = [limb(86, 4, 6), limb(86, 4, 6)];
      P.lean = 16; P.mouth = 'flat'; P.brows = 1;
      break;
    }
    case 'cheer': {
      const h = Math.abs(Math.sin(t * 6.5));
      P.bob = -8 * h;
      P.legs = [limb(6, 6, 12 * (1 - h)), limb(-6, 6, 12 * (1 - h))];
      const w = Math.sin(t * 13) * 12;
      P.arms = [limb(8, 152 + w, 16), limb(8, 152 - w, 16)];
      P.eyes = 'happy'; P.mouth = 'open';
      break;
    }
    case 'wave': {
      P.arms[0] = limb(10, 150, 30 + 28 * Math.sin(t * 9));
      P.eyes = blinkT < 0.035 ? 'closed' : 'happy'; P.mouth = 'open';
      P.bob = breathe * 0.6;
      break;
    }
    case 'hurt': {
      P.lean = -14; P.roll = 6;
      P.arms = [limb(-10, 48, 40), limb(-10, 48, 40)];
      P.legs = [limb(10, 6, 14), limb(-14, 6, 8)];
      P.eyes = 'hurt'; P.mouth = 'o';
      break;
    }
    case 'sad': {
      P.tilt = 7; P.nod = 4;
      P.arms = [limb(4, 6, 4), limb(4, 6, 4)];
      P.eyes = 'sad'; P.mouth = 'sad'; P.bob = breathe * 0.4;
      break;
    }
    case 'scared': {
      const sh = Math.sin(t * 30) * 1.2;
      P.roll = sh; P.lean = -5;
      P.arms = [limb(40, 30, 110), limb(40, 30, 110)];
      P.eyes = 'wide'; P.mouth = 'o'; P.brows = -1;
      break;
    }
    case 'sleep': {
      P.tilt = 12; P.nod = 5;
      P.eyes = 'closed'; P.mouth = 'o';
      P.bob = Math.sin(t * 1.3) * 0.8;
      break;
    }
    case 'sit': {
      P.legs = [limb(84, 5, 82), limb(84, 5, 82)];
      P.arms = [limb(30, 8, 40), limb(30, 8, 40)];
      P.lift = -1; // lower to the ground
      P.bob = breathe * 0.5;
      break;
    }
    case 'cast': {
      const pu = Math.sin(t * 10) * 4;
      P.arms = [limb(96 + pu, 14, 4), limb(96 - pu, 14, 4)];
      P.legs = [limb(16, 6, 12), limb(-14, 6, 8)];
      P.lean = 5; P.eyes = 'open'; P.mouth = 'open'; P.brows = 1;
      break;
    }
    case 'throw': { // Abigail: a soft thread throw, k 0..1
      const k = o.k ?? (t * 1.6) % 1;
      const sw = k < 0.45 ? lerp(10, -70, k / 0.45) : lerp(-70, 120, Math.min(1, (k - 0.45) / 0.2));
      P.arms = [limb(sw, 14, 18), limb(20, 20, 30)];
      P.legs = [limb(18, 6, 14), limb(-16, 6, 8)];
      P.lean = k > 0.45 ? 10 : -4; P.mouth = 'open'; P.brows = 1;
      break;
    }
    case 'sing': { // Aviya: hands together, a little sway
      P.arms = [limb(52, 2, 104), limb(52, 2, 104)];
      P.roll = 5 * Math.sin(t * 3); P.tilt = 5 * Math.sin(t * 3);
      P.eyes = 'happy'; P.mouth = Math.sin(t * 7) > 0 ? 'open' : 'o';
      P.bob = -Math.abs(Math.sin(t * 3)) * 2;
      break;
    }
    case 'scooter': {
      const k = Math.sin(t * 7.5);
      P.arms = [limb(58, 6, 34), limb(58, 6, 34)];
      P.legs = [limb(4, 3, 8), limb(-18 + 26 * k, 4, 12 + 18 * Math.max(0, k))];
      P.lean = 7; P.lift = 7; P.mouth = 'open';
      break;
    }
    case 'battle': {
      P.arms = [limb(26 + breathe * 3, 18, 40), limb(30 - breathe * 3, 18, 40)];
      P.legs = [limb(14, 7, 12), limb(-14, 7, 8)];
      P.bob = breathe * 0.8; P.brows = 1;
      break;
    }
    default: { // idle / talk
      P.bob = breathe * 0.7;
      P.arms[0].sw = 2.5 * Math.sin(t * 1.2);
      P.arms[1].sw = 2.5 * Math.sin(t * 1.2 + 1);
      if (tod) { P.roll = 2.5 * Math.sin(t * 1.7); P.tilt = 3 * Math.sin(t * 1.7 + 0.5); P.arms[0].out = P.arms[1].out = 16; }
      // look around now and then
      const look = Math.sin(t * 0.37 + (who === 'arbel' ? 2 : 0));
      if (look > 0.92) P.turn = 18; else if (look < -0.95) P.turn = -14;
    }
  }
  if (o.talk) P.mouth = Math.sin(t * 17) > -0.1 ? 'open' : 'smile';
  if (o.mood === 'happy' && P.eyes === 'open') P.eyes = 'happy';
  if (o.mood === 'sad') { P.eyes = 'sad'; P.mouth = 'sad'; }
  if (o.mood === 'scared') { P.eyes = 'wide'; P.mouth = 'o'; P.brows = -1; }
  return P;
}

// ---------- the sister drawing ----------
// opts: { act, yaw (deg, 0 = facing the camera, 90 = facing right), talk, mood, rising, k, scale }
export function drawSister(g, who, t, x, y, opts = {}) {
  const L = LOOK[who];
  const B = L.body;
  const P = opts.pose || pose(who, opts.act || 'idle', t, opts);
  const yaw = (opts.yaw ?? 0) * D2R;
  const cy = Math.cos(yaw), sy = Math.sin(yaw);
  const sc = opts.scale ?? 0.5;
  g.save();
  g.translate(x, y);
  g.scale(sc * (opts.flip ? -1 : 1), sc * (opts.squash ? 1 / opts.squash : 1));
  if (opts.squash) g.scale(opts.squash, 1);
  if (opts.alpha != null) g.globalAlpha *= opts.alpha;

  const sitDrop = P.lift < 0 ? -B.hipY - B.legL2 - 5 : 0;
  const lift = P.lift > 0 ? P.lift : 0;
  const bob = P.bob + sitDrop - lift;
  const hip = [0, B.hipY + bob, 0];

  // upper-body transform: lean (forward) and roll (sideways) around the hips
  const lc = Math.cos(P.lean * D2R), ls = Math.sin(P.lean * D2R);
  const rc = Math.cos(P.roll * D2R), rs = Math.sin(P.roll * D2R);
  const U = (p) => {
    let dx = p[0] - hip[0], dy = p[1] - hip[1], dz = p[2] - hip[2];
    let y1 = dy * lc + dz * ls, z1 = -dy * ls + dz * lc;
    let x2 = dx * rc - y1 * rs, y2 = dx * rs + y1 * rc;
    return [x2 + hip[0], y2 + hip[1], z1 + hip[2]];
  };
  const proj = (p) => [p[0] * cy + p[2] * sy, p[1], -p[0] * sy + p[2] * cy];

  // ---- skeleton ----
  const legs = [0, 1].map((i) => {
    const s = i === 0 ? 1 : -1;
    const root = [s * B.hipW, hip[1], 0];
    const l = P.legs[i];
    const knee = add(root, dirVec(l.sw, l.out, s), B.legL1);
    const ankle = add(knee, dirVec(l.sw - l.bend, l.out, s), B.legL2);
    return { s, pts: [root, knee, ankle], depth: proj(knee)[2] + proj(ankle)[2] };
  });
  const shoulderY = B.shY + bob;
  const arms = [0, 1].map((i) => {
    const s = i === 0 ? 1 : -1;
    const root = U([s * B.shW, shoulderY + 3, 0]);
    const a = P.arms[i];
    const elbow = add(root, dirVec(a.sw, a.out, s), B.armL1);
    const hand = add(elbow, dirVec(a.sw + a.bend, a.out, s), B.armL2);
    const pr = [root, elbow, hand].map(proj);
    return { s, pts: pr, depth: pr[0][2] * 0.5 + pr[2][2] * 0.5 + pr[1][2] * 0.2 };
  });
  const shC = proj(U([0, shoulderY, 0]));
  const hemC = proj(U([0, B.hemY + bob, 0]));
  const neck = proj(U([0, shoulderY - 6, 0]));
  const headC = proj(U([0, B.headCY + bob + P.nod * 0.3, 0]));

  // ---- draw order ----
  const scooter = opts.act === 'scooter' && who === 'arbel';
  if (scooter) drawScooter(g, cy, sy, 'back');
  // long hair behind the body (Abigail)
  const hairBehind = cy > -0.3;
  if (who === 'abigail' && hairBehind) longHair(g, L, headC, B.headR, yaw + P.turn * D2R, P);
  for (const a of arms) if (a.depth < -3) drawArm(g, L, a, true);
  // legs, far first
  const lp = legs.map((l) => ({ ...l, pr: l.pts.map(proj) })).sort((a, b) => a.depth - b.depth);
  for (const l of lp) drawLeg(g, who, L, l, cy, sy);
  hips(g, L, proj(hip), B, cy, sy);
  // neck and torso
  tube(g, [[neck[0], neck[1] - 6], [neck[0], neck[1] + 6]], 8, SKIN[who][1]);
  torso(g, who, L, shC, hemC, cy, sy);
  if (who === 'abigail' && !hairBehind) longHair(g, L, headC, B.headR, yaw + P.turn * D2R, P);
  for (const a of arms) if (a.depth >= -3) drawArm(g, L, a, false);
  if (scooter) drawScooter(g, cy, sy, 'front');
  // head
  const tilt = (P.tilt + P.roll * 0.6) * D2R * (cy >= 0 ? 1 : -1) + ls * sy * 0.6;
  drawHead(g, who, headC[0], headC[1], B.headR, yaw + P.turn * D2R, tilt, P, t);
  g.restore();
}

function drawArm(g, L, a, far) {
  const who = L === LOOK.abigail ? 'abigail' : L === LOOK.arbel ? 'arbel' : 'aviya';
  const sk = SKIN[who];
  const col = L.sleeves ? L.shirt[far ? 1 : 0] : sk[far ? 1 : 0];
  const pts = a.pts.map((p) => [p[0], p[1]]);
  if (L.sleeves) {
    // sleeve to the wrist, skin hand
    tube(g, pts, L.body.armW, col);
    // puffed shoulder for Aviya and Arbel
    g.beginPath(); g.arc(pts[0][0], pts[0][1] + 1, L.body.armW * 0.72, 0, Math.PI * 2);
    blob(g, col);
  } else {
    tube(g, pts, L.body.armW, col);
  }
  const h = pts[2];
  g.beginPath(); g.arc(h[0], h[1], L.body.hand, 0, Math.PI * 2);
  blob(g, sk[far ? 1 : 0]);
}

function drawLeg(g, who, L, l, cy, sy) {
  const far = l.depth < -2;
  const pts = l.pr.map((p) => [p[0], p[1]]);
  tube(g, pts, L.body.legW, L.pants[far ? 1 : 0]);
  if (who === 'abigail') {
    // grey pinstripes on the wide trousers
    g.strokeStyle = far ? '#8a8e98' : '#777c88'; g.lineWidth = 1.3; g.lineCap = 'butt';
    for (const off of [-4.6, 0, 4.6]) {
      const o = offsetLine(pts, off);
      g.beginPath(); g.moveTo(o[0][0], o[0][1] + 3); for (let i = 1; i < o.length; i++) g.lineTo(o[i][0], o[i][1] - (i === o.length - 1 ? 2 : 0)); g.stroke();
    }
  }
  // shoe: heel to toe along the facing direction
  const an = l.pts[2];
  const heel = [an[0], an[1] + 1, an[2] - 2.5];
  const toe = [an[0], an[1] + 2, an[2] + 6.5];
  const ph = [heel[0] * cy + heel[2] * sy, heel[1]];
  const pt = [toe[0] * cy + toe[2] * sy, toe[1]];
  tube(g, [ph, pt], L.body.shoe, L.shoes[0]);
  // sole / stripe
  g.strokeStyle = L.shoes[1]; g.lineWidth = 2; g.lineCap = 'round';
  g.beginPath(); g.moveTo(ph[0], ph[1] + L.body.shoe * 0.32); g.lineTo(pt[0], pt[1] + L.body.shoe * 0.32); g.stroke();
}

function offsetLine(pts, off) {
  const out = [];
  for (let i = 0; i < pts.length; i++) {
    const a = pts[Math.max(0, i - 1)], b = pts[Math.min(pts.length - 1, i + 1)];
    let dx = b[0] - a[0], dy = b[1] - a[1];
    const d = Math.hypot(dx, dy) || 1;
    out.push([pts[i][0] - (dy / d) * off, pts[i][1] + (dx / d) * off]);
  }
  return out;
}

function projW(w, d, cy, sy) { return Math.sqrt((w * cy) ** 2 + (d * sy) ** 2); }

function hips(g, L, h, B, cy, sy) {
  const w = projW(B.hipW + B.legW * 0.5, B.torsoD * 0.9, cy, sy);
  g.beginPath();
  g.roundRect(h[0] - w, h[1] - 8, w * 2, 15, 6);
  blob(g, L.pants[0]);
}

function torso(g, who, L, sh, hem, cy, sy) {
  const B = L.body;
  const dx = hem[0] - sh[0], dy = hem[1] - sh[1];
  const len = Math.hypot(dx, dy);
  const ang = Math.atan2(-dx, dy);
  const wT = projW(B.shW + 2, B.torsoD, cy, sy);
  const wB = projW(B.hemW, B.torsoD + 1, cy, sy);
  g.save();
  g.translate(sh[0], sh[1]);
  g.rotate(ang);
  const path = () => {
    g.beginPath();
    g.moveTo(-wT + 6, -1);
    g.quadraticCurveTo(-wT, -1, -wT, 6);
    g.lineTo(-wB, len - 4);
    g.quadraticCurveTo(-wB, len, -wB + 4, len);
    g.lineTo(wB - 4, len);
    g.quadraticCurveTo(wB, len, wB, len - 4);
    g.lineTo(wT, 6);
    g.quadraticCurveTo(wT, -1, wT - 6, -1);
    g.closePath();
  };
  path();
  g.fillStyle = L.shirt[0]; g.fill();
  // soft cel shade on the side away from the light
  g.save(); path(); g.clip();
  g.fillStyle = L.shirt[1];
  g.fillRect(wB * 0.45, -4, wB, len + 8);
  g.fillRect(-wB - 2, len - 5, wB * 2 + 4, 6);
  // front details
  const vis = cy;
  if (vis > 0.15) {
    const D = B.torsoD;
    const F = (x) => x * cy + D * sy; // front surface x -> screen
    const k = cy; // squash
    g.globalAlpha = Math.min(1, (vis - 0.15) * 4);
    if (who === 'abigail') {
      // V neck with a thin bead necklace, three wooden buttons
      g.beginPath(); g.moveTo(F(-6.5), -1); g.lineTo(F(0), 14); g.lineTo(F(6.5), -1); g.closePath();
      blob(g, SKIN.abigail[0], INK, 1.6);
      g.strokeStyle = '#fffdf6'; g.lineWidth = 1.4;
      g.beginPath(); g.moveTo(F(-6), 0); g.quadraticCurveTo(F(0), 11, F(6), 0); g.stroke();
      g.strokeStyle = 'rgba(58,34,48,.35)'; g.lineWidth = 1;
      g.beginPath(); g.moveTo(F(0.4), 14); g.lineTo(F(0.8), len); g.stroke();
      for (const by of [18, 25, 32]) { ell(g, F(1.8), by, 1.9 * k + 0.4, 1.9); blob(g, '#cfb089', INK, 1); }
    } else if (who === 'arbel') {
      // bead necklace
      for (let i = 0; i <= 8; i++) {
        const u = i / 8 - 0.5;
        ell(g, F(u * 13), 1.5 + 6 * (1 - 4 * u * u), 1.5 * k + 0.4, 1.5);
        blob(g, '#ff4f9a', null);
      }
      // the magical cupcake cat
      ell(g, F(0), 20, 7.5 * k, 6.6); blob(g, '#ffffff', INK, 1.3);
      g.beginPath(); g.moveTo(F(-7), 22); g.quadraticCurveTo(F(0), 29, F(7), 22); g.lineTo(F(5), 26); g.lineTo(F(-5), 26); g.closePath(); blob(g, '#f58fc0', INK, 1.1);
      g.fillStyle = INK; ell(g, F(-2.5), 19, 0.9 * k + 0.2, 1.1); g.fill(); ell(g, F(2.5), 19, 0.9 * k + 0.2, 1.1); g.fill();
      const spr = ['#ff5a5a', '#ffd24a', '#5ac8ff', '#7be07b', '#b48cff'];
      spr.forEach((c, i) => { g.fillStyle = c; ell(g, F(-9 + i * 4.4), 12 + (i % 2) * 3, 0.9 * k + 0.2, 0.9); g.fill(); });
      g.fillStyle = 'rgba(160,90,140,.7)'; g.fillRect(F(-6), 30, 12 * k, 1.6);
    } else {
      // umbrella girl print
      g.fillStyle = '#ffffff';
      for (const [cx, cy2, r] of [[-5, 10, 2.6], [-2, 9, 3.2], [1, 10.5, 2.4]]) { ell(g, F(cx), cy2, r * k, r); g.fill(); }
      g.beginPath(); g.ellipse(F(3), 16, 6 * k + 0.1, 4.5, 0, Math.PI, 0); g.closePath(); blob(g, '#f7c3d3', INK, 1.1);
      g.strokeStyle = INK; g.lineWidth = 1.1; g.beginPath(); g.moveTo(F(3), 16); g.lineTo(F(2.4), 23); g.stroke();
      ell(g, F(-1.5), 23, 3.2 * k, 3); blob(g, '#f5a5bd', INK, 1);
      g.fillStyle = '#ffd7e3'; ell(g, F(-1.5), 27.5, 3 * k, 2.4); g.fill();
    }
    g.globalAlpha = 1;
  }
  g.restore();
  path();
  g.strokeStyle = INK; g.lineWidth = OL; g.lineJoin = 'round'; g.stroke();
  // ruffles / puffs on the shoulders, seen from the front or back
  if (who !== 'abigail' && Math.abs(cy) > 0.2) {
    g.fillStyle = L.shirt[0];
    for (const s of [-1, 1]) {
      const sx = s * wT * 0.86;
      for (let i = 0; i < 3; i++) {
        g.beginPath(); g.arc(sx - s * i * 3.2, 1 - i * 0.4, 2.6, Math.PI, 0); g.closePath();
        blob(g, L.shirt[0], INK, 1.1);
      }
    }
  }
  g.restore();
}

function longHair(g, L, hc, r, yaw, P) {
  const c = Math.cos(yaw), s = Math.sin(yaw);
  const hw = (r + 3) * Math.abs(c) + 11 * Math.abs(s);
  const x = hc[0] - r * 0.5 * s;
  const top = hc[1] - r * 0.4, bot = hc[1] + r * 1.9;
  const sway = Math.sin((P.bob || 0) * 0.5) * 1.5;
  g.beginPath();
  g.moveTo(x - hw, top);
  g.quadraticCurveTo(x - hw - 5, (top + bot) / 2, x - hw + 2 + sway, bot - 4);
  g.quadraticCurveTo(x - hw * 0.4, bot + 4, x + sway, bot - 2);
  g.quadraticCurveTo(x + hw * 0.4, bot + 4, x + hw - 2 + sway, bot - 4);
  g.quadraticCurveTo(x + hw + 5, (top + bot) / 2, x + hw, top);
  g.closePath();
  blob(g, L.hair[2]);
  // soft waves
  g.strokeStyle = 'rgba(255,220,190,.18)'; g.lineWidth = 2;
  for (const u of [-0.5, 0, 0.5]) {
    g.beginPath(); g.moveTo(x + u * hw, top + 8); g.quadraticCurveTo(x + u * hw + 4, (top + bot) / 2, x + u * hw - 1, bot - 8); g.stroke();
  }
}

// ---------- head ----------
function drawHead(g, who, x, y, r, yaw, tilt, P, t) {
  const L = LOOK[who];
  const sk = SKIN[who];
  const c = Math.cos(yaw), s = Math.sin(yaw);
  g.save();
  g.translate(x, y);
  g.rotate(tilt);

  // ponytail (Arbel) at the back of the head
  const pony = who === 'arbel';
  const ponyX = -r * 0.98 * s + 3 * c, ponyDepth = -c;
  if (pony && ponyDepth < 0.15) { ponytail(g, L, ponyX, -r * 0.35, s, c, t); scrunchie(g, ponyX, -r * 0.42, c); }
  // ears that peek from behind
  const EA = Math.PI / 2 + 0.24;
  const ears = [1, -1].map((e) => ({ e, x: r * 0.95 * Math.sin(yaw + e * EA), d: Math.cos(yaw + e * EA) }));
  for (const ea of ears) if (ea.d < 0.4) ear(g, who, ea.x, r * 0.12, sk, ea.d);
  // Aviya's flyaway wisps behind
  if (who === 'aviya') wisps(g, L, r, s, c, t, false);

  // head ball
  g.beginPath(); g.arc(0, 0, r, 0, Math.PI * 2);
  g.fillStyle = L.hair[0]; g.fill();
  g.save();
  g.beginPath(); g.arc(0, 0, r, 0, Math.PI * 2); g.clip();
  // face area
  if (c > -0.55) {
    const vis = c >= 0 ? 1 : 1 + c / 0.55;
    const fcx = r * 0.42 * s, fcy = r * 0.2;
    const frx = r * (0.58 + 0.3 * Math.max(0, c)) * vis, fry = r * 0.8;
    ell(g, fcx, fcy, frx, fry); g.fillStyle = sk[0]; g.fill();
    // bangs over the forehead, shaped per sister
    const top = fcy - fry;
    g.beginPath();
    g.moveTo(fcx - frx - 4, top - 6);
    g.lineTo(fcx + frx + 4, top - 6);
    const N = 18;
    for (let i = N; i >= 0; i--) {
      const u = i / N * 2 - 1;
      let hy;
      if (who === 'abigail') hy = top + r * (0.2 + 0.62 * u * u);
      else if (who === 'arbel') hy = top + r * (0.2 + 0.22 * u * u + 0.1 * u);
      else hy = top + r * (0.5 + 0.04 * Math.sin(u * 13)) + (Math.abs(u) > 0.8 ? r * 0.2 : 0);
      g.lineTo(fcx + u * (frx + 2), hy);
    }
    g.closePath();
    g.fillStyle = L.hair[0]; g.fill();
    if (who === 'abigail') { // center parting
      g.strokeStyle = L.hair[2]; g.lineWidth = 1.4;
      g.beginPath(); g.moveTo(fcx, top + r * 0.22); g.lineTo(fcx - r * 0.1 * s, -r * 0.95); g.stroke();
    }
  }
  // volume: soft shade low-right, hair shine top-left
  g.beginPath(); g.arc(0, 0, r + 2, 0, Math.PI * 2); g.arc(-r * 0.2, -r * 0.22, r * 1.02, 0, Math.PI * 2, true);
  g.fillStyle = 'rgba(80,30,50,.13)'; g.fill();
  g.strokeStyle = L.hair[1]; g.lineWidth = 3; g.lineCap = 'round'; g.globalAlpha = 0.75;
  g.beginPath(); g.arc(-r * 0.12 * s, 0, r * 0.8, -2.55 + s * 0.25, -1.75 + s * 0.25); g.stroke();
  g.globalAlpha = 1;
  g.restore();
  g.beginPath(); g.arc(0, 0, r, 0, Math.PI * 2);
  g.strokeStyle = INK; g.lineWidth = OL; g.stroke();

  // face features
  if (c > -0.15) face(g, who, r, yaw, P, t);
  for (const ea of ears) if (ea.d >= 0.4) ear(g, who, ea.x, r * 0.12, sk, ea.d);
  if (pony && ponyDepth >= 0.15) { ponytail(g, L, ponyX, -r * 0.35, s, c, t); scrunchie(g, ponyX, -r * 0.42, c); }
  if (who === 'aviya') { topknot(g, L, r, s, c, t); wisps(g, L, r, s, c, t, true); }
  g.restore();
}

function ear(g, who, x, y, sk, d) {
  const side = d > 0.4; // seen flat from the side
  ell(g, x, y, side ? 3.8 : 3.4, side ? 5 : 4.8);
  blob(g, sk[0], INK, 2);
  g.strokeStyle = 'rgba(58,34,48,.4)'; g.lineWidth = 1;
  g.beginPath(); g.arc(x + 0.3, y + 0.3, side ? 1.8 : 1.5, -1.2, 1.6); g.stroke();
  if (who === 'abigail') { g.beginPath(); g.arc(x, y + 4.4, 1.25, 0, 7); blob(g, '#fffaf0', INK, 0.8); }
}

function face(g, who, r, yaw, P, t) {
  const tod = who === 'aviya';
  const eyeR = tod ? [3.9, 5] : [3.4, 4.5];
  const ey = r * 0.13;
  for (const e of [-1, 1]) {
    const a = yaw + e * 0.43;
    const ca = Math.cos(a);
    if (ca < 0.08) continue;
    const ex = r * 0.8 * Math.sin(a);
    const sx = Math.max(0.3, ca);
    g.save(); g.translate(ex, ey); g.scale(sx, 1);
    eye(g, P.eyes, eyeR, e);
    // brow
    g.strokeStyle = INK; g.lineWidth = 1.5; g.lineCap = 'round';
    const by = -eyeR[1] - 4.2 - (P.eyes === 'wide' ? 1.5 : 0);
    const tiltB = P.brows * 1.4 * e;
    g.beginPath(); g.moveTo(-3.4, by + (P.eyes === 'sad' ? -e * 1.2 : tiltB)); g.quadraticCurveTo(0, by - 1.4, 3.4, by + (P.eyes === 'sad' ? e * 1.2 : -tiltB)); g.stroke();
    g.restore();
    // blush
    const ba = yaw + e * 0.82;
    if (Math.cos(ba) > 0.12) {
      g.fillStyle = 'rgba(255,120,140,.33)';
      ell(g, r * 0.82 * Math.sin(ba), r * 0.42, 4.6 * Math.cos(ba), 2.7); g.fill();
    }
  }
  const s = Math.sin(yaw), c = Math.cos(yaw);
  // nose
  if (Math.abs(s) < 0.72) {
    g.strokeStyle = 'rgba(58,34,48,.55)'; g.lineWidth = 1.3; g.lineCap = 'round';
    const nx = r * 0.9 * s;
    g.beginPath(); g.moveTo(nx - 1.2, r * 0.36); g.quadraticCurveTo(nx, r * 0.42, nx + 1.2, r * 0.36); g.stroke();
  } else {
    const sg = Math.sign(s);
    g.beginPath();
    g.moveTo(sg * (r - 1.5), r * 0.14);
    g.quadraticCurveTo(sg * (r + 3.2), r * 0.3, sg * (r - 0.5), r * 0.42);
    g.closePath();
    g.fillStyle = SKIN[who][0]; g.fill();
    g.strokeStyle = INK; g.lineWidth = 1.7; g.lineCap = 'round';
    g.beginPath(); g.moveTo(sg * (r - 0.6), r * 0.16); g.quadraticCurveTo(sg * (r + 3.2), r * 0.3, sg * (r - 0.5), r * 0.42); g.stroke();
  }
  // mouth
  const mx = r * 0.84 * s * (Math.abs(s) > 0.72 ? 0.97 : 1), my = r * 0.56;
  const mw = 5.6 * (0.45 + 0.55 * Math.abs(c));
  g.strokeStyle = INK; g.lineWidth = 1.6; g.lineCap = 'round';
  switch (P.mouth) {
    case 'open':
      g.beginPath(); g.moveTo(mx - mw, my - 1); g.quadraticCurveTo(mx, my + 8, mx + mw, my - 1); g.closePath();
      blob(g, '#8f2f45', INK, 1.4);
      g.fillStyle = '#ff8fa3'; ell(g, mx, my + 3.2, mw * 0.5, 1.6); g.fill();
      break;
    case 'o': ell(g, mx, my + 1, 2.1 * (0.5 + 0.5 * Math.abs(c)), 2.6); blob(g, '#8f2f45', INK, 1.3); break;
    case 'flat': g.beginPath(); g.moveTo(mx - mw * 0.7, my + 1); g.lineTo(mx + mw * 0.7, my + 1); g.stroke(); break;
    case 'sad': g.beginPath(); g.moveTo(mx - mw * 0.8, my + 3); g.quadraticCurveTo(mx, my - 1.5, mx + mw * 0.8, my + 3); g.stroke(); break;
    default: g.beginPath(); g.moveTo(mx - mw, my); g.quadraticCurveTo(mx, my + 4.6, mx + mw, my); g.stroke();
  }
}

function eye(g, kind, [rx, ry], e) {
  g.strokeStyle = INK; g.lineCap = 'round'; g.lineWidth = 1.8;
  if (kind === 'closed') { g.beginPath(); g.arc(0, -1, rx * 1.05, 0.25, Math.PI - 0.25); g.stroke(); return; }
  if (kind === 'happy') { g.beginPath(); g.arc(0, 1.5, rx * 1.05, Math.PI + 0.3, -0.3); g.stroke(); return; }
  if (kind === 'hurt') { g.beginPath(); g.moveTo(-rx, -ry * 0.6); g.lineTo(rx * 0.7, 0); g.lineTo(-rx, ry * 0.6); g.stroke(); return; }
  const k = kind === 'wide' ? 1.12 : 1;
  ell(g, 0, 0, rx * k, ry * k); g.fillStyle = '#2b1810'; g.fill();
  g.fillStyle = '#5b3a2a'; ell(g, 0, ry * 0.35, rx * 0.7 * k, ry * 0.45 * k); g.fill();
  g.fillStyle = '#fff';
  ell(g, rx * 0.25, -ry * 0.38, rx * 0.4, ry * 0.32); g.fill();
  ell(g, -rx * 0.35, ry * 0.42, rx * 0.18, ry * 0.15); g.fill();
  if (kind === 'sad') { // heavy lids
    g.fillStyle = 'rgba(58,34,48,.0)';
    g.strokeStyle = INK; g.lineWidth = 1.6;
    g.beginPath(); g.moveTo(-rx - 0.5, -ry * 0.35 - e * 0.6); g.lineTo(rx + 0.5, -ry * 0.35 + e * 0.6); g.stroke();
  }
}

function ponytail(g, L, x, y, s, c, t) {
  const sway = Math.sin(t * 2.6) * 3;
  const back = -s * 9; // swings out behind when seen from the side
  g.beginPath();
  g.moveTo(x - 6, y);
  g.quadraticCurveTo(x - 9 + back, y + 16, x + back * 1.6 + sway - 2, y + 34);
  g.quadraticCurveTo(x + back * 1.6 + sway + 6, y + 38, x + back * 1.2 + sway + 7, y + 26);
  g.quadraticCurveTo(x + 8 + back * 0.6, y + 12, x + 6, y);
  g.closePath();
  blob(g, L.hair[0]);
  g.strokeStyle = L.hair[1]; g.lineWidth = 1.8; g.globalAlpha = 0.7;
  g.beginPath(); g.moveTo(x, y + 4); g.quadraticCurveTo(x + back + sway, y + 18, x + back * 1.4 + sway + 2, y + 30); g.stroke();
  g.globalAlpha = 1;
}
function scrunchie(g, x, y, c) {
  for (let i = 0; i < 5; i++) {
    const a = i / 5 * Math.PI * 2;
    g.beginPath(); g.arc(x + Math.cos(a) * 3.4, y + Math.sin(a) * 2.4, 2.6, 0, 7);
    blob(g, '#ff7fb8', INK, 1);
  }
}
function topknot(g, L, r, s, c, t) {
  const bx = r * 0.15 * s, by = -r * 0.92;
  const w = Math.sin(t * 3) * 1.5;
  // a soft messy fountain of hair
  const tufts = [[-12, -9], [-7, -15], [-1, -18], [5, -16], [11, -10]];
  g.beginPath();
  g.moveTo(bx - 7, by + 3);
  let px = bx - 7, py = by + 3;
  for (const [tx, ty] of tufts) {
    g.quadraticCurveTo(bx + tx * 0.4, by - 2, bx + tx + w * (ty / -18), by + ty);
    g.quadraticCurveTo(bx + tx * 0.7, by + ty * 0.35, bx + tx * 0.35, by - 3);
  }
  g.quadraticCurveTo(bx + 8, by - 1, bx + 7, by + 3);
  g.closePath();
  blob(g, L.hair[0]);
  g.strokeStyle = L.hair[1]; g.lineWidth = 1.4;
  g.beginPath(); g.moveTo(bx - 1, by - 2); g.quadraticCurveTo(bx + w * 0.5, by - 9, bx - 1 + w, by - 15); g.stroke();
  // hair tie
  ell(g, bx, by + 1.5, 5.5, 2.8); blob(g, '#e0335e', INK, 1.2);
}
function wisps(g, L, r, s, c, t, front) {
  g.strokeStyle = L.hair[0]; g.lineWidth = 1.5; g.lineCap = 'round';
  const w = Math.sin(t * 2.2) * 1.5;
  const list = front ? [[-0.7, 1], [0.75, -1]] : [[-0.95, 1], [0.95, -1]];
  for (const [a, d] of list) {
    const ang = -Math.PI / 2 + a + s * 0.2;
    const px = Math.cos(ang) * r, py = Math.sin(ang) * r;
    g.beginPath(); g.moveTo(px, py); g.quadraticCurveTo(px + Math.cos(ang) * 6 + w, py + Math.sin(ang) * 6, px + Math.cos(ang + d * 0.6) * 9 + w, py + Math.sin(ang + d * 0.6) * 8); g.stroke();
  }
}

// ---------- Arbel's scooter ----------
// Deck under the feet (z from -20 to 24), two wheels, a column up to her hands.
function drawScooter(g, cy, sy, layer) {
  const P = (x, y, z) => [x * cy + z * sy, y, -x * sy + z * cy];
  const col0 = P(0, -8, 23), col1 = P(0, -72, 17);
  const colBehind = col1[2] < 0;
  if (layer === 'back') {
    for (const z of [-17, 21]) {
      const w = P(0, -5, z);
      ell(g, w[0], -5, 6.2 * Math.abs(sy) + 2.4 * Math.abs(cy), 6.2); blob(g, '#ff4f9a');
      ell(g, w[0], -5, 2.2 * Math.abs(sy) + 1, 2.2); g.fillStyle = '#ffd1e6'; g.fill();
    }
    const a = P(0, -7, -20), b = P(0, -7, 24);
    tube(g, [[a[0], a[1]], [b[0], b[1]]], 5, '#ff8fc3');
  }
  if ((layer === 'back') !== colBehind) return;
  tube(g, [[col0[0], col0[1]], [col1[0], col1[1]]], 4.4, '#f4f2f7');
  g.strokeStyle = '#ff8fc3'; g.lineWidth = 2.2; g.lineCap = 'round';
  g.beginPath(); g.moveTo(col0[0], col0[1] - 4); g.lineTo(lerp(col0[0], col1[0], 0.45), lerp(col0[1], col1[1], 0.45)); g.stroke();
  const hb = 15 * Math.abs(cy) + 2.5;
  tube(g, [[col1[0] - hb, col1[1]], [col1[0] + hb, col1[1]]], 4.4, '#ff6fae');
}

// ---------- Dudidu ----------
// Faces left. opts: { act: idle|perch|walk|fly|hover|glide|magic|wave|talk, talk }
export function drawDudidu(g, t, x, y, opts = {}) {
  const act = opts.act || 'idle';
  const sc = opts.scale ?? 0.5;
  g.save();
  g.translate(x, y);
  g.scale(sc * (opts.flip ? -1 : 1), sc);
  if (opts.alpha != null) g.globalAlpha *= opts.alpha;
  const flying = ['fly', 'hover', 'glide', 'magic'].includes(act);
  let flap = 0, bodyTilt = -0.32, bob = 0, headBob = Math.sin(t * 2.1) * 1.2, beak = 0;
  if (act === 'fly') { flap = Math.sin(t * 13) * 55; bodyTilt = -0.62; }
  if (act === 'hover') { flap = Math.sin(t * 17) * 48; bodyTilt = -0.4; bob = Math.sin(t * 3) * 2; }
  if (act === 'glide') { flap = -22 + Math.sin(t * 3) * 6; bodyTilt = -0.7; }
  if (act === 'magic') { flap = -62 + Math.sin(t * 8) * 14; bodyTilt = -0.25; bob = Math.sin(t * 4) * 3; }
  if (act === 'walk') { bob = -Math.abs(Math.sin(t * 9)) * 5; headBob = Math.sin(t * 18) * 1.5; }
  if (act === 'wave') { flap = -70 + Math.sin(t * 10) * 25; }
  if (opts.talk || act === 'talk') beak = Math.max(0, Math.sin(t * 16)) * 0.5;
  const blink = (t * 0.33) % 1 < 0.04;
  const raise = flying ? -12 : 0;
  g.translate(0, bob + raise);

  // tail
  g.save(); g.translate(13, -16); g.rotate(bodyTilt * 0.6 + (flying ? 0.25 : 0));
  g.beginPath(); g.moveTo(0, -4); g.quadraticCurveTo(14, -2, 22, 8); g.quadraticCurveTo(16, 12, 4, 6); g.closePath();
  blob(g, '#d9362c');
  g.strokeStyle = '#a8231d'; g.lineWidth = 1.2;
  g.beginPath(); g.moveTo(5, 0); g.lineTo(18, 7); g.moveTo(5, 3.5); g.lineTo(14, 9); g.stroke();
  g.restore();
  // far wing when flying
  if (flying || act === 'wave') wing(g, 2, -32, flap + 8, '#5c616a', flying ? 1.35 : 0.9);
  // legs
  if (!flying) {
    const k = act === 'walk' ? Math.sin(t * 9) * 2 : 0;
    for (const [lx, off] of [[-4, k], [5, -k]]) {
      g.strokeStyle = '#4c5058'; g.lineWidth = 3; g.lineCap = 'round';
      g.beginPath(); g.moveTo(lx, -8); g.lineTo(lx + off, -1); g.stroke();
      g.lineWidth = 2.2;
      g.beginPath(); g.moveTo(lx + off - 4, 0); g.lineTo(lx + off + 3, 0); g.stroke();
    }
  } else {
    g.strokeStyle = '#4c5058'; g.lineWidth = 3; g.lineCap = 'round';
    g.beginPath(); g.moveTo(2, -10); g.lineTo(8, -6); g.stroke();
  }
  // body
  g.save(); g.translate(2, -24); g.rotate(bodyTilt);
  ell(g, 0, 0, 14.5, 19); blob(g, '#8f959e');
  // belly scallops
  g.strokeStyle = 'rgba(255,255,255,.28)'; g.lineWidth = 1.2;
  for (let i = 0; i < 4; i++) for (let j = 0; j < 2; j++) { g.beginPath(); g.arc(-6 + j * 6 + (i % 2) * 3, -6 + i * 5, 2.6, 0.2, Math.PI - 0.2); g.stroke(); }
  g.restore();
  // near wing
  wing(g, 6, -34, flying || act === 'wave' ? flap : 0, '#737983', flying ? 1.45 : 1);
  // scarf band
  g.save(); g.translate(-4, -38); g.rotate(-0.25);
  g.beginPath(); g.roundRect(-11, -4, 22, 8, 4); blob(g, '#e8452c');
  g.fillStyle = '#ffd04a'; g.fillRect(-6, -3.4, 2.4, 6.8); g.fillRect(3, -3.4, 2.4, 6.8);
  g.fillStyle = '#f39b2b'; g.fillRect(-2, -3.4, 2.4, 6.8);
  g.restore();
  // scarf tails, waving
  const wv = Math.sin(t * (flying ? 9 : 3)) * (flying ? 4 : 1.5);
  for (const [dx, len, wid] of [[0, 18, 5.5], [4, 14, 5]]) {
    g.save(); g.translate(5 + dx, -37);
    g.beginPath(); g.moveTo(-2, 0); g.quadraticCurveTo(6 + wv, len * 0.5, 4 + wv * 1.5, len); g.lineTo(4 + wv * 1.5 + wid, len - 1); g.quadraticCurveTo(10 + wv, len * 0.5, wid, -1); g.closePath();
    blob(g, '#e8452c', INK, 1.6);
    g.fillStyle = '#ffd04a'; g.fillRect(2 + wv * 1.2, len * 0.55, wid, 2.2);
    g.restore();
  }
  // head
  g.save(); g.translate(-9, -50 + headBob);
  g.beginPath(); g.arc(0, 0, 13.5, 0, Math.PI * 2); blob(g, '#b7bcc3');
  g.strokeStyle = 'rgba(80,86,96,.35)'; g.lineWidth = 1;
  for (let i = 0; i < 3; i++) { g.beginPath(); g.arc(3 + i * 3, -6 + i * 4, 3, 0.3, Math.PI - 0.3); g.stroke(); }
  // white face patch and eye
  ell(g, -5, 0, 7, 6.2); g.fillStyle = '#f4f2ef'; g.fill();
  if (blink) { g.strokeStyle = INK; g.lineWidth = 1.6; g.beginPath(); g.arc(-6, 0, 3, 0.2, Math.PI - 0.2); g.stroke(); }
  else {
    g.beginPath(); g.arc(-6, -0.5, 3.6, 0, 7); blob(g, '#f1e7b4', INK, 1.2);
    g.fillStyle = '#121212'; g.beginPath(); g.arc(-6.6, -0.5, 2.1, 0, 7); g.fill();
    g.fillStyle = '#fff'; g.beginPath(); g.arc(-5.6, -1.6, 0.9, 0, 7); g.fill();
  }
  // beak
  g.save(); g.translate(-11, 3);
  g.beginPath(); g.moveTo(0, -3); g.quadraticCurveTo(-8, -4, -9, 4); g.quadraticCurveTo(-7, 2.5, -4, 2.5); g.quadraticCurveTo(-1, 2.5, 0, 2); g.closePath();
  blob(g, '#26272b', INK, 1.4);
  g.rotate(beak);
  g.beginPath(); g.moveTo(-1, 2.5); g.quadraticCurveTo(-5, 3, -5, 6); g.quadraticCurveTo(-2, 6, 0, 4); g.closePath();
  blob(g, '#3a3b40', INK, 1.2);
  g.restore();
  g.restore();
  if (act === 'magic') {
    g.fillStyle = '#fff3b0';
    for (let i = 0; i < 4; i++) {
      const a = t * 3 + i * 1.57;
      const sx = Math.cos(a) * 26, syy = -40 + Math.sin(a) * 20;
      star(g, sx, syy, 3.4 + Math.sin(t * 8 + i) * 1.2);
    }
  }
  g.restore();
}

function wing(g, x, y, angDeg, col, k) {
  g.save(); g.translate(x, y); g.rotate(angDeg * D2R);
  g.beginPath();
  g.moveTo(-4, -3);
  g.quadraticCurveTo(10, -6, 20 * k, 12);
  g.lineTo(17 * k, 15); g.lineTo(14 * k, 13); g.lineTo(11 * k, 17); g.lineTo(8 * k, 14); g.lineTo(5, 17);
  g.quadraticCurveTo(-4, 10, -4, -3);
  g.closePath();
  blob(g, col);
  g.strokeStyle = 'rgba(255,255,255,.22)'; g.lineWidth = 1;
  g.beginPath(); g.moveTo(2, 2); g.lineTo(14 * k, 11); g.moveTo(1, 7); g.lineTo(9 * k, 13); g.stroke();
  g.restore();
}

function star(g, x, y, r) {
  g.beginPath();
  for (let i = 0; i < 8; i++) {
    const a = i * Math.PI / 4, rr = i % 2 ? r * 0.38 : r;
    g.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr);
  }
  g.closePath(); g.fill();
}

// ---------- compatibility with the old sprite names ----------
const DIR_YAW = { down: 0, side: 90, up: 180 };
export function parseAnim(who, anim) {
  if (who === 'dudidu') return { act: { perch: 'idle', front: 'idle', back: 'idle', pose: 'idle' }[anim] || anim };
  const m = /^(idle|walk|run|jump)_(down|up|side)$/.exec(anim);
  if (m) return { act: m[1], yaw: DIR_YAW[m[2]] };
  if (anim === 'scooter' || anim === 'scooter_wave') return { act: 'scooter', yaw: 90 };
  if (anim === 'laugh') return { act: 'cheer', yaw: 0 };
  if (anim === 'pose') return { act: 'idle', yaw: 0 };
  return { act: anim, yaw: 0 };
}

export function drawCharacter(g, who, t, x, y, opts = {}) {
  if (who === 'dudidu') drawDudidu(g, t, x, y, opts);
  else drawSister(g, who, t, x, y, opts);
}

// ---------- portraits (HUD, dialogue) ----------
const PORTRAIT_BG = { abigail: ['#ffe9c7', '#ffd28a'], arbel: ['#ffe0ef', '#ffb3d6'], aviya: ['#ffd9de', '#ff9fb2'], dudidu: ['#e1f2ff', '#a9d7ff'] };
export function portraitCanvas(who, size = 160, mood = 'happy') {
  const c = document.createElement('canvas');
  c.width = c.height = size;
  const g = c.getContext('2d');
  const [a, b] = PORTRAIT_BG[who];
  const gr = g.createLinearGradient(0, 0, 0, size);
  gr.addColorStop(0, a); gr.addColorStop(1, b);
  g.fillStyle = gr; g.fillRect(0, 0, size, size);
  const k = size / 160;
  if (who === 'dudidu') {
    drawDudidu(g, 0.5, size * 0.6, size * 1.08, { act: 'idle', scale: 2.4 * k });
  } else {
    const B = LOOK[who].body;
    const sc = 2.45 * k;
    // frame the head and shoulders
    drawSister(g, who, 0.2, size * 0.5, size * 0.56 - B.headCY * sc, { act: 'idle', yaw: -16, mood, scale: sc, pose: Object.assign(pose(who, 'idle', 0.2, { mood }), { turn: 0, tilt: who === 'aviya' ? 4 : 0, roll: 0 }) });
  }
  return c;
}

export function makePortraits() {
  const out = {};
  for (const k of ['abigail', 'arbel', 'aviya', 'dudidu']) out[k] = portraitCanvas(k, 192).toDataURL('image/png');
  return out;
}
