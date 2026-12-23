"""Portraits, body proportions, the four friends and the third family of creatures.
Run after cut.py:  python3 tools/paper/heroes.py <painted project>
and then one_face.py, which gives the three sisters the same face everywhere.
"""
import colorsys, json, os, site, sys
from multiprocessing import Pool
sys.path.append(site.getusersitepackages())
sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image, ImageDraw, ImageFilter

SRC = sys.argv[1]
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
A = "art/realm/"
CREAM = (255, 249, 234)


def edge(im, r):
    a = im.getchannel("A").point(lambda q: 255 if q > 100 else 0)
    k = a.filter(ImageFilter.GaussianBlur(r)).point(lambda q: 255 if q > 26 else 0).filter(ImageFilter.GaussianBlur(.9))
    out = Image.new("RGBA", im.size, CREAM + (0,))
    out.putalpha(k)
    out.alpha_composite(im)
    return out


def shrink(im, by, foot):
    w, h = round(im.width * by), round(im.height * by)
    out = Image.new("RGBA", im.size)
    out.paste(im.resize((w, h), Image.LANCZOS), (round(im.width * .5 - w * .5), round(im.height * foot - h * foot)))
    return out


def recolour(im, rules, keep=None):
    """rules: (hue from, hue to, least saturation, new hue, saturation x, value x[, saturation +])"""
    memo, out = {}, []
    for p in im.getdata():
        q = memo.get(p)
        if q is None:
            r, g, b, a = p
            q = p
            if a > 5:
                h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                d = h * 360
                for rule in rules:
                    lo, hi, least, to, ks, kv = rule[:6]
                    plus = rule[6] if len(rule) > 6 else 0
                    if s < least or not (lo <= d <= hi if lo <= hi else d >= lo or d <= hi) or v < .10:
                        continue
                    k = min(1, (s - least) / .09 + .3)
                    n = colorsys.hsv_to_rgb((to % 360) / 360, max(0, min(1, s * ks + plus)), max(0, min(1, v * kv)))
                    q = tuple(int(c + (m * 255 - c) * k) for c, m in zip((r, g, b), n)) + (a,)
                    break
            memo[p] = q
        out.append(q)
    done = im.copy()
    done.putdata(out)
    if keep:                                          # a face that must stay as it was painted
        w, h = im.size
        box = tuple(int(v) for v in (keep[0] * w, keep[1] * h, keep[2] * w, keep[3] * h))
        done.paste(im.crop(box), box[:2])
    return done


# ------------------------------------------------------------------ big heads, short legs
def storybook(im, neck, head, body):
    """Stretches the head and shortens the body in one smooth move, feet staying where they were.
    neck: where the chin is, as a fraction of the figure's height."""
    box = im.getbbox()
    if box is None:
        return im
    x0, y0, x1, y1 = box
    y1 = max(y1, 268)
    chin = y0 + (y1 - y0) * neck
    top = im.crop((x0, y0, x1, int(chin)))
    tb = top.getchannel("A").getbbox() or (0, 0, x1 - x0, 1)
    col = top.getchannel("A").resize((x1 - x0, 1), Image.BOX).load()
    mass = [col[i, 0] for i in range(x1 - x0)]
    cx = x0 + sum(i * m for i, m in enumerate(mass)) / max(1, sum(mass))
    soft = (y1 - y0) * .055

    def pull(y):                                     # vertical factor at a source height
        t = min(1, max(0, (y - (chin - soft)) / (2 * soft)))
        t = t * t * (3 - 2 * t)
        return head + (body - head) * t

    def wide(y):
        t = min(1, max(0, (y - (chin - soft)) / (2 * soft)))
        t = t * t * (3 - 2 * t)
        return head + (1.03 - head) * t

    out = Image.new("RGBA", im.size)
    y, place = float(y1), float(y1)
    step = 3
    while y > y0 - 6:
        up = max(y0 - 6, y - step)
        k = pull((y + up) / 2)
        high = (y - up) * k
        s = wide((y + up) / 2)
        a, b = place - high, place
        # one thin band, resampled into its new place
        band = im.transform((im.width, max(1, int(b + 1) - int(a))), Image.AFFINE,
                            (1 / s, 0, cx - cx / s, 0, 1 / k, up - (a - int(a)) / k), Image.BICUBIC)
        out.paste(band, (0, int(a)))
        y, place = up, a
    return out


