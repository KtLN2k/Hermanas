// Maps: the sisters' room, Lantern Street and the Pillow Forest, with their objects and story scripts.
import * as art from './art.js';
import { E, burst, emit, rng, drawStarShape, drawSprite } from './engine.js';
import { sfx, playMusic } from './audio.js';
import { SISTERS, SIS_INFO } from './state.js';
import * as UI from './ui.js';

const ent = (o) => Object.assign({ kind: 'prop', r: 64 }, o);
const NAMES = { abigail: 'אביגיל', arbel: 'ארבל', aviya: 'אביה' };

export function buildMap(id, G) {
  const m = { room, street, forest }[id](G);
  m.id = id;
  m.buildGround = () => {
    const c = document.createElement('canvas');
    c.width = m.w; c.height = m.h;
    m.paint(c.getContext('2d'));
    m.groundCanvas = c;
  };
  return m;
}

// ---------- shared pieces ----------
function walls(w, h, t = 20) {
  return [{ x: 0, y: 0, w, h: t }, { x: 0, y: 0, w: t, h }, { x: w - t, y: 0, w: t, h }, { x: 0, y: h - t, w, h: t }];
}

function lamp(G, id, x, y, map, dream = true) {
  return ent({
    id, x, y, solid: [18, 10], bubbleH: 110,
    label: 'לשמור ולנוח',
    act: async (G2) => {
      for (const k of SISTERS) { const s = G2.state.sisters[k]; s.hp = s.maxHp; }
      G2.state.lastLamp = { map, x, y: y + 40 };
      G2.autosave();
      sfx('save');
      burst(x, y - 80, 20, { color: '#ffd76a', speed: 80 });
      UI.toast('נשמר ✦ כל האחיות נחו והחלימו');
      UI.updateHUD(G2);
    },
    draw: (g, t) => (dream ? art.dreamLantern(g, { x, lit: true }, t) : art.streetLamp(g, { on: true }, t)),
    light: { r: 260, dy: -80, glow: 'rgba(255,215,106,.35)' },
  });
}

function sparkle(G, id, x, y, opts = {}) {
  return ent({
    id, kind: 'sparkle', x, y, layer: 'top',
    hidden: (G2) => !!G2.state.taken[id] || (opts.when && !opts.when(G2)) || (opts.secret && !G2.flag(opts.secret)),
    draw: (g, t) => art.sparklePickup(g, { x }, t),
    light: { r: 70, dy: -16, a: 0.7, glow: 'rgba(255,240,180,.25)' },
    update: (G2, e) => {
      const a = G2.sis();
      if (Math.hypot(a.x - x, a.y - y) < 36) {
        G2.state.taken[id] = 1;
        sfx('sparkle');
        burst(x, y - 16, 10, { color: '#fff3b0', speed: 70 });
        G2.addSparkles(opts.value || 1, x, y);
        opts.onTake && opts.onTake(G2);
      }
    },
  });
}

function feather(G, id, x, y, opts = {}) {
  return ent({
    id, kind: 'feather', x, y, layer: 'top',
    secret: opts.secret, secretR: 260,
    hidden: (G2) => !!G2.state.taken[id] || (opts.secret && !G2.flag(opts.secret)) || (opts.when && !opts.when(G2)),
    draw: (g, t) => art.featherPickup(g, { x }, t),
    light: { r: 90, dy: -22, a: 0.7 },
    update: (G2) => {
      const a = G2.sis();
      if (!G2.scripts && Math.hypot(a.x - x, a.y - y) < 36) {
        G2.state.taken[id] = 1;
        G2.state.feathers++;
        sfx('pickup');
        burst(x, y - 20, 16, { color: '#ff9a8a', speed: 80 });
        UI.toast(`נוצה של דודידו! (${G2.state.feathers}/5)`);
        G2.addLightAll(4);
        if (opts.onTake) G2.run(() => opts.onTake(G2));
        else if (G2.state.feathers === 5) G2.run(async () => {
          G2.give('clothes', 'dudiduscarf');
          await G2.say('dudidu', 'כל חמש הנוצות! קבלו צעיף כמו שלי. דודידו!');
        });
      }
    },
  });
}

function nestPieceEnt(G, piece, x, y, opts = {}) {
  const key = 'nest_' + piece;
  return ent({
    id: key, x, y, layer: 'top',
    hidden: (G2) => G2.has('gifts', key) || G2.flag('nestBuilt') || (opts.secret && !G2.flag(opts.secret)),
    draw: (g, t) => art.nestPiece(g, { x, piece }, t),
    light: { r: 110, dy: -20, a: 0.8, glow: 'rgba(255,215,106,.3)' },
    update: (G2) => {
      const a = G2.sis();
      if (!G2.scripts && Math.hypot(a.x - x, a.y - y) < 40) {
        G2.give('gifts', key);
        sfx('pickup');
        burst(x, y - 20, 20, { color: '#ffd76a', speed: 90 });
        G2.run(async () => {
          const names = { twigs: 'ענפים רכים', ribbon: 'סרט זהב', down: 'פלומה רכה' };
          const n = ['twigs', 'ribbon', 'down'].filter((p) => G2.has('gifts', 'nest_' + p)).length;
          await G2.say(G2.active(), `${names[piece]}! זה חלק מקן. (${n}/3)`);
          if (n === 3) await G2.say('aviya', 'יש לנו את כל החלקים! בואו לעץ הגבוה בגבעה.');
          UI.updateHUD(G2);
        });
      }
    },
  });
}

function creatureEnt(G, id, species, x, y, opts = {}) {
  const e = ent({
    id, kind: 'creature', species, x, y, hx: x, hy: y, vx: 0, vy: 0, t: Math.random() * 10, wt: 0, flip: false,
    hidden: (G2) => !!G2.state.calmedIds[id] || (opts.when && !opts.when(G2)),
    draw: (g, t, me) => { if (me.flip) g.scale(-1, 1); art.creature(g, species, me.t, { mood: 'scared' }); },
    update: (G2, me, dt) => {
      me.t += dt;
      const a = G2.sis();
      const d = Math.hypot(a.x - me.x, a.y - me.y);
      me.wt -= dt;
      const flee = species === 'blanky' && d < 170;
      const R = opts.radius || 160;
      if (flee) {
        const k = 115 / Math.max(1, d);
        me.vx = (me.x - a.x) * k; me.vy = (me.y - a.y) * k;
      } else if (me.wt <= 0) {
        me.wt = 1.5 + Math.random() * 2;
        const ang = Math.random() * 6.28, sp = species === 'puff' ? 20 : 45;
        me.vx = Math.cos(ang) * sp; me.vy = Math.sin(ang) * sp;
        if (species === 'bouncer' && d < 200) { me.vx = (a.x - me.x) / d * 40; me.vy = (a.y - me.y) / d * 40; }
      }
      let nx = me.x + me.vx * dt, ny = me.y + me.vy * dt;
      if (Math.hypot(nx - me.hx, ny - me.hy) > R) { nx = me.x; ny = me.y; me.vx *= -1; me.vy *= -1; }
      if (!G2.blocked(nx, ny, 'abigail')) { me.x = nx; me.y = ny; }
      if (Math.abs(me.vx) > 1) me.flip = me.vx > 0;
      G2.encounterCool = Math.max(0, (G2.encounterCool || 0) - dt / 3);
      if (d < 44 && !G2.scripts && !(G2.encounterCool > 0) && G2.scene === 'world') {
        G2.run(async () => {
          const res = await G2.startBattle(species, { id, tutorial: opts.tutorial });
          if (res === 'calm' || res === 'tired') {
            G2.state.calmedIds[id] = res;
            opts.after && (await opts.after(G2, res));
          }
          G2.encounterCool = 1;
        });
      }
    },
  });
  return e;
}

// hedge strip along a rect (for walls drawn as soft bushes)
function hedgeRect(x, y, w, h, opts = {}) {
  const horiz = w >= h;
  return ent({
    x: x + w / 2, y: y + h, sortY: y + h,
    draw: (g, t) => {
      if (horiz) art.hedge(g, { w, glimmer: opts.glimmer, gap: opts.gap }, t);
      else {
        for (let yy = -h + 30; yy <= 0; yy += 32) { g.save(); g.translate(0, yy); art.hedge(g, { w: w + 30 }, t); g.restore(); }
      }
    },
  });
}

