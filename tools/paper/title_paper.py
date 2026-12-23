"""The opening picture as a paper theatre: every layer of the painting is cut out, edged in cream
and laid over the one behind it, in a paper frame. Writes both languages.
    python3 tools/paper/title_paper.py
"""
import io
import os
import subprocess
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
raw = subprocess.run(["git", "show", "c5fca5d:art/ui/scene_title.webp"], cwd=OUT, capture_output=True, check=True).stdout
im = np.array(Image.open(io.BytesIO(raw)).convert("RGB"))
H, W = im.shape[:2]
CREAM = (255, 249, 234)


def poly(*p):
    m = np.zeros((H, W), np.uint8)
    cv2.fillPoly(m, [np.array(p, np.int32)], 1)
    return m


def cut(area, sure, rounds=6, keep=1):
    """GrabCut inside `area`, starting from what is surely the figure."""
    m = np.full((H, W), cv2.GC_BGD, np.uint8)
    m[area > 0] = cv2.GC_PR_BGD
    m[cv2.dilate(sure, np.ones((15, 15), np.uint8)) * area > 0] = cv2.GC_PR_FGD
    m[sure > 0] = cv2.GC_FGD
    ys, xs = np.nonzero(area)
    y0, y1, x0, x1 = max(0, ys.min() - 40), ys.max() + 40, max(0, xs.min() - 40), xs.max() + 40
    c = m[y0:y1, x0:x1].copy()
    cv2.grabCut(cv2.cvtColor(im[y0:y1, x0:x1], cv2.COLOR_RGB2BGR), c, None, np.zeros((1, 65)), np.zeros((1, 65)), rounds, cv2.GC_INIT_WITH_MASK)
    r = np.zeros((H, W), np.uint8)
    r[y0:y1, x0:x1] = (c & 1)
    return tidy(r, keep)