NECK = {0: dict(front=.335, side=.345, back=.33), 1: dict(front=.36, side=.36, back=.36), 2: dict(front=.46, side=.47, back=.46)}
HEAD = [1.24, 1.22, 1.10]
BODY = [.70, .74, .90]


def sheet(a):
    rel, w, cols = a
    im = Image.open(os.path.join(SRC, rel)).convert("RGBA")
    out = Image.new("RGBA", im.size)
    for r in range(8):
        v = "front" if r == 0 else "back" if r == 4 else "side"
        for c in range(cols):
            q = im.crop((c * 240, r * 300, c * 240 + 240, r * 300 + 300))
            out.paste(edge(storybook(q, NECK[w][v], HEAD[w], BODY[w]), 5.4), (c * 240, r * 300))
    out.save(os.path.join(OUT, rel))
    return rel


# ------------------------------------------------------------------ four friends, three outfits each
RED, GREEN, VIOLET = (338, 14, .52), (70, 170, .16), (250, 325, .14)
FRIENDS = {
    3: ("npc/6", "npc_6", [[(338, 13, .5, 216, .92, .95)], [(338, 13, .5, 160, .85, .82)], [(338, 13, .5, 276, .82, .92)]]),
    4: ("npc/12", None, [[(245, 330, .12, 352, 1.35, .98), (150, 244, .2, 22, 1.2, 1.1)], [(245, 330, .12, 24, 1.5, 1.12), (150, 244, .2, 350, 1.1, 1.05)], [(245, 330, .12, 318, 1.3, .82), (150, 244, .2, 38, 1.2, 1.1)]]),
    5: ("npc/4", "npc_4", [[(62, 175, .16, 204, .62, 1.38)], [(62, 175, .16, 262, .55, 1.4)], [(62, 175, .16, 222, .95, 1.02)]]),
    6: ("npc/11", "npc_11", [[(338, 14, .5, 176, .70, 1.02), (250, 330, .15, 200, .55, 1.25)], [(338, 14, .5, 338, .62, 1.15), (250, 330, .15, 330, .5, 1.35)], [(338, 14, .5, 44, .72, 1.12), (250, 330, .15, 46, .35, 1.5)]]),
}


def friend(a):
    h, look = a
    pic, walk, looks = FRIENDS[h]
    im = recolour(Image.open(f"{SRC}/{A}{pic}.webp").convert("RGBA"), looks[look], (.40, .20, .64, .36) if h == 6 else None)
    os.makedirs(f"{OUT}/{A}friend", exist_ok=True)
    edge(shrink(im, .95, .965), 7).save(f"{OUT}/{A}friend/{h}_{look}.webp", quality=95)
    if walk:
        s = recolour(Image.open(f"{SRC}/{A}walk/{walk}.webp").convert("RGBA"), looks[look])
        out = Image.new("RGBA", s.size)
        for r in range(4):
            for c in range(4):
                out.paste(edge(shrink(s.crop((c * 192, r * 192, c * 192 + 192, r * 192 + 192)), .95, .925), 4), (c * 192, r * 192))
        out.save(f"{OUT}/{A}friend/{h}_{look}_walk.webp", quality=95)
    return h, look