// ======================= ROOM =======================
function room(G) {
  const W = 960, H = 640;
  const m = {
    name: 'החדר שלנו', w: W, h: H, music: 'room', weather: 'room', bg: '#2a1f5c', dark: 0.28, darkTint: '#120d3a', noDudidu: true,
    spawns: { default: { x: 400, y: 420 }, door: { x: 862, y: 200, dir: 'down' }, start: { x: 250, y: 380 } },
    solids: [{ x: 0, y: 0, w: W, h: 160 }, { x: 0, y: 0, w: 22, h: H }, { x: W - 22, y: 0, w: 22, h: H }, { x: 0, y: H - 20, w: W, h: 20 }],
    paint: (g) => art.paintRoom(g, W, H),
  };
  const starLight = () => (G.flag('starDim') ? 0.35 : 1);
  m.entities = [
    ent({ x: 480, y: 138, sortY: 60, draw: (g, t) => art.windowArt(g, { w: 150, h: 100, starLight: starLight() }, t), light: { r: 200, dy: -50, a: 0.5 } }),
    ent({ x: 700, y: 118, sortY: 61, draw: (g, t) => art.shelf(g, { h: 0, wobble: G.flag('toyMove') }, t) }),
    ent({
      x: 870, y: 156, sortY: 62, ax: 862, ay: 190,
      draw: (g, t) => art.door(g, { w: 78, h: 118 }, t, false),
      label: 'לצאת',
      act: async (G2) => {
        if (G2.at('prologue', 3)) { sfx('door'); await G2.enterMap('street', 'home'); return; }
        if (G2.atLeast('prologue', 4)) { await G2.say(G2.active(), 'עכשיו כבר מאוחר. לילי צריכה אותנו כאן.'); return; }
        await G2.say(G2.active(), 'עוד לא. קודם מסתדרים בחדר.');
      },
    }),
    // beds
    ent({ x: 120, y: 330, solid: [130, 170], draw: (g) => art.bed(g, { w: 130, h: 170, blanket: '#f4efe4', pattern: 'stripes' }), label: (G2) => (G2.at('prologue', 5) ? 'להירדם' : null), act: sleepScript, ay: 345 }),
    ent({ x: 300, y: 330, solid: [130, 170], draw: (g) => art.bed(g, { w: 130, h: 170, blanket: '#ff8fc8', pattern: 'stars' }), label: (G2) => (G2.at('prologue', 5) ? 'להירדם' : null), act: sleepScript, ay: 345 }),
    ent({
      x: 650, y: 320, solid: [112, 150], ay: 335,
      draw: (g) => art.bed(g, { w: 112, h: 150, blanket: '#e8406f', pattern: 'stars', lump: !G.flag('gotDoll') }),
      label: (G2) => (G2.at('prologue', 5) ? 'להירדם' : !G2.flag('gotDoll') && G2.at('prologue', 1) ? 'להרים את השמיכה' : null),
      act: async (G2, e) => {
        if (G2.at('prologue', 5)) return sleepScript(G2, e);
        if (G2.active() !== 'aviya') { await G2.say(G2.active(), 'יש משהו קטן מתחת לשמיכה של אביה. אולי אביה תחפש? (מחליפים בדיוקנאות בצד)'); return; }
        G2.set('gotDoll'); G2.give('gifts', 'doll'); sfx('pickup');
        await G2.say('aviya', 'הבובה שלי! היא הסתתרה מתחת לשמיכה.');
        await itemsCheck(G2);
      },
    }),
    ent({
      x: 207, y: 258, solid: [48, 18],
      draw: (g, t) => { art.nightstand(g); if (!G.flag('gotBook') && G.atLeast('prologue', 1)) art.itemGlint(g, {}, t); },
      light: { r: 160, dy: -50, glow: 'rgba(255,220,150,.35)' },
      label: (G2) => (!G2.flag('gotBook') && G2.at('prologue', 1) ? 'לחפש' : null),
      act: async (G2) => {
        if (G2.active() !== 'abigail') { await G2.say(G2.active(), 'זה ספר הכוכבים של אביגיל. היא צריכה למצוא אותו בעצמה. (מחליפים לאביגיל)'); return; }
        G2.set('gotBook'); G2.give('gifts', 'book'); sfx('pickup');
        await G2.say('abigail', 'הנה הספר שלי, נפל מאחורי השידה. עכשיו אפשר לקרוא על כוכבים.');
        await itemsCheck(G2);
      },
    }),
    ent({
      x: 905, y: 238, hidden: (G2) => G2.flag('gotScooter'),
      draw: (g, t) => { g.rotate(-0.25); art.scooter(g); g.rotate(0.25); if (G.atLeast('prologue', 1)) art.itemGlint(g, {}, t); },
      label: (G2) => (G2.at('prologue', 1) ? 'לקחת' : null),
      act: async (G2) => {
        if (G2.active() !== 'arbel') { await G2.say(G2.active(), 'הקורקינט של ארבל! רק ארבל יודעת לסחוב אותו כמו שצריך. (מחליפים לארבל)'); return; }
        G2.set('gotScooter'); G2.give('gifts', 'scooter'); sfx('pickup');
        await G2.say('arbel', 'הקורקינט שלי! בלי קורקינט אני לא יוצאת לשום מקום.');
        await itemsCheck(G2);
      },
    }),
    ent({ x: 820, y: 560, solid: [72, 22], draw: (g) => art.toybox(g), label: 'להציץ', act: async (G2) => { await G2.say(G2.active(), 'קופסת צעצועים. הכול מסודר… חוץ מהצעצוע על המדף, שזז לבד.'); } }),
    // Lili at the window
    ent({ x: 480, y: 215, layer: 'top', hidden: (G2) => !G2.flag('liliRoom'), draw: (g, t) => art.lili(g, { weak: true }, t), light: { r: 160, dy: -50, glow: 'rgba(255,230,150,.4)' } }),
    // Dudidu outside the window, briefly
    ent({ x: 520, y: 126, sortY: 63, hidden: (G2) => !G2.flag('dudiduWindow'), draw: (g, t) => drawSprite(g, 'dudidu', 'idle', t, 0, 0, { scale: 0.42 }) }),
  ];
  m.update = (G2, dt) => {
    const a = G2.sis();
    if (G2.at('prologue', 0) && !G2.flag('walked')) {
      m._walk = (m._walk || 0) + (G2.rt[G2.active()].moving ? dt : 0);
      if (m._walk > 1.4) { G2.set('walked'); UI.toast('יפה! עכשיו פותחים את התיק 🎒 בפינה'); UI.updateHUD(G2); }
    }
    if (G2.at('prologue', 2) && !G2.scripts && a.y < 270 && Math.abs(a.x - 480) < 140) G2.run(() => windowScene(G2));
  };
  m.onEnter = async (G2) => {
    if (G2.at('prologue', 0) && !G2.flag('intro')) {
      G2.set('intro');
      await UI.banner('הרמנס', 'מסע האחיות בעולם החלומות', 2400);
      await G2.say('narrator', 'ערב אחד, בעיר הפנסים, בבית אחד קטן, בחדר אחד עם שלוש מיטות…');
      await G2.say('narrator', 'גרות שלוש אחיות: אביגיל הגדולה, ארבל האמצעית, ואביה הקטנה.');
      await G2.say('abigail', 'כמעט זמן לישון. בואו נסדר קודם את החדר.');
      await G2.say('narrator', G2.touchHint('הזיזו את הג׳ויסטיק משמאל כדי ללכת.', 'הולכים עם החצים או WASD.'));
    }
    if (G2.at('prologue', 4)) await liliScene(G2);
  };
  return m;
}

async function itemsCheck(G) {
  UI.updateHUD(G);
  if (G.flag('gotBook') && G.flag('gotScooter') && G.flag('gotDoll')) {
    G.state.memory.includes('m_room') || G.state.memory.push('m_room');
    G.addLightAll(6);
    await G.say('arbel', 'מצאנו הכול! כל אחת והחפץ שלה.');
    await G.say('aviya', 'אביגיל… הכוכב בחלון. הוא עושה ככה…');
    G.setStep('prologue', 2);
  }
}

async function windowScene(G) {
  G.camTarget = { x: 480, y: 220 };
  for (const k of SISTERS) G.face(k, 'up');
  await G.wait(400);
  G.set('starDim'); sfx('out');
  await G.say('narrator', 'ציור הכוכב על החלון מהבהב… והאור שלו נחלש.');
  G.set('toyMove');
  await G.say('arbel', 'ראיתן? הצעצוע על המדף זז לבד!');
  G.set('dudiduWindow'); sfx('parrot');
  await G.say('narrator', 'מאחורי הזכוכית נוחת לרגע תוכי אפור עם צעיף. הוא קורא בשקט: "דו… די… דו…" ועף אל הלילה.');
  G.set('dudiduWindow', false);
  await G.say('aviya', 'תוכי! עם צעיף!');
  await G.say('abigail', 'משהו מוזר קורה הערב. בואו נציץ רגע ברחוב, ונחזור לפני השינה.');
  G.setStep('prologue', 3);
}

async function liliScene(G) {
  if (G.flag('liliRoom')) return;
  G.set('liliRoom');
  G.camTarget = { x: 480, y: 240 };
  sfx('star');
  await G.wait(500);
  await G.say('narrator', 'בחלון מופיעה כוכבית קטנה, חלשה, ומבקשת להיכנס.');
  await G.say('lili_weak', 'שלום… אני לילי. אני מעולם החלומות.');
  await G.say('lili_weak', 'הכוכבים שמאירים את החלומות של כל הילדים מתחילים לכבות. שומר הלילה עייף כל כך, שהוא שכח איך לדאוג לאחרים, ונרדם בעצמו.');
  await G.say('abigail', 'אז מה אפשר לעשות?');
  await G.say('lili_weak', 'אם תירדמו יחד, תוכלו להגיע אליי. אבל אף אחת לא צריכה לעשות הכול לבד. ביחד.');
  const c = await G.choice('arbel', 'נעזור לה?', ['כן! נעזור ביחד', 'רגע, אני קצת מפחדת']);
  if (c === 1) {
    await G.say('aviya', 'גם אני קצת מפחדת. אבל אנחנו שלוש.');
    await G.say('abigail', 'מותר לפחד. נחזיק ידיים.');
  }
  await G.say('lili_weak', 'תודה. נתראה בחלום… במיטות, כולן יחד.');
  G.setStep('prologue', 5);
}

