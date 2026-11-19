#!/usr/bin/env python3
"""In-game art (pixel art drawn from code): HUD pieces (portrait, bar
frames/fills, icons, slots, key caps) -> ui/hud/art/, and the castle hall
background tile -> floors/base/art/hall.png (320x180, repeats
horizontally, shown 2x). Re-run after editing. Needs numpy + Pillow."""
import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
HUD = os.path.join(ROOT, "ui/hud/art")
LVL = os.path.join(ROOT, "floors/base/art")
os.makedirs(HUD, exist_ok=True)
os.makedirs(LVL, exist_ok=True)
GOLD, GOLD_D, GOLD_L = (236, 186, 104, 255), (150, 98, 46, 255), (255, 228, 165, 255)
INK = (10, 8, 18, 255)
FILL = (20, 15, 32, 235)
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16.0


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def ramp(pal, t, x, y):
    t = min(max(t, 0.0), 1.0) * (len(pal) - 1)
    i = int(t)
    if i < len(pal) - 1 and (t - i) > BAYER[y % 4, x % 4]:
        i += 1
    return pal[i]


def save(img, folder, name):
    img.save(os.path.join(folder, name))


def diamond(d, x, y, r, col):
    d.polygon([(x, y - r), (x + r, y), (x, y + r), (x - r, y)], fill=col)


