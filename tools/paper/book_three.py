"""Pictures for the third book: creatures sewn together from cloth, the Binder, spools, sewing things
and the seven crowning powers.  Everything but the Binder starts from pictures the game already has.
Run after book_two.py (needs Pillow, numpy, OpenCV and cairocffi):
    python3 tools/paper/book_three.py
"""
import colorsys, math, os, random, sys
import cairocffi as cairo
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

sys.path.append(os.path.dirname(__file__))
from book_two import edge, tint, put, loot, dish, simple

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
R = OUT + "/art/realm/"
INK = (.17, .10, .18)


# ------------------------------------------------------------------ patchwork
def cloth(src, dst, seed, hues, patches=15):
    """The same creature, sewn from scraps: every scrap has its own colour and weave, with stitches between."""
    im = Image.open(src).convert("RGBA")
    a = np.array(im)
    h, w = a.shape[:2]
    rgb = a[..., :3].astype(np.float32) / 255
    alpha = a[..., 3]
    hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV)
    val, sat = hsv[..., 2], hsv[..., 1]
    lum = rgb @ np.array([.3, .59, .11], np.float32)
    body = (alpha > 200).astype(np.uint8)
    rim = (sat < .16) & (val > .88) & (cv2.erode(body, np.ones((3, 3), np.uint8), iterations=15) == 0)   # the cream edge stays
    inner = (body > 0) & ~rim
    inner = cv2.morphologyEx(inner.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)) > 0
    rnd = np.random.default_rng(seed)
    ys, xs = np.nonzero(inner)
    pts = []
    while len(pts) < patches:                         # scattered evenly over the body
        best, far = None, -1
        for _ in range(24):
            i = rnd.integers(len(ys))
            d = min([(ys[i] - q[0]) ** 2 + (xs[i] - q[1]) ** 2 for q in pts] or [1e9])
            if d > far:
                best, far = (ys[i], xs[i]), d
        pts.append(best)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    wob = 7 * np.sin(yy / 23 + seed) + 5 * np.sin(xx / 17)
    dist = np.stack([np.hypot(yy - p[0] + wob, xx - p[1] - wob) for p in pts])
    own = dist.argmin(0)
    two = np.sort(dist, 0)[:2]
    gap = two[1] - two[0]
    out = rgb.copy()
    for i in range(patches):
        m = (own == i) & inner
        hue, s, v = hues[i % len(hues)]
        k = np.array(colorsys.hsv_to_rgb(hue / 360, s, 1), np.float32)
        tone = np.clip(lum * v * 1.12 + .05, 0, 1)
        dark = np.clip((tone - .16) / .34, 0, 1)[..., None]
        col = k * tone[..., None] * 1.25 + (tone[..., None] ** 3) * .30
        t = rnd.integers(4)
        turn = rnd.uniform(0, math.pi)
        u = xx * math.cos(turn) + yy * math.sin(turn)
        q = -xx * math.sin(turn) + yy * math.cos(turn)
        n = 15 * w / 320
        if t == 0: pat = ((np.mod(u, n) - n / 2) ** 2 + (np.mod(q, n) - n / 2) ** 2 < (n * .22) ** 2) * .30     # dots
        elif t == 1: pat = (np.mod(u, n) < n * .34) * .20                                                           # stripes
        elif t == 2: pat = ((np.mod(u, n) < n * .45) * .13 + (np.mod(q, n) < n * .45) * .13)                        # gingham
        else: pat = ((np.mod(u, 4) < 1.6) ^ (np.mod(q, 4) < 1.6)) * .09                                             # felt
        col = col + pat[..., None] * dark * (.6 + .4 * (1 - k))
        keep = np.clip((.30 - lum) / .16, 0, 1)[..., None]                    # outlines and eyes stay as they were drawn
        new = np.clip(col, 0, 1) * (1 - keep) + rgb * keep
        out[m] = new[m]
    seam = (gap < 2.4 * w / 320) & inner
    soft = cv2.GaussianBlur(seam.astype(np.float32), (0, 0), .9)[..., None]
    out = out * (1 - soft * .62)
    big = Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).convert("RGBA")
    big.putalpha(Image.fromarray(alpha))
    # stitches: short cream threads that cross each seam
    d = ImageDraw.Draw(big)
    line = cv2.erode(((gap < 1.6) & inner & (cv2.erode(inner.astype(np.uint8), np.ones((3, 3), np.uint8), iterations=4) > 0)).astype(np.uint8), np.ones((1, 1), np.uint8))
    sy, sx = np.nonzero(line)
    taken = []
    order = rnd.permutation(len(sy))
    step = 13 * w / 320
    for i in order:
        y, x = int(sy[i]), int(sx[i])
        if any((y - p[0]) ** 2 + (x - p[1]) ** 2 < step * step for p in taken): continue
        near = np.argsort(dist[:, y, x])[:2]
        p, q = pts[near[0]], pts[near[1]]
        dy, dx = q[0] - p[0], q[1] - p[1]
        l = math.hypot(dy, dx) or 1
        dy, dx = dy / l * 5.2 * w / 320, dx / l * 5.2 * w / 320
        taken.append((y, x))
        d.line((x - dx, y - dy + 1.4, x + dx, y + dy + 1.4), fill=(60, 30, 50, 150), width=max(2, int(3 * w / 320)))
        d.line((x - dx, y - dy, x + dx, y + dy), fill=(255, 246, 222, 255), width=max(2, int(3 * w / 320)))
    big.putalpha(Image.fromarray(alpha))
    big.save(dst, quality=94)