async function sleepScript(G) {
  if (!G.at('prologue', 5)) return;
  const c = await G.choice(G.active(), 'להירדם עכשיו, כולן יחד?', ['כן, לילה טוב', 'עוד רגע']);
  if (c) return;
  G.end();
  G.autosave();
  await UI.fade(true, 1200);
  await G.say('narrator', 'שלוש האחיות נכנסות למיטות. האורות כבים. בחוץ, פנס אחד מהבהב.');
  await G.say('narrator', 'ואז החדר מתחיל להשתנות… המיטות נעשות רכות, והשמיכות הופכות לעננים.');
  G.end();
  playMusic('dream');
  await UI.banner('פרק 1', 'יער הכריות', 2600);
  G.state.memory.includes('m_room') || G.state.memory.push('m_room');
  G.state.quest = 'ch1'; G.state.step = 0;
  await G.enterMap('forest', 'landing', { fadeOut: false });
}

// ======================= STREET =======================
function street(G) {
  const W = 2200, H = 900;
  const m = {
    name: 'רחוב הפנסים', w: W, h: H, music: 'city', weather: 'city', bg: '#141045', dark: 0.42, darkTint: '#0b0830', noDudidu: true,
    spawns: { default: { x: 300, y: 370 }, home: { x: 300, y: 372, dir: 'down' } },
    solids: [
      { x: 0, y: 0, w: W, h: 336 }, { x: 0, y: 0, w: 24, h: H }, { x: W - 24, y: 0, w: 24, h: H }, { x: 0, y: H - 24, w: W, h: 24 },
    ],
    paint: (g) => art.paintStreet(g, W, H),
  };
  const lampOut = () => G.flag('lampOut');
  const facade = (x, w, h, o, act) => ent(Object.assign({ x, y: 336, sortY: 300, ax: x + (o.doorX || 0), ay: 352, draw: (g, t) => art.houseFront(g, Object.assign({ w, h }, o), t) }, act));
  m.entities = [
    // our house
    facade(300, 300, 230, {
      color: '#f0d2b4', roof: '#b0476a', roofH: 70,
      windows: [{ x: 30, y: 40, w: 60, h: 50, box: true }, { x: 210, y: 40, w: 60, h: 50, box: true, lit: !G.flag('liliRoom') }],
      door: { x: 120, y: 120, w: 60, color: '#6f3f9e', num: '3' },
    }, {
      label: 'להיכנס הביתה',
      act: async (G2) => {
        if (G2.at('prologue', 3) && !G2.flag('lampOut')) {
          await G2.say(G2.active(), 'עוד רגע. השכנה במרפסת נראית מודאגת.');
          return;
        }
        sfx('door');
        await G2.enterMap('room', 'door');
      },
    }),
    // neighbour, with a balcony
    facade(700, 260, 250, {
      color: '#cbb6e6', roof: '#5b3aa8', roofH: 60,
      windows: [{ x: 26, y: 140, w: 50, h: 46 }, { x: 184, y: 140, w: 50, h: 46 }],
      balcony: { x: 90, y: 34, w: 80, wave: !G.flag('catBack') },
      door: { x: 105, y: 170, w: 50, color: '#3b6fa8' },
    }, {
      label: 'לדבר עם השכנה', bubbleH: 230,
      act: neighborTalk,
    }),
    // lantern shop
    facade(1100, 320, 220, {
      color: '#2f2a6e', roof: '#ffb347', roofH: 50,
      windows: [{ x: 24, y: 90, w: 90, h: 80 }, { x: 206, y: 90, w: 90, h: 80 }],
      door: { x: 135, y: 110, w: 50, color: '#ffb347' },
      sign: { text: 'חנות הפנסים', y: 22, w: 180 },
      awning: { x: 10, y: 60, w: 300, n: 10, color: '#ff8fc8' },
    }, { label: 'לדבר עם המוכרת', act: shopTalk }),
    ent({ x: 1100, y: 400, solid: [110, 24], draw: (g, t) => art.shopCounter(g, {}, t), light: { r: 190, dy: -40, glow: 'rgba(255,200,140,.35)' } }),
    // bakery
    facade(1500, 280, 230, {
      color: '#f5d9a8', roof: '#c0573c', roofH: 64,
      windows: [{ x: 22, y: 90, w: 80, h: 70 }, { x: 178, y: 90, w: 80, h: 70 }],
      door: { x: 115, y: 110, w: 50, color: '#8b5a3c' },
      sign: { text: 'המאפייה', y: 26, w: 130, bg: '#8b5a3c', fg: '#fff6e2' },
      awning: { x: 12, y: 62, w: 256, n: 8, color: '#c0573c' },
    }, { label: 'לדבר עם האופה', act: bakerTalk }),
    facade(1900, 300, 240, {
      color: '#a8d2e6', roof: '#3b6fa8', roofH: 70,
      windows: [{ x: 30, y: 50, w: 60, h: 50, box: true }, { x: 210, y: 50, w: 60, h: 50, lit: false }, { x: 30, y: 140, w: 60, h: 50 }],
      door: { x: 125, y: 150, w: 50 },
    }, { label: 'לדפוק בדלת', act: async (G2) => { await G2.say(G2.active(), 'אף אחד לא עונה. כנראה כבר ישנים.'); } }),
  ];
  // street lamps
  const lamps = [180, 520, 900, 1300, 1700, 2050];
  lamps.forEach((x, i) => {
    const isOut = i === 1;
    m.entities.push(ent({
      x, y: 432, solid: [16, 10], sortY: 432,
      draw: (g, t) => art.streetLamp(g, { on: !(isOut && lampOut()), flicker: isOut && G.flag('lampFlicker') }, t),
      light: () => (isOut && lampOut() ? null : { r: 300, dy: -150, glow: 'rgba(255,210,120,.45)' }),
    }));
  });
  // bottom side: garden & decor
  const bushes = [[360, 760, false], [520, 840, true], [760, 790, false], [900, 720, false]];
  bushes.forEach(([x, y, hasCat], i) => {
    m.entities.push(ent({
      id: 'bush' + i, x, y, solid: [70, 26],
      shake: false,
      draw: (g, t, e) => art.bush(g, { s: 1.05, shake: e.shake, flowers: i % 2 ? '#ffd1ec' : '#fff2b3' }, t),
      update: (G2, e, dt) => {
        e.shake = false;
        if (!hasCat || G2.flag('catFound') || !G2.at('prologue', 3)) return;
        const a = G2.sis();
        const d = Math.hypot(a.x - x, a.y - y);
        const ear = G2.active() === 'aviya' ? 320 : 120;
        if (d < ear && Math.sin(G2.t * 2.2) > 0.6) {
          e.shake = true;
          if (Math.random() < 0.02) emit({ kind: 'text', text: 'מיאו', x: x + 10, y: y - 70, vy: -20, life: 1.2, size: 15, color: '#fff' });
        }
      },
      label: (G2) => (G2.at('prologue', 3) && G2.flag('metNeighbor') && !G2.flag('catFound') ? 'לחפש בשיח' : null),
      act: async (G2) => {
        if (!hasCat) { await G2.say(G2.active(), 'רק עלים ופרחים. לא כאן.'); return; }
        G2.set('catFound'); sfx('pickup');
        if (G2.active() === 'aviya') await G2.say('aviya', 'שמעתי אותה! מיאו קטן, ממש כאן.');
        await G2.say('cat', 'מיאו!');
        await G2.say(G2.active(), 'מצאנו את פתיתה! בואי, נחזיר אותך הביתה.');
        UI.updateHUD(G2);
      },
    }));
  });
  m.entities.push(
    ent({ x: 220, y: 700, solid: [24, 14], draw: (g, t) => art.tree(g, { x: 220 }, t) }),
    ent({ x: 1000, y: 860, solid: [24, 14], draw: (g, t) => art.tree(g, { x: 1000, c: ['#2e6e74', '#3a8a8c', '#58aaa8'] }, t) }),
    ent({ x: 640, y: 700, solid: [90, 16], draw: (g) => art.bench(g), label: 'לשבת רגע', act: async (G2) => { await G2.say(G2.active(), 'ספסל בגינה. מכאן רואים את כל הפנסים ברחוב.'); } }),
    ent({ x: 1260, y: 700, solid: [200, 20], draw: (g) => art.flowerbed(g, { w: 200 }) }),
    ent({ x: 1650, y: 740, solid: [300, 12], draw: (g) => art.fence(g, { w: 300 }) }),
    ent({ x: 1900, y: 820, solid: [24, 14], draw: (g, t) => art.tree(g, { x: 1900 }, t) }),
    ent({ x: 1450, y: 860, solid: [70, 26], draw: (g, t) => art.bush(g, { flowers: '#b7a2ff' }, t) }),
    // the cat following us
    ent({
      x: 0, y: 0, id: 'cat', hidden: (G2) => !G2.flag('catFound') || G2.flag('catBack'),
      draw: (g, t, e) => { if (e.flip) g.scale(-1, 1); art.cat(g, {}, t); },
      update: (G2, e, dt) => {
        const a = G2.sis();
        if (!e.x) { e.x = a.x + 30; e.y = a.y + 10; }
        const tx = a.x + (a.dir === 'left' ? 40 : -40), ty = a.y + 12;
        const dx = tx - e.x, dy = ty - e.y, d = Math.hypot(dx, dy);
        if (d > 8) { const sp = Math.min(d, (d > 100 ? 320 : 170) * dt); e.x += dx / d * sp; e.y += dy / d * sp; e.flip = dx > 0; }
      },
    }),
  );
  m.onEnter = async (G2) => {
    if (G2.at('prologue', 3) && !G2.flag('streetIntro')) {
      G2.set('streetIntro');
      await G2.say('narrator', 'רחוב הפנסים. אור חם, ריח של לחם, וכל הפנסים דולקים… כמעט כולם.');
      await G2.say('neighbor', 'בנות! הלו, בנות! למעלה, במרפסת!');
    }
  };
  return m;
}

