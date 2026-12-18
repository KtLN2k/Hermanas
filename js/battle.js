// Turn-based battles. A creature has life and fear. Win by tiring it (life to 0),
// or better: lower its fear and let Aviya calm it. Calming gives Hearts of Responsibility.
import { E, drawSprite, screenTransform, emit, burst, updateParticles, drawParticles, drawStarShape } from './engine.js';
import { sfx, playMusic } from './audio.js';
import { SISTERS, SIS_INFO } from './state.js';
import * as UI from './ui.js';
import * as art from './art.js';
import { ITEMS } from './story.js';

export const SPECIES = {
  bouncer: { name: 'כרית קופצת', type: 'רך', hp: 22, fear: 20, atk: [3, 5], moves: ['קופצת עלייך', 'נופלת ברעש גדול'], sparkles: 5, light: 8 },
  blanky: { name: 'שמיכי', type: 'רך', hp: 26, fear: 22, atk: [3, 6], moves: ['מתגלגלת אלייך', 'עוטפת חזק מדי'], sparkles: 6, light: 9 },
  puff: { name: 'פור־פור', type: 'רך', hp: 30, fear: 28, atk: [4, 6], moves: ['מתנפחת ודוחפת', 'מתעטשת נוצות'], sparkles: 7, light: 10, puff: true },
  feathery: { name: 'נוצית', type: 'רוח', hp: 24, fear: 24, atk: [4, 7], moves: ['מערבולת קטנה', 'נשיפה חזקה'], sparkles: 12, light: 14 },
};
const BEST = { 'רך': 'abigail', 'צל': 'abigail', 'רוח': 'arbel', 'זמן': 'arbel', 'מים של חלום': 'aviya', 'אור': 'aviya' };
const rnd = (a, b) => a + Math.floor(Math.random() * (b - a + 1));

function movesFor(G, k) {
  const p = G.state.powers[k];
  if (k === 'abigail') return [
    { id: 'push', name: 'דחיפה רכה', desc: 'מעייפת את היצור' },
    { id: 'shield', name: 'קשר מגן', desc: 'מגן על האחות מהמכה הבאה' },
    { id: 'thread', name: 'חוט מרגיע', desc: 'מוריד הרבה פחד · 40 כוח', cost: 40, locked: !p },
  ];
  if (k === 'arbel') return [
    { id: 'spin', name: 'סיבוב ורוד', desc: 'פגיעה מהירה' },
    { id: 'dodge', name: 'רוח חולפת', desc: 'מתחמקת מהמכה הבאה · 25 כוח', cost: 25, locked: !p },
    { id: 'gust', name: 'דחיפת רוח', desc: 'פגיעה חזקה · 50 כוח', cost: 50, locked: !p },
  ];
  return [
    { id: 'whisper', name: 'לחישה', desc: 'מורידה את הפחד' },
    { id: 'song', name: 'שיר קטן', desc: 'מרפא את כל האחיות · 35 כוח', cost: 35, locked: !p },
    { id: 'calm', name: 'חלום רגוע', desc: 'כשהפחד נמוך: מרגיעה ומסיימת' },
  ];
}

export function startBattle(G, species, opts = {}) {
  return new Promise((resolve) => {
    const b = new Battle(G, species, opts, resolve);
    G.battle = b;
    b.run();
  });
}

class Battle {
  constructor(G, species, opts, resolve) {
    this.G = G; this.sp = SPECIES[species]; this.kind = species; this.opts = opts; this.resolve = resolve;
    this.hp = this.sp.hp; this.fear = this.sp.fear;
    this.t = 0; this.flash = 0; this.shake = 0; this.foeHop = 0; this.meHop = 0;
    this.shield = false; this.dodge = false; this.calmed = false; this.usedDudidu = false;
    this.active = G.state.active;
    if (G.state.sisters[this.active].hp <= 0) this.active = SISTERS.find((k) => G.state.sisters[k].hp > 0) || this.active;
    this.intro = 0;
  }

  async run() {
    const G = this.G;
    G.scene = 'battle';
    E.particles.length = 0;
    UI.showHUD(false);
    await UI.fade(true, 250);
    playMusic('battle');
    UI.battleUI(true);
    this.updateCards();
    this.menu([]);
    await UI.fade(false, 300);
    await this.log(`${this.sp.name} מבוהלת ומתקרבת!`);
    if (this.opts.tutorial) await this.tutorial();
    let result = null;
    while (!result) {
      result = await this.playerTurn();
      if (result) break;
      result = await this.foeTurn();
    }
    await this.finish(result);
  }

