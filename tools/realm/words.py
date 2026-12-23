"""Every Hebrew sentence of the game that still has no English, in order of the files.
    python3 tools/realm/words.py            prints what is missing from data/en.json
    python3 tools/realm/words.py --all      prints everything
"""
import glob, json, os, re, sys
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
H = re.compile("[\u05d0-\u05ea]")


def words():
    out = {}
    for f in ["ui", "game", "screens", "fight", "db", "prologue", "tales", "tales_book", "trail", "trail_book", "chimes", "white_book", "thread_book", "friends", "together", "friends_book", "chain_book", "craft", "tower", "weather", "wildlife", "world", "lantern_walk", "transfer", "casual", "cover", "studio", "paper", "actor", "journey_file"]:
        s = open(f"{R}/src/realm/{f}.gd", encoding="utf8").read()
        s = re.sub(r"(?m)^\s*#.*$", "", s)
        for m in re.finditer(r'"((?:[^"\\\n]|\\.)*)"', s):
            q = m.group(1).replace('\\"', '"').replace("\\n", "\n")
            if H.search(q):
                out.setdefault(q, f)
    for f in sorted(glob.glob(f"{R}/data/maps/*.json")):
        out.setdefault(json.load(open(f, encoding="utf8"))["name"], "maps")
    return out


if __name__ == "__main__":
    have = json.load(open(R + "/data/en.json", encoding="utf8")) if os.path.exists(R + "/data/en.json") else {}
    last = ""
    for q, f in words().items():
        if q in have and "--all" not in sys.argv:
            continue
        if f != last:
            print("##", f)
            last = f
        print(q.replace("\n", "\\n"))