async function neighborTalk(G) {
  if (G.at('prologue', 3) && G.flag('catFound') && !G.flag('catBack')) {
    G.set('catBack');
    await G.say('neighbor', 'פתיתה! מצאתן אותה! תודה, תודה רבה.');
    await G.say('neighbor', 'קחו, משהו קטן בשבילכן. וספרו לאמא שעזרתן.');
    G.addSparkles(5); G.addHearts(1);
    G.state.memory.includes('m_cat') || G.state.memory.push('m_cat');
    G.addLightAll(8);
    // the lamp goes out
    G.camTarget = { x: 520, y: 380 };
    G.set('lampFlicker');
    await G.wait(1300);
    G.set('lampFlicker', false); G.set('lampOut'); sfx('out');
    E.cam.shake = 4;
    await G.say('narrator', 'פנס אחד ברחוב מהבהב… וכבה.');
    await G.say('arbel', 'גם הפנס? קודם הכוכב בחלון, ועכשיו הפנס.');
    await G.say('abigail', 'בואו נחזור הביתה. משהו קורה הלילה.');
    G.setStep('prologue', 4);
    return;
  }
  if (G.at('prologue', 3) && !G.flag('metNeighbor')) {
    await G.say('neighbor', 'ערב טוב, בנות. ראיתן את פתיתה? החתולה הכתומה שלי?');
    await G.say('neighbor', 'היא יצאה לגינה ולא חזרה. אני כבר לא שומעת אותה.');
    await G.say('aviya', 'אני שומעת טוב! אני אקשיב.');
    await G.say('abigail', 'נחפש בגינה, מעבר לכביש. בשיחים.');
    G.set('metNeighbor');
    UI.updateHUD(G);
    return;
  }
  if (G.flag('catBack')) { await G.say('neighbor', 'פתיתה כבר מגרגרת על הכרית. לילה טוב, בנות.'); return; }
  await G.say('neighbor', 'בואו, בואו, תחפשו בשיחים בגינה. אני סומכת עליכן.');
}

async function shopTalk(G) {
  if (!G.flag('gotSticker')) {
    G.set('gotSticker');
    await G.say('shop', 'ערב טוב! אני מוכרת פנסים קטנים, וגם סרטים לשיער.');
    await G.say('shop', 'משהו מוזר הלילה. האור בפנסים נחלש, כמו כשמישהו עייף מאוד.');
    G.give('gifts', 'sticker'); sfx('pickup');
    await G.say('shop', 'קחו מדבקת כוכב, מתנה. לפעמים כוכב קטן עוזר להירדם.');
    return;
  }
  await G.say('shop', 'הפנסים שלי יחכו לכן. בחלום אולי תמצאו פנסים אחרים, שזוכרים איפה הייתן.');
}

async function bakerTalk(G) {
  if (!G.flag('gotBread')) {
    G.set('gotBread');
    await G.say('baker', 'הו, שלוש אחיות! קחו לחם חם, יצא עכשיו מהתנור.');
    G.give('items', 'bread', 2); sfx('pickup');
    UI.toast('לחם חם ×2 נכנס לתיק 🍞');
    await G.say('baker', 'לחם חם עושה כוח. גם בחלומות, ככה אומרים.');
    return;
  }
  await G.say('baker', 'מחר בבוקר יהיו לחמניות. עכשיו הביתה, לישון!');
}

