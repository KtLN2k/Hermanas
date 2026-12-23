"""Pictures for the six who came later (src/realm/friends.gd): three outfits each, portraits, a weapon for every
set, and a picture for each of their powers.  Everything starts from pictures the game already has, and from cairo.
Run after book_three.py (needs Pillow, numpy, OpenCV and cairocffi):   python3 tools/paper/friends_two.py
"""
import colorsys, math, os, random, sys
import cairocffi as cairo
import cv2
import numpy as np
from PIL import Image, ImageFilter

sys.path.append(os.path.dirname(__file__))
from book_two import edge
from book_three import canvas, picture, fill, crown, INK

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
R = OUT + "/art/realm/"
TAU = 2 * math.pi


# ------------------------------------------------------------------ clothes
def recolour(im, rules):
    """rules: (hue from, hue to, least saturation, new hue, saturation x, value x[, saturation +]); hues in degrees"""
    a = np.array(im.convert("RGBA"))
    hsv = cv2.cvtColor(a[..., :3].astype(np.float32) / 255, cv2.COLOR_RGB2HSV)
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    done = np.zeros(h.shape, bool)
    out = a[..., :3].astype(np.float32) / 255
    for r in rules:
        lo, hi, least, to, ks, kv = r[:6]
        plus = r[6] if len(r) > 6 else 0
        m = ((h >= lo) & (h <= hi) if lo <= hi else (h >= lo) | (h <= hi)) & (s >= least) & (v > .10) & ~done
        new = np.dstack([np.full(h.shape, to % 360, np.float32), np.clip(s * ks + plus, 0, 1), np.clip(v * kv, 0, 1)]).astype(np.float32)
        k = (np.minimum(1, (s - least) / .09 + .3) * m)[..., None]
        out = out * (1 - k) + cv2.cvtColor(new, cv2.COLOR_HSV2RGB) * k
        done |= m
    return Image.fromarray(np.dstack([(out * 255).round().astype(np.uint8), a[..., 3]]), "RGBA")


BLUE, RED, VIOLET, GREEN, GOLD = (185, 255, .14), (335, 14, .50), (256, 330, .14), (62, 175, .14), (30, 56, .42)
LOOKS = {
    7: (8, [[(170, 262, .10, 182, 1.0, 1.10, .24)], [(170, 262, .10, 8, 1.0, 1.25, .30)], [(170, 262, .10, 262, 1.0, 1.15, .22)]]),
    8: (3, [[(335, 14, .5, 42, .92, 1.42)], [(335, 14, .5, 196, .72, 1.12)], [(335, 14, .5, 282, .62, 1.10)]]),
    9: (13, [[(335, 14, .5, 206, .85, 1.0)], [(335, 14, .5, 140, .8, .9)], [(335, 14, .5, 268, .75, .95)]]),
    10: (10, [[(55, 180, .06, 212, 1.2, 1.25, .28)], [(55, 180, .06, 150, 1.3, 1.25, .28)], [(55, 180, .06, 276, 1.2, 1.35, .28)]]),
    11: (5, [[(256, 330, .14, 318, .95, 1.18)], [(256, 330, .14, 172, .9, 1.05)], [(256, 330, .14, 222, 1.0, 1.08)]]),
}
FACE = {7: (.20, .0, .80, .50), 8: (.12, .0, .78, .52), 9: (.10, .0, .72, .50), 10: (.12, .0, .80, .56), 11: (.14, .0, .80, .50), 12: (.16, .10, .84, .92)}
BACK = {7: (185, 224, 238), 8: (248, 226, 176), 9: (236, 211, 180), 10: (220, 205, 185), 11: (233, 201, 232), 12: (207, 196, 242)}


def stars(im, look):
    """Laila: the same small shadow. Later he wears a scarf, and in the end a sky of his own."""
    if look == 0:
        return im
    w, h = im.size
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    c = cairo.Context(s)
    rnd = random.Random(4)
    for i in range(26 if look == 2 else 11):
        x, y, r = rnd.uniform(.12, .88) * w, rnd.uniform(.25, .80) * h, rnd.uniform(2.2, 5.4)
        if math.hypot(x - w * .5, y - h * .53) < 36:
            continue
        star(c, x, y, r, r * .42, 4)
        c.set_source_rgba(1, .90, .55, .95)
        c.fill()
    b = np.frombuffer(s.get_data(), np.uint8).reshape(h, w, 4).astype(np.float32)
    a = b[..., 3:4]
    rgb = np.where(a > 0, b[..., :3][..., ::-1] * 255 / np.maximum(a, 1), 0)
    top = np.concatenate([rgb, np.minimum(a, np.array(im.getchannel("A"), np.float32)[..., None])], 2)
    im = im.copy()
    im.alpha_composite(Image.fromarray(top.clip(0, 255).astype(np.uint8), "RGBA"))
    return im


