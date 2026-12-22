"""Paints the second family of creatures (foe 16-31) from the first sixteen.

Every colour rule moves one band of hues and leaves the rest alone, so ink lines,
eyes and gold trim keep the look of the original pack.
Run from the project root:  python3 tools/realm/variants.py [preview.png]
"""
import colorsys
import site
import sys

sys.path.append(site.getusersitepackages())
from PIL import Image, ImageDraw, ImageFilter  # noqa: E402

A = "art/realm/"
# rule: (hue from, hue to, least saturation, new hue, saturation x, value x)
# a rule with hue 0-360 and least saturation 0 also takes the greys
RULES = {
    16: [(150, 215, .12, 335, .92, 1.08)],                                        # berry slime
    17: [(340, 22, .5, 262, .78, .92), (22, 48, .08, 215, .55, 1.0)],             # night mushroom
    18: [(55, 160, .15, 196, .62, 1.18), (300, 4, .12, 285, .42, 1.1), (5, 38, .3, 228, .5, .95)],   # frost cactus
    19: [(0, 360, 0, 186, None, 1.02)],                                           # coral golem
    20: [(335, 22, .4, 158, .82, .88)],                                           # dew dragon
    21: [(235, 335, .12, 8, 1.1, 1.12)],                                          # sunset bat
    22: [(190, 260, .15, 352, .95, .9)],                                          # dawn griffin
    23: [(0, 360, 0, 250, None, .56)],                                            # storm ram
    24: [(255, 320, .15, 152, .95, .82)],                                         # spell book
    25: [(190, 270, .05, 168, 1.35, 1.0)],                                        # tide ghost
    26: [(195, 260, .2, 350, 1.0, .95)],                                          # ruby scarab
    27: [(325, 20, .15, 205, 1.05, .92)],                                         # wave serpent
    28: [(215, 300, .07, 18, 2.9, 1.0)],                                          # ember fox
    29: [(70, 170, .15, 212, .5, 1.22)],                                          # silver stag
    30: [(0, 48, .55, 88, .85, .95), (0, 360, 0, 95, None, 1.12)],                # moss tortoise
    31: [(0, 52, .35, 244, .72, .74)],                                           # night lion
}
WALKS = {17: 1, 20: 4, 28: 12}                    # these also have a full walking sheet


def inside(h, a, b):
    return a <= h <= b if a <= b else h >= a or h <= b


def shade(px, rules):
    r, g, b, a = px
    if a < 6:
        return px
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    deg = h * 360
    for lo, hi, least, to, ks, kv in rules:
        if s < least or not inside(deg, lo, hi):
            continue
        if ks is None:                            # greys: tint stone and wool, keep ink, gold and bright gems
            if s > .5 or v < .16:
                continue
            ns = .16 + .42 * (1 - abs(v - .5) * 1.1)
            weight = min(1, (.5 - s) / .16)
        else:
            ns = s * ks
            weight = min(1, (s - least) / .08 + .35)
        nr, ng, nb = colorsys.hsv_to_rgb((to % 360) / 360, max(0, min(1, ns)), max(0, min(1, v * kv)))
        r = r + (nr * 255 - r) * weight
        g = g + (ng * 255 - g) * weight
        b = b + (nb * 255 - b) * weight
        return int(r), int(g), int(b), a
    return px


def recolour(im, rules):
    memo = {}
    out = []
    data = im.getdata()
    for p in data:
        q = memo.get(p)
        if q is None:
            q = memo[p] = shade(p, rules)
        out.append(q)
    im = im.copy()
    im.putdata(out)
    return im


def shadow():
    """The little shadow of the story: the star's own picture in night colours, with shy eyes."""
    im = Image.open("art/star.webp").convert("RGBA")
    out = []
    for r, g, b, a in im.getdata():
        _, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        out.append(tuple(int(q * 255) for q in colorsys.hsv_to_rgb(.70, min(1, .38 + .35 * s), .10 + .42 * v)) + (int(a * .95),))
    im.putdata(out)
    big = im.resize((im.width * 4, im.height * 4), Image.LANCZOS)
    skin = big.getpixel((672, 440))
    patch = Image.new("L", big.size, 0)
    d = ImageDraw.Draw(patch)
    for box in ((560, 460, 790, 640), (462, 360, 606, 520), (740, 360, 884, 520)):
        d.ellipse(box, fill=255)
    big.paste(skin, (0, 0), patch.filter(ImageFilter.GaussianBlur(9)))
    d = ImageDraw.Draw(big)
    for x in (534, 812):
        d.ellipse((x - 50, 384, x + 50, 500), fill=(28, 20, 64, 255))
        d.ellipse((x - 41, 393, x + 41, 491), fill=(238, 233, 255, 255))
        d.ellipse((x - 25, 412, x + 25, 480), fill=(74, 54, 150, 255))
        d.ellipse((x - 16, 420, x + 4, 442), fill=(255, 255, 255, 255))
    d.arc((632, 478, 714, 548), 20, 160, fill=(238, 233, 255, 255), width=10)
    big.resize(im.size, Image.LANCZOS).save(A + "npc/shade.webp", quality=94)


def main():
    shadow()
    made = []
    for n, rules in RULES.items():
        im = recolour(Image.open(f"{A}foe/{n - 16}.webp").convert("RGBA"), rules)
        im.save(f"{A}foe/{n}.webp", lossless=False, quality=92, method=6)
        made.append((n, im))
    for n, base in WALKS.items():
        recolour(Image.open(f"{A}walk/foe_{base}.webp").convert("RGBA"), RULES[n]).save(
            f"{A}walk/foe_{n}.webp", quality=92, method=6)
    if len(sys.argv) > 1:
        sheet = Image.new("RGB", (1600, 860), (70, 120, 80))
        d = ImageDraw.Draw(sheet)
        for i, (n, im) in enumerate(made):
            t = im.resize((196, 196))
            x, y = i % 8 * 200, i // 8 * 430
            o = Image.open(f"{A}foe/{n - 16}.webp").convert("RGBA").resize((196, 196))
            sheet.paste(o, (x, y + 10), o)
            sheet.paste(t, (x, y + 215), t)
            d.text((x + 4, y + 212), str(n), fill=(255, 255, 0))
        sheet.save(sys.argv[1])


main()
