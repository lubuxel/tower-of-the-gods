#!/usr/bin/env python3
"""Combo animations for every weapon: attack_<weapon>_<n>.png in
art/sprites/player/. Each hit reuses the hero's pose frames of that weapon
(attack_<weapon>.png, idle.png...) moved / held per frame, with effects drawn
on top: sweeping arcs, thrust streaks, impact sparks, ground shockwaves,
charge glows. The longsword keeps the artist's 3-hit strips.
Re-run after editing. Needs Pillow + numpy."""
import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
DIR = os.path.join(ROOT, "art/sprites/player")
CW, CH = 128, 64  # game pixels (all coordinates below)
# the hero strips are stored HI x bigger (see sprite.cfg scale)
_cfg = open(os.path.join(DIR, "sprite.cfg")).read() if os.path.exists(os.path.join(DIR, "sprite.cfg")) else ""
HI = int(_cfg.split("cell_w=")[1].split()[0]) // CW if "cell_w=" in _cfg else 1
PW, PH = CW * HI, CH * HI  # stored cell size
SS = 4 * HI  # supersampling for effects (coordinate -> layer pixel)

PURPLE = [(255, 245, 255), (214, 150, 255), (130, 70, 220)]
GOLD = [(255, 250, 220), (255, 200, 90), (220, 110, 30)]
FIRE = [(255, 250, 210), (255, 170, 60), (210, 70, 20)]
CYAN = [(240, 255, 255), (140, 220, 255), (60, 120, 230)]


