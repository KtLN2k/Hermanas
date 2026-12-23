"""One hand for the whole paper cast.  The sisters keep their own faces and get the ink line that everybody else has.
Friends and villagers get what the sisters have: a big head on a small body, warm lines, soft shaded skin,
eyes with colour in them, and hair made of strands.

Reads the untouched pictures from git (the commit in BEFORE), so it can be run again and again:
    python3 tools/paper/one_hand.py
"""
import io, math, os, subprocess, sys
import cairocffi as cairo
import cv2
import numpy as np
from PIL import Image

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
BEFORE = "c5fca5d"
TAU = 2 * math.pi
S = 3                                                       # everything is worked three times larger
INK = np.array([64, 36, 24], np.float32)


def old(path):
    raw = subprocess.run(["git", "-C", OUT, "show", f"{BEFORE}:{path}"], capture_output=True, check=True).stdout
    return np.array(Image.open(io.BytesIO(raw)).convert("RGBA"))


def save(a, path, **o):
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")
    if path.endswith(".webp"): im.save(f"{OUT}/{path}", quality=94, **o)
    else: im.save(f"{OUT}/{path}")


# who: [left eye, right eye] in the painted picture, iris, a place with hair on it (or None), beard, how far down the chin is
FACE = {
    0: ((145.5, 94), (176, 93.5), (104, 74, 46), (160, 128), True, .46), 1: ((145.5, 90), (178, 88.5), (92, 56, 30), (110, 105), False, .42),
    2: ((140, 84), (171.5, 83), (84, 50, 28), (137, 32), True, .40), 3: ((142.5, 93), (175.5, 92.5), (110, 66, 34), (172, 52), False, .40),
    4: ((146.5, 97), (180.5, 96), (66, 104, 48), (160, 48), False, .39), 5: ((146.5, 94), (177.5, 94), (96, 58, 32), (108, 80), False, .40),
    6: ((138.5, 98), (169.5, 98), (98, 62, 36), None, False, .40), 7: ((142.5, 91), (177.5, 90), (108, 82, 60), (150, 42), False, .40),
    8: ((151.5, 93), (185, 92.5), (104, 64, 34), (172, 58), False, .38), 9: ((142, 88.5), (172.5, 84), (88, 54, 30), None, True, .39),
    10: ((129, 88.5), (163, 87.5), (72, 96, 116), (150, 128), True, .42), 11: ((139, 93.5), (169, 83), (94, 56, 30), (104, 96), False, .40),
    12: ((155.5, 105.5), (187.5, 105.5), (58, 92, 120), (112, 134), False, .42), 13: ((139, 100.5), (169.5, 100.5), (92, 58, 32), (128, 78), False, .42),
    14: ((146.5, 98.5), (179, 98), (62, 98, 150), (147, 70), False, .41), 15: ((151, 88.5), (183, 88), (96, 98, 120), (146, 40), False, .38),
}
FRIEND = {3: 6, 4: 12, 5: 4, 6: 11, 7: 8, 8: 3, 9: 13, 10: 10, 11: 5}
IRIS = {5: (70, 120, 160), 4: (128, 74, 36), 7: (58, 110, 122), 9: (120, 78, 34)}


def lab(a):
    return cv2.cvtColor((a[..., :3].astype(np.float32) / 255), cv2.COLOR_RGB2LAB)


def rgb(l):
    return cv2.cvtColor(l.astype(np.float32), cv2.COLOR_LAB2RGB).clip(0, 1) * 255


def blob(shape, x, y, rx, ry, soft):
    m = np.zeros(shape, np.float32)
    cv2.ellipse(m, (int(x * 8), int(y * 8)), (int(rx * 8), int(ry * 8)), 0, 0, 360, 1.0, -1, cv2.LINE_AA, 3)
    return cv2.GaussianBlur(m, (0, 0), soft)


