"""The paper pieces of the opening card, Katalan Studio Presents.
Run:  python3 tools/paper/studio.py <the studio portrait>
Writes art/studio/*.webp. The portrait is only cut out of its dark background; the drawing itself stays as it is.
"""
import math, os, random, site, sys
sys.path.append(site.getusersitepackages())
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(__file__), "../../art/studio")
F = "/System/Library/Fonts/Supplemental/"
CREAM = (255, 249, 234)
VIOLET, ORANGE, LIME, BLUE, SUN = (124, 58, 237), (249, 115, 22), (163, 230, 53), (37, 99, 235), (250, 204, 21)
NIGHT = (22, 18, 48)
EDGE = [(67,112),(72,103),(84,102),(97,112),(110,160),(123,203),(127,200),(117,70),(124,55),(137,52),(150,63),(154,120),(162,191),(168,110),(166,45),(174,34),(186,30),(200,38),(203,50),(203,188),(211,186),(228,75),(236,60),(250,56),(264,66),(265,85),(249,200),(248,264),(275,235),(300,205),(322,195),(341,205),(340,220),(320,247),(290,302),(265,337),(224,368),(234,378),(236,400),(229,455),(240,462),(244,490),(232,540),(234,620),(242,638),(270,650),(330,655),(352,660),(400,646),(467,641),(470,620),(490,603),(513,595),(500,580),(480,547),(461,515),(454,490),(436,488),(428,460),(418,400),(413,360),(415,345),(425,338),(422,320),(412,270),(410,230),(418,195),(430,165),(458,133),(500,108),(550,91),(600,85),(650,88),(700,103),(740,133),(764,165),(774,200),(776,250),(773,300),(790,299),(808,313),(820,350),(817,390),(802,440),(787,464),(767,467),(766,520),(800,519),(850,526),(890,543),(917,570),(926,600),(924,628),(940,650),(945,680),(942,705),(977,740),(1002,770),(1022,820),(1042,900),(1050,980),(1055,1060),(1055,1140),(1047,1220),(1022,1287),(987,1327),(942,1352),(892,1370),(890,1376),(328,1376),(325,1330),(333,1300),(318,1275),(323,1255),(348,1170),(353,1080),(363,960),(366,920),(300,895),(200,852),(120,807),(70,777),(43,740),(35,690),(35,600),(43,500),(58,455),(78,435),(76,405),(88,375),(106,370),(93,320),(85,270),(86,230),(73,170)]


def rim(im, r, col=CREAM, soft=1.0):
    pad = r + 6
    big = Image.new("RGBA", (im.width + pad * 2, im.height + pad * 2))
    big.paste(im, (pad, pad))
    a = big.getchannel("A").point(lambda q: 255 if q > 120 else 0)
    # a true round brush, two passes of it are plenty
    k = a
    left = r
    while left > 0:
        s = min(left, 7)
        k = k.filter(ImageFilter.MaxFilter(s * 2 + 1)).filter(ImageFilter.GaussianBlur(s * .6)).point(lambda q: 255 if q > 128 else 0)
        left -= s
    k = k.filter(ImageFilter.GaussianBlur(3)).point(lambda q: max(0, min(255, (q - 104) * 5)))
    out = Image.new("RGBA", big.size, col + (0,))
    out.putalpha(k)
    out.alpha_composite(big)
    return out


