"""Pictures for the second book: ten pencil creatures, the white page, dishes, pouches and weapon stones.
Everything is made from pictures the game already has.  Run after heroes.py:
    python3 tools/paper/book_two.py
"""
import colorsys, math, os, random, site, sys
sys.path.append(site.getusersitepackages())
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
R = OUT + "/art/realm/"
L = R + "loot/"
CREAM = (255, 249, 234)


def edge(im, r):
    a = im.getchannel("A").point(lambda q: 255 if q > 100 else 0)
    k = a.filter(ImageFilter.GaussianBlur(r)).point(lambda q: 255 if q > 26 else 0).filter(ImageFilter.GaussianBlur(.9))
    out = Image.new("RGBA", im.size, CREAM + (0,))
    out.putalpha(k)
    out.alpha_composite(im)
    return out


# ------------------------------------------------------------------ creatures rubbed out down to the pencil
def pencil(n, base):
    im = Image.open(f"{R}foe/{base}.webp").convert("RGBA")
    a = im.getchannel("A")
    grey = Image.new("L", im.size, 255)
    grey.paste(im.convert("L"), (0, 0), a)
    soft = ImageOps.autocontrast(grey.filter(ImageFilter.GaussianBlur(1.1)), 1)
    line = ImageChops.difference(soft.filter(ImageFilter.GaussianBlur(1.0)), soft.filter(ImageFilter.GaussianBlur(4.5)))
    line = line.point(lambda q: min(255, max(0, q - 7) * 6))
    rnd = random.Random(n)
    hatch = Image.new("L", im.size, 0)
    d = ImageDraw.Draw(hatch)
    w, h = im.size
    for x in range(-h, w + h, 5):                       # slanted strokes, as a pencil held by a small hand
        j = rnd.randint(-2, 2)
        d.line((x + j, 0, x - h * .55 + rnd.randint(-4, 4), h), fill=rnd.randint(120, 210), width=1)
    dark = soft.point(lambda q: 255 if q < 92 else int((150 - q) * 4.3) if q < 150 else 0)
    hatch = ImageChops.multiply(hatch, dark.filter(ImageFilter.GaussianBlur(1.5)))
    ink = ImageChops.lighter(line, hatch)
    out = Image.new("RGBA", im.size, (250, 248, 243, 255))
    wash = soft.point(lambda q: int(40 * (1 - q / 255)))
    out.paste((150, 160, 186, 255), (0, 0), wash)
    out.paste((78, 82, 108, 255), (0, 0), ink)
    rim = ImageChops.subtract(a.filter(ImageFilter.MaxFilter(3)), a.filter(ImageFilter.MinFilter(5)))
    out.paste((86, 90, 116, 255), (0, 0), rim.point(lambda q: int(q * .85)))
    out.putalpha(a)
    out.save(f"{R}foe/{n}.webp", quality=93)


