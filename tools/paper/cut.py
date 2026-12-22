"""Cuts the painted pack out of paper: a cream edge round every figure, and the loose
shapes (stars, petals, leaves...) that the powers are made of.
Pictures keep their size and layout, so the game code does not change.
Run:  python3 tools/paper/cut.py <painted project> [part ...]
"""
import json, math, os, site, sys
from multiprocessing import Pool
sys.path.append(site.getusersitepackages())
from PIL import Image, ImageDraw, ImageFilter

SRC = sys.argv[1]
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
CREAM = (255, 249, 234)
A = "art/realm/"


def edge(im, r, col=CREAM):
    """A rounded cream rim r texels wide."""
    a = im.getchannel("A").point(lambda q: 255 if q > 100 else 0)
    k = a.filter(ImageFilter.GaussianBlur(r)).point(lambda q: 255 if q > 26 else 0).filter(ImageFilter.GaussianBlur(.9))
    out = Image.new("RGBA", im.size, col + (0,))
    out.putalpha(k)
    out.alpha_composite(im)
    return out


def shrink(im, by, foot):
    w, h = round(im.width * by), round(im.height * by)
    out = Image.new("RGBA", im.size)
    out.paste(im.resize((w, h), Image.LANCZOS), (round(im.width * .5 - w * .5), round(im.height * foot - h * foot)))
    return out


def job(a):
    rel, dst, o = a
    try:
        im = Image.open(os.path.join(SRC, rel)).convert("RGBA")
        cols, rows = o.get("cols", 1), o.get("rows", 1)
        cw, ch = im.width // cols, im.height // rows
        out = Image.new("RGBA", im.size)
        for r in range(rows):
            for c in range(cols):
                q = im.crop((c * cw, r * ch, c * cw + cw, r * ch + ch))
                if o.get("by", 1) < 1:
                    q = shrink(q, o["by"], o.get("foot", .965))
                out.paste(edge(q, o["r"]), (c * cw, r * ch))
        p = os.path.join(OUT, dst)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        out.save(p, quality=93, method=4) if p.endswith("webp") else out.save(p)
    except Exception as e:
        return f"{rel}: {e!r}"


def plan():
    jobs, seen = [], set()

    def add(rel, dst=None, **o):
        if os.path.exists(os.path.join(SRC, rel)):
            jobs.append((rel, dst or rel, o))

    for k in json.load(open(os.path.join(SRC, "data/kinds.json"))).values():
        if k["f"] not in seen:
            seen.add(k["f"])
            add(A + k["f"] + ".webp", r=min(9, 4.6 / k["s"]), by=.96)
    for i in range(32):
        add(f"{A}foe/{i}.webp", r=8, by=.94)
    for i in range(9):
        add(f"{A}boss/{i}.webp", r=7, by=.95)
    for i in list(range(17)) + ["shade"]:
        add(f"{A}npc/{i}.webp", r=7, by=.95)
    add(A + "pet/0.webp", r=11, by=.9, foot=.94)
    for f in os.listdir(os.path.join(SRC, A + "walk")):
        if f.endswith("webp"):
            add(A + "walk/" + f, cols=4, rows=4, r=4, by=.95, foot=.925)
    for i in range(5):
        add(f"{A}chest/{i}.webp", cols=4, r=9, by=.93)
    for f in os.listdir(os.path.join(SRC, A + "letter")):
        if f.endswith("webp"):
            add(A + "letter/" + f, r=5, by=.9, foot=.5)
    for w in range(3):
        for n in ("walk", "run", "jump"):
            add(f"{A}sis/{n}{w}.png", cols=12, rows=8, r=6)
        add(f"art/world/idle{w}.png", cols=8, rows=8, r=6)
    for d in ("loot", "gear"):
        for f in os.listdir(os.path.join(SRC, A + d)):
            if f.endswith("webp"):
                add(A + d + "/" + f, r=4.5, by=.93, foot=.5)
    add("art/star.webp", r=5, by=.93, foot=.5)
    add("art/dudu.webp", r=5, by=.95)
    return jobs


