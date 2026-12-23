"""The people of the Folding Castle, and the storm that was locked in with them. They are older pictures of ours
(art/tailor.webp and others), put on the same paper as everybody else.
    python3 tools/paper/castle.py
"""
import os
import cv2
import numpy as np
from PIL import Image

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
WHO = {17: ("tailor", 500), 18: ("clockman", 500), 19: ("clockling", 420), 20: ("pillow", 400), 21: ("jack", 440), 22: ("child", 440)}


def put(name, tall, size=560, rim=15):
    m = Image.open(f"{OUT}/art/{name}.webp").convert("RGBA")
    m = m.crop(m.getbbox())
    z = min(tall / m.height, (size - 2 * rim - 8) / m.width)
    m = m.resize((round(m.width * z), round(m.height * z)), Image.LANCZOS)
    c = Image.new("RGBA", (size, size))
    c.alpha_composite(m, ((size - m.width) // 2, size - rim - 6 - m.height))
    a = np.asarray(c).astype(np.float32)
    al = a[..., 3:] / 255
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (rim * 2 + 1,) * 2)
    e = cv2.GaussianBlur(cv2.dilate((a[..., 3] > 90).astype(np.uint8), k).astype(np.float32), (0, 0), 1.2)[..., None] if rim else al
    rgb = a[..., :3] * al + np.array([255, 249, 234], np.float32) * (1 - al)
    return Image.fromarray(np.concatenate([rgb, e * 255], 2).clip(0, 255).astype(np.uint8), "RGBA")


for n, (name, tall) in WHO.items():
    put(name, tall).save(f"{OUT}/art/realm/npc/{n}.webp", quality=93)
b = Image.open(OUT + "/art/realm/boss/0.webp").size
m = Image.open(OUT + "/art/storm.webp").convert("RGBA")
m = m.crop(m.getbbox())
z = min((b[0] - 20) / m.width, (b[1] - 20) / m.height)
m = m.resize((round(m.width * z), round(m.height * z)), Image.LANCZOS)
c = Image.new("RGBA", b)
c.alpha_composite(m, ((b[0] - m.width) // 2, (b[1] - m.height) // 2))
c.save(OUT + "/art/realm/boss/19.webp", quality=93)

# ------------------------------------------------------------------ the people of the houses on the way, and the houses
GUEST = {23: ("doll", 420), 24: ("alma", 490), 25: ("bun", 420), 26: ("sailor", 500), 27: ("keeper", 400), 28: ("bear", 480), 29: ("fox", 440),
         30: ("fish", 330), 31: ("sheep", 380), 32: ("wave", 440)}
for n, (name, tall) in GUEST.items():
    im = put(name, tall)
    im.save(f"{OUT}/art/realm/npc/{n}.webp", quality=93)
    if n > 30:
        continue
    # the photograph beside their name: the upper part of the picture, on coloured paper
    m = Image.open(f"{OUT}/art/{name}.webp").convert("RGBA")
    m = m.crop(m.getbbox())
    side = min(m.width, round(m.height * (.62 if name in ("alma", "sailor", "doll") else .8)))
    top = m.crop(((m.width - side) // 2, 0, (m.width - side) // 2 + side, side)).resize((240, 240), Image.LANCZOS)
    if name == "fish" or name == "keeper":
        top = m.resize((round(236 * min(1, m.width / m.height)), round(236 * min(1, m.height / m.width))), Image.LANCZOS)
    bg = Image.new("RGBA", (256, 256), ["#f7c3d3", "#c5d9f6", "#f9dcb0", "#bfe4ee", "#cfc7ef", "#ead2b4", "#f9cbd9", "#bde3f2"][n - 23])
    bg.alpha_composite(top, ((256 - top.width) // 2, 256 - top.height))
    bg.convert("RGB").save(f"{OUT}/art/paper/face_{100 + n}.png")
for k, name in enumerate(("berry", "glass", "pavilion", "tower", "library", "bread")):
    put(name, 412, 432, 7).save(f"{OUT}/art/realm/build/{20 + k}.webp", quality=93)