// ======================= FOREST =======================
function forest(G) {
  const W = 2800, H = 2100;
  const F = {
    stream: { y0: 1040, y1: 1160 },
    canyon: { x: 560, y: 170, w: 160, h: 870 },
    blanket: { x: 2000, y: 560, w: 440, h: 80 },
    hill: { x: 1600, y: 360, r: 340 },
    paths: [
      { pts: [[1400, 2000], [1400, 1760], [1290, 1600], [1240, 1480], [1320, 1340], [1400, 1270]], w: 46 },
      { pts: [[1400, 1770], [1150, 1740], [990, 1720]], w: 38 },
      { pts: [[1400, 1000], [1400, 820], [1280, 660], [1380, 540], [1600, 440]], w: 42 },
      { pts: [[1340, 900], [1000, 780], [760, 660]], w: 36 },
      { pts: [[1460, 880], [1760, 720], [1960, 600]], w: 36 },
      { pts: [[1920, 1000], [1920, 1220], [2150, 1380], [2350, 1520]], w: 36 },
      { pts: [[520, 660], [360, 560], [300, 500]], w: 34 },
      { pts: [[1650, 430], [1900, 450]], w: 30 },
    ],
  };
  const m = {
    name: 'יער הכריות', w: W, h: H, music: 'forest', weather: 'clear', weatherCycle: true, bg: '#3b2f86', dark: 0.38, darkTint: '#120c3a',
    spawns: { default: { x: 1400, y: 1985 }, landing: { x: 1400, y: 1985, dir: 'up' } },
    paint: (g) => art.paintForest(g, W, H, F),
  };
  const st = F.stream;
  m.solids = [
    { x: 0, y: 0, w: W, h: 175 }, { x: 0, y: 0, w: 60, h: H }, { x: W - 60, y: 0, w: 60, h: H }, { x: 0, y: H - 30, w: W, h: 30 },
    // the soft stream, with a gap where the pillow bridge comes down
    { x: 0, y: st.y0 + 12, w: 1880, h: st.y1 - st.y0 - 24, msg: () => 'הנחל רך אבל עמוק. צריך גשר, או קפיצה גדולה' },
    { x: 1960, y: st.y0 + 12, w: W - 1960, h: st.y1 - st.y0 - 24, msg: () => 'הנחל רך אבל עמוק. צריך גשר, או קפיצה גדולה' },
    { x: 1880, y: st.y0 + 12, w: 80, h: st.y1 - st.y0 - 24, when: (G2) => !G2.flag('bridge1'), msg: () => 'כאן אפשר להוריד גשר. הידית בצד השני של הנחל' },
    // the soft canyon, with a crossing once Abigail ties the thread
    { x: 560, y: 170, w: 160, h: 440, msg: () => 'קניון רך ועמוק. צריך לחבר גשר' },
    { x: 560, y: 680, w: 160, h: 360, msg: () => 'קניון רך ועמוק. צריך לחבר גשר' },
    { x: 560, y: 610, w: 160, h: 70, when: (G2) => !G2.flag('thread1'), msg: (G2, k) => (k === 'abigail' && G2.state.powers.abigail ? 'עומדים ליד העמוד ולוחצים על חוט קצר' : 'יש עמודים משני הצדדים. אביגיל יודעת לחבר דברים') },
    // blanket corridor and the east nook
    { x: 2000, y: 520, w: 440, h: 40 },
    { x: 2000, y: 640, w: 440, h: 40 },
    { x: 2440, y: 340, w: 40, h: 180 }, { x: 2440, y: 680, w: 40, h: 180 },
    { x: 2440, y: 340, w: W - 2440, h: 40 }, { x: 2440, y: 820, w: W - 2440, h: 40 },
    { x: 2000, y: 560, w: 440, h: 80, type: 'sink' },
    // Aviya's pocket
    { x: 720, y: 440, w: 160, h: 40 }, { x: 920, y: 440, w: 220, h: 40 }, { x: 1100, y: 170, w: 40, h: 310 },
    { x: 880, y: 440, w: 40, h: 40, type: 'wall', when: (G2) => !G2.flag('secret1'), msg: () => 'גדר שיחים צפופה. משהו מנצנץ בה…' },
    { x: 880, y: 440, w: 40, h: 40, type: 'small', when: (G2) => G2.flag('secret1') },
  ];

  const E_ = [];
  // ---- landing & Nona ----
  E_.push(ent({ x: 1400, y: 1905, solid: [240, 40], draw: (g, t, e) => art.bigPillow(g, { w: 240, h: 70, c: '#f7c6e0', tassels: true, squash: e.sq || 0 }), update: (G2, e, dt) => { e.sq = Math.max(0, (e.sq || 0) - dt * 2); } }));
  E_.push(lamp(G, 'lamp1', 1600, 1930, 'forest'));
  E_.push(ent({ x: 820, y: 1650, solid: [220, 60], draw: (g, t) => art.nonaHouse(g, {}, t), light: { r: 260, dy: -80, glow: 'rgba(255,207,106,.35)' } }));
  E_.push(ent({ id: 'nona', x: 1000, y: 1700, solid: [50, 18], bubbleH: 100, draw: (g, t) => art.nona(g, {}, t), label: 'לדבר עם נונה', act: nonaTalk, light: { r: 120, dy: -40, a: 0.6 } }));
  E_.push(ent({ x: 1180, y: 1880, draw: (g) => art.sign(g, { text: 'בית נונה ←' }), solid: [10, 8] }));
  // first sparkles (chapter 1, step 1)
  const firstSp = [[1400, 1830], [1400, 1745], [1345, 1665], [1290, 1595], [1255, 1520], [1250, 1445], [1295, 1375], [1180, 1750]];
  firstSp.forEach(([x, y], i) => E_.push(sparkle(G, 'fs' + i, x, y, {
    when: (G2) => G2.atLeast('ch1', 1),
    onTake: (G2) => {
      G2.state.flags.firstSparkles = (G2.state.flags.firstSparkles || 0) + 1;
      UI.updateHUD(G2);
      if (G2.at('ch1', 1) && G2.state.flags.firstSparkles >= 8) G2.run(async () => {
        await G2.say('arbel', 'אספנו את כולם! תראו כמה זה מנצנץ.');
        await G2.say('aviya', 'שקט… משהו קופץ שם. והוא נראה מפחד.');
        G2.setStep('ch1', 2);
      });
    },
  })));
  m.nextSparkle = (G2) => {
    for (let i = 0; i < firstSp.length; i++) if (!G2.state.taken['fs' + i]) return { map: 'forest', x: firstSp[i][0], y: firstSp[i][1] };
    return null;
  };
  // tutorial creature
  E_.push(creatureEnt(G, 'tut', 'bouncer', 1250, 1420, {
    when: (G2) => G2.atLeast('ch1', 2), tutorial: true, radius: 60,
    after: async (G2, res) => {
      if (!G2.at('ch1', 2)) return;
      await G2.say('nona', res === 'calm' ? 'ראיתן? אפשר לנצח בלי להכאיב. הכרית נרגעה, ועכשיו היא חברה.' : 'כל הכבוד. בפעם הבאה נסו גם להרגיע: אביה יודעת להוריד את הפחד.');
      await G2.say('nona', 'ועכשיו, הנחל. יש שם כרית־קפיצה גדולה, אבל היא רכה מדי. אחת מחזיקה, השנייה קופצת.');
      G2.give('clothes', 'pillowhat');
      UI.toast('קיבלתן: כובע כרית 🎩 (ארון בגדים, בתיק)');
      G2.setStep('ch1', 3);
    },
  }));

  // ---- the trampoline at the stream ----
  const TR = { x: 1400, y: 1258 };
  const holder = () => SISTERS.find((k) => G.state.sisters[k].holding === 'tramp');
  E_.push(ent({ x: TR.x, y: TR.y + 8, layer: 'ground', draw: (g, t, e) => art.bigPillow(g, { w: 130, h: 34, c: '#ffd1ec', slack: !holder(), squash: e.sq || 0 }), update: (G2, e, dt) => { e.sq = Math.max(0, (e.sq || 0) - dt * 3); } }));
  E_.push(ent({
    x: 1300, y: 1262, ax: 1300, ay: 1275, bubbleH: 90,
    draw: (g, t) => { art.post(g, { glint: !holder() && G.atLeast('ch1', 3) }, t); g.strokeStyle = '#ffd76a'; g.lineWidth = 2; g.beginPath(); g.moveTo(0, -40); g.quadraticCurveTo(40, holder() ? -26 : -6, 95, -14); g.stroke(); },
    label: (G2) => (G2.atLeast('ch1', 2) && !holder() ? 'להחזיק את הכרית' : null),
    act: async (G2) => {
      const k = G2.active();
      G2.holdName = 'כרית הקפיצה';
      await G2.walk(k, 1300, 1280, 150);
      G2.sis(k).holding = 'tramp';
      G2.face(k, 'right');
      sfx('soft');
      UI.updateHUD(G2);
      if (!G2.flag('holdTip')) {
        G2.set('holdTip');
        await G2.say(k, `אני מחזיקה! עכשיו תחליפו לאחות אחרת. אני נשארת כאן.`);
      } else UI.toast(`${NAMES[k]} מחזיקה את הכרית ✋ החליפו אחות`);
    },
  }));
  E_.push(ent({ x: 1400, y: 1330, draw: (g) => art.sign(g, { text: 'כרית־קפיצה' }), solid: [10, 8] }));
  m.onJump = (G2, k) => {
    const a = G2.sis(k);
    if (Math.abs(a.x - TR.x) < 66 && Math.abs(a.y - (TR.y + 4)) < 30) {
      const h = holder();
      const pad = m.entities.find((e) => e.layer === 'ground' && e.x === TR.x);
      if (pad) pad.sq = 1;
      if (!h) {
        G2.bounce(k, a.x, a.y, 30, 0.45);
        UI.toast('הכרית רכה מדי. מישהי צריכה להחזיק אותה');
        return true;
      }
      G2.run(async () => {
        await G2.bounce(k, 1400, 960, 260, 1.3);
        if (!G2.flag('crossed')) {
          G2.set('crossed');
          G2.addLightAll(6);
          await G2.say(k, 'וואו! עפתי מעל הנחל!');
          await G2.say(h, `וואו! כל הכבוד ${NAMES[k]}! יש שם ידית? אולי היא מורידה גשר.`);
          UI.updateHUD(G2);
        }
      });
      return true;
    }
    return false;
  };
  // lever and bridge
  E_.push(ent({
    x: 1720, y: 960, solid: [36, 12],
    draw: (g, t) => art.lever(g, { on: G.flag('bridge1') }, t),
    label: (G2) => (G2.flag('bridge1') ? null : 'למשוך'),
    act: async (G2) => {
      G2.set('bridge1'); sfx('boing');
      G2.camTarget = { x: 1920, y: 1100 };
      for (let i = 0; i < 4; i++) { burst(1920, 1040 + i * 40, 8, { color: '#ffd1ec', speed: 60 }); }
      E.cam.shake = 3;
      await G2.wait(900);
      await G2.say(G2.active(), 'גשר של כריות! עכשיו כולן יכולות לעבור.');
      const h = holder();
      if (h) { G2.sis(h).holding = null; UI.updateHUD(G2); }
      if (G2.at('ch1', 3)) {
        await G2.say('abigail', 'עשינו את זה יחד: אחת החזיקה, אחת קפצה.');
        G2.setStep('ch1', 4);
      }
    },
  }));
  E_.push(ent({
    x: 1920, y: 1170, layer: 'ground', hidden: (G2) => !G2.flag('bridge1'),
    draw: (g) => { for (let i = 0; i < 4; i++) { art.rr(g, -42, -150 + i * 38, 84, 40, 14); g.fillStyle = i % 2 ? '#f7c6e0' : '#e2c6f7'; g.fill(); g.strokeStyle = art.INK; g.lineWidth = 2; g.stroke(); } },
  }));
  E_.push(lamp(G, 'lamp2', 1250, 935, 'forest'));
  E_.push(feather(G, 'f1', 1520, 905, {
    when: (G2) => G2.atLeast('ch1', 4),
    onTake: async (G2) => {
      if (!G2.at('ch1', 4)) return;
      await G2.say('arbel', 'נוצה! אפורה, עם קצה אדום.');
      sfx('parrot');
      await G2.say('narrator', 'מרחוק, מהגבעה, נשמעת קריאה עצובה: "דו… די… דו…"');
      await G2.say('aviya', 'זה התוכי מהחלון! הוא נשמע עצוב.');
      await G2.say('abigail', 'קודם צריך להגיע לשם. במערב יש קניון רך… ועמוד קשירה. אני רוצה לבדוק.');
      G2.setStep('ch1', 5);
    },
  }));

  // ---- Abigail's thread across the canyon ----
  const tie = async (G2) => {
    G2.set('thread1'); sfx('thread');
    G2.camTarget = { x: 640, y: 640 };
    for (let x = 560; x <= 720; x += 20) emit({ x, y: 640, vy: -20, life: 0.8, size: 3, color: '#ffd76a', kind: 'star' });
    await G2.wait(700);
    UI.toast('גשר חוט נקשר ✦');
    if (G2.at('ch1', 5)) G2.setStep('ch1', 6);
  };
  E_.push(ent({
    x: 760, y: 650, solid: [16, 8], bubbleH: 90,
    draw: (g, t) => art.post(g, { glint: !G.flag('thread1'), knot: G.flag('thread1') }, t),
    label: (G2) => (G2.flag('thread1') ? null : 'לבדוק את העמוד'),
    act: async (G2) => {
      const k = G2.active();
      if (!G2.atLeast('ch1', 5)) { await G2.say(k, 'עמוד עם חור קטן, כמו לחוט. מעניין…'); return; }
      if (k !== 'abigail') { await G2.say(k, 'עמוד קשירה. אביגיל טובה בלחבר דברים. (מחליפים לאביגיל)'); return; }
      if (!G2.state.powers.abigail) await abigailAwakens(G2);
      await tie(G2);
    },
  }));
  E_.push(ent({ x: 520, y: 650, solid: [16, 8], draw: (g, t) => art.post(g, { knot: G.flag('thread1') }, t) }));
  E_.push(ent({
    x: 560, y: 645, layer: 'ground', hidden: (G2) => !G2.flag('thread1'),
    draw: (g, t) => { g.save(); g.rotate(-Math.PI / 2); art.threadBridge(g, { len: 160 }, t); g.restore(); },
  }));
  m.onPower = (G2, k) => {
    const a = G2.sis(k);
    if (k === 'abigail' && !G2.flag('thread1') && Math.abs(a.y - 650) < 80 && (Math.abs(a.x - 760) < 90 || Math.abs(a.x - 520) < 90)) { G2.run(() => tie(G2)); return true; }
    return false;
  };
  E_.push(nestPieceEnt(G, 'twigs', 300, 500));
  E_.push(feather(G, 'f2', 230, 880));

  // ---- Arbel's blanket path ----
  E_.push(hedgeRect(2000, 520, 440, 40), hedgeRect(2000, 640, 440, 40), hedgeRect(2440, 340, 40, 180), hedgeRect(2440, 680, 40, 180), hedgeRect(2480, 340, W - 2540, 40), hedgeRect(2480, 820, W - 2540, 40));
  E_.push(ent({
    x: 1955, y: 548, solid: [10, 8],
    draw: (g) => art.sign(g, { text: 'שביל השמיכות' }),
    label: 'לקרוא',
    act: async (G2) => {
      const k = G2.active();
      await G2.say('narrator', 'כתוב: "שביל השמיכות. מי שעומדת, שוקעת. מי שממהרת, עוברת."');
      if (!G2.atLeast('ch1', 6)) return;
      if (k !== 'arbel') { await G2.say(k, 'צריך מישהי ממש מהירה… ארבל! (מחליפים לארבל)'); return; }
      if (!G2.state.powers.arbel) await arbelAwakens(G2);
    },
  }));
  m.sinkFrom = null;
  E_.push(nestPieceEnt(G, 'ribbon', 2620, 600));
  E_.push(feather(G, 'f3', 2700, 440));

  // ---- Aviya's secret ----
  E_.push(hedgeRect(720, 440, 160, 40), hedgeRect(920, 440, 180, 40), hedgeRect(1100, 170, 40, 310));
  E_.push(ent({
    id: 'secretGap', x: 900, y: 482, sortY: 482, secret: 'secret1', secretR: 200, bubbleH: 80,
    draw: (g, t) => {
      if (G.flag('secret1')) { g.fillStyle = '#1a1240'; g.beginPath(); g.ellipse(0, -16, 18, 24, 0, Math.PI, 0); g.lineTo(18, -2); g.lineTo(-18, -2); g.fill(); }
      else { g.globalAlpha = 0.5 + 0.4 * Math.sin(t * 3); g.fillStyle = '#fff6c8'; drawStarShape(g, 0, -40, 8, 3, 4, t); g.globalAlpha = 1; }
    },
    label: (G2) => (G2.flag('secret1') ? null : 'להקשיב'),
    act: async (G2) => {
      const k = G2.active();
      if (!G2.atLeast('ch1', 7)) { await G2.say(k, 'משהו מנצנץ בין העלים. כמו סוד קטן.'); return; }
      if (k !== 'aviya') { await G2.say(k, 'אני לא שומעת כלום… אבל אביה שומעת סודות. (מחליפים לאביה)'); return; }
      if (!G2.state.powers.aviya) await aviyaAwakens(G2);
      else { G2.set('secret1'); sfx('whisper'); }
    },
    onReveal: async (G2) => { await G2.say('aviya', 'שמעתי! יש מעבר קטן. קטן בדיוק בשבילי.'); },
  }));
  E_.push(ent({ x: 930, y: 300, solid: [200, 40], draw: (g, t) => art.cave(g, {}, t), light: { r: 120, dy: -20, a: 0.7 } }));
  E_.push(nestPieceEnt(G, 'down', 1000, 360));
  E_.push(feather(G, 'f4', 800, 250));

  // ---- the hill: nest tree, star, plates ----
  E_.push(lamp(G, 'lamp3', 1330, 540, 'forest'));
  E_.push(ent({
    x: 1950, y: 430, solid: [44, 16], ax: 1900, ay: 450, bubbleH: 120,
    draw: (g, t) => art.nestTree(g, { nest: G.flag('nestBuilt') }, t),
    label: (G2) => (!G2.flag('nestBuilt') && G2.atLeast('ch1', 4) ? 'לדבר עם התוכי' : null),
    act: nestTalk,
  }));
  m.overlayDudidu = true;
  const plates = [[1480, 390], [1600, 430], [1720, 390]];
  plates.forEach(([x, y], i) => E_.push(ent({ kind: 'plate', id: 'sp' + i, x, y, layer: 'ground', draw: (g, t, e) => art.plate(g, { on: G.plateDown(e) }, t) })));
  m.platesDown = (G2) => m.entities.filter((e) => e.kind === 'plate' && e.id.startsWith('sp') && G2.plateDown(e)).length;
  E_.push(ent({
    x: 1600, y: 300, solid: [92, 24], bubbleH: 160,
    draw: (g, t) => art.starPedestal(g, { lit: G.flag('forestStar') }, t),
    light: (G2) => (G2.flag('forestStar') ? { r: 520, dy: -120, glow: 'rgba(255,225,140,.5)' } : { r: 120, dy: -120, a: 0.5 }),
    label: (G2) => (G2.flag('forestStar') ? null : 'לבדוק את הכוכב'),
    act: async (G2) => {
      if (!G2.at('ch1', 10)) { await G2.say(G2.active(), 'כוכב כבוי. הוא כבד ועצוב. צריך עזרה כדי להדליק אותו.'); return; }
      await G2.say('dudidu', 'שלושה כוכבים על הרצפה. על כל אחד עומדת אחות אחת. מחליפים, והאחות שנשארה, נשארת!');
    },
  }));
  // Dudidu perched (before he joins)
  E_.push(ent({
    x: 1950, y: 430 - 250, sortY: 431, layer: 'top', hidden: (G2) => G2.state.dudidu || !G2.atLeast('ch1', 4),
    draw: (g, t) => {
      import_draw_dudidu(g, t, G.flag('nestBuilt'));
    },
  }));

  // ---- the team-stone door (optional) ----
  const tplates = [[2230, 1610], [2350, 1650], [2470, 1610]];
  tplates.forEach(([x, y], i) => E_.push(ent({ kind: 'plate', id: 'tp' + i, x, y, layer: 'ground', draw: (g, t, e) => art.plate(g, { on: G.plateDown(e) || G.flag('teamDoor') }, t) })));
  E_.push(ent({
    x: 2350, y: 1490, solid: [120, 30], bubbleH: 130,
    draw: (g, t) => art.stoneDoor(g, { open: G.flag('teamDoor') }, t),
    label: (G2) => (G2.flag('teamDoor') ? null : 'לקרוא את הכתובת'),
    act: async (G2) => { await G2.say('narrator', 'על הדלת כתוב: "נפתחת רק כשכולן יחד. שלוש אחיות, שלושה כוכבים."'); },
  }));
  E_.push(ent({ x: 2350, y: 1700, draw: (g) => art.sign(g, { text: 'אבני צוות' }), solid: [10, 8] }));

  // ---- creatures ----
  E_.push(creatureEnt(G, 'c1', 'bouncer', 1750, 1620));
  E_.push(creatureEnt(G, 'c2', 'blanky', 2150, 1820, { radius: 220 }));
  E_.push(creatureEnt(G, 'c3', 'puff', 380, 720));
  E_.push(creatureEnt(G, 'c4', 'bouncer', 1850, 820));
  E_.push(creatureEnt(G, 'c5', 'blanky', 1100, 700, { radius: 200 }));
  E_.push(creatureEnt(G, 'c6', 'puff', 2300, 1250, { when: (G2) => G2.atLeast('ch1', 3) }));
  E_.push(creatureEnt(G, 'c7', 'feathery', 2050, 1900, { when: (G2) => G2.weather === 'wind', radius: 220 }));

  // ---- extra sparkles ----
  const extra = [[300, 400], [420, 560], [180, 640], [260, 980], [900, 900], [1000, 1300], [700, 1350], [500, 1800], [300, 1600], [1700, 1400], [1900, 1700], [2200, 2000], [2600, 1700], [2650, 1300], [2500, 1100], [2100, 900], [1800, 600], [2560, 520], [2680, 720], [1500, 700], [1150, 560], [880, 330], [1000, 250], [1450, 250], [1750, 250]];
  extra.forEach(([x, y], i) => E_.push(sparkle(G, 'xs' + i, x, y)));
  // hidden sparkles revealed by Aviya
  [[1560, 1600], [600, 1500], [2300, 1900]].forEach(([x, y], i) => E_.push(Object.assign(sparkle(G, 'hs' + i, x, y, { secret: 'hs' + i, value: 3 }), { secret: 'hs' + i, secretR: 240 })));

  // ---- decor: pillow trees, cushions, mushrooms ----
  const R = rng(99);
  const avoid = (x, y) => {
    if (y > st.y0 - 70 && y < st.y1 + 70) return true;
    if (x > 500 && x < 780 && y < 1060) return true;
    if (x > 1940 && y > 300 && y < 900) return true;
    if (x > 700 && x < 1160 && y < 520) return true;
    if (Math.hypot(x - 1600, y - 380) < 330) return true;
    if (Math.hypot(x - 1950, y - 430) < 140) return true;
    if (Math.hypot(x - 2350, y - 1560) < 220) return true;
    if (Math.hypot(x - 820, y - 1660) < 230) return true;
    if (Math.hypot(x - 1400, y - 1900) < 200) return true;
    if (Math.hypot(x - 1350, y - 1300) < 150) return true;
    for (const p of F.paths) for (let i = 1; i < p.pts.length; i++) if (segDist(x, y, p.pts[i - 1], p.pts[i]) < 90) return true;
    for (const e of E_) if (Math.hypot(e.x - x, e.y - y) < 90) return true;
    return false;
  };
  const decor = [];
  let tries = 0;
  while (decor.length < 70 && tries < 3000) {
    tries++;
    const x = 90 + R() * (W - 180), y = 220 + R() * (H - 280);
    if (avoid(x, y) || decor.some((d) => Math.hypot(d.x - x, d.y - y) < 110)) continue;
    decor.push({ x, y, k: R() });
  }
  for (const d of decor) {
    if (d.k < 0.55) E_.push(ent({ x: d.x, y: d.y, solid: [30, 14], draw: (g, t) => art.pillowTree(g, { x: d.x, s: 0.85 + d.k * 0.5, hue: [320, 280, 200, 30][(d.k * 40 | 0) % 4] }, t) }));
    else if (d.k < 0.8) E_.push(ent({ x: d.x, y: d.y, solid: [60, 20], draw: (g, t) => art.cushion(g, { s: 0.9 + d.k * 0.4, hue: (d.x * 7) % 360 }, t) }));
    else E_.push(ent({ x: d.x, y: d.y, solid: [20, 10], draw: (g, t) => art.mushroom(g, { s: 1.1, glow: true, c: ['#ff8fc8', '#9fd7ff', '#ffd76a'][(d.y | 0) % 3] }, t), light: { r: 90, dy: -30, a: 0.6 } }));
  }
  // border trees
  for (let x = 40; x < W; x += 95) E_.push(ent({ x, y: 190 + ((x * 13) % 30), draw: (g, t) => art.pillowTree(g, { x, s: 1.15, hue: [320, 280, 200][(x / 95 | 0) % 3] }, t) }));
  for (let y = 300; y < H; y += 120) {
    E_.push(ent({ x: 40, y, draw: (g, t) => art.pillowTree(g, { x: y, s: 1.1, hue: 280 }, t) }));
    E_.push(ent({ x: W - 40, y, draw: (g, t) => art.pillowTree(g, { x: y + 7, s: 1.1, hue: 320 }, t) }));
  }

  m.entities = E_;

  // ---- per-frame logic ----
  m.update = (G2, dt) => {
    const k = G2.active();
    const a = G2.sis(k), rt = G2.rt[k];
    // blanket path
    const b = F.blanket;
    const inBlanket = a.x > b.x && a.x < b.x + b.w && a.y > b.y && a.y < b.y + b.h + 6;
    if (inBlanket) {
      if (!m.sinkFrom) m.sinkFrom = a.x < b.x + b.w / 2 ? 'w' : 'e';
      if (rt.dashT > 0) rt.sinkT = 0;
      else {
        rt.sinkT += dt;
        if (rt.sinkT > 0.55 && !G2.scripts) {
          const from = m.sinkFrom;
          G2.run(async () => {
            sfx('out');
            UI.toast('השמיכה שוקעת! צריך לעבור מהר מאוד');
            await UI.fade(true, 300);
            a.x = from === 'e' ? b.x + b.w + 40 : b.x - 40; a.y = b.y + b.h / 2 + 10;
            rt.sinkT = 0;
            G2.trail = [];
            await UI.fade(false, 300);
          });
        }
      }
    } else { rt.sinkT = 0; m.sinkFrom = null; }
    // three sisters on the three star plates
    if (G2.at('ch1', 10) && !G2.scripts && m.platesDown(G2) === 3) G2.run(() => lightStar(G2));
    if (!G2.flag('teamDoor') && !G2.scripts && m.entities.filter((e) => e.kind === 'plate' && e.id.startsWith('tp') && G2.plateDown(e)).length === 3) G2.run(() => teamDoor(G2));
  };
  m.onEnter = async (G2) => {
    for (const k of Object.keys(G2.state.calmedIds)) if (k !== 'tut') delete G2.state.calmedIds[k];
    if (G2.at('ch1', 0) && !G2.flag('landed')) await landing(G2);
  };
  return m;
}