# ------------------------------------------------------------------ loose paper
def shapes():
    S = 4
    n = 192
    sin, cos, pi = math.sin, math.cos, math.pi

    def spikes(k, a, b, t=0):
        return [(.5 + (a if i % 2 == 0 else b) * sin(i * pi / k + t), .5 - (a if i % 2 == 0 else b) * cos(i * pi / k + t)) for i in range(2 * k)]

    def heart():
        return [(.5 + .026 * 16 * sin(t) ** 3, .47 - .026 * (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) for t in [i * pi / 30 for i in range(60)]]

    def round_(cx, cy, r):
        return [(cx + r * cos(i * pi / 24), cy + r * sin(i * pi / 24)) for i in range(48)]

    def arc(a, b, ro, ri, dx=.06):
        o = [(.5 + ro * cos(math.radians(t)), .5 + ro * sin(math.radians(t))) for t in range(a, b, 6)]
        return o + [(.5 + dx + ri * cos(math.radians(t)), .5 + dx + ri * sin(math.radians(t))) for t in range(b, a, -6)]

    P = {
        "star": spikes(5, .41, .19), "spark": spikes(4, .42, .13), "sun": spikes(9, .42, .29), "pop": spikes(11, .46, .34),
        "petal": [(.5, .08), (.72, .3), (.74, .6), (.5, .92), (.26, .6), (.28, .3)],
        "leaf": [(.5, .05), (.69, .3), (.69, .58), (.53, .84), (.53, .96), (.47, .96), (.47, .84), (.31, .58), (.31, .3)],
        "drop": [(.5, .07), (.66, .36), (.75, .6), (.66, .82), (.5, .9), (.34, .82), (.25, .6), (.34, .36)],
        "flame": [(.52, .06), (.6, .3), (.74, .42), (.78, .66), (.66, .88), (.5, .93), (.32, .87), (.22, .66), (.3, .46), (.38, .52), (.4, .3)],
        "heart": heart(), "disc": round_(.5, .5, .4),
        "slash": arc(-150, 31, .46, .33), "moon": arc(-110, 111, .42, .36, -.17),
        "arrow": [(.03, .5), (.3, .3), (.27, .45), (.8, .45), (.96, .33), (.9, .5), (.96, .67), (.8, .55), (.27, .55), (.3, .7)],
        "dagger": [(.04, .5), (.56, .4), (.56, .28), (.66, .28), (.66, .43), (.94, .43), (.94, .57), (.66, .57), (.66, .72), (.56, .72), (.56, .6)],
        "shield": [(.5, .06), (.88, .2), (.86, .56), (.5, .95), (.14, .56), (.12, .2)],
        "bolt": [(.58, .05), (.24, .55), (.46, .55), (.36, .95), (.78, .4), (.54, .4)],
        "crystal": [(.5, .05), (.7, .36), (.6, .94), (.4, .94), (.3, .36)], "strip": [(.02, .42), (.98, .42), (.98, .58), (.02, .58)],
        "note": [(.36, .12), (.78, .06), (.78, .66), (.62, .78), (.5, .68), (.66, .54), (.66, .28), (.48, .3), (.48, .78), (.32, .9), (.2, .8), (.36, .64)],
    }
    C = {"gold": (255, 203, 82), "pale": (255, 240, 176), "blue": (116, 168, 232), "ice": (178, 224, 246), "rose": (240, 98, 138), "red": (228, 74, 84),
         "green": (126, 194, 100), "violet": (156, 122, 214), "amber": (246, 150, 66), "sand": (226, 196, 146), "white": (252, 250, 246), "sea": (92, 186, 182)}
    want = {"star": "gold pale blue violet", "spark": "gold pale ice violet white", "sun": "gold amber", "pop": "white pale", "petal": "rose violet", "leaf": "green amber sea",
            "drop": "blue sea green violet", "flame": "amber red", "heart": "rose green", "disc": "sand white violet green gold", "slash": "rose violet white amber", "moon": "violet pale",
            "arrow": "green gold sea amber", "dagger": "rose violet", "shield": "blue green", "bolt": "gold blue", "crystal": "ice violet", "strip": "gold rose green blue violet", "note": "blue violet rose"}
    for name, cols in want.items():
        for c in cols.split():
            im = Image.new("RGBA", (n * S, n * S))
            ImageDraw.Draw(im).polygon([(x * n * S, y * n * S) for x, y in P[name]], fill=C[c] + (255,))
            if name not in ("arrow", "slash", "disc", "pop", "strip", "dagger", "note"):         # folded down the middle
                half = Image.new("L", im.size, 0)
                ImageDraw.Draw(half).rectangle((n * S // 2, 0, n * S, n * S), fill=48)
                dark = Image.new("RGBA", im.size, (70, 24, 74, 0))
                dark.putalpha(Image.composite(half, Image.new("L", im.size, 0), im.getchannel("A")))
                im.alpha_composite(dark)
            if name == "shield":
                ImageDraw.Draw(im).polygon([((.5 + (x - .5) * .62) * n * S, (.47 + (y - .5) * .62) * n * S) for x, y in P["star"]], fill=(255, 214, 106, 255))
            edge(shrink(im.resize((n, n), Image.LANCZOS), .9, .5), 3.4).save(os.path.join(OUT, f"art/paper/{name}_{c}.png"))


if __name__ == "__main__":
    want = sys.argv[2:]
    jobs = [j for j in plan() if not want or any(w in j[1] for w in want)]
    with Pool(8) as pool:
        bad = [r for r in pool.imap_unordered(job, jobs, 4) if r]
    shapes()
    print(len(jobs), "pictures cut,", len(bad), "problems", bad[:4], len(os.listdir(os.path.join(OUT, "art/paper"))), "shapes")