# ------------------------------------------------------------------ the Binder
def canvas(S):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
    c = cairo.Context(s)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    return s, c


def picture(s):
    S = s.get_width()
    b = np.frombuffer(s.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32)
    a = b[..., 3:4]
    rgb = np.where(a > 0, b[..., :3][..., ::-1] * 255 / np.maximum(a, 1), 0)
    return Image.fromarray(np.concatenate([rgb, a], 2).clip(0, 255).astype(np.uint8), "RGBA")


def fill(c, col, line=9, ink=INK):
    c.set_source_rgb(*col) if isinstance(col, tuple) else c.set_source(col)
    c.fill_preserve()
    c.set_source_rgb(*ink)
    c.set_line_width(line)
    c.stroke()


def ball(c, x, y, r, col, seed, dark=.55):
    """A ball of wool: strands that wind round it in groups, lit from the upper left."""
    c.save()
    c.arc(x, y, r, 0, 2 * math.pi)
    g = cairo.RadialGradient(x - r * .35, y - r * .4, r * .1, x, y, r * 1.05)
    g.add_color_stop_rgb(0, *[min(1, q * 1.25 + .1) for q in col])
    g.add_color_stop_rgb(.6, *col)
    g.add_color_stop_rgb(1, *[q * dark for q in col])
    c.set_source(g)
    c.fill_preserve()
    c.clip()
    rnd = random.Random(seed)
    for k in range(9):
        turn = rnd.uniform(0, math.pi)
        off = rnd.uniform(-.7, .7) * r
        wide = rnd.uniform(.25, .55) * r
        c.save()
        c.translate(x, y)
        c.rotate(turn)
        n = 7
        c.rectangle(-r * 1.2, off - wide / 2, r * 2.4, wide)
        for i in range(n + 1):
            yy = off - wide / 2 + wide * i / n
            c.new_path()
            c.move_to(-r * 1.2, yy)
            c.curve_to(-r * .4, yy + r * .34, r * .4, yy + r * .34, r * 1.2, yy)
            c.set_source_rgba(*[q * .45 for q in col], .55)
            c.set_line_width(r * .022)
            c.stroke()
            c.move_to(-r * 1.2, yy + wide / n * .45)
            c.curve_to(-r * .4, yy + r * .34 + wide / n * .45, r * .4, yy + r * .34 + wide / n * .45, r * 1.2, yy + wide / n * .45)
            c.set_source_rgba(1, .86, .82, .30)
            c.set_line_width(r * .026)
            c.stroke()
        c.restore()
    c.restore()
    c.arc(x, y, r, 0, 2 * math.pi)
    c.set_source_rgb(*INK)
    c.set_line_width(9)
    c.stroke()