  async tutorial() {
    const G = this.G;
    await G.say('nona', 'זה קרב תורות. אתן בוחרות מהלך, ואז היצור עונה.');
    await G.say('nona', 'לכל יצור יש חיים, ויש גם פחד. אם החיים נגמרים, הוא מתעייף ונרגע.');
    await G.say('nona', 'אבל הדרך הטובה יותר: להוריד את הפחד, ואז אביה מרגיעה אותו עם "חלום רגוע". זה נותן לבבות אחריות.');
    await G.say('nona', 'אפשר להחליף אחות באמצע. כל אחת טובה מול סוג אחר של יצור.');
    UI.closeDialog();
  }

  // ---------- UI ----------
  updateCards() {
    const G = this.G, st = G.state.sisters[this.active];
    const foe = UI.$('b-foe'), me = UI.$('b-me');
    foe.querySelector('.b-name').textContent = this.sp.name;
    foe.querySelector('.hp i').style.width = Math.max(0, this.hp / this.sp.hp * 100) + '%';
    foe.querySelector('.fear i').style.width = Math.max(0, this.fear / this.sp.fear * 100) + '%';
    const best = BEST[this.sp.type];
    foe.querySelector('.b-type').textContent = `סוג: ${this.sp.type}` + (this.knowsWeak ? ` · הכי טובה מולו: ${SIS_INFO[best].name}` : '');
    me.querySelector('.b-name').innerHTML = '';
    me.querySelector('.b-name').append(SIS_INFO[this.active].name, UI.el('span', {}, `רמה ${st.lvl}`));
    me.querySelector('.hp i').style.width = Math.max(0, st.hp / st.maxHp * 100) + '%';
    me.querySelector('.hp span').textContent = `חיים ${Math.max(0, Math.ceil(st.hp))}/${st.maxHp}`;
    me.querySelector('.pw i').style.width = Math.min(100, st.pw) + '%';
    UI.updateHUD(G);
  }

  log(text, ms = 1100) {
    UI.$('b-log').textContent = text;
    return new Promise((r) => setTimeout(r, ms));
  }

  menu(buttons) {
    const box = UI.$('b-menu');
    box.innerHTML = '';
    for (const b of buttons) {
      const btn = UI.el('button', { class: (b.cls || '') }, b.label, b.sub ? UI.el('small', {}, b.sub) : null);
      if (b.disabled) btn.disabled = true;
      btn.addEventListener('pointerdown', (e) => { e.preventDefault(); if (btn.disabled) return; sfx('blip'); b.fn(); });
      box.append(btn);
    }
  }