def save(im, name, q=90):
    p = os.path.join(OUT, name + ".webp")
    im.save(p, "WEBP", quality=q, method=6)
    print(name, im.size, os.path.getsize(p) // 1024, "KB")


def portrait(path):
    im = Image.open(path).convert("RGB").crop((40, 1180, 1179, 2556))
    px = im.load()
    disc = [(1155 + math.cos(i / 90 * math.tau) * 216, 1241 + math.sin(i / 90 * math.tau) * 216) for i in range(90)]
    palm(im, px, [(70,264),(125,264),(99,306),(133,306),(74,366),(91,320),(61,320)])
    unglass(im, px, [(985,785),(1029,785),(1008,818),(1035,818),(987,868),(1001,830),(976,830)], (.70, .70, .95), (71, 58, 4))
    unglass(im, px, disc, (.56, .56, .56), (55, 25, 104))
    # the hand fades into the dark at the fingertips: give it its light back
    for y in range(20, 270):
        for x in range(50, 350):
            g = 1 + .62 * (max(0, 190 - y) / 160) ** 1.5 + max(0, (170 - x) / 100) * .42 * min(1, (270 - y) / 90)
            c = px[x, y]
            if c[0] > 40:
                px[x, y] = tuple(min(255, round(v * min(g, 238 / max(c)))) if max(c) * g > 238 else round(v * g) for v in c)
    return im


def unglass(im, px, poly, keep, add):
    """A coloured shape was laid over the figure like glass: what is seen is keep * the figure + add. Take it off again."""
    m = Image.new("L", im.size)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    wide, thin, mp = m.filter(ImageFilter.MaxFilter(5)).load(), m.filter(ImageFilter.MinFilter(5)).load(), m.load()
    b = m.filter(ImageFilter.MaxFilter(5)).getbbox()
    seam = Image.new("L", im.size)
    sp = seam.load()
    for y in range(b[1], b[3]):
        for x in range(b[0], b[2]):
            if mp[x, y]: px[x, y] = tuple(max(0, min(255, round((px[x, y][c] - add[c]) / keep[c]))) for c in range(3))
            if wide[x, y] and not thin[x, y]: sp[x, y] = 255
    im.paste(im.filter(ImageFilter.MedianFilter(9)), (0, 0), seam)


def palm(im, px, poly):
    """The bolt on the palm covers nothing but plain skin: carry the skin beside it across."""
    m = Image.new("L", im.size)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    m = m.filter(ImageFilter.MaxFilter(5))
    mp, b = m.load(), m.getbbox()
    for y in range(b[1], b[3]):
        xs = [x for x in range(b[0], b[2]) if mp[x, y]]
        if not xs: continue
        side = [px[max(xs) + 3 + i, y] for i in range(6)]
        skin = tuple(sum(c[i] for c in side) // 6 for i in range(3))
        for x in xs: px[x, y] = skin if px[x, y][0] > 130 else (4, 4, 12)


LIP = [(105, 394), (120, 401), (140, 407), (164, 409.5), (189, 408), (213, 401)]
SCALE, RIM = .76, 13


def grow(polygon, size):
    m = Image.new("L", (size[0] * 4, size[1] * 4))
    ImageDraw.Draw(m).polygon([(x * 4, y * 4) for x, y in polygon], fill=255)
    return m.resize(size, Image.LANCZOS).filter(ImageFilter.GaussianBlur(2.2)).point(lambda q: max(0, min(255, (q - 112) * 8)))


def layers(im):
    """Three papers: the figure, the waving hand, and the front of the cuff that the hand goes into."""
    i0, i1 = EDGE.index((224, 368)), EDGE.index((106, 370))
    hand = EDGE[i1 + 1:] + EDGE[:i0] + [(219, 371), (213, 401), (210, 440), (110, 440), (105, 394)]
    body = EDGE[i0 + 1:i1] + [(106, 368), (125, 364), (160, 362), (190, 365), (222, 374)]
    h = im.copy()
    px = h.load()
    for x in range(95, 226):
        near = min(range(len(LIP) - 1), key=lambda i: abs(LIP[i][0] + 12 - x))
        (x0, y0), (x1, y1) = LIP[near], LIP[near + 1]
        y = int(y0 + (y1 - y0) * max(0, min(1, (x - x0) / (x1 - x0)))) - 5
        for q in range(y, 452): px[x, q] = px[max(110, min(208, x)), y]
    h = h.convert("RGBA")
    h.putalpha(grow(hand, im.size))
    b = im.copy()
    d = ImageDraw.Draw(b)
    d.polygon([(105, 366), (125, 362), (160, 360), (190, 363), (220, 372), (214, 402)] + LIP[::-1], fill=(30, 8, 84))
    d.line([(104, 368), (125, 363), (160, 361), (190, 364), (222, 374)], fill=(112, 44, 204), width=9)
    b = b.convert("RGBA")
    b.putalpha(grow(body, im.size))
    c = im.convert("RGBA")
    cuff = [(88, 385), (94, 388)] + LIP + [(228, 392), (235, 385), (232, 440), (228, 458), (190, 474), (150, 476), (100, 462), (80, 445)]
    c.putalpha(ImageChops.darker(grow(cuff, im.size), b.getchannel("A")))
    return b, h, c


def text(ch, font, col, r, size, index=0, turn=0):
    f = ImageFont.truetype(F + font, size, index=index)
    b = f.getbbox(ch)
    im = Image.new("RGBA", (b[2] - b[0] + 20, b[3] - b[1] + 20))
    ImageDraw.Draw(im).text((10 - b[0], 10 - b[1]), ch, font=f, fill=col + (255,))
    im = rim(im, r)
    return im.rotate(turn, Image.BICUBIC, expand=True) if turn else im


def cloud(col, w, h, seed):
    rnd = random.Random(seed)
    k = 3
    im = Image.new("RGBA", (w * k, h * k))
    d = ImageDraw.Draw(im)
    dark = tuple(round(c * .86) for c in col)
    dots = []
    for i in range(15):
        a = i / 15 * math.tau
        r = rnd.uniform(.17, .25) * min(w, h)
        dots.append((w / 2 + math.cos(a) * (w / 2 - r - 8), h / 2 + math.sin(a) * (h / 2 - r - 8), r))
    d.ellipse([w * .12 * k, h * .12 * k, w * .88 * k, h * .88 * k], fill=dark + (255,))
    for x, y, r in dots:
        d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=dark + (255,))
    for x, y, r in dots[::2] + [(w * .5, h * .5, min(w, h) * .3), (w * .4, h * .4, min(w, h) * .2)]:
        r *= .78
        d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=col + (255,))
    return rim(im.resize((w, h), Image.LANCZOS), 8)


