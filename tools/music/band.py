"""A small chamber group made of real recordings. Every note is a recorded note of the nearest pitch, moved to its place.
The recordings are in the public domain (CC0) and are not kept here. To play again, clone them side by side and point SOUNDS at the folder:
    https://github.com/sgossner/VSCO-2-CE   and   https://github.com/sgossner/VCSL
"""
import glob, os, re, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
HOME = os.environ.get("SOUNDS", "/tmp/snd")
NAMES = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}
V, C = "VSCO-2-CE/", "VCSL/"
# name: [files, how loud beside the others, how much of the hall, attack, release, brightness limit in Hz (0: none)]
BAND = {
    "piano": [C + "Chordophones/Zithers/Grand Piano, Steinway B/Sus/*_vl2_*.wav", .95, .30, .002, .35, 6500],
    "harp": [C + "Chordophones/Composite Chordophones/Concert Harp/*_mf*.wav", .80, .34, .001, .9, 9000],
    "guzheng": [C + "Chordophones/Zithers/Dan Tranh/Normal/*_mf_*.wav", .55, .34, .001, .5, 6500],
    "vibes": [C + "Idiophones/Struck Idiophones/Vibraphone/Soft Mallets/*_v1_*.wav", .62, .42, .002, .8, 0],
    "chimes": [C + "Idiophones/Struck Idiophones/Hand Chimes/*.wav", .55, .45, .003, .9, 0],
    "marimba": [C + "Idiophones/Struck Idiophones/Marimba/*_soft_*.wav", .72, .28, .001, .3, 0],
    "glock": [C + "Idiophones/Struck Idiophones/Glockenspiel/glock_soft_*.wav", .20, .5, .001, .8, 9000],
    "ocarina": [C + "Aerophones/Edge-blown Aerophones/Ocarina, Typical/Sustains/SusVib/*.wav", .60, .36, .04, .14, 5200],
    "recorder": [C + "Aerophones/Edge-blown Aerophones/Baroque Tenor Recorder/SusVib/*.wav", .60, .36, .04, .14, 5200],
    "flute": [V + "Woodwinds/Flute/susvib/*.wav", .66, .38, .05, .16, 6000],
    "clarinet": [V + "Woodwinds/Clarinet/susLong/*_v1_*.wav", .70, .34, .05, .15, 5000],
    "oboe": [V + "Woodwinds/Oboe/Vib/*_v1_*.wav", .50, .36, .05, .15, 4600],
    "horn": [V + "Brass/F Horn/sus/*_v1_*.wav", .72, .44, .07, .25, 3800],
    "violins": [V + "Strings/Violin Section/susVib/*_v1*.wav", .62, .42, .16, .40, 5200],
    "violas": [V + "Strings/Viola Section/susvib/*_v1_*.wav", .62, .42, .18, .45, 4600],
    "cellos": [V + "Strings/Cello Section/susvib/*_v1_*.wav", .72, .40, .14, .45, 4200],
    "vpizz": [V + "Strings/Violin Section/Pizz/*_v1_*.wav", .74, .34, .001, .3, 7000],
    "apizz": [V + "Strings/Viola Section/pizz/*_v1_*.wav", .74, .34, .001, .3, 6000],
    "cpizz": [V + "Strings/Cello Section/pizzT/*_v1_*.wav", .82, .30, .001, .35, 5000],
    "bass": [V + "Strings/Solo Contrabass/Pizz/*_v1_*.wav", .86, .16, .001, .3, 2800],
}
DRUMS = {
    "frame": [C + "Membranophones/Struck Membranophones/Frame Drum/HDrumL_Hit_v2_*.wav", .50, .30, 2600],
    "tap": [C + "Membranophones/Struck Membranophones/Frame Drum/HDrumS_HitMuted_v2_*.wav", .26, .30, 5000],
    "doum": [C + "Membranophones/Struck Membranophones/Darbuka/Darbuka_1_hit_vl1_*.wav", .46, .26, 3200],
    "tek": [C + "Membranophones/Struck Membranophones/Darbuka/Darbuka_4_hit_vl1_*.wav", .16, .30, 6000],
    "conga": [C + "Membranophones/Struck Membranophones/Conga/Conga_HitN_v1_*.wav", .34, .24, 4000],
    "deep": [C + "Membranophones/Struck Membranophones/Bass Drum 2/bassdrum_hit_pp*.wav", .60, .34, 900],
    "shaker": [C + "Idiophones/Struck Idiophones/Shaker, Small/Mid_ShakerDouble_*.wav", .055, .2, 9000],
    "belltree": [C + "Idiophones/Struck Idiophones/Bell Tree/Stroke/BellTree_Stroke_4_Mid.wav", .09, .5, 0],
}


