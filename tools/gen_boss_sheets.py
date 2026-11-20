#!/usr/bin/env python3
"""Reference sheets of every boss animation as it is in the game:
docs/boss_sheets/<boss>_all.png (overview) and <boss>_<skill>.png (one per
skill: windup / strike / recovery rows, numbered frames). Needs Pillow."""
import os, re
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "docs/boss_sheets")
os.makedirs(OUT, exist_ok=True)
FONT = os.path.join(ROOT, "assets/fonts/NotoSerif-Bold.ttf")
F_T, F_H, F_N = (ImageFont.truetype(FONT, s) for s in (24, 15, 11))
BG, BOX, GOLD, TEXT, DIM = (24, 16, 36), (40, 28, 58), (236, 186, 104), (240, 230, 210), (170, 160, 200)
PH = [("", "Báo trước", (240, 200, 90)), ("ACT", "Ra đòn", (255, 110, 110)), ("_recovery", "Thu đòn", (190, 150, 255))]

BOSSES = {
    "ogre": ("Ogre (tầng 3)", [("club_swing", "Vung chùy"), ("ground_slam", "Đập đất"), ("charge", "Húc lao tới"),
                                ("leap_slam", "Nhảy đập"), ("rage_slam", "Đập cuồng nộ")]),
    "lizard_king": ("Vua Thằn Lằn (tầng 5)", [("claw_swipe", "Cào vuốt"), ("tail_sweep", "Quét đuôi"), ("venom_lunge", "Lao cắn độc"),
                                              ("acid_spit", "Phun axit"), ("leap_crush", "Nhảy nghiền"), ("venom_rain", "Mưa độc"),
                                              ("acid_volley", "Loạt axit"), ("summon_brood", "Gọi bầy con"), ("venom_storm", "Mưa độc lớn"),
                                              ("shed_skin", "Lột da"), ("rage_roar", "Gầm cuồng nộ")]),
}
BASIC = [("idle", "Đứng"), ("walk", "Đi"), ("hurt", "Bị đánh")]


def frames(folder, anim):
    d = os.path.join(ROOT, "art/sprites", folder)
    cfg = open(os.path.join(d, "sprite.cfg")).read()
    cw, ch = (int(re.search(k + r"=(\d+)", cfg).group(1)) for k in ("cell_w", "cell_h"))
    p = os.path.join(d, anim + ".png")
    if not os.path.exists(p):
        return []
    im = Image.open(p).convert("RGBA")
    fr = [im.crop((i * cw, 0, i * cw + cw, ch)) for i in range(im.width // cw)]
    # trim to the union box of the visible pixels (same box for all frames)
    return fr


def union_box(all_frames):
    box = None
    for f in all_frames:
        b = f.getbbox()
        if b:
            box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    return box


def strip_rows(folder, rows, scale, box, per_row=12):
    """rows: [(label, color, frames)] -> image with numbered frame cells."""
    bw, bh = (box[2] - box[0]) * scale, (box[3] - box[1]) * scale
    cw, chh = bw + 8, bh + 24
    lines = []
    for label, col, fr in rows:
        for i in range(0, max(1, len(fr)), per_row):
            lines.append((label if i == 0 else "", col, fr[i:i + per_row], i))
    W = 150 + per_row * cw
    img = Image.new("RGB", (W, len(lines) * (chh + 8) + 8), BG)
    d = ImageDraw.Draw(img)
    y = 8
    for label, col, fr, start in lines:
        d.rounded_rectangle([6, y, W - 6, y + chh], 6, fill=BOX)
        d.text((16, y + 8), label, font=F_H, fill=col)
        if label:
            d.text((16, y + 30), f"{len(rows_frames(rows, label))} khung", font=F_N, fill=DIM)
        for j, f in enumerate(fr):
            x = 150 + j * cw
            cell = f.crop(box).resize((bw, bh), Image.NEAREST)
            img.paste(cell, (x + 4, y + 4), cell)
            d.text((x + cw / 2 - 5, y + bh + 6), str(start + j + 1), font=F_N, fill=TEXT)
        y += chh + 8
    return img


def rows_frames(rows, label):
    for l, _, fr in rows:
        if l == label:
            return fr
    return []


def titled(img, title, sub):
    out = Image.new("RGB", (max(img.width, 700), img.height + 70), BG)
    d = ImageDraw.Draw(out)
    d.text((14, 10), title, font=F_T, fill=GOLD)
    d.text((14, 42), sub, font=F_N, fill=DIM)
    out.paste(img, (0, 70))
    return out


for folder, (bname, skills) in BOSSES.items():
    every = []
    for anim, _ in BASIC:
        every += frames(folder, anim)
    for sid, _ in skills:
        for suf in ("_windup", "", "_recovery"):
            every += frames(folder, sid + suf)
    box = union_box(every)
    scale = 2
    per = 12 if folder == "ogre" else 8
    # one image per skill
    for sid, sname in skills:
        rows = [(lab, col, frames(folder, sid + ("" if suf == "ACT" else (suf or "_windup")))) for suf, lab, col in PH]
        n = sum(len(r[2]) for r in rows)
        img = strip_rows(folder, rows, scale, box, per)
        titled(img, f"{bname} — {sname}", f"{sid}  ·  {n} khung  ·  Báo trước / Ra đòn / Thu đòn như trong game").save(
            os.path.join(OUT, f"{folder}_{sid}.png"))
    # basic moves
    rows = [(lab, (120, 200, 255), frames(folder, a)) for a, lab in BASIC]
    titled(strip_rows(folder, rows, scale, box, per), f"{bname} — Đứng / Đi / Bị đánh", "idle · walk · hurt").save(
        os.path.join(OUT, f"{folder}_basic.png"))
    # overview: every animation, one row each (all phases joined)
    rows = [(lab, (120, 200, 255), frames(folder, a)) for a, lab in BASIC]
    for sid, sname in skills:
        fr = frames(folder, sid + "_windup") + frames(folder, sid) + frames(folder, sid + "_recovery")
        rows.append((sname, GOLD, fr))
    titled(strip_rows(folder, rows, 1, box, per_row=14 if folder == "ogre" else 10), f"{bname} — toàn bộ animation",
           "Mỗi hàng = một animation (các chiêu: báo trước + ra đòn + thu đòn nối liền)").save(os.path.join(OUT, f"{folder}_all.png"))
    print(folder, "ok")