def page(n):
    """The first drawing of a four-year-old, crumpled once and thrown away."""
    S = 512
    big = Image.new("RGBA", (S, S))
    rnd = random.Random(4)
    pts = [(96, 70), (180, 58), (262, 74), (350, 56), (424, 78), (430, 170), (418, 262), (434, 350), (420, 440), (330, 428), (250, 446), (168, 430), (90, 444), (100, 350), (86, 262), (102, 168)]
    mask = Image.new("L", (S, S))
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(3)).point(lambda q: 255 if q > 127 else 0).filter(ImageFilter.GaussianBlur(.8))
    paper = Image.new("RGBA", (S, S), (252, 251, 247, 255))
    folds = Image.new("L", (S, S), 128)                 # creases: every triangle leans its own way
    f = ImageDraw.Draw(folds)
    grid = {}
    for y in range(6):
        for x in range(6):
            grid[x, y] = (60 + x * 80 + rnd.randint(-24, 24), 40 + y * 86 + rnd.randint(-24, 24))
    for y in range(5):
        for x in range(5):
            q = [grid[x, y], grid[x + 1, y], grid[x + 1, y + 1], grid[x, y + 1]]
            f.polygon([q[0], q[1], q[2]], fill=128 + rnd.randint(-26, 22))
            f.polygon([q[0], q[2], q[3]], fill=128 + rnd.randint(-26, 22))
    folds = folds.filter(ImageFilter.GaussianBlur(2.2))
    paper.paste((148, 156, 190, 255), (0, 0), folds.point(lambda q: max(0, 128 - q) * 4))
    paper.paste((255, 255, 255, 255), (0, 0), folds.point(lambda q: max(0, q - 128) * 6))
    d = ImageDraw.Draw(paper)
    faint = (188, 192, 210, 255)                        # three figures that were almost rubbed out
    for x, h in ((160, 88), (352, 88), (256, 56)):
        top = 404 - h
        d.ellipse((x - 17, top - 30, x + 17, top + 4), outline=faint, width=4)
        d.line((x, top + 4, x, top + h * .55), fill=faint, width=4)
        d.line((x, top + h * .55, x - 14, top + h), fill=faint, width=4)
        d.line((x, top + h * .55, x + 14, top + h), fill=faint, width=4)
        d.line((x - 32, top + 30, x, top + 16, x + 32, top + 30), fill=faint, width=4)
    ink = (70, 74, 104, 255)
    for x in (196, 316):                                # its own face, large and worried
        d.ellipse((x - 25, 168, x + 25, 226), fill=ink)
        d.ellipse((x - 9, 176, x + 9, 196), fill=(255, 255, 255, 255))
        d.ellipse((x + 4, 204, x + 13, 213), fill=(255, 255, 255, 255))
    d.line((166, 146, 214, 128), fill=ink, width=8)
    d.line((298, 128, 346, 146), fill=ink, width=8)
    d.arc((230, 244, 282, 286), 200, 340, fill=ink, width=8)
    for x in (150, 362):
        d.ellipse((x - 20, 232, x + 20, 250), fill=(250, 200, 206, 255))
    paper.putalpha(mask)
    big.alpha_composite(paper)
    rim = ImageChops.subtract(mask.filter(ImageFilter.MaxFilter(3)), mask.filter(ImageFilter.MinFilter(5)))
    big.paste((120, 126, 156, 255), (0, 0), rim)
    want = Image.open(f"{R}foe/0.webp").size
    edge(big, 9).resize(want, Image.LANCZOS).save(f"{R}foe/{n}.webp", quality=94)


# ------------------------------------------------------------------ small things
def tint(im, hue, sat=1.0, val=1.0, least=.12, keep=None):
    """Turns every coloured point to one hue; gold and leather can be kept with keep=(from, to)."""
    px, out = {}, []
    for p in im.getdata():
        q = px.get(p)
        if q is None:
            r, g, b, a = p
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            q = p
            if a > 5 and s > least and not (keep and keep[0] <= h * 360 <= keep[1]):
                n = colorsys.hsv_to_rgb(hue / 360, min(1, s * sat), min(1, v * val))
                q = tuple(int(c * 255) for c in n) + (a,)
            px[p] = q
        out.append(q)
    im = im.copy()
    im.putdata(out)
    return im


def loot(k):
    return Image.open(f"{L}{k}.webp").convert("RGBA")


def put(im, k, x, y, size, turn=0):
    q = loot(k) if isinstance(k, str) else k
    q = q.resize((size, size), Image.LANCZOS)
    if turn:
        q = q.rotate(turn, Image.BICUBIC)
    im.alpha_composite(q, (int(x - size / 2), int(y - size / 2)))


def dish(name, things, bowl=None):
    im = Image.new("RGBA", (320, 320))
    d = ImageDraw.Draw(im)
    if not bowl:
        d.ellipse((14, 176, 306, 298), fill=(150, 110, 90, 255))
        d.ellipse((14, 168, 306, 288), fill=(255, 250, 238, 255))
        d.ellipse((26, 176, 294, 278), outline=(116, 162, 214, 255), width=6)
        d.ellipse((58, 190, 262, 262), fill=(240, 228, 206, 255))
    if bowl:
        d.ellipse((30, 126, 290, 206), fill=(96, 60, 52, 255))
        d.ellipse((42, 134, 278, 200), fill=bowl)
        for x, y, s in ((90, 156, 10), (170, 176, 13), (220, 152, 9), (130, 180, 8)):
            d.ellipse((x, y, x + s * 2, y + s), fill=tuple(min(255, c + 60) for c in bowl[:3]) + (255,))
    for k, x, y, size, turn in things:
        put(im, k, x, y, size, turn)
    if bowl:                                            # the near side of the bowl covers what floats in it
        front = Image.new("RGBA", im.size)
        f = ImageDraw.Draw(front)
        f.pieslice((30, 46, 290, 306), 0, 180, fill=(122, 160, 214, 255))
        f.ellipse((30, 126, 290, 206), fill=(0, 0, 0, 0))
        f.arc((30, 126, 290, 206), 0, 180, fill=(250, 246, 236, 255), width=9)
        for i in range(7):
            x = 62 + i * 33
            y = 232 + 12 * math.sin((i - 3) * .5 + 1.57)
            f.ellipse((x - 7, y - 7, x + 7, y + 7), fill=(255, 238, 178, 255))
        im.alpha_composite(front)
    edge(im, 7).resize((160, 160), Image.LANCZOS).save(f"{L}{name}.webp", quality=93)