def midi(n):
    if not isinstance(n, str):
        return n
    m = re.match(r"^([A-G][#b]?)(-?\d)$", n)
    return NAMES[m[1]] + 12 * (int(m[2]) + 1)


def load(path):
    with wave.open(path, "rb") as w:
        n, c, b, r = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(n)
    if b == 2:
        a = np.frombuffer(raw, "<i2").astype(np.float32) / 32768
    else:
        q = np.frombuffer(raw, np.uint8).reshape(-1, 3).astype(np.int32)
        a = ((q[:, 0] << 8 | q[:, 1] << 16 | q[:, 2] << 24) >> 8).astype(np.float32) / 8388608
    a = a.reshape(-1, c)
    if c == 1:
        a = np.repeat(a, 2, 1)
    a = a[:, :2]
    if r != SR:
        x = np.arange(int(len(a) * SR / r)) * r / SR
        a = np.stack([np.interp(x, np.arange(len(a)), a[:, k]) for k in (0, 1)], 1).astype(np.float32)
    return a


def onset(a, soft):
    e = np.abs(a).max(1)
    top = e[: SR * 2].max()
    i = int(np.argmax(e > top * (.12 if soft else .06)))
    return max(0, i - int((.03 if soft else .003) * SR))


def pitch(a, near):
    """The true pitch of a recording in midi numbers, looked for around every octave of its label."""
    s = a[int(.12 * SR): int(.12 * SR) + 32768].mean(1)
    if len(s) < 8192:
        s = np.pad(a.mean(1), (0, 8192))
    s = s * np.hanning(len(s))
    n = 1 << 18
    f = np.abs(np.fft.rfft(s, n))
    best = (0, near)
    for o in (-24, -12, 0, 12, 24):
        for c in np.arange(-126, 127, 2) / 100:       # some labels are a semitone wrong
            f0 = 440 * 2 ** ((near + o + c - 69) / 12)
            if not 28 < f0 < 5000:
                continue
            sc = 0
            for h in range(1, 7):
                k = int(round(f0 * h * n / SR))
                if k + 4 < len(f):
                    sc += f[k - 2: k + 3].max() / h ** .35
            odd = 0                                 # an octave too low has nothing on its odd partials
            for h in (1, 3, 5):
                k = int(round(f0 * h * n / SR))
                if k + 4 < len(f):
                    odd += f[k - 2: k + 3].max()
            all_ = sum(f[int(round(f0 * h * n / SR)) - 2: int(round(f0 * h * n / SR)) + 3].max() for h in range(1, 7) if int(round(f0 * h * n / SR)) + 4 < len(f))
            sc *= .25 + min(1, 2.2 * odd / max(1e-9, all_))
            if sc > best[0]:
                best = (sc, near + o + c)
    return best[1]


