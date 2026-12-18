// Small procedural sound: music-box tunes per area and soft effects. No audio files needed.
let ctx = null, master, musicBus, sfxBus, reverb;
let musicVol = 0.6, sfxVol = 0.8;
let track = null, nextTime = 0, step = 0, timer = null;

export function initAudio() {
  if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return; }
  const AC = window.AudioContext || window.webkitAudioContext;
  if (!AC) return;
  ctx = new AC();
  master = ctx.createGain(); master.gain.value = 0.9; master.connect(ctx.destination);
  musicBus = ctx.createGain(); musicBus.gain.value = musicVol * 0.5;
  sfxBus = ctx.createGain(); sfxBus.gain.value = sfxVol * 0.7;
  // a cheap echo for a dreamy tail
  reverb = ctx.createDelay(1); reverb.delayTime.value = 0.28;
  const fb = ctx.createGain(); fb.gain.value = 0.32;
  const wet = ctx.createGain(); wet.gain.value = 0.35;
  const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 2400;
  reverb.connect(lp); lp.connect(fb); fb.connect(reverb); lp.connect(wet); wet.connect(master);
  musicBus.connect(master); musicBus.connect(reverb);
  sfxBus.connect(master); sfxBus.connect(reverb);
  if (track) startScheduler();
}

export function setVolumes(m, s) {
  musicVol = m; sfxVol = s;
  if (ctx) { musicBus.gain.value = m * 0.5; sfxBus.gain.value = s * 0.7; }
}

const NOTE = (n) => 440 * Math.pow(2, (n - 69) / 12);

function tone(bus, freq, t, dur, { type = 'sine', vol = 0.2, attack = 0.01, release = null, detune = 0, glide = 0 } = {}) {
  const o = ctx.createOscillator();
  const g = ctx.createGain();
  o.type = type; o.frequency.setValueAtTime(freq, t); o.detune.value = detune;
  if (glide) o.frequency.exponentialRampToValueAtTime(Math.max(30, freq * glide), t + dur);
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(vol, t + attack);
  g.gain.exponentialRampToValueAtTime(0.0001, t + (release ?? dur));
  o.connect(g); g.connect(bus);
  o.start(t); o.stop(t + (release ?? dur) + 0.05);
}

// Each track: tempo, chord roots (midi), scale offsets, melody pattern (scale degrees, -1 = rest)
const TRACKS = {
  title: { bpm: 72, roots: [60, 57, 53, 55], scale: [0, 2, 4, 7, 9, 12, 14, 16], mel: [4, -1, 2, 3, 4, -1, 5, 3, 2, -1, 1, 2, 0, -1, -1, -1], pad: 'triangle', box: 0.11 },
  city: { bpm: 84, roots: [62, 59, 55, 57], scale: [0, 2, 4, 7, 9, 12, 14, 16], mel: [0, 2, 4, 2, 5, -1, 4, -1, 3, 2, 0, 2, 1, -1, -1, -1], pad: 'triangle', box: 0.1 },
  room: { bpm: 66, roots: [60, 64, 57, 53], scale: [0, 2, 4, 7, 9, 12, 14, 16], mel: [4, -1, -1, 2, 3, -1, 1, -1, 2, -1, -1, 0, 1, -1, -1, -1], pad: 'sine', box: 0.09 },
  forest: { bpm: 76, roots: [57, 53, 60, 55], scale: [0, 2, 3, 7, 9, 12, 14, 15], mel: [5, 4, 3, -1, 2, -1, 4, -1, 3, 2, 0, -1, 1, -1, 2, -1], pad: 'triangle', box: 0.1 },
  battle: { bpm: 118, roots: [57, 60, 55, 52], scale: [0, 2, 3, 5, 7, 9, 12, 14], mel: [0, 2, 4, 2, 5, 4, 2, -1, 3, 4, 5, 7, 6, 4, 2, -1], pad: 'square', box: 0.07, bass: true },
  victory: { bpm: 110, roots: [60, 65, 67, 60], scale: [0, 2, 4, 5, 7, 9, 11, 12], mel: [0, 2, 4, 7, -1, 4, 7, -1, 5, 6, 7, -1, -1, -1, -1, -1], pad: 'triangle', box: 0.12, once: true },
  dream: { bpm: 58, roots: [62, 57, 59, 55], scale: [0, 2, 4, 7, 9, 12, 14, 16], mel: [7, -1, 5, -1, 4, -1, 2, -1, 4, -1, -1, -1, 1, -1, -1, -1], pad: 'sine', box: 0.08 },
};

export function playMusic(name) {
  if (track && track.name === name) return;
  track = TRACKS[name] ? { name, ...TRACKS[name] } : null;
  step = 0;
  if (ctx) startScheduler();
}

function startScheduler() {
  if (timer) clearInterval(timer);
  nextTime = ctx.currentTime + 0.1;
  timer = setInterval(schedule, 60);
}

