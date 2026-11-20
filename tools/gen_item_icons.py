#!/usr/bin/env python3
"""Pixel icons (32x32) for armour, accessories and potions.
Output: art/icons/items/<id>.png (picked up by ItemUI.art_icon).
Each shape is drawn flat, then shaded (top-left light, bottom-right dark)
and outlined. Re-run after editing. Needs Pillow."""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageChops

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "art/icons/items")
os.makedirs(OUT, exist_ok=True)

INK = (12, 8, 18, 255)
GOLD, GOLD_L, GOLD_D = (236, 186, 104, 255), (255, 230, 160, 255), (150, 98, 46, 255)
STEEL, STEEL_L, STEEL_D = (176, 182, 204, 255), (236, 240, 255, 255), (96, 100, 126, 255)
LEATHER, LEATHER_L, LEATHER_D = (150, 104, 62, 255), (196, 146, 96, 255), (92, 60, 34, 255)


def c(hexs):
    return tuple(int(hexs[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def light(col, k=0.35):
    return tuple(int(v + (255 - v) * k) for v in col[:3]) + (255,)


def dark(col, k=0.4):
    return tuple(int(v * (1 - k)) for v in col[:3]) + (255,)


def finish(img, name):
    """Outline every opaque shape with INK, save."""
    a = img.getchannel("A").point(lambda v: 255 if v > 0 else 0)
    grown = a.filter(ImageFilter.MaxFilter(3))
    edge = ImageChops.subtract(grown, a)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(INK, mask=edge)
    out.alpha_composite(img)
    out.save(os.path.join(OUT, name + ".png"))


def new():
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


# ------------------------------------------------------------------ body armour
def torso(d, col, hi, lo):
    d.polygon([(6, 6), (12, 4), (20, 4), (26, 6), (29, 13), (25, 15), (24, 28), (8, 28), (7, 15), (3, 13)], fill=col)
    d.polygon([(6, 6), (12, 4), (13, 7), (9, 15), (7, 15), (3, 13)], fill=hi)       # left shoulder light
    d.polygon([(24, 15), (25, 15), (29, 13), (26, 7), (24, 12)], fill=lo)            # right shade
    d.line([(9, 27), (23, 27)], fill=lo)
    d.polygon([(12, 4), (16, 9), (20, 4)], fill=INK)                                 # neck


def chainmail():
    img, d = new()
    torso(d, STEEL, STEEL_L, STEEL_D)
    for y in range(10, 27, 2):
        for x in range(8 + (y // 2) % 2, 25, 2):
            if img.getpixel((x, y))[3]:
                d.point((x, y), fill=STEEL_D)
    d.rectangle([8, 18, 24, 19], fill=LEATHER_D)
    d.rectangle([15, 18, 17, 19], fill=GOLD)
    finish(img, "chainmail")


def cloth_tunic():
    img, d = new()
    col = c("b09a70")
    torso(d, col, light(col), dark(col))
    d.line([(16, 9), (16, 27)], fill=dark(col))
    d.rectangle([8, 18, 24, 20], fill=c("6a4a2a"))
    d.point((16, 12), fill=c("e8dcc0")); d.point((16, 15), fill=c("e8dcc0"))
    finish(img, "cloth_tunic")


def ranger_vest():
    img, d = new()
    col = c("4a6e3a")
    torso(d, col, light(col), dark(col))
    d.polygon([(12, 7), (16, 12), (20, 7), (19, 27), (13, 27)], fill=c("2e4a24"))      # open front
    d.line([(12, 7), (16, 12), (20, 7)], fill=LEATHER_L)
    d.rectangle([9, 13, 12, 25], fill=LEATHER)                                         # belt strap
    d.rectangle([20, 20, 23, 24], fill=LEATHER); d.point((21, 21), fill=GOLD)          # pouch
    finish(img, "ranger_vest")


# ------------------------------------------------------------------ helmets
def iron_helm():
    img, d = new()
    d.pieslice([5, 3, 27, 27], 180, 360, fill=STEEL)
    d.rectangle([5, 15, 27, 27], fill=STEEL)
    d.pieslice([7, 5, 17, 21], 180, 270, fill=STEEL_L)
    d.rectangle([22, 15, 27, 27], fill=STEEL_D)
    d.rectangle([8, 16, 24, 19], fill=INK)                                             # visor slit
    d.rectangle([15, 19, 17, 26], fill=INK)
    d.line([(16, 3), (16, 14)], fill=GOLD, width=2)                                    # crest
    d.line([(5, 27), (27, 27)], fill=STEEL_D)
    finish(img, "iron_helm")


def leather_cap():
    img, d = new()
    d.pieslice([5, 6, 27, 30], 180, 360, fill=LEATHER)
    d.pieslice([8, 8, 18, 24], 180, 270, fill=LEATHER_L)
    d.rectangle([4, 17, 28, 21], fill=LEATHER_D)                                       # band
    d.line([(16, 6), (16, 17)], fill=LEATHER_D)                                        # seam
    for x in (8, 12, 20, 24):
        d.point((x, 19), fill=LEATHER_L)
    finish(img, "leather_cap")


def mage_hood():
    img, d = new()
    col = c("6a3e8e")
    d.polygon([(16, 2), (24, 10), (28, 28), (4, 28), (8, 10)], fill=col)
    d.polygon([(16, 2), (8, 10), (4, 28), (9, 28), (12, 12)], fill=light(col))
    d.polygon([(24, 10), (28, 28), (23, 28)], fill=dark(col))
    d.ellipse([10, 12, 22, 27], fill=INK)                                              # face opening
    d.point((13, 19), fill=c("8ad0ff")); d.point((19, 19), fill=c("8ad0ff"))           # glowing eyes
    d.line([(5, 27), (27, 27)], fill=GOLD)
    finish(img, "mage_hood")


# ------------------------------------------------------------------ legs / feet
def legs(d, col, hi, lo):
    d.rectangle([7, 4, 25, 10], fill=col)
    d.polygon([(7, 10), (15, 10), (14, 29), (8, 29)], fill=col)
    d.polygon([(17, 10), (25, 10), (24, 29), (18, 29)], fill=col)
    d.line([(8, 11), (9, 28)], fill=hi, width=2)
    d.line([(23, 11), (23, 28)], fill=lo, width=2)


def leather_pants():
    img, d = new()
    legs(d, LEATHER, LEATHER_L, LEATHER_D)
    d.rectangle([7, 4, 25, 6], fill=LEATHER_D)
    d.rectangle([15, 4, 17, 6], fill=GOLD)
    d.line([(11, 16), (12, 20)], fill=LEATHER_D)                                       # stitches
    finish(img, "leather_pants")


def plated_greaves():
    img, d = new()
    legs(d, STEEL, STEEL_L, STEEL_D)
    for y in (13, 19, 25):
        d.line([(8, y), (14, y)], fill=STEEL_D); d.line([(18, y), (24, y)], fill=STEEL_D)
    d.ellipse([9, 15, 13, 18], fill=STEEL_L); d.ellipse([19, 15, 23, 18], fill=STEEL_L)  # knees
    d.rectangle([7, 4, 25, 6], fill=GOLD_D)
    finish(img, "plated_greaves")


def boot(d, x, col, hi, lo, trim):
    d.polygon([(x, 6), (x + 8, 6), (x + 8, 21), (x + 14, 23), (x + 14, 28), (x, 28)], fill=col)
    d.line([(x + 1, 7), (x + 1, 27)], fill=hi, width=2)
    d.rectangle([x, 26, x + 14, 28], fill=lo)
    d.rectangle([x, 6, x + 8, 8], fill=trim)


def worn_boots():
    img, d = new()
    col = c("6b4a2c")
    boot(d, 3, dark(col, 0.2), col, dark(col, 0.5), dark(col, 0.5))
    boot(d, 13, col, light(col), dark(col), dark(col, 0.5))
    d.point((18, 15), fill=INK); d.point((19, 19), fill=INK)                           # holes
    d.line([(14, 12), (18, 12)], fill=dark(col, 0.6))
    finish(img, "worn_boots")


def swift_boots():
    img, d = new()
    col = c("4fbf98")
    boot(d, 3, dark(col, 0.25), col, dark(col, 0.5), GOLD_D)
    boot(d, 13, col, light(col), dark(col), GOLD)
    d.polygon([(21, 9), (29, 4), (27, 9), (31, 8), (25, 14)], fill=c("f0f6ff"))        # wing
    d.line([(22, 10), (28, 6)], fill=c("a8c8e8"))
    finish(img, "swift_boots")


# ------------------------------------------------------------------ accessories
def copper_ring():
    img, d = new()
    col = c("c08a3e")
    d.ellipse([6, 10, 26, 30], fill=col)
    d.ellipse([10, 14, 22, 26], fill=(0, 0, 0, 0))
    d.arc([7, 11, 25, 29], 150, 260, fill=light(col, 0.5), width=2)
    d.arc([7, 11, 25, 29], 330, 60, fill=dark(col), width=2)
    d.polygon([(16, 2), (21, 7), (16, 12), (11, 7)], fill=c("e05050"))                 # gem
    d.polygon([(16, 3), (19, 7), (16, 7)], fill=c("ffb0b0"))
    finish(img, "copper_ring")


def power_band():
    img, d = new()
    col = c("ff7a5c")
    d.ellipse([3, 8, 29, 26], fill=dark(col, 0.25))
    d.ellipse([7, 12, 25, 22], fill=(0, 0, 0, 0))
    d.rectangle([3, 14, 29, 20], fill=col)
    d.rectangle([7, 15, 25, 19], fill=(0, 0, 0, 0))
    d.arc([3, 8, 29, 26], 180, 260, fill=light(col), width=2)
    for x in (5, 26):
        d.rectangle([x - 1, 15, x + 1, 19], fill=GOLD)
    d.polygon([(16, 22), (20, 26), (16, 30), (12, 26)], fill=GOLD_L)                   # stud
    finish(img, "power_band")


def amulet(name, gem, stone_light):
    img, d = new()
    d.line([(6, 2), (16, 14), (26, 2)], fill=GOLD, width=2)
    d.ellipse([9, 13, 23, 27], fill=GOLD_D)
    d.ellipse([11, 15, 21, 25], fill=gem)
    d.ellipse([13, 17, 16, 20], fill=stone_light)
    d.arc([9, 13, 23, 27], 200, 300, fill=GOLD_L, width=1)
    d.polygon([(16, 26), (18, 30), (14, 30)], fill=GOLD)
    finish(img, name)


def lucky_charm():
    img, d = new()
    leaf, hi = c("4fbf5a"), c("a8f0a0")
    for cx, cy in ((12, 9), (20, 9), (12, 17), (20, 17)):
        d.ellipse([cx - 6, cy - 6, cx + 5, cy + 5], fill=leaf)
        d.ellipse([cx - 4, cy - 4, cx - 1, cy - 1], fill=hi)
    d.line([(16, 13), (16, 15)], fill=dark(leaf))
    d.line([(16, 20), (20, 30)], fill=c("3a8a3a"), width=2)                             # stem
    d.ellipse([14, 11, 18, 15], fill=GOLD_L)
    finish(img, "lucky_charm")


# ------------------------------------------------------------------ potions
def potion(name, liquid):
    img, d = new()
    glass = (210, 225, 240, 120)
    d.rectangle([12, 2, 20, 5], fill=c("8a5a30"))                                       # cork
    d.rectangle([13, 6, 19, 11], fill=glass)
    d.ellipse([5, 9, 27, 30], fill=glass)
    d.chord([7, 11, 25, 28], 0, 180, fill=liquid)
    d.rectangle([7, 18, 25, 20], fill=liquid)
    d.ellipse([10, 13, 14, 17], fill=(255, 255, 255, 200))                              # shine
    d.chord([7, 11, 25, 28], 20, 90, fill=dark(liquid))
    d.line([(12, 6), (20, 6)], fill=GOLD)
    finish(img, name)


chainmail(); cloth_tunic(); ranger_vest()
iron_helm(); leather_cap(); mage_hood()
leather_pants(); plated_greaves(); worn_boots(); swift_boots()
copper_ring(); power_band(); lucky_charm()
amulet("vigor_amulet", c("e04848"), c("ffb0b0"))
amulet("focus_pendant", c("6aa8ff"), c("d8ecff"))
potion("hp_potion", c("e03a4a"))
potion("mana_potion", c("3a6ae0"))
print("item icons ok:", len([f for f in os.listdir(OUT) if f.endswith(".png")]))