function segDist(px, py, [ax, ay], [bx, by]) {
  const dx = bx - ax, dy = by - ay;
  const t = Math.max(0, Math.min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)));
  return Math.hypot(px - (ax + dx * t), py - (ay + dy * t));
}

// Dudidu sitting on the tree, drawn with his sprite
function import_draw_dudidu(g, t, happy) {
  drawSprite(g, 'dudidu', happy ? 'wave' : 'idle', t, 0, 0, { scale: 0.5 });
  if (!happy && Math.sin(t * 0.8) > 0.7) { g.fillStyle = 'rgba(255,255,255,.8)'; g.font = '14px Rubik'; g.textAlign = 'center'; g.fillText('…', 0, -60); }
}

// ---------------- chapter 1 scripts ----------------
async function landing(G) {
  G.set('landed');
  const pillow = G.map.entities[0];
  // sisters fall onto the pillow
  for (const k of SISTERS) G.rt[k].z = 500;
  G.camTarget = { x: 1400, y: 1900 };
  await G.wait(300);
  for (const [i, k] of SISTERS.entries()) {
    G.rt[k].vz = -200;
    await G.wait(350);
  }
  await G.wait(700);
  pillow.sq = 1; sfx('boing');
  await G.say('narrator', 'פוף. פוף. פוף. שלוש אחיות נוחתות על שמיכה רכה, ענקית.');
  await G.say('arbel', 'איפה אנחנו? הכול כאן רך!');
  await G.say('abigail', 'העצים… הם עשויים מכריות.');
  await G.say('aviya', 'יער הכריות! וגם השביל רך.');
  await G.say('abigail', 'יש בית שם, ליד השביל, עם עשן קטן מהארובה. בואו נשאל.');
  G.setStep('ch1', 0);
}