# ================================================================== HUD
# portrait 44x44: octagon gold frame + hero head
img = Image.new("RGBA", (44, 44), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
oct_ = [(12, 1), (31, 1), (42, 12), (42, 31), (31, 42), (12, 42), (1, 31), (1, 12)]
d.polygon(oct_, fill=(34, 26, 58, 255), outline=INK)
inner = [(13, 3), (30, 3), (40, 13), (40, 30), (30, 40), (13, 40), (3, 30), (3, 13)]
d.line(inner + [inner[0]], fill=GOLD, width=2)
HEAD = [
    "......hHHHh.h.....",
    "....hHHHHHHHHh....",
    "...HHHHHHHHHHHH...",
    "..hHHHHHhHHHHHHh..",
    "..HHHHHhhhHHHHHH..",
    ".hHHHSSSSSSShHHH..",
    ".HHHSSSSSSSSSHHh..",
    "..HHSSkSSSkSSHH...",
    "..HHSSkSSSkSSHh...",
    "...HSSSSSSSSSH....",
    "....SSSSmSSSS.....",
    ".....SSSSSSS......",
    "...RRRRRRRRRRR....",
    "..RRRRRRRRRRRRRr..",
    ".rRRCCCCCCCCRRRRr.",
    ".rRCCCCCCCCCCrRRr.",
]
HC = {"H": (236, 236, 248, 255), "h": (170, 170, 200, 255), "S": (238, 196, 168, 255), "k": (40, 30, 70, 255),
      "m": (200, 120, 110, 255), "R": (200, 50, 50, 255), "r": (134, 26, 34, 255), "C": (54, 50, 80, 255)}
for y, row in enumerate(HEAD):
    for x, ch in enumerate(row):
        if ch in HC:
            img.putpixel((13 + x, 11 + y), HC[ch])
save(img, HUD, "portrait.png")

# small plate for "Lv 2" (9-slice, margins 4)
img = Image.new("RGBA", (24, 12), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.polygon([(0, 6), (4, 0), (19, 0), (23, 6), (19, 11), (4, 11)], fill=FILL, outline=GOLD)
save(img, HUD, "plate_small.png")

# bar frame (9-slice, margins 6): dark, gold thin border, pointed right end
img = Image.new("RGBA", (40, 14), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.polygon([(0, 1), (33, 1), (39, 7), (33, 12), (0, 12)], fill=(12, 9, 20, 235), outline=INK)
d.line([(1, 2), (32, 2), (37, 7), (32, 11), (1, 11), (1, 2)], fill=GOLD_D, width=1)
diamond(d, 36, 7, 1, GOLD_L)
save(img, HUD, "bar_frame.png")
# fills: vertical gradients with a highlight line
for name, top, bot in [("hp", (255, 110, 110), (170, 30, 40)), ("st", (130, 240, 120), (40, 140, 60)),
                       ("mp", (120, 170, 255), (40, 70, 200)), ("xp", (190, 140, 255), (100, 60, 190)),
                       ("boss", (255, 120, 90), (150, 30, 30))]:
    img = Image.new("RGBA", (4, 8))
    for y in range(8):
        c = lerp(top, bot, y / 7)
        if y == 1:
            c = lerp(c, (255, 255, 255), 0.35)
        for x in range(4):
            img.putpixel((x, y), c + (255,))
    save(img, HUD, f"fill_{name}.png")


def icon(name, size, fn):
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    fn(ImageDraw.Draw(im))
    save(im, HUD, name)


def heart(d):
    d.ellipse([1, 2, 6, 7], fill=(230, 50, 60, 255))
    d.ellipse([5, 2, 10, 7], fill=(230, 50, 60, 255))
    d.polygon([(1, 5), (10, 5), (5, 11)], fill=(230, 50, 60, 255))
    d.point((3, 3), fill=(255, 200, 200, 255))


icon("icon_heart.png", 12, heart)
icon("icon_bolt.png", 12, lambda d: d.polygon([(7, 0), (2, 7), (5, 7), (3, 12), (10, 4), (6, 4), (8, 0)], fill=(140, 240, 90, 255)))
icon("icon_gem.png", 12, lambda d: (d.polygon([(6, 0), (11, 4), (6, 11), (1, 4)], fill=(70, 140, 255, 255)), d.polygon([(6, 0), (8, 4), (6, 11), (4, 4)], fill=(150, 200, 255, 255))))
icon("icon_coin.png", 10, lambda d: (d.ellipse([0, 0, 9, 9], fill=(240, 190, 60, 255), outline=(160, 110, 30, 255)), d.line([(4, 2), (4, 7)], fill=(255, 240, 170, 255))))


def potion(col):
    def f(d):
        d.rectangle([4, 0, 5, 2], fill=(200, 170, 130, 255))
        d.ellipse([1, 2, 8, 9], fill=col, outline=INK)
        d.point((3, 4), fill=(255, 255, 255, 255))
    return f


icon("icon_potion_hp.png", 10, potion((220, 50, 60, 255)))
icon("icon_potion_mp.png", 10, potion((70, 110, 240, 255)))
icon("icon_diamond.png", 9, lambda d: (diamond(d, 4, 4, 4, GOLD), diamond(d, 4, 4, 1, (255, 246, 214, 255))))

# skill slots 24x24
for name, border in [("slot.png", (110, 96, 150, 255)), ("slot_ult.png", GOLD)]:
    img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 23, 23], fill=(14, 10, 24, 220), outline=INK)
    d.rectangle([1, 1, 22, 22], outline=border)
    d.rectangle([2, 2, 21, 21], outline=(40, 32, 60, 255))
    save(img, HUD, name)
# key cap (9-slice, margins 3)
img = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rounded_rectangle([0, 0, 11, 11], 2, fill=(28, 20, 40, 255), outline=GOLD)
save(img, HUD, "keycap.png")
# long bar for the controls hint (9-slice, margins 10): thin gold lines
img = Image.new("RGBA", (40, 18), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.polygon([(0, 9), (6, 1), (33, 1), (39, 9), (33, 16), (6, 16)], fill=(16, 12, 26, 210), outline=INK)
d.line([(2, 9), (7, 2), (32, 2), (37, 9), (32, 15), (7, 15), (2, 9)], fill=GOLD_D, width=1)
diamond(d, 3, 9, 1, GOLD_L)
diamond(d, 36, 9, 1, GOLD_L)
save(img, HUD, "bar_long.png")

# ================================================================== castle hall tile
W, H = 320, 180
BR = [(30, 20, 46), (40, 28, 60), (52, 37, 76), (64, 46, 92), (78, 57, 110), (94, 70, 128), (112, 86, 148)]
hall = np.zeros((H, W, 4), np.uint8)


def put(x, y, c, a=255):
    x %= W
    if 0 <= y < H:
        hall[y, x, :3] = c[:3]
        hall[y, x, 3] = a


def get(x, y):
    return tuple(hall[y % H, x % W, :3])


# brick wall (light falls from the windows/torches -> handled later)
for y in range(H):
    for x in range(W):
        row = y // 8
        off = 8 if row % 2 else 0
        bx = (x + off) % 16
        by = y % 8
        v = 0.42 - 0.18 * (y / H) + 0.08 * math.sin((x + off) // 16 * 1.7 + row * 2.3)
        if by == 7 or bx == 15:
            v -= 0.22  # mortar
        elif by == 0:
            v += 0.06
        put(x, y, ramp(BR, v, x, y))
# darker top (ceiling shadow)
for y in range(24):
    for x in range(W):
        if BAYER[y % 4, x % 4] < (24 - y) / 30:
            put(x, y, lerp(get(x, y), (18, 12, 30), 0.5))


def pillar(cx):
    for y in range(0, 162):
        for x in range(cx - 10, cx + 11):
            u = (x - cx) / 10
            v = 0.55 - 0.3 * u * u + 0.12 * (1 if u < 0 else -0.4)
            if (y // 10) % 2 == 0 and abs(x - cx) == 0:
                v -= 0.1
            if y % 10 == 9:
                v -= 0.18
            put(x, y, ramp(BR, v + 0.08, x, y))
    for y in range(146, 162):  # base
        for x in range(cx - 13, cx + 14):
            put(x, y, ramp(BR, 0.55 - 0.15 * ((y - 146) % 6 == 5), x, y))
    for y in range(18, 24):  # capital
        for x in range(cx - 12, cx + 13):
            put(x, y, ramp(BR, 0.62 - 0.1 * (y - 18) / 6, x, y))
    # torch bracket
    for y in range(92, 100):
        put(cx - 1, y, (40, 28, 26))
        put(cx, y, (60, 40, 30))
        put(cx + 1, y, (40, 28, 26))
    for x in range(cx - 3, cx + 4):
        put(x, 92, (90, 64, 40))


def window(cx, top, w=36, h=64):
    # sky inside the arch
    sky = [(18, 14, 46), (28, 22, 66), (44, 34, 92), (70, 52, 120)]
    for y in range(top - w // 2, top + h):
        for x in range(cx - w // 2, cx + w // 2 + 1):
            if y < top and (x - cx) ** 2 + (y - top) ** 2 > (w // 2) ** 2:
                continue
            t = (y - (top - w // 2)) / (h + w // 2)
            put(x, y, ramp(sky, t * 1.1, x, y))
    # stars, moon, far castle silhouette with one lit window
    for k in range(7):
        sx = cx - w // 2 + 3 + (k * 37) % (w - 6)
        sy = top - 8 + (k * 23) % 30
        put(sx, sy, (220, 210, 255))
    mx, my = cx - 6, top + 2
    for y in range(my - 6, my + 7):
        for x in range(mx - 6, mx + 7):
            if (x - mx) ** 2 + (y - my) ** 2 <= 36 and (x - mx - 3) ** 2 + (y - my + 2) ** 2 > 25:
                put(x, y, (250, 244, 210))
    base = top + h - 4
    sil = (34, 22, 56)
    for x in range(cx - w // 2, cx + w // 2 + 1):
        hgt = 10 + (6 if abs(x - (cx + 6)) < 4 else 0) + (14 if abs(x - (cx + 6)) < 2 else 0) + (5 if abs(x - (cx - 9)) < 3 else 0)
        for y in range(base - hgt, base + 4):
            put(x, y, sil)
    put(cx + 6, base - 12, (255, 200, 90))
    put(cx + 6, base - 11, (255, 200, 90))
    # stone frame + columns + sill
    for y in range(top - w // 2 - 4, top + h + 1):
        for x in range(cx - w // 2 - 4, cx + w // 2 + 5):
            inside_outer = (y >= top or (x - cx) ** 2 + (y - top) ** 2 <= (w // 2 + 4) ** 2)
            inside = (y >= top - 0 and abs(x - cx) <= w // 2) or (y < top and (x - cx) ** 2 + (y - top) ** 2 <= (w // 2) ** 2)
            if inside_outer and not inside and y < top + h:
                v = 0.7 - 0.25 * (x > cx)
                if (x + y) % 6 == 0:
                    v -= 0.12
                put(x, y, ramp(BR, v, x, y))
    for y in range(top + h, top + h + 5):
        for x in range(cx - w // 2 - 8, cx + w // 2 + 9):
            put(x, y, ramp(BR, 0.75 - 0.12 * (y - top - h), x, y))
    for x0 in (cx - w // 2 + 1, cx + w // 2 - 3):  # little side columns
        for y in range(top - 4, top + h):
            for x in range(x0, x0 + 3):
                put(x, y, ramp(BR, 0.62 - 0.12 * (x - x0), x, y))


def banner(cx, top=26, w=14, h=46):
    for x in range(cx - w // 2 - 4, cx + w // 2 + 5):
        put(x, top - 2, (70, 50, 40))
        put(x, top - 1, (40, 28, 26))
    red = [(70, 16, 36), (100, 24, 46), (130, 34, 56), (156, 48, 68)]
    for y in range(top, top + h):
        for x in range(cx - w // 2, cx + w // 2 + 1):
            if y > top + h - 9 and abs(x - cx) < (y - (top + h - 9)) * 1.1:
                continue
            v = 0.55 + 0.25 * math.sin((x - cx) / 2.0) - 0.2 * (y - top) / h
            put(x, y, ramp(red, v, x, y))
    gold = (180, 120, 70)
    for dy in range(-6, 7):
        put(cx, top + 18 + dy, gold)
    for dx in range(-4, 5):
        put(cx + dx, top + 16, gold)


def light_shaft(x0, top, w=36, h=64):
    for y in range(top + h, 162):
        k = (y - top - h) / (162 - top - h)
        xa = x0 - w // 2 + int(k * 40)
        xb = x0 + w // 2 + int(k * 58)
        for x in range(xa, xb):
            # soft: tint every pixel a little, stronger near the window
            put(x, y, lerp(get(x, y), (150, 120, 210), 0.16 * (1 - k)))


def vines(x0, length, seed):
    r = np.random.default_rng(seed)
    x = x0
    for y in range(0, length):
        if r.random() < 0.3:
            x += int(r.integers(-1, 2))
        put(x, y, (58, 92, 52))
        if r.random() < 0.35:
            put(x + int(r.choice([-1, 1])), y, (86, 130, 66))


pillar(0)
pillar(160)
window(80, 40)
window(240, 40)
light_shaft(80, 40)
light_shaft(240, 40)
banner(122)
banner(198)
vines(8, 40, 1)
vines(150, 26, 2)
vines(172, 55, 3)
vines(300, 34, 4)
Image.fromarray(hall, "RGBA").save(os.path.join(LVL, "hall.png"))
Image.fromarray(hall, "RGBA").resize((1280, 720), Image.NEAREST).save(os.path.join(ROOT, "build/hall_preview.png"))
print("ingame art ok")
