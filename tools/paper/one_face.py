"""One face for every sister, everywhere.

The front portrait, the turned heads of the first walking sheets and the clothes of the
sprite pack come from different painters. This puts the same painted head (five views)
on the pack's bodies for the town, the field, the talks and the notebook, and on the
jointed figure that fights.
Run after heroes.py:  python3 tools/paper/one_face.py <painted project>
"""
import colorsys, json, math, os, sys
from multiprocessing import Pool
from PIL import Image, ImageChops, ImageDraw, ImageFilter

SRC = sys.argv[1]
OUT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")) if len(sys.argv) < 3 else sys.argv[2]
A = "art/realm/"
CREAM = (255, 249, 234)
# where each head ends, in fifths of a pixel from (40, first row) of a 160 x 200 cell
TOP = [[5, 6, 8, 10, 5], [13, 15, 16, 17, 16], [40, 43, 44, 45, 42]]
CUT = [
    [[(-200, 388), (105, 380), (118, 370), (165, 374), (200, 380), (240, 374), (280, 370), (292, 380), (400, 388)],
     [(-200, 392), (110, 388), (130, 370), (175, 375), (215, 374), (275, 370), (400, 370)],
     [(-200, 392), (125, 388), (140, 368), (170, 377), (230, 364), (250, 360), (310, 368), (400, 368)],
     [(-200, 392), (210, 384), (225, 366), (245, 350), (290, 354), (400, 354)],
     [(-200, 382), (100, 378), (140, 382), (260, 382), (300, 378), (400, 387)]],
    [[(-200, 365), (150, 368), (160, 387), (240, 387), (250, 368), (400, 365)],
     [(-200, 362), (140, 362), (175, 374), (225, 382), (270, 377), (290, 367), (400, 362)],
     [(-200, 362), (150, 362), (170, 377), (235, 377), (245, 363), (270, 372), (310, 374), (400, 372)],
     [(-200, 352), (130, 352), (160, 364), (235, 364), (245, 356), (290, 362), (400, 362)],
     [(-200, 346), (150, 354), (165, 370), (235, 370), (250, 354), (400, 346)]],
    [[(-200, 350), (150, 352), (165, 374), (240, 374), (250, 352), (400, 350)],
     [(-200, 352), (140, 341), (180, 352), (235, 354), (245, 341), (290, 346), (400, 341)],
     [(-200, 336), (165, 331), (175, 347), (225, 347), (240, 339), (300, 345), (400, 341)],
     [(-200, 331), (130, 326), (170, 336), (235, 336), (245, 329), (290, 334), (400, 331)],
     [(-200, 336), (150, 336), (170, 352), (230, 352), (250, 336), (400, 331)]]]
CHIN = [[81, 82, 83, 84, 82], [89, 90, 90, 91, 90], [112, 112, 113, 113, 112]]      # row of the collar in a cell
FACE = [(262, 498), (268, 529), (240, 521)]                                          # middle and chin of the big portrait, 480 wide
BIG = [1.31, 1.25, 1.16]                                                             # head size on the pack's bodies
BODY = [.72, .78, .93]


def hsv(p):
    h, s, v = colorsys.rgb_to_hsv(p[0] / 255, p[1] / 255, p[2] / 255)
    return h * 360, s, v


def bleed(im, n=3):
    """Spreads colour under the transparent rim so that scaling never darkens it."""
    out = im
    for _ in range(n):
        under = out.filter(ImageFilter.GaussianBlur(1.1))
        a = under.getchannel("A").point(lambda v: 255 if v > 6 else 0)
        base = Image.new("RGBA", im.size)
        px, qx = under.load(), base.load()
        for y in range(im.height):
            for x in range(im.width):
                if px[x, y][3] > 6:
                    qx[x, y] = px[x, y][:3] + (255,)
        base.alpha_composite(out)
        out = base
    return out.convert("RGB")