async function nonaTalk(G) {
  if (G.at('ch1', 0)) {
    await G.say('nona', 'אה, הנה אתן. לילי סיפרה שתבואו. אני נונה כרית, שומרת יער הכריות.');
    await G.say('nona', 'הכוכב של היער כבה. בלי האור שלו, היצורים כאן מתבלבלים ומפחדים.');
    await G.say('nona', 'בעולם החלומות לא נלחמים כדי להשמיד. מרגיעים. מבינים. ועוזרים.');
    await G.say('nona', 'קודם, ניצוצות. הם האור הקטן של החלום. אספו אותם על השביל, ונראה מה תמצאו.');
    G.state.memory.includes('m_nona') || G.state.memory.push('m_nona');
    G.setStep('ch1', 1);
    return;
  }
  if (G.at('ch1', 1)) { await G.say('nona', 'הניצוצות מנצנצים על השביל לכיוון הנחל. פשוט עוברים לידם.'); return; }
  if (G.at('ch1', 2)) { await G.say('nona', 'הכרית הקופצת לא רעה. היא רק מפחדת. התקרבו בעדינות.'); return; }
  if (G.at('ch1', 3)) { await G.say('nona', 'אחת מחזיקה את הכרית ליד העמוד, ומחליפים לאחות אחרת. היא עולה על הכרית וקופצת.'); return; }
  const c = await G.choice('nona', 'רוצות לנוח קצת? כוס תה חם עושה טוב.', ['כן, לנוח', 'יש לנו מה לעשות', 'מה אני צריכה לעשות עכשיו?']);
  if (c === 0) {
    for (const k of SISTERS) { const s = G.state.sisters[k]; s.hp = s.maxHp; }
    sfx('heal'); UI.updateHUD(G);
    await G.say('nona', 'הנה. לפעמים הדבר הכי אחראי זה לנוח, כדי שיהיה כוח לעזור.');
    if (!G.flag('nonaGift')) { G.set('nonaGift'); G.give('items', 'dew', 2); UI.toast('טיפת טל ×2 🌿'); }
  } else if (c === 1) await G.say('nona', 'לכו, לכו. ואל תשכחו לבקש עזרה כשצריך.');
  else {
    const { QUESTS } = await import('./story.js');
    const st = QUESTS[G.state.quest].steps[G.state.step];
    await G.say('nona', st ? st.hint : 'פשוט לטייל ולהקשיב לחלום.');
  }
}

