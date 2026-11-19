#!/usr/bin/env python3
"""Shared UI art for menu screens (slot select, character creation...):
framed panels, weapon cards, heading ornaments, portrait frames and pixel
icons. Output: ui/common/art/. Re-run after editing. Needs Pillow."""
import os, math
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "ui/common/art")
os.makedirs(OUT, exist_ok=True)

GOLD, GOLD_D, GOLD_L = (236, 186, 104, 255), (150, 98, 46, 255), (255, 226, 160, 255)
PURP, PURP_D = (96, 84, 128, 255), (60, 52, 86, 255)
FILL = (22, 17, 36, 232)
INK = (10, 8, 18, 255)


def save(img, name):
    img.save(os.path.join(OUT, name))


def diamond(d, x, y, r, col):
    d.polygon([(x, y - r), (x + r, y), (x, y + r), (x - r, y)], fill=col)


# ------------------------------------------------------------------ panel (9-slice, margins 12)
def panel(name, size=48, gold=True, glow=False):
    pad = 6 if glow else 0
    s = size + pad * 2
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    r = [pad, pad, pad + size - 1, pad + size - 1]
    if glow:
        g = Image.new("L", img.size, 0)
        ImageDraw.Draw(g).rectangle(r, fill=255)
        g = g.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(3))
        gl = Image.new("RGBA", img.size, (255, 170, 70, 0))
        gl.putalpha(g.point(lambda v: int(v * 0.8)))
        img.alpha_composite(gl)
    d = ImageDraw.Draw(img)
    d.rectangle(r, fill=FILL, outline=INK)
    line = GOLD if glow else (GOLD_D if gold else PURP)
    d.rectangle([r[0] + 2, r[1] + 2, r[2] - 2, r[3] - 2], outline=line)
    d.rectangle([r[0] + 4, r[1] + 4, r[2] - 4, r[3] - 4], outline=(PURP_D if not glow else (200, 150, 80, 160)))
    # corner diamonds
    for (x, y) in [(r[0] + 2, r[1] + 2), (r[2] - 2, r[1] + 2), (r[0] + 2, r[3] - 2), (r[2] - 2, r[3] - 2)]:
        diamond(d, x, y, 3, GOLD_L if glow else GOLD)
    save(img, name)


panel("panel.png")
panel("panel_plain.png", gold=False)
panel("card.png", 40, gold=False)
panel("card_focus.png", 40, glow=True)