class Voice:
    def __init__(self, name):
        self.name = name
        pat, self.gain, self.hall, self.att, self.rel, self.cut = BAND[name]
        self.soft = self.att > .02
        self.notes = {}
        for p in sorted(glob.glob(os.path.join(HOME, glob.escape(pat.rsplit("/", 1)[0]), pat.rsplit("/", 1)[1]))):
            m = re.findall(r"(?:^|_)([A-G]#?)(-?\d)(?=[_.])", os.path.basename(p))
            if not m:
                continue
            label = NAMES[m[-1][0]] + 12 * (int(m[-1][1]) + 1)
            a = load(p)
            a = a[onset(a, self.soft):]
            a = a[: SR * 9]
            true = pitch(a, label)
            body = a[int(.05 * SR): int((1.2 if self.soft else .5) * SR)]
            level = np.sqrt((body ** 2).mean()) + 1e-6
            self.notes.setdefault(round(true), (true, a / level * .1))
        assert self.notes, name + " has no recordings in " + HOME

    def play(self, n, dur, vel):
        key = min(self.notes, key=lambda k: abs(k - n) + (.3 if k < n else 0))
        true, a = self.notes[key]
        r = 2 ** ((n - true) / 12)
        want = int((dur + self.rel) * SR)
        have = int((len(a) - 4) / r)
        m = min(want, have)
        x = np.arange(m) * r
        i = x.astype(np.int64)
        t = (x - i)[:, None].astype(np.float32)
        p0, p1, p2, p3 = a[np.maximum(i - 1, 0)], a[i], a[i + 1], a[i + 2]
        o = p1 + .5 * t * (p2 - p0 + t * (2 * p0 - 5 * p1 + 4 * p2 - p3 + t * (3 * (p1 - p2) + p3 - p0)))
        e = np.ones(m, np.float32)
        k = min(m, max(2, int(self.att * SR)))
        e[:k] *= np.sin(np.linspace(0, np.pi / 2, k)) ** 2
        k = min(m, int(self.rel * SR))
        e[m - k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
        o = o * e[:, None] * vel * self.gain
        if self.cut:                               # softer notes are darker too
            o = sosfilt(butter(2, min(18000, self.cut * (.75 + .4 * vel)), "low", fs=SR, output="sos"), o, axis=0)
        return o.astype(np.float32)


_voices, _drums = {}, {}


def voice(n):
    if n not in _voices:
        _voices[n] = Voice(n)
    return _voices[n]


def drum(n):
    if n not in _drums:
        pat, g, hall, cut = DRUMS[n]
        l = []
        for p in sorted(glob.glob(os.path.join(HOME, glob.escape(pat.rsplit("/", 1)[0]), pat.rsplit("/", 1)[1]))):
            a = load(p)[: SR * 3]
            a = a[onset(a, False):]
            a = a / (np.abs(a).max() + 1e-6)
            if cut:
                a = sosfilt(butter(2, cut, "low", fs=SR, output="sos"), a, axis=0)
            k = min(len(a), SR // 4)
            a[-k:] *= np.linspace(1, 0, k)[:, None]
            l.append(a.astype(np.float32))
        assert l, n
        _drums[n] = (l, g, hall)
    return _drums[n]


def hall(seconds=2.3):
    """A warm wooden room: a few early walls, then a tail in which the highs die first."""
    r = np.random.default_rng(11)
    n = int(seconds * SR)
    t = np.arange(n) / SR
    out = np.zeros((n, 2), np.float32)
    for lo, hi, rt in ((60, 400, 1.9), (400, 1600, 1.7), (1600, 4000, 1.15), (4000, 9000, .6)):
        w = sosfilt(butter(2, (lo, hi), "band", fs=SR, output="sos"), r.standard_normal((n, 2)), axis=0)
        out += (w * np.exp(-6.9 * t / rt)[:, None]).astype(np.float32) * (.7 if lo < 100 else 1)
    out[: int(.024 * SR)] = 0
    k = int(.05 * SR)
    out[int(.024 * SR): int(.024 * SR) + k] *= np.linspace(0, 1, k)[:, None]
    for ms, l, rr in ((11, .5, .2), (17, .2, .5), (23, .4, .3), (31, .25, .42), (41, .3, .2)):
        out[int(ms * SR / 1000)] += np.array([l, rr], np.float32) * 6
    return out / np.sqrt((out ** 2).sum(0)).mean()


class Piece:
    def __init__(self, name, bpm, beats, bars, seed=3):
        self.name, self.q, self.beats, self.bars = name, 60 / bpm, beats, bars
        self.len = self.q * beats * bars
        self.n = int(round(self.len * SR))
        self.m = self.n + SR * 7
        self.bus = {k: [np.zeros((self.m, 2), np.float32), np.zeros((self.m, 2), np.float32)] for k in ("group", "tune")}
        self.to = "group"
        self.r = np.random.default_rng(seed)
        self.score = []

    def _put(self, o, t, pan, wet):
        i = int(max(0, t) * SR)
        o = o[: self.m - i]
        w = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)], np.float32) * 1.414
        o = o * w
        self.bus[self.to][0][i: i + len(o)] += o * (1 - wet * .5)
        self.bus[self.to][1][i: i + len(o)] += o * wet

    def note(self, who, bar, beat, n, beats, vel=.6, pan=0., loose=.007):
        v = voice(who)
        k = midi(n)
        t = (bar * self.beats + beat) * self.q + self.r.normal(0, loose)
        self.score.append((bar * self.beats + beat, beats, k, who))
        self._put(v.play(k, beats * self.q, vel * (1 + self.r.normal(0, .05))), t, pan, v.hall)

    def hit(self, who, bar, beat, vel=.6, pan=0.):
        l, g, h = drum(who)
        o = l[self.r.integers(len(l))] * g * vel * (1 + self.r.normal(0, .08))
        self._put(o, (bar * self.beats + beat) * self.q + self.r.normal(0, .005), pan, h)

    def lead(self, over=1.):
        """The hand on the mixer: the tune stays a little above the group, whoever sings it. Measured in the band that a phone can play."""
        k = int(self.q * self.beats * 2 * SR)
        f = butter(2, (250, 5000), "band", fs=SR, output="sos")
        a, b = (sosfilt(f, self.bus[w][0].mean(1)) for w in ("tune", "group"))
        g = []
        for i in range(0, self.m, k):
            t = a[i: i + k]
            on = t[np.abs(t) > 1e-5]
            if len(on) < k // 8:
                g.append(None)
                continue
            d = 20 * np.log10(np.sqrt((on ** 2).mean()) / (np.sqrt((b[i: i + k] ** 2).mean()) + 1e-6))
            g.append(np.clip(over - d, -6, 8))
        last = next((x for x in g if x is not None), 0.)
        for i, x in enumerate(g):
            g[i] = last = last if x is None else x
        g = np.convolve(np.pad(g, 1, "edge"), (.25, .5, .25), "valid")
        c = 10 ** (np.interp(np.arange(self.m), (np.arange(len(g)) + .5) * k, g) / 20)[:, None].astype(np.float32)
        down = 10 ** (np.minimum(0, -.35 * np.interp(np.arange(self.m), (np.arange(len(g)) + .5) * k, g)) / 20)[:, None].astype(np.float32)
        up = c * down
        return [self.bus["tune"][j] * up + self.bus["group"][j] * down for j in (0, 1)]

    def finish(self, folder, loud=-19., loop=True, quality=1):
        import subprocess
        dry, wet = self.lead()
        h = hall()
        w = np.stack([fftconvolve(wet[:, k], h[:, k])[: self.m] for k in (0, 1)], 1)
        x = dry + w * .55
        x = x - .3 * sosfilt(butter(1, 130, "low", fs=SR, output="sos"), x, axis=0)
        x = sosfilt(butter(2, 38, "high", fs=SR, output="sos"), x, axis=0)
        x = x - .16 * sosfilt(butter(1, (2300, 4600), "band", fs=SR, output="sos"), x, axis=0)       # the band that tires the ear
        if loop:                                     # what rings over the end belongs to the beginning
            y = x[: self.n].copy()
            y[: self.m - self.n] += x[self.n:]
        else:
            y = x
        os.makedirs(folder, exist_ok=True)
        path = os.path.join(folder, self.name + ".wav")
        y = y / np.abs(y).max() * .5
        for _ in range(2):
            write(path, y)
            t = subprocess.run(["ffmpeg", "-hide_banner", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
            i = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", t)[-1])
            y = y * 10 ** ((loud - i) / 20)
            top = np.abs(y).max()
            if top > .8:                              # only the few highest peaks are rounded
                y = np.where(np.abs(y) > .6, np.sign(y) * (.6 + .25 * np.tanh((np.abs(y) - .6) / .25)), y)
        write(path, y)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-c:a", "libvorbis", "-q:a", str(quality), path[:-4] + ".ogg"], check=True)
        print("%-9s %5.1f s  peak %.2f  %4d KB" % (self.name, len(y) / SR, np.abs(y).max(), os.path.getsize(path[:-4] + ".ogg") // 1024), flush=True)


def write(path, y):
    with wave.open(path, "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())


def tune(s):
    """"D5:1 B4:.5 -:1 | …": the notes and their length in beats. Returns [(beat, note, beats)], and the length."""
    t, o = 0., []
    for w in s.replace("|", " ").split():
        n, l = w.split(":")
        if n != "-":
            o.append((t, n, float(l)))
        t += float(l)
    return o, t