def needle(c, pts, bead):
    """A knitting needle leg: two golden rods and a bead where they meet."""
    (x0, y0), (x1, y1), (x2, y2) = pts
    for wide, col in ((37, INK), (22, (.95, .74, .30)), (7, (1, .95, .74))):
        c.set_line_width(wide)
        c.set_source_rgb(*col)
        c.move_to(x0, y0)
        c.line_to(x1, y1)
        c.stroke()
        c.set_line_width(wide * .82)
        c.move_to(x1, y1)
        c.line_to(x2, y2)
        c.stroke()
    c.arc(x1, y1, 27, 0, 2 * math.pi)
    fill(c, bead, 9)
    c.arc(x1 - 6, y1 - 6, 5, 0, 2 * math.pi)
    c.set_source_rgba(1, 1, 1, .8)
    c.fill()


def button(c, x, y, r, col, look=(0, 0)):
    c.arc(x + 3, y + 6, r, 0, 2 * math.pi)
    c.set_source_rgba(.2, .05, .12, .35)
    c.fill()
    c.arc(x, y, r, 0, 2 * math.pi)
    fill(c, col, 8)
    c.arc(x, y, r * .74, 0, 2 * math.pi)
    c.set_source_rgb(*[q * .80 for q in col])
    c.set_line_width(5)
    c.stroke()
    c.arc(x + look[0], y + look[1], r * .47, 0, 2 * math.pi)
    c.set_source_rgb(.13, .09, .20)
    c.fill()
    for dx, dy, s in ((-.17, -.19, .16), (.15, .16, .08)):
        c.arc(x + look[0] + dx * r, y + look[1] + dy * r, r * s, 0, 2 * math.pi)
        c.set_source_rgb(1, 1, 1)
        c.fill()
    c.arc(x - r * .30, y - r * .32, r * .9, math.pi * 1.05, math.pi * 1.55)