def grow(im, k, sharp=60, soft=.38):
    """A clean enlargement: colour and outline are scaled apart."""
    size = (round(im.width * k), round(im.height * k))
    rgb = bleed(im).resize(size, Image.LANCZOS)
    a = im.getchannel("A").resize(size, Image.LANCZOS)
    if k > 1.5:
        rgb = rgb.filter(ImageFilter.UnsharpMask(k * .7, sharp, 1))
        a = a.filter(ImageFilter.GaussianBlur(k * soft)).point(lambda v: max(0, min(255, int((v - 88) * 3))))
    out = rgb.convert("RGBA")
    out.putalpha(a)
    return out


def head(w, v):
    """One view of a head, alone in its 160 x 200 cell."""
    m = Image.open(f"{SRC}/art/idle{w}.webp").convert("RGBA").crop((0, v * 200, 160, v * 200 + 200))
    lim = Image.new("L", (640, 800), 0)
    line = [((40 + x / 5) * 4, (TOP[w][v] + y / 5) * 4) for x, y in CUT[w][v]]
    ImageDraw.Draw(lim).polygon([(0, 0), (640, 0), (640, line[-1][1])] + line[::-1] + [(0, line[0][1])], fill=255)
    m.putalpha(ImageChops.multiply(m.getchannel("A"), lim.resize((160, 200), Image.BOX)))
    px = m.load()
    low = max(y for _, y in line) / 4
    for y in range(int(low) - 9, min(200, int(low) + 2)):                             # threads of cloth left on the cut
        for x in range(160):
            if px[x, y][3]:
                h, s, b = hsv(px[x, y])
                if (s < .2 and b > .5) or 275 < h < 356 or (s > .72 and (h > 350 or h < 8)):
                    px[x, y] = (0, 0, 0, 0)
    return m


def portrait(w):
    """The large front view: 480 wide, with where its middle and chin are."""
    im = Image.open(f"{SRC}/art/face{w}.webp").convert("RGBA")
    im = im.crop(im.getbbox())
    im = grow(im, 480 / im.width, 40)
    cut, left, right = [(9999, 0, 0), (505, 182, 352), (498, 166, 314)][w]
    p = im.load()
    chin = FACE[w][1]
    for y in range(min(cut, chin), im.height):
        for x in range(im.width):
            if y > chin + 6 or (y > cut and (x < left or x > right)):
                p[x, y] = (0, 0, 0, 0)
    for y in range(chin - 34, im.height):                                             # what is left of her old collar
        for x in range(im.width):
            if p[x, y][3] and 270 < hsv(p[x, y])[0] < 357:
                p[x, y] = (0, 0, 0, 0)
    if w == 0:                                                                        # her locks end in curls, not in a straight cut
        for x in range(im.width):
            if not 165 < x < 352:
                end = chin - 8 - 15 * abs(math.sin(x / 21)) - (max(0, 70 - x) + max(0, x - 405)) * .45
                for y in range(int(end) - 3, im.height):
                    r, g, b, a = p[x, y]
                    p[x, y] = (r, g, b, max(0, min(a, int((end - y) * 85))))
    return im.crop((0, 0, 480, min(im.height, chin + 6)))


# how many cell pixels one pixel of the large portrait is worth
def unit(w):
    c = head(w, 0).getbbox()
    return (c[2] - c[0]) / 480


def cloth(w, p):
    if p[3] < 120:
        return False
    h, s, v = hsv(p)
    return (s < .2 and v > .78) if w == 0 else (288 < h < 346 and s > .08 and v > .6) if w == 1 else (328 < h and s > .55 and v > .5)


def hairy(p):
    r, g, b, a = p
    return a > 40 and max(r, g, b) < 150 and r >= g >= b - 6 and r - b > 12


def skin(p):
    h, s, v = hsv(p)
    return p[3] > 60 and v > .6 and s > .22 and (h < 42 or h > 350)