def strands(L, mask, seed):
    """Lines of hair that follow the way the painted locks already flow."""
    h, w = L.shape
    g = cv2.GaussianBlur(L, (0, 0), 2.2)
    gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1)
    k = 11
    xx, yy, xy = (cv2.GaussianBlur(q, (0, 0), k) for q in (gx * gx, gy * gy, gx * gy))
    turn = .5 * np.arctan2(2 * xy, xx - yy) + math.pi / 2                       # along the lock, not across it
    vx, vy = np.cos(turn).astype(np.float32), np.sin(turn).astype(np.float32)
    rnd = np.random.default_rng(seed)
    noise = cv2.GaussianBlur(rnd.random((h, w)).astype(np.float32), (0, 0), .8)
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    total = noise.copy()
    for side in (-1, 1):
        px, py = X.copy(), Y.copy()
        lx, ly = vx * side, vy * side
        for _ in range(20):
            px, py = px + lx * 1.5, py + ly * 1.5
            ux, uy = cv2.remap(vx, px, py, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT), cv2.remap(vy, px, py, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
            f = np.where(ux * lx + uy * ly < 0, -1, 1).astype(np.float32)
            lx, ly = ux * f, uy * f
            total += cv2.remap(noise, px, py, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    total = (total - cv2.GaussianBlur(total, (0, 0), 6))
    return total / (total[mask > .5].std() + 1e-6)


def eyes(a, pts, iris, sp, tilt, lash=1.0):
    """Eyes in the way the sisters' are painted: white with a shadow, a coloured iris, two lights, a soft lid."""
    h, w = a.shape[:2]
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    c = cairo.Context(s)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    ir = [q / 255 for q in iris]
    for side, (x, y) in zip((-1, 1), pts):
        c.save(); c.translate(x, y); c.rotate(tilt); c.scale(side * sp / 100, sp / 100)              # +x is now away from the nose
        def lid():
            c.move_to(-27, 6); c.curve_to(-20, -12, -4, -20, 9, -18.5); c.curve_to(21, -17, 29, -7, 32, 1); c.curve_to(25, 13, 10, 19, -3, 18); c.curve_to(-14, 17, -22, 12, -27, 6); c.close_path()
        lid(); c.set_source_rgb(.985, .965, .94); c.fill()
        c.save(); lid(); c.clip()
        g = cairo.RadialGradient(1, 2, 2, 1, 0, 20)
        g.add_color_stop_rgb(0, *[min(1, q * 1.25 + .03) for q in ir]); g.add_color_stop_rgb(.55, *[q * .80 for q in ir]); g.add_color_stop_rgb(.86, *[q * .42 for q in ir]); g.add_color_stop_rgb(1, .10, .05, .04)
        c.arc(1, -1, 19, 0, TAU); c.set_source(g); c.fill()
        c.arc(1, 7, 12, .15 * math.pi, .85 * math.pi); c.set_line_width(5); c.set_source_rgba(*[min(1, q * 2.0 + .16) for q in ir], .55); c.stroke()
        c.arc(1, -1, 10.6, 0, TAU); c.set_source_rgb(.06, .03, .03); c.fill()
        g = cairo.LinearGradient(0, -24, 0, 2); g.add_color_stop_rgba(0, .16, .07, .05, .75); g.add_color_stop_rgba(1, .2, .1, .08, 0)
        c.rectangle(-40, -30, 80, 34); c.set_source(g); c.fill(); c.restore()
        c.save(); c.scale(side, 1); c.arc(-5 + side * 1, -8, 5.2, 0, TAU); c.set_source_rgb(1, 1, 1); c.fill(); c.arc(6 + side * 1, 7, 2.5, 0, TAU); c.set_source_rgba(1, 1, 1, .8); c.fill(); c.restore()
        c.move_to(-28, 6); c.curve_to(-20, -14, -4, -22.5, 10, -21); c.curve_to(23, -19, 32, -8, 35, 1)
        c.curve_to(29, -4, 20, -13, 9, -14.5); c.curve_to(-4, -16, -17, -9, -28, 6); c.close_path(); c.set_source_rgb(.15, .07, .05); c.fill()
        if lash > 0:
            for q in ((30, -6, 39, -11), (26, -11, 34, -19), (19, -16, 25, -25)): c.move_to(q[0], q[1]); c.line_to(q[0] + (q[2] - q[0]) * lash, q[1] + (q[3] - q[1]) * lash)
            c.set_line_width(2.5); c.set_source_rgb(.15, .07, .05); c.stroke()
        c.move_to(-14, 17.5); c.curve_to(-2, 23, 16, 20, 28, 6); c.set_line_width(1.9); c.set_source_rgba(.38, .18, .12, .75); c.stroke()
        c.move_to(-20, -17); c.curve_to(-8, -31, 12, -33, 26, -20); c.set_line_width(2.0); c.set_source_rgba(.42, .2, .13, .5); c.stroke()
        c.restore()
    b = np.frombuffer(s.get_data(), np.uint8).reshape(h, w, 4).astype(np.float32)
    k = b[..., 3:4] / 255
    a[..., :3] = a[..., :3] * (1 - k) + b[..., :3][..., ::-1]
    return a


def person(a, who, iris=None, shift=lambda x, y: (x, y), lash=1.0, seed=1):
    e1, e2, ir, hair, beard, _ = FACE[who]
    ir = iris or ir
    h, w = a.shape[:2]
    a = cv2.resize(a, (w * S, h * S), interpolation=cv2.INTER_LANCZOS4).astype(np.float32)
    al = a[..., 3].copy()
    c = cv2.bilateralFilter(a[..., :3].astype(np.uint8), 9, 26, 5).astype(np.float32)
    lum = c @ np.array([.3, .59, .11], np.float32)
    pts = []
    for p in (e1, e2):                                              # the middle of the painted eye, found again in the picture
        x, y = (q * S for q in shift(*p))
        r = 9 * S
        win = (lum[int(y - r):int(y + r), int(x - r):int(x + r)] < 62).astype(np.float32)
        yy, xx = np.mgrid[0:win.shape[0], 0:win.shape[1]]
        n = win.sum() + 1e-6
        pts.append((int(x - r) + (xx * win).sum() / n, int(y - r) + (yy * win).sum() / n))
    (x1, y1), (x2, y2) = pts
    sp = math.hypot(x2 - x1, y2 - y1)
    tilt = math.atan2(y2 - y1, x2 - x1)
    mx, my = (x1 + x2) / 2, (y1 + y2) / 2
    ux, uy = -math.sin(tilt), math.cos(tilt)                         # down the face
    at = lambda s, d: (mx + math.cos(tilt) * s * sp + ux * d * sp, my + math.sin(tilt) * s * sp + uy * d * sp)
    pale = ((np.abs(c - np.array([255, 249, 234], np.float32)).sum(2) < 60) | (al < 200)).astype(np.uint8)
    _, edge_ = cv2.connectedComponents(pale)
    margin = cv2.dilate((edge_ == edge_[0, 0]).astype(np.uint8), np.ones((3, 3), np.uint8), iterations=4) > 0       # the cream margin is paper, not hair
    # skin: everything of the colour of the cheeks that hangs together with them
    l = lab(c)
    cx, cy = at(0, .30)
    tone = np.median(l[int(cy - 6):int(cy + 6), int(cx - 14):int(cx + 14)].reshape(-1, 3), 0)
    far = np.sqrt((((l - tone) * np.array([.55, 1, 1], np.float32)) ** 2).sum(2))
    skin = ((far < 17) & (al > 200)).astype(np.uint8)
    _, lb = cv2.connectedComponents(skin)
    ids = [lb[int(q[1]), int(q[0])] for q in (at(0, .30), at(-.5, .5), at(.5, .5), at(0, -.45))]
    face = np.isin(lb, [i for i in ids if i > 0]).astype(np.uint8)
    # the old eyes go: skin grows over them
    hole = np.zeros(skin.shape, np.uint8)
    for x, y in pts:
        cv2.ellipse(hole, (int(x), int(y)), (int(sp * .335), int(sp * .36)), math.degrees(tilt), 0, 360, 1, -1)
    near = cv2.dilate(hole, np.ones((3, 3), np.uint8), iterations=7)
    small = cv2.resize(c.astype(np.uint8), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)
    keepbrow = (lum < 100) & (((np.mgrid[0:h * S, 0:w * S][0] - my) * uy + (np.mgrid[0:h * S, 0:w * S][1] - mx) * ux) < -.30 * sp)
    hole[keepbrow] = 0
    filled = cv2.inpaint(small, cv2.resize(hole, (small.shape[1], small.shape[0]), interpolation=cv2.INTER_NEAREST), 5, cv2.INPAINT_TELEA)
    filled = cv2.resize(filled, (w * S, h * S), interpolation=cv2.INTER_CUBIC).astype(np.float32)
    soft = cv2.GaussianBlur(hole.astype(np.float32), (0, 0), 1.6)[..., None]
    flat = np.where(np.abs(filled - rgb(tone[None, None])[0, 0]).sum(2, keepdims=True) < 90, filled, rgb(tone[None, None])[0, 0])
    c = c * (1 - soft) + flat * soft
    face = np.maximum(face, hole)
    face = cv2.morphologyEx(face, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    # light: round like a ball, warm at the edge, rosy cheeks, a small light on the nose
    d = cv2.distanceTransform(face, cv2.DIST_L2, 5)
    ball = np.clip(d / (sp * .62), 0, 1)
    ball = cv2.GaussianBlur(np.sin(ball * math.pi / 2), (0, 0), 5)
    fm = cv2.GaussianBlur(face.astype(np.float32), (0, 0), 1.4)
    l = lab(c)
    l[..., 0] += fm * (ball * 8.5 - 6.5)
    l[..., 1] += fm * (1 - ball) * 5.5
    l[..., 2] += fm * (1 - ball) * 4.0
    for s in (-1, 1):
        x, y = at(s * .74, .50)
        q = blob(face.shape, x, y, sp * .22, sp * .16, sp * .10) * fm
        l[..., 1] += q * 13; l[..., 2] += q * 3; l[..., 0] -= q * 2.5
        x, y = at(s * .60, .38)
        l[..., 0] += blob(face.shape, x, y, sp * .10, sp * .06, sp * .06) * fm * 5
    x, y = at(0, .40)
    l[..., 0] += blob(face.shape, x, y, sp * .055, sp * .045, sp * .03) * fm * 11
    x, y = at(0, .54)
    q = blob(face.shape, x, y, sp * .13, sp * .035, sp * .03) * fm
    l[..., 0] -= q * 10; l[..., 1] += q * 7
    x, y = at(0, -.62)
    l[..., 0] += blob(face.shape, x, y, sp * .5, sp * .22, sp * .16) * fm * 4
    if not beard:                                                      # lips under the line of the smile
        x, y = at(0, .86)
        q = blob(face.shape, x, y, sp * .17, sp * .045, sp * .035) * fm
        l[..., 1] += q * 17; l[..., 2] += q * 3; l[..., 0] -= q * 4
    # hair
    if hair:
        x, y = (int(q * S) for q in shift(*hair))
        t2 = np.median(l[y - 7:y + 7, x - 7:x + 7].reshape(-1, 3), 0)
        dist = np.sqrt((((l - t2) * np.array([.45, 1, 1], np.float32)) ** 2).sum(2))
        m = np.clip((24 - dist) / 8, 0, 1) * (al > 200) * ~margin * (1 - np.clip(fm * 1.4, 0, 1))
        _, hb = cv2.connectedComponents(cv2.dilate((m > .4).astype(np.uint8), np.ones((3, 3), np.uint8), iterations=5))
        Yh = np.mgrid[0:h * S, 0:w * S][0].astype(np.float32)
        same = np.isin(hb, np.unique(hb[(m > .4) & (Yh < my + sp * 1.0)]))            # only what hangs from the head, never a boot of the same brown
        m = m * same * np.clip((my + sp * 3.7 - Yh) / (sp * .5), 0, 1)
        m = cv2.GaussianBlur(cv2.morphologyEx((m > .4).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)).astype(np.float32), (0, 0), 1.5)
        lit = strands(l[..., 0], m, seed)
        big = cv2.GaussianBlur(l[..., 0], (0, 0), 9)
        k = np.clip(lit, -2.2, 2.4)
        gain = 2.3 + big * .055
        l[..., 0] += m * k * gain
        l[..., 1] += m * k * gain * .10
        l[..., 2] += m * k * gain * .22
        md = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5)
        l[..., 0] += m * (np.clip(cv2.GaussianBlur(md, (0, 0), 6) / 34, 0, 1) * 9 - 2)
    c = rgb(l)
    # the black lines of the head turn warm and thinner
    lum2 = c @ np.array([.3, .59, .11], np.float32)
    chin = my + sp * 1.55
    yy = np.mgrid[0:h * S, 0:w * S][0].astype(np.float32)
    head = np.clip((chin - yy) / (sp * .2), 0, 1)
    dark = np.clip((74 - lum2) / 40, 0, 1) * head * cv2.GaussianBlur(cv2.dilate(face, np.ones((3, 3), np.uint8), iterations=7).astype(np.float32), (0, 0), 3)
    dark = (dark * .62)[..., None]
    c = c * (1 - dark) + np.array([112, 62, 40], np.float32) * dark
    out = np.dstack([c, al])
    return eyes(out, pts, ir, sp, tilt, lash), my / S


def storybook(a, neck, head, body, wide=1.04):
    """The head grows and the body shortens in one smooth move; the feet stay where they were."""
    h, w = a.shape[:2]
    ys = np.nonzero(a[..., 3].max(1) > 40)[0]
    y0, y1 = ys[0], ys[-1]
    chin = y0 + (y1 - y0) * neck
    row = a[y0:int(chin), :, 3].sum(0)
    cx = (row * np.arange(w)).sum() / row.sum()
    soft = (y1 - y0) * .055
    src = np.arange(y0, y1 + 1, .25)
    t = np.clip((src - (chin - soft)) / (2 * soft), 0, 1)
    t = t * t * (3 - 2 * t)
    ky, kx = head + (body - head) * t, head + (wide - head) * t
    total = ky.sum() * .25
    fit = min(1.0, (y1 - y0 + 1) / total)                            # nobody grows out of the page
    place = y1 - (np.cumsum((ky * .25)[::-1])[::-1]) * fit
    Y = np.arange(h, dtype=np.float32)
    sy = np.interp(Y, place, src, left=-999, right=h + 999)
    sx = np.interp(Y, place, kx) * fit
    X = np.arange(w, dtype=np.float32)[None, :]
    mapx = (cx + (X - w / 2) / sx[:, None]).astype(np.float32)
    mapy = np.repeat(sy[:, None], w, 1).astype(np.float32)
    b = a.astype(np.float32).copy()
    b[..., :3] *= b[..., 3:4] / 255
    q = cv2.remap(b, mapx, mapy, cv2.INTER_CUBIC, borderMode=cv2.BORDER_CONSTANT, borderValue=0)
    al = q[..., 3:4].clip(0, 255)
    q[..., :3] = np.where(al > 2, q[..., :3] * 255 / np.maximum(al, 1), 250)
    q[..., 3:4] = al
    return q.clip(0, 255)


def done(a, who, size=560):
    neck = FACE[who][5]
    a = storybook(a, neck, 1.24, .77)
    return cv2.resize(a.astype(np.uint8), (size, size), interpolation=cv2.INTER_AREA)


# ------------------------------------------------------------------ the sisters: the line that everybody has
def inked(a, r, cream=True, strong=.80):
    """An ink line along the inner edge of a figure; the cream margin round it stays."""
    a = a.astype(np.float32)
    hsv = cv2.cvtColor(a[..., :3] / 255, cv2.COLOR_RGB2HSV)
    solid = (a[..., 3] > 128).astype(np.uint8)
    if cream:
        pale = ((np.abs(a[..., :3] - np.array([255, 249, 234])).sum(2) < (60 if a.shape[0] == 256 else 26)) & (solid > 0)).astype(np.uint8)
        _, lb = cv2.connectedComponents(((pale > 0) | (solid == 0)).astype(np.uint8))
        out = lb == lb[0, 0]
        solid = (~out & (solid > 0)).astype(np.uint8)
    d = cv2.distanceTransform(solid, cv2.DIST_L2, 5)
    k = np.clip((r + .8 - d) / 1.1, 0, 1) * (solid > 0) * strong
    k = cv2.GaussianBlur(k.astype(np.float32), (0, 0), max(.3, r * .22))[..., None]
    a[..., :3] = a[..., :3] * (1 - k) + INK * k
    return a


# ------------------------------------------------------------------ everywhere they appear
SHORT = (0, 2, 4, 6, 8, 9, 10, 13)                                  # no long lashes
BACK = {3: (196, 212, 238), 4: (255, 214, 186), 5: (206, 232, 246), 6: (240, 228, 190), 7: (185, 224, 238), 8: (248, 226, 176), 9: (236, 211, 180), 10: (220, 205, 185), 11: (233, 201, 232)}

def shrunk(x, y):
    """The first four friends were painted a little smaller than the villagers they resemble (heroes.py)."""
    return 160 + (x - 160) * .95, 308.8 + (y - 308.8) * .95


def portrait(a, h, look):
    im = Image.fromarray(a, "RGBA")
    b = im.getbbox()
    who = FRIEND[h]
    n = FACE[who][5]
    s = round((b[3] - b[1]) * 1.24 * n / (1.24 * n + .77 * (1 - n)) * 1.16)                 # the whole head, and a little of the collar
    mid = (FACE[who][0][0] + FACE[who][1][0]) / 2
    if h < 7: mid = shrunk(mid, 0)[0]
    cx = b[0] + (b[2] - b[0]) / 2 + (mid - 160) * a.shape[1] / 320 * .75
    y = b[1] - s * .02
    q = im.crop((int(cx - s / 2), int(y), int(cx + s / 2), int(y + s))).resize((256, 256), Image.LANCZOS)
    bg = Image.new("RGBA", q.size, BACK[h] + (255,))
    bg.alpha_composite(q)
    bg.convert("RGB").save(f"{OUT}/art/paper/face_{h}{'' if look == 0 else '_%d' % look}.png")


def facing(q, who, iris=None):
    """A small step towards us, enlarged to the size of the standing picture, given eyes and put back."""
    n = q.shape[0]
    im = Image.fromarray(q, "RGBA")
    ref = Image.fromarray(old(f"art/realm/npc/{who}.webp"), "RGBA").getbbox()
    b = im.getbbox()
    z = (ref[3] - ref[1]) / (b[3] - b[1])
    M = np.float32([[z, 0, 160 - (b[0] + b[2]) / 2 * z], [0, z, ref[3] - b[3] * z]])
    big = cv2.warpAffine(q, M, (320, 320), flags=cv2.INTER_CUBIC)
    lum = big[..., :3].astype(np.float32) @ np.array([.3, .59, .11], np.float32)
    dark = cv2.GaussianBlur(((lum < 60) & (big[..., 3] > 200)).astype(np.float32), (0, 0), 3.0)
    (x1, y1), (x2, y2) = FACE[who][:2]
    best, move = -1, (0, 0)
    for dy in range(-12, 13, 2):                                   # both eyes together, a few points around where they stand
        for dx in range(-22, 23, 2):
            around = [(y1 + 19, x1), (y2 + 19, x2), ((y1 + y2) / 2 + 7, (x1 + x2) / 2)]      # skin lies under eyes and between them, not hair
            between = min(lum[int(q + dy), int(p + dx)] for q, p in around)
            v = min(dark[int(y1 + dy), int(x1 + dx)], dark[int(y2 + dy), int(x2 + dx)]) - .12 * math.hypot(dx, dy) / 22 - (.6 if between < 85 else 0)
            if v > best: best, move = v, (dx, dy)
    out = person(big, who, iris, lambda x, y: (x + move[0], y + move[1]), 0, who)[0]
    M[:, :2] *= 1
    inv = cv2.invertAffineTransform(M)
    small = cv2.resize(out.clip(0, 255).astype(np.uint8), (320, 320), interpolation=cv2.INTER_AREA)
    return cv2.warpAffine(small, inv, (n, n), flags=cv2.INTER_AREA)


def walking(path, who, iris=None):
    """Sixteen small steps: the same big head, and in the row that faces us the same eyes."""
    a = old(path)
    n = a.shape[0] // 4
    out = np.zeros_like(a)
    for r in range(4):
        for k in range(4):
            q = a[r * n:r * n + n, k * n:k * n + n]
            if r == 0: q = facing(q, who, iris)
            q = storybook(q, FACE[who][5] + (.01 if r else 0), 1.24, .77)
            out[r * n:r * n + n, k * n:k * n + n] = q
    save(out, path)


def sheet(path, rows, cols, r):
    a = old(path)
    h, w = a.shape[0] // rows, a.shape[1] // cols
    out = a.astype(np.float32).copy()
    for i in range(rows):
        for k in range(cols):
            c = (slice(i * h, i * h + h), slice(k * w, k * w + w))
            if a[c][..., 3].max() > 0: out[c] = inked(a[c], r)
    save(out, path)


if __name__ == "__main__":
    for n in FACE:
        save(done(person(old(f"art/realm/npc/{n}.webp"), n, lash=0 if n in SHORT else .6, seed=n)[0], n), f"art/realm/npc/{n}.webp")
    for h, n in FRIEND.items():
        for look in range(3):
            a = person(old(f"art/realm/friend/{h}_{look}.webp"), n, IRIS.get(h), shrunk if h < 7 else (lambda x, y: (x, y)), 0 if n in SHORT else .6, h)[0]
            a = done(a, n)
            save(a, f"art/realm/friend/{h}_{look}.webp")
            portrait(a, h, look)
            if h in (3, 5, 6): walking(f"art/realm/friend/{h}_{look}_walk.webp", n, IRIS.get(h))
    for n in (2, 4, 6, 11): walking(f"art/realm/walk/npc_{n}.webp", n)
    print("friends and villagers")
    for w in range(3):
        for v in (0, 1, 7, 9): save(inked(old(f"art/paper/girl_{w}_{v}.png"), 3.4), f"art/paper/girl_{w}_{v}.png")
        save(inked(old(f"art/realm/rig/{w}_head.webp"), 2.2, False), f"art/realm/rig/{w}_head.webp")
        sheet(f"art/world/idle{w}.png", 8, 8, 1.3)
        for k in ("walk", "run", "jump"): sheet(f"art/realm/sis/{k}{w}.png", 8, 12, 1.3)
        f = old(f"art/paper/face_{w}.png")
        ground = f[2, 2].astype(np.float32)
        near = np.abs(f[..., :3] - ground[:3]).sum(2) < 22
        rim = cv2.dilate(near.astype(np.uint8), np.ones((3, 3), np.uint8), iterations=2) > 0
        f[rim, 3] = 0
        g = inked(f, 1.7, True, .8)
        g[rim, :3] = old(f"art/paper/face_{w}.png")[rim, :3]
        k = (np.abs(old(f"art/paper/face_{w}.png")[..., :3] - ground[:3]).sum(2) < 22)[..., None]
        Image.fromarray(np.where(k, ground[:3], g[..., :3]).clip(0, 255).astype(np.uint8), "RGB").save(f"{OUT}/art/paper/face_{w}.png")
    print("sisters")
