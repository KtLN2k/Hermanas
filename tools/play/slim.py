"""Makes the web pack lighter without touching the pictures you look at.
Godot keeps smaller copies of every picture for drawing it from afar, and stores them without loss: they weigh more than
the picture itself. Here those copies become ordinary WebP, and so do the few drawings that came as PNG.
Every new copy is compared with the old one; one that is not close enough is kept as it was.
Run:  python3 tools/play/slim.py game.pck game.pck
"""
import hashlib, io, math, os, re, site, struct, sys
from multiprocessing import Pool
sys.path.append(site.getusersitepackages())
from PIL import Image, ImageChops, ImageStat

CLOSE = 38.0          # dB, on what is really seen: colour times cover


def seen(im):
    im = im.convert("RGBA")
    a = im.getchannel("A")
    back = Image.new("RGBA", im.size, (128, 128, 128, 255))
    back.alpha_composite(im)
    return back.convert("RGB"), a


def far(a, b):
    (p, pa), (q, qa) = seen(a), seen(b)
    e = ImageStat.Stat(ImageChops.difference(p, q)).sum2
    e2 = ImageStat.Stat(ImageChops.difference(pa, qa)).sum2
    n = a.width * a.height
    m = max(sum(e) / 3 / n, e2[0] / n)
    return 99 if m == 0 else 10 * math.log10(65025 / m)


def frame(data, first):
    """The lightest close copy of one picture, or the picture as it was."""
    im = Image.open(io.BytesIO(data))
    im.load()
    lossless = b"VP8L" in data[12:64]
    if not lossless or im.width < 24 or im.height < 24: return data, None
    for q in ([94, 97] if first else [90, 95]):
        o = io.BytesIO()
        im.save(o, "WEBP", quality=q, method=6, alpha_quality=100, exact=first)
        if o.tell() >= len(data) * .92: return data, None
        d = far(im, Image.open(io.BytesIO(o.getvalue())))
        if d >= (42 if first else CLOSE): return o.getvalue(), d
    return data, None


def texture(job):
    name, d = job
    if d[:4] != b"GST2" or struct.unpack_from("<I", d, 36)[0] != 2: return name, d, []
    out, q, i, notes = [d[:52]], 52, 0, []
    while q < len(d):
        n = struct.unpack_from("<I", d, q)[0]
        part = d[q + 4:q + 4 + n]
        q += 4 + n
        if len(part) == n and part[:4] == b"RIFF":
            new, db = frame(part, i == 0)
            if db: notes.append((i, db))
            # the padding byte of RIFF stays inside the length
            part = new
        out.append(struct.pack("<I", len(part)) + part)
        i += 1
    return name, b"".join(out), notes


def main():
    d = open(sys.argv[1], "rb").read()
    assert d[:4] == b"GDPC" and struct.unpack_from("<I", d, 4)[0] == 4
    base, at = struct.unpack_from("<QQ", d, 24)
    n = struct.unpack_from("<I", d, at)[0]
    p = at + 4
    files = []
    for _ in range(n):
        s = p
        l = struct.unpack_from("<I", d, p)[0]
        p += 4 + l
        o, size = struct.unpack_from("<QQ", d, p)
        p += 36
        files.append((d[s + 4:s + 4 + l].rstrip(b"\0").decode(), bytearray(d[s:p]), d[base + o:base + o + size]))
    with Pool() as pool: made = {a: (b, c) for a, b, c in pool.imap_unordered(texture, [(f[0], bytes(f[2])) for f in files if f[0].endswith(".ctex")], 8)}
    body, index, off = [d[:base]], [struct.pack("<I", n)], 0
    worst, first = [], []
    for name, entry, data in files:
        if name in made:
            data, notes = made[name]
            worst += [x[1] for x in notes if x[0]]
            first += [(round(x[1], 1), name) for x in notes if not x[0]]
        e = len(entry) - 36
        struct.pack_into("<QQ", entry, e, off, len(data))
        entry[e + 16:e + 32] = hashlib.md5(data).digest()
        pad = -len(data) % 16
        body += [data, b"\0" * pad]
        index.append(bytes(entry))
        off += len(data) + pad
    head = bytearray(body[0])
    struct.pack_into("<Q", head, 32, base + off)
    body[0] = bytes(head)
    out = b"".join(body + index)
    open(sys.argv[2], "wb").write(out)
    print("Web pack %.1f MB, was %.1f MB. %d small copies, the farthest %.1f dB; %d drawings, the farthest %s" % (len(out) / 1e6, len(d) / 1e6, len(worst), min(worst or [0]), len(first), min(first or [0])))


if __name__ == "__main__": main()