def tidy(r, keep=1, hole=900):
    r = cv2.morphologyEx(r, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, lb, st, _ = cv2.connectedComponentsWithStats(r)
    big = sorted(range(1, n), key=lambda i: -st[i, 4])[:keep]
    r = np.isin(lb, big).astype(np.uint8)
    n, lb, st, _ = cv2.connectedComponentsWithStats(1 - r)
    for i in range(1, n):
        if st[i, 4] < hole: r[lb == i] = 1
    return (cv2.GaussianBlur(r.astype(np.float32), (0, 0), 1.6) > .5).astype(np.uint8)


def line(m, *pts, w=9):
    cv2.polylines(m, [np.array(pts, np.int32)], False, 1, w)
    return m


# ------------------------------------------------------------------ the pieces
abigail = cut(poly((955, 165), (1035, 185), (1075, 380), (1060, 490), (1010, 490), (1035, 775), (790, 785), (795, 740), (870, 470), (815, 440), (790, 330), (860, 330), (880, 240)),
              line(poly((925, 215), (1000, 215), (1040, 330), (1045, 450), (1000, 440), (985, 490), (880, 480), (885, 430), (825, 350), (880, 370), (925, 330)) | poly((880, 490), (1000, 490), (1010, 715), (955, 715), (935, 560), (880, 715), (840, 715)), (830, 750), (865, 755)) | line(np.zeros((H, W), np.uint8), (970, 745), (1005, 750)))
arbel = cut(poly((1130, 205), (1190, 225), (1230, 330), (1280, 470), (1235, 500), (1260, 660), (1285, 760), (1035, 768), (1030, 700), (1070, 650), (1100, 480), (1070, 440), (1050, 270)),
            line(poly((1110, 240), (1185, 250), (1205, 330), (1170, 365), (1210, 390), (1190, 470), (1190, 640), (1140, 660), (1145, 700), (1080, 690), (1115, 560), (1115, 470), (1095, 430), (1130, 380)), (1125, 465), (1265, 480)) | line(np.zeros((H, W), np.uint8), (1212, 480), (1238, 690), w=12) | line(np.zeros((H, W), np.uint8), (1050, 735), (1220, 742), w=8) | cv2.circle(np.zeros((H, W), np.uint8), (1245, 725), 26, 1, -1) | cv2.circle(np.zeros((H, W), np.uint8), (1061, 733), 19, 1, -1))
avia = cut(poly((1300, 335), (1350, 350), (1400, 400), (1385, 470), (1425, 540), (1405, 620), (1410, 765), (1280, 768), (1290, 620), (1290, 490), (1262, 430), (1280, 380)),
           line(poly((1300, 385), (1370, 390), (1370, 455), (1340, 490), (1400, 510), (1405, 545), (1390, 605), (1300, 600), (1300, 500), (1290, 440)) | poly((1310, 615), (1380, 615), (1365, 700), (1300, 700)), (1305, 742), (1385, 745)))
parrot = cut(poly((1280, 200), (1340, 210), (1400, 220), (1480, 145), (1515, 160), (1480, 280), (1480, 340), (1420, 340), (1390, 300), (1300, 280)),
             poly((1350, 225), (1385, 220), (1410, 250), (1475, 180), (1470, 240), (1430, 285), (1455, 325), (1400, 290), (1360, 260), (1310, 245)))
# the bridge, and the branches that hang at the side
hsv = cv2.cvtColor(im, cv2.COLOR_RGB2HSV)
bridge = poly((300, 941), (330, 850), (430, 800), (560, 775), (700, 752), (810, 750), (1040, 748), (1300, 745), (1440, 745), (1480, 725), (1560, 690), (1672, 690), (1672, 941))
bridge = cut(cv2.dilate(bridge, np.ones((41, 41), np.uint8)), cv2.erode(bridge, np.ones((25, 25), np.uint8)))
bush = poly((0, 0), (105, 0), (130, 60), (50, 210), (60, 300), (180, 330), (215, 385), (170, 470), (200, 590), (190, 700), (310, 800), (360, 941), (0, 941))
bush = cut(cv2.dilate(bush, np.ones((35, 35), np.uint8)), cv2.erode(bush, np.ones((61, 61), np.uint8)))
# the far side: the castle on its hill, the woods, the mountains, the islands in the air
land = poly((0, 500), (180, 440), (300, 440), (380, 400), (460, 380), (520, 300), (570, 370), (640, 430), (770, 440), (800, 500), (1060, 500), (1440, 470), (1530, 480), (1650, 400), (1672, 400), (1672, 941), (0, 941))
castle = poly((440, 392), (452, 350), (464, 390), (474, 385), (477, 345), (484, 328), (491, 345), (494, 378), (508, 360), (515, 325), (526, 288), (538, 325), (542, 340), (556, 345), (562, 385), (569, 385), (571, 358), (577, 342), (584, 358), (587, 390), (593, 390), (594, 372), (598, 362), (603, 373), (605, 400), (622, 405), (628, 380), (634, 405), (660, 432), (704, 432), (710, 405), (715, 396), (720, 405), (727, 402), (733, 380), (740, 404), (752, 412), (756, 440), (700, 470), (440, 440))
land = tidy(cut(cv2.dilate(land, np.ones((61, 61), np.uint8)), cv2.erode(land, np.ones((71, 71), np.uint8))) | castle)
isles = [cut(poly(*a), poly(*b)) for a, b in (
    (((210, 320), (280, 295), (340, 330), (320, 400), (255, 410)), ((235, 345), (320, 345), (285, 375), (262, 385))),
    (((1425, 60), (1510, 0), (1615, 60), (1580, 110), (1530, 160), (1450, 100)), ((1450, 72), (1590, 68), (1540, 100), (1480, 95))),
    (((1225, 130), (1290, 110), (1350, 130), (1320, 190), (1270, 185)), ((1245, 138), (1335, 138), (1300, 155), (1270, 155))))]
isles[0] = tidy(isles[0] | poly((224, 342), (238, 330), (262, 326), (276, 305), (290, 318), (312, 324), (333, 344), (322, 352), (236, 352)))
# the name of the game
gold = (((hsv[..., 0] < 32) & (hsv[..., 2] > 105) & (hsv[..., 1] > 25)) | ((hsv[..., 2] > 200) & (hsv[..., 1] < 90))).astype(np.uint8) * poly((40, 60), (800, 60), (800, 236), (40, 236))
name = tidy(cv2.morphologyEx(cv2.dilate(gold, np.ones((7, 7), np.uint8)), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)), 1, 60)


