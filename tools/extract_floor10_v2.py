#!/usr/bin/env python3
"""Cuts the floor 10 v2 sheets (more frames per animation) in
art/source/floor10/v2_*.webp (and v3_throne.webp) into strips in art/boss/frost_giant/.

Each sheet row is one animation laid out left to right, frames not on an even
grid. For a row with N frames the N-1 cuts go in the emptiest columns (a DP
over the column alpha profile, every frame at least `minw` of the even pitch
wide). Frames are found as solid pieces (frame_labels) or, for scattered effects,
as N equal cells ("grid"). Each frame is pasted into an equal cell centred
on its solid part, keeping its height in the row.

  python3 tools/extract_floor10_v2.py            # write strips
  python3 tools/extract_floor10_v2.py --debug    # + build/shots/v2cut_*.png
Needs numpy, Pillow, scipy."""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "art/source/floor10")
OUT = os.path.join(ROOT, "art/boss/frost_giant")
DBG = os.path.join(ROOT, "build/shots")
UP = 2

# sheet -> list of (strip name, y0, y1, frames); y range in source pixels.
# mode: alpha threshold for the sheet's own transparency, or "navy" (the
# stage sheet's FX panel is painted on dark blue: keyed out by brightness).
SHEETS = {
    "v2_body": (30, [
        ("g_idle", 0, 100, 15),
        ("g_roar", 100, 204, 15),
        ("g_windup", 204, 306, 14),
        ("g_kneel", 306, 408, 13),
        ("g_death", 408, 500, 12),
    ]),
    # v3: the giant seated on its throne (phase 1)
    "v3_throne": (30, [
        ("t_idle", 0, 126, 14),
        ("t_roar", 126, 255, 14),
        ("t_cast", 255, 378, 12),
        ("t_bow", 378, 500, 16),
        ("t_slump", 500, 643, 18),
    ]),
    "v2_heart": (30, [
        ("h_glow", 10, 100, 22),
        ("h_flash", 100, 192, 23),
        ("h_crack", 192, 288, 22),
        ("h_cracked", 288, 384, 21),
        ("h_shatter", 384, 490, 19, "grid"),
    ]),
    "v2_arms": (30, [
        ("a_club", 0, 200, 16),
        ("a_hand", 200, 395, 25),
    ]),
    "v2_attacks": (24, [
        ("x_shadow", 315, 440, 13),
        ("x_throw", 440, 595, 17),
        ("x_floor", 595, 730, 14),
    ]),
    "v2_night_fx": (24, [
        # rows 1-4 (night fade, storm) and 9-11 (vortex, eruptions) are
        # painted as framed cards with their own background: not usable
        # as effects over the stage, so not cut
        ("n_brazier_a", 224, 300, 21),
        ("n_brazier_b", 300, 370, 21),
        ("n_wraith_rise", 370, 445, 19, "grid"),
        ("n_wraith_lunge", 445, 520, 15, "grid"),
    ]),
}
# stage sheet: FX panel rows on navy (y0, y1, frames, x0, x1)
# strips also saved as parts: name -> [(part, first frame, end frame)]
SPLITS = {
    "x_throw": [("x_ball", 2, 11, "centre"), ("x_impact", 11, 17)],
    "x_shadow": [("x_shadow_warn", 0, 9), ("x_shadow_hit", 9, 13)],
}
STAGE_FX = [
    ("s_crack_tile", 676, 708, 15),
    ("s_rocks", 716, 773, 15),
    ("s_splash", 776, 822, 15),
    ("s_floe", 826, 866, 15),
    ("s_icicles", 928, 990, 15),
]


def own_alpha(cell, lo):
    al = cell[..., 3].astype(float)
    al = np.clip((al - lo) / (235.0 - lo), 0.0, 1.0)
    lab, n = ndimage.label(al > 0.5)
    if n:
        sizes = ndimage.sum(np.ones_like(lab), lab, index=range(1, n + 1))
        small = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s < 12])
        al[small] = 0.0
    out = cell.copy()
    out[..., 3] = (al * 255).astype(np.uint8)
    out[al <= 0.0, :3] = 0
    return out


def navy_alpha(cell):
    """Colour-to-alpha against the dark blue panel: brighter = more opaque."""
    a = cell[..., :3].astype(float)
    bg = np.median(a.reshape(-1, 3), axis=0)
    d = np.clip((a - bg) / np.maximum(255.0 - bg, 1.0), 0, 1).max(axis=2)
    alpha = np.clip((d - 0.06) * 2.2, 0, 1)
    safe = np.maximum(alpha, 1e-3)[..., None]
    rgb = np.clip((a - (1.0 - alpha[..., None]) * bg) / safe, 0, 255)
    out = np.zeros(cell.shape[:2] + (4,), np.uint8)
    out[..., :3] = rgb
    out[..., 3] = (alpha * 255).astype(np.uint8)
    return out


