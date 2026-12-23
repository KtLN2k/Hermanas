"""The music of Hermanas: soft, sung tunes for a small chamber group. python3 score.py [names] [--to folder]
A tune is written as it is sung, a bar between the lines; the chords stand beside it, and the group plays round them.
"G>B" is a chord on another bass, "Am/D7" are two chords in one bar.
"""
import sys
import numpy as np
from band import Piece, NAMES, midi, tune
import re

KIND = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "sus": (0, 5, 7), "add9": (0, 4, 7, 14), "m9": (0, 3, 7, 14), "6": (0, 4, 7, 9)}


def chord(s):
    s, _, b = s.partition(">")
    m = re.match(r"^([A-G][#b]?)(.*)$", s)
    r = NAMES[m[1]]
    return [(r + i) % 12 for i in KIND[m[2]]], NAMES[b] if b else r


class Song(Piece):
    """A piece that knows its chords."""
    def __init__(self, name, bpm, beats, chords, seed=3):
        self.ch = []
        for w in chords.replace("|", " ").split():
            p = w.split("/")
            self.ch.append([(k * beats / len(p), beats / len(p)) + chord(c) for k, c in enumerate(p)])
        super().__init__(name, bpm, beats, len(self.ch), seed)
        self.last = {}
        self.tunes = []

    def at(self, bar, beat):
        for b0, l, t, r in reversed(self.ch[bar % self.bars]):
            if beat >= b0 - 1e-6:
                return t, r

    def sing(self, who, bar, text, vel=.62, pan=0., up=0, true=True):
        """A sung line: it breathes, swells towards its high notes and leans a little on the first beat."""
        l, n = tune(text)
        assert abs(n / self.beats - round(n / self.beats)) < 1e-6, (self.name, who, bar, n)
        for k, part in enumerate(text.strip(" |").split("|")):
            assert abs(tune(part)[1] - self.beats) < 1e-6, (self.name, who, bar + k, part)
        keys = [midi(x[1]) for x in l]
        lo, hi = min(keys), max(keys)
        self.to = "tune"
        for (t, s, d), k in zip(l, keys):
            v = vel * (.86 + .2 * (k - lo) / max(1, hi - lo)) * (1.05 if t % self.beats == 0 else 1) * (.92 if d < .75 else 1)
            self.note(who, bar, t, k + up, d * (.98 if who in ("piano", "vibes", "harp") else 1.03), v, pan)
        self.to = "group"
        if true:
            self.tunes.append((bar, up, l))

    def spread(self, bar, beat, lo, hi, count, tag):
        """The chord's notes nearest to those the same hands held before."""
        t, _ = self.at(bar, beat)
        pool = [n for n in range(lo, hi + 1) if n % 12 in t]
        old = self.last.get(tag)
        best = None
        import itertools
        for c in itertools.combinations(pool, count):
            if any(b - a < 3 for a, b in zip(c, c[1:])):
                continue
            miss = len(set(t[:3]) - {x % 12 for x in c}) if count >= 3 else 0
            s = miss * 9 + (sum(abs(a - b) for a, b in zip(c, old)) if old else abs(np.mean(c) - (lo + hi) / 2) * 2) + abs(np.mean(c) - (lo + hi) / 2) * .4
            if best is None or s < best[0]:
                best = (s, c)
        self.last[tag] = best[1]
        return best[1]

    def pad(self, bars, vel=.4, lo=52, hi=74, who=("cellos", "violas", "violins"), tag="pad"):
        """Held strings. A chord that stays is not struck again."""
        run = []
        for b in bars:
            for b0, l, t, r in self.ch[b]:
                if run and run[-1][3] == (t, r) and abs(run[-1][0] * self.beats + run[-1][1] + run[-1][2] - b * self.beats - b0) < 1e-6 and run[-1][2] < self.beats * 2:
                    run[-1][2] += l
                else:
                    run.append([b, b0, l, (t, r)])
        for b, b0, l, _ in run:
            for w, n, p in zip(who, self.spread(b, b0, lo, hi, len(who), tag), (.35, .1, -.35)):
                self.note(w, b, b0 - .06, n, l + .22, vel * (1.05 if w == "cellos" else .95), p, .012)

    def low(self, bars, how, who="bass", vel=.6, lo=31, pan=.05):
        """how: (beat, "r" root | "5" fifth | "o" octave | "3", length)"""
        for b in bars:
            for beat, w, l in how:
                t, r = self.at(b, beat)
                n = lo + (r - lo) % 12
                n += {"r": 0, "o": 12, "3": (t[1] - r) % 12, "5": ((t[2] - r) % 12)}[w]
                if n > lo + 15:
                    n -= 12
                self.note(who, b, beat, n, l, vel * (1 if beat == 0 else .85), pan)

    def roll(self, bars, who, steps, each, lo, vel=.45, pan=0., long=None, tag=None):
        """A broken chord. steps: which note of the chord, counted up from lo (None: rest)."""
        for b in bars:
            for k, s in enumerate(steps):
                if s is None:
                    continue
                t, _ = self.at(b, k * each)
                pool = [n for n in range(lo, lo + 40) if n % 12 in t[:4]]
                self.note(who, b, k * each, pool[s], long or each * 2, vel * (1.08 if k == 0 else .9 + .1 * (s / 6)), pan)

    def chop(self, bars, beats, who, lo, hi, count=2, vel=.45, pan=0., l=.4, tag="chop"):
        for b in bars:
            for x in beats:
                for n in self.spread(b, x, lo, hi, count, tag):
                    self.note(who, b, x, n, l, vel, pan)

    def drums(self, bars, plan):
        for b in bars:
            for who, beats, vel, pan in plan:
                for x in beats:
                    self.hit(who, b, x, vel, pan)

    def check(self):
        """A long note of the tune that rubs against its chord by a semitone, or stands outside it, is a mistake."""
        bad = []
        for bar, up, l in self.tunes:
            for t, s, d in l:
                b, x = bar + int(t // self.beats), t % self.beats
                ch, _ = self.at(b, x)
                pc = midi(s) % 12
                if d >= 1.5 and pc not in ch and any((pc - c) % 12 in (1, 11) for c in ch):
                    bad.append((self.name, b, x, s))
                elif d >= 2 and pc not in ch:
                    bad.append((self.name, b, x, s, "outside"))
        return bad


def R(a, n):
    return range(a, a + n)


# ------------------------------------------------------------------ the title: a cradle song in three
def theme():
    A = "G | D>F# | Em | Bm | C | G>B | Am7 | D | G | D>F# | Em | Bm | C | G>B | Am7/D7/D7 | G"
    s = Song("theme", 84, 3, "G | C | G | Dsus | " + A + "| Em | C | G | D | C | G>B | Am | Dsus |" + A[A.index("| G | D>F#") + 1:] + "| C | G>B | Am7 | G | C | Bm | Am7 | Dsus")
    a1 = "D4:1 B4:2 | A4:2 G4:1 | G4:1 E5:2 | D5:3 | E5:1.5 D5:.5 C5:1 | D5:2 B4:1 | C5:1 B4:1 A4:1 | A4:3"
    a2 = "D4:1 B4:2 | A4:2 G4:1 | G4:1 E5:2 | F#5:2 D5:1 | G5:2 E5:1 | D5:2 B4:1 | C5:1 A4:1 F#4:1 | G4:3"
    b = "E5:2 F#5:1 | G5:2 E5:1 | D5:2 B4:1 | A4:3 | C5:1 D5:1 E5:1 | D5:2 G4:1 | A4:1 B4:1 C5:1 | D5:3"
    c = "E5:3 | D5:3 | C5:2 D5:1 | B4:3 | G5:3 | F#5:2 D5:1 | E5:2 C5:1 | D5:3"
    wave = (0, 2, 4, 5, 4, 2)
    s.roll(R(0, 44), "harp", wave, .5, 43, .40, -.3, 2.2)
    s.low(R(4, 40), [(0, "r", 2.8)], "cellos", .34, 36, .3)
    s.pad(R(12, 32), .27, 57, 76, ("violas", "violins"))
    s.sing("piano", 4, a1, .62, .05)
    s.sing("flute", 12, a2, .52, .12)
    s.sing("piano", 12, a2, .34, .05, 0, False)
    s.sing("violins", 20, b, .50, -.2)
    s.sing("piano", 20, b, .36, .05, 0, False)
    s.sing("flute", 28, a2, .50, .12)
    s.sing("piano", 28, a2, .40, .05, 0, False)
    for bar, n in ((28, "G5"), (30, "B5"), (32, "E5"), (34, "C5"), (35, "G5"), (0, "D5"), (2, "G5")):
        s.note("glock", bar, 2, midi(n) + 12, 2, .34, -.4)
    s.sing("clarinet", 36, c, .42, .2)
    for k, b0 in enumerate((36, 38, 40, 42)):
        s.note("glock", b0, 1, midi(("B5", "C6", "B5", "E6")[k]), 2, .28, -.4)
    return s


# ------------------------------------------------------------------ the village: a morning walk
def town():
    A = "F | Bb | F>A | Gm7 | Gm | C7 | F/Dm | C |"
    A2 = "F | Bb | F>A | Gm7 | Bb | F>A | Gm7/C7 | F |"
    s = Song("town", 92, 4, "F | Bb | F | C7 |" + A + A2 + "Dm | Am | Bb | F | Gm | Am | Bb | C |" + A2 + "Bb | F>A | Gm7 | C7")
    a = "C5:1 A4:.5 Bb4:.5 C5:1 F5:1 | D5:1.5 C5:.5 Bb4:2 | A4:1 C5:1 F5:1.5 E5:.5 | D5:3 -:1 | D5:1 Bb4:.5 C5:.5 D5:1 G5:1 | E5:1.5 D5:.5 C5:2 | A4:1 C5:1 F5:1 A4:1 | G4:3 -:1"
    a2 = "C5:1 A4:.5 Bb4:.5 C5:1 F5:1 | D5:1.5 C5:.5 Bb4:2 | A4:1 C5:1 F5:1.5 E5:.5 | D5:3 -:1 | D5:1 Bb4:.5 C5:.5 D5:1 F5:1 | C5:1.5 A4:.5 F4:2 | G4:1 Bb4:1 A4:.5 G4:.5 E4:1 | F4:3 -:1"
    b = "F5:1.5 E5:.5 D5:1 A4:1 | C5:1.5 D5:.5 E5:2 | D5:1.5 C5:.5 Bb4:1 F4:1 | A4:3 -:1 | Bb4:1 D5:1 G5:1.5 F5:.5 | E5:1 C5:1 A4:2 | D5:1 C5:.5 Bb4:.5 D5:1 F5:1 | E5:2 C5:1 -:1"
    s.low(R(0, 40), [(0, "r", 1.4), (2, "5", 1.2)], "bass", .52)
    s.roll(R(0, 40), "harp", (0, 2, 3, 2, 1, 2, 4, 2), .5, 53, .33, -.3, 1.6)
    s.chop(R(4, 32), (1, 3), "apizz", 57, 70, 2, .26, .35)
    s.sing("clarinet", 4, a, .56, .08)
    s.sing("clarinet", 12, a2, .54, .08)
    s.sing("vibes", 12, a2, .30, -.2, 12, False)
    s.pad(R(20, 16), .30, 55, 74)
    s.sing("flute", 20, b, .50, -.05)
    s.sing("clarinet", 28, a2, .52, .08)
    s.sing("piano", 28, a2, .26, -.1, 12, False)
    s.pad(R(36, 4), .26, 55, 74)
    s.sing("vibes", 36, "D5:2 F5:2 | C5:3 -:1 | Bb4:2 D5:2 | C5:3 -:1", .36, -.2)
    s.drums(R(12, 24), [("shaker", (0, 1, 2, 3), .5, .3)])
    return s


# ------------------------------------------------------------------ meadow and garden: a light swing in six
def field():
    A = "D | G | D | A | D>F# | G | Em | A |"
    A2 = "D | G | D | A | D>F# | G | A7 | D |"
    s = Song("field", 186, 6, "D | G | D | Asus |" + A + A2 + "Bm | F#m | G | D | Em | Bm | G | A |" + A2 + "G | D>F# | Em7 | D | G | D>F# | Em7 | Asus")
    a = "A4:2 D5:1 F#5:3 | E5:2 D5:1 B4:3 | A4:2 B4:1 D5:2 E5:1 | E5:5 -:1 | F#5:2 G5:1 A5:3 | B5:2 A5:1 G5:3 | E5:2 F#5:1 G5:2 E5:1 | E5:2 C#5:1 A4:3"
    a2 = "A4:2 D5:1 F#5:3 | E5:2 D5:1 B4:3 | A4:2 B4:1 D5:2 E5:1 | E5:5 -:1 | F#5:2 G5:1 A5:3 | B5:2 A5:1 G5:3 | E5:2 F#5:1 E5:2 C#5:1 | D5:5 -:1"
    b = "D5:2 C#5:1 B4:3 | C#5:2 B4:1 A4:3 | B4:2 C#5:1 D5:2 B4:1 | A4:5 -:1 | G5:2 F#5:1 E5:3 | F#5:2 E5:1 D5:3 | B4:2 D5:1 G5:2 F#5:1 | E5:5 -:1"
    s.roll(R(0, 44), "harp", (0, 2, 3, 4, 3, 2), 1, 50, .38, -.3, 4)
    s.low(R(4, 40), [(0, "r", 4), (3, "5", 2.5)], "bass", .44)
    s.sing("flute", 4, a, .52, .08)
    s.sing("flute", 12, a2, .52, .08)
    s.pad(R(12, 32), .27, 54, 74)
    s.sing("clarinet", 20, b, .52, .15)
    s.sing("violins", 28, a2, .44, -.15)
    s.sing("flute", 28, a2, .40, .08, 0, False)
    s.sing("vibes", 36, "B4:3 D5:3 | A4:5 -:1 | G4:3 B4:3 | A4:5 -:1 | D5:3 G5:3 | F#5:5 -:1 | E5:3 G5:3 | E5:5 -:1", .42, -.1)
    s.chop(R(12, 24), (2, 5), "vpizz", 62, 76, 2, .20, .35)
    s.drums(R(12, 24), [("frame", (0,), .30, 0), ("tap", (3, 5), .30, .2)])
    return s


# ------------------------------------------------------------------ sand and embers
def desert():
    A = "Dm | Gm | F | A7 | Dm | Gm | A7 | Dm |"
    s = Song("desert", 84, 4, "Dm | Gm | Dm | A7 |" + A + A + "Bb | F | Gm | Dm | Bb | C | A7 | A7 |" + A)
    a = "A4:1.5 Bb4:.5 A4:1 F4:1 | G4:1.5 A4:.5 Bb4:2 | A4:1 C5:.5 Bb4:.5 A4:1 F4:1 | G4:.5 F4:.5 E4:3 | D5:1.5 E5:.5 F5:1 D5:1 | D5:1.5 C5:.5 Bb4:2 | A4:.5 Bb4:.5 C#5:1 E5:1 C#5:1 | D5:3 -:1"
    b = "F5:2 D5:1 Bb4:1 | C5:3 A4:1 | Bb4:1 A4:.5 G4:.5 Bb4:1 D5:1 | A4:3 -:1 | F5:1.5 E5:.5 D5:1 F5:1 | E5:1.5 D5:.5 C5:1 G4:1 | A4:1 C#5:1 E5:1 G5:1 | E5:2 C#5:1 -:1"
    s.roll(R(0, 36), "guzheng", (0, 2, 3, 4, 3, 2, 3, 2), .5, 50, .36, -.3, 1.8)
    s.low(R(0, 36), [(0, "r", 3.8)], "cellos", .34, 38, .3)
    s.low(R(4, 32), [(0, "r", 1.4), (2.5, "5", 1)], "bass", .42)
    s.sing("recorder", 4, a, .50, .1)
    s.sing("harp", 12, a, .52, -.05)
    s.sing("recorder", 12, a, .34, .1, 0, False)
    s.pad(R(20, 16), .27, 55, 74, ("violas", "violins"))
    s.sing("clarinet", 20, b, .52, .1)
    s.sing("recorder", 28, a, .50, .1)
    s.sing("harp", 28, a, .30, -.05, 12, False)
    s.drums(R(4, 32), [("doum", (0, 2.5), .34, 0), ("tek", (1, 3), .30, .25), ("tek", (3.5,), .18, .25)])
    return s


# ------------------------------------------------------------------ night, caves and halls: few notes and much air
def night():
    A = "Am | F | C | G | Am | F | Dm7 | Em |"
    s = Song("night", 66, 4, "Am | F |" + A + "F | G | Em | Am | F | C>E | Dm7 | G |" + A + "F | Em")
    a = "E5:2 C5:1 D5:1 | C5:3 A4:1 | G4:2 E5:1 D5:1 | D5:2 B4:2 | C5:2 E5:1 A5:1 | A5:1.5 G5:.5 F5:1 C5:1 | F5:1 E5:1 D5:1 A4:1 | B4:3 -:1"
    b = "A4:1 C5:1 F5:2 | D5:3 B4:1 | E5:1.5 D5:.5 B4:2 | C5:3 -:1 | A4:1 C5:1 E5:1 F5:1 | G5:2 E5:2 | D5:1 F5:1 A5:1 F5:1 | D5:2 B4:1 -:1"
    s.roll(R(0, 28), "vibes", (0, 2, 3, 4, 5, 4, 3, 2), .5, 53, .30, -.25, 2.4)
    s.low(R(0, 28), [(0, "r", 3.9)], "cellos", .36, 36, .25)
    s.sing("piano", 2, a, .54, .05)
    s.pad(R(10, 16), .27, 57, 74, ("violas", "violins"))
    s.sing("clarinet", 10, b, .46, .15)
    s.sing("piano", 18, a, .50, .05)
    s.sing("chimes", 18, a, .16, -.3, 12, False)
    for b0, n in ((1, "E6"), (5, "G5"), (9, "B5"), (13, "E6"), (17, "D6"), (27, "B5")):
        s.note("chimes", b0, 2, midi(n), 3, .30, -.4)
    return s


# ------------------------------------------------------------------ a fight: light feet, plucked strings, a tune to hum
def battle():
    A = "Am | G | F | C | Dm | Am | F/G | E |"
    A2 = "Am | G | F | C | Dm | Am | Dm/E7 | Am |"
    s = Song("battle", 108, 4, "Am | G | F | E |" + A + A2 + "F | G | C | Am | F | G | Dm | E |" + A2 + "F | C | Dm | Am | F | C | Dm | E")
    a = "A4:1 C5:.5 B4:.5 A4:1 E5:1 | D5:1.5 C5:.5 B4:2 | C5:1 A4:.5 B4:.5 C5:1 F5:1 | E5:3 -:1 | F5:1 E5:.5 D5:.5 F5:1 A5:1 | E5:1.5 D5:.5 C5:2 | A4:1 C5:1 B4:1 D5:1 | B4:2 G#4:1 -:1"
    a2 = "A4:1 C5:.5 B4:.5 A4:1 E5:1 | D5:1.5 C5:.5 B4:2 | C5:1 A4:.5 B4:.5 C5:1 F5:1 | E5:3 -:1 | F5:1 E5:.5 D5:.5 F5:1 A5:1 | E5:1.5 D5:.5 C5:2 | D5:1 F5:1 E5:.5 D5:.5 B4:1 | A4:3 -:1"
    b = "C5:1.5 D5:.5 F5:2 | D5:1.5 E5:.5 G5:2 | E5:1 G5:1 C6:1.5 B5:.5 | A5:3 E5:1 | A5:1.5 G5:.5 F5:1 C5:1 | G5:1.5 F5:.5 D5:1 B4:1 | D5:1 F5:1 A5:1 F5:1 | E5:2 B4:1 -:1"
    s.low(R(0, 44), [(0, "r", .9), (1.5, "r", .4), (2, "5", .9), (3.5, "5", .4)], "bass", .52)
    s.chop(R(0, 44), (1, 3), "apizz", 57, 70, 2, .36, .3)
    s.roll(R(0, 36), "marimba", (0, 2, 3, 2, 4, 2, 3, 2), .5, 57, .30, -.35, .5)
    s.sing("clarinet", 4, a, .58, .08)
    s.sing("vpizz", 4, a, .30, -.1, 0, False)
    s.sing("flute", 12, a2, .52, .08)
    s.sing("vpizz", 12, a2, .30, -.1, 0, False)
    s.pad(R(20, 16), .30, 53, 72)
    s.sing("violins", 20, b, .46, -.15)
    s.sing("clarinet", 20, b, .34, .12, -12, False)
    s.sing("clarinet", 28, a2, .54, .1)
    s.sing("flute", 28, a2, .36, -.05, 0, False)
    s.pad(R(36, 8), .27, 55, 74)
    s.sing("vibes", 36, "A4:2 C5:2 | G4:3 -:1 | F4:2 A4:2 | E4:3 -:1 | C5:2 F5:2 | E5:3 -:1 | D5:2 F5:2 | E5:3 -:1", .40, -.1)
    s.drums(R(0, 36), [("frame", (0, 2), .42, 0), ("tap", (1, 2.5, 3), .34, .2), ("shaker", (0, 1, 2, 3), .5, .35)])
    s.drums(R(36, 8), [("frame", (0,), .34, 0), ("tap", (3,), .26, .2)])
    return s


# ------------------------------------------------------------------ another fight, in a brighter mood
def battle2():
    A = "G | C | G | D | Em | C | Am/D7 | G |"
    s = Song("battle2", 104, 4, "G | C | G | D |" + A + A + "Em | Bm | C | G | Am | Em | C | D |" + A + "C | G>B | Am | G | C | G>B | Am | Dsus")
    a = "D5:.5 D5:.5 B4:1 G4:1 B4:1 | C5:1 E5:1.5 D5:.5 C5:1 | B4:.5 C5:.5 D5:1 G5:1.5 F#5:.5 | E5:1 D5:2 -:1 | E5:1 G5:1 F#5:.5 E5:.5 B4:1 | C5:1 E5:1 D5:.5 C5:.5 G4:1 | A4:1 C5:1 F#4:1 A4:1 | G4:3 -:1"
    b = "G5:1.5 F#5:.5 E5:1 B4:1 | D5:1.5 E5:.5 F#5:2 | E5:1.5 D5:.5 C5:1 E5:1 | D5:3 B4:1 | C5:1 E5:1 A5:1.5 G5:.5 | G5:1 E5:1 B4:2 | C5:1 D5:1 E5:1 G5:1 | F#5:2 D5:1 -:1"
    s.low(R(0, 44), [(0, "r", 1.1), (2, "5", 1.1), (3, "r", .8)], "bass", .52)
    s.chop(R(0, 44), (1, 3), "vpizz", 62, 76, 2, .28, .3)
    s.roll(R(0, 44), "harp", (0, 2, 3, 2, 1, 2, 4, 2), .5, 50, .30, -.3, 1.2)
    s.sing("flute", 4, a, .52, .08)
    s.sing("marimba", 4, a, .30, -.15, 0, False)
    s.sing("clarinet", 12, a, .56, .1)
    s.sing("marimba", 12, a, .30, -.15, 0, False)
    s.pad(R(20, 16), .30, 54, 74)
    s.sing("horn", 20, b, .46, -.15, -12)
    s.sing("flute", 20, b, .34, .12, 0, False)
    s.sing("violins", 28, a, .42, -.1)
    s.sing("flute", 28, a, .40, .1, 0, False)
    s.pad(R(36, 8), .26, 55, 74)
    s.sing("clarinet", 36, "E5:2 C5:2 | D5:3 -:1 | C5:2 E5:2 | D5:3 -:1 | G5:2 E5:2 | D5:3 -:1 | C5:2 E5:2 | D5:3 -:1", .42, .1)
    s.drums(R(4, 32), [("frame", (0, 2), .38, 0), ("tap", (1, 3, 3.5), .32, .2), ("shaker", (0, 1, 2, 3), .5, .35)])
    return s


# ------------------------------------------------------------------ where a boss waits: dusk, not dread
def boss():
    A = "Em | C | Am | B7 | Em | C | Am/B7 | Em |"
    s = Song("boss", 74, 4, "Em | C | Am | B7 |" + A + "G | D | Am | Em | C | G>B | Am | B7 |" + A)
    a = "B4:2 G4:1 F#4:1 | E4:3 G4:1 | A4:1.5 B4:.5 C5:1 A4:1 | B4:2 D#5:2 | E5:2 D5:1 B4:1 | C5:2 G4:2 | A4:1 C5:1 B4:1 F#4:1 | E4:3 -:1"
    b = "D5:2 B4:1 G4:1 | A4:3 F#4:1 | C5:1.5 B4:.5 A4:2 | B4:3 -:1 | E5:2 C5:1 G4:1 | D5:2 B4:2 | C5:1 B4:1 A4:1 C5:1 | B4:2 D#5:1 -:1"
    s.roll(R(0, 28), "harp", (0, 2, 3, 4, 3, 2, 3, 2), .5, 47, .38, -.3, 2)
    s.low(R(0, 28), [(0, "r", 3.9)], "cellos", .40, 36, .3)
    s.low(R(4, 24), [(0, "r", 1.6), (2, "5", 1.4)], "bass", .36)
    s.sing("clarinet", 4, a, .54, .1)
    s.pad(R(12, 16), .29, 55, 72, ("violas", "violins"))
    s.sing("horn", 12, b, .50, -.1, -12)
    s.sing("vibes", 12, b, .30, .1, 0, False)
    s.sing("clarinet", 20, a, .50, .1)
    s.sing("vibes", 20, a, .26, -.1, 12, False)
    s.drums(R(4, 24), [("deep", (0,), .34, 0), ("frame", (2.5,), .20, .1)])
    return s


# ------------------------------------------------------------------ the great fights: broad strings and horns
def boss2():
    A = "Dm | Bb | F | C | Dm | Gm | Bb | A |"
    A2 = "Dm | Bb | F | C | Dm | Gm | Gm/A7 | Dm |"
    s = Song("boss2", 112, 4, "Dm | Bb | Gm | A |" + A + A2 + "Bb | C | F | Dm | Gm | C | F | A |" + A2 + "Bb | F | Gm | Dm | Bb | F | Gm | A")
    a = "D5:1.5 E5:.5 F5:1 A5:1 | F5:1.5 D5:.5 Bb4:2 | A4:1 C5:1 F5:1.5 E5:.5 | E5:3 C5:1 | D5:1.5 E5:.5 F5:1 A5:1 | Bb5:1.5 A5:.5 G5:2 | F5:1 D5:1 Bb4:1 D5:1 | E5:2 C#5:1 -:1"
    a2 = "D5:1.5 E5:.5 F5:1 A5:1 | F5:1.5 D5:.5 Bb4:2 | A4:1 C5:1 F5:1.5 E5:.5 | E5:3 C5:1 | D5:1.5 E5:.5 F5:1 A5:1 | Bb5:1.5 A5:.5 G5:2 | G5:1 D5:1 E5:1 C#5:1 | D5:3 -:1"
    b = "D5:2 F5:1 D5:1 | E5:2 G5:1 E5:1 | F5:1.5 G5:.5 A5:2 | F5:3 D5:1 | D5:1 G5:1 Bb5:1 A5:1 | G5:1.5 E5:.5 C5:2 | F5:1 C5:1 A4:1 F5:1 | E5:3 -:1"
    s.low(R(0, 44), [(0, "r", .9), (1, "r", .4), (1.5, "5", .4), (2, "o", .9), (3, "5", .8)], "cpizz", .50, 38, .2)
    s.low(R(0, 44), [(0, "r", 1.6), (2, "r", 1.6)], "bass", .46)
    s.roll(R(0, 44), "marimba", (0, 2, 3, 2, 4, 2, 3, 2), .5, 53, .24, -.35, .5)
    s.pad(R(4, 40), .33, 50, 70)
    s.sing("horn", 4, a, .56, -.1, -12)
    s.sing("clarinet", 4, a, .36, .15, 0, False)
    s.sing("violins", 12, a2, .52, -.15)
    s.sing("horn", 12, a2, .36, .1, -12, False)
    s.sing("horn", 20, b, .54, -.1, -12)
    s.sing("flute", 20, b, .38, .15, 0, False)
    s.sing("violins", 28, a2, .54, -.15)
    s.sing("clarinet", 28, a2, .38, .15, 0, False)
    s.sing("horn", 28, a2, .34, .1, -12, False)
    s.sing("clarinet", 36, "D5:2 F5:2 | C5:3 -:1 | Bb4:2 D5:2 | A4:3 -:1 | F5:2 D5:2 | C5:3 -:1 | Bb4:2 D5:2 | C#5:3 -:1", .46, .1)
    s.drums(R(4, 32), [("deep", (0,), .62, 0), ("frame", (0, 1.5, 2), .44, .05), ("tap", (1, 3, 3.5), .38, .2)])
    s.drums(R(36, 8), [("deep", (0,), .5, 0), ("tap", (3,), .3, .2)])
    return s


# ------------------------------------------------------------------ it is over: a short thanks
def victory():
    s = Song("victory", 100, 4, "G | C/D | G")
    s.sing("flute", 0, "D5:.5 G5:.5 B5:1.5 A5:.5 G5:1 | E5:.5 G5:.5 C6:1 A5:1 F#5:1 | G5:3.5 -:.5", .54, .1)
    s.sing("piano", 0, "D5:.5 G5:.5 B5:1.5 A5:.5 G5:1 | E5:.5 G5:.5 C6:1 A5:1 F#5:1 | G5:3.5 -:.5", .40, 0, 0, False)
    s.roll(R(0, 2), "harp", (0, 1, 2, 3, 4, 3, 2, 1), .5, 50, .42, -.3, 2)
    for k, n in enumerate((55, 59, 62, 67, 71, 74, 79)):
        s.note("harp", 2, k * .13, n, 4, .42, -.3)
    s.low(R(0, 3), [(0, "r", 1.8), (2, "r", 1.8)], "bass", .5)
    s.pad(R(0, 3), .34, 55, 74)
    s.note("glock", 2, 1, "G6", 3, .4, -.3)
    s.hit("belltree", 2, .5, .5, .3)
    return s


SONGS = dict(theme=theme, town=town, field=field, desert=desert, night=night, battle=battle, battle2=battle2, boss=boss, boss2=boss2, victory=victory)
LOUD = dict(theme=-19.5, town=-20, field=-20, desert=-20, night=-21, battle=-19.5, battle2=-19.5, boss=-20.5, boss2=-19, victory=-18.5)
if __name__ == "__main__":
    a = sys.argv[1:]
    to = "../../music/soft"
    if "--to" in a:
        to = a[a.index("--to") + 1]
        a = [x for x in a if x not in ("--to", to)]
    for n in a or SONGS:
        s = SONGS[n]()
        for b in s.check():
            print("   listen:", b)
        s.finish(to, LOUD[n], n != "victory")
