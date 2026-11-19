#!/usr/bin/env python3
"""Main menu art, drawn as pixel art from code (re-run to regenerate).
Layers at 320x180 (shown 2x in the 640x360 game): sky, far islands,
tower, clouds, foreground (ruins + hero). Also the title images and the
button frames / icons. Output: ui/main_menu/art/. Needs numpy + Pillow."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "ui/main_menu/art")
os.makedirs(OUT, exist_ok=True)
W, H = 320, 180
rng = np.random.default_rng(7)
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16.0


def lerp(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))


def ramp(pal, t, x, y):
    """Dithered pick from a palette, t in 0..1."""
    t = min(max(t, 0.0), 1.0) * (len(pal) - 1)
    i = int(t)
    if i < len(pal) - 1 and (t - i) > BAYER[y % 4, x % 4]:
        i += 1
    return pal[i]


class Layer:
    def __init__(self, opaque=False):
        self.a = np.zeros((H, W, 4), np.uint8)
        if opaque:
            self.a[..., 3] = 255

    def put(self, x, y, c, alpha=255):
        if 0 <= x < W and 0 <= y < H:
            self.a[y, x, :3] = c
            self.a[y, x, 3] = alpha

    def get_a(self, x, y):
        return self.a[y, x, 3] if 0 <= x < W and 0 <= y < H else 0

    def save(self, name, scale=1):
        img = Image.fromarray(self.a, "RGBA")
        if scale != 1:
            img = img.resize((W * scale, H * scale), Image.NEAREST)
        img.save(os.path.join(OUT, name))
        return img


# ------------------------------------------------------------------ sky
SKY = [lerp((13, 9, 26), (30, 20, 52), i / 5) for i in range(5)] + [lerp((34, 22, 58), (100, 64, 128), i / 7) for i in range(8)]
sky = Layer(True)
for y in range(H):
    for x in range(W):
        t = (y / H) ** 1.25 * 0.95
        # crystal light around the tower top, and a faint band of haze
        d = np.hypot(x - 263, (y - 8) * 1.3)
        t += 0.32 * max(0.0, 1.0 - d / 95.0) ** 2
        t += 0.08 * max(0.0, 1.0 - abs((y - 0.35 * x) - 40) / 50.0)
        sky.put(x, y, ramp(SKY, t, x, y))
for _ in range(110):
    x, y = int(rng.integers(0, W)), int(rng.integers(0, 120))
    b = rng.uniform(0.35, 1.0)
    sky.put(x, y, lerp((70, 60, 110), (235, 228, 255), b))
for (x, y, s) in [(28, 22, 2), (96, 14, 1), (122, 46, 1), (190, 30, 2), (214, 70, 1), (60, 64, 1), (300, 40, 1), (150, 8, 1), (236, 18, 1)]:
    sky.put(x, y, (255, 255, 255))
    for k in range(1, s + 2):
        c = lerp((255, 240, 255), (90, 70, 140), k / (s + 2))
        for dx, dy in ((k, 0), (-k, 0), (0, k), (0, -k)):
            sky.put(x + dx, y + dy, c)
sky.save("sky.png")

# ------------------------------------------------------------------ far islands
FAR = [(34, 26, 54), (44, 34, 68), (56, 44, 82), (70, 56, 98), (86, 70, 114)]
far = Layer()


def island(cx, top, w, depth, tower=None, pal=FAR):
    half = w / 2
    for x in range(int(cx - half), int(cx + half) + 1):
        u = (x - cx) / half
        if abs(u) > 1:
            continue
        surf = top + int(1.5 * u * u)
        bottom = top + int(depth * (1 - abs(u)) ** 0.9 + rng.integers(0, 2))
        for y in range(surf, bottom + 1):
            v = 0.75 - 0.5 * (y - top) / max(depth, 1) - 0.25 * u
            if y == surf:
                v += 0.25
            far.put(x, y, ramp(pal, v, x, y))
    if tower:
        tx, tw, th = tower
        for y in range(top - th, top + 1):
            for x in range(tx - tw // 2, tx + tw // 2 + 1):
                u = (x - tx) / (tw / 2 + 0.01)
                far.put(x, y, ramp(pal, 0.6 - 0.35 * u, x, y))
        for x in range(tx - tw // 2, tx + tw // 2 + 1, 2):
            far.put(x, top - th - 1, pal[2])
        far.put(tx, top - th // 2, (210, 150, 90))


island(76, 106, 30, 26, (74, 8, 18))
island(167, 150, 34, 24, (167, 10, 22))
island(306, 80, 22, 18, (306, 6, 12))
island(204, 96, 16, 14)
island(128, 70, 10, 8)
far.save("far.png")

# ------------------------------------------------------------------ tower
STONE = [(18, 15, 30), (26, 22, 42), (36, 31, 56), (48, 42, 72), (62, 55, 90), (80, 72, 112), (102, 92, 136)]
GLOW = [(150, 90, 60), (230, 150, 70), (255, 206, 110), (255, 238, 180)]
tower = Layer()
CX = 263
TIERS = [(44, 180, 140), (38, 140, 108), (32, 108, 80), (26, 80, 56), (20, 56, 36), (13, 36, 21)]


def cyl(cx, hw, y0, y1, layer, pal, light=0.0, bricks=True):
    for y in range(y1, y0):
        for x in range(cx - hw, cx + hw + 1):
            u = (x - cx) / hw
            v = 0.15 + 0.75 * max(0.0, 1 - ((u + 0.25) / 1.25) ** 2) + light
            if y - y1 < 3:
                v -= 0.18 * (3 - (y - y1)) / 3  # shadow under the ledge
            if bricks and ((y - y1) % 5 == 4 or ((x + (7 if ((y - y1) // 5) % 2 else 0)) % 9 == 0)):
                v -= 0.12
            layer.put(x, y, ramp(pal, v, x, y))


def ledge(cx, hw, y, layer, pal):
    for x in range(cx - hw - 2, cx + hw + 3):
        u = (x - cx) / (hw + 2)
        v = 0.45 + 0.5 * max(0.0, 1 - ((u + 0.25) / 1.25) ** 2)
        layer.put(x, y, ramp(pal, v + 0.12, x, y))
        layer.put(x, y + 1, ramp(pal, v - 0.1, x, y + 1))
        if (x - cx) % 5 in (0, 1):  # merlons
            layer.put(x, y - 1, ramp(pal, v, x, y - 1))
            layer.put(x, y - 2, ramp(pal, v + 0.1, x, y - 2))


def window(x, y, layer, w=3, h=7):
    for dy in range(-1, h + 1):
        for dx in range(-1, w + 1):
            layer.put(x + dx, y + dy, (12, 9, 20))
    for dy in range(h):
        for dx in range(w):
            if dy == 0 and dx not in (w // 2,):
                continue
            c = GLOW[3] if (dx == w // 2 and 1 <= dy <= h - 3) else GLOW[2]
            if dy >= h - 2:
                c = GLOW[1]
            layer.put(x + dx, y + dy, c)
    # warm light spilling on the stone around it
    for dy in range(-3, h + 3):
        for dx in range(-3, w + 3):
            px, py = x + dx, y + dy
            if 0 <= px < W and 0 <= py < H and layer.a[py, px, 3] and tuple(layer.a[py, px, :3]) not in GLOW and tuple(layer.a[py, px, :3]) != (12, 9, 20):
                d = max(abs(dx - w / 2) - w / 2, abs(dy - h / 2) - h / 2, 0)
                k = max(0.0, 0.35 - 0.1 * d)
                if k > 0 and BAYER[py % 4, px % 4] < k * 2:
                    layer.a[py, px, :3] = lerp(tuple(layer.a[py, px, :3]), (120, 80, 70), 0.45)


# side turrets + bridge behind / beside the main body
cyl(222, 6, 180, 118, tower, STONE, -0.1)
ledge(222, 6, 118, tower, STONE)
window(221, 130, tower, 2, 5)
cyl(305, 5, 180, 128, tower, STONE, -0.15)
ledge(305, 5, 128, tower, STONE)
for x in range(290, 320):  # bridge
    for y in range(146, 151):
        tower.put(x, y, ramp(STONE, 0.45 - (y - 146) * 0.06, x, y))
    if (x - 290) % 10 < 7:
        for y in range(151, 156):
            arch = abs(((x - 290) % 10) - 3) ** 2 + (y - 156) ** 2 < 12
            if not arch:
                tower.put(x, y, ramp(STONE, 0.3, x, y))
for hw, y0, y1 in TIERS:
    cyl(CX, hw, y0, y1, tower, STONE)
for hw, y0, y1 in TIERS:
    ledge(CX, hw, y1, tower, STONE)
# windows per tier (positions as fraction of the half width)
for (hw, y0, y1), us in zip(TIERS, [[-0.55, 0.05, 0.6], [-0.45, 0.25], [-0.6, 0.0, 0.55], [-0.3, 0.4], [-0.2, 0.45], [0.0]]):
    for u in us:
        h = 7 if hw > 20 else 5
        window(int(CX + u * hw) - 1, y1 + (y0 - y1) // 2 - h // 2, tower, 3 if hw > 15 else 2, h)
# roof and crystal
for y in range(12, 21):
    k = (y - 12) / 8
    hw = int(2 + 8 * k)
    for x in range(CX - hw, CX + hw + 1):
        tower.put(x, y, ramp(STONE, 0.35 + 0.4 * (1 - abs(x - CX) / (hw + 1)) - 0.2 * ((x - CX) / (hw + 1)), x, y))
CRYS = [(110, 70, 190), (160, 110, 240), (205, 165, 255), (245, 230, 255)]
for y in range(2, 13):
    hw = 3 - abs(y - 7) * 3 // 5
    for x in range(CX - hw, CX + hw + 1):
        c = CRYS[3] if x == CX and 4 <= y <= 9 else CRYS[2] if x < CX else CRYS[1]
        tower.put(x, y, c)
for y in range(0, 3):
    tower.put(CX, y, CRYS[3])
tower.save("tower.png")

# ------------------------------------------------------------------ clouds
CLOUD = [(52, 36, 80), (74, 50, 106), (100, 68, 136), (132, 92, 164), (168, 120, 190), (206, 156, 214), (234, 192, 230)]


def cloud_layer(banks, name, base=0.0):
    lay = Layer()
    mask = np.zeros((H, W), bool)
    best = np.full((H, W), -9.0)
    yy, xx = np.mgrid[0:H, 0:W]
    for (cx, cy, r) in banks:
        inside = (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r
        mask |= inside
        h = np.where(inside, (cy - yy) / r, -9.0)
        best = np.maximum(best, h)
    for y in range(H):
        for x in range(W):
            if not mask[y, x]:
                continue
            v = base + 0.32 + 0.45 * best[y, x]
            if y >= 2 and not mask[y - 2, x]:
                v += 0.25  # rim light
            if y >= 1 and not mask[y - 1, x]:
                v += 0.2
            v -= 0.18 * (y / H)
            lay.put(x, y, ramp(CLOUD, v, x, y))
    lay.save(name)


def puffs(x0, x1, base, thick, rmin, rmax, count, seed):
    """Random puffs along a bank: big ones low, small ones on top."""
    r = np.random.default_rng(seed)
    out = []
    for i in range(count):
        x = x0 + (x1 - x0) * (i + r.uniform(-0.4, 0.4)) / max(count - 1, 1)
        rad = r.uniform(rmin, rmax)
        y = base - r.uniform(0, thick) + rad * 0.5
        out.append((x, y, rad))
    return out


left = puffs(-10, 120, 150, 30, 7, 15, 22, 1) + puffs(-10, 70, 120, 20, 6, 12, 10, 2) + puffs(0, 150, 178, 10, 10, 18, 9, 3)
right = puffs(200, 335, 160, 22, 7, 15, 20, 4) + puffs(140, 230, 178, 8, 8, 14, 7, 5) + puffs(250, 335, 178, 6, 10, 18, 6, 6)
cloud_layer(left, "clouds_left.png")
cloud_layer(right, "clouds_right.png")
cloud_layer(puffs(170, 205, 122, 4, 3, 6, 6, 7) + puffs(112, 140, 92, 3, 3, 5, 5, 8), "clouds_small.png", -0.1)

# ------------------------------------------------------------------ foreground: ruins, banner, cliff, hero
ROCK = [(12, 10, 20), (20, 17, 30), (30, 26, 42), (42, 37, 56), (56, 50, 72), (72, 66, 90)]
front = Layer()
# wall with an arch (light from the right)
for x in range(0, 43):
    top = 58 if x < 30 else 64 + (2 if x % 7 < 3 else 0)
    if x < 20:
        top = 50 + (0 if (x % 6) < 3 else 3)
    for y in range(top, 152):
        in_arch = (8 <= x <= 28) and (y >= 110 or (x - 18) ** 2 + (y - 110) ** 2 <= 100)
        if in_arch:
            continue
        v = 0.25 + 0.35 * (x / 42)
        if (y - top) % 6 == 5 or ((x + (5 if ((y - top) // 6) % 2 else 0)) % 10 == 0):
            v -= 0.15
        d_arch = abs(np.hypot(x - 18, y - 110) - 10.5) if y < 110 else min(abs(x - 7.5), abs(x - 28.5))
        if d_arch < 1.6 and 6 <= x <= 30:
            v += 0.35  # arch stones
        if y - top < 2:
            v += 0.25
        front.put(x, y, ramp(ROCK, v, x, y))
# banner pole + banner
for x in range(40, 60):
    front.put(x, 74, (30, 26, 40))
    front.put(x, 75, (18, 15, 26))
front.put(59, 73, (60, 52, 74))
RED = [(90, 16, 26), (130, 26, 36), (170, 40, 46), (200, 60, 60)]
for y in range(76, 104):
    for x in range(45, 57):
        if y > 97 and abs(x - 50.5) < (y - 97) * 0.9:
            continue  # V notch
        v = 0.55 + 0.3 * np.sin((x - 45) / 2.2) - 0.25 * (y - 76) / 28
        front.put(x, y, ramp(RED, v, x, y))
GOLD = (222, 170, 80)
for (dx, dy) in [(0, -4), (0, -3), (0, -2), (0, -1), (0, 0), (0, 1), (0, 2), (-1, -1), (1, -1), (-2, -1), (2, -1), (-1, 1), (1, 1)]:
    front.put(51 + dx, 88 + dy, GOLD)
# cliff
for x in range(0, 128):
    top = 148 + (0 if x < 100 else (x - 100) // 4) + (1 if x % 13 < 4 else 0)
    for y in range(top, H):
        v = 0.35 + 0.3 * (1 - (y - top) / 30) + 0.1 * (x / 128)
        if (y - top) % 7 == 6 or (x + (y // 7) * 4) % 15 == 0:
            v -= 0.15
        if y == top:
            v += 0.3
        front.put(x, y, ramp(ROCK, v, x, y))
    if x % 5 == 0 and x < 110:  # grass tufts
        for k in range(rng.integers(1, 4)):
            front.put(x + int(rng.integers(-1, 2)), top - 1 - k, (40, 52, 60) if k else (56, 72, 70))
front.save("front_nohero.png")  # background for the other menu screens
HERO = [
    "............HHH.........",
    "..........HHHHHH........",
    ".........HHHHhHHH.......",
    "........HHHHhhHHH.......",
    ".........HHhhhSS........",
    "..........RRRRRRR.......",
    "....rrRRRRRRRRRR........",
    ".rRRRRRRRrRRCCCC........",
    "rRRrrRR..rRCCCCCC.......",
    "rr...rr...CCCCCCCS......",
    "..........CCcCCCCSG.....",
    ".........CCCcCCCC..W....",
    ".........CCCcCCCCC..W...",
    "........CCCccCCCCC...W..",
    "........CCCccCCCCC....W.",
    ".......CCCCccCCCCCC....W",
    ".......CCCcccCCCCCC.....",
    "......CCCCcccCCCCCC.....",
    "..........BB..BB........",
    "..........BB..BB........",
    ".........BBB..BBB.......",
]
HC = {"H": (232, 232, 244), "h": (168, 168, 196), "S": (226, 186, 158), "R": (198, 48, 48), "r": (134, 26, 34),
      "C": (50, 46, 72), "c": (32, 30, 48), "B": (24, 20, 32), "W": (214, 218, 236), "G": (214, 170, 80)}
hx, hy = 62, 148 - len(HERO)
for y, row in enumerate(HERO):
    for x, ch in enumerate(row):
        if ch in HC:
            front.put(hx + x, hy + y, HC[ch])
# dark outline around the hero
for y in range(len(HERO)):
    for x in range(len(HERO[0])):
        if HERO[y][x] == ".":
            near = any(0 <= y + dy < len(HERO) and 0 <= x + dx < len(HERO[0]) and HERO[y + dy][x + dx] != "."
                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if near and front.get_a(hx + x, hy + y) == 0:
                front.put(hx + x, hy + y, (10, 8, 16))
front.save("front.png")

# ------------------------------------------------------------------ preview (all layers)
prev = Image.open(os.path.join(OUT, "sky.png")).convert("RGBA")
for n in ["far.png", "tower.png", "clouds_small.png", "clouds_right.png", "clouds_left.png", "front.png"]:
    prev.alpha_composite(Image.open(os.path.join(OUT, n)))
prev.resize((W * 4, H * 4), Image.NEAREST).save(os.path.join(ROOT, "build/menu_art_preview.png"))
print("layers ok")


# ------------------------------------------------------------------ title
TITLE_FONT = "/usr/share/fonts/truetype/noto/NotoSerifDisplay-Bold.ttf"


def title_image(text, size, name):
    S = 2  # draw at 2x, then downscale for smooth edges
    cw, ch = 680 * S, 196 * S
    img = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    font = ImageFont.truetype(TITLE_FONT, size * S)
    tmp = ImageDraw.Draw(img)
    bb = tmp.textbbox((0, 0), text, font=font)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    tx, ty = (cw - tw) // 2 - bb[0], int(ch * 0.66) - th // 2 - bb[1]
    mask = Image.new("L", (cw, ch), 0)
    ImageDraw.Draw(mask).text((tx, ty), text, font=font, fill=255)
    top, bottom = ty + bb[1], ty + bb[3]
    left, right = tx + bb[0], tx + bb[2]
    cx = cw // 2
    mid = (top + bottom) // 2

    # ornaments (drawn on their own layer, gold)
    orn = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    od = ImageDraw.Draw(orn)
    gold, gold_d = (240, 190, 100, 255), (150, 95, 40, 255)
    for side in (-1, 1):
        x_in = (left - 14 * S) if side < 0 else (right + 14 * S)
        x_out = x_in + side * 92 * S
        y = mid + 6 * S
        od.line([(x_in, y), (x_out, y)], fill=gold, width=3 * S)
        od.line([(x_in - side * 4 * S, y + 7 * S), (x_out + side * 30 * S, y + 7 * S)], fill=gold_d, width=2 * S)
        d = 8 * S
        ex = x_out
        od.polygon([(ex, y - d), (ex + side * d, y), (ex, y + d), (ex - side * d, y)], fill=gold)
        # small diamond near the text
        sx = x_in + side * 10 * S
        od.polygon([(sx, y - 5 * S), (sx + 5 * S, y), (sx, y + 5 * S), (sx - 5 * S, y)], fill=(255, 226, 160, 255))
    # crest above the title: a peak with a star
    apex = (cx, top - 52 * S)
    for w_, col, wd in ((70, gold, 4), (52, gold_d, 3)):
        od.line([(cx - w_ * S, top - 4 * S), apex, (cx + w_ * S, top - 4 * S)], fill=col, width=wd * S)
    od.ellipse([cx - 82 * S, top - 92 * S, cx + 82 * S, top + 72 * S], outline=(200, 150, 90, 70), width=2 * S)
    od.line([(cx, top - 70 * S), (cx, top + 4 * S)], fill=(240, 200, 120, 120), width=2 * S)

    def star(img_, x, y, r, col):
        d_ = ImageDraw.Draw(img_)
        d_.polygon([(x, y - r), (x + r * 0.18, y - r * 0.18), (x + r, y), (x + r * 0.18, y + r * 0.18),
                    (x, y + r), (x - r * 0.18, y + r * 0.18), (x - r, y), (x - r * 0.18, y - r * 0.18)], fill=col)

    star(orn, apex[0], apex[1] + 4 * S, 22 * S, (255, 240, 200, 255))
    star(orn, cx, top - 22 * S, 9 * S, (255, 220, 150, 255))

    # glow + outlines + gradient fill
    orn_soft = orn.split()[3].point(lambda v: v // 4)
    shape = Image.composite(Image.new("L", (cw, ch), 255), orn_soft, mask)
    glow_m = shape.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(12 * S))
    glow = Image.new("RGBA", (cw, ch), (255, 150, 60, 0))
    glow.putalpha(glow_m.point(lambda v: int(v * 0.75)))
    out_m = mask.filter(ImageFilter.MaxFilter(4 * S + 1))
    out_m2 = mask.filter(ImageFilter.MaxFilter(2 * S + 1))
    res = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    res.alpha_composite(glow)
    res.alpha_composite(orn)
    res.paste((38, 16, 22, 255), (0, 0), out_m)
    res.paste((120, 64, 26, 255), (0, 0), out_m2)
    grad = Image.new("RGBA", (cw, ch))
    gp = grad.load()
    stops = [(0.0, (255, 246, 214)), (0.45, (248, 206, 120)), (0.55, (226, 156, 64)), (1.0, (150, 88, 34))]
    for y in range(ch):
        t = min(max((y - top) / max(bottom - top, 1), 0), 1)
        for i in range(len(stops) - 1):
            if stops[i][0] <= t <= stops[i + 1][0]:
                k = (t - stops[i][0]) / (stops[i + 1][0] - stops[i][0])
                c = lerp(stops[i][1], stops[i + 1][1], k)
                break
        for x in range(left - 4, right + 4):
            if 0 <= x < cw:
                gp[x, y] = c + (255,)
    res.paste(grad, (0, 0), mask)
    hi = Image.composite(mask, Image.new("L", (cw, ch), 0), ImageChops_sub(mask, 3 * S))
    res.paste((255, 252, 232, 255), (0, 0), hi)
    res = res.resize((cw // S, ch // S), Image.LANCZOS)
    res.save(os.path.join(OUT, name))


def ImageChops_sub(mask, shift):
    """Pixels of the mask whose pixel `shift` above is empty (top highlight)."""
    from PIL import ImageChops
    moved = ImageChops.offset(mask, 0, shift)
    return ImageChops.subtract(mask, moved).point(lambda v: 255 if v > 128 else 0)


title_image("Tháp Thần", 92, "title_vi.png")
title_image("Tower of the Gods", 62, "title_en.png")

# ------------------------------------------------------------------ buttons + icons (1:1 game pixels)
BW, BH, PAD = 170, 30, 7


def frame(name, focused):
    img = Image.new("RGBA", (BW + PAD * 2, BH + PAD * 2), (0, 0, 0, 0))
    p = PAD
    tip = 12
    poly = [(p, p + BH // 2), (p + tip, p), (p + BW - tip, p), (p + BW, p + BH // 2), (p + BW - tip, p + BH), (p + tip, p + BH)]
    if focused:
        g = Image.new("L", img.size, 0)
        ImageDraw.Draw(g).polygon(poly, fill=255)
        g = g.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(3.5))
        glow = Image.new("RGBA", img.size, (255, 170, 70, 0))
        glow.putalpha(g.point(lambda v: int(v * 0.8)))
        img.alpha_composite(glow)
    d = ImageDraw.Draw(img)
    d.polygon(poly, fill=(26, 20, 40, 240), outline=(10, 8, 18, 255))
    inner = [(p + 2, p + BH // 2), (p + tip + 1, p + 2), (p + BW - tip - 1, p + 2), (p + BW - 2, p + BH // 2), (p + BW - tip - 1, p + BH - 2), (p + tip + 1, p + BH - 2)]
    border = (255, 208, 120, 255) if focused else (96, 84, 128, 255)
    d.line(inner + [inner[0]], fill=border, width=2)
    inner2 = [(x + (3 if x < p + BW / 2 else -3), y) for (x, y) in [(p + 5, p + BH // 2), (p + tip + 3, p + 5), (p + BW - tip - 3, p + 5), (p + BW - 5, p + BH // 2), (p + BW - tip - 3, p + BH - 5), (p + tip + 3, p + BH - 5)]]
    d.line(inner2 + [inner2[0]], fill=(200, 150, 80, 140) if focused else (60, 52, 86, 200), width=1)
    if focused:
        for x in (p + 9, p + BW - 9):
            d.polygon([(x, p + BH // 2 - 3), (x + 3, p + BH // 2), (x, p + BH // 2 + 3), (x - 3, p + BH // 2)], fill=(255, 226, 150, 255))
    img.save(os.path.join(OUT, name))


frame("button.png", False)
frame("button_focus.png", True)


def icon(name, draw_fn, col):
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(img), col)
    img.save(os.path.join(OUT, name))


GOLDI, LIGHT = (255, 196, 64, 255), (206, 200, 226, 255)
icon("icon_play.png", lambda d, c: d.polygon([(4, 2), (13, 8), (4, 14)], fill=c), GOLDI)
icon("icon_continue.png", lambda d, c: [d.rectangle([2 + i * 4, 12 - h, 4 + i * 4, 13], fill=c) for i, h in enumerate((5, 9, 6))], LIGHT)


def gear(d, c):
    import math
    for k in range(8):
        a = k * math.pi / 4
        x, y = 8 + 6 * math.cos(a), 8 + 6 * math.sin(a)
        d.rectangle([x - 1.2, y - 1.2, x + 1.2, y + 1.2], fill=c)
    d.ellipse([3, 3, 13, 13], fill=c)
    d.ellipse([6, 6, 10, 10], fill=(0, 0, 0, 0))


icon("icon_settings.png", gear, LIGHT)


def door(d, c):
    d.rectangle([2, 1, 9, 14], outline=c, width=2)
    d.rectangle([5, 7, 13, 8], fill=c)
    d.polygon([(11, 4), (15, 8), (11, 11)], fill=c)


icon("icon_quit.png", door, LIGHT)


def swords(d, c):
    d.line([(2, 14), (13, 3)], fill=c, width=2)
    d.line([(14, 14), (3, 3)], fill=c, width=2)
    d.line([(3, 10), (6, 13)], fill=c, width=1)
    d.line([(13, 10), (10, 13)], fill=c, width=1)


icon("icon_training.png", swords, LIGHT)
icon("icon_back.png", lambda d, c: d.polygon([(11, 2), (3, 8), (11, 14)], fill=c), LIGHT)
print("title + buttons ok")
