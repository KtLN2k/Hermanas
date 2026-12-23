"""The map of the dream kingdom, glued together from cut paper. The places are the ones `DB.PIN` points at.
    python3 tools/paper/atlas.py
"""
import json
import os
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
KINDS = json.load(open(OUT + "/data/kinds.json"))
W, H, S = 1240, 700, 2
CREAM = (255, 249, 234)
R = np.random.default_rng(4)


def curve(p, k=0, n=14):
    """A closed soft line through the middles of the points."""
    q = []
    for i in range(len(p)):
        a, b, c = np.array(p[i - 1], float), np.array(p[i], float), np.array(p[(i + 1) % len(p)], float)
        s, e = (a + b) / 2, (b + c) / 2
        for t in np.linspace(0, 1, n, False): q.append(tuple((1 - t) ** 2 * s + 2 * t * (1 - t) * b + t * t * e + (0, k)))
    return q


def mask(pts):
    m = Image.new("L", (W * S, H * S))
    ImageDraw.Draw(m).polygon([(x * S, y * S) for x, y in pts], fill=255)
    return m.resize((W, H), Image.LANCZOS)


def lay(base, m, fill, rim=5, drop=(3, 6), dark=95):
    """A sheet with shape m: shadow, cream edge, colour (or a picture)."""
    e = m.point(lambda v: 255 if v > 110 else 0).filter(ImageFilter.MaxFilter(rim * 2 + 1)).filter(ImageFilter.GaussianBlur(1)).point(lambda v: max(0, min(255, (v - 90) * 4))) if rim else m
    s = ImageChops.offset(e, *drop).filter(ImageFilter.GaussianBlur(4)).point(lambda v: v * dark // 255)
    base.paste((30, 16, 52), (0, 0), s)
    if rim: base.paste(CREAM, (0, 0), e)
    if isinstance(fill, Image.Image): base.paste(fill.convert("RGB"), (0, 0), m)
    else: base.paste(fill, (0, 0), m)


def blob(x, y, r, wob=.07):
    a = np.linspace(0, 2 * np.pi, 60, False)
    k = 1 + wob * np.sin(a * 3 + x) + wob * .7 * np.sin(a * 5 + y)
    return [(x + np.cos(t) * r * q, y + np.sin(t) * r * .72 * q) for t, q in zip(a, k)]


def stand(base, kind, x, y, s):
    im = Image.open(f"{OUT}/art/realm/{KINDS[kind]['f']}.webp").convert("RGBA")
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    full = Image.new("RGBA", (W, H))
    full.alpha_composite(im, (max(0, round(x - im.width / 2)), max(0, round(y - im.height * .965))))
    lay(base, full.getchannel("A"), full, 3, (3, 4), 110)


pic = Image.new("RGB", (W, H), "#3f8fcf")
# the sea: strips of blue paper, one over the other
for i, c in enumerate(("#3a86c8", "#347cbe", "#2f72b3", "#2a69a8")):
    y = 150 + i * 150
    top = [(x, y + 9 * np.sin(x / 34 + i * 1.7) + 14 * np.sin(x / 210 + i)) for x in range(-10, W + 20, 8)]
    lay(pic, mask(top + [(W + 20, H + 20), (-10, H + 20)]), c, 0, (0, -4), 70)
    ImageDraw.Draw(pic).line(top, fill=(214, 236, 250), width=2)
coast = [(150, 390), (190, 250), (330, 190), (440, 110), (610, 50), (800, 60), (960, 80), (1110, 170), (1130, 330), (1060, 450), (920, 520), (780, 560), (700, 620), (560, 610), (470, 540), (310, 540), (190, 490)]
lay(pic, mask(curve(coast, 16)), "#a9805a", 6, (6, 12), 130)
lay(pic, mask(curve(coast)), "#f2dfac", 0, (0, 3), 60)
c0 = np.mean(coast, 0)
inner = mask([(c0[0] + (x - c0[0]) * .965, c0[1] + (y - c0[1]) * .955) for x, y in curve(coast)])
lay(pic, inner, "#8fc65f", 0, (0, 2), 50)
for x, y, r, c in ((330, 390, 190, "#ecc27e"), (1030, 350, 150, "#5cab68"), (630, 215, 160, "#3f8276"), (560, 70, 215, "#e9f1fb"), (890, 110, 150, "#9a6456"), (1060, 190, 88, "#7c7c9c"), (620, 610, 185, "#f3dfa9")):
    m = ImageChops.multiply(mask(blob(x, y, r)), inner)
    lay(pic, m, c, 2, (1, 3), 70)
# roads: cream strips
N = dict(village=(620, 400), grove=(850, 410), garden=(1030, 340), desert=(350, 390), coast=(620, 560), lanterns=(640, 240), peaks=(540, 110), ember=(840, 130), mines=(1010, 200), temple=(1150, 70))
for a, b, bend in (("village", "grove", 24), ("grove", "garden", 20), ("village", "desert", -24), ("village", "coast", 0), ("village", "lanterns", 0), ("lanterns", "peaks", 20), ("peaks", "ember", -30), ("ember", "mines", 20)):
    p, q = np.array(N[a], float), np.array(N[b], float)
    m = (p + q) / 2 + (0, bend)
    pts = [tuple(((1 - t) ** 2 * p + 2 * t * (1 - t) * m + t * t * q) * S) for t in np.linspace(0, 1, 30)]
    g = Image.new("L", (W * S, H * S))
    ImageDraw.Draw(g).line(pts, fill=255, width=11 * S, joint="curve")
    lay(pic, g.resize((W, H), Image.LANCZOS), "#fbeac2", 0, (1, 3), 120)
for x, y, r in ((1150, 122, 1), (1096, 128, .7), (1204, 126, .75)):
    cloud = Image.new("L", (W * S, H * S))
    d = ImageDraw.Draw(cloud)
    for k in range(5):
        cx, cy, cr = x + (k - 2) * 24 * r, y - (8 if k % 2 else 0) * r - (6 if k == 2 else 0), 22 * r
        d.ellipse([(cx - cr) * S, (cy - cr * .8) * S, (cx + cr) * S, (cy + cr * .8) * S], fill=255)
    lay(pic, cloud.resize((W, H), Image.LANCZOS), "#ffffff", 2, (2, 4), 90)
D = [('b3', 560, 360, .24), ('b0', 700, 372, .22), ('b1', 540, 430, .2), ('b4', 706, 444, .2), ('orange', 790, 372, .3), ('almond', 912, 382, .3), ('olive', 880, 470, .28), ('orange', 806, 470, .28), ('palm', 1080, 320, .32), ('ruin', 1000, 290, .26), ('olive', 1096, 398, .28), ('palm', 270, 360, .32), ('tent', 410, 360, .3), ('ruin', 290, 448, .28), ('palm', 420, 456, .3), ('palm', 540, 596, .3), ('palm', 704, 588, .3), ('fir', 570, 200, .32), ('fir', 710, 200, .32), ('shroom', 566, 276, .24), ('lamp', 716, 284, .26), ('fir', 460, 120, .28), ('sapphire', 604, 84, .24), ('fir', 628, 130, .28), ('iron', 776, 110, .26), ('bowl', 902, 112, .22), ('iron', 890, 176, .24), ('cart', 1066, 200, .24), ('sapphire', 964, 170, .2)]
for d in sorted(D, key=lambda q: q[2]) + [('b7', 620, 418, .2), ('cave', 1010, 216, .24), ('b8', 1150, 100, .22)]: stand(pic, *d)
grain = R.normal(0, 2.2, (H, W, 1))
Image.fromarray(np.clip(np.asarray(pic, np.float32) + grain, 0, 255).astype(np.uint8)).save(OUT + "/art/realm/arena/atlas.webp", quality=92)