def body(q, w, r):
    """The figure without its head. Returns it with the collar's place."""
    px = q.load()
    W, H = q.size
    side = r in (1, 2, 3)
    top = next(y for y in range(H) if sum(1 for x in range(W) if hairy(px[x, y])) >= 5)
    deep = [44, 40, 38][w]
    crown = sorted(x for y in range(top + 6, top + 26) for x in range(W) if hairy(px[x, y]) or skin(px[x, y]))
    mid = crown[len(crown) // 2]
    if not side:
        face = [x for y in range(top + 16, top + deep - 6) for x in range(mid - 26, mid + 27) if skin(px[x, y])] if r == 0 else []
        if face:
            mid = (min(face) + max(face)) / 2
    near_ = 40 if side else 15
    gt = None
    for y in range(top + deep, H):
        if sum(1 for x in range(W) if abs(x - mid) <= near_ and cloth(w, px[x, y])) >= ([9, 14, 14] if side else [6, 12, 12])[w]:
            gt = y
            break
    xs = sorted(x for y in range(gt, gt + [16, 11, 10][w]) for x in range(W) if cloth(w, px[x, y]) and (side or abs(x - mid) < 34))
    cx = (xs[len(xs) // 10] + xs[-len(xs) // 10 - 1]) / 2 if side else mid if r == 0 else (mid + (xs[len(xs) // 10] + xs[-len(xs) // 10 - 1]) / 2) / 2
    out = q.copy()
    o = out.load()
    none = (0, 0, 0, 0)
    ry = (gt - top) / 2 + 3
    for y in range(0, gt):
        for x in range(W):
            if o[x, y][3] and (side or hairy(px[x, y]) or ((x - mid) / [31, 30, 30][w]) ** 2 + ((y - (top + gt) / 2) / ry) ** 2 < 1):
                o[x, y] = none
    if side:                                                                          # the jaw reaches below the collar
        st = [(x, gt) for x in range(int(cx) + 5, W) if not cloth(w, px[x, gt])]
        front = max([x for y in range(top + 10, gt - 12) for x in range(W) if px[x, y][3] > 60] or [W])   # hands further out are hands
        st = [p for p in st if p[0] <= front]
        seen = set(st)
        while st:
            x, y = st.pop()
            o[x, y] = none
            for u, t in ((x + 1, y), (x - 1, y), (x, y + 1)):
                if (u, t) not in seen and int(cx) + 3 < u <= front and t < gt + 13 and px[u, t][3] > 20 and not cloth(w, px[u, t]):
                    seen.add((u, t))
                    st.append((u, t))
    for y in range(gt, min(H, gt + [48, 24, 16][w])):                                 # locks lying on the shoulders
        row = [x for x in range(W) if cloth(w, px[x, y])]
        if not row:
            continue
        a, b = min(row), max(row)
        for x in range(W):
            p = px[x, y]
            if hairy(p) and p[0] - p[2] > 14 and max(p[:3]) > 48 and sum(1 for t in range(y - 2, y + 3) for u in range(max(0, x - 2), min(W, x + 3)) if hairy(px[u, t])) > 13:
                if a < x < b:
                    o[x, y] = px[min(row, key=lambda k: abs(k - x)), y]
                elif y < gt + 34:
                    near = [px[k, y] for k in range(max(0, x - 5), min(W, x + 6)) if skin(px[k, y])]
                    o[x, y] = near[0] if near and w == 0 and not side else none
    for _ in range(2):                                                                # ink that no longer outlines anything
        gone = []
        for y in range(max(0, gt - 40), min(H, gt + 36)):
            for x in range(2, W - 2):
                p = o[x, y]
                if p[3] and max(p[:3]) < 120 and not any(o[u, t][3] > 60 and max(o[u, t][:3]) > 150 for t in range(y - 2, y + 3) for u in range(x - 2, x + 3)):
                    gone.append((x, y))
        for g in gone:
            o[g] = none
    # drop crumbs that hang in the air
    lab, sizes, n = {}, {}, 0
    for y in range(H):
        for x in range(W):
            if o[x, y][3] > 60 and (x, y) not in lab:
                n += 1
                st, c = [(x, y)], 0
                lab[(x, y)] = n
                while st:
                    X, Y = st.pop()
                    c += 1
                    for u, t in ((X + 1, Y), (X - 1, Y), (X, Y + 1), (X, Y - 1)):
                        if 0 <= u < W and 0 <= t < H and (u, t) not in lab and o[u, t][3] > 60:
                            lab[(u, t)] = n
                            st.append((u, t))
                sizes[n] = c
    main = max(sizes, key=sizes.get)
    for (x, y), k in lab.items():
        if k != main and sizes[k] < 260:
            o[x, y] = (0, 0, 0, 0)
    return out, cx, gt


def edge(im, r):
    a = im.getchannel("A").point(lambda q: 255 if q > 100 else 0)
    k = a.filter(ImageFilter.GaussianBlur(r)).point(lambda q: 255 if q > 26 else 0).filter(ImageFilter.GaussianBlur(.9))
    out = Image.new("RGBA", im.size, CREAM + (0,))
    out.putalpha(k)
    out.alpha_composite(im)
    return out


HEADS = {}


def whole(q, w, r, k=1, lean=0.0, big=None):
    """A frame of the pack with the painted head on it, k times larger."""
    b, cx, gt = body(q, w, r)
    H, foot = q.height, 272
    top = b.getbbox()[1]
    tall = BODY[w]
    size = (q.width * k, round((foot + 8 - top) * tall * k))
    part = b.crop((0, top, q.width, foot + 8))
    part = grow(part, k, 60, .85) if k > 1 else part
    part = part.resize(size, Image.LANCZOS)
    out = Image.new("RGBA", (q.width * k, H * k))
    y0 = round(foot * k - (foot - top) * tall * k)
    out.alpha_composite(part, (0, y0))
    neck = foot - (foot - gt) * tall + 1.5
    if big is not None:
        s = BIG[w] * unit(w) * k
        z = big.resize((round(big.width * s), round(big.height * s)), Image.LANCZOS)
        at = (round(cx * k - FACE[w][0] * s), round(neck * k - FACE[w][1] * s))
    else:
        if (w, r) not in HEADS:
            HEADS[(w, r)] = head(w, r)
        s = BIG[w] * k
        z = grow(HEADS[(w, r)], s)
        at = (round(cx * k - 80 * s), round(neck * k - CHIN[w][r] * s))
    if lean:
        z = z.rotate(lean, Image.BICUBIC, center=(z.width / 2, neck * k - at[1]))
    lay = Image.new("RGBA", out.size)
    lay.paste(z, at)
    out.alpha_composite(lay)
    return out


def sheet(a):
    rel, w, cols, lean = a
    im = Image.open(os.path.join(SRC, rel)).convert("RGBA")
    out = Image.new("RGBA", im.size)
    memo = {}
    for r in range(5):
        for c in range(cols):
            q = im.crop((c * 240, r * 300, c * 240 + 240, r * 300 + 300))
            key = q.tobytes()
            if key not in memo:
                memo[key] = edge(whole(q, w, r, 1, -lean if r in (1, 2, 3) else 0), 5.4)
            out.paste(memo[key], (c * 240, r * 300))
            if 0 < r < 4:
                out.paste(memo[key].transpose(Image.FLIP_LEFT_RIGHT), (c * 240, (8 - r) * 300))
        memo.clear()
    os.makedirs(os.path.dirname(os.path.join(OUT, rel)), exist_ok=True)
    out.save(os.path.join(OUT, rel))
    return rel


def girls(w):
    """Large standing pictures for talks: 0 front, 1 and 7 turned, 9 arms up."""
    big = portrait(w)
    os.makedirs(f"{OUT}/art/paper", exist_ok=True)
    idle = Image.open(f"{SRC}/art/world/idle{w}.png").convert("RGBA")
    jump = Image.open(f"{SRC}/{A}sis/jump{w}.png").convert("RGBA")
    f = edge(whole(idle.crop((0, 0, 240, 300)), w, 0, 3, 0, big), 9)
    f.save(f"{OUT}/art/paper/girl_{w}_0.png")
    t = edge(whole(idle.crop((0, 300, 240, 600)), w, 1, 3), 9)
    t.save(f"{OUT}/art/paper/girl_{w}_1.png")
    t.transpose(Image.FLIP_LEFT_RIGHT).save(f"{OUT}/art/paper/girl_{w}_7.png")
    c = [5, 5, 2][w]
    edge(whole(jump.crop((c * 240, 0, c * 240 + 240, 300)), w, 0, 3, 0, big), 9).save(f"{OUT}/art/paper/girl_{w}_9.png")
    photo(w)


def photo(w):
    """The small square portrait of the notebook and the battle cards, cut from the same picture."""
    im = Image.open(f"{OUT}/art/paper/girl_{w}_0.png").convert("RGBA")
    b = im.getbbox()
    s = 480 * BIG[w] * unit(w) * 3 * 1.2
    cx, y0 = (b[0] + b[2]) / 2, b[1] - s * .02
    q = im.crop((round(cx - s / 2), round(y0), round(cx + s / 2), round(y0 + s))).resize((256, 256), Image.LANCZOS)
    bg = Image.new("RGBA", q.size, [(188, 214, 242), (246, 198, 218), (201, 230, 192)][w] + (255,))
    bg.alpha_composite(q)
    bg.convert("RGB").save(f"{OUT}/art/paper/face_{w}.png")


def rig(w):
    """The five heads of the fighting figure, from the same paintings."""
    rel = f"{A}rig/{w}_head"
    big = portrait(w).resize((240, round(portrait(w).height * .5)), Image.LANCZOS)
    d0 = [8.9, 9.1, 8.7][w] * .5
    parts, tiles, x, y = {}, [], 244, 0
    parts["head0"] = [0, 0, 240, big.height, FACE[w][0] * .5, (FACE[w][1] - 12) * .5, d0]
    tiles.append((big, (0, 0)))
    k = 3
    # the figure is 240/d0 units wide where the cell is unit*480 pixels wide
    high = big.height
    for v in (1, 2, 3, 4):
        im = grow(head(w, v), k, 55)
        b = im.getbbox()
        im = im.crop(b)
        if x + im.width > 1000:
            x, y = 0, high + 4
        tiles.append((im, (x, y)))
        parts[f"head{v}"] = [x, y, im.width, im.height, 80 * k - b[0], (CHIN[w][v] - 1.35 * 1.2) * k - b[1], k * (unit(w) * 480) / (240 / d0)]
        x += im.width + 4
        high = max(high, y + im.height)
    out = Image.new("RGBA", (1000, high))
    for im, at in tiles:
        out.paste(im, at)
    os.makedirs(f"{OUT}/{A}rig", exist_ok=True)
    out.save(f"{OUT}/{rel}.webp", quality=95)
    json.dump(parts, open(f"{OUT}/{rel}.json", "w"))


def job(a):
    return globals()[a[0]](a[1])


if __name__ == "__main__":
    jobs = [("sheet", (f"{A}sis/{n}{w}.png", w, 12, t)) for w in range(3) for n, t in (("walk", 0), ("run", 5), ("jump", 3))]
    jobs += [("sheet", (f"art/world/idle{w}.png", w, 8, 0)) for w in range(3)]
    jobs += [("girls", w) for w in range(3)] + [("rig", w) for w in range(3)]
    if len(sys.argv) > 3:
        jobs = [j for j in jobs if sys.argv[3] in str(j)]
    with Pool(8) as p:
        p.map(job, jobs, 1)
    print("done")