def cuts(profile, x0, x1, n, minw=0.45, maxw=1.9):
    """N-1 cut columns in (x0, x1) at the emptiest columns."""
    if n == 1:
        return [x0, x1]
    p = (x1 - x0) / n
    lo, hi = int(p * minw), int(p * maxw)
    X = x1 - x0
    prof = profile[x0:x1].astype(float)
    INF = 1e18
    best = np.full((n, X), INF)
    back = np.zeros((n, X), int)
    # k=0: first cut at x, first frame width x in [lo, hi]
    for x in range(X):
        if lo <= x <= hi:
            best[0, x] = prof[x]
    for k in range(1, n - 1):
        for x in range(X):
            a, b = max(0, x - hi), x - lo
            if b < a:
                continue
            seg = best[k - 1, a:b + 1]
            j = int(np.argmin(seg))
            if seg[j] < INF:
                best[k, x] = seg[j] + prof[x]
                back[k, x] = a + j
    # last frame width X - x in [lo, hi]
    k = n - 2
    cand = [x for x in range(X) if lo <= X - x <= hi and best[k, x] < INF]
    x = min(cand, key=lambda c: best[k, c])
    cs = [x]
    for kk in range(k, 0, -1):
        x = back[kk, x]
        cs.append(x)
    cs.reverse()
    return [x0] + [c + x0 for c in cs] + [x1]