# ------------------------------------------------------------------ the third family of creatures
THIRD = {
    32: (0, [(150, 215, .12, 42, 1.0, 1.12)]), 33: (1, [(340, 22, .5, 128, .75, .85), (22, 48, .08, 60, .6, 1.0)]),
    34: (2, [(55, 160, .15, 26, .95, 1.05), (300, 350, .2, 52, .9, 1.1)]), 35: (3, [(55, 160, .2, 330, .6, 1.25), (0, 360, .03, 285, .8, 1.05, .16)]),
    36: (4, [(335, 22, .4, 268, .75, .85)]), 37: (5, [(235, 335, .12, 186, .8, 1.25)]), 38: (6, [(190, 260, .15, 140, .75, .82)]),
    39: (7, [(180, 260, .08, 338, 1.1, 1.0), (0, 360, .015, 340, 1, 1.0, .20)]), 40: (8, [(255, 320, .15, 214, 1.05, .95)]),
    41: (9, [(190, 270, .05, 338, 1.2, 1.0)]), 42: (10, [(195, 260, .2, 132, .95, .85)]), 43: (11, [(325, 20, .15, 44, 1.0, 1.08)]),
    44: (12, [(215, 300, .05, 172, 1.5, .95)]), 45: (13, [(70, 170, .15, 18, .85, 1.02)]), 46: (14, [(0, 48, .55, 196, .9, 1.05), (0, 360, .02, 220, 1, 1.1, .12)]),
    47: (15, [(0, 52, .35, 350, .9, .72)]),
}
WALK3 = {33: 1, 36: 4, 44: 12}


def creature(n):
    base, rules = THIRD[n]
    im = recolour(Image.open(f"{SRC}/{A}foe/{base}.webp").convert("RGBA"), rules)
    edge(shrink(im, .94, .965), 8).save(f"{OUT}/{A}foe/{n}.webp", quality=93)
    if n in WALK3:
        s = recolour(Image.open(f"{SRC}/{A}walk/foe_{WALK3[n]}.webp").convert("RGBA"), rules)
        out = Image.new("RGBA", s.size)
        for r in range(4):
            for c in range(4):
                out.paste(edge(shrink(s.crop((c * 192, r * 192, c * 192 + 192, r * 192 + 192)), .95, .925), 4), (c * 192, r * 192))
        out.save(f"{OUT}/{A}walk/foe_{n}.webp", quality=93)
    return n


# ------------------------------------------------------------------ powers and weapons of the friends
# each friend's twelve powers borrow a picture and turn its light to the friend's own colour
SKILLS = {
    3: ([(1, 0), (0, 1), (1, 3), (2, 10), (1, 5), (0, 7), (1, 8), (2, 5), (1, 1), (0, 10), (1, 11), (0, 11)], [(270, 345, .2, 214, .95, 1.05), (70, 170, .2, 214, .9, 1.05), (345, 20, .3, 220, .9, 1.0)]),
    4: ([(0, 0), (0, 6), (0, 3), (1, 6), (0, 10), (1, 9), (0, 2), (0, 7), (0, 8), (1, 11), (2, 8), (0, 11)], [(170, 262, .25, 12, 1.05, 1.05), (262, 345, .2, 4, 1.1, 1.05), (70, 170, .2, 26, 1.0, 1.0)]),
    5: ([(0, 6), (0, 2), (0, 4), (0, 3), (1, 5), (0, 7), (0, 8), (1, 9), (0, 5), (1, 3), (2, 8), (0, 11)], [(262, 345, .2, 196, .85, 1.1), (20, 66, .4, 196, .55, 1.12), (70, 170, .2, 188, .8, 1.05)]),
    6: ([(2, 3), (2, 7), (0, 9), (0, 1), (2, 1), (0, 5), (0, 8), (2, 10), (0, 4), (0, 10), (1, 7), (0, 11)], [(170, 262, .3, 168, .75, 1.05), (262, 345, .2, 44, .8, 1.15)]),
}
WEAPON = {3: (1, [(338, 16, .4, 212, .9, 1.05), (270, 338, .2, 212, .9, 1.05)]), 4: (0, [(170, 330, .2, 8, 1.1, 1.08), (70, 170, .2, 22, 1.1, 1.05)]), 5: (0, [(330, 26, .45, 200, .7, 1.12), (70, 330, .2, 198, .75, 1.12), (26, 60, .35, 206, .28, 1.2)]), 6: (0, [(170, 330, .2, 168, .7, 1.1), (330, 20, .4, 338, .7, 1.12)])}
BODY_OF = {3: 1, 4: 0, 5: 0, 6: 0}


