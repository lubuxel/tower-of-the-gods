#!/usr/bin/env python3
"""Stitches tests/map_shot.gd screenshots into one map image.
usage: stitch_map.py <dir> <room_w> <out.png>   (screens are 640x360 game px at 2x)"""
import sys, glob, re
from PIL import Image
d, room_w, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]
files = sorted(glob.glob(d + "/m_*.png"))
rows = sorted({int(re.search(r"m_(\d+)_", f).group(1)) for f in files})
cols = sorted({int(re.search(r"_(\d+)\.png", f).group(1)) for f in files})
xs = [320 + 640 * c for c in cols]
xs[-1] = room_w - 320
W, H = room_w * 2, 720 * len(rows)
img = Image.new("RGB", (W, H))
for r in rows:
    for c in cols:
        im = Image.open(f"{d}/m_{r:02d}_{c:02d}.png").convert("RGB")
        img.paste(im, ((xs[c] - 320) * 2, (len(rows) - 1 - r) * 720))
img.resize((W // 2, H // 2)).save(out)
print(out, img.size)