  choose() {
    // resolves with an action object
    return new Promise((resolve) => {
      const G = this.G;
      const main = () => {
        const n = Object.values(G.state.bag.items).reduce((a, b) => a + b, 0);
        const others = SISTERS.filter((k) => k !== this.active && G.state.sisters[k].hp > 0);
        this.menu([
          { label: 'יכולת', sub: 'מהלכים של ' + SIS_INFO[this.active].name, fn: abilities },
          { label: 'פריט', sub: n ? `${n} בתיק` : 'התיק ריק', fn: items, disabled: !n },
          { label: 'החלפת אחות', sub: others.length ? 'לוקח תור' : 'אין מי שתחליף', fn: swap, disabled: !others.length },
          ...(G.state.dudidu ? [{ label: 'דודידו!', sub: this.usedDudidu ? 'כבר עזר' : 'פעם אחת בקרב', fn: dudidu, disabled: this.usedDudidu, cls: 'good' }] : []),
        ]);
        UI.$('b-log').textContent = `מה ${SIS_INFO[this.active].name} עושה?`;
      };
      const abilities = () => {
        const st = G.state.sisters[this.active];
        const mv = movesFor(G, this.active).filter((m) => !m.locked);
        this.menu([
          ...mv.map((m) => ({
            label: m.name, sub: m.desc,
            disabled: (m.cost && st.pw < m.cost) || (m.id === 'calm' && this.fear > this.sp.fear * 0.34),
            cls: m.id === 'calm' && this.fear <= this.sp.fear * 0.34 ? 'good' : '',
            fn: () => resolve({ type: 'move', move: m }),
          })),
          { label: 'חזרה', cls: 'back', fn: main },
        ]);
        if (this.active === 'aviya' && this.fear > this.sp.fear * 0.34) UI.$('b-log').textContent = 'חלום רגוע עובד כשהפחד נמוך. קודם מורידים פחד';
      };
      const items = () => {
        const list = Object.entries(G.state.bag.items).filter(([id, n]) => n > 0 && (id === 'bread' || id === 'dew'));
        this.menu([
          ...list.map(([id, n]) => ({ label: `${ITEMS.items[id].icon} ${ITEMS.items[id].name} ×${n}`, sub: ITEMS.items[id].text, fn: () => resolve({ type: 'item', id }) })),
          { label: 'חזרה', cls: 'back', fn: main },
        ]);
      };
      const swap = () => {
        const others = SISTERS.filter((k) => k !== this.active);
        this.menu([
          ...others.map((k) => {
            const s = G.state.sisters[k];
            return { label: SIS_INFO[k].name, sub: s.hp > 0 ? `חיים ${Math.ceil(s.hp)}/${s.maxHp}` : 'עייפה', disabled: s.hp <= 0, cls: BEST[this.sp.type] === k && this.knowsWeak ? 'good' : '', fn: () => resolve({ type: 'swap', k }) };
          }),
          { label: 'חזרה', cls: 'back', fn: main },
        ]);
      };
      const dudidu = () => {
        this.menu([
          { label: 'לחזור על חולשה', sub: 'מי הכי טובה מול היצור', fn: () => resolve({ type: 'dudidu', id: 'weak' }) },
          { label: 'להאיר', sub: 'אור רך מוריד פחד', fn: () => resolve({ type: 'dudidu', id: 'light' }) },
          { label: 'להביא פריט', sub: 'משהו קטן מהתיק', fn: () => resolve({ type: 'dudidu', id: 'fetch' }) },
          { label: 'חזרה', cls: 'back', fn: main },
        ]);
      };
      main();
    });
  }