def shape(pts, col, r=7, k=4):
    w = max(p[0] for p in pts) + 6
    h = max(p[1] for p in pts) + 6
    im = Image.new("RGBA", (w * k, h * k))
    ImageDraw.Draw(im).polygon([((x + 3) * k, (y + 3) * k) for x, y in pts], fill=col + (255,))
    return rim(im.resize((w, h), Image.LANCZOS), r)


def star(col, s=60):
    return shape([(round(s + math.sin(i * math.pi / 5) * s * (1 if i % 2 == 0 else .43)), round(s - math.cos(i * math.pi / 5) * s * (1 if i % 2 == 0 else .43))) for i in range(10)], col)


def grain(im, by, seed=1):
    """The tooth of real paper."""
    rnd = random.Random(seed)
    n = Image.effect_noise((im.width // 2, im.height // 2), 26).resize(im.size, Image.BICUBIC).filter(ImageFilter.GaussianBlur(.8))
    n = n.point(lambda v: round(128 + (v - 128) * by))
    return ImageChops.overlay(im, Image.merge("RGB", (n, n, n)))


def sheets():
    W, H = 2000, 1200
    k = Image.new("RGB", (W, H), NIGHT)
    d = ImageDraw.Draw(k)
    rnd = random.Random(7)
    # rays of slightly lighter card behind the names
    for i in range(24):
        if i % 2: continue
        a, b = i / 24 * math.tau, (i + 1) / 24 * math.tau
        d.polygon([(620, 700), (620 + math.cos(a) * 2400, 700 + math.sin(a) * 2400), (620 + math.cos(b) * 2400, 700 + math.sin(b) * 2400)], fill=(29, 24, 62))
    for i in range(70):
        x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.choice([2, 3, 3, 5])
        d.ellipse([x - r, y - r, x + r, y + r], fill=rnd.choice([(74, 62, 130), (58, 50, 108), (96, 80, 150)]))
    d.rounded_rectangle([26, 26, W - 26, H - 26], 26, outline=(70, 58, 126), width=3)
    save(grain(k, .5), "inside", 88)
    # the outside of the folded letter: violet wrapping paper, one motif to a panel
    pw, ph = 500, 600
    one = Image.new("RGB", (pw * 2, ph * 2), VIOLET)
    d = ImageDraw.Draw(one)
    for y in range(-1, 9):
        for x in range(-1, 7):
            cx, cy = x * 170 + (y % 2) * 85, y * 150
            if (x + y) % 2:
                p = [(24,0),(66,0),(50,38),(78,38),(18,104),(34,58),(4,58)]
                d.polygon([(cx + a, cy + b) for a, b in p], fill=(143, 84, 246))
            else:
                d.polygon([(cx + 40 + math.sin(i * math.pi / 5) * (34 if i % 2 == 0 else 15), cy + 50 - math.cos(i * math.pi / 5) * (34 if i % 2 == 0 else 15)) for i in range(10)], fill=(108, 44, 214))
    save(grain(one.resize((pw, ph), Image.LANCZOS), .5, 3), "outside", 86)


def crown():
    k = 4
    im = Image.new("RGBA", (190 * k, 130 * k))
    d = ImageDraw.Draw(im)
    pts = [(18, 88), (48, 22), (95, 78), (142, 12), (172, 88)]
    d.line([(x * k, y * k) for x, y in pts], fill=LIME + (255,), width=13 * k, joint="curve")
    for x, y in pts:
        d.ellipse([(x - 6) * k, (y - 6) * k, (x + 6) * k, (y + 6) * k], fill=LIME + (255,))
    d.rounded_rectangle([20 * k, 106 * k, 170 * k, 120 * k], 6 * k, fill=LIME + (255,))
    return rim(im.resize((190, 130), Image.LANCZOS), 7)


def tape():
    f = ImageFont.truetype(F + "SignPainter.ttc", 120)
    s = "presents"
    b = f.getbbox(s)
    w, h = b[2] - b[0] + 130, 150
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)
    z = 11
    pts = [(0, 0)] + [(z if i % 2 else 0, i * h / 14) for i in range(1, 14)] + [(0, h), (w, h)] + [(w - (z if i % 2 else 0), h - i * h / 14) for i in range(1, 14)] + [(w, 0)]
    d.polygon(pts, fill=(255, 226, 120, 255))
    for x in range(-h, w, 44):
        d.polygon([(x, h), (x + 16, h), (x + 16 + h, 0), (x + h, 0)], fill=(255, 214, 88, 255))
    m = Image.new("L", im.size)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    im.putalpha(m)
    d.text((65 - b[0], h / 2 - (b[1] + b[3]) / 2), s, font=f, fill=NIGHT + (255,))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    body, hand, cuff = layers(portrait(sys.argv[1]))
    def fit(q): return q.resize((round(q.width * SCALE), round(q.height * SCALE)), Image.LANCZOS)
    body = fit(rim(body, RIM))
    save(body, "ben", 92)
    pad = RIM + 6
    where = {}
    def piece(q, box, name):            # box is in the pixels of the drawing; `where` in the pixels of ben.webp
        out = fit(q.crop(box))
        where[name] = (round((box[0]) * SCALE), round((box[1]) * SCALE))
        return out
    whole = Image.new("RGBA", (cuff.width + pad * 2, cuff.height + pad * 2))
    whole.paste(cuff, (pad, pad))
    # every loose piece on one page, so the opening needs a single picture
    parts = {}
    for i, (ch, col) in enumerate(zip("KATALAN", [VIOLET, ORANGE, LIME, SUN, BLUE, ORANGE, LIME])):
        parts["a%d" % i] = text(ch, "Arial Black.ttf", col, 9, 200)
    for i, ch in enumerate("STUDIO"):
        parts["b%d" % i] = text(ch, "Arial Black.ttf", (91, 38, 190), 8, 122)
    parts["hand"] = piece(rim(hand, RIM), (48, 12, 380, 480), "hand")
    parts["cuff"] = piece(whole, (90, 390, 270, 505), "cuff")
    print("const BEN=Vector2(%d,%d)" % body.size, where, "pivot", ((160 + pad) * SCALE, (415 + pad) * SCALE))
    parts["tape"] = tape()
    parts["crown"] = crown()
    parts["star0"] = star(SUN)
    parts["star1"] = star(LIME, 44)
    parts["bolt"] = shape([(30,0),(84,0),(64,48),(100,48),(24,132),(42,74),(4,74)], LIME)
    parts["bolt1"] = shape([(30,0),(84,0),(64,48),(100,48),(24,132),(42,74),(4,74)], ORANGE)
    parts["cloud0"] = cloud(ORANGE, 400, 330, 2)
    parts["cloud1"] = cloud(LIME, 420, 330, 5)
    parts["cloud2"] = cloud(BLUE, 440, 350, 9)
    parts["seal"] = seal()
    W = 1500
    x = y = row = 0
    at = {}
    for n, im in sorted(parts.items(), key=lambda q: -q[1].height):
        if x + im.width + 6 > W:
            x, y, row = 0, y + row + 6, 0
        at[n] = (x, y, im.width, im.height)
        x += im.width + 6
        row = max(row, im.height)
    page = Image.new("RGBA", (W, y + row), CREAM + (0,))
    for n, im in parts.items():
        page.paste(im, at[n][:2])
    save(page, "bits", 92)
    print("const PAGE=Vector2(%d,%d)" % page.size)
    print("const AT={" + ",".join('"%s":Rect2(%d,%d,%d,%d)' % ((n,) + at[n]) for n in parts) + "}")
    sheets()


def seal():
    k = 4
    n, r0, r1 = 18, 82, 72
    im = Image.new("RGBA", (180 * k, 180 * k))
    d = ImageDraw.Draw(im)
    d.polygon([((90 + math.cos(i * math.pi / n) * (r0 if i % 2 else r1)) * k, (90 + math.sin(i * math.pi / n) * (r0 if i % 2 else r1)) * k) for i in range(n * 2)], fill=SUN + (255,))
    d.ellipse([32 * k, 32 * k, 148 * k, 148 * k], outline=(214, 158, 6, 255), width=3 * k)
    p = [(30,0),(84,0),(64,48),(100,48),(24,132),(42,74),(4,74)]
    d.polygon([((55 + a * .68) * k, (46 + b * .68) * k) for a, b in p], fill=(91, 38, 190, 255))
    return rim(im.resize((180, 180), Image.LANCZOS), 6)


main()