def friends():
    for h, (npc, looks) in LOOKS.items():
        for k, rules in enumerate(looks):
            recolour(Image.open(f"{R}npc/{npc}.webp"), rules).save(f"{R}friend/{h}_{k}.webp", quality=95)
    shade = Image.open(f"{R}npc/shade.webp").convert("RGBA")
    for k, rules in enumerate([[], [(200, 330, .1, 232, 1.0, 1.05)], [(200, 330, .1, 262, .85, 1.35)]]):
        q = stars(recolour(shade, rules), k)
        z = min(312 / q.width, 312 / q.height)
        q = q.resize((round(q.width * z), round(q.height * z)), Image.LANCZOS)
        im = Image.new("RGBA", (320, 320))
        im.alpha_composite(q, ((320 - q.width) // 2, 316 - q.height - 26))
        im.save(f"{R}friend/12_{k}.webp", quality=95)
    for h, box in FACE.items():
        for k in range(3):
            im = Image.open(f"{R}friend/{h}_{k}.webp").convert("RGBA")
            b = im.getbbox()
            W, H = b[2] - b[0], b[3] - b[1]
            s = max((box[2] - box[0]) * W, (box[3] - box[1]) * H)
            cx = b[0] + W * (box[0] + box[2]) / 2
            y = b[1] + H * box[1] - s * .03
            q = im.crop((int(cx - s / 2), int(y), int(cx + s / 2), int(y + s))).resize((256, 256), Image.LANCZOS)
            bg = Image.new("RGBA", q.size, BACK[h] + (255,))
            bg.alpha_composite(q)
            bg.convert("RGB").save(f"{OUT}/art/paper/face_{h}{'' if k == 0 else '_%d' % k}.png")


# ------------------------------------------------------------------ shapes
def star(c, x, y, r, r2, n=5, turn=-math.pi / 2):
    for i in range(n * 2):
        a = turn + i * math.pi / n
        q = r if i % 2 == 0 else r2
        (c.move_to if i == 0 else c.line_to)(x + q * math.cos(a), y + q * math.sin(a))
    c.close_path()


def poly(c, pts):
    for i, p in enumerate(pts):
        (c.move_to if i == 0 else c.line_to)(*p)
    c.close_path()


def oval(c, x, y, rx, ry, turn=0):
    c.save(); c.translate(x, y); c.rotate(turn); c.scale(rx, ry); c.new_sub_path(); c.arc(0, 0, 1, 0, TAU); c.restore()


class Pen:
    """Draws in a square from -100 to 100 with one family of light: lit(), dark lines and highlights."""

    def __init__(self, c, hue, hue2):
        self.c, self.a, self.b = c, hue, hue2

    def col(self, hue, s, v):
        return colorsys.hsv_to_rgb((hue % 360) / 360, s, v)

    def lit(self, hue=None, s=.62, line=4, deep=.55, top=-80, low=80):
        hue = self.a if hue is None else hue
        g = cairo.LinearGradient(-40, top, 40, low)
        g.add_color_stop_rgb(0, *self.col(hue, s * .22, 1))
        g.add_color_stop_rgb(.45, *self.col(hue, s, 1))
        g.add_color_stop_rgb(1, *self.col(hue + 8, min(1, s * 1.25), deep))
        self.c.set_source(g)
        self.c.fill_preserve()
        self.c.set_line_width(line)
        self.c.set_source_rgb(*self.col(hue + 10, .8, .24))
        self.c.stroke()

    def line(self, w, hue=None, s=.5, v=1.0, under=True):
        hue = self.a if hue is None else hue
        if under:
            self.c.set_line_width(w + 6); self.c.set_source_rgb(*self.col(hue + 10, .8, .22)); self.c.stroke_preserve()
        self.c.set_line_width(w); self.c.set_source_rgb(*self.col(hue, s, v)); self.c.stroke()

    def shine(self, x, y, r=9):
        star(self.c, x, y, r, r * .22, 4); self.c.set_source_rgba(1, 1, 1, .96); self.c.fill()


def fish(p, x=0, y=0, k=1.0, turn=0, hue=None):
    c = p.c; c.save(); c.translate(x, y); c.rotate(turn); c.scale(k, k)
    c.move_to(-62, 0); c.curve_to(-40, -46, 20, -44, 44, -6); c.line_to(78, -36); c.curve_to(68, -8, 68, 8, 78, 36); c.line_to(44, 8); c.curve_to(20, 44, -40, 46, -62, 0); c.close_path(); p.lit(hue)
    c.move_to(-26, -27); c.curve_to(-14, -10, -14, 10, -26, 27); p.line(4, hue, .3, under=False)
    c.arc(-42, -8, 6, 0, TAU); c.set_source_rgb(.06, .06, .16); c.fill(); c.arc(-44, -10, 2, 0, TAU); c.set_source_rgb(1, 1, 1); c.fill(); c.restore()


def hook(p, x=0, y=0, k=1.0, turn=0):
    c = p.c; c.save(); c.translate(x, y); c.rotate(turn); c.scale(k, k)
    c.move_to(18, -74); c.line_to(18, 24); c.curve_to(18, 76, -52, 76, -52, 22); p.line(13, 45, .35)
    poly(c, [(-52, 6), (-70, 36), (-38, 30)]); p.lit(45, .4)
    c.new_sub_path(); c.arc(18, -80, 10, 0, TAU); p.line(7, 45, .35); c.restore()


def net(p):
    c = p.c
    c.move_to(-78, -50); c.curve_to(-60, 84, 60, 84, 78, -50); c.close_path(); c.save(); c.clip_preserve(); c.new_path()
    for i in range(-8, 9):
        c.move_to(i * 24 - 90, -60); c.line_to(i * 24 + 60, 90); c.move_to(i * 24 + 90, -60); c.line_to(i * 24 - 60, 90)
    p.line(4, None, .35, under=False); c.restore(); c.new_path()
    c.move_to(-78, -50); c.curve_to(-60, 84, 60, 84, 78, -50); p.line(7, 40, .45)
    c.move_to(-84, -52); c.line_to(84, -52); p.line(11, 34, .55)
    for i in range(5): oval(c, -72 + i * 36, -52, 9, 9); p.lit(12, .7, 3)


def wave(p, k=1.0, y=0):
    c = p.c; c.save(); c.translate(0, y); c.scale(k, k)
    c.move_to(-90, 62); c.curve_to(-60, 40, -56, -70, 22, -66); c.curve_to(70, -62, 78, -10, 44, 4); c.curve_to(52, -26, 26, -36, 12, -18); c.curve_to(-6, 8, 30, 50, 90, 62); c.close_path(); p.lit()
    c.move_to(-60, 54); c.curve_to(-34, 20, -30, -34, 14, -44); p.line(5, None, .12, under=False)
    for x, yy, r in ((60, -44, 8), (78, -22, 5), (38, -84, 6), (74, 20, 6)): oval(c, x, yy, r, r); p.lit(None, .3, 2)
    c.restore()


def swirl(p, hue=None):
    c = p.c
    for i in range(4):
        c.save(); c.rotate(i * math.pi / 2); c.move_to(0, -8); c.curve_to(30, -50, 78, -36, 80, 14); c.curve_to(62, -14, 34, -18, 8, 2); c.close_path(); p.lit(hue); c.restore()


def boat(p):
    c = p.c; c.move_to(-84, 34); c.curve_to(-60, -58, 60, -58, 84, 34); c.close_path(); p.lit(30, .62)
    for q in (.5, .78): c.save(); c.scale(q, 1); c.move_to(-84, 34); c.curve_to(-60, -58, 60, -58, 84, 34); c.restore(); p.line(3, 24, .7, .5, under=False)
    c.move_to(-92, 36); c.line_to(92, 36); p.line(9, 36, .5); c.move_to(-80, 60); c.curve_to(-50, 46, -30, 74, 0, 60); c.curve_to(30, 46, 50, 74, 80, 60); p.line(7, 200, .5)


def drop(p, x, y, k=1.0, hue=None, turn=0):
    c = p.c; c.save(); c.translate(x, y); c.rotate(turn); c.scale(k, k); c.move_to(0, -44); c.curve_to(10, -14, 32, 0, 30, 22); c.curve_to(26, 52, -26, 52, -30, 22); c.curve_to(-32, 0, -10, -14, 0, -44); p.lit(hue); oval(c, -11, 18, 5, 10, .4); c.set_source_rgba(1, 1, 1, .8); c.fill(); c.restore()


def whale(p):
    c = p.c; c.move_to(-84, 6); c.curve_to(-80, -60, 30, -62, 50, 4); c.curve_to(58, 24, 70, 4, 62, -22); c.curve_to(74, -40, 80, -30, 84, -20); c.curve_to(98, -30, 100, -20, 88, -6); c.curve_to(86, 60, -20, 66, -56, 54); c.curve_to(-80, 44, -86, 26, -84, 6); p.lit()
    c.move_to(-82, 20); c.curve_to(-50, 40, -10, 36, 14, 24); p.line(4, None, .12, under=False)
    c.arc(-56, -4, 6, 0, TAU); c.set_source_rgb(.05, .05, .15); c.fill()
    for s in (-1, 1): c.move_to(-26, -52); c.curve_to(-26, -78, -26 + s * 26, -92, -26 + s * 36, -70); p.line(6, None, .2)


def hourglass(p):
    c = p.c
    c.move_to(-40, -62); c.curve_to(-40, -20, -8, -14, -8, 0); c.curve_to(-8, 14, -40, 20, -40, 62); c.line_to(40, 62); c.curve_to(40, 20, 8, 14, 8, 0); c.curve_to(8, -14, 40, -20, 40, -62); c.close_path(); p.lit(None, .35)
    poly(c, [(-30, 58), (30, 58), (0, 24)]); p.lit(44, .7, 3); poly(c, [(-24, -34), (24, -34), (0, -8)]); p.lit(44, .7, 3)
    for y in (-68, 68): c.move_to(-52, y); c.line_to(52, y); p.line(14, 32, .6)


def lantern(p, k=1.0, x=0, y=0, hue=44):
    c = p.c; c.save(); c.translate(x, y); c.scale(k, k)
    c.new_sub_path(); c.arc(0, -66, 20, math.pi, TAU); p.line(8, 34, .55)
    poly(c, [(-34, -48), (34, -48), (20, -68), (-20, -68)]); p.lit(34, .6)
    c.move_to(-34, -46); c.curve_to(-54, -10, -54, 24, -34, 52); c.line_to(34, 52); c.curve_to(54, 24, 54, -10, 34, -46); c.close_path(); p.lit(hue, .5)
    c.move_to(0, 38); c.curve_to(-26, 22, -12, -4, 0, -28); c.curve_to(10, -4, 26, 20, 0, 38); p.lit(20, .8, 3)
    for q in (-20, 20): c.move_to(q, -46); c.curve_to(q * 1.7, -10, q * 1.7, 24, q, 52); p.line(4, 34, .6, .75, under=False)
    poly(c, [(-42, 52), (42, 52), (34, 72), (-34, 72)]); p.lit(34, .6); c.restore()


def moth(p, x=0, y=0, k=1.0, turn=0, hue=None):
    c = p.c; c.save(); c.translate(x, y); c.rotate(turn); c.scale(k, k)
    for s in (-1, 1):
        c.save(); c.scale(s, 1); c.move_to(4, -10); c.curve_to(30, -70, 92, -66, 84, -18); c.curve_to(80, 8, 40, 14, 4, 8); c.close_path(); p.lit(hue)
        c.move_to(4, 8); c.curve_to(40, 10, 66, 34, 50, 60); c.curve_to(34, 74, 12, 46, 4, 16); c.close_path(); p.lit(hue, .5)
        oval(c, 54, -28, 11, 11); p.lit(18, .7, 3); c.move_to(4, -30); c.curve_to(10, -52, 22, -58, 30, -56); p.line(4, 34, .5, under=False); c.restore()
    oval(c, 0, 4, 9, 36); p.lit(30, .6); c.restore()


def eye(p, hue=None):
    c = p.c; c.move_to(-86, 0); c.curve_to(-44, -62, 44, -62, 86, 0); c.curve_to(44, 62, -44, 62, -86, 0); c.close_path(); p.lit(45, .16)
    oval(c, 0, 0, 38, 38); p.lit(hue, .8); oval(c, 0, 0, 17, 17); c.set_source_rgb(.05, .04, .14); c.fill(); p.shine(-13, -14, 13)


def path_light(p):
    c = p.c; c.move_to(-26, 84); c.curve_to(-70, 30, 30, 10, -8, -30); c.curve_to(-20, -50, 0, -64, 8, -74); c.line_to(18, -74); c.curve_to(16, -56, 14, -48, 26, -30); c.curve_to(76, 20, -6, 40, 42, 84); c.close_path(); p.lit(44, .5)
    lantern(p, .30, 62, -14); lantern(p, .24, -48, -40); lantern(p, .38, -66, 42)


def dome(p, hue=None):
    c = p.c; c.move_to(-84, 52); c.curve_to(-84, -92, 84, -92, 84, 52); c.close_path()
    g = cairo.RadialGradient(0, 0, 6, 0, 0, 100); h = p.a if hue is None else hue
    g.add_color_stop_rgba(0, *p.col(h, .3, 1), .10); g.add_color_stop_rgba(.75, *p.col(h, .55, 1), .35); g.add_color_stop_rgba(1, *p.col(h, .35, 1), .9)
    c.set_source(g); c.fill_preserve(); p.line(6, h, .30); oval(c, 0, 54, 86, 15); p.line(6, h, .45)
    c.move_to(-60, 4); c.curve_to(-52, -38, -30, -50, -14, -54); p.line(7, h, .05, under=False)


def feather(p, x=0, y=0, k=1.0, turn=0, hue=None):
    c = p.c; c.save(); c.translate(x, y); c.rotate(turn); c.scale(k, k)
    c.move_to(0, 84); c.curve_to(-6, 40, -40, 20, -30, -28); c.curve_to(-22, -64, 6, -82, 18, -88); c.curve_to(34, -40, 34, 10, 6, 50); c.close_path(); p.lit(hue)
    c.move_to(0, 88); c.curve_to(2, 20, 4, -30, 16, -80); p.line(4, hue, .15, under=False)
    for q in (-30, 0, 24): c.move_to(3, q + 14); c.line_to(-26, q - 4); c.move_to(4, q + 10); c.line_to(26, q - 12)
    p.line(3, hue, .8, .55, under=False); c.restore()


def falcon(p, k=1.0, x=0, y=0, turn=0, hue=None):
    c = p.c; c.save(); c.translate(x, y); c.rotate(turn); c.scale(k, k)
    for s in (-1, 1):
        c.save(); c.scale(s, 1); c.move_to(6, -8); c.curve_to(30, -56, 70, -60, 96, -44); c.line_to(82, -30); c.line_to(90, -14); c.line_to(70, -8); c.line_to(72, 8); c.line_to(50, 8); c.line_to(44, 22); c.curve_to(26, 22, 14, 16, 6, 10); c.close_path(); p.lit(hue); c.restore()
    c.move_to(0, -44); c.curve_to(22, -40, 20, -10, 14, 24); c.line_to(24, 66); c.line_to(0, 54); c.line_to(-24, 66); c.line_to(-14, 24); c.curve_to(-20, -10, -22, -40, 0, -44); p.lit(hue, .5)
    poly(c, [(-7, -36), (7, -36), (0, -20)]); p.lit(44, .8, 3); c.restore()


def claws(p):
    c = p.c
    for i in range(3):
        c.save(); c.translate(-44 + i * 40, 0); c.rotate(.24); c.move_to(-10, -80); c.curve_to(18, -40, 20, 30, -8, 84); c.curve_to(0, 30, -4, -30, -10, -80); p.lit(None, .4); c.restore()


def speech(p):
    c = p.c; c.move_to(-72, -58); c.line_to(72, -58); c.curve_to(92, -58, 92, 26, 72, 26); c.line_to(6, 26); c.line_to(-34, 70); c.line_to(-30, 26); c.line_to(-72, 26); c.curve_to(-92, 26, -92, -58, -72, -58); p.lit(45, .22)
    poly(c, [(-40, 8), (-46, -36), (-20, -14), (0, -44), (20, -14), (46, -36), (40, 8)]); p.lit(44, .8)


def pickaxe(p, x=0, y=0, k=1.0, turn=.7):
    c = p.c; c.save(); c.translate(x, y); c.rotate(turn); c.scale(k, k)
    c.move_to(0, -56); c.line_to(0, 88); p.line(15, 28, .6, .85)
    c.move_to(-86, -22); c.curve_to(-50, -70, 50, -70, 86, -22); c.curve_to(44, -44, -44, -44, -86, -22); c.close_path(); p.lit(None, .35)
    poly(c, [(-15, -72), (15, -72), (18, -36), (-18, -36)]); p.lit(40, .6); c.restore()


def rock(p, x=0, y=0, k=1.0, hue=30, s=.25):
    c = p.c; c.save(); c.translate(x, y); c.scale(k, k); poly(c, [(-70, 48), (-82, 4), (-46, -46), (6, -62), (58, -40), (82, 10), (64, 50)]); p.lit(hue, s)
    c.move_to(-46, -46); c.line_to(-14, -10); c.line_to(6, -62); c.move_to(-14, -10); c.line_to(-22, 48); c.move_to(-14, -10); c.line_to(82, 10); p.line(4, hue, s * 1.6, .5, under=False); c.restore()


def crack(p):
    rock(p, 0, 6, 1.1); c = p.c; c.move_to(-6, -62); c.line_to(12, -28); c.line_to(-14, -2); c.line_to(16, 22); c.line_to(-4, 60); p.line(11, 44, .5); c.move_to(12, -28); c.line_to(40, -18); c.move_to(-14, -2); c.line_to(-44, 10); p.line(6, 44, .5)


def quake(p):
    c = p.c
    for i in range(3): oval(c, 0, 46, 88 - i * 26, 24 - i * 7); p.line(6, None, .5)
    for x, y, k in ((-40, -10, .30), (24, -36, .42), (56, 8, .24), (-8, 14, .26)): rock(p, x, y, k)


def crystal(p, x=0, y=0, k=1.0, turn=0, hue=None):
    c = p.c; c.save(); c.translate(x, y); c.rotate(turn); c.scale(k, k); poly(c, [(0, -88), (34, -46), (28, 60), (0, 84), (-28, 60), (-34, -46)]); p.lit(hue)
    c.move_to(0, -88); c.line_to(-8, -40); c.line_to(-4, 84); c.move_to(-34, -46); c.line_to(-8, -40); c.line_to(34, -46); p.line(4, hue, .12, under=False); c.restore()


def pot(p):
    c = p.c
    for i in range(3): c.move_to(-30 + i * 30, -44); c.curve_to(-46 + i * 30, -62, -14 + i * 30, -72, -30 + i * 30, -92); p.line(6, 40, .15)
    c.move_to(-66, -22); c.curve_to(-78, 62, 78, 62, 66, -22); c.close_path(); p.lit(None, .7); oval(c, 0, -22, 70, 17); p.lit(26, .8); c.move_to(-72, -4); c.curve_to(-100, 0, -96, 28, -68, 24); c.move_to(72, -4); c.curve_to(100, 0, 96, 28, 68, 24); p.line(8, None, .5, .8)


def rocket(p):
    c = p.c; c.save(); c.rotate(.5); poly(c, [(-17, -44), (17, -44), (17, 42), (-17, 42)]); p.lit(0, .75); poly(c, [(-28, -42), (28, -42), (0, -88)]); p.lit(44, .8)
    for y in (-24, 4): c.move_to(-17, y + 16); c.line_to(17, y); p.line(7, 48, .3, under=False)
    c.move_to(-12, 44); c.curve_to(-22, 66, -4, 74, 0, 94); c.curve_to(6, 74, 22, 66, 12, 44); c.close_path(); p.lit(30, .85); c.restore()
    for a in range(7): star(c, 62 * math.cos(a) - 6, -10 + 70 * math.sin(a), 8, 3, 4); p.lit(48, .4, 2)


def cave(p):
    c = p.c; c.move_to(-88, 66); c.curve_to(-92, -84, 92, -84, 88, 66); c.close_path(); p.lit(28, .34); c.move_to(-42, 66); c.curve_to(-46, -26, 46, -26, 42, 66); c.close_path(); c.set_source_rgb(.10, .05, .16); c.fill_preserve(); p.line(5, 28, .5, .5, under=False); p_l = Pen(c, 44, 44); lantern(p_l, .40, 0, 34)


def mountain(p, face=True):
    c = p.c; poly(c, [(-94, 70), (-40, -30), (-18, -8), (14, -80), (94, 70)]); p.lit(None, .45); poly(c, [(14, -80), (36, -40), (18, -48), (6, -34), (-4, -42)]); p.lit(200, .08, 3)
    if face:
        for x in (-8, 28): c.arc(x, 18, 7, 0, TAU); c.set_source_rgb(.08, .05, .12); c.fill()
        c.move_to(-4, 40); c.curve_to(6, 48, 18, 48, 28, 40); p.line(5, 20, .6, .3, under=False)


def gem(p, x=0, y=0, k=1.0, hue=None, turn=0):
    c = p.c; c.save(); c.translate(x, y); c.rotate(turn); c.scale(k, k); poly(c, [(-44, -50), (44, -50), (78, -12), (0, 74), (-78, -12)]); p.lit(hue)
    for a, b in (((-78, -12), (78, -12)), ((-44, -50), (-26, -12)), ((44, -50), (26, -12)), ((-26, -12), (0, 74)), ((26, -12), (0, 74)), ((-26, -12), (0, -50)), ((26, -12), (0, -50))): c.move_to(*a); c.line_to(*b)
    p.line(4, hue, .10, under=False); p.shine(-34, -30, 15); c.restore()


def lens(p, inside=None):
    c = p.c; c.move_to(34, 36); c.line_to(82, 84); p.line(20, 30, .6, .85); oval(c, -10, -12, 58, 58); c.set_source_rgba(*p.col(200, .25, 1), .30); c.fill()
    if inside: inside()
    oval(c, -10, -12, 58, 58); p.line(13, 42, .6); c.move_to(-50, -28); c.curve_to(-42, -50, -28, -56, -14, -58); p.line(6, 200, .04, under=False)


def prism(p):
    c = p.c; c.move_to(-96, 30); c.line_to(-26, 2); p.line(9, 50, .10)
    for i, h in enumerate((0, 28, 52, 120, 190, 230, 280)): c.move_to(22, -6 + i * 3); c.line_to(96, -52 + i * 17); p.line(9, h, .72, under=False)
    poly(c, [(0, -70), (62, 46), (-62, 46)]); p.lit(None, .22); c.move_to(0, -70); c.line_to(-14, 46); p.line(4, None, .05, under=False)


def coins(p):
    c = p.c
    for x, y in ((-34, 44), (26, 50), (-2, 22), (-30, -4), (34, 4), (4, -34)): oval(c, x, y, 34, 24); p.lit(44, .75); oval(c, x, y - 2, 21, 13); p.line(3, 40, .8, .7, under=False)
    p.shine(20, -52, 16)


def halo(p, n=8):
    c = p.c
    for i in range(n):
        a = i * TAU / n; c.move_to(66 * math.cos(a), 66 * math.sin(a)); c.line_to(90 * math.cos(a), 90 * math.sin(a))
    p.line(7, p.b, .3)


def chest(p):
    c = p.c; gem(p, -26, -34, .34, 340, -.3); gem(p, 24, -40, .38, 210, .2); gem(p, 0, -58, .34, 140)
    c.move_to(-70, -18); c.line_to(70, -18); c.line_to(62, 62); c.line_to(-62, 62); c.close_path(); p.lit(26, .65); c.move_to(-68, 6); c.line_to(68, 6); p.line(8, 44, .65); poly(c, [(-13, -4), (13, -4), (13, 26), (-13, 26)]); p.lit(44, .7)


def heart(p, x=0, y=0, k=1.0, hue=None):
    c = p.c; c.save(); c.translate(x, y); c.scale(k, k); c.move_to(0, 66); c.curve_to(-96, 4, -72, -70, -32, -60); c.curve_to(-14, -56, -4, -42, 0, -30); c.curve_to(4, -42, 14, -56, 32, -60); c.curve_to(72, -70, 96, 4, 0, 66); p.lit(hue); c.restore()


def shade(p, x=0, y=0, k=1.0, hue=None, face=True, s=.6):
    c = p.c; c.save(); c.translate(x, y); c.scale(k, k)
    for q in (-1, 1):
        c.save(); c.scale(q, 1); c.move_to(30, -6); c.curve_to(56, -52, 84, -46, 96, -30); c.curve_to(94, 6, 70, 26, 36, 22); c.close_path(); p.lit(hue, s * .8); c.restore()
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5; r = 62 if i % 2 == 0 else 36; (c.move_to if i == 0 else c.line_to)(r * math.cos(a), 6 + r * math.sin(a))
    c.close_path(); c.set_line_join(cairo.LINE_JOIN_ROUND); p.lit(hue, s)
    if face:
        for q in (-13, 13): oval(c, q, 2, 6, 8); c.set_source_rgb(1, 1, 1); c.fill(); oval(c, q, 3, 3, 5); c.set_source_rgb(.10, .06, .25); c.fill()
        c.move_to(-7, 18); c.curve_to(-3, 24, 3, 24, 7, 18); p.line(4, 260, .1, under=False)
    c.restore()


def moon(p, x=0, y=0, k=1.0, turn=0, hue=None):
    c = p.c; c.save(); c.translate(x, y); c.rotate(turn); c.scale(k, k); c.move_to(24, -74); c.curve_to(-92, -70, -92, 70, 24, 74); c.curve_to(-34, 40, -34, -40, 24, -74); p.lit(hue, .45); c.restore()


def zed(p, x, y, k):
    c = p.c; c.save(); c.translate(x, y); c.scale(k, k); c.move_to(-18, -20); c.line_to(18, -20); c.line_to(-18, 20); c.line_to(18, 20); p.line(10, 48, .25); c.restore()


def cloak(p):
    c = p.c; c.move_to(0, -78); c.curve_to(50, -70, 40, -26, 44, 0); c.curve_to(52, 40, 74, 52, 66, 74); c.curve_to(30, 58, -30, 58, -66, 74); c.curve_to(-74, 52, -52, 40, -44, 0); c.curve_to(-40, -26, -50, -70, 0, -78); p.lit(None, .7); oval(c, 0, -28, 25, 30); c.set_source_rgb(.10, .05, .22); c.fill()
    for q in (-9, 9): oval(c, q, -26, 4.5, 7); c.set_source_rgb(1, .93, .6); c.fill()


def ten(p):
    c = p.c
    for i in range(10):
        a = -math.pi / 2 + i * TAU / 10; star(c, 66 * math.cos(a), 66 * math.sin(a), 17 - i * .6, 7, 5); p.lit(48 if i < 9 else 330, .55, 3)
    moon(p, 6, 0, .42)


def quilt(p):
    c = p.c; c.move_to(-80, -44); c.curve_to(-40, -64, 40, -24, 80, -44); c.line_to(80, 50); c.curve_to(40, 70, -40, 30, -80, 50); c.close_path(); p.lit(None, .7)
    for i in range(3):
        for j in range(2): star(c, -48 + i * 48, -14 + j * 40 + (4 if i == 1 else 0), 13, 5, 5); p.lit(48, .5, 2)


def half(p):
    shade(p, 0, 0, 1.05); c = p.c; c.save(); c.rectangle(8, -100, 100, 200); c.clip(); c.set_operator(cairo.OPERATOR_CLEAR); c.paint(); c.set_operator(cairo.OPERATOR_OVER); c.restore()
    c.save(); c.rectangle(8, -100, 100, 200); c.clip(); c.set_dash([9, 9])
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5; r = 65 if i % 2 == 0 else 38; (c.move_to if i == 0 else c.line_to)(r * math.cos(a), 6 + r * math.sin(a))
    c.close_path(); c.set_line_width(6); c.set_source_rgb(.9, .86, 1); c.stroke(); c.restore()


def fall(p):
    c = p.c; c.move_to(86, -88); c.line_to(-8, 26); c.line_to(-34, 2); c.close_path(); g = cairo.LinearGradient(86, -88, -20, 14); g.add_color_stop_rgba(0, *p.col(p.b, .4, 1), 0); g.add_color_stop_rgba(1, *p.col(p.b, .5, 1), .95); c.set_source(g); c.fill(); star(c, -28, 24, 52, 23, 5, -1.2); p.lit(46, .6); p.shine(-42, 6, 15)


def cloudlet(p, x, y, k, hue=None):
    c = p.c; c.save(); c.translate(x, y); c.scale(k, k); c.move_to(-60, 26); c.curve_to(-92, 20, -76, -24, -44, -16); c.curve_to(-40, -56, 18, -58, 26, -22); c.curve_to(64, -34, 86, 18, 54, 26); c.close_path(); p.lit(hue, .35); c.restore()


def many(f, spots):
    for q in spots: f(*q)


def whistle(p, k=1.0):
    c = p.c; c.save(); c.scale(k, k); c.move_to(-84, -34); c.line_to(18, -34); c.curve_to(76, -34, 76, 54, 22, 54); c.curve_to(-18, 54, -30, 20, -26, 0); c.line_to(-84, 0); c.close_path(); p.lit(44, .7); oval(c, 22, 10, 21, 21); c.set_source_rgb(.22, .10, .10); c.fill(); oval(c, 22, 14, 10, 10); p.lit(None, .7, 2); poly(c, [(-44, -34), (-22, -34), (-30, -16), (-44, -16)]); c.set_source_rgb(.22, .10, .10); c.fill()
    c.new_sub_path(); c.arc(76, -30, 12, 0, TAU); p.line(6, 44, .5); c.restore()


# hue of the frame's light, second hue, and one drawing for each of the thirteen powers
ICONS = {
    7: (196, 160, [
        lambda p: (hook(p, 6, 4, .95), p.shine(-40, -40)), net, wave, lambda p: (halo(p), fish(p, 0, 0, .95, -.35, 28)), lambda p: (hook(p, -34, -20, .55, .5), fish(p, 26, 26, .72, -.7)), boat,
        lambda p: many(lambda *q: drop(p, *q), [(-40, -26, .7), (6, 20, 1.0), (48, -30, .62), (-46, 46, .5)]), lambda p: many(lambda *q: hook(p, *q), [(-54, 0, .58, .25), (0, -14, .62, 0), (54, 0, .58, -.25)]),
        swirl, lambda p: (halo(p, 12), hourglass(p)), whale, lambda p: (wave(p, 1.06), fish(p, 44, 52, .30, .4, 28)), None]),
    8: (44, 24, [
        lambda p: (halo(p, 10), star(p.c, 0, 0, 50, 21, 4), p.lit(46, .55), p.shine(0, 0, 26)), lambda p: (lantern(p, .82, -14, 0), moon(p, 62, -44, .32)), lambda p: (halo(p, 12), moth(p, 0, 2, .74)), lambda p: (lantern(p, .98, 0, 4, 28)),
        eye, path_light, lambda p: many(lambda *q: moth(p, *q), [(-42, 26, .44, -.3), (42, 14, .46, .3), (0, -44, .42, 0)]), lambda p: (dome(p, 26), lantern(p, .5, 0, 14)),
        lambda p: many(lambda x, y, r, h: (star(p.c, x, y, r, r * .42, 5), p.lit(h, .55)), [(0, 0, 44, 46), (-54, -34, 20, 30), (54, -30, 18, 54), (46, 46, 20, 30), (-46, 48, 17, 54)]),
        lambda p: many(lambda *q: lantern(p, *q), [(.44, -52, -24), (.56, 4, 14), (.40, 56, -30), (.30, -46, 54), (.30, 54, 48)]), lambda p: (heart(p, 0, 6, 1.0, 40), lantern(p, .5, 0, 2)), lambda p: (halo(p, 16), oval(p.c, 0, 0, 50, 50), p.lit(48, .6), moth(p, 0, 4, .42, 0, 26)), None]),
    9: (30, 200, [
        lambda p: whistle(p, .92), lambda p: eye(p, 38), lambda p: many(lambda *q: feather(p, *q), [(-46, 8, .72, -.4), (0, -4, .82, 0), (46, 8, .72, .4)]), speech, lambda p: (falcon(p, .92, 0, 6, math.pi - .5), p.shine(48, -56, 16)),
        lambda p: swirl(p, 38), lambda p: (falcon(p, .95, 0, -10, 0, 262), moon(p, 58, 50, .32, .4, 48)), claws, lambda p: many(lambda *q: falcon(p, *q), [(.46, -44, -34), (.62, 14, 10), (.38, 56, -46), (.34, -48, 46)]),
        lambda p: (dome(p, 200), falcon(p, .56, 0, 6)), lambda p: (halo(p, 12), poly(p.c, [(-60, 44), (-72, -36), (-34, -4), (0, -62), (34, -4), (72, -36), (60, 44)]), p.lit(44, .8), many(lambda x, h: gem(p, x, 26, .17, h), [(-32, 350), (0, 200), (32, 140)])), lambda p: (swirl(p, 200), falcon(p, .74, 0, 0, 0, 30)), None]),
    10: (32, 140, [
        lambda p: pickaxe(p, 0, 0, .98), lambda p: (rock(p, 0, 8, 1.12), many(lambda x: (p.c.arc(x, 4, 7, 0, TAU), p.c.set_source_rgb(.1, .06, .1), p.c.fill()), [(-12,), (24,)])), quake, lambda p: (halo(p, 10), oval(p.c, 0, 4, 52, 40, -.2), p.lit(150, .45), p.shine(-18, -14, 15)), crack,
        lambda p: (crystal(p, 0, 0, .95, .25, 192), p.shine(-14, -44, 16)), pot, lambda p: many(lambda *q: rock(p, *q), [(-40, -44, .42), (34, -20, .56), (-24, 24, .52), (44, 50, .36), (-58, 60, .24)]), rocket, cave,
        lambda p: (pickaxe(p, -10, 0, .82, .75), pickaxe(p, 10, 0, .82, -.75), p.shine(0, -30, 20)), mountain, None]),
    11: (312, 200, [
        lambda p: (halo(p, 8), gem(p, 0, 4, .62)), lambda p: lens(p, lambda: gem(p, -10, -10, .42)), lambda p: (heart(p, 0, 4, 1.0, 330), gem(p, 0, 0, .34, 20)), prism, coins, lambda p: (halo(p, 12), gem(p, 0, 4, .72, 354)), lambda p: (halo(p, 12), gem(p, 0, 4, .72, 140)),
        lambda p: many(lambda *q: gem(p, *q), [(-46, -40, .32, 214, .2), (20, -10, .44, 208, -.1), (-30, 36, .38, 220, .3), (54, 48, .28, 204, -.3)]), lambda p: (gem(p, 0, 8, .72), many(lambda x, y, r: p.shine(x, y, r), [(-54, -46, 18), (56, -36, 22), (50, 52, 14)])), lambda p: (dome(p, 200), gem(p, 0, 10, .54, 196)),
        lambda p: (gem(p, -26, 6, .60, None, -.35), gem(p, 40, -18, .38, None, .6), gem(p, 34, 50, .24, None, .2), p.shine(8, -6, 26)), chest, None]),
    12: (256, 46, [
        lambda p: (shade(p, 24, -14, .66, 262, True, .35), shade(p, -18, 14, .82)), cloak, lambda p: (shade(p, -20, 20, .72), zed(p, 34, -22, .7), zed(p, 62, -56, .5)), lambda p: (p.c.save(), p.c.translate(0, 34), p.c.transform(cairo.Matrix(1, 0, .5, -.5, 0, 0)), shade(p, 0, -34, .95, 262, False, .8), p.c.restore(), shade(p, -8, -28, .60, 266)),
        lambda p: many(lambda x, y, h: shade(p, x, y, .50, h, True, .75), [(-40, -30, 352), (40, -30, 200), (0, 34, 120)]), ten, half, quilt, lambda p: many(lambda *q: shade(p, *q), [(-46, 20, .52), (0, -32, .56, 280), (46, 24, .52, 240)]), fall, lambda p: (cloudlet(p, 0, 30, 1.0, 210), moon(p, 14, -22, .60, .3, 46), p.shine(56, -52, 14)),
        lambda p: (halo(p, 14), moon(p, 14, 0, .80, 0, 48), shade(p, 34, 4, .40)), None]),
}


def frame():
    """The golden frame and the night inside it: what twelve painted pictures have in common."""
    a = np.stack([np.array(Image.open(f"{R}skill/0_{k}.webp").convert("RGBA").resize((256, 256))) for k in range(12)])
    return np.median(a, 0).astype(np.float32)


def icons():
    base = frame()
    yy, xx = np.mgrid[0:256, 0:256].astype(np.float32)
    rgb = base[..., :3] / 255
    hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV)
    gold = ((hsv[..., 0] > 20) & (hsv[..., 0] < 60) & (hsv[..., 1] > .35) & (hsv[..., 2] > .30)).astype(np.float32)
    rim = np.maximum(np.abs(xx - 127.5), np.abs(yy - 127.5)) > 88
    gold = cv2.GaussianBlur(gold * rim, (0, 0), .8)[..., None]
    for who, (hue, hue2, drawings) in ICONS.items():
        for k, draw in enumerate(drawings):
            if draw is None:
                continue
            rnd = random.Random(who * 100 + k)
            near = np.array(colorsys.hsv_to_rgb(hue / 360, .82, .46), np.float32)
            far = np.array(colorsys.hsv_to_rgb(((hue + 16) % 360) / 360, .80, .10), np.float32)
            d = np.clip(np.hypot(xx - 128, yy - 120) / 128, 0, 1)[..., None] ** .8
            night = near * (1 - d) + far * d
            s, c = canvas(512)
            c.scale(2, 2)
            for i in range(24):                                   # dust and small stars
                x, y, r = rnd.uniform(34, 222), rnd.uniform(34, 222), rnd.uniform(.7, 2.0)
                if i % 5 == 0: star(c, x, y, r * 3.6, r * .8, 4)
                else: c.new_sub_path(); c.arc(x, y, r, 0, TAU)
                c.set_source_rgba(1, .95, .8, rnd.uniform(.45, .95)); c.fill()
            for i in range(2):                                    # a ribbon of light round the picture
                c.save(); c.translate(128, 130); c.rotate(-.35 + i * .5 + rnd.uniform(-.1, .1)); c.scale(1, .36 + .1 * i); c.arc(0, 0, 80 - 6 * i, rnd.uniform(0, 6), rnd.uniform(0, 6) + 3.6); c.restore()
                c.set_line_width(2.6); c.set_source_rgba(*colorsys.hsv_to_rgb((hue2 if i else hue) / 360, .35, 1), .75); c.stroke()
            back = np.array(picture(s).resize((256, 256), Image.LANCZOS), np.float32) / 255
            s, c = canvas(512)
            c.scale(2, 2); c.translate(128, 128); c.scale(.86, .86)
            draw(Pen(c, hue, hue2))
            top = np.array(picture(s).resize((256, 256), Image.LANCZOS), np.float32) / 255
            out = night
            ba = back[..., 3:4]
            out = out + cv2.GaussianBlur(back[..., :3] * ba, (0, 0), 5) * .9
            out = out * (1 - ba) + back[..., :3] * ba
            ta = top[..., 3:4]
            light = np.array(colorsys.hsv_to_rgb(hue / 360, .55, 1), np.float32)
            out = out + cv2.GaussianBlur(ta, (0, 0), 13)[..., None] * light * .55 + cv2.GaussianBlur(ta, (0, 0), 4)[..., None] * light * .5
            out = out * (1 - ta) + np.clip(top[..., :3] * 1.04, 0, 1) * ta
            out = out + cv2.GaussianBlur(top[..., :3] * ta * (top[..., :3].min(2, keepdims=True) > .72), (0, 0), 3) * .35      # bloom
            out = np.clip(out, 0, 1) * (1 - gold) + rgb * gold
            Image.fromarray((np.dstack([np.clip(out, 0, 1) * 255, base[..., 3]])).astype(np.uint8), "RGBA").save(f"{R}skill/{who}_{k}.webp", quality=93)
        crown(who, 11, hue)


# ------------------------------------------------------------------ a weapon for every set
def jewel(s):
    """The stone and its ornament from the top of Abigail's staff of this set."""
    im = Image.open(f"{R}gear/0_{s}_5.webp").convert("RGBA")
    q = im.crop((68, 6, 142, 80))
    m = Image.new("L", q.size)
    yy, xx = np.mgrid[0:74, 0:74]
    m = Image.fromarray(((1 - np.clip((np.hypot(xx - 38, yy - 34) - 33) / 3, 0, 1)) * np.array(q.getchannel("A"), np.float32)).astype(np.uint8))
    q.putalpha(m)
    return q


METAL = [(44, .55), (40, .62), (92, .50), (268, .22), (206, .18), (42, .72), (176, .42), (340, .34), (2, .62), (46, .34)]
WOOD = [(222, .60), (6, .62), (30, .55), (262, .40), (212, .42), (30, .62), (184, .52), (24, .50), (350, .60), (264, .34)]


def weapon(who, s):
    sf, c = canvas(640)
    c.scale(2, 2); c.translate(160, 160); c.scale(1.45, 1.45)
    m, w = METAL[s], WOOD[s]
    p = Pen(c, m[0], w[0])
    at, size, turn = (0, 0), 74, 0
    if who == 7:                                                  # a rod, bent by something big
        c.move_to(-70, 84); c.curve_to(-30, 20, 20, -60, 74, -84); p.line(11, w[0], w[1], .80)
        c.move_to(-76, 92); c.line_to(-50, 52); p.line(17, m[0], m[1], .92)
        c.move_to(74, -84); c.curve_to(92, -30, 84, 10, 62, 34); p.line(3, 48, .06, .95, under=False)
        hook(p, 58, 54, .26); at, size = (-34, 26), 66
    elif who == 8:
        c.new_sub_path(); c.arc(0, -72, 22, math.pi, TAU); p.line(9, *m)
        c.move_to(-36, -46); c.curve_to(-58, -10, -58, 26, -36, 56); c.line_to(36, 56); c.curve_to(58, 26, 58, -10, 36, -46); c.close_path(); p.lit(48, .42)
        for q in (-22, 22): c.move_to(q, -46); c.curve_to(q * 1.7, -10, q * 1.7, 26, q, 56); p.line(5, m[0], m[1], .85)
        poly(c, [(-40, -46), (40, -46), (24, -70), (-24, -70)]); p.lit(*m); poly(c, [(-46, 56), (46, 56), (38, 80), (-38, 80)]); p.lit(*w); at, size = (0, 6), 78
    elif who == 9:
        whistle(Pen(c, w[0], w[0]), .84); feather(p, -34, 58, .46, 2.5, w[0]); feather(p, -8, 66, .42, 2.9, m[0]); at, size = (20, 8), 58
    elif who == 10:
        c.save(); c.rotate(.62); c.move_to(0, -44); c.line_to(0, 96); p.line(15, w[0], w[1], .78); c.move_to(0, 78); c.line_to(0, 98); p.line(19, m[0], m[1], .9)
        c.move_to(-92, -8); c.curve_to(-56, -66, 56, -66, 92, -8); c.curve_to(46, -34, -46, -34, -92, -8); c.close_path(); p.lit(m[0], .10 + m[1] * .75); c.restore(); at, size = (30, -36), 62
    elif who == 11:
        c.move_to(30, 32); c.line_to(84, 86); p.line(19, w[0], w[1], .8); c.move_to(66, 68); c.line_to(86, 88); p.line(23, m[0], m[1], .9)
        oval(c, -14, -16, 60, 60); c.set_source_rgba(.78, .93, 1, .55); c.fill(); oval(c, -14, -16, 60, 60); p.line(14, m[0], m[1], .95); c.move_to(-54, -34); c.curve_to(-46, -56, -30, -62, -16, -64); p.line(7, 200, .02, under=False); at, size = (-14, -16), 58
    else:
        c.move_to(-60, -84); c.curve_to(-40, -40, 40, -40, 60, -84); p.line(6, m[0], m[1], .9)
        c.move_to(34, -50); c.curve_to(-84, -50, -88, 92, 30, 90); c.curve_to(-26, 58, -24, -12, 34, -50); p.lit(w[0], w[1]); c.move_to(20, -38); c.curve_to(-58, -30, -62, 66, 12, 78); p.line(4, m[0], .15, under=False); at, size = (18, 22), 62
    im = picture(sf).resize((320, 320), Image.LANCZOS)
    j = jewel(s).resize((round(size * 1.45), round(size * 1.45)), Image.LANCZOS)
    im.alpha_composite(j, (round(160 + at[0] * 1.45 - j.width / 2), round(160 + at[1] * 1.45 - j.height / 2)))
    edge(im, 5.5).resize((160, 160), Image.LANCZOS).save(f"{R}gear/{who}_{s}_5.webp", quality=93)


if __name__ == "__main__":
    friends()
    icons()
    for who in range(7, 13):
        for s in range(10):
            weapon(who, s)
    print("done")