async function abigailAwakens(G) {
  await G.say('abigail', 'אם אקפוץ… לא, זה רחב מדי. ואני תמיד זו שאמורה לסדר הכול לבד.');
  await G.say('aviya', 'את לא לבד. גם הגשר לא עושה הכול לבד. יש לו שני צדדים.');
  await G.say('abigail', 'שני צדדים… חיבור. לא לסחוב, לחבר.');
  sfx('star');
  burst(G.sis('abigail').x, G.sis('abigail').y - 40, 30, { color: '#ffd76a', speed: 120 });
  G.state.powers.abigail = 1;
  UI.updateHUD(G);
  await UI.banner('אביגיל: חוט קצר', 'קושר שני חפצים. בקרב: חוט מרגיע', 2200);
  G.addLightAll(8);
}

async function arbelAwakens(G) {
  await G.say('arbel', 'אני הכי מהירה! אני יכולה לרוץ לבד עד הסוף ולחזור!');
  await G.say('abigail', 'רק תחזרי אלינו, בסדר? מהירות זה כדי לעזור, לא כדי להשאיר מישהי מאחור.');
  await G.say('arbel', 'אני אחזור. מבטיחה. וגם אביא את מה שיש שם.');
  sfx('star');
  burst(G.sis('arbel').x, G.sis('arbel').y - 40, 30, { color: '#ff8fc8', speed: 120 });
  G.state.powers.arbel = 1;
  UI.updateHUD(G);
  await UI.banner('ארבל: נסיעה קצרה', 'דוהרת על הקורקינט. בקרב: רוח חולפת', 2200);
  await G.say('narrator', G.touchHint('לוחצים על "נסיעה" ומכוונים לכיוון השביל.', 'לוחצים Q ומכוונים לכיוון השביל.'));
  G.addLightAll(8);
  if (G.at('ch1', 6)) G.setStep('ch1', 7);
}

async function aviyaAwakens(G) {
  await G.say('aviya', 'כולן גדולות ממני. אני לא מגיעה לשום דבר.');
  await G.say('arbel', 'אבל את שומעת דברים שאנחנו לא שומעות. מצאת את פתיתה בשיח!');
  await G.say('aviya', 'נכון… שששש. אני מקשיבה.');
  sfx('star');
  burst(G.sis('aviya').x, G.sis('aviya').y - 30, 30, { color: '#fff6c8', speed: 120 });
  G.state.powers.aviya = 1;
  UI.updateHUD(G);
  await UI.banner('אביה: צליל ליד סוד', 'מגלה דברים מוסתרים. בקרב: שיר קטן', 2200);
  G.set('secret1'); sfx('whisper');
  for (let i = 0; i < 3; i++) emit({ kind: 'ring', x: 900, y: 450, size: 10, grow: 200, life: 1 + i * 0.3, color: 'rgba(255,240,180,.9)' });
  await G.say('aviya', 'שמעתי! יש מעבר קטן. קטן בדיוק בשבילי.');
  G.addLightAll(8);
  if (G.at('ch1', 7)) G.setStep('ch1', 8);
}

async function nestTalk(G) {
  if (G.flag('nestBuilt')) return;
  const n = ['twigs', 'ribbon', 'down'].filter((p) => G.has('gifts', 'nest_' + p)).length;
  if (!G.flag('metDudidu')) {
    G.set('metDudidu');
    sfx('parrot');
    await G.say('dudidu', 'דו… די… דו. אני דודידו. הקן שלי התפרק כשהכוכב כבה, והחלקים עפו לכל היער.');
    await G.say('aviya', 'אתה התוכי מהחלון!');
    await G.say('dudidu', 'רציתי לבקש עזרה… אבל התביישתי. קשה לבקש.');
    await G.say('abigail', 'מותר לבקש. אנחנו נעזור.');
  }
  if (n < 3) {
    await G.say('dudidu', `ענפים רכים במערב, סרט זהב במזרח, ופלומה רכה במקום קטן וסודי. (${n}/3)`);
    return;
  }
  G.setStep('ch1', 9, true);
  await G.say('abigail', 'הבאנו את כל החלקים! אני אקשור.');
  await G.say('arbel', 'אני אביא אותם למעלה, מהר!');
  await G.say('aviya', 'ואני אשים את הפלומה בפנים, שיהיה רך.');
  sfx('pickup');
  G.set('nestBuilt');
  for (const p of ['twigs', 'ribbon', 'down']) G.take('gifts', 'nest_' + p);
  burst(1950, 170, 40, { color: '#ffd76a', speed: 140 });
  await G.wait(600);
  await G.say('dudidu', 'קן חדש! ובניתן אותו יחד. דו־די־דו!');
  await G.say('dudidu', 'עכשיו אני בא איתכן. כשתצטרכו רמז, אור או קריאה, תקראו לי: "דודידו!"');
  G.state.dudidu = true;
  G.dudi.x = 1950; G.dudi.y = 180;
  G.state.memory.includes('m_nest') || G.state.memory.push('m_nest');
  G.addHearts(2);
  G.addLightAll(12);
  UI.updateHUD(G);
  await UI.banner('דודידו הצטרף!', 'כפתור "דודידו!" למטה: רמז, אור וקריאה', 2400);
  await G.say('dudidu', 'והכוכב של היער? הוא שם, על הגבעה. צריך את שלושתכן.');
  G.setStep('ch1', 10);
}

async function lightStar(G) {
  G.set('forestStar');
  G.camTarget = { x: 1600, y: 360 };
  sfx('star');
  await G.wait(400);
  if (G.state.dudidu) { G.dudi.mode = 'hint'; G.dudi.tx = 1600; G.dudi.ty = 260; G.dudi.hintT = 3; }
  for (let i = 0; i < 6; i++) { burst(1600, 180, 30, { color: ['#ffd76a', '#ff8fc8', '#fff'][i % 3], speed: 200 }); await G.wait(200); }
  E.cam.shake = 5;
  await G.say('narrator', 'שלוש אחיות על שלושה כוכבים. האור עולה מהרצפה, דרך הרגליים, אל הכוכב… והוא נדלק.');
  G.map.dark = 0.16;
  await G.say('nona', 'ראיתן? היער מתעורר. הכריות זוהרות, והיצורים נרגעים.');
  await G.say('abigail', 'עשינו את זה יחד. אף אחת לא עשתה הכול לבד.');
  await G.say('dudidu', 'כוכב אחד דלק! עוד ארבעה כוכבים מחכים: בים השמיכות, בעיר השעונים, בגן הצעצועים, ובשמי הכוכבים.');
  for (const k of SISTERS) G.sis(k).holding = null;
  G.state.memory.includes('m_star') || G.state.memory.push('m_star');
  G.state.stars.forest = true;
  G.give('materials', 'starbutton', 1);
  G.addHearts(2); G.addLightAll(20);
  playMusic('victory');
  await UI.banner('פרק 1 הושלם!', 'הכוכב של יער הכריות דולק ✦', 3000);
  await G.say('narrator', 'פרק 2, ים השמיכות, בקרוב. בינתיים אפשר להמשיך לטייל: להרגיע יצורים, לאסוף נוצות ולפתוח את דלת אבני הצוות.');
  G.setStep('ch1done', 0);
  playMusic('forest');
}

async function teamDoor(G) {
  G.set('teamDoor');
  G.camTarget = { x: 2350, y: 1520 };
  sfx('star'); E.cam.shake = 4;
  burst(2350, 1420, 40, { color: '#9fd7ff', speed: 150 });
  await G.wait(700);
  await G.say('narrator', 'הדלת נפתחת לאט. בפנים: אבן צוות כחולה, נוצה, וכפתור כוכב.');
  G.give('materials', 'teamstone', 1);
  G.give('materials', 'starbutton', 1);
  G.state.memory.includes('m_team') || G.state.memory.push('m_team');
  if (!G.state.taken.f5) { G.state.taken.f5 = 1; G.state.feathers++; UI.toast(`נוצה של דודידו! (${G.state.feathers}/5)`); }
  if (G.state.feathers >= 5 && !G.has('clothes', 'dudiduscarf')) { G.give('clothes', 'dudiduscarf'); await G.say('dudidu', 'כל חמש הנוצות! קבלו צעיף כמו שלי. דודידו!'); }
  G.addHearts(1); G.addLightAll(10);
  for (const k of SISTERS) G.sis(k).holding = null;
  await G.say('abigail', 'רק כשכולן יחד. כמו שכתוב.');
}