def binder():
    S = 1040
    s, c = canvas(S)
    gold, mint, blue = (.97, .77, .33), (.52, .83, .70), (.46, .68, .93)
    beads = [(.95, .55, .66), mint, blue, gold]
    back = [[(400, 560), (190, 380), (96, 640)], [(400, 620), (190, 560), (150, 850)], [(640, 560), (850, 380), (944, 640)], [(640, 620), (850, 560), (890, 850)]]
    for i, p in enumerate(back):
        needle(c, p, beads[i % 4])
    # the thread she is sewing with, from the back to a needle held high
    c.set_source_rgb(*INK)
    for wide, col in ((17, INK), (9, (.90, .20, .30))):
        c.set_line_width(wide)
        c.set_source_rgb(*col)
        c.move_to(700, 420)
        c.curve_to(820, 250, 700, 130, 850, 120)
        c.curve_to(950, 116, 960, 190, 900, 214)
        c.stroke()
    ball(c, 520, 640, 262, (.86, .20, .31), 5)
    front = [[(420, 800), (270, 800), (232, 962)], [(620, 800), (770, 800), (808, 962)]]
    for i, p in enumerate(front):
        needle(c, p, beads[(i + 1) % 4])
    # a paper measuring tape for a scarf
    c.save()
    c.arc(520, 640, 262, 0, 2 * math.pi)
    c.clip()
    c.set_line_width(66)
    c.set_source_rgb(*INK)
    c.arc(520, 420, 330, .55, math.pi - .55)
    c.stroke()
    c.set_line_width(50)
    c.set_source_rgb(.99, .90, .55)
    c.arc(520, 420, 330, .55, math.pi - .55)
    c.stroke()
    c.set_source_rgb(*INK)
    for i in range(27):
        a = .62 + i * (math.pi - 1.24) / 26
        r0, r1 = 354, 354 - (24 if i % 3 == 0 else 13)
        c.set_line_width(5)
        c.move_to(520 + r0 * math.cos(a), 420 + r0 * math.sin(a))
        c.line_to(520 + r1 * math.cos(a), 420 + r1 * math.sin(a))
        c.stroke()
    c.restore()
    ball(c, 520, 400, 176, (.93, .30, .40), 9)
    # the thimble she wears for a crown
    c.move_to(424, 252)
    c.curve_to(436, 130, 470, 104, 520, 104)
    c.curve_to(570, 104, 604, 130, 616, 252)
    c.curve_to(560, 276, 480, 276, 424, 252)
    g = cairo.LinearGradient(424, 0, 616, 0)
    g.add_color_stop_rgb(0, .80, .58, .20)
    g.add_color_stop_rgb(.35, 1, .93, .62)
    g.add_color_stop_rgb(1, .78, .54, .20)
    fill(c, g, 9)
    for row in range(4):
        n = 5 + row
        for i in range(n):
            x = 520 + (i - (n - 1) / 2) * 27
            c.arc(x, 138 + row * 27 + abs(i - (n - 1) / 2) * -1.5, 5.4, 0, 2 * math.pi)
            c.set_source_rgba(.45, .28, .10, .75)
            c.fill()
    c.set_line_width(30)
    c.set_source_rgb(*INK)
    c.move_to(420, 254)
    c.curve_to(480, 284, 560, 284, 620, 254)
    c.stroke()
    c.set_line_width(17)
    c.set_source_rgb(.99, .82, .40)
    c.move_to(420, 254)
    c.curve_to(480, 284, 560, 284, 620, 254)
    c.stroke()
    # worried button eyes with thread eyebrows, blush, and a small stitched mouth
    button(c, 448, 398, 60, (.99, .95, .86), (6, 8))
    button(c, 592, 398, 60, (.99, .95, .86), (-6, 8))
    c.set_source_rgb(*INK)
    c.set_line_width(12)
    c.move_to(392, 318)
    c.curve_to(420, 296, 450, 294, 482, 300)
    c.stroke()
    c.move_to(648, 318)
    c.curve_to(620, 296, 590, 294, 558, 300)
    c.stroke()
    for x in (392, 648):
        c.save()
        c.translate(x, 470)
        c.scale(1, .62)
        c.arc(0, 0, 27, 0, 2 * math.pi)
        c.restore()
        c.set_source_rgba(1, .72, .72, .8)
        c.fill()
    c.set_line_width(10)
    c.set_source_rgb(*INK)
    c.move_to(474, 508)
    c.curve_to(500, 490, 540, 490, 566, 508)
    c.stroke()
    c.set_line_width(6)
    for x in (490, 520, 550):
        c.move_to(x, 484)
        c.line_to(x, 512)
        c.stroke()
    # the needle in her hand
    needle(c, [(700, 560), (840, 420), (900, 214)], gold)
    c.save()
    c.translate(900, 200)
    c.rotate(.28)
    c.scale(.42, 1)
    c.arc(0, 0, 34, 0, 2 * math.pi)
    c.restore()
    c.set_source_rgb(*INK)
    c.set_line_width(22)
    c.stroke_preserve()
    c.set_source_rgb(.98, .82, .42)
    c.set_line_width(11)
    c.stroke()
    needle(c, [(340, 560), (236, 700), (330, 770)], mint)
    im = edge(picture(s), 13).resize((416, 416), Image.LANCZOS)
    im.save(f"{R}boss/13.webp", quality=95)


# ------------------------------------------------------------------ sewing things
def drawn(name, paint, blur=5):
    s, c = canvas(320)
    paint(c)
    edge(picture(s), blur).resize((160, 160), Image.LANCZOS).save(f"{R}loot/{name}.webp", quality=94)