def lay(base, m, rim=5, drop=(5, 8), blur=6, dark=.42, src=None):
    """One cut-out: its shadow, its cream edge, itself."""
    e = cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (rim * 2 + 1,) * 2))
    e = cv2.GaussianBlur(e.astype(np.float32), (0, 0), .9)
    s = cv2.GaussianBlur(cv2.warpAffine(e, np.float32([[1, 0, drop[0]], [0, 1, drop[1]]]), (W, H)), (0, 0), blur)[..., None] * dark
    base = base * (1 - s) + np.array([26, 14, 48], np.float32) * s
    e = e[..., None]
    base = base * (1 - e) + np.array(CREAM, np.float32) * e
    k = cv2.GaussianBlur(m.astype(np.float32), (0, 0), .7)[..., None]
    return base * (1 - k) + (im if src is None else src).astype(np.float32) * k


def picture(text, face):
    hidden = np.clip(abigail + arbel + avia + parrot + name + poly((120, 238), (735, 238), (735, 288), (120, 288)), 0, 1)
    hidden = cv2.dilate(hidden, np.ones((13, 13), np.uint8))
    small = cv2.inpaint(cv2.resize(im, (W // 2, H // 2), interpolation=cv2.INTER_AREA), cv2.resize(hidden, (W // 2, H // 2), interpolation=cv2.INTER_NEAREST), 6, cv2.INPAINT_TELEA)
    clean = np.where(hidden[..., None] > 0, cv2.resize(small, (W, H)), im).astype(np.uint8)
    a = clean.astype(np.float32)
    a = np.clip(a * 1.04 + 6, 0, 255)
    for q in isles: a = lay(a, q, 4, (4, 6), 4, src=clean)
    a = lay(a, land, 5, (0, -3), 9, .5, src=clean)
    a = lay(a, bridge, 6, (0, -4), 11, .55, src=clean)
    a = lay(a, bush, 6, (7, 5), 8, .5)
    a = lay(a, name, 7, (5, 9), 6, .5)
    for q in (abigail, arbel, avia): a = lay(a, q, 7, (8, 9), 7, .5)
    a = lay(a, parrot, 6, (12, 18), 9, .4)
    p = Image.fromarray(a.clip(0, 255).astype(np.uint8)).convert("RGBA")
    # a torn strip with the line under the name
    size = 34
    f = OUT + "/fonts/" + face
    while ImageFont.truetype(f, size).getlength(text) > 500: size -= .5
    font = ImageFont.truetype(f, size)
    w = font.getlength(text) / 2 + 34
    cx, cy = 430, 268
    edge = [(cx - w + (8 if i % 2 else 0), cy - 27 + 54 * i / 6) for i in range(7)] + [(cx + w - (8 if i % 2 else 0), cy + 27 - 54 * i / 6) for i in range(7)]
    for d, c in (((3, 6), (26, 14, 48, 90)), ((0, 0), (238, 127, 159, 255))):
        t = Image.new("RGBA", (W * 2, H * 2))
        ImageDraw.Draw(t).polygon([((x + d[0]) * 2, (y + d[1]) * 2) for x, y in edge], fill=c)
        p.alpha_composite(t.resize((W, H), Image.LANCZOS))
    ImageDraw.Draw(p).text((cx, cy), text, font=font, fill=(255, 255, 255, 255), anchor="mm")
    return p.convert("RGB")


if __name__ == "__main__":
    picture("מסע האחיות בעולם החלומות", "NotoSansHebrew-Bold.ttf").save(OUT + "/art/ui/scene_title.webp", quality=92)
    picture("A Sisters’ Journey Through the World of Dreams", "NotoSans-Bold.ttf").save(OUT + "/art/ui/scene_title_en.webp", quality=92)