def frames_of(name):
    im = Image.open(os.path.join(DIR, name + ".png")).convert("RGBA")
    return [im.crop((i * PW, 0, i * PW + PW, PH)) for i in range(im.width // PW)]


def layer():
    return Image.new("RGBA", (CW * SS, CH * SS), (0, 0, 0, 0))


def down(big):
    """Supersampled effect layer -> cell size, crisp-ish alpha."""
    im = big.resize((PW, PH), Image.LANCZOS)
    a = np.asarray(im).copy()
    a[..., 3] = np.where(a[..., 3] < 40, 0, np.minimum(255, a[..., 3] * 1.15)).astype(np.uint8)
    return Image.fromarray(a, "RGBA")


def arc(big, cx, cy, r, a0, a1, head, tail, width, cols, alpha=1.0):
    """Crescent sweeping from angle a0 to a1 (degrees, 0 = facing, +90 = down).
    `head` 0..1 = how far the leading edge got; `tail` = trail length (0..1)."""
    d = ImageDraw.Draw(big)
    h = a0 + (a1 - a0) * head
    t = a0 + (a1 - a0) * max(0.0, head - tail)
    steps = 28
    for k in range(steps):
        u0, u1 = k / steps, (k + 1) / steps
        g0, g1 = t + (h - t) * u0, t + (h - t) * u1
        wv = width * (0.25 + 0.75 * u1)
        for layer_i, (col, wf) in enumerate(zip(cols[::-1], (1.0, 0.7, 0.38))):
            ro, ri = r + wv * wf / 2, r - wv * wf / 2
            pts = []
            for g in (g0, g1):
                pts.append((cx + ro * math.cos(math.radians(g)), cy + ro * math.sin(math.radians(g))))
            for g in (g1, g0):
                pts.append((cx + ri * math.cos(math.radians(g)), cy + ri * math.sin(math.radians(g))))
            fade = (0.35 + 0.65 * u1) * alpha
            d.polygon([(x * SS, y * SS) for x, y in pts], fill=col + (int(255 * fade),))


def streak(big, x0, x1, y, width, cols, alpha=1.0):
    d = ImageDraw.Draw(big)
    for col, wf in zip(cols[::-1], (1.0, 0.6, 0.3)):
        w = width * wf
        d.polygon([(x0 * SS, y * SS), (x1 * SS - w * SS, (y - w / 2) * SS), (x1 * SS, y * SS),
                   (x1 * SS - w * SS, (y + w / 2) * SS)], fill=col + (int(255 * alpha),))


def spark(big, x, y, r, cols, alpha=1.0, rays=8, rot=0.0):
    d = ImageDraw.Draw(big)
    for col, rf in zip(cols[::-1], (1.0, 0.65, 0.35)):
        pts = []
        for i in range(rays * 2):
            a = math.radians(rot + i * 180 / rays)
            rr = r * rf * (1.0 if i % 2 == 0 else 0.35)
            pts.append(((x + rr * math.cos(a)) * SS, (y + rr * math.sin(a)) * SS))
        d.polygon(pts, fill=col + (int(255 * alpha),))


def glow(big, x, y, r, cols, alpha=1.0):
    d = ImageDraw.Draw(big)
    for col, rf, af in zip(cols[::-1], (1.0, 0.7, 0.4), (0.45, 0.75, 1.0)):
        rr = r * rf
        d.ellipse([(x - rr) * SS, (y - rr) * SS, (x + rr) * SS, (y + rr) * SS], fill=col + (int(255 * alpha * af),))


def shock(big, x, r, cols, alpha=1.0, ground=63):
    """Ground shockwave: flat glowing half-rings + dust bits, both sides of x."""
    d = ImageDraw.Draw(big)
    for col, wf in zip(cols[::-1], (1.0, 0.7, 0.45)):
        rr = r * wf
        d.chord([(x - rr) * SS, (ground - rr * 0.45) * SS, (x + rr) * SS, (ground + rr * 0.45) * SS], 180, 360,
                fill=col + (int(200 * alpha),))
    for i in range(6):
        a = math.radians(200 + i * 28)
        px, py = x + r * 1.1 * math.cos(a), ground - 2 + r * 0.6 * math.sin(a)
        d.ellipse([(px - 1.2) * SS, (py - 1.2) * SS, (px + 1.2) * SS, (py + 1.2) * SS], fill=(200, 170, 130, int(230 * alpha)))


def build(body, plan):
    """plan: list of (body frame index, dx, dy, [effect callables taking `big`])."""
    out = []
    for idx, dx, dy, fx in plan:
        cell = Image.new("RGBA", (PW, PH), (0, 0, 0, 0))
        big = layer()
        behind = [f for f in fx if getattr(f, "behind", False)]
        front = [f for f in fx if not getattr(f, "behind", False)]
        for f in behind:
            f(big)
        if behind:
            cell.alpha_composite(down(big))
            big = layer()
        cell.alpha_composite(body[idx], (dx * HI, dy * HI))
        for f in front:
            f(big)
        cell.alpha_composite(down(big))
        out.append(cell)
    return out


def save(frames, name):
    img = Image.new("RGBA", (PW * len(frames), PH), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        img.alpha_composite(f, (i * PW, 0))
    img.save(os.path.join(DIR, name + ".png"))
    print(name, len(frames), "frames")


def A(*args, **kw):
    return lambda big: arc(big, *args, **kw)


def S(*args, **kw):
    return lambda big: streak(big, *args, **kw)


def K(*args, **kw):
    return lambda big: spark(big, *args, **kw)


def G(*args, **kw):
    return lambda big: glow(big, *args, **kw)


def W(*args, **kw):
    return lambda big: shock(big, *args, **kw)


def sweep(cx, cy, r, a0, a1, width, cols, n=5, tail=0.55):
    """n frames of one arc sweeping, then 2 fading frames."""
    fx = [[A(cx, cy, r, a0, a1, (i + 1) / n, tail, width, cols)] for i in range(n)]
    fx += [[A(cx, cy, r, a0, a1, 1.0, tail * (1 - k * 0.4), width, cols, alpha=0.6 - k * 0.25)] for k in range(2)]
    return fx


# ------------------------------------------------------------------ sword & shield
ss = frames_of("attack_sword_shield")
save(build(ss, [(0, 0, 0, []), (0, -1, 0, [])] +
     [(f, d, 0, e) for f, d, e in zip([0, 0, 0, 0, 0, 0, 0], [1, 2, 3, 3, 2, 1, 0], sweep(70, 46, 15, -80, 85, 7, PURPLE))]),
     "attack_sword_shield_1")
save(build(ss, [(0, 0, 0, []), (0, -2, 0, []), (0, 2, 0, []), (0, 6, 0, [K(88, 50, 6, PURPLE)]),
                (0, 9, 0, [K(91, 50, 9, PURPLE, rot=20), S(70, 84, 50, 4, PURPLE, alpha=0.6)]),
                (0, 9, 0, [K(91, 50, 6, PURPLE, alpha=0.6, rot=40)]), (0, 6, 0, []), (0, 3, 0, []), (0, 0, 0, [])]),
     "attack_sword_shield_2")
save(build(ss, [(0, 0, 1, []), (0, -1, 2, [])] +
     [(0, d, -dd, e) for d, dd, e in zip([0, 1, 2, 3, 3, 2, 1], [0, 1, 2, 3, 2, 1, 0], sweep(70, 50, 20, 100, -100, 8, GOLD))] +
     [(0, 0, 0, [])]), "attack_sword_shield_3")

# ------------------------------------------------------------------ spear
sp = frames_of("attack_spear")
save(build(sp, [(0, 0, 0, []), (0, -2, 0, []), (1, 1, 0, [S(82, 100, 48, 4, CYAN)]), (2, 3, 0, [S(86, 112, 48, 5, CYAN)]),
                (2, 3, 0, [S(96, 114, 48, 4, CYAN, alpha=0.5)]), (1, 1, 0, []), (0, 0, 0, [])]), "attack_spear_1")
save(build(sp, [(0, 0, 0, []), (1, 1, 0, [S(82, 102, 47, 3, CYAN)]), (2, 2, 0, [S(86, 110, 47, 4, CYAN)]), (0, 0, 0, []),
                (1, 2, 0, [S(84, 104, 50, 3, CYAN)]), (2, 4, 0, [S(88, 114, 50, 4, CYAN)]), (2, 3, 0, [S(98, 114, 50, 3, CYAN, alpha=0.5)]),
                (0, 0, 0, [])]), "attack_spear_2")
save(build(sp, [(0, 0, 0, []), (0, -3, 0, [G(70, 48, 3, GOLD, alpha=0.6)]), (0, -4, 0, [G(70, 48, 5, GOLD)]),
                (3, 2, 0, [S(60, 100, 48, 5, GOLD, alpha=0.7)]), (2, 8, 0, [S(70, 118, 48, 6, GOLD), K(116, 48, 7, GOLD)]),
                (2, 12, 0, [S(84, 124, 48, 5, GOLD, alpha=0.8), K(120, 48, 9, GOLD, rot=22)]),
                (2, 12, 0, [K(120, 48, 6, GOLD, alpha=0.5, rot=40)]), (1, 8, 0, []), (0, 4, 0, []), (0, 0, 0, [])]), "attack_spear_3")

# ------------------------------------------------------------------ hammer
hm = frames_of("attack_hammer")
save(build(hm, [(0, 0, 0, []), (0, -2, 0, [])] +
     [(f, 1, 0, e) for f, e in zip([1, 1, 2, 2, 2, 0, 0], sweep(68, 46, 18, -70, 100, 8, PURPLE))]), "attack_hammer_1")
save(build(hm, [(0, 0, 0, []), (0, -1, -1, []), (0, -2, -2, [])] +
     [(f, 1, 0, e) for f, e in zip([1, 1, 1, 2, 2, 0, 0], sweep(64, 44, 21, -160, 80, 9, PURPLE))]), "attack_hammer_2")
save(build(hm, [(0, 0, 0, []), (0, -2, -1, [G(60, 34, 4, FIRE, alpha=0.6)]), (0, -3, -2, [G(60, 32, 6, FIRE)])] +
     [(3, 2, 0, [A(66, 44, 22, -150, 90, (i + 1) / 3, 0.6, 10, FIRE)]) for i in range(3)] +
     [(3, 2, 0, [W(92, 10 + 8 * k, FIRE, alpha=1 - k * 0.22), K(90, 60, 9 - 2 * k, FIRE, alpha=1 - k * 0.25)]) for k in range(4)] +
     [(0, 1, 0, []), (0, 0, 0, [])]), "attack_hammer_3")

# ------------------------------------------------------------------ bow
bw = frames_of("attack_bow")
save(build(bw, [(0, 0, 0, []), (1, 0, 0, []), (1, 0, 0, []), (2, -1, 0, [S(82, 96, 47, 3, CYAN, alpha=0.7)]),
                (2, -1, 0, []), (0, 0, 0, [])]), "attack_bow_1")
save(build(bw, [(1, 0, 0, []), (2, -1, 0, [S(82, 94, 47, 2, CYAN, alpha=0.6)]), (2, 0, 0, []), (0, 0, 0, [])]), "attack_bow_2")
save(build(bw, [(0, 0, 0, []), (1, 0, 0, [G(80, 46, 2, GOLD, alpha=0.5)]), (1, -1, 0, [G(80, 46, 4, GOLD, alpha=0.8)]),
                (1, -1, 0, [G(80, 46, 6, GOLD), K(80, 46, 5, GOLD, alpha=0.6)]), (1, -1, 0, [G(80, 46, 7, GOLD), K(80, 46, 7, GOLD, rot=22)]),
                (2, -3, 0, [S(76, 112, 47, 6, GOLD), K(82, 47, 8, GOLD)]), (2, -2, 0, [S(90, 118, 47, 4, GOLD, alpha=0.5)]),
                (0, 0, 0, [])]), "attack_bow_3")

# ------------------------------------------------------------------ staff
st = frames_of("attack_staff")
save(build(st, [(0, 0, 0, []), (1, 0, 0, [G(84, 47, 3, PURPLE, alpha=0.7)]), (1, 0, 0, [G(84, 47, 4, PURPLE)]),
                (2, 0, 0, []), (2, 0, 0, []), (0, 0, 0, [])]), "attack_staff_1")
save(build(st, [(1, 0, 0, [G(84, 47, 3, PURPLE)]), (2, 0, 0, []), (2, 0, 0, []), (0, 0, 0, [])]), "attack_staff_2")
save(build(st, [(0, 0, 0, []), (1, 0, 0, [G(84, 47, 3, PURPLE, alpha=0.6)]), (1, 0, -1, [G(84, 46, 5, PURPLE)]),
                (1, 0, -1, [G(84, 46, 7, PURPLE), K(84, 46, 6, PURPLE, alpha=0.7)]), (1, 0, -1, [G(84, 46, 8, PURPLE), K(84, 46, 8, PURPLE, rot=22)]),
                (2, -2, 0, [K(90, 47, 12, PURPLE)]), (2, -2, 0, [K(92, 47, 9, PURPLE, alpha=0.6, rot=30)]), (0, 0, 0, [])]), "attack_staff_3")

# ------------------------------------------------------------------ great shield (shield-forward pose of the sword & shield set)
save(build(ss, [(0, 0, 0, []), (0, -2, 0, []), (0, 3, 0, []), (0, 7, 0, [K(88, 48, 7, PURPLE)]),
                (0, 7, 0, [K(88, 48, 5, PURPLE, alpha=0.6, rot=30)]), (0, 3, 0, []), (0, 0, 0, [])]), "attack_great_shield_1")
save(build(ss, [(0, 0, 0, []), (0, -3, 0, []), (0, 4, 0, [S(64, 80, 48, 4, PURPLE, alpha=0.5)]), (0, 9, 0, [K(90, 48, 9, PURPLE)]),
                (0, 9, 0, [K(90, 48, 6, PURPLE, alpha=0.6, rot=30)]), (0, 5, 0, []), (0, 0, 0, [])]), "attack_great_shield_2")
save(build(ss, [(0, 0, 0, []), (0, -3, 0, [G(76, 48, 4, GOLD, alpha=0.5)]), (0, -4, 0, [G(76, 48, 6, GOLD)]),
                (0, 4, 0, [S(56, 82, 48, 6, GOLD, alpha=0.7)]), (0, 12, 0, [S(64, 92, 48, 6, GOLD), K(96, 48, 10, GOLD)]),
                (0, 15, 0, [K(100, 50, 12, GOLD, rot=22), W(100, 12, GOLD)]), (0, 15, 0, [W(100, 18, GOLD, alpha=0.6)]),
                (0, 10, 0, []), (0, 4, 0, []), (0, 0, 0, [])]), "attack_great_shield_3")

# ------------------------------------------------------------------ gauntlet (bare-handed idle pose + fist effects)
idle = frames_of("idle")
run = frames_of("run")
save(build(idle, [(0, 0, 0, []), (0, 2, 0, [G(80, 46, 2, CYAN, alpha=0.7)]), (0, 4, 0, [K(84, 46, 6, CYAN)]),
                  (0, 3, 0, [K(84, 46, 4, CYAN, alpha=0.5, rot=25)]), (0, 0, 0, [])]), "attack_gauntlet_1")
save(build(idle, [(0, 0, 0, []), (0, 2, 1, [G(80, 49, 2, CYAN, alpha=0.7)]), (0, 4, 1, [K(84, 49, 6, CYAN, rot=12)]),
                  (0, 3, 1, [K(84, 49, 4, CYAN, alpha=0.5, rot=35)]), (0, 0, 0, [])]), "attack_gauntlet_2")
save(build(run, [(0, 0, 0, []), (0, -2, 0, []), (1, 3, 0, [A(74, 46, 11, -120, 30, 0.5, 0.5, 5, CYAN)]),
                 (1, 6, 0, [A(74, 46, 11, -120, 30, 1.0, 0.6, 6, CYAN), K(86, 48, 7, CYAN)]),
                 (1, 6, 0, [K(86, 48, 5, CYAN, alpha=0.6, rot=30)]), (0, 3, 0, []), (0, 0, 0, [])]), "attack_gauntlet_3")
save(build(run, [(0, 0, 1, []), (0, -1, 2, [G(76, 54, 3, GOLD, alpha=0.6)]), (0, 0, 2, [G(76, 54, 5, GOLD)]),
                 (1, 4, -2, [A(76, 46, 14, 80, -90, 0.5, 0.6, 7, GOLD)]), (1, 6, -5, [A(76, 46, 14, 80, -90, 1.0, 0.6, 8, GOLD), K(82, 34, 9, GOLD)]),
                 (1, 6, -6, [K(82, 32, 7, GOLD, alpha=0.6, rot=25)]), (1, 4, -3, []), (0, 2, 0, []), (0, 0, 0, [])]), "attack_gauntlet_4")
