#!/usr/bin/env python3
"""Cuts the floor 10 (Frozen Throne) art sheets in art/source/floor10/ into
strips for the game (art/boss/frost_giant/):
  - each sheet is a grid of equal cells; every row becomes one strip of
    cells of the same size (no cropping, so frames stay aligned)
  - white background removed: solid art (giant, arms, heart) = flood fill of
    the white around it; effects (glow, snow, ice) = colour-to-alpha so their
    soft glow stays see-through
  - the three backgrounds are copied as they are (PNG)
Re-run after replacing a sheet. Needs numpy, Pillow, scipy."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "art/source/floor10")
OUT = os.path.join(ROOT, "art/boss/frost_giant")

# sheet: (rows, cols, mode, inset, [strip name per row])
#   mode "alpha:<lo>": the sheet already has transparency - alpha below <lo>
#   is noise; otherwise the (semi-transparent) white paper is keyed out.
SHEETS = {
    "giant_body": (2, 4, "alpha:70", 2, ["body_a", "body_b"]),
    "club_arm": (2, 4, "solid", 6, ["club_a", "club_b"]),
    "hand_slam": (2, 4, "alpha:50", 6, ["hand_a", "hand_b"]),
    "ice_heart": (2, 4, "alpha:40", 4, ["heart_a", "heart_b"]),
    "fx_boulder_floor_ultimate": (3, 4, "alpha:16", 4, ["fx_boulder", "fx_floor_break", "fx_ultimate"]),
    "fx_breath_stomp_icefall": (3, 4, "fx", 6, ["fx_breath", "fx_stomp", "fx_icefall"]),
}
BACKGROUNDS = ["bg_great_hall", "bg_broken_lake", "bg_dark_night"]


def white_bg(a):
    """Near-white, unsaturated pixels (paper / grid lines)."""
    mx = a.max(axis=2)
    mn = a.min(axis=2)
    return (mn > 226) & (mx - mn < 26)


def own_alpha(cell, lo):
    """The sheet's own transparency, minus the faint noise around the art."""
    al = cell[..., 3].astype(float)
    al = np.clip((al - lo) / (235.0 - lo), 0.0, 1.0)
    # drop specks: keep pieces that are big enough
    lab, n = ndimage.label(al > 0.5)
    if n:
        sizes = ndimage.sum(np.ones_like(lab), lab, index=range(1, n + 1))
        small = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s < 40])
        al[small] = 0.0
    out = cell.copy()
    out[..., 3] = (al * 255).astype(np.uint8)
    out[al <= 0.0, :3] = 0
    return out


def matte(cell, mode):
    if mode.startswith("alpha:"):
        return own_alpha(cell, float(mode.split(":")[1]))
    # flatten the semi-transparent paper onto white first
    rgba = cell.astype(float)
    k = rgba[..., 3:4] / 255.0
    cell = np.clip(rgba[..., :3] * k + 255.0 * (1.0 - k), 0, 255).astype(np.uint8)
    a = cell.astype(float)
    bg = white_bg(cell)
    lab, _ = ndimage.label(bg)
    h, w = bg.shape
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    outside = np.isin(lab, list(border))
    # colour-to-alpha against white: the least alpha that explains the colour
    c2a = (255.0 - a).max(axis=2) / 255.0
    if mode == "solid":
        alpha = np.where(outside, 0.0, 1.0)
        # soft rim: one pixel ring around the figure uses colour-to-alpha
        rim = ndimage.binary_dilation(~outside) & outside
        alpha = np.where(rim, np.clip(c2a * 2.0, 0, 1), alpha)
    else:
        alpha = np.where(outside, np.clip(c2a * 1.4, 0, 1), np.clip(c2a * 2.6, 0, 1))
    alpha = np.where(alpha < 0.04, 0.0, alpha)
    safe = np.maximum(alpha, 1e-3)[..., None]
    rgb = np.clip((a - (1.0 - alpha[..., None]) * 255.0) / safe, 0, 255)
    out = np.zeros(cell.shape[:2] + (4,), np.uint8)
    out[..., :3] = rgb
    out[..., 3] = (alpha * 255).astype(np.uint8)
    return out


def cut(name, rows, cols, mode, inset, strips):
    img = np.asarray(Image.open(os.path.join(SRC, name + ".webp")).convert("RGBA"))
    H, W = img.shape[:2]
    ch, cw = H // rows, W // cols
    for r in range(rows):
        frames = []
        for c in range(cols):
            cell = img[r * ch + inset:(r + 1) * ch - inset, c * cw + inset:(c + 1) * cw - inset]
            frames.append(matte(cell, mode))
        fh, fw = frames[0].shape[:2]
        strip = Image.new("RGBA", (fw * cols, fh), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            strip.paste(Image.fromarray(f, "RGBA"), (i * fw, 0))
        strip.save(os.path.join(OUT, strips[r] + ".png"))
        print(strips[r], cols, "frames", fw, "x", fh)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, spec in SHEETS.items():
        cut(name, *spec)
    for b in BACKGROUNDS:
        Image.open(os.path.join(SRC, b + ".webp")).convert("RGB").save(os.path.join(OUT, b + ".png"))
        print(b)


main()
