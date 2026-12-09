#!/usr/bin/env python3
"""Compare glyph ink boxes (not layout boxes) between browser and native probe captures.
Usage: ink.py <web.png> <web.json> <scale> <native.png> <native.txt> <scale> [tol=1.0]
Prints, per text node, ink bbox offset inside its layout rect for web vs native."""
import json, sys, re
from PIL import Image

def ink(img, rect, scale):
    x, y, w, h = [v * scale for v in rect]
    x0, y0, x1, y1 = int(round(x)) - 4, int(round(y)) - 6, int(round(x + w)) + 4, int(round(y + h)) + 6
    if x0 < 0 or y0 < 0 or x1 > img.width or y1 > img.height: return None
    crop = img.crop((x0, y0, x1, y1)).convert("L").point(lambda p: 255 if p < 150 else 0)
    bb = crop.getbbox()
    if not bb: return None
    return [(bb[0] + x0) / scale - rect[0], (bb[1] + y0) / scale - rect[1], (bb[2] - bb[0]) / scale, (bb[3] - bb[1]) / scale]

web_png, web_json, ws, nat_png, nat_txt, ns = sys.argv[1:7]
tol = float(sys.argv[7]) if len(sys.argv) > 7 else 1.0
wimg, nimg = Image.open(web_png).convert("RGB"), Image.open(nat_png).convert("RGB")
web = json.load(open(web_json))
nat = {}
for line in open(nat_txt):
    m = re.match(r"RECT (\S+) (\S+) (\S+) (\S+) (\S+)", line)
    if m: nat[m.group(1)] = [float(v) for v in m.groups()[1:]]
only = set(json.loads(sys.argv[8])) if len(sys.argv) > 8 else None
bad = n = 0
for k in web:
    if only is not None and k not in only: continue
    if k not in nat: continue
    a, b = ink(wimg, web[k], float(ws)), ink(nimg, nat[k], float(ns))
    if a is None or b is None: continue
    n += 1
    d = [b[i] - a[i] for i in range(4)]
    if max(abs(v) for v in d) > tol:
        bad += 1
        f = lambda r: " ".join("%6.1f" % v for v in r)
        print("%-7s web[%s] nat[%s] d[%s]" % (k, f(a), f(b), f(d)))
print("ink: %d/%d text nodes within %.1fpx" % (n - bad, n, tol))