def bookmark(c):
    c.move_to(118, 26); c.line_to(206, 26); c.line_to(214, 262); c.line_to(166, 218); c.line_to(120, 264); c.close_path()
    g = cairo.LinearGradient(110, 0, 214, 0)
    g.add_color_stop_rgb(0, .74, .12, .24); g.add_color_stop_rgb(.4, .96, .34, .44); g.add_color_stop_rgb(1, .78, .14, .26)
    fill(c, g, 8)
    c.set_dash([9, 9]); c.set_line_width(4); c.set_source_rgb(1, .93, .80)
    c.move_to(132, 38); c.line_to(136, 226); c.stroke(); c.move_to(194, 38); c.line_to(198, 226); c.stroke()
    c.set_dash([])
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = 32 if i % 2 == 0 else 14
        (c.move_to if i == 0 else c.line_to)(163 + r * math.cos(a), 108 + r * math.sin(a))
    c.close_path(); fill(c, (1, .83, .38), 6)
    c.arc(162, 34, 13, 0, 2 * math.pi); fill(c, (.98, .80, .36), 6)
    c.set_line_width(8); c.set_source_rgb(*INK); c.move_to(162, 22); c.curve_to(170, 2, 206, 6, 220, 20); c.stroke()


def thimble(c):
    c.move_to(84, 226); c.curve_to(96, 100, 110, 52, 160, 52); c.curve_to(210, 52, 224, 100, 236, 226); c.curve_to(190, 250, 130, 250, 84, 226)
    g = cairo.LinearGradient(84, 0, 236, 0)
    g.add_color_stop_rgb(0, .78, .54, .18); g.add_color_stop_rgb(.35, 1, .94, .64); g.add_color_stop_rgb(1, .74, .48, .16)
    fill(c, g, 9)
    for row in range(5):
        for i in range(4 + row):
            c.arc(160 + (i - (3 + row) / 2) * 25, 84 + row * 25, 5, 0, 2 * math.pi); c.set_source_rgba(.42, .25, .08, .8); c.fill()
    for wide, col in ((32, INK), (18, (.55, .78, .96))):
        c.set_line_width(wide); c.set_source_rgb(*col); c.move_to(80, 228); c.curve_to(128, 256, 192, 256, 240, 228); c.stroke()


def scissors(c):
    for side in (-1, 1):
        c.move_to(160, 176); c.line_to(160 + side * 62, 30); c.line_to(160 + side * 30, 34); c.line_to(160 - side * 16, 170); c.close_path()
        fill(c, (.80, .88, .96), 8)
        c.save(); c.translate(160 - side * 46, 238); c.scale(.8, 1); c.arc(0, 0, 40, 0, 2 * math.pi); c.restore()
        c.set_source_rgb(*INK); c.set_line_width(32); c.stroke_preserve(); c.set_source_rgb(*((.93, .42, .58) if side < 0 else (.55, .80, .70))); c.set_line_width(18); c.stroke()
    c.arc(160, 178, 13, 0, 2 * math.pi); fill(c, (1, .82, .38), 7)


def buttons(c):
    for x, y, col in ((96, 178, (.96, .55, .66)), (224, 178, (.50, .72, .95))):
        c.set_line_width(8); c.set_source_rgb(*INK); c.move_to(x, y - 60); c.curve_to(x - 22, y - 122, x + 26, y - 138, x + 20, y - 96); c.stroke()
        c.arc(x, y, 60, 0, 2 * math.pi); fill(c, col, 8)
        c.arc(x, y, 43, 0, 2 * math.pi); c.set_source_rgb(*[q * .78 for q in col]); c.set_line_width(6); c.stroke()
        for dx in (-13, 13):
            for dy in (-13, 13):
                c.arc(x + dx, y + dy, 7.5, 0, 2 * math.pi); c.set_source_rgb(*INK); c.fill()
        c.set_source_rgb(1, .95, .82); c.set_line_width(6)
        c.move_to(x - 13, y - 13); c.line_to(x + 13, y + 13); c.stroke(); c.move_to(x + 13, y - 13); c.line_to(x - 13, y + 13); c.stroke()


