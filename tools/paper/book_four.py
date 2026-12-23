"""Pictures for the fourth book: creatures that lost their other half, the doll from the middle of the chain,
the Scissors, and the goods that came with the new friends.
Run after friends_two.py:   python3 tools/paper/book_four.py
"""
import math, os, random, sys
import cairocffi as cairo
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.append(os.path.dirname(__file__))
from book_two import edge, tint, put, loot, dish, simple
from book_three import canvas, picture, fill, drawn, INK
from friends_two import star, poly, oval, Pen, gem, moon, feather, shade, fish, lantern, crystal, recolour

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
R = OUT + "/art/realm/"
L = R + "loot/"
TAU = 2 * math.pi


# ------------------------------------------------------------------ one half, and a place for the other
def half(src, dst, seed, right=True):
    im = Image.open(src).convert("RGBA")
    a = np.array(im)
    h, w = a.shape[:2]
    k = w / 320
    al = a[..., 3]
    ys, xs = np.nonzero(al > 200)
    mid = (xs.min() + xs.max()) / 2 + (6 if right else -6) * k
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    rnd = np.random.default_rng(seed)
    cut = mid + 5 * k * np.sin(yy / (21 * k) + seed) + 3 * k * np.sin(yy / (8 * k) + seed * 2)
    gone = (xx > cut) if right else (xx < cut)
    rgb = a[..., :3].astype(np.float32) / 255
    lum = cv2.GaussianBlur(rgb @ np.array([.3, .59, .11], np.float32), (0, 0), 1.1 * k)
    gx, gy = cv2.Sobel(lum, cv2.CV_32F, 1, 0), cv2.Sobel(lum, cv2.CV_32F, 0, 1)
    lines = np.clip(np.hypot(gx, gy) * 1.5 - .16, 0, 1)
    body = (al > 200).astype(np.uint8)
    inner = cv2.erode(body, np.ones((3, 3), np.uint8), iterations=int(8 * k))
    grain = cv2.GaussianBlur(rnd.normal(0, 1, (h, w)).astype(np.float32), (0, 0), 1.2) * .03
    paper = np.dstack([np.full((h, w), .985), np.full((h, w), .955), np.full((h, w), .895)]).astype(np.float32) + grain[..., None]
    paper = paper * (1 - (lines * inner * .30)[..., None] * np.array([.55, .65, .5], np.float32))       # a faint memory of what was there
    m = cv2.GaussianBlur(gone.astype(np.float32), (0, 0), .7)[..., None]
    lit = cv2.GaussianBlur(gone.astype(np.float32), (0, 0), 5 * k)[..., None]
    out = rgb * (1 - m) + paper * m
    out = out * (1 - np.clip(1 - np.abs(lit - .5) * 2, 0, 1) * .16)
    out = Image.fromarray((np.clip(np.dstack([out, al / 255.0]), 0, 1) * 255).astype(np.uint8), "RGBA")
    # the dashed line that says where the other half should be
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    c = cairo.Context(s)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.set_line_width(3.4 * k)
    c.set_source_rgba(.86, .32, .42, 1)
    contours, _ = cv2.findContours((inner & gone.astype(np.uint8)), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    c.set_dash([9 * k, 8 * k])
    for q in contours:
        if len(q) < 60 * k:
            continue
        pts = q[::max(1, int(4 * k)), 0, :]
        sm = np.stack([np.convolve(np.r_[pts[-3:, i], pts[:, i], pts[:3, i]], np.ones(7) / 7, "valid") for i in (0, 1)], 1)
        for i, p in enumerate(sm):
            (c.move_to if i == 0 else c.line_to)(*p)
        c.close_path()
        c.stroke()
    b = np.frombuffer(s.get_data(), np.uint8).reshape(h, w, 4).astype(np.float32)
    q = b[..., 3:4]
    top = np.concatenate([np.where(q > 0, b[..., :3][..., ::-1] * 255 / np.maximum(q, 1), 0), q], 2)
    out.alpha_composite(Image.fromarray(top.clip(0, 255).astype(np.uint8), "RGBA"))
    out.save(dst, quality=94)


HALF = {68: 0, 69: 1, 70: 5, 71: 3, 72: 4, 73: 6, 74: 7, 75: 11, 76: 9, 77: 13}
KEEPERS = {14: 0, 15: 6, 16: 3}


# ------------------------------------------------------------------ the doll from the middle
def crayon(c, pts, w, col, seed=1):
    rnd = random.Random(seed)
    for k in range(3):
        for i, p in enumerate(pts):
            q = (p[0] + rnd.uniform(-w, w) * .22, p[1] + rnd.uniform(-w, w) * .22)
            (c.move_to if i == 0 else c.line_to)(*q)
        c.set_line_width(w * rnd.uniform(.55, .9)); c.set_source_rgba(*col, .72); c.stroke()


def doll(c, x, y, k, scribble=(.90, .30, .38), smile=True, seed=3, whole=False):
    c.save(); c.translate(x, y); c.scale(k, k)
    c.move_to(-58, -92)                                                   # neck, arms held out, a skirt cut with one snip
    c.curve_to(-120, -80, -250, -110, -352, -84)
    c.line_to(-352, -20)
    c.curve_to(-250, -36, -150, -20, -104, -6)
    c.line_to(-190, 236); c.line_to(-96, 236); c.line_to(-92, 352); c.line_to(-14, 352); c.line_to(-8, 236); c.line_to(8, 236); c.line_to(14, 352); c.line_to(92, 352); c.line_to(96, 236); c.line_to(190, 236)
    c.line_to(104, -6)
    c.curve_to(150, -20, 250, -36, 352, -20)
    c.line_to(352, -84)
    c.curve_to(250, -110, 120, -80, 58, -92)
    c.curve_to(150, -140, 150, -332, 0, -332)
    c.curve_to(-150, -332, -150, -140, -58, -92)
    c.close_path()
    g = cairo.LinearGradient(-200, -330, 200, 350)
    g.add_color_stop_rgb(0, 1, .985, .94); g.add_color_stop_rgb(.6, .985, .945, .87); g.add_color_stop_rgb(1, .93, .86, .78)
    fill(c, g, 10)
    c.restore()


def middle():
    S = 1040
    s, c = canvas(S)
    c.translate(520, 545)
    doll(c, 0, 0, 1.25)
    c.scale(1.25, 1.25)
    c.save()                                                             # the folds of the chain
    c.set_line_width(5)
    for x in (-352, 352):
        c.set_source_rgba(.86, .32, .42, 1); c.set_dash([14, 12]); c.move_to(x, -88); c.line_to(x, -16); c.stroke()
    c.set_dash([])
    c.set_source_rgba(.55, .42, .40, .30); c.move_to(0, -326); c.line_to(0, 236); c.stroke()
    c.restore()
    rnd = random.Random(8)
    pts = []                                                             # a dress in red crayon that went over the lines
    for i in range(27):
        y = -46 + i * 10
        half_ = 74 + (y + 46) * .37 + rnd.uniform(-10, 22)
        pts += [(-half_, y), (half_, y + 6)]
    crayon(c, pts, 13, (.93, .33, .42), 2)
    for x, y in ((-40, 40), (30, 90), (-60, 150), (70, 170), (0, 10)):
        star(c, x, y, 20, 8, 5); c.set_source_rgb(1, .86, .42); c.fill_preserve(); c.set_line_width(4); c.set_source_rgb(*INK); c.stroke()
    crayon(c, [(-96, -250), (-70, -322), (-40, -270), (0, -346), (34, -274), (76, -326), (98, -246)], 17, (.96, .72, .22), 5)     # a crown, in yellow
    for q in (-1, 1):
        oval(c, q * 44, -208, 13, 19); c.set_source_rgb(*INK); c.fill(); oval(c, q * 44 - 4, -215, 4, 6); c.set_source_rgb(1, 1, 1); c.fill()
        oval(c, q * 80, -172, 20, 12); c.set_source_rgba(.98, .55, .60, .7); c.fill()
    crayon(c, [(-34, -152), (-16, -160), (4, -158), (22, -166), (40, -154)], 9, (.42, .20, .30), 7)
    c.move_to(-72, -240); c.curve_to(-60, -252, -46, -254, -34, -248); c.move_to(72, -244); c.curve_to(60, -256, 46, -256, 34, -248); c.set_line_width(8); c.set_source_rgb(*INK); c.stroke()
    for q in (-1, 1):                                                    # two open hands
        for i in range(3):
            c.move_to(q * 344, -72 + i * 22); c.line_to(q * 318, -70 + i * 20); c.set_line_width(4); c.set_source_rgba(.45, .25, .30, .6); c.stroke()
    edge(picture(s), 13).resize((416, 416), Image.LANCZOS).save(f"{R}boss/17.webp", quality=95)


def scissors():
    S = 1040
    s, c = canvas(S)
    steel = lambda x0, x1: (lambda g: (g.add_color_stop_rgb(0, .62, .70, .82), g.add_color_stop_rgb(.4, .97, .99, 1), g.add_color_stop_rgb(1, .56, .62, .78), g)[-1])(cairo.LinearGradient(x0, 0, x1, 0))
    for q in (-1, 1):                                                    # two long blades to stand on
        c.move_to(520 - q * 34, 470); c.line_to(520 + q * 62, 520); c.line_to(520 + q * 250, 980); c.line_to(520 + q * 196, 984); c.close_path()
        fill(c, steel(520 - q * 20, 520 + q * 250), 11)
        c.move_to(520 + q * 40, 540); c.line_to(520 + q * 212, 950); c.set_line_width(8); c.set_source_rgba(1, 1, 1, .85); c.stroke()
        for i in range(5):                                               # the measured marks of somebody exact
            t = .16 + i * .16; x, y = 520 + q * (52 + 178 * t), 520 + 440 * t
            c.move_to(x, y); c.line_to(x - q * 22, y + 9); c.set_line_width(6); c.set_source_rgba(.25, .22, .40, .8); c.stroke()
    for q in (-1, 1):
        c.move_to(520 + q * 6, 500); c.curve_to(520 + q * 60, 440, 520 + q * 90, 420, 520 + q * 130, 392)
        c.set_line_width(84); c.set_source_rgb(*INK); c.stroke_preserve(); c.set_line_width(62); c.set_source_rgb(.80, .22, .36); c.stroke()
    for q in (-1, 1):                                                    # the handles are her glasses, and her eyes
        x, y = 520 + q * 172, 288
        oval(c, x, y, 128, 140, q * .22); c.set_source_rgb(1, .985, .95); c.fill()
        oval(c, x, y, 128, 140, q * .22); c.set_line_width(74); c.set_source_rgb(*INK); c.stroke()
        oval(c, x, y, 128, 140, q * .22); c.set_line_width(53); c.set_source_rgb(.88, .26, .40); c.stroke()
        c.save(); c.translate(x, y); c.rotate(q * .22); c.scale(1, 140 / 128); c.arc(0, 0, 136, math.pi * 1.05, math.pi * 1.5); c.restore(); c.set_line_width(13); c.set_source_rgba(1, .78, .82, .95); c.stroke()
        oval(c, x - q * 20, y + 16, 38, 46); c.set_source_rgb(.20, .16, .36); c.fill(); oval(c, x - q * 20, y + 18, 20, 26); c.set_source_rgb(.05, .04, .12); c.fill()
        oval(c, x - q * 20 - 13, y - 4, 13, 15); c.set_source_rgb(1, 1, 1); c.fill()
        c.move_to(x + q * 98, y - 74); c.line_to(x - q * 72, y - 34); c.set_line_width(17); c.set_source_rgb(*INK); c.stroke()
    c.new_sub_path(); c.arc(520, 498, 54, 0, TAU); g = cairo.RadialGradient(502, 480, 5, 520, 498, 56); g.add_color_stop_rgb(0, 1, .96, .72); g.add_color_stop_rgb(1, .88, .62, .22); fill(c, g, 11)
    c.move_to(490, 498); c.line_to(550, 498); c.set_line_width(12); c.set_source_rgb(*INK); c.stroke()          # a mouth like a screw's slot
    poly(c, [(438, 128), (420, 26), (480, 74), (520, 6), (560, 74), (620, 26), (602, 128)]); g = cairo.LinearGradient(420, 0, 620, 0); g.add_color_stop_rgb(0, .86, .62, .22); g.add_color_stop_rgb(.4, 1, .93, .62); g.add_color_stop_rgb(1, .84, .58, .20); fill(c, g, 11)
    c.move_to(440, 112); c.line_to(600, 112); c.set_line_width(9); c.set_source_rgb(.75, .45, .16); c.stroke()
    edge(picture(s), 13).resize((416, 416), Image.LANCZOS).save(f"{R}boss/18.webp", quality=95)


# ------------------------------------------------------------------ goods
def pen(c, hue=340, hue2=45):
    c.translate(160, 160); c.scale(1.45, 1.45)
    return Pen(c, hue, hue2)


def half_heart(side):
    def paint(c):
        p = pen(c)
        c.move_to(-64, -88); c.curve_to(-30, -58, 30, -58, 64, -88); p.line(5, 44, .5)
        c.save(); c.rectangle(-110 if side < 0 else -4, -110, 114, 220); c.clip()
        c.move_to(0, 78); c.curve_to(-104, 10, -80, -70, -34, -58); c.curve_to(-14, -54, -4, -40, 0, -28); c.curve_to(4, -40, 14, -54, 34, -58); c.curve_to(80, -70, 104, 10, 0, 78); p.lit(350 if side > 0 else 210, .7); c.restore()
        zig = [(0, -30), (12, -14), (-10, 4), (12, 22), (-8, 42), (2, 76)]
        for i, q in enumerate(zig): (c.move_to if i == 0 else c.line_to)(*q)
        p.line(6, 44, .55); p.shine(side * 40, -34, 13)
    return paint


def bracelet(hue):
    def paint(c):
        p = pen(c, hue)
        oval(c, 0, 8, 74, 56); p.line(23, hue, .62, .95)
        for i in range(12):
            a = i * TAU / 12; oval(c, 74 * math.cos(a), 8 + 56 * math.sin(a), 8, 8); p.lit(48 if i % 2 else hue + 24, .5, 3)
        star(c, 0, 62, 27, 12, 5); p.lit(46, .7)
        for q in (-1, 1): c.move_to(q * 8, -48); c.curve_to(q * 20, -70, q * 34, -66, q * 40, -86); p.line(6, hue, .5)
    return paint


def earring(kind):
    def paint(c):
        p = pen(c, 44)
        c.new_sub_path(); c.arc(0, -70, 17, 2.2, 7.4); p.line(7, 44, .5)
        if kind == "sun":
            star(c, 0, 14, 70, 44, 12); p.lit(38, .75); oval(c, 0, 14, 36, 36); p.lit(48, .55); p.shine(-12, 0, 12)
        elif kind == "moon":
            c.save(); c.translate(10, 16); c.scale(.82, .82); moon(p, 0, 0, 1, 0, 220); c.restore(); star(c, 24, 16, 17, 7, 5); p.lit(48, .55)
        else:
            feather(p, -16, 20, .70, .22, 28); feather(p, 18, 24, .62, -.18, 200); gem(p, 0, -38, .24, 340)
    return paint


def ring(hue, mark):
    def paint(c):
        p = pen(c, hue)
        oval(c, 0, 30, 54, 52); p.line(17, 44, .55); oval(c, -4, 24, 50, 48); c.set_line_width(4); c.set_source_rgba(1, 1, .9, .8); c.stroke()
        if mark == "wave":
            gem(p, 0, -34, .58, 196)
        else:
            c.save(); c.translate(0, -36); c.scale(.62, .62)
            for q in ((-1, 0) if mark == "left" else (1, 0)):
                if q: c.save(); c.rectangle(-100 if q < 0 else 0, -100, 100, 200); c.clip(); c.move_to(0, 66); c.curve_to(-96, 4, -72, -70, -32, -60); c.curve_to(-14, -56, -4, -42, 0, -30); c.curve_to(4, -42, 14, -56, 32, -60); c.curve_to(72, -70, 96, 4, 0, 66); p.lit(hue, .7); c.restore()
            c.restore(); p.shine(-14 if mark == "left" else 14, -54, 11)
    return paint


def lucky(c):
    p = pen(c, 140); oval(c, 0, 0, 76, 76); p.lit(140, .6); oval(c, 0, 0, 55, 55); p.line(5, 140, .7, .6, under=False)
    for x in (-18, 18):
        for y in (-18, 18): oval(c, x, y, 9, 9); c.set_source_rgb(*INK); c.fill()
    c.move_to(-18, -18); c.line_to(18, 18); c.move_to(18, -18); c.line_to(-18, 18); p.line(8, 48, .5, under=False); p.shine(-40, -42, 14)


def scarf(c):
    p = pen(c, 12)
    c.move_to(-40, -20); c.curve_to(-50, 40, -76, 60, -66, 92); c.line_to(-26, 92); c.curve_to(-30, 50, -4, 30, 0, -14); c.close_path(); p.lit(12, .6)
    c.move_to(20, -16); c.curve_to(30, 30, 66, 40, 56, 80); c.line_to(92, 74); c.curve_to(98, 30, 66, 10, 54, -24); c.close_path(); p.lit(12, .6)
    oval(c, 0, -34, 70, 36); p.line(34, 12, .62, .95)
    for i in range(7): c.save(); c.translate(0, -34); c.scale(70, 36); a = .3 + i * .42; c.move_to(1.22 * math.cos(a), 1.35 * math.sin(a)); c.line_to(.78 * math.cos(a), .62 * math.sin(a)); c.restore(); p.line(8, 44, .35, under=False)
    for x in (-60, -46, -32): c.move_to(x, 92); c.line_to(x - 2, 104)
    for x in (62, 75, 88): c.move_to(x, 78); c.line_to(x + 1, 92)
    p.line(6, 44, .4)


def helmet(c):
    p = pen(c, 42); c.move_to(-76, 34); c.curve_to(-80, -80, 80, -80, 76, 34); c.close_path(); p.lit(42, .75); c.move_to(-92, 38); c.curve_to(-40, 58, 40, 58, 92, 38); p.line(17, 36, .8)
    c.move_to(0, -50); c.line_to(0, 40); p.line(9, 34, .8, .9, under=False); oval(c, 0, -14, 30, 30); p.line(12, 210, .15); oval(c, 0, -14, 25, 25); p.lit(52, .35); p.shine(-8, -22, 14)


def heart_stone(hue, emblem):
    def paint(c):
        p = pen(c, hue)
        c.move_to(0, 80); c.curve_to(-112, 8, -86, -80, -38, -68); c.curve_to(-16, -64, -5, -48, 0, -34); c.curve_to(5, -48, 16, -64, 38, -68); c.curve_to(86, -80, 112, 8, 0, 80); p.lit(hue, .7, 6)
        c.move_to(-58, -40); c.curve_to(-72, -20, -62, 6, -48, 20); p.line(9, hue, .06, under=False); emblem(p); p.shine(36, -46, 16)
    return paint


def notebook(c):
    p = pen(c, 214); c.save(); c.rotate(-.10); c.rectangle(-60, -80, 124, 160); p.lit(214, .62); c.rectangle(-44, -66, 100, 132); p.lit(48, .10, 3)
    for y in range(5): c.move_to(-30, -46 + y * 22); c.line_to(40 - (y % 2) * 18, -46 + y * 22)
    p.line(4, 220, .5, .7, under=False)
    for y in range(6): c.new_sub_path(); c.arc(-60, -64 + y * 25, 9, .6, 5.2)
    p.line(5, 44, .4); star(c, 28, 40, 19, 8, 5); p.lit(46, .7); c.restore()


def basket(name):
    im = Image.new("RGBA", (320, 320))
    s, c = canvas(320); p = pen(c, 30); c.move_to(-72, 4); c.curve_to(-70, -104, 70, -104, 72, 4); p.line(12, 30, .6, .85); im.alpha_composite(picture(s))
    for k, x, y, size, turn in (("b14", 112, 142, 120, 12), ("b16", 206, 138, 92, 0), ("b13", 160, 118, 92, 0)): put(im, k, x, y, size, turn)
    s, c = canvas(320); p = pen(c, 30); c.move_to(-90, 2); c.line_to(90, 2); c.line_to(70, 84); c.line_to(-70, 84); c.close_path(); p.lit(32, .55); c.save(); c.move_to(-90, 2); c.line_to(90, 2); c.line_to(70, 84); c.line_to(-70, 84); c.close_path(); c.clip()
    for i in range(-4, 5): c.move_to(i * 22, 0); c.line_to(i * 17, 90)
    for i in range(1, 4): c.move_to(-90, i * 21); c.line_to(90, i * 21)
    p.line(5, 26, .7, .62, under=False); c.restore(); poly(c, [(-94, 0), (-10, 0), (-52, 46)]); p.lit(354, .6, 4); im.alpha_composite(picture(s))
    edge(im, 5).resize((160, 160), Image.LANCZOS).save(f"{L}{name}.webp", quality=94)


def tea(c):
    p = pen(c, 200); c.move_to(-60, -14); c.curve_to(-60, 72, 44, 72, 44, -14); c.close_path(); p.lit(200, .30); c.new_sub_path(); c.arc(50, 14, 23, -1.4, 1.7); p.line(11, 200, .30); oval(c, -8, -14, 53, 14); p.lit(34, .75); oval(c, -8, 68, 74, 13); p.lit(200, .25)
    for i, (x, y, r) in enumerate(((-34, -48, 13), (4, -64, 17), (30, -40, 10))): star(c, x, y, r, r * .42, 5); p.lit(48, .55, 3)
    star(c, -8, 28, 18, 8, 5); p.lit(46, .7, 3)


def candy(c):
    p = pen(c, 330)
    for q in (-1, 1): poly(c, [(q * 40, 0), (q * 88, -36), (q * 80, 0), (q * 88, 36)]); p.lit(330 if q < 0 else 200, .5)
    c.save(); c.rectangle(-60, -60, 60, 120); c.clip(); oval(c, 0, 0, 50, 44); p.lit(335, .62); c.restore(); c.save(); c.rectangle(0, -60, 60, 120); c.clip(); oval(c, 0, 0, 50, 44); p.lit(200, .6); c.restore()
    c.move_to(0, -44); c.line_to(0, 44); c.set_dash([8, 9]); c.set_line_width(5); c.set_source_rgb(1, 1, 1); c.stroke(); c.set_dash([]); p.shine(-20, -18, 14)


def scrap(c):
    c.save(); c.translate(168, 170); c.scale(.34, .34); doll(c, 0, 0, 1.0); c.restore(); c.save(); c.translate(168, 170); c.scale(.34, .34); c.set_dash([26, 22]); c.set_line_width(13); c.set_source_rgb(.86, .32, .42); c.move_to(352, -110); c.line_to(352, 8); c.move_to(-352, -110); c.line_to(-352, 8); c.stroke(); c.restore()


def handhold(c):
    for i, col in enumerate(((.95, .55, .66), (.52, .76, .95))):
        q = -1 if i == 0 else 1
        c.save(); c.translate(160 + q * 66, 176); c.scale(.24, .24); doll(c, 0, 0, 1.0); c.restore()


def goods():
    drawn("e0", half_heart(1)); drawn("e1", half_heart(-1)); drawn("e2", bracelet(352)); drawn("e3", bracelet(212))
    drawn("e4", earring("sun")); drawn("e5", earring("moon")); drawn("e11", earring("feather")); drawn("e6", ring(350, "left")); drawn("e7", ring(212, "right")); drawn("e10", ring(196, "wave"))
    drawn("e8", lucky); drawn("e9", scarf); drawn("e12", helmet)
    drawn("e20", heart_stone(196, lambda p: fish(p, 0, 4, .52, -.3, 28))); drawn("e21", heart_stone(44, lambda p: lantern(p, .56, 0, 2, 50))); drawn("e22", heart_stone(26, lambda p: feather(p, 0, 4, .60, .4, 200)))
    drawn("e23", heart_stone(140, lambda p: crystal(p, 0, 2, .56, .2, 192))); drawn("e24", heart_stone(316, lambda p: gem(p, 0, 2, .50, 200))); drawn("e25", heart_stone(256, lambda p: moon(p, 8, 2, .56, 0, 48)))
    drawn("e30", notebook); basket("e31")
    recolour(loot("d11"), [(0, 360, .12, 196, 1.0, 1.05)]).save(f"{L}e32.webp", quality=94)
    recolour(loot("d10"), [(0, 360, .12, 318, .85, 1.08)]).save(f"{L}e33.webp", quality=94)
    simple("e34", recolour(loot("b14"), [(0, 70, .1, 24, 1.05, .74)]), [("b29", 226, 236, 96, 10)])
    drawn("e35", tea); drawn("e36", candy); drawn("e40", scrap, 4)
    # what the chapters are looking for
    drawn("e41", handhold, 4)
    for k, hue in (("e42", 350), ("e43", 120), ("e44", 40), ("e45", 200), ("e46", 285), ("e47", 175), ("e48", 20), ("e49", 235)):
        im = tint(loot("e40"), hue, 1.0, 1.0, 2.0)
        a = np.array(im).astype(np.float32)
        m = (a[..., :3].min(2) > 178) & (a[..., 3] > 200)
        import colorsys
        col = np.array(colorsys.hsv_to_rgb(hue / 360, .46, 1.0), np.float32)
        a[..., :3][m] = a[..., :3][m] * col
        edge(Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA"), 3).save(f"{L}{k}.webp", quality=94)


if __name__ == "__main__":
    for n, b in HALF.items():
        half(f"{R}foe/{b}.webp", f"{R}foe/{n}.webp", n, n % 2 == 0)
    for n, b in KEEPERS.items():
        half(f"{R}boss/{b}.webp", f"{R}boss/{n}.webp", n, n % 2 == 0)
    middle()
    scissors()
    goods()
    print("done")