  // ---------- turns ----------
  async playerTurn() {
    const G = this.G;
    const act = await this.choose();
    this.menu([]);
    const st = G.state.sisters[this.active];
    const name = SIS_INFO[this.active].name;
    const adv = BEST[this.sp.type] === this.active ? 1.5 : 1;
    if (act.type === 'swap') {
      this.active = act.k;
      G.state.active = act.k;
      sfx('switch');
      this.meHop = 1;
      this.updateCards();
      await this.log(`${SIS_INFO[act.k].name} נכנסת לקרב!`);
      return null;
    }
    if (act.type === 'item') {
      G.take('items', act.id);
      if (act.id === 'bread') { st.hp = Math.min(st.maxHp, st.hp + 15); sfx('heal'); this.pop('+15', 0.72, 0.5, '#7ef0a8'); await this.log(`${name} אוכלת לחם חם. חיים +15`); }
      if (act.id === 'dew') { st.pw = Math.min(100, st.pw + 50); sfx('heal'); this.pop('+50', 0.72, 0.5, '#ffd76a'); await this.log(`טיפת טל. הכוח של ${name} מתמלא`); }
      this.updateCards();
      return null;
    }
    if (act.type === 'dudidu') {
      this.usedDudidu = true;
      sfx('parrot');
      this.dudiT = 1.6;
      if (act.id === 'weak') {
        this.knowsWeak = true;
        const best = BEST[this.sp.type];
        await this.log(`דודידו: "${this.sp.name} מסוג ${this.sp.type}. ${SIS_INFO[best].name} הכי טובה מולו!"`, 1900);
      } else if (act.id === 'light') {
        this.fear = Math.max(0, this.fear - 6);
        burst(E.W * 0.28, E.H * 0.45, 24, { color: '#ffd76a', speed: 160 });
        sfx('soft');
        await this.log('דודידו מאיר אור רך. הפחד של היצור יורד.');
      } else {
        const pick = Math.random() < 0.5 ? 'bread' : 'dew';
        G.give('items', pick);
        await this.log(`דודידו מביא מהתיק: ${ITEMS.items[pick].name}!`);
      }
      this.updateCards();
      return null;
    }
    // moves
    const m = act.move;
    if (m.cost) st.pw -= m.cost;
    else st.pw = Math.min(100, st.pw + 15);
    this.meHop = 1;
    switch (m.id) {
      case 'push': case 'spin': case 'gust': {
        const base = m.id === 'push' ? rnd(5, 7) : m.id === 'spin' ? rnd(6, 9) : rnd(11, 14);
        const lv = Math.floor(st.lvl / 3);
        const dmg = Math.round((base + lv) * adv);
        this.hp = Math.max(0, this.hp - dmg);
        this.fear = Math.min(this.sp.fear, this.fear + (this.sp.puff ? 4 : 2));
        this.flash = 1; this.shake = 10; sfx('hit');
        this.pop('-' + dmg, 0.28, 0.4, '#ff9ab8');
        await this.log(`${name}: ${m.name}!` + (adv > 1 ? ' זה עובד ממש טוב!' : ''));
        if (this.sp.puff) await this.log(`${this.sp.name} מתנפחת מפחד…`, 800);
        break;
      }
      case 'shield':
        this.shield = true; sfx('thread');
        await this.log(`${name} קושרת קשר מגן.`);
        break;
      case 'dodge':
        this.dodge = true; sfx('zoom');
        await this.log(`${name} קלה כמו רוח. היא תתחמק מהמכה הבאה.`);
        break;
      case 'thread': case 'whisper': {
        const base = m.id === 'thread' ? rnd(11, 13) : rnd(7, 9);
        const lv = Math.floor(st.lvl / 4);
        const f = Math.round((base + lv) * (m.id === 'whisper' ? (adv > 1 ? 1.5 : 1) : adv));
        this.fear = Math.max(0, this.fear - f);
        sfx(m.id === 'thread' ? 'thread' : 'whisper');
        for (let i = 0; i < 3; i++) emit({ kind: 'ring', x: E.W * 0.28, y: E.H * 0.45, size: 20, grow: 90, life: 0.8 + i * 0.2, color: 'rgba(199,155,255,.9)' });
        this.pop('פחד -' + f, 0.28, 0.32, '#c79bff');
        await this.log(m.id === 'thread' ? `${name} שוזרת חוט מרגיע.` : `${name} לוחשת: "הכול בסדר, אנחנו חברות."`);
        if (this.fear <= this.sp.fear * 0.34) await this.log('הפחד נמוך! עכשיו אביה יכולה להרגיע.', 1200);
        break;
      }
      case 'song':
        for (const k of SISTERS) { const s = G.state.sisters[k]; if (s.hp > 0) s.hp = Math.min(s.maxHp, s.hp + 8); }
        sfx('heal');
        this.fear = Math.max(0, this.fear - 3);
        this.pop('+8', 0.72, 0.5, '#7ef0a8');
        await this.log(`${name} שרה שיר קטן. כל האחיות מרגישות טוב יותר.`);
        break;
      case 'calm':
        sfx('calm');
        this.calmed = true;
        burst(E.W * 0.28, E.H * 0.45, 40, { color: '#fff6c8', speed: 140 });
        await this.log(`${name}: חלום רגוע… ${this.sp.name} נושמת לאט.`, 1500);
        this.updateCards();
        return 'calm';
    }
    this.updateCards();
    if (this.hp <= 0) return 'tired';
    return null;
  }

  async foeTurn() {
    const G = this.G;
    await this.wait(250);
    if (this.fear <= this.sp.fear * 0.25 && Math.random() < 0.5) {
      await this.log(`${this.sp.name} מהססת. היא כבר פחות מפחדת.`);
      return null;
    }
    const mv = this.sp.moves[rnd(0, this.sp.moves.length - 1)];
    const st = G.state.sisters[this.active];
    this.foeHop = 1;
    await this.wait(250);
    if (this.dodge) {
      this.dodge = false;
      await this.log(`${this.sp.name} ${mv}… אבל ${SIS_INFO[this.active].name} מתחמקת!`);
      return null;
    }
    let dmg = rnd(this.sp.atk[0], this.sp.atk[1]) - Math.floor(st.lvl / 4);
    if (this.shield) { dmg = Math.floor(dmg / 2); this.shield = false; }
    dmg = Math.max(1, dmg);
    if (this.opts.tutorial) dmg = Math.min(dmg, Math.max(0, st.hp - 1));
    st.hp = Math.max(0, st.hp - dmg);
    st.pw = Math.min(100, st.pw + 8);
    sfx('hit');
    this.meShake = 10;
    this.pop('-' + dmg, 0.72, 0.42, '#ff9ab8');
    await this.log(`${this.sp.name} ${mv}!`);
    this.updateCards();
    if (st.hp <= 0) {
      await this.log(`${SIS_INFO[this.active].name} עייפה מדי…`);
      const next = SISTERS.find((k) => G.state.sisters[k].hp > 0);
      if (!next) return 'lose';
      this.active = next; G.state.active = next;
      this.updateCards();
      await this.log(`${SIS_INFO[next].name} ממשיכה!`);
    }
    return null;
  }