function schedule() {
  if (!ctx || !track) return;
  const spb = 60 / track.bpm / 2; // eighth notes
  while (nextTime < ctx.currentTime + 0.25) {
    const bar = Math.floor(step / 16) % track.roots.length;
    const root = track.roots[bar];
    const i = step % 16;
    if (i === 0) {
      // soft chord pad
      for (const iv of [0, 4 + (track.scale[2] === 3 ? -1 : 0), 7]) {
        tone(musicBus, NOTE(root - 12 + iv), nextTime, spb * 16, { type: track.pad, vol: 0.035, attack: 0.4, release: spb * 15.5 });
      }
    }
    if (track.bass && i % 4 === 0) tone(musicBus, NOTE(root - 24), nextTime, spb * 1.5, { type: 'triangle', vol: 0.12, attack: 0.01 });
    const d = track.mel[i];
    if (d >= 0) {
      const f = NOTE(root + 12 + track.scale[d % track.scale.length]);
      tone(musicBus, f, nextTime, spb * 3, { type: 'sine', vol: track.box, attack: 0.005, release: spb * 3.5 });
      tone(musicBus, f * 2, nextTime, spb, { type: 'sine', vol: track.box * 0.25, attack: 0.005, release: spb * 1.2 });
    }
    // twinkles
    if (i % 8 === 6 && Math.random() < 0.35) tone(musicBus, NOTE(root + 24 + track.scale[(Math.random() * 6) | 0]), nextTime, 0.4, { vol: 0.03 });
    nextTime += spb;
    step++;
    if (track.once && step >= 16 * track.roots.length) { track = null; return; }
  }
}

export function sfx(name) {
  if (!ctx) return;
  const t = ctx.currentTime + 0.01;
  switch (name) {
    case 'blip': tone(sfxBus, 880 + Math.random() * 120, t, 0.05, { type: 'triangle', vol: 0.05 }); break;
    case 'jump': tone(sfxBus, 300, t, 0.22, { type: 'sine', vol: 0.2, glide: 2.2 }); break;
    case 'land': tone(sfxBus, 160, t, 0.12, { type: 'sine', vol: 0.18, glide: 0.6 }); break;
    case 'sparkle':
      tone(sfxBus, NOTE(88), t, 0.25, { vol: 0.1 });
      tone(sfxBus, NOTE(95), t + 0.06, 0.3, { vol: 0.08 });
      break;
    case 'pickup':
      [72, 76, 79, 84].forEach((n, k) => tone(sfxBus, NOTE(n), t + k * 0.06, 0.3, { type: 'triangle', vol: 0.12 }));
      break;
    case 'switch': tone(sfxBus, NOTE(79), t, 0.15, { type: 'triangle', vol: 0.12 }); tone(sfxBus, NOTE(84), t + 0.07, 0.2, { type: 'triangle', vol: 0.1 }); break;
    case 'hit': tone(sfxBus, 220, t, 0.18, { type: 'square', vol: 0.08, glide: 0.5 }); tone(sfxBus, 90, t, 0.2, { type: 'sine', vol: 0.25, glide: 0.5 }); break;
    case 'soft': tone(sfxBus, NOTE(76), t, 0.4, { vol: 0.12, attack: 0.05 }); tone(sfxBus, NOTE(83), t + 0.12, 0.5, { vol: 0.1, attack: 0.05 }); break;
    case 'heal': [67, 71, 74, 79].forEach((n, k) => tone(sfxBus, NOTE(n), t + k * 0.09, 0.5, { vol: 0.09, attack: 0.03 })); break;
    case 'calm': [84, 79, 76, 72, 67].forEach((n, k) => tone(sfxBus, NOTE(n), t + k * 0.12, 0.8, { vol: 0.09, attack: 0.04 })); break;
    case 'level': [60, 64, 67, 72, 76, 79, 84].forEach((n, k) => tone(sfxBus, NOTE(n), t + k * 0.07, 0.5, { type: 'triangle', vol: 0.1 })); break;
    case 'save': [72, 79, 84].forEach((n, k) => tone(sfxBus, NOTE(n), t + k * 0.12, 0.7, { vol: 0.1, attack: 0.03 })); break;
    case 'door': tone(sfxBus, 140, t, 0.25, { type: 'triangle', vol: 0.15, glide: 0.8 }); break;
    case 'deny': tone(sfxBus, 200, t, 0.12, { type: 'triangle', vol: 0.12 }); tone(sfxBus, 160, t + 0.1, 0.16, { type: 'triangle', vol: 0.12 }); break;
    case 'parrot':
      tone(sfxBus, 1400, t, 0.09, { type: 'square', vol: 0.04, glide: 1.5 });
      tone(sfxBus, 1800, t + 0.12, 0.12, { type: 'square', vol: 0.04, glide: 0.7 });
      break;
    case 'whisper': tone(sfxBus, NOTE(91), t, 1.2, { vol: 0.05, attack: 0.3 }); tone(sfxBus, NOTE(98), t + 0.2, 1.2, { vol: 0.04, attack: 0.3 }); break;
    case 'thread': tone(sfxBus, 500, t, 0.3, { type: 'triangle', vol: 0.1, glide: 1.6 }); break;
    case 'zoom': tone(sfxBus, 200, t, 0.35, { type: 'sawtooth', vol: 0.04, glide: 3 }); break;
    case 'star': [72, 76, 79, 83, 86, 91].forEach((n, k) => tone(sfxBus, NOTE(n), t + k * 0.1, 1.2, { vol: 0.08, attack: 0.02 })); break;
    case 'boing': tone(sfxBus, 180, t, 0.35, { type: 'sine', vol: 0.25, glide: 3.5 }); break;
    case 'out': tone(sfxBus, 600, t, 0.6, { type: 'sine', vol: 0.1, glide: 0.3 }); break;
  }
}
