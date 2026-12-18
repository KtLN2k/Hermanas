#!/usr/bin/env python3
"""Pack the character art into one clean atlas per character.

The cut-out frames in art/<char>/<sheet>/ have rough edges: a light ring outside the outline,
gray background trapped between limbs and hard 1-bit alpha. So each frame is cut again from the
original gray-background sheet (art/<char>/_sheets/<sheet>.jpg), at the position recorded in
art/frame_index.json:

  * the background colour is measured around the frame,
  * everything connected to the outside that looks like background, or like the light
    "sticker" ring around the figure, becomes transparent,
  * background trapped between limbs is removed too,
  * edge pixels get real partial alpha by projecting their colour between the background and the
    nearest solid colour, and the background tint is taken out of them,
  * the baked gray floor shadow becomes a soft see-through shadow.

Frames are then scaled so all sheets of a character share one size, anchored at the feet
(x = centre of the head, y = lowest solid pixel), and shelf-packed.

Usage:  python3 tools/build_sprites.py [--debug]
Output: assets/sprites/<name>.png, assets/sprites/atlas.json, assets/img/portrait_<name>.png,
        assets/img/battle_<name>.png
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "art")
OUT = os.path.join(ROOT, "assets", "sprites")
IMG = os.path.join(ROOT, "assets", "img")

# Height in atlas pixels of the character's idle pose. The game scales from this.
TARGET = {"abigail": 150, "arbel": 138, "aviya": 112, "dudidu": 70}

# name: (sheet, row, [frame numbers], fps, loop)
ANIMS = {
    "abigail": {
        "_ref": {"front_movements": (1, None), "back_movements": (1, None), "side_movements": (1, None), "eight_directions": (3, [2])},
        "idle_down": ("front_movements", 1, [1, 2, 3, 4], 3, True),
        "walk_down": ("front_movements", 2, [1, 2, 3, 4], 8, True),
        "run_down": ("front_movements", 3, [1, 2, 3, 4], 11, True),
        "cheer": ("front_movements", 4, [1, 2, 3, 4], 8, True),
        "idle_up": ("back_movements", 1, [1, 2, 3, 4], 3, True),
        "walk_up": ("back_movements", 2, [1, 2, 3, 4], 8, True),
        "run_up": ("back_movements", 3, [1, 2, 3, 4], 11, True),
        "idle_side": ("side_movements", 1, [1, 2, 3], 3, True),
        "walk_side": ("side_movements", 2, [1, 2, 3, 4, 5, 6], 10, True),
        "run_side": ("side_movements", 3, [1, 2, 3, 4, 5, 6], 13, True),
        "jump_side": ("side_movements", 4, [1, 2, 3, 4], 9, False),
        "pose": ("eight_directions", 3, [2], 1, True),
    },
    "arbel": {
        "_ref": {"front_movements": (1, [1, 2]), "front_and_back_movements": (1, [1, 2, 3, 4]), "side_movements": (1, None), "eight_directions": (3, [2])},
        "idle_down": ("front_movements", 1, [1, 2], 2, True),
        "walk_down": ("front_movements", 2, [1, 2, 3, 4], 8, True),
        "run_down": ("front_movements", 3, [1, 2, 3, 4], 11, True),
        "cheer": ("front_movements", 4, [1, 2, 3, 4], 8, True),
        "idle_up": ("front_and_back_movements", 1, [5, 6, 7, 8], 3, True),
        "walk_up": ("front_and_back_movements", 2, [5, 6, 7, 8], 8, True),
        "run_up": ("front_and_back_movements", 3, [5, 6, 7, 8], 11, True),
        "idle_side": ("side_movements", 1, [1, 2, 3], 3, True),
        "walk_side": ("side_movements", 2, [1, 2, 3, 4, 5, 6], 10, True),
        "run_side": ("side_movements", 3, [1, 2, 3, 4, 5, 6], 13, True),
        "jump_side": ("side_movements", 4, [1, 2, 3, 4], 9, False),
        "scooter": ("side_movements", 5, [1, 2, 3, 4], 10, True),
        "scooter_wave": ("side_movements", 6, [1, 2, 3], 4, True),
        "pose": ("eight_directions", 3, [2], 1, True),
    },
    "aviya": {
        "_ref": {"front_and_back_movements": (1, [1, 2, 3, 4]), "side_movements": (1, None), "eight_directions": (3, [2])},
        "idle_down": ("front_and_back_movements", 1, [1, 2, 3, 4], 3, True),
        "walk_down": ("front_and_back_movements", 2, [1, 2, 3, 4], 8, True),
        "run_down": ("front_and_back_movements", 3, [1, 2, 3, 4], 11, True),
        "cheer": ("front_and_back_movements", 4, [1, 2, 3, 4], 8, True),
        "idle_up": ("front_and_back_movements", 1, [5, 6, 7, 8], 3, True),
        "walk_up": ("front_and_back_movements", 2, [5, 6, 7, 8], 8, True),
        "run_up": ("front_and_back_movements", 3, [5, 6, 7, 8], 11, True),
        "idle_side": ("side_movements", 1, [1, 2, 3], 3, True),
        "walk_side": ("side_movements", 2, [1, 2, 3, 4, 5, 6], 10, True),
        "run_side": ("side_movements", 3, [1, 2, 3, 4, 5, 6], 13, True),
        "jump_side": ("side_movements", 4, [1, 2, 3, 4], 9, False),
        "laugh": ("side_movements", 5, [1, 2], 4, True),
        "sit": ("side_movements", 6, [1, 2], 2, True),
        "crawl": ("side_movements", 6, [3, 4], 4, True),
        "pose": ("eight_directions", 3, [2], 1, True),
    },
    "dudidu": {
        "_ref": {"dudidu_movements": (2, None), "dudidu_directions": (2, [2])},
        "perch": ("dudidu_movements", 1, [1, 3, 4, 5], 3, True),
        "idle": ("dudidu_movements", 1, [2], 1, True),
        "walk": ("dudidu_movements", 2, [1, 2, 3, 4, 5, 6], 9, True),
        "fly": ("dudidu_movements", 3, [1, 2, 3, 4, 5, 6], 12, True),
        "glide": ("dudidu_movements", 4, [1, 2, 3, 4, 5], 10, True),
        "hover": ("dudidu_movements", 5, [1, 2, 3, 4, 5], 10, True),
        "magic": ("dudidu_movements", 6, [1, 2, 3, 4, 5, 6], 10, True),
        "front": ("dudidu_movements", 7, [1], 1, True),
        "back": ("dudidu_movements", 7, [2], 1, True),
        "wave": ("dudidu_movements", 7, [4, 5, 6], 6, True),
        "pose": ("dudidu_movements", 7, [1], 1, True),
    },
}

# Where the face is in the pose frame, for HUD portraits (fractions of the frame).
# Row 3 frame of eight_directions used as the battle pose (3/4 view facing right).
BATTLE = {"abigail": 3, "arbel": 3, "aviya": 3}
PORTRAIT = {"abigail": 0.15, "arbel": 0.16, "aviya": 0.19, "dudidu": 0.24}

EIGHT = np.ones((3, 3), bool)
LUMW = np.array([0.299, 0.587, 0.114], np.float32)
SHADOW_RGB = np.array([34, 24, 72], np.float32)

INDEX = json.load(open(os.path.join(ART, "frame_index.json")))
_sheets = {}


def sheet_img(char, sheet):
    k = (char, sheet)
    if k not in _sheets:
        _sheets[k] = np.asarray(Image.open(os.path.join(ART, char, "_sheets", sheet + ".jpg")).convert("RGB")).astype(np.float32)
    return _sheets[k]


def grow(seed, allowed, steps):
    """Flood from seed into allowed pixels, at most `steps` pixels deep (None = unlimited)."""
    region = seed.copy()
    n = 0
    while steps is None or n < steps:
        g = region | (ndi.binary_dilation(region, EIGHT) & allowed)
        if (g == region).all():
            break
        region = g
        n += 1
    return region


def cut(char, sheet, row, n):
    """Return (RGBA float array 0..255, solid mask) of one frame, cleanly cut from its sheet."""
    name = "row%02d_frame%02d" % (row, n)
    ox, oy, w, h = INDEX[char][sheet][name]
    J = sheet_img(char, sheet)
    m = 6
    y0, x0 = max(0, oy - m), max(0, ox - m)
    y1, x1 = min(J.shape[0], oy + h + m), min(J.shape[1], ox + w + m)
    P = J[y0:y1, x0:x1]
    H, W = P.shape[:2]

    # the old cut-out tells us roughly where this figure is (and keeps neighbours out)
    hint = np.zeros((H, W), bool)
    old = np.asarray(Image.open(os.path.join(ART, char, sheet, name + ".png")).convert("RGBA"))[..., 3] > 0
    hint[oy - y0:oy - y0 + h, ox - x0:ox - x0 + w] = old
    hint = ndi.binary_closing(hint, EIGHT, iterations=2) | hint
    allowed = ndi.binary_dilation(hint, EIGHT, iterations=3)

    far = ~ndi.binary_dilation(hint, EIGHT, iterations=5)
    B = np.median(P[far], axis=0) if far.sum() > 30 else np.array([236, 236, 236], np.float32)
    Blum = float(B @ LUMW)

    diff = P - B
    d = np.sqrt((diff ** 2).sum(-1))
    sat = P.max(-1) - P.min(-1)
    lum = P @ LUMW

    # 1. background: near the measured colour, connected to the outside
    near_bg = d < 18
    R = grow(~allowed, near_bg & allowed, None)
    # 2. the light ring ("sticker border") around the figure: lighter than the background,
    #    nearly neutral, hugging the background. Only a few pixels deep, so white clothes survive.
    ring = (lum > Blum - 4) & (sat < 30)
    R = grow(R, ring & allowed, 4)
    # 3. background trapped between limbs: flat blobs of exactly the background colour
    lab, k = ndi.label(near_bg & ~R & allowed, EIGHT)
    if k:
        for i in range(1, k + 1):
            blob = lab == i
            sz = blob.sum()
            if sz < 16:
                continue
            if sat[blob].mean() < 6 and abs(lum[blob].mean() - Blum) < 9 and d[blob].std() < 8:
                R |= grow(blob, ring & allowed, 3)
    # 4. baked floor shadow: darker neutral gray touching the background, low on the figure
    ys = np.nonzero(hint)[0]
    low = np.zeros_like(hint)
    low[int(ys.min() + (ys.max() - ys.min()) * 0.72):, :] = True
    shadowish = (sat < 14) & (lum < Blum - 6) & (lum > 120) & low & allowed & ~R
    S = grow(R, shadowish, 12) & ~R

    solid = allowed & ~R & ~S
    # 4b. the dark outline is the true edge: drop thin noise outside it (JPEG ringing, dotted
    #     remains of the light ring). Thick features outside it, like magic sparkles, stay.
    dark = solid & (lum < min(Blum * 0.62, 150))
    closed = ndi.binary_closing(dark, EIGHT, iterations=2) | dark
    inside = ndi.binary_fill_holes(closed)
    if solid.sum() and (solid & inside).sum() / solid.sum() > 0.85:
        extra = solid & ~inside
        lab, k = ndi.label(extra, EIGHT)
        for i in range(1, k + 1):
            comp = lab == i
            thick = ndi.binary_erosion(comp, EIGHT).sum()
            if comp.sum() < 30 or thick < 4:
                solid &= ~comp
    # keep the figure, drop specks
    lab, k = ndi.label(solid, EIGHT)
    if k > 1:
        sizes = ndi.sum(solid, lab, range(1, k + 1))
        keep = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s >= max(10, sizes.max() * 0.003)])
        solid &= keep

    # 5. soft edges: pixels within 2 px of the outside get alpha by colour projection
    outside = ~solid
    dist_out = ndi.distance_transform_edt(solid)
    core = dist_out > 2.0
    if not core.any():
        core = solid
    _, (iy, ix) = ndi.distance_transform_edt(~core, return_indices=True)
    F = P[iy, ix]
    FB = F - B
    fb2 = (FB ** 2).sum(-1)
    proj = np.clip((diff * FB).sum(-1) / np.maximum(fb2, 1), 0, 1)
    weak = fb2 < 40 ** 2  # foreground almost the background colour: trust the mask
    edge_a = np.where(weak, 1.0, proj)
    alpha = np.where(core, 1.0, 0.0)
    band = solid & ~core
    alpha[band] = edge_a[band]
    # one more pixel of anti-aliasing just outside the solid region, against the outline only
    rim = ndi.binary_dilation(solid, EIGHT) & outside & ~S
    _, (ry, rx) = ndi.distance_transform_edt(~solid, return_indices=True)
    Fr = P[ry, rx]
    Frb = Fr - B
    pr = np.clip((diff * Frb).sum(-1) / np.maximum((Frb ** 2).sum(-1), 1), 0, 1)
    dark_nb = (Fr @ LUMW) < Blum * 0.62
    alpha[rim] = np.where(dark_nb[rim], pr[rim] * 0.9, 0.0)
    alpha[alpha < 0.06] = 0

    # take the background tint out of the edge colour
    a3 = np.maximum(alpha, 0.2)[..., None]
    rgb = np.clip(B + diff / a3, 0, 255)
    # do not let un-mixing invent colours far from the solid neighbour
    rgb = np.where((alpha < 1)[..., None], np.clip(rgb, np.minimum(F, P) - 30, np.maximum(F, P) + 30), P)

    # shadow: see-through, tinted
    sh_a = np.clip((Blum - lum) / Blum * 1.6, 0, 0.42)
    rgb[S] = SHADOW_RGB
    alpha[S] = sh_a[S]

    # bleed colour into transparent pixels so filtering never pulls in white
    vis = alpha > 0
    _, (by, bx) = ndi.distance_transform_edt(~vis, return_indices=True)
    rgb = rgb[by, bx]

    rgba = np.dstack([rgb, alpha * 255]).astype(np.float32)
    return rgba, solid


def to_image(rgba):
    return Image.fromarray(np.clip(rgba + 0.5, 0, 255).astype(np.uint8), "RGBA")


def bbox(mask):
    ys, xs = np.nonzero(mask)
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def foot_and_head(solid):
    x0, y0, x1, y1 = bbox(solid)
    band = solid[y0:y0 + max(4, (y1 - y0) // 4), x0:x1]
    ys, xs = np.nonzero(band)
    hx = x0 + xs.mean() if len(xs) else (x0 + x1) / 2
    return hx, y1


def resize(img, scale):
    nw, nh = max(1, round(img.width * scale)), max(1, round(img.height * scale))
    return img.convert("RGBa").resize((nw, nh), Image.LANCZOS).convert("RGBA")


def sheet_scale(char, refs):
    scales = {}
    for sheet, (row, frames) in refs.items():
        if frames is None:
            frames = sorted(int(k[-2:]) for k in INDEX[char][sheet] if k.startswith("row%02d_" % row))
        hs = []
        for n in frames:
            _, solid = cut(char, sheet, row, n)
            b = bbox(solid)
            hs.append(b[3] - b[1])
        hs.sort()
        scales[sheet] = TARGET[char] / hs[len(hs) // 2]
    return scales


def build(char, debug=False):
    spec = ANIMS[char]
    scales = sheet_scale(char, spec["_ref"])
    frames = []  # (image, ax, ay)
    anims = {}
    cache = {}
    for name, val in spec.items():
        if name.startswith("_"):
            continue
        sheet, row, nums, fps, loop = val
        idx = []
        for n in nums:
            key = (sheet, row, n)
            if key not in cache:
                rgba, solid = cut(char, sheet, row, n)
                hx, foot = foot_and_head(solid)
                full = to_image(rgba)
                fb = full.getbbox()
                full = full.crop(fb)
                sc = scales[sheet]
                im = resize(full, sc)
                cache[key] = len(frames)
                frames.append((im, (hx - fb[0]) * sc, (foot - fb[1]) * sc))
            idx.append(cache[key])
        anims[name] = {"f": idx, "fps": fps, "loop": loop}

    # shelf-pack
    pad = 2
    width = 1024
    x = y = shelf = 0
    rects = []
    for im, ax, ay in frames:
        if x + im.width + pad > width:
            x = 0
            y += shelf + pad
            shelf = 0
        rects.append((x, y))
        x += im.width + pad
        shelf = max(shelf, im.height)
    height = y + shelf
    atlas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    out_frames = []
    for (im, ax, ay), (fx, fy) in zip(frames, rects):
        atlas.paste(im, (fx, fy))
        out_frames.append([fx, fy, im.width, im.height, round(ax, 1), round(ay, 1)])
    atlas.save(os.path.join(OUT, char + ".png"), optimize=True)
    if debug:
        bg = Image.new("RGBA", atlas.size, (40, 30, 90, 255))
        bg.alpha_composite(atlas)
        bg.save(os.path.join(ROOT, "debug_%s.png" % char))

    # portrait from the full-size front pose
    sheet, row, nums = spec["pose"][0], spec["pose"][1], spec["pose"][2]
    rgba, _ = cut(char, sheet, row, nums[0])
    pim = to_image(rgba)
    pim = pim.crop(pim.getbbox())
    face_y = int(pim.height * PORTRAIT[char])
    side = int(pim.width * (0.95 if char != "dudidu" else 0.9))
    cx = pim.width // 2 - (int(pim.width * 0.06) if char == "dudidu" else 0)
    top = max(0, face_y - side // 2)
    por = pim.crop((cx - side // 2, top, cx + side // 2, top + side)).convert("RGBa").resize((128, 128), Image.LANCZOS).convert("RGBA")
    por.save(os.path.join(IMG, "portrait_%s.png" % char), optimize=True)

    # high-res 3/4 view for battles (faces right, drawn flipped)
    if char in BATTLE:
        rgba, _ = cut(char, "eight_directions", 3, BATTLE[char])
        bim = to_image(rgba)
        bim.crop(bim.getbbox()).save(os.path.join(IMG, "battle_%s.png" % char), optimize=True)

    return {"image": "assets/sprites/%s.png" % char, "frames": out_frames, "anims": anims,
            "faces": "left" if char == "dudidu" else "right"}


def main():
    debug = "--debug" in sys.argv
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(IMG, exist_ok=True)
    data = {}
    for char in ANIMS:
        data[char] = build(char, debug)
        print(char, len(data[char]["frames"]), "frames")
    with open(os.path.join(OUT, "atlas.json"), "w") as f:
        json.dump(data, f, separators=(",", ":"))


if __name__ == "__main__":
    main()