def broken_needle(c):
    for a, b in (((60, 262), (150, 158)), ((178, 146), (268, 48))):
        for wide, col in ((24, INK), (12, (.82, .88, .95))):
            c.set_line_width(wide); c.set_source_rgb(*col); c.move_to(*a); c.line_to(*b); c.stroke()
    c.save(); c.translate(258, 60); c.rotate(.74); c.scale(.5, 1); c.arc(0, 0, 17, 0, 2 * math.pi); c.restore(); c.set_source_rgb(*INK); c.fill()
    for wide, col in ((14, INK), (7, (.9, .22, .32))):
        c.set_line_width(wide); c.set_source_rgb(*col); c.move_to(258, 60); c.curve_to(300, 120, 220, 170, 264, 226); c.curve_to(276, 250, 240, 270, 220, 254); c.stroke()


def swatch(c):
    rnd = random.Random(2)
    cols = [(.96, .60, .68), (.58, .79, .95), (.66, .85, .60), (.99, .83, .47)]
    for i in range(4):
        x, y = 50 + (i % 2) * 110, 50 + (i // 2) * 110
        c.rectangle(x, y, 110, 110); c.set_source_rgb(*cols[i]); c.fill()
        c.set_source_rgba(1, 1, 1, .55)
        for k in range(16):
            if i in (0, 3): c.arc(x + 16 + (k % 4) * 27, y + 16 + (k // 4) * 27, 6, 0, 2 * math.pi); c.fill()
            elif k < 5: c.rectangle(x + (k * 24 if i == 1 else 0), y + (0 if i == 1 else k * 24), 11 if i == 1 else 110, 110 if i == 1 else 11); c.fill()
    c.rectangle(50, 50, 220, 220); c.set_source_rgb(*INK); c.set_line_width(9); c.stroke()
    for wide, col in ((9, INK), (5, (1, .96, .86))):
        c.set_line_width(wide); c.set_source_rgb(*col)
        for k in range(8):
            q = 64 + k * 27
            c.move_to(150, q); c.line_to(170, q + 6); c.stroke(); c.move_to(q, 150); c.line_to(q + 6, 170); c.stroke()


# ------------------------------------------------------------------ the crowning powers
def crown(who, base, hue):
    """The most splendid picture of each hero, with a burst of light behind it and a double golden frame."""
    im = Image.open(f"{R}skill/{who}_{base}.webp").convert("RGBA").resize((256, 256))
    mid = im.crop((26, 26, 230, 230))
    mid = ImageEnhance.Color(ImageEnhance.Brightness(mid).enhance(1.14)).enhance(1.25).resize((512, 512), Image.LANCZOS)
    s, c = canvas(512)
    r, g, b = colorsys.hsv_to_rgb(hue / 360, .45, 1)
    for i in range(28):
        a = i * math.pi / 14
        w = .055 if i % 2 else .10
        c.move_to(256, 256); c.line_to(256 + 420 * math.cos(a - w), 256 + 420 * math.sin(a - w)); c.line_to(256 + 420 * math.cos(a + w), 256 + 420 * math.sin(a + w)); c.close_path()
        q = cairo.RadialGradient(256, 256, 60, 256, 256, 330)
        q.add_color_stop_rgba(0, r, g, b, .0); q.add_color_stop_rgba(.35, r, g, b, .42); q.add_color_stop_rgba(1, r, g, b, .06)
        c.set_source(q); c.fill()
    for i in range(8):
        a = i * math.pi / 4 + .39
        x, y = 256 + 176 * math.cos(a), 256 + 176 * math.sin(a)
        for k in range(8):
            t = -math.pi / 2 + k * math.pi / 4
            rr = 19 if k % 2 == 0 else 5
            (c.move_to if k == 0 else c.line_to)(x + rr * math.cos(t), y + rr * math.sin(t))
        c.close_path(); c.set_source_rgba(1, .97, .80, .95); c.fill()
    for inset, wide, col in ((14, 28, (.30, .16, .08)), (14, 18, (.96, .75, .30)), (14, 6, (1, .95, .70)), (40, 7, (.30, .16, .08)), (40, 4, (1, .86, .46))):
        q = inset
        c.new_path()
        for (x, y, a) in ((512 - q - 34, q + 34, -math.pi / 2), (512 - q - 34, 512 - q - 34, 0), (q + 34, 512 - q - 34, math.pi / 2), (q + 34, q + 34, math.pi)):
            c.arc(x, y, 34, a, a + math.pi / 2)
        c.close_path(); c.set_source_rgb(*col); c.set_line_width(wide); c.stroke()
    mid.alpha_composite(picture(s))
    d = ImageDraw.Draw(mid)                                   # a little crown on the upper edge
    pts = [(196, 62), (186, 8), (222, 34), (256, 0), (290, 34), (326, 8), (316, 62)]
    d.polygon(pts, fill=(255, 208, 92, 255), outline=(76, 40, 20, 255), width=6)
    for x in (222, 256, 290):
        d.ellipse((x - 8, 42, x + 8, 58), fill=(236, 92, 124, 255), outline=(76, 40, 20, 255), width=3)
    mask = Image.new("L", (512, 512))
    ImageDraw.Draw(mask).rounded_rectangle((3, 3, 508, 508), 44, fill=255)
    out = Image.new("RGBA", (512, 512))
    out.paste(mid, (0, 0), mask)
    out.resize((256, 256), Image.LANCZOS).save(f"{R}skill/{who}_12.webp", quality=94)


if __name__ == "__main__":
    WARM = [(352, .62, 1.05), (32, .60, 1.1), (330, .48, 1.05), (14, .62, 1.0), (48, .62, 1.1)]
    COOL = [(204, .52, 1.1), (166, .48, 1.05), (232, .45, 1.05), (186, .55, 1.1), (268, .38, 1.05)]
    LEAF = [(96, .48, 1.05), (150, .50, 1.0), (54, .58, 1.1), (340, .42, 1.1), (176, .45, 1.05)]
    MIX = [(352, .55, 1.05), (204, .50, 1.1), (48, .60, 1.1), (120, .42, 1.05), (276, .40, 1.05), (24, .58, 1.05)]
    sets = [MIX, LEAF, WARM, COOL, LEAF, WARM, COOL, WARM, LEAF, MIX]
    for i, n in enumerate(range(58, 68)):
        cloth(f"{R}foe/{n % 16}.webp", f"{R}foe/{n}.webp", n, sets[i])
    for n, base, hues in ((9, 5, MIX), (10, 4, WARM), (11, 6, COOL), (12, 8, MIX)):
        cloth(f"{R}boss/{base}.webp", f"{R}boss/{n}.webp", n * 7, hues, 22)
    binder()
    for i, (h, s, v) in enumerate([(352, 1, 1), (212, .9, 1.15), (124, .75, 1.0), (30, .10, 1.7), (46, .95, 1.4), (276, .75, 1.05), (22, 1.05, 1.25)]):
        simple(f"d{61 + i}", tint(loot("b27"), h, s, v, keep=(26, 52)))
    simple("d74", tint(loot("b27"), 44, .85, 1.5), [("a15", 236, 226, 120, 0)])
    drawn("d60", swatch)
    drawn("d68", broken_needle)
    drawn("d70", bookmark)
    drawn("d71", thimble)
    drawn("d72", scissors)
    drawn("d73", buttons)
    simple("d75", tint(loot("b7"), 214, .7, 1.45, keep=(30, 60)), [("d68", 226, 96, 150, 0)])
    dish("d76", [("d73", 156, 120, 170, 0), ("b29", 232, 118, 110, 14)], (240, 176, 84, 255))
    for who, (base, hue) in enumerate([(11, 210), (11, 320), (11, 100), (5, 225), (2, 18), (7, 195), (2, 160)]):
        crown(who, base, hue)
