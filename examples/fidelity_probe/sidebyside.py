#!/usr/bin/env python3
"""Stack web (top) / native (bottom) crops of one probe node for visual review.
Usage: sidebyside.py <id> <web.png> <web.json> <native.png> <native.txt> <out.png> [margin=12] [zoom=2]"""
import json, sys, re
from PIL import Image
nid, wp, wj, np_, nt, out = sys.argv[1:7]
margin = float(sys.argv[7]) if len(sys.argv) > 7 else 12
zoom = float(sys.argv[8]) if len(sys.argv) > 8 else 2
web = json.load(open(wj))
nat = {}
for line in open(nt):
    m = re.match(r"RECT (\S+) (\S+) (\S+) (\S+) (\S+)", line)
    if m: nat[m.group(1)] = [float(v) for v in m.groups()[1:]]
def crop(path, r, scale=2):
    im = Image.open(path).convert("RGB")
    box = [int((r[0] - margin) * scale), int((r[1] - margin) * scale), int((r[0] + r[2] + margin) * scale), int((r[1] + r[3] + margin) * scale)]
    c = im.crop(box)
    return c.resize((int(c.width * zoom / scale), int(c.height * zoom / scale)), Image.NEAREST if zoom > 2 else Image.LANCZOS)
a, b = crop(wp, web[nid]), crop(np_, nat[nid])
canvas = Image.new("RGB", (max(a.width, b.width), a.height + b.height + 6), (255, 0, 255))
canvas.paste(a, (0, 0)); canvas.paste(b, (0, a.height + 6))
canvas.save(out)