  wait(ms) { return new Promise((r) => setTimeout(r, ms)); }

  pop(text, fx, fy, color) {
    emit({ kind: 'text', text, x: E.W * fx, y: E.H * fy, vy: -50, life: 1.2, size: 26, color });
  }

  async finish(result) {
    const G = this.G;
    this.menu([]);
    const sp = this.sp;
    if (result === 'lose') {
      await this.log('כל האחיות עייפות. חוזרות לפנס האחרון לנוח.', 1800);
    } else {
      this.calmed = true;
      if (result === 'calm') {
        await this.log(`${sp.name} נרגעה! עכשיו היא חברה. ❤`, 1500);
      } else {
        await this.log(`${sp.name} מתעייפת ונרדמת בשקט.`, 1300);
      }
      playMusic('victory');
      const spk = sp.sparkles + (result === 'calm' ? 3 : 0);
      G.addSparkles(spk);
      await this.log(`ניצוצות +${spk}`, 900);
      G.addLightAll(result === 'calm' ? sp.light + 4 : sp.light);
      if (result === 'calm') G.addHearts(1);
      const cal = G.state.bag.calmed;
      cal[this.kind] = (cal[this.kind] || 0) + 1;
      if (Math.random() < 0.3) { const it = Math.random() < 0.6 ? ['materials', 'thread'] : ['items', 'bread']; G.give(it[0], it[1]); await this.log(`נמצא: ${(ITEMS[it[0]][it[1]] || {}).name}`, 900); }
      await this.wait(500);
    }
    await UI.fade(true, 350);
    UI.battleUI(false);
    UI.closeDialog();
    E.particles.length = 0;
    G.scene = 'world';
    G.battle = null;
    if (result === 'lose') {
      for (const k of SISTERS) { const s = G.state.sisters[k]; s.hp = s.maxHp; }
      const L = G.state.lastLamp;
      const a = G.sis();
      if (L && L.map === G.map.id) { for (const k of SISTERS) { const s = G.state.sisters[k]; if (s.map === G.map.id) { s.x = L.x + (SISTERS.indexOf(k) - 1) * 40; s.y = L.y; s.holding = null; } } }
      else { const sp0 = G.map.spawns.default; for (const k of SISTERS) { const s = G.state.sisters[k]; s.x = sp0.x + (SISTERS.indexOf(k) - 1) * 40; s.y = sp0.y; } }
      G.trail = [];
      void a;
    }
    playMusic(G.map.music);
    UI.showHUD(true);
    UI.updateHUD(G);
    G.autosave();
    await UI.fade(false, 350);
    this.resolve(result);
  }

  // ---------- drawing ----------
  update(dt) {
    this.t += dt;
    this.flash = Math.max(0, this.flash - dt * 3);
    this.shake = Math.max(0, this.shake - dt * 40);
    this.meShake = Math.max(0, (this.meShake || 0) - dt * 40);
    this.foeHop = Math.max(0, this.foeHop - dt * 2.5);
    this.meHop = Math.max(0, this.meHop - dt * 2.5);
    this.dudiT = Math.max(0, (this.dudiT || 0) - dt);
    updateParticles(dt);
  }