# ------------------------------------------------------------------ heading ornaments
img = Image.new("RGBA", (22, 13), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.line([(0, 6), (12, 6)], fill=GOLD_D, width=1)
diamond(d, 15, 6, 5, GOLD)
diamond(d, 15, 6, 2, (255, 246, 214, 255))
save(img, "ornament.png")
img = Image.new("RGBA", (260, 7), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.line([(6, 3), (253, 3)], fill=GOLD_D, width=1)
d.line([(20, 5), (200, 5)], fill=(150, 98, 46, 120), width=1)
diamond(d, 4, 3, 3, GOLD)
diamond(d, 255, 3, 3, GOLD)
diamond(d, 90, 3, 2, GOLD_L)
save(img, "heading_line.png")

# ------------------------------------------------------------------ portraits (36x36)
def portrait(name, filled):
    img = Image.new("RGBA", (36, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 35, 35], fill=(16, 12, 28, 255), outline=INK)
    d.rectangle([2, 2, 33, 33], outline=GOLD if filled else PURP)
    sil = (70, 60, 96, 255) if not filled else (150, 120, 180, 255)
    d.ellipse([12, 7, 23, 19], fill=sil)
    d.pieslice([6, 19, 29, 44], 180, 360, fill=sil)
    if filled:  # tiny red scarf
        d.rectangle([12, 19, 23, 21], fill=(196, 48, 48, 255))
    save(img, name)


portrait("portrait_empty.png", False)
portrait("portrait_hero.png", True)


# ------------------------------------------------------------------ icons
def icon(name, size, fn):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    fn(ImageDraw.Draw(img))
    save(img, name)


STEEL, STEEL_L, STEEL_D = (190, 196, 216, 255), (240, 242, 255, 255), (110, 114, 140, 255)
WOOD, WOOD_D = (150, 98, 54, 255), (96, 60, 34, 255)


def blade(d, x0, y0, x1, y1, w=3):
    d.line([(x0, y0), (x1, y1)], fill=STEEL, width=w)
    d.line([(x0 - 1, y0), (x1 - 1, y1)], fill=STEEL_L, width=1)
    d.line([(x0 + 1, y0 + 1), (x1 + 1, y1 + 1)], fill=STEEL_D, width=1)


def longsword(d):
    blade(d, 9, 23, 27, 5, 4)
    d.line([(5, 21), (12, 28)], fill=GOLD, width=3)          # guard
    d.line([(4, 28), (8, 24)], fill=WOOD, width=3)            # grip
    d.ellipse([1, 28, 5, 31], fill=GOLD_D)                     # pommel


def sword_shield(d):
    blade(d, 6, 26, 24, 8, 3)
    d.line([(3, 23), (9, 29)], fill=GOLD, width=2)
    d.ellipse([10, 6, 30, 28], fill=(150, 40, 46, 255), outline=INK)
    d.ellipse([12, 8, 28, 26], outline=GOLD, width=2)
    d.ellipse([17, 13, 23, 20], fill=(80, 140, 230, 255), outline=STEEL_L)


def spear(d):
    d.line([(3, 29), (24, 8)], fill=WOOD, width=2)
    d.polygon([(22, 6), (30, 2), (26, 10)], fill=STEEL, outline=STEEL_D)
    d.line([(21, 9), (24, 12)], fill=GOLD, width=2)


def hammer(d):
    d.line([(6, 29), (20, 12)], fill=WOOD, width=3)
    d.polygon([(12, 6), (22, 2), (30, 12), (20, 17)], fill=STEEL, outline=INK)
    d.line([(14, 6), (22, 3)], fill=STEEL_L, width=1)
    d.line([(4, 29), (8, 25)], fill=WOOD_D, width=3)


def bow(d):
    pts = [(4 + 20 * math.cos(math.radians(t)), 16 + 13 * math.sin(math.radians(t))) for t in range(-80, 81, 8)]
    d.line(pts, fill=WOOD, width=3)
    d.line([pts[0], pts[-1]], fill=(220, 220, 230, 255), width=1)
    d.line([(6, 16), (29, 16)], fill=STEEL_D, width=1)
    d.polygon([(27, 13), (31, 16), (27, 19)], fill=STEEL)
    d.line([(3, 14), (6, 16), (3, 18)], fill=(200, 60, 60, 255), width=1)


def staff(d):
    d.line([(5, 29), (22, 10)], fill=WOOD, width=3)
    d.ellipse([19, 2, 29, 12], fill=(70, 120, 230, 255), outline=(200, 220, 255, 255))
    d.ellipse([22, 4, 25, 7], fill=(230, 240, 255, 255))
    d.line([(18, 11), (22, 14)], fill=GOLD, width=2)


def great_shield(d):
    d.polygon([(6, 3), (26, 3), (27, 15), (16, 30), (5, 15)], fill=(52, 70, 140, 255), outline=INK)
    d.line([(7, 4), (25, 4), (26, 15), (16, 28), (6, 15), (7, 4)], fill=GOLD, width=2)
    for k in range(4):
        a = k * math.pi / 2
        d.line([(16, 14), (16 + 6 * math.cos(a), 14 + 6 * math.sin(a))], fill=STEEL_L, width=2)
    d.ellipse([14, 12, 18, 16], fill=GOLD_L)


def gauntlet(d):
    d.rounded_rectangle([8, 12, 24, 28], 3, fill=STEEL, outline=INK)
    for i in range(4):
        d.rounded_rectangle([8 + i * 4, 8, 11 + i * 4, 14], 1, fill=STEEL_L if i % 2 else STEEL, outline=INK)
    d.rounded_rectangle([4, 14, 9, 21], 1, fill=STEEL_L, outline=INK)  # thumb
    d.rectangle([9, 24, 23, 29], fill=GOLD_D, outline=INK)
    d.line([(10, 18), (22, 18)], fill=STEEL_D, width=1)


for n, fn in [("longsword", longsword), ("sword_shield", sword_shield), ("spear", spear), ("hammer", hammer),
              ("bow", bow), ("staff", staff), ("great_shield", great_shield), ("gauntlet", gauntlet)]:
    icon(f"weapon_{n}.png", 32, fn)

# attribute icons (16x16)
icon("attr_str.png", 16, lambda d: (d.line([(3, 13), (13, 3)], fill=STEEL_L, width=2), d.line([(2, 10), (6, 14)], fill=GOLD, width=2), d.line([(1, 15), (3, 13)], fill=WOOD, width=2)))
icon("attr_agi.png", 16, lambda d: (d.polygon([(13, 2), (9, 4), (4, 10), (3, 14), (6, 12), (11, 8)], fill=(150, 230, 170, 255)), d.line([(2, 15), (11, 5)], fill=(60, 120, 80, 255), width=1)))
icon("attr_int.png", 16, lambda d: (d.rectangle([2, 4, 7, 13], fill=(90, 130, 230, 255)), d.rectangle([8, 4, 13, 13], fill=(110, 150, 245, 255)), d.line([(7, 4), (7, 13)], fill=GOLD, width=1), d.line([(3, 6), (6, 6)], fill=(230, 235, 255, 255)), d.line([(9, 6), (12, 6)], fill=(230, 235, 255, 255))))
icon("attr_luck.png", 16, lambda d: [d.ellipse([x, y, x + 6, y + 6], fill=(255, 210, 90, 255)) for x, y in ((2, 2), (8, 2), (2, 8), (8, 8))])

LIGHT = (232, 222, 200, 255)
icon("icon_next.png", 16, lambda d: (d.line([(2, 8), (12, 8)], fill=LIGHT, width=2), d.polygon([(9, 3), (14, 8), (9, 13)], fill=LIGHT)))
icon("icon_prev.png", 16, lambda d: (d.line([(4, 8), (14, 8)], fill=LIGHT, width=2), d.polygon([(7, 3), (2, 8), (7, 13)], fill=LIGHT)))
icon("icon_start.png", 16, lambda d: d.polygon([(8, 1), (10, 6), (15, 6), (11, 9), (13, 15), (8, 11), (3, 15), (5, 9), (1, 6), (6, 6)], fill=GOLD))
icon("icon_plus.png", 16, lambda d: (d.rectangle([7, 3, 8, 12], fill=LIGHT), d.rectangle([3, 7, 12, 8], fill=LIGHT)))
icon("icon_trash.png", 16, lambda d: (d.rectangle([4, 5, 11, 14], outline=(230, 120, 120, 255)), d.line([(3, 3), (12, 3)], fill=(230, 120, 120, 255), width=2), d.line([(7, 7), (7, 12)], fill=(230, 120, 120, 255)), d.line([(9, 7), (9, 12)], fill=(230, 120, 120, 255))))
icon("icon_warn.png", 12, lambda d: (d.polygon([(6, 1), (11, 10), (1, 10)], fill=(230, 80, 70, 255)), d.line([(6, 4), (6, 7)], fill=(255, 240, 230, 255)), d.point((6, 9), fill=(255, 240, 230, 255))))
icon("icon_dice.png", 16, lambda d: (d.rounded_rectangle([2, 2, 13, 13], 2, fill=(236, 226, 255, 255), outline=INK), [d.rectangle([x, y, x + 1, y + 1], fill=(120, 60, 180, 255)) for x, y in ((4, 4), (10, 4), (7, 7), (4, 10), (10, 10))]))
print("ui art ok")