def frame_labels(al, n):
    """Label each pixel with its frame: solid cores (alpha > 90) are the
    frames; a core as wide as k frames is split at its k-1 emptiest columns;
    the rest of the pixels (glow, sparks, small bits) join the nearest core.
    Frames may overlap in x (a hand reaching back), so this works on pieces,
    not columns."""
    core = al > 90
    lab, cnt = ndimage.label(core)
    objs = ndimage.find_objects(lab)
    pieces = []
    for i, sl in enumerate(objs):
        sz = int((lab[sl] == i + 1).sum())
        if sz >= 300:
            pieces.append([sl[1].start, sl[1].stop, i + 1, sz])
    pieces.sort()
    if pieces:  # bits (a flying rock, a spark) are not frames
        big = sorted(p[3] for p in pieces)[len(pieces) // 2]
        pieces = [p for p in pieces if p[3] >= big * 0.2]
    widths = sorted(p[1] - p[0] for p in pieces)
    med = widths[len(widths) // 2]
    want = []
    for p in pieces:
        want.append(max(1, int(round((p[1] - p[0]) / med - 0.15))))
    # fit the expected frame count: split the widest per-frame / merge none
    while sum(want) < n:
        j = max(range(len(pieces)), key=lambda k: (pieces[k][1] - pieces[k][0]) / want[k])
        want[j] += 1
    while sum(want) > n:
        j = min((k for k in range(len(pieces)) if want[k] > 1),
                key=lambda k: (pieces[k][1] - pieces[k][0]) / want[k], default=None)
        if j is None:
            break
        want[j] -= 1
    out = np.zeros(al.shape, int)
    fid = 0
    for p, k in zip(pieces, want):
        a, b, li, _ = p
        m = lab == li
        if k == 1:
            fid += 1
            out[m] = fid
            continue
        prof = ndimage.uniform_filter1d(m.sum(axis=0).astype(float), 3)
        cs = cuts(prof, a, b, k, 0.6, 1.5)
        cols = np.arange(al.shape[1])[None, :]
        for i in range(k):
            fid += 1
            out[m & (cols >= cs[i]) & (cols < cs[i + 1])] = fid
    if len(pieces) and sum(want) != n:
        print("  ! found", sum(want), "frames, expected", n)
    # everything else to the nearest core
    _, idx = ndimage.distance_transform_edt(out == 0, return_indices=True)
    near = out[idx[0], idx[1]]
    near[al <= 0] = 0
    return near, fid


def grid_labels(al, n, span=None):
    """Evenly spaced frames (scattered shards, snow, wisps): N equal cells."""
    if span:
        x0, x1 = span
    else:
        cols = np.where((al > 60).sum(axis=0) > 1)[0]
        x0, x1 = int(cols[0]), int(cols[-1]) + 1
    p = (x1 - x0) / n
    out = np.zeros(al.shape, int)
    xs = np.arange(al.shape[1])
    for i in range(n):
        a, b = x0 + int(round(i * p)), x0 + int(round((i + 1) * p))
        out[:, (xs >= a) & (xs < b)] = i + 1
    out[al <= 0] = 0
    return out, n, [x0 + (i + 0.5) * p for i in range(n)]


def cut_row(img, name, y0, y1, n, mode, dbg, grid=False, span=None):
    band = img[y0:y1]
    if mode == "navy":
        m = navy_alpha(band)
    else:
        m = own_alpha(band, mode)
    al = m[..., 3].astype(float)
    centres = None
    if grid:
        lab, cnt, centres = grid_labels(al, n, span)
    else:
        lab, cnt = frame_labels(al, n)
    frames = []
    for i in range(1, cnt + 1):
        mask = lab == i
        cols = np.where(mask.any(axis=0))[0]
        core_cols = cols if grid else np.where((mask & (al > 90)).any(axis=0))[0]
        a, b = int(cols[0]), int(cols[-1]) + 1
        cx = (core_cols[0] + core_cols[-1] + 1) / 2.0 if len(core_cols) else (a + b) / 2.0
        if centres:
            cx = centres[i - 1]
        f = m[:, a:b].copy()
        f[~mask[:, a:b]] = 0
        frames.append((f, cx - a, cx))
    frames.sort(key=lambda t: t[2])
    half = int(max(max(c, f.shape[1] - c) for f, c, _ in frames)) + 2
    W, H = half * 2, y1 - y0
    strip = Image.new("RGBA", (W * cnt, H), (0, 0, 0, 0))
    for i, (f, c, _) in enumerate(frames):
        strip.paste(Image.fromarray(f, "RGBA"), (i * W + int(half - c), 0))
    # stored at UP x (Lanczos + light unsharp): the sheets are small, the
    # game draws them big - see the scale in the code that draws each strip
    strip = strip.resize((strip.width * UP, strip.height * UP), Image.LANCZOS)
    strip = strip.filter(ImageFilter.UnsharpMask(radius=1.2, percent=60, threshold=2))
    strip.save(os.path.join(OUT, name + ".png"))
    for part, i0, i1, *opt in SPLITS.get(name, []):
        fw = W * UP
        sub = strip.crop((i0 * fw, 0, i1 * fw, strip.height))
        if "centre" in opt:  # a flying thing: each frame centred on its solid part
            a = np.asarray(sub).copy()
            out = np.zeros_like(a)
            for k in range(i1 - i0):
                cell = a[:, k * fw:(k + 1) * fw]
                ys, xs = np.where(cell[..., 3] > 180)
                dy = int(cell.shape[0] / 2 - (ys.min() + ys.max()) / 2)
                dx = int(fw / 2 - (xs.min() + xs.max()) / 2)
                out[:, k * fw:(k + 1) * fw] = np.roll(np.roll(cell, dy, axis=0), dx, axis=1)
            sub = Image.fromarray(out, "RGBA")
        sub.save(os.path.join(OUT, part + ".png"))
    print(f"{name}: {cnt} frames {W * UP}x{H * UP}")
    if dbg is not None:
        for i, (f, c, cx) in enumerate(frames):
            dbg.line([(cx, y0), (cx, y1 - 1)], fill=(255, 0, 0, 255), width=1)
            dbg.text((cx + 2, y0 + 2), str(i), fill=(255, 255, 0, 255))


def main():
    debug = "--debug" in sys.argv
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(DBG, exist_ok=True)
    for sheet, (lo, rows) in SHEETS.items():
        im = Image.open(os.path.join(SRC, sheet + ".webp")).convert("RGBA")
        img = np.asarray(im)
        canvas = None
        d = None
        if debug:
            canvas = Image.new("RGBA", im.size, (40, 40, 40, 255))
            canvas.alpha_composite(im)
            d = ImageDraw.Draw(canvas)
        for name, y0, y1, n, *opt in rows:
            cut_row(img, name, y0, y1, n, float(lo), d, "grid" in opt)
        if canvas:
            canvas.save(os.path.join(DBG, "v2cut_" + sheet + ".png"))
    im = Image.open(os.path.join(SRC, "v2_stage.webp")).convert("RGBA")
    img = np.asarray(im)
    canvas = im.copy() if debug else None
    d = ImageDraw.Draw(canvas) if canvas else None
    for name, y0, y1, n in STAGE_FX:
        cut_row(img, name, y0, y1, n, "navy", d, True, (0, 1490))
    if canvas:
        canvas.save(os.path.join(DBG, "v2cut_v2_stage.png"))


main()