def icons(h):
    pics, rules = SKILLS[h]
    for k, (w, n) in enumerate(pics):
        recolour(Image.open(f"{SRC}/{A}skill/{w}_{n}.webp").convert("RGBA"), rules).save(f"{OUT}/{A}skill/{h}_{k}.webp", quality=93)
    b, wr = WEAPON[h]
    for s in range(10):
        for slot in range(6):
            im = Image.open(f"{SRC}/{A}gear/{BODY_OF[h]}_{s}_{slot}.webp").convert("RGBA")
            if slot == 5:
                im = recolour(im, wr)
                if h == 3:                                  # the dagger grown into a sword
                    q = im.crop(im.getbbox())
                    q = q.rotate(-45, expand=True, resample=Image.BICUBIC) if False else q
                    z = min(158 / q.width, 158 / q.height)
                    q = q.resize((round(q.width * z), round(q.height * z)), Image.LANCZOS)
                    im = Image.new("RGBA", (160, 160))
                    im.paste(q, ((160 - q.width) // 2, (160 - q.height) // 2))
            edge(shrink(im, .93, .5), 4.5).save(f"{OUT}/{A}gear/{h}_{s}_{slot}.webp", quality=93)
    return h


# ------------------------------------------------------------------ photographs for the notebook
def faces():
    back = [(188, 214, 242), (246, 198, 218), (201, 230, 192), (196, 212, 238), (255, 214, 186), (206, 232, 246), (240, 228, 190), (222, 214, 240)]
    for i in range(3):
        im = Image.open(f"{SRC}/art/ui/bust{i}.png").convert("RGBA")
        w, h = im.size
        s = int(min(w, h) * .86)
        x = int(w * .5 - s * .5)
        q = im.crop((x, int(h * .035), x + s, int(h * .035) + s)).resize((256, 256), Image.LANCZOS)
        bg = Image.new("RGBA", q.size, back[i] + (255,))
        bg.alpha_composite(q)
        bg.convert("RGB").save(f"{OUT}/art/paper/face_{i}.png")
    for h, (box) in {3: (.24, .02, .78, .50), 4: (.14, .02, .80, .56), 5: (.18, .02, .80, .50), 6: (.10, .0, .74, .52)}.items():
        for look in range(3):
            im = Image.open(f"{OUT}/{A}friend/{h}_{look}.webp").convert("RGBA")
            b = im.getbbox()
            W, H = b[2] - b[0], b[3] - b[1]
            s = max((box[2] - box[0]) * W, (box[3] - box[1]) * H)
            cx = b[0] + W * (box[0] + box[2]) / 2
            q = im.crop((int(cx - s / 2), int(b[1] + H * box[1] - s * .03), int(cx + s / 2), int(b[1] + H * box[1] + s * .97))).resize((256, 256), Image.LANCZOS)
            bg = Image.new("RGBA", q.size, back[h] + (255,))
            bg.alpha_composite(q)
            bg.convert("RGB").save(f"{OUT}/art/paper/face_{h}{'' if look == 0 else '_%d' % look}.png")
    im = Image.open(f"{OUT}/art/dudu.webp").convert("RGBA")
    b = im.getbbox()
    s = (b[2] - b[0]) * .62
    cx, cy = (b[0] + b[2]) / 2 + s * .10, b[1] + (b[3] - b[1]) * .36
    q = im.crop((int(cx - s / 2), int(cy - s / 2), int(cx + s / 2), int(cy + s / 2))).resize((256, 256), Image.LANCZOS)
    bg = Image.new("RGBA", q.size, back[7] + (255,))
    bg.alpha_composite(q)
    bg.convert("RGB").save(f"{OUT}/art/paper/face_97.png")


if __name__ == "__main__":
    with Pool(8) as p:
        jobs = [(f"{A}sis/{n}{w}.png", w, 12) for w in range(3) for n in ("walk", "run", "jump")] + [(f"art/world/idle{w}.png", w, 8) for w in range(3)]
        print(len(p.map(sheet, jobs, 1)), "sheets")
        p.map(friend, [(h, l) for h in FRIENDS for l in range(3)], 1)
        p.map(creature, list(THIRD), 1)
        p.map(icons, list(SKILLS), 1)
    faces()
    print("done")
