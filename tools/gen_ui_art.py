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


# ================================================================== castle panel (Tab screen, pause)
STONE = [(30, 25, 44, 255), (44, 37, 62, 255), (58, 50, 80, 255), (74, 64, 100, 255), (92, 82, 120, 255)]


def castle_frame():
    S, B = 56, 12  # size, border width (9-slice margins = 16)
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, S - 1, S - 1], fill=STONE[0])
    # stone blocks along the border
    for y in range(0, S, 6):
        off = 3 if (y // 6) % 2 else 0
        for x in range(-off, S, 9):
            for yy in range(y, min(y + 5, S)):
                for xx in range(max(x, 0), min(x + 8, S)):
                    if xx < B or xx >= S - B or yy < B or yy >= S - B:
                        shade = STONE[2 + ((x // 9 + y // 6) % 2)]
                        if yy == y:
                            shade = STONE[4]
                        img.putpixel((xx, yy), shade)
    d.rectangle([B - 2, B - 2, S - B + 1, S - B + 1], outline=INK)
    d.rectangle([B - 1, B - 1, S - B, S - B], outline=GOLD_D)
    d.rectangle([B, B, S - B - 1, S - B - 1], fill=(18, 14, 30, 246))
    d.rectangle([B + 1, B + 1, S - B - 2, S - B - 2], outline=(52, 44, 76, 255))
    for (x, y) in [(B - 1, B - 1), (S - B, B - 1), (B - 1, S - B), (S - B, S - B)]:
        diamond(d, x, y, 2, GOLD)
    save(img, "castle_frame.png")


castle_frame()

# torch (16x26) and banner (18x44) to hang on the frame sides
img = Image.new("RGBA", (16, 26), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rectangle([6, 12, 9, 25], fill=(90, 60, 36, 255), outline=INK)
d.rectangle([4, 11, 11, 13], fill=(130, 100, 60, 255))
d.polygon([(3, 11), (12, 11), (10, 4), (8, 0), (5, 5)], fill=(255, 150, 50, 255))
d.polygon([(5, 11), (10, 11), (8, 4)], fill=(255, 230, 140, 255))
save(img, "torch.png")
img = Image.new("RGBA", (18, 44), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rectangle([0, 0, 17, 2], fill=(90, 66, 40, 255))
d.polygon([(2, 3), (15, 3), (15, 40), (8, 34), (2, 40)], fill=(120, 28, 44, 255), outline=INK)
d.line([(3, 4), (3, 37)], fill=(160, 48, 64, 255))
d.rectangle([6, 12, 11, 22], outline=GOLD)  # little tower emblem
d.rectangle([7, 10, 10, 12], fill=GOLD)
d.line([(8, 16), (9, 16)], fill=GOLD)
save(img, "banner.png")

# section line (underline for headings) is heading_line.png; small "i" info icon
icon("icon_info.png", 14, lambda d: (d.ellipse([0, 0, 13, 13], outline=GOLD, width=1), d.rectangle([6, 6, 7, 10], fill=GOLD), d.rectangle([6, 3, 7, 4], fill=GOLD)))
icon("icon_bag.png", 14, lambda d: (d.polygon([(3, 5), (10, 5), (12, 13), (1, 13)], fill=(170, 120, 60, 255), outline=INK), d.line([(4, 5), (6, 1), (8, 1), (9, 5)], fill=GOLD)))
icon("icon_tab_gear.png", 16, lambda d: (d.pieslice([2, 2, 13, 14], 180, 360, fill=STEEL), d.rectangle([2, 8, 13, 10], fill=STEEL), d.rectangle([5, 10, 10, 13], fill=STEEL_D), d.rectangle([6, 6, 9, 7], fill=INK)))
icon("icon_tab_skills.png", 16, lambda d: d.polygon([(8, 0), (10, 6), (16, 8), (10, 10), (8, 16), (6, 10), (0, 8), (6, 6)], fill=GOLD))

# stat + slot icons (12x12)
S12 = {}


def i12(name, fn):
    icon(f"stat_{name}.png", 12, fn)


i12("hp", lambda d: (d.ellipse([0, 1, 5, 6], fill=(230, 60, 70, 255)), d.ellipse([5, 1, 10, 6], fill=(230, 60, 70, 255)), d.polygon([(0, 4), (10, 4), (5, 10)], fill=(230, 60, 70, 255))))
i12("hp_regen", lambda d: (d.rectangle([4, 1, 6, 10], fill=(240, 90, 90, 255)), d.rectangle([1, 4, 9, 6], fill=(240, 90, 90, 255))))
i12("stamina", lambda d: d.polygon([(6, 0), (2, 6), (5, 6), (3, 11), (9, 4), (6, 4), (8, 0)], fill=(250, 210, 70, 255)))
i12("stamina_regen", lambda d: d.polygon([(6, 0), (2, 6), (5, 6), (3, 11), (9, 4), (6, 4), (8, 0)], fill=(150, 230, 90, 255)))
i12("mana", lambda d: d.polygon([(5, 0), (10, 5), (5, 11), (0, 5)], fill=(80, 170, 255, 255)))
i12("mana_regen", lambda d: (d.polygon([(5, 0), (10, 5), (5, 11), (0, 5)], fill=(80, 170, 255, 255)), d.rectangle([4, 4, 6, 7], fill=(220, 240, 255, 255))))
i12("damage", lambda d: (d.line([(1, 10), (9, 2)], fill=STEEL_L, width=2), d.line([(1, 7), (4, 10)], fill=GOLD, width=1)))
i12("attack_speed", lambda d: (d.line([(1, 10), (7, 4)], fill=STEEL_L, width=2), d.line([(6, 1), (10, 1)], fill=(255, 230, 120, 255)), d.line([(8, 3), (11, 3)], fill=(255, 230, 120, 255))))
i12("move_speed", lambda d: (d.rectangle([2, 2, 6, 8], fill=(170, 120, 70, 255)), d.rectangle([2, 8, 10, 10], fill=(130, 90, 50, 255))))
i12("crit", lambda d: d.polygon([(5, 0), (6, 4), (10, 5), (6, 6), (5, 10), (4, 6), (0, 5), (4, 4)], fill=(255, 210, 90, 255)))
i12("cdr", lambda d: (d.polygon([(1, 0), (9, 0), (5, 5)], fill=(200, 170, 120, 255)), d.polygon([(5, 5), (9, 10), (1, 10)], fill=(200, 170, 120, 255)), d.line([(1, 0), (9, 0)], fill=GOLD), d.line([(1, 10), (9, 10)], fill=GOLD)))
i12("armor", lambda d: d.polygon([(1, 1), (9, 1), (9, 6), (5, 10), (1, 6)], fill=(210, 160, 70, 255), outline=INK))
for nm, fn in {
    "weapon": lambda d: (d.line([(1, 10), (9, 2)], fill=STEEL_L, width=2), d.line([(1, 7), (4, 10)], fill=GOLD)),
    "helmet": lambda d: (d.pieslice([1, 1, 10, 12], 180, 360, fill=STEEL), d.rectangle([1, 6, 10, 9], fill=STEEL), d.rectangle([4, 6, 7, 7], fill=INK)),
    "armor": lambda d: (d.polygon([(1, 2), (4, 1), (7, 1), (10, 2), (9, 10), (2, 10)], fill=STEEL), d.line([(5, 2), (5, 9)], fill=STEEL_D)),
    "pants": lambda d: (d.rectangle([2, 1, 9, 4], fill=STEEL), d.rectangle([2, 4, 4, 10], fill=STEEL), d.rectangle([7, 4, 9, 10], fill=STEEL)),
    "shoes": lambda d: (d.rectangle([2, 2, 5, 8], fill=STEEL), d.rectangle([2, 7, 10, 10], fill=STEEL)),
    "accessory": lambda d: (d.ellipse([1, 3, 9, 11], outline=STEEL_L, width=2), d.polygon([(5, 0), (7, 2), (5, 4), (3, 2)], fill=(120, 200, 255, 255))),
}.items():
    icon(f"slot_{nm}.png", 12, fn)

# settings: icons, slider, checkbox
icon("icon_volume.png", 14, lambda d: (d.polygon([(1, 5), (4, 5), (8, 1), (8, 12), (4, 8), (1, 8)], fill=(220, 210, 190, 255)), d.arc([7, 3, 13, 10], -60, 60, fill=(220, 210, 190, 255))))
icon("icon_music.png", 14, lambda d: (d.ellipse([1, 9, 5, 13], fill=GOLD), d.ellipse([8, 7, 12, 11], fill=GOLD), d.line([(5, 11), (5, 2), (12, 0), (12, 9)], fill=GOLD, width=1)))
icon("icon_sfx.png", 14, lambda d: [d.line([(x, 7 - h), (x, 7 + h)], fill=(220, 210, 190, 255), width=1) for x, h in ((1, 1), (3, 3), (5, 5), (7, 2), (9, 4), (11, 2), (13, 1))])
img = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
diamond(d, 6, 6, 5, (40, 30, 20, 255))
d.ellipse([1, 1, 10, 10], fill=(240, 220, 170, 255), outline=GOLD_D)
d.ellipse([3, 3, 6, 6], fill=(255, 250, 230, 255))
save(img, "slider_grabber.png")
for nm, col in [("slider_track.png", (16, 12, 26, 255)), ("slider_fill.png", None)]:
    img = Image.new("RGBA", (12, 6), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if col:
        d.rounded_rectangle([0, 0, 11, 5], 2, fill=col, outline=(70, 60, 96, 255))
    else:
        d.rounded_rectangle([0, 0, 11, 5], 2, fill=(220, 160, 70, 255), outline=GOLD_D)
        d.line([(2, 1), (9, 1)], fill=(255, 225, 150, 255))
    save(img, nm)
for nm, on in [("check_on.png", True), ("check_off.png", False)]:
    img = Image.new("RGBA", (14, 14), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, 13, 13], 2, fill=(26, 20, 40, 255), outline=GOLD if on else PURP)
    if on:
        d.line([(3, 7), (6, 10), (11, 3)], fill=(255, 230, 160, 255), width=2)
    save(img, nm)
# title plate (9-slice margins 14): gold framed plate with pointed ends
img = Image.new("RGBA", (48, 24), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.polygon([(0, 12), (8, 1), (39, 1), (47, 12), (39, 22), (8, 22)], fill=(30, 22, 40, 250), outline=INK)
d.line([(2, 12), (9, 2), (38, 2), (45, 12), (38, 21), (9, 21), (2, 12)], fill=GOLD, width=1)
d.line([(5, 12), (10, 5), (37, 5), (42, 12), (37, 18), (10, 18), (5, 12)], fill=GOLD_D, width=1)
save(img, "title_plate.png")
# item slot box (9-slice margins 4): normal / selected
for nm, border in [("slot_box.png", (70, 60, 96, 255)), ("slot_box_focus.png", GOLD)]:
    img = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 11, 11], fill=(14, 10, 24, 235), outline=border)
    if border == GOLD:
        d.rectangle([1, 1, 10, 10], outline=(160, 110, 50, 255))
    save(img, nm)
print("panel art ok")


# ================================================================== modal emblems, laurels, god badges
def emblem(name, size, fn):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    fn(ImageDraw.Draw(img), size)
    save(img, name)


def tower_emblem(d, s):
    d.ellipse([0, 0, s - 1, s - 1], fill=(40, 30, 60, 255), outline=GOLD)
    d.rectangle([9, 9, 15, 20], fill=GOLD)
    d.rectangle([8, 7, 16, 9], fill=GOLD)
    for x in (8, 11, 14):
        d.rectangle([x, 5, x + 1, 7], fill=GOLD)
    d.rectangle([11, 15, 13, 20], fill=(40, 30, 60, 255))


def sun_emblem(d, s):
    c = s // 2
    for k in range(12):
        a = k * math.pi / 6
        d.line([(c + 6 * math.cos(a), c + 6 * math.sin(a)), (c + 11 * math.cos(a), c + 11 * math.sin(a))], fill=GOLD, width=2)
    d.ellipse([c - 5, c - 5, c + 5, c + 5], fill=GOLD_L, outline=GOLD)


def skull_emblem(d, s):
    d.ellipse([0, 0, s - 1, s - 1], fill=(60, 14, 22, 255), outline=(230, 70, 70, 255))
    d.ellipse([6, 5, 18, 16], fill=(240, 220, 210, 255))
    d.rectangle([9, 14, 15, 19], fill=(240, 220, 210, 255))
    d.ellipse([8, 9, 11, 12], fill=(60, 14, 22, 255))
    d.ellipse([13, 9, 16, 12], fill=(60, 14, 22, 255))
    d.line([(11, 17), (11, 19)], fill=(60, 14, 22, 255))
    d.line([(13, 17), (13, 19)], fill=(60, 14, 22, 255))


def fire_emblem(d, s):
    d.line([(4, s - 4), (s - 4, s - 7)], fill=(120, 80, 50, 255), width=3)
    d.line([(4, s - 7), (s - 4, s - 4)], fill=(120, 80, 50, 255), width=3)
    d.polygon([(6, s - 7), (s - 6, s - 7), (s // 2 + 2, 3), (s // 2 - 3, 8)], fill=(255, 150, 50, 255))
    d.polygon([(9, s - 7), (s - 9, s - 7), (s // 2, 9)], fill=(255, 230, 140, 255))


def bars_emblem(d, s):
    for i, h in enumerate((6, 11, 15)):
        d.rectangle([3 + i * 6, s - 3 - h, 6 + i * 6, s - 3], fill=GOLD)


def shop_emblem(d, s):
    d.rectangle([3, 9, s - 4, s - 3], fill=(150, 98, 54, 255), outline=INK)
    d.polygon([(1, 9), (s - 2, 9), (s - 4, 3), (3, 3)], fill=(200, 60, 60, 255), outline=INK)
    for x in range(4, s - 4, 4):
        d.line([(x, 3), (x - 1, 9)], fill=(255, 230, 200, 255))
    d.rectangle([s // 2 - 2, 13, s // 2 + 2, s - 3], fill=(60, 40, 24, 255))


emblem("emblem_tower.png", 24, tower_emblem)
emblem("emblem_sun.png", 24, sun_emblem)
emblem("emblem_skull.png", 24, skull_emblem)
emblem("emblem_fire.png", 20, fire_emblem)
emblem("emblem_bars.png", 20, bars_emblem)
emblem("emblem_shop.png", 20, shop_emblem)

# laurels (14x26), left; right is mirrored in game
img = Image.new("RGBA", (14, 26), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.arc([4, 0, 26, 25], 120, 240, fill=GOLD_D, width=2)
for i in range(6):
    y = 3 + i * 4
    x = 6 - int(3 * math.sin(i / 5 * math.pi))
    d.ellipse([x - 4, y, x, y + 3], fill=GOLD)
save(img, "laurel.png")
icon("icon_arrow_up.png", 12, lambda d: (d.polygon([(6, 1), (11, 6), (8, 6), (8, 11), (4, 11), (4, 6), (1, 6)], fill=GOLD)))
icon("icon_save.png", 16, lambda d: (d.rectangle([2, 2, 13, 13], fill=(80, 110, 200, 255), outline=INK), d.rectangle([5, 2, 10, 6], fill=(220, 220, 230, 255)), d.rectangle([4, 9, 11, 13], fill=(30, 30, 50, 255))))
icon("icon_rest.png", 16, lambda d: (d.line([(2, 13), (13, 11)], fill=(120, 80, 50, 255), width=2), d.polygon([(4, 12), (12, 12), (9, 2), (6, 6)], fill=(255, 150, 50, 255)), d.polygon([(6, 12), (10, 12), (8, 6)], fill=(255, 230, 140, 255))))
icon("icon_coin.png", 12, lambda d: (d.ellipse([0, 0, 11, 11], fill=(240, 190, 60, 255), outline=(150, 100, 30, 255)), d.line([(5, 3), (5, 8)], fill=(255, 240, 170, 255), width=2)))
icon("icon_gem.png", 12, lambda d: (d.polygon([(6, 0), (11, 4), (6, 11), (1, 4)], fill=(80, 170, 255, 255)), d.polygon([(6, 0), (8, 4), (6, 11), (4, 4)], fill=(170, 220, 255, 255))))

# god badges (20x20): coloured disc + symbol
GODS = {"war": "c0503a", "wind": "4fbf8a", "wisdom": "4a7aff", "earth": "b07a3a", "fate": "d0a030",
        "blood": "a0182c", "chaos": "8a3ae0", "death": "707088", "greed": "c09020", "shadow": "5a4a9a"}


def god_badge(gid, col):
    c = tuple(int(col[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
    img = Image.new("RGBA", (20, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([0, 0, 19, 19], fill=(24, 18, 36, 255), outline=c)
    d.ellipse([2, 2, 17, 17], outline=tuple(min(255, v + 50) for v in c[:3]) + (255,))
    L = (250, 245, 230, 255)
    if gid == "war":
        d.line([(5, 15), (14, 5)], fill=L, width=2); d.line([(5, 11), (9, 15)], fill=c, width=2)
    elif gid == "wind":
        d.polygon([(4, 14), (8, 6), (15, 4), (12, 9), (15, 10), (9, 13)], fill=L)
    elif gid == "wisdom":
        d.rectangle([5, 6, 9, 14], fill=L); d.rectangle([10, 6, 14, 14], fill=L); d.line([(9, 6), (9, 14)], fill=c)
    elif gid == "earth":
        d.polygon([(3, 15), (8, 6), (11, 10), (13, 7), (17, 15)], fill=L)
    elif gid == "fate":
        d.polygon([(10, 3), (12, 8), (17, 9), (13, 12), (14, 17), (10, 14), (6, 17), (7, 12), (3, 9), (8, 8)], fill=L)
    elif gid == "blood":
        d.polygon([(10, 3), (14, 11), (10, 16), (6, 11)], fill=(240, 80, 90, 255)); d.ellipse([6, 9, 14, 16], fill=(240, 80, 90, 255))
    elif gid == "chaos":
        d.arc([4, 4, 15, 15], 0, 300, fill=L, width=2); d.arc([7, 7, 12, 12], 90, 360, fill=L, width=1)
    elif gid == "death":
        d.ellipse([5, 4, 14, 12], fill=L); d.rectangle([7, 11, 12, 15], fill=L)
        d.point((8, 8), fill=INK); d.point((11, 8), fill=INK)
    elif gid == "greed":
        d.ellipse([5, 5, 14, 14], fill=(255, 210, 80, 255), outline=L); d.line([(9, 7), (9, 12)], fill=INK)
    elif gid == "shadow":
        d.ellipse([4, 4, 15, 15], fill=L); d.ellipse([7, 3, 17, 13], fill=(24, 18, 36, 255))
    save(img, f"god_{gid}.png")


for gid, col in GODS.items():
    god_badge(gid, col)
print("modal art ok")