  render() {
    const g = E.ctx, W = E.W, H = E.H;
    screenTransform(g);
    const sky = g.createLinearGradient(0, 0, 0, H);
    sky.addColorStop(0, '#1d1556'); sky.addColorStop(0.55, '#4b3a9a'); sky.addColorStop(1, '#6a58b8');
    g.fillStyle = sky; g.fillRect(0, 0, W, H);
    // stars
    for (let i = 0; i < 40; i++) {
      g.globalAlpha = 0.3 + 0.5 * Math.abs(Math.sin(this.t + i));
      g.fillStyle = '#fff';
      g.fillRect((i * 97) % W, (i * 53) % (H * 0.45), 2, 2);
    }
    g.globalAlpha = 1;
    // pillow hills
    g.fillStyle = '#5a49a8';
    g.beginPath(); g.moveTo(0, H * 0.62);
    for (let x = 0; x <= W; x += 60) g.lineTo(x, H * 0.6 - Math.sin(x / 120) * 22 - 18);
    g.lineTo(W, H); g.lineTo(0, H); g.fill();
    g.fillStyle = '#7462c4';
    g.beginPath(); g.moveTo(0, H * 0.72);
    for (let x = 0; x <= W; x += 60) g.lineTo(x, H * 0.7 - Math.sin(x / 90 + 2) * 14);
    g.lineTo(W, H); g.lineTo(0, H); g.fill();
    const u = H / 400; // scale unit
    // platforms
    const foeX = W * 0.28, foeY = H * 0.62, meX = W * 0.7, meY = H * 0.74;
    for (const [x, y, r] of [[foeX, foeY, 110], [meX, meY, 130]]) {
      g.fillStyle = 'rgba(255,255,255,.12)'; g.beginPath(); g.ellipse(x, y, r * u, r * 0.26 * u, 0, 0, 7); g.fill();
      g.strokeStyle = 'rgba(255,215,106,.35)'; g.lineWidth = 2; g.stroke();
    }
    // foe
    g.save();
    g.translate(foeX + (Math.random() - 0.5) * this.shake, foeY - Math.sin(this.foeHop * Math.PI) * 30 * u);
    const sc = 2.1 * u;
    art.creature(g, this.kind, this.t, { scale: sc, mood: 'scared', flash: this.flash, calm: this.calmed });
    g.restore();
    // fear sweat drops when scared
    if (!this.calmed && this.fear > this.sp.fear * 0.5) {
      g.fillStyle = '#bfe3ff';
      const k = (this.t * 1.5) % 1;
      g.globalAlpha = 1 - k;
      g.beginPath(); g.ellipse(foeX + 50 * u, foeY - 110 * u + k * 20 * u, 4 * u, 6 * u, 0, 0, 7); g.fill();
      g.globalAlpha = 1;
    }
    // sister (side view, facing the creature on the left)
    const G = this.G;
    const k = this.active;
    const st = G.state.sisters[k];
    g.save();
    g.translate(meX + (Math.random() - 0.5) * (this.meShake || 0), meY - Math.sin(this.meHop * Math.PI) * 26 * u);
    // the sister in a 3/4 view, turned toward the creature
    let act = 'battle', yaw = -40, k01 = 0;
    if (st.hp <= 0) act = 'sad';
    else if ((this.meShake || 0) > 0.5) act = 'hurt';
    else if (this.meHop > 0) {
      k01 = 1 - this.meHop;
      if (k === 'abigail') act = 'throw';
      else if (k === 'arbel') { act = 'run'; yaw = -40 - 360 * k01; }
      else act = 'sing';
    } else if (this.calmed || this.won) act = 'cheer';
    drawSprite(g, k, null, this.t, 0, 0, { act, yaw, k: k01, scale: 1.05 * u, alpha: st.hp <= 0 ? 0.6 : 1 });
    g.restore();
    // Dudidu hovering beside her
    if (G.state.dudidu) {
      drawSprite(g, 'dudidu', this.dudiT > 0 ? 'magic' : 'hover', this.t, meX + 110 * u, meY - 150 * u + Math.sin(this.t * 2) * 6, { scale: 0.75 * u });
    }
    drawParticles(g);
    // calm glow
    if (this.calmed) {
      g.globalCompositeOperation = 'lighter';
      const gr = g.createRadialGradient(foeX, foeY - 60 * u, 10, foeX, foeY - 60 * u, 160 * u);
      gr.addColorStop(0, 'rgba(255,230,160,.35)'); gr.addColorStop(1, 'rgba(0,0,0,0)');
      g.fillStyle = gr; g.fillRect(0, 0, W, H);
      g.globalCompositeOperation = 'source-over';
      g.fillStyle = '#ffd76a';
      for (let i = 0; i < 5; i++) drawStarShape(g, foeX + Math.cos(this.t + i * 1.26) * 90 * u, foeY - 70 * u + Math.sin(this.t + i * 1.26) * 30 * u, 6, 2.5, 5, this.t);
    }
  }
}