def simple(name, im, small=None):
    big = Image.new("RGBA", (320, 320))
    put(big, im, 160, 160, 316)
    for k, x, y, size, turn in small or []:
        put(big, k, x, y, size, turn)
    edge(big, 5).resize((160, 160), Image.LANCZOS).save(f"{L}{name}.webp", quality=93)


def glow(im, by):
    return ImageEnhance.Brightness(im).enhance(by)


if __name__ == "__main__":
    for n in range(48, 57):
        pencil(n, n % 16)
    page(57)
    dish("d0", [("b16", 104, 150, 150, 8), ("b16", 214, 168, 130, -10), ("b4", 164, 96, 128, 0)])
    dish("d1", [("b14", 150, 190, 210, 0), ("b15", 176, 128, 150, -8), ("b14", 156, 96, 190, 6)])
    dish("d2", [("b17", 152, 176, 236, -28), ("b29", 226, 130, 124, -20)])
    dish("d3", [("b12", 116, 128, 130, 0), ("b29", 216, 116, 124, 14)], (186, 52, 66, 255))
    dish("d4", [("b13", 108, 120, 140, 0), ("b13", 206, 128, 124, 20)], (132, 74, 178, 255))
    dish("d5", [("b4", 160, 150, 150, 0), ("a15", 160, 78, 120, 0), ("b16", 74, 186, 96, 0), ("b16", 246, 186, 96, 0)])
    dish("d6", [("b14", 80, 140, 160, 10), ("b17", 224, 206, 170, -28), ("b12", 226, 112, 130, 0), ("b15", 120, 206, 120, 0), ("b13", 156, 82, 116, 0)])
    dish("d7", [("b4", 214, 116, 136, 0), ("b14", 120, 150, 190, 0), ("b0", 206, 214, 90, 0)])
    pouch = loot("b7")
    simple("d10", tint(pouch, 16, 1.15, 1.25, keep=(30, 60)), [("b28", 236, 96, 130, -14)])
    simple("d11", tint(pouch, 204, .9, 1.4, keep=(30, 60)), [("c24", 236, 236, 110, 0)])
    simple("d12", tint(pouch, 48, .8, 1.6, keep=(30, 60)), [("a15", 236, 226, 130, 0)])
    simple("d13", tint(pouch, 110, .9, 1.1, keep=(30, 60)), [("b29", 236, 96, 130, 0)])
    simple("d14", loot("b20"), [("b30", 214, 206, 170, 0)])
    simple("d15", loot("b20"), [("b0", 226, 214, 130, 0)])
    for i, (h, s, v) in enumerate([(14, 1.1, 1.05), (196, .8, 1.15), (48, 1.0, 1.25), (266, 1.1, .85), (122, .95, .95), (164, .5, 1.2), (336, .95, 1.1)]):
        simple(f"d{20 + i}", tint(loot("b10"), h, s, v, keep=(26, 52)))
    for i, (h, s, v, k) in enumerate([(212, 1, 1.1, "c20"), (330, .9, 1.15, "a5"), (112, .9, 1.0, "a9"), (232, .75, 1.0, "b30"), (16, 1.1, 1.15, "b28"), (192, .7, 1.3, "c17"), (166, .85, 1.05, "b34")]):
        simple(f"d{30 + i}", tint(loot("b35"), h, s, v, keep=(26, 52)), [(k, 232, 234, 132, 0)])
    # a ring with every colour, the parrot's medal, firefly earrings, a paper shadow, a small pencil
    ring, wheel = loot("c4"), []
    for y in range(ring.height):
        for x in range(ring.width):
            r, g, b, a = ring.getpixel((x, y))
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if a > 5 and s > .1 and 150 < h * 360 < 280:
                r, g, b = (int(c * 255) for c in colorsys.hsv_to_rgb((math.atan2(y - 52, x - 74) / 6.283) % 1, min(1, s * 1.1), v))
            wheel.append((r, g, b, a))
    ring.putdata(wheel)
    simple("d40", ring)
    medal = Image.new("RGBA", (320, 320))
    put(medal, "b6", 160, 176, 250)
    bird = Image.open(f"{OUT}/art/dudu.webp").convert("RGBA")
    bird.thumbnail((170, 170))
    medal.alpha_composite(bird, (160 - bird.width // 2, 176 - bird.height // 2))
    simple("d41", medal)
    simple("d42", tint(loot("c14"), 58, 1.1, 1.45, keep=(20, 50)))
    shade = Image.open(f"{R}npc/shade.webp").convert("RGBA")
    k = 300 / max(shade.size)
    shade = shade.resize((round(shade.width * k), round(shade.height * k)), Image.LANCZOS)
    doll = Image.new("RGBA", (320, 320))
    doll.alpha_composite(shade, (160 - shade.width // 2, 160 - shade.height // 2))
    edge(doll, 8).resize((160, 160), Image.LANCZOS).save(f"{L}d43.webp", quality=93)
    pen = Image.new("RGBA", (320, 320))
    d = ImageDraw.Draw(pen)
    d.rectangle((134, 34, 186, 60), fill=(238, 134, 158, 255))
    d.rectangle((134, 60, 186, 80), fill=(196, 200, 214, 255))
    for i, c in enumerate(((236, 176, 62), (250, 204, 92), (222, 150, 44))):
        d.rectangle((134 + i * 17.4, 80, 151 + i * 17.4, 226), fill=c + (255,))
    d.polygon([(134, 226), (186, 226), (160, 288)], fill=(246, 220, 178, 255))
    d.polygon([(151, 266), (169, 266), (160, 288)], fill=(70, 74, 104, 255))
    pen = pen.rotate(-38, Image.BICUBIC)
    put(pen, "a15", 226, 86, 120, 0)
    edge(pen, 8).resize((160, 160), Image.LANCZOS).save(f"{L}d44.webp", quality=93)
    note = ImageEnhance.Color(loot("b18")).enhance(.12)
    simple("d50", glow(note, 1.22))
    for i, (h, s, v) in enumerate([(354, 1.1, 1.0), (118, .9, .9), (44, 1.0, 1.25), (212, 1.0, 1.1), (272, 1.0, .95), (338, .6, 1.3), (24, 1.1, 1.15), (230, .18, .55)]):
        drop = Image.new("RGBA", (320, 320))            # a blot of colour that ran away from its page
        d = ImageDraw.Draw(drop)
        c = tuple(int(q * 255) for q in colorsys.hsv_to_rgb(h / 360, min(1, .8 * s), min(1, .86 * v)))
        rnd = random.Random(i + 3)
        pts = []
        for j in range(26):
            r = 104 + (rnd.randint(0, 38) if j % 2 else -rnd.randint(0, 20))
            pts.append((160 + r * math.cos(j * 6.283 / 26), 164 + r * .92 * math.sin(j * 6.283 / 26)))
        d.polygon(pts, fill=c + (255,))
        for _ in range(5):
            x, y, r = rnd.randint(40, 280), rnd.randint(40, 280), rnd.randint(8, 18)
            d.ellipse((x - r, y - r, x + r, y + r), fill=c + (255,))
        drop = drop.filter(ImageFilter.GaussianBlur(4))
        drop.putalpha(drop.getchannel("A").point(lambda q: 255 if q > 120 else 0).filter(ImageFilter.GaussianBlur(1)))
        d = ImageDraw.Draw(drop)
        light = tuple(int(q + (255 - q) * .55) for q in c)
        d.ellipse((106, 98, 158, 128), fill=light + (255,))
        d.ellipse((170, 92, 188, 104), fill=light + (255,))
        edge(drop, 8).resize((160, 160), Image.LANCZOS).save(f"{L}d{51 + i}.webp", quality=93)
    # the shadow's photograph for the notebook
    bg = Image.new("RGBA", Image.open(f"{OUT}/art/paper/face_97.png").size, (190, 176, 222, 255))
    sh = Image.open(f"{R}npc/shade.webp").convert("RGBA")
    sh = sh.crop(sh.getbbox())
    k = bg.width * .92 / sh.width
    sh = sh.resize((round(sh.width * k), round(sh.height * k)), Image.LANCZOS)
    bg.alpha_composite(sh, ((bg.width - sh.width) // 2, max(0, (bg.height - sh.height) // 2 + 6)) if sh.height < bg.height else ((bg.width - sh.width) // 2, 10))
    bg.convert("RGB").save(f"{OUT}/art/paper/face_98.png")
