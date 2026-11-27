#!/usr/bin/env python3
"""Cuts the figures out of an overview art sheet (art/source/art_sheet_v1.webp)
and writes game-ready sprite strips / effects / props into art/:
  1. crop each region, 2. remove the panel background (tolerant flood fill
  from the border), 3. split frames at empty columns, 4. scale to the
  in-game size, 5. place every frame in a fixed cell with the feet at the
  bottom centre, 6. save the strip (+ sprite.cfg for non-square cells).
Re-run after changing the sheet or the tables below. Needs numpy + Pillow."""
import os
from collections import deque
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "art/source/art_sheet_v1.webp")
ART = os.path.join(ROOT, "art")
PREVIEW = os.path.join(ROOT, "build/extract")
os.makedirs(PREVIEW, exist_ok=True)
SHEET = np.asarray(Image.open(SRC).convert("RGB")).astype(int)
# Every strip is written HI x bigger than it is drawn in game; sprite.cfg
# says scale=1/HI + filter=linear, so the art is drawn at the window's real
# resolution (sharp) instead of being blown up from tiny pixels (blurry).
# Sizes in the tables below stay in game pixels; px() converts.
HI = 2


def px(v):
    return tuple(int(x * HI) for x in v)


def cutout(box, t_step=16, t_bg=62, img=None, hole=None):
    """RGBA crop with the dark panel background made transparent.
    `hole`: a box (sheet coords) to blank first (e.g. a skill icon)."""
    x0, y0, x1, y1 = box
    a = (SHEET if img is None else img)[y0:y1, x0:x1].copy()
    if hole:
        hx0, hy0, hx1, hy1 = hole
        ref0 = np.median(a[[0, -1]].reshape(-1, 3), axis=0)
        a[max(hy0 - y0, 0):max(hy1 - y0, 0), max(hx0 - x0, 0):max(hx1 - x0, 0)] = ref0
    h, w, _ = a.shape
    bg = np.zeros((h, w), bool)
    border = [(0, x) for x in range(w)] + [(h - 1, x) for x in range(w)] + [(y, 0) for y in range(h)] + [(y, w - 1) for y in range(h)]
    ref = np.median(np.array([a[y, x] for y, x in border]), axis=0)
    q = deque()
    for y, x in border:
        if np.abs(a[y, x] - ref).sum() < t_bg * 1.5:
            bg[y, x] = True
            q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not bg[ny, nx]:
                c = a[ny, nx]
                if np.abs(c - a[y, x]).sum() < t_step and np.abs(c - ref).sum() < t_bg:
                    bg[ny, nx] = True
                    q.append((ny, nx))
    fg = ~bg
    # drop tiny specks (< 6 px components)
    seen = np.zeros_like(fg)
    for y in range(h):
        for x in range(w):
            if fg[y, x] and not seen[y, x]:
                comp, q2 = [], deque([(y, x)])
                seen[y, x] = True
                while q2:
                    cy, cx = q2.popleft()
                    comp.append((cy, cx))
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                        ny, nx = cy + dy, cx + dx
                        if 0 <= ny < h and 0 <= nx < w and fg[ny, nx] and not seen[ny, nx]:
                            seen[ny, nx] = True
                            q2.append((ny, nx))
                if len(comp) < 6:
                    for cy, cx in comp:
                        fg[cy, cx] = False
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = a
    out[..., 3] = np.where(fg, 255, 0)
    return out


def split(rgba, min_gap=3, min_w=6):
    """Frames = runs of non-empty columns separated by >= min_gap empty ones."""
    cols = rgba[..., 3].sum(axis=0) > 0
    runs, start, gap = [], None, 0
    for x, c in enumerate(cols):
        if c:
            if start is None:
                start = x
            gap = 0
            end = x
        elif start is not None:
            gap += 1
            if gap >= min_gap:
                runs.append((start, end + 1))
                start = None
    if start is not None:
        runs.append((start, end + 1))
    return [rgba[:, a:b] for a, b in runs if b - a >= min_w]


def split_components(rgba, min_px=40):
    """Frames = big connected shapes (for figures that overlap in x)."""
    alpha = rgba[..., 3] > 0
    h, w = alpha.shape
    seen = np.zeros_like(alpha)
    comps = []
    for y in range(h):
        for x in range(w):
            if alpha[y, x] and not seen[y, x]:
                pts, q = [], deque([(y, x)])
                seen[y, x] = True
                while q:
                    cy, cx = q.popleft()
                    pts.append((cy, cx))
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            ny, nx = cy + dy, cx + dx
                            if 0 <= ny < h and 0 <= nx < w and alpha[ny, nx] and not seen[ny, nx]:
                                seen[ny, nx] = True
                                q.append((ny, nx))
                comps.append(pts)
    big = [c for c in comps if len(c) >= min_px]
    out = []
    for c in sorted(big, key=lambda c: min(p[1] for p in c)):
        m = np.zeros_like(rgba)
        for y, x in c:
            m[y, x] = rgba[y, x]
        # small pieces near this shape (hair tips, scarf) go with it
        ys = [p[0] for p in c]; xs = [p[1] for p in c]
        y0, y1, x0, x1 = min(ys) - 2, max(ys) + 2, min(xs) - 2, max(xs) + 2
        for sc in comps:
            if len(sc) < min_px and all(y0 <= y <= y1 and x0 <= x <= x1 for y, x in sc):
                for y, x in sc:
                    m[y, x] = rgba[y, x]
        out.append(m)
    return out


def split_n(rgba, n):
    """Exactly n frames: cut at the emptiest column near each 1/n mark
    (for figures that touch each other in the sheet)."""
    cols = rgba[..., 3].sum(axis=0).astype(float)
    xs = np.nonzero(cols)[0]
    x0, x1 = xs.min(), xs.max() + 1
    w = x1 - x0
    cuts = [x0]
    for k in range(1, n):
        mid = x0 + w * k // n
        lo, hi = mid - w // (2 * n), mid + w // (2 * n)
        window = cols[lo:hi]
        cuts.append(lo + int(np.argmin(window)))
    cuts.append(x1)
    return [rgba[:, cuts[i]:cuts[i + 1]] for i in range(n)]


def trim(rgba):
    ys, xs = np.nonzero(rgba[..., 3])
    if len(xs) == 0:
        return rgba
    return rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def scale(rgba, k, hi=True):
    k = k * HI if hi else k
    img = Image.fromarray(rgba, "RGBA")
    w, h = max(1, round(img.width * k)), max(1, round(img.height * k))
    small = img.resize((w, h), Image.LANCZOS)
    a = np.asarray(small).copy()
    a[..., 3] = np.where(a[..., 3] > 110, 255, 0)  # hard pixel edges
    return a


def feet_x(rgba):
    """Horizontal anchor: middle of the lowest opaque rows (the feet)."""
    alpha = rgba[..., 3] > 0
    rows = np.nonzero(alpha.any(axis=1))[0]
    if len(rows) == 0:
        return rgba.shape[1] // 2
    bottom = rows.max()
    xs = np.nonzero(alpha[max(0, bottom - 5):bottom + 1].any(axis=0))[0]
    return int((xs.min() + xs.max()) / 2)


def strip(frames, cell, anchor="feet"):
    cw, ch = cell
    out = Image.new("RGBA", (cw * len(frames), ch), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        img = Image.fromarray(f, "RGBA")
        if anchor == "feet":
            x = i * cw + cw // 2 - feet_x(f)
            y = ch - img.height
        else:  # centre
            x = i * cw + (cw - img.width) // 2
            y = (ch - img.height) // 2
        out.alpha_composite(img, (max(i * cw, x), max(0, y)))
    return out


def save(img, path, cell=None, origin=None, draw_scale=None):
    """cell / origin in the image's own pixels; draw_scale = in-game size
    of one image pixel (default 1/HI)."""
    full = os.path.join(ART, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    img.save(full)
    cell = cell or (img.height, img.height)
    ds = 1.0 / HI if draw_scale is None else draw_scale
    cfg = os.path.join(os.path.dirname(full), "sprite.cfg")
    ox, oy = origin or (cell[0] // 2, cell[1])
    text = f"[sheet]\ncell_w={cell[0]}\ncell_h={cell[1]}\norigin_x={ox}\norigin_y={oy}\n"
    if ds != 1.0:
        text += f"scale={ds:.4f}\nfilter=\"linear\"\n"
    open(cfg, "w").write(text)
    return full


def frames_of(box, k, pick=None, min_gap=3, components=False, count=0):
    if count:
        parts = split_n(cutout(box), count)
    else:
        parts = split_components(cutout(box)) if components else split(cutout(box), min_gap)
    fr = [scale(trim(f), k) for f in parts]
    return [fr[i] for i in pick] if pick is not None else fr


# ----------------------------------------------------------------------------- tables
# player: section 1 (figures ~46 px tall in the sheet -> ~32 px in game)
PK = 0.7
PLAYER_CELL = (128, 64)
PLAYER = {
    "idle": (33, 140, 132, 190), "run": (148, 140, 260, 190), "jump": (275, 126, 348, 186),
    "fall": (360, 122, 418, 189), "crouch": (23, 246, 115, 281), "dash": (125, 228, 237, 281),
    "parry": (245, 226, 334, 282), "block": (343, 226, 406, 282), "hurt": (25, 318, 110, 372),
    "stunned": (118, 316, 222, 372), "dead": (233, 342, 322, 374), "cast": (328, 320, 420, 375),
}
# weapon rows (attack strips); the first figure of each row is the ready pose
WEAPON_ROWS = {"longsword": (140, 450, 422, 489), "sword_shield": (140, 494, 422, 531), "spear": (140, 537, 422, 569),
               "hammer": (140, 577, 422, 613), "bow": (135, 621, 342, 659), "staff": (135, 667, 345, 703)}
# enemies: (box, scale, cell, origin, split gap)
ROSTER = {
    "goblin_warrior": ((440, 470, 495, 513), 0.66, (64, 48)),
    "goblin_archer": ((500, 470, 550, 513), 0.66, (64, 48)),
    "goblin_mage": ((548, 456, 598, 513), 0.62, (64, 48)),
    "lizard_hatchling": ((606, 476, 660, 513), 0.55, (48, 32)),
    "ogre": ((655, 434, 760, 513), 0.62, (128, 96)),
    "lizard_king": ((765, 428, 932, 513), 0.62, (192, 96)),
}
BOSS_ROWS = {  # boss sequence rows (figures smaller in the sheet)
    "ogre_club": (950, 146, 1325, 226), "ogre_slam": (950, 268, 1325, 331),
    "liz_lunge": (948, 378, 1325, 432), "liz_spit": (948, 475, 1210, 531),
}
PROJ = {  # name: (box, target width)
    "arrow": ((448, 618, 502, 645), 16), "poison_arrow": ((521, 616, 579, 646), 18),
    "magic_bolt": ((595, 616, 652, 646), 18), "goblin_arrow": ((665, 618, 722, 645), 16),
    "arcane_orb": ((741, 612, 782, 648), 14), "acid_glob": ((801, 614, 859, 648), 18),
    "shockwave": ((868, 615, 939, 652), 26),
}
EFFECTS = {  # skill id: (panel inner box, target width, kind)
    "agi_haste": ((446, 170, 553, 234), 44, "effect"), "earth_quake": ((689, 170, 801, 234), 112, "effect"),
    "int_frost": ((814, 170, 926, 234), 112, "effect"), "death_reaper": ((568, 278, 676, 344), 70, "effect"),
    "war_judgment": ((689, 278, 801, 344), 104, "effect"), "chaos_rift": ((814, 278, 926, 344), 96, "effect"),
    "agi_knives": ((612, 179, 660, 192), 18, "fly"),
}
PROPS = {  # name: (box, target height)
    "campfire": ((970, 615, 1036, 682), 30), "chest": ((1050, 638, 1112, 681), 20),
    "exit_portal": ((1117, 601, 1190, 682), 48), "spikes": ((1214, 645, 1300, 679), 10),
}


def run():
    previews = []
    # player poses
    TOUCHING = {"run": 3, "dash": 2, "hurt": 2, "stunned": 3, "dead": 2}  # figures that touch
    for anim, box in PLAYER.items():
        fr = frames_of(box, PK, components=anim in ("jump", "fall"), count=TOUCHING.get(anim, 0))
        s = strip(fr, px(PLAYER_CELL))
        save(s, f"sprites/player/{anim}.png", px(PLAYER_CELL), px((64, 64)))
        previews.append((f"player/{anim} ({len(fr)})", s))
    # weapon attacks: all frames of the row = one strip used for every combo hit
    for wname, box in WEAPON_ROWS.items():
        fr = frames_of(box, PK)
        s = strip(fr, px(PLAYER_CELL))
        save(s, f"sprites/player/attack_{wname}.png", px(PLAYER_CELL), px((64, 64)))
        previews.append((f"attack_{wname} ({len(fr)})", s))
        if wname == "longsword":
            save(s, "sprites/player/attack.png", px(PLAYER_CELL), px((64, 64)))  # generic fallback
        if wname == "sword_shield":
            pass
    # the block pose with a shield also for the great shield
    # enemies from the roster (single pose = idle)
    for eid, (box, k, cell) in ROSTER.items():
        fr = frames_of(box, k, min_gap=6)
        f = max(fr, key=lambda a: a.shape[0] * a.shape[1])
        cell = px(cell)
        s = strip([f], cell)
        save(s, f"sprites/{eid}/idle.png", cell, (cell[0] // 2, cell[1]))
        previews.append((f"{eid}/idle", s))
    # Ogre sequences (scale so the ogre is ~46 px tall)
    # frames given one by one (effects join them together in the sheet)
    club = [scale(trim(cutout(b)), 0.95) for b in [(955, 146, 1027, 226), (1050, 146, 1107, 226), (1120, 146, 1242, 226), (1248, 146, 1317, 226)]]
    slam = [scale(trim(cutout(b)), 0.95) for b in [(958, 268, 1035, 331), (1050, 262, 1102, 331), (1115, 270, 1235, 331), (1238, 268, 1310, 331)]]
    cell = px((128, 96))
    if len(club) >= 4:
        save(strip([club[0]], cell), "sprites/ogre/walk.png", cell)
        save(strip([club[1]], cell), "sprites/ogre/club_swing_windup.png", cell)
        save(strip([club[2]], cell), "sprites/ogre/club_swing.png", cell)
        save(strip([club[3]], cell), "sprites/ogre/club_swing_recovery.png", cell)
        save(strip([club[1]], cell), "sprites/ogre/attack_windup.png", cell)
        save(strip([club[2]], cell), "sprites/ogre/attack.png", cell)
        previews.append(("ogre club_swing", strip(club, cell)))
    if len(slam) >= 3:
        save(strip([slam[1]], cell), "sprites/ogre/ground_slam_windup.png", cell)
        save(strip([slam[2]], cell), "sprites/ogre/ground_slam.png", cell)
        for other in ("leap_slam", "rage_slam"):
            save(strip([slam[1]], cell), f"sprites/ogre/{other}_windup.png", cell)
            save(strip([slam[2]], cell), f"sprites/ogre/{other}.png", cell)
        previews.append(("ogre ground_slam", strip(slam, cell)))
    # Lizard King sequences
    lunge = frames_of(BOSS_ROWS["liz_lunge"], 0.95, min_gap=6)
    spit = frames_of(BOSS_ROWS["liz_spit"], 0.95, min_gap=6)
    cell = px((192, 96))
    if lunge:
        save(strip([lunge[0]], cell), "sprites/lizard_king/venom_lunge_windup.png", cell)
        save(strip(lunge[1:] or lunge, cell), "sprites/lizard_king/venom_lunge.png", cell)
        save(strip([lunge[0]], cell), "sprites/lizard_king/walk.png", cell)
        save(strip([lunge[0]], cell), "sprites/lizard_king/attack_windup.png", cell)
        save(strip([lunge[-1]], cell), "sprites/lizard_king/attack.png", cell)
        previews.append(("lizard venom_lunge", strip(lunge, cell)))
    if spit:
        save(strip([spit[0]], cell), "sprites/lizard_king/acid_spit_windup.png", cell)
        save(strip([spit[-1]], cell), "sprites/lizard_king/acid_spit.png", cell)
        for other in ("acid_volley", "venom_rain", "venom_storm"):
            save(strip([spit[0]], cell), f"sprites/lizard_king/{other}_windup.png", cell)
            save(strip([spit[-1]], cell), f"sprites/lizard_king/{other}.png", cell)
        previews.append(("lizard acid_spit", strip(spit, cell)))
    # projectiles (single frame, centred, facing right)
    for name, (box, width) in PROJ.items():
        f = trim(cutout(box))
        f = scale(f, width / f.shape[1])
        side = max(f.shape[0], f.shape[1])
        s = strip([f], (side, side), anchor="centre")
        save(s, f"sprites/projectiles/{name}/fly.png")
        previews.append((f"proj {name}", s))
    # skill effects
    for sid, (box, width, kind) in EFFECTS.items():
        f = trim(cutout(box, t_step=18, t_bg=70))
        f = scale(f, width / f.shape[1])
        side = max(f.shape[0], f.shape[1])
        s = strip([f], (side, side), anchor="centre")
        save(s, f"sprites/skills/{sid}/{kind}.png")
        previews.append((f"skill {sid}", s))
    # props
    for name, (box, height) in PROPS.items():
        f = trim(cutout(box))
        f = scale(f, height / f.shape[0], hi=False)  # props: plain textures, drawn 1:1
        out = os.path.join(ART, "sprites/objects")
        os.makedirs(out, exist_ok=True)
        Image.fromarray(f, "RGBA").save(os.path.join(out, name + ".png"))
        previews.append((f"prop {name}", Image.fromarray(f, "RGBA")))
    # preview sheet (x3) on a green background to check the cut-outs
    W = 1400
    y = 0
    rows = []
    for label, img in previews:
        big = img.resize((img.width * 3, img.height * 3), Image.NEAREST)
        if big.width > W - 10:
            big = big.resize((W - 10, int(big.height * (W - 10) / big.width)), Image.NEAREST)
        rows.append((label, big))
        y += big.height + 18
    sheet = Image.new("RGBA", (W, y + 10), (40, 120, 60, 255))
    from PIL import ImageDraw
    d = ImageDraw.Draw(sheet)
    y = 4
    for label, big in rows:
        d.text((4, y), label, fill=(255, 255, 255, 255))
        sheet.alpha_composite(big, (4, y + 14))
        y += big.height + 18
    sheet.save(os.path.join(PREVIEW, "preview.png"))
    print("extracted", len(previews), "items")


# ----------------------------------------------------------------------------- skills sheet
# art/source/skills_sheet.png: 22 cells, each with an icon (top left) and an
# effect. Mapped onto the game's skills by meaning.
SKILLS_SRC = os.path.join(ROOT, "art/source/skills_sheet.png")
# their name: (icon box, effect box, [game skill ids], kind, size)
#   kind: effect_ground (area, bottom on the ground), effect_body (aura /
#   dash, centred on the body), fly (one projectile; biggest piece used)
SKILL_CELLS = {
    "agi_haste": ((101, 51, 125, 75), (103, 60, 198, 100), ["agi_haste"], "effect_body", 52),
    "dash_strike": ((211, 51, 236, 75), (213, 60, 308, 100), ["agi_slash"], "effect_body", 70),
    "shadow_step": ((323, 51, 347, 75), (323, 60, 411, 100), ["shadow_step"], "effect_body", 56),
    "multi_arrow": ((211, 138, 238, 163), (213, 145, 308, 185), ["wind_blades"], "fly", 20),
    "magic_bolt": ((321, 138, 348, 163), (323, 145, 411, 185), ["int_bolt"], "fly", 22),
    "knife_throw": ((424, 138, 451, 163), (425, 145, 516, 185), ["agi_knives"], "fly", 18),
    "earth_quake": ((101, 222, 125, 247), (100, 225, 178, 276), ["earth_quake"], "effect_ground", 112),
    "war_judgment": ((190, 222, 214, 247), (190, 225, 268, 276), ["war_judgment"], "effect_ground", 104),
    "frost_ring": ((277, 222, 304, 247), (278, 225, 356, 276), ["int_frost"], "effect_ground", 112),
    "flame_wave": ((362, 222, 389, 247), (363, 225, 441, 276), ["blood_rite"], "effect_ground", 92),
    "shockwave": ((448, 222, 476, 247), (450, 225, 516, 276), ["str_slam"], "effect_ground", 80),
    "chaos_rift": ((211, 312, 238, 336), (213, 315, 313, 351), ["chaos_rift"], "effect_ground", 96),
    "warrior_rage": ((102, 386, 130, 411), (100, 387, 201, 428), ["war_cry", "str_roar"], "effect_body", 56),
    "stone_skin": ((212, 386, 240, 411), (213, 387, 313, 428), ["earth_skin", "str_iron"], "effect_body", 48),
    "regen": ((322, 386, 350, 411), (323, 387, 413, 428), ["int_heal"], "effect_body", 52),
    "death_reaper": ((102, 462, 132, 486), (398, 462, 516, 508), ["death_reaper"], "effect_body", 80),
}


def run_skills():
    if not os.path.exists(SKILLS_SRC):
        return
    img = np.asarray(Image.open(SKILLS_SRC).convert("RGB")).astype(int)
    previews = []
    for name, (ibox, ebox, ids, kind, size) in SKILL_CELLS.items():
        # icon: the framed square, 20x20
        icon = Image.fromarray(img[ibox[1]:ibox[3], ibox[0]:ibox[2]].astype(np.uint8), "RGB").resize((20, 20), Image.LANCZOS)
        # effect: background removed, icon blanked
        cut = cutout(ebox, t_step=26, t_bg=100, img=img)
        # blank the icon square (it sits inside the effect box)
        hx0, hy0 = ibox[0] - 3 - ebox[0], ibox[1] - 3 - ebox[1]
        hx1, hy1 = ibox[2] + 3 - ebox[0], ibox[3] + 3 - ebox[1]
        cut[max(hy0, 0):max(hy1, 0), max(hx0, 0):max(hx1, 0), 3] = 0
        # leftover panel shadows: very dark pixels are not part of the effect
        dark = cut[..., :3].max(axis=2) < (80 if name == "flame_wave" else 52)
        cut[dark, 3] = 0
        if kind == "fly":
            parts = split_components(cut, min_px=20)
            cut = max(parts, key=lambda a: (a[..., 3] > 0).sum()) if parts else cut
        f = trim(cut)
        f = scale(f, size / f.shape[1])
        cell = (f.shape[1], f.shape[0])  # exact size, so ground effects touch the ground
        strip_img = strip([f], cell, anchor="centre")
        for sid in ids:
            os.makedirs(os.path.join(ART, "icons/skills"), exist_ok=True)
            icon.save(os.path.join(ART, "icons/skills", sid + ".png"))
            if name == "death_reaper":
                continue  # the first sheet's slash wave is cleaner: keep it
            save(strip_img, f"sprites/skills/{sid}/{'fly' if kind == 'fly' else 'effect'}.png", cell, (cell[0] // 2, cell[1] // 2))
        previews.append((name + " -> " + ",".join(ids), strip_img, icon))
    W = 900
    from PIL import ImageDraw
    sheet = Image.new("RGBA", (W, 60 * len(previews) + 10), (40, 120, 60, 255))
    d = ImageDraw.Draw(sheet)
    for i, (label, eff, icon) in enumerate(previews):
        y = 6 + i * 60
        sheet.paste(icon.resize((40, 40), Image.NEAREST), (4, y))
        e = eff.resize((eff.width * 2, eff.height * 2), Image.NEAREST)
        if e.height > 56:
            e = e.resize((int(e.width * 56 / e.height), 56), Image.NEAREST)
        sheet.alpha_composite(e, (60, y))
        d.text((320, y + 20), label, fill=(255, 255, 255, 255))
    sheet.save(os.path.join(PREVIEW, "skills_preview.png"))
    print("skills:", len(previews))


# ----------------------------------------------------------------------------- animated skills sheet (v2)
# art/source/skills_anim_v1.webp: 3 columns x 8 rows of cells (+ ultimate row).
# Each cell: icon at the top left, then N frames spaced evenly.
ANIM_SRC = os.path.join(ROOT, "art/source/skills_anim_v1.webp")
COL_X = [5, 593, 1181]
ROW_Y = [2, 73, 146, 218, 275, 331, 389, 446, 506]
# their name: (col, row, frames, [game skill ids], kind, target width of the biggest frame)
#   kind: ground (area, stands on the ground), body (centred on the player), fly (projectile)
ANIM_CELLS = {
    "agi_haste": (0, 0, 6, ["agi_haste"], "body", 40),
    "earth_quake": (2, 0, 8, ["earth_quake"], "ground", 112),
    "int_frost": (0, 1, 6, ["int_frost"], "ground", 112),
    "wisdom_meteor": (1, 1, 6, ["wisdom_meteor"], "fly", 22),
    "death_reaper": (2, 1, 6, ["death_reaper"], "body", 80),
    "war_judgment": (0, 2, 6, ["war_judgment"], "ground", 104),
    "chaos_rift": (1, 2, 6, ["chaos_rift"], "ground", 96),
    "dash_strike": (2, 2, 6, ["agi_slash"], "body", 72),
    "shadow_step": (0, 3, 4, ["shadow_step"], "body", 36),
    "multi_arrow": (0, 4, 6, ["wind_blades"], "fly", 20),
    "magic_bolt": (1, 4, 6, ["int_bolt"], "fly", 22),
    "knife_throw": (2, 4, 4, ["agi_knives"], "fly", 18),
    "flame_wave": (0, 5, 6, ["blood_rite"], "ground", 92),
    "shockwave": (1, 5, 5, ["str_slam"], "ground", 80),
    "warrior_rage": (2, 6, 6, ["war_cry", "str_roar"], "body", 44),
    "stone_skin": (0, 7, 4, ["earth_skin", "str_iron"], "body", 26),
    "regen": (1, 7, 6, ["int_heal"], "body", 40),
}
# meteors fall toward the lower left in the sheet; projectiles are drawn facing right
ROTATE = {"wisdom_meteor": 135}


def run_anim_skills():
    if not os.path.exists(ANIM_SRC):
        return
    img = np.asarray(Image.open(ANIM_SRC).convert("RGB")).astype(int)
    previews = []
    for name, (col, row, n, ids, kind, width) in ANIM_CELLS.items():
        x0 = COL_X[col]
        top = ROW_Y[row]
        bottom = ROW_Y[row + 1] if row + 1 < len(ROW_Y) else 592
        icon_box = (x0 + 8, top + 8, x0 + 37, top + 36)
        area = (x0 + 80, top + 26, x0 + 572, bottom - 2)
        cut = cutout(area, t_step=30, t_bg=60, img=img)
        cut[cut[..., :3].max(axis=2) < 40, 3] = 0
        slot = (area[2] - area[0]) / n
        frames = []
        for i in range(n):
            part = cut[:, int(i * slot):int((i + 1) * slot)]
            if kind == "fly":  # one projectile: the biggest piece
                pieces = split_components(part, min_px=8)
                part = max(pieces, key=lambda a: (a[..., 3] > 0).sum()) if pieces else part
            t = trim(part)
            if t.size == 0 or (t[..., 3] > 0).sum() == 0:
                t = np.zeros((2, 2, 4), np.uint8)
            if name in ROTATE:
                t = np.asarray(Image.fromarray(t, "RGBA").rotate(ROTATE[name], expand=True, resample=Image.NEAREST))
                t = trim(t)
            frames.append(t)
        k = width / max(f.shape[1] for f in frames)
        frames = [scale(f, k) for f in frames]
        cw = max(f.shape[1] for f in frames)
        ch = max(f.shape[0] for f in frames)
        out = Image.new("RGBA", (cw * n, ch), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            fi = Image.fromarray(f, "RGBA")
            x = i * cw + (cw - fi.width) // 2
            y = ch - fi.height if kind == "ground" else (ch - fi.height) // 2
            out.alpha_composite(fi, (x, y))
        icon = Image.fromarray(img[icon_box[1]:icon_box[3], icon_box[0]:icon_box[2]].astype(np.uint8), "RGB").resize((20, 20), Image.LANCZOS)
        for sid in ids:
            folder = os.path.join(ART, "sprites/skills", sid)
            if os.path.isdir(folder):
                for old in os.listdir(folder):
                    os.remove(os.path.join(folder, old))
            save(out, f"sprites/skills/{sid}/{'fly' if kind == 'fly' else 'effect'}.png", (cw, ch), (cw // 2, ch // 2))
            os.makedirs(os.path.join(ART, "icons/skills"), exist_ok=True)
            icon.save(os.path.join(ART, "icons/skills", sid + ".png"))
        previews.append((f"{name} -> {','.join(ids)} ({n}f {cw}x{ch})", out, icon))
    from PIL import ImageDraw
    W = 1400
    H = sum(max(p[1].height * 3, 60) + 8 for p in previews) + 10
    sheet = Image.new("RGBA", (W, H), (40, 120, 60, 255))
    d = ImageDraw.Draw(sheet)
    y = 4
    for label, strip_img, icon in previews:
        sheet.paste(icon.resize((40, 40), Image.NEAREST), (4, y))
        big = strip_img.resize((strip_img.width * 3, strip_img.height * 3), Image.NEAREST)
        if big.width > W - 60:
            big = big.resize((W - 60, int(big.height * (W - 60) / big.width)), Image.NEAREST)
        sheet.alpha_composite(big, (52, y))
        d.text((52, y), label, fill=(255, 255, 255, 255))
        y += max(big.height, 60) + 8
    sheet.save(os.path.join(PREVIEW, "anim_skills_preview.png"))
    print("animated skills:", len(previews))


# ----------------------------------------------------------------------------- full animation sheets (v2)
def load_rgb(name):
    return np.asarray(Image.open(os.path.join(ROOT, "art/source", name)).convert("RGB")).astype(int)


def mask_cut(a, bg):
    out = np.zeros(a.shape[:2] + (4,), np.uint8)
    out[..., :3] = np.clip(a, 0, 255)
    out[..., 3] = np.where(bg, 0, 255)
    return out


def largest_component(rgba):
    parts = split_components(rgba, min_px=1)
    if not parts:
        return rgba, 0
    best = max(parts, key=lambda a: (a[..., 3] > 0).sum())
    return best, int((best[..., 3] > 0).sum())


def outline(rgba, color=(16, 10, 24)):
    """1 px dark outline around the sprite (lost with the black background)."""
    a = rgba[..., 3] > 0
    grown = a.copy()
    grown[1:] |= a[:-1]; grown[:-1] |= a[1:]; grown[:, 1:] |= a[:, :-1]; grown[:, :-1] |= a[:, 1:]
    edge = grown & ~a
    out = rgba.copy()
    out[edge, :3] = color
    out[edge, 3] = 255
    return out


def pad(rgba, n=1):
    return np.pad(rgba, ((n, n), (n, n), (0, 0)))


def components(alpha):
    """8-connected pieces of a mask: list of (ys, xs) arrays."""
    h, w = alpha.shape
    seen = np.zeros_like(alpha)
    out = []
    for y0, x0 in zip(*np.nonzero(alpha)):
        if seen[y0, x0]:
            continue
        ys, xs, q = [], [], deque([(y0, x0)])
        seen[y0, x0] = True
        while q:
            y, x = q.popleft()
            ys.append(y); xs.append(x)
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < h and 0 <= nx < w and alpha[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        q.append((ny, nx))
        out.append((np.array(ys), np.array(xs)))
    return out


def frames_from_slots(img, rows, x0, slot, count, bg_fn, k, body_fn=None, outline_px=False, skip=(), widen=1.5, soft=False):
    """Cuts a sheet laid out in rows of evenly spaced frames. Every piece of
    the row (figure, slash, dust...) goes to the frame its centre is in, so
    pieces that cross into the next slot stay with their own frame. Frames
    keep the artist's position on a common canvas (smooth motion).
    body_fn(rgb) -> mask of the character's colours: frames that only show
    an effect (projectile, explosion) get the last body pasted under them."""
    result = {}
    cw = int(slot * widen)
    for ri, (top, ground) in enumerate(rows):
        x_end = min(img.shape[1], int(x0 + slot * count + slot))
        a = img[top:ground, int(x0):x_end]
        rgba = soft_effect(a) if soft else mask_cut(a, bg_fn(a))
        h = rgba.shape[0]
        canv = [np.zeros((h, cw, 4), np.uint8) for _ in range(count)]
        for ys, xs in components(rgba[..., 3] > 0):
            if len(ys) < 3:
                continue
            idx = int(xs.mean() // slot)
            if idx < 0 or idx >= count or (ri, idx) in skip:
                continue
            off = int(idx * slot + slot / 2 - cw / 2)
            cx = xs - off
            ok = (cx >= 0) & (cx < cw)
            canv[idx][ys[ok], cx[ok]] = rgba[ys[ok], xs[ok]]
        frames = [canv[i] for i in range(count) if (ri, i) not in skip]
        if body_fn is not None:
            # body size = biggest blob of body colour (debris specks don't count)
            def body_size(f):
                m = body_fn(f[..., :3].astype(int)) & (f[..., 3] > 0)
                comps = components(m)
                return max((len(c[0]) for c in comps), default=0)
            sizes = [body_size(f) for f in frames]
            top_size = max(sizes) if sizes else 1
            last = None
            for i, f in enumerate(frames):
                if sizes[i] >= top_size * 0.4:
                    # remember the whole figure (biggest piece), not only its body colour
                    pieces = components(f[..., 3] > 0)
                    biggest = max(pieces, key=lambda c: len(c[0]))
                    last = np.zeros_like(f)
                    last[biggest[0], biggest[1]] = f[biggest[0], biggest[1]]
                elif last is not None:  # effect only: keep the boss on screen
                    comp = last.copy()
                    m = f[..., 3] > 0
                    comp[m] = f[m]
                    frames[i] = comp
        out = []
        for f in frames:
            if k * HI != 1.0:
                im = Image.fromarray(f, "RGBA")
                im = im.resize((max(1, round(im.width * k * HI)), max(1, round(im.height * k * HI))), Image.LANCZOS)
                f = np.asarray(im).copy()
                if not soft:
                    f[..., 3] = np.where(f[..., 3] > 110, 255, 0)
            if outline_px:
                for _ in range(HI):
                    f = outline(pad(f))[1:-1, 1:-1]
            out.append(f)
        result[ri] = out
    return result


def ogre_body(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (g > r + 6) & (g > b + 30)


def lizard_body(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (b > g + 25) & (r > g + 10) & (rgb.max(axis=2) < 200)


def save_strip(frames, folder, name, cell, draw_scale=None):
    cw, ch = cell
    img = Image.new("RGBA", (cw * len(frames), ch), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        fi = Image.fromarray(f, "RGBA")
        img.alpha_composite(fi, (i * cw + (cw - fi.width) // 2, ch - fi.height))
    save(img, f"sprites/{folder}/{name}.png", cell, (cw // 2, ch), draw_scale)
    return img


def light_bg(a):
    mx = a.max(axis=2); sat = mx - a.min(axis=2)
    return ((mx > 196) & (sat < 20)) | ((mx < 36) & (sat < 16)) | ((sat < 14) & (mx > 120))


def dark_checker_bg(a):
    mx = a.max(axis=2); sat = mx - a.min(axis=2)
    return (sat < 16) & (mx < 75)


def clear_folder(folder):
    d = os.path.join(ART, "sprites", folder)
    if os.path.isdir(d):
        for f in os.listdir(d):
            os.remove(os.path.join(d, f))


def run_bosses():
    src = os.path.join(ROOT, "art/source/boss_anims_v1.webp")
    if not os.path.exists(src):
        return
    img = load_rgb("boss_anims_v1.webp")
    # --- Ogre: 5 rows x 12 frames (rows: bottom = ground line)
    ogre_rows = [(14, 73), (75, 128), (130, 178), (180, 239), (241, 301)]
    o = frames_from_slots(img, ogre_rows, 45, 85.5, 12, light_bg, 1.0, body_fn=ogre_body)
    ogre_v2 = os.path.exists(os.path.join(ROOT, "art/source/ogre_skills_v2.webp"))
    cell = px((128, 72))
    ogre = {} if ogre_v2 else {  # row: (attack id, windup frames, active frames, recovery frames)
        0: ("club_swing", range(1, 4), range(4, 7), range(7, 12)),
        1: ("ground_slam", range(1, 5), range(5, 7), range(7, 12)),
        2: ("charge", range(0, 3), range(3, 9), range(9, 12)),
        3: ("leap_slam", range(0, 2), range(2, 6), range(6, 12)),
        4: ("rage_slam", range(0, 5), range(5, 7), range(7, 12)),
    }
    for row, (aid, w, act, rec) in ogre.items():
        fr = o[row]
        save_strip([fr[i] for i in w], "ogre", aid + "_windup", cell)
        save_strip([fr[i] for i in act], "ogre", aid, cell)
        save_strip([fr[i] for i in rec], "ogre", aid + "_recovery", cell)
    if not ogre_v2:
        clear_folder("ogre")
        save_strip([o[0][0], o[0][10], o[0][11], o[0][10]], "ogre", "idle", cell)
        save_strip([o[2][i] for i in range(3, 9)], "ogre", "walk", cell)
        save_strip([o[0][1]], "ogre", "hurt", cell)
    # --- Lizard King: 11 rows x 10 frames
    liz_ground = [358, 394, 425, 457, 494, 532, 570, 603, 640, 685, 735]
    liz_rows = []
    top = 305
    for g in liz_ground:
        liz_rows.append((top, g))
        top = g + 2
    if os.path.exists(os.path.join(ROOT, "art/source/lizard_skills_v2.webp")):
        print("bosses: ogre", sum(len(v) for v in o.values()), "(lizard: v2 sheet)")
        return
    L = frames_from_slots(img, liz_rows, 45, 103, 10, light_bg, 1.15, body_fn=lizard_body)
    cell = px((184, 64))
    clear_folder("lizard_king")
    names = ["claw_swipe", "tail_sweep", "venom_lunge", "acid_spit", "leap_crush", "venom_rain",
             "acid_volley", "summon_brood", "venom_storm", "shed_skin", "rage_roar"]
    for row, aid in enumerate(names):
        fr = L[row]
        save_strip(fr[1:4], "lizard_king", aid + "_windup", cell)
        save_strip(fr[4:7], "lizard_king", aid, cell)
        save_strip(fr[7:10], "lizard_king", aid + "_recovery", cell)
    save_strip([L[0][0], L[1][0], L[0][0], L[2][0]], "lizard_king", "idle", cell)
    save_strip(L[2][0:4], "lizard_king", "walk", cell)
    save_strip([L[0][1]], "lizard_king", "hurt", cell)
    print("bosses: ogre", sum(len(v) for v in o.values()), "lizard", sum(len(v) for v in L.values()), "frames")


def run_hero_attack():
    src = os.path.join(ROOT, "art/source/hero_sword_attack.png")
    if not os.path.exists(src):
        return
    img = load_rgb("hero_sword_attack.png")
    rows = [(30, 97), (98, 163), (166, 229), (234, 291)]
    # row 4: first/last frames are covered by the viewer's Edit / share buttons
    h = frames_from_slots(img, rows, 15, 124, 6, dark_checker_bg, 0.62,
                          outline_px=True, skip={(3, 0), (3, 5)}, widen=1.6)
    cell = px((128, 64))
    a1 = h[0] + h[1]
    a2 = h[2] + h[3]
    a3 = h[1][2:] + h[2]
    # keep the hero's feet where the idle strip has them (feet x of the first frame)
    def anchored(frames):
        fx = feet_x(frames[0])
        out = []
        for f in frames:
            canvas = np.zeros((cell[1], cell[0], 4), np.uint8)
            x = cell[0] // 2 - fx
            y = cell[1] - f.shape[0]
            xs, ys = max(0, x), max(0, y)
            fx0, fy0 = xs - x, ys - y
            w = min(f.shape[1] - fx0, cell[0] - xs)
            hh = min(f.shape[0] - fy0, cell[1] - ys)
            canvas[ys:ys + hh, xs:xs + w] = f[fy0:fy0 + hh, fx0:fx0 + w]
            out.append(canvas)
        return out
    for name, fr in [("attack_longsword_1", a1), ("attack_longsword_2", a2), ("attack_longsword_3", a3)]:
        save_strip(anchored(fr), "player", name, cell)
    save_strip(anchored(a1), "player", "attack", cell)
    print("hero attack:", len(a1), len(a2), len(a3), "frames")


def soft_effect(a):
    """Glow on black: alpha from brightness, colour un-premultiplied."""
    mx = a.max(axis=2).astype(float)
    alpha = np.clip((mx - 30) / 140.0, 0, 1)
    rgb = np.clip(a / np.maximum(alpha, 0.05)[..., None], 0, 255)
    out = np.zeros(a.shape[:2] + (4,), np.uint8)
    out[..., :3] = rgb
    out[..., 3] = (alpha * 255).astype(np.uint8)
    return out


def run_death_reaper():
    src = os.path.join(ROOT, "art/source/death_reaper_anim.webp")
    if not os.path.exists(src):
        return
    img = load_rgb("death_reaper_anim.webp")
    rows = [(0, 58), (58, 184), (184, 290), (290, 400), (400, 505)]
    slot = img.shape[1] / 8
    fr = frames_from_slots(img, rows, 0, slot, 8, None, 96 / slot, soft=True, widen=1.0)
    frames = [f for r in range(len(rows)) for f in fr[r]][::2]  # 20 of the 40 frames
    cw = max(f.shape[1] for f in frames)
    ch = max(f.shape[0] for f in frames)
    clear_folder("skills/death_reaper")
    save_strip(frames, "skills/death_reaper", "effect", (cw, ch))
    # effects are centred: rewrite the cfg origin to the middle
    save(Image.open(os.path.join(ART, "sprites/skills/death_reaper/effect.png")), "sprites/skills/death_reaper/effect.png", (cw, ch), (cw // 2, ch // 2))
    print("death_reaper:", len(frames), "frames", cw, "x", ch)


# ------------------------------------------------------------------ Ogre v2 (artist's per-skill sheet)
OGRE2_ROWS = [  # (top, ground, label band) per skill row
    (38, 100, (110, 120)), (186, 248, (257, 266)), (334, 379, (386, 395)),
    (450, 512, (521, 530)), (596, 644, (653, 663)),
]


def ogre2_bg(a):
    mx = a.max(axis=2); sat = mx - a.min(axis=2)
    return (mx < 80) & (sat < 48) & (a[..., 2] >= a[..., 1] - 4)


def ogre2_body(rgb):
    """Olive skin; bright fire yellow (g >= 225) or orange (r >> g) is not skin."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (g > b + 45) & (r - g < 15) & (g > 70) & (g < 225)


def label_centers(img, band, x0=20, x1=1100):
    a = img[band[0]:band[1], x0:x1]
    mx = a.max(axis=2); sat = mx - a.min(axis=2)
    cols = ((mx > 170) & (sat < 60)).sum(axis=0)
    xs = [x for x in range(len(cols)) if cols[x] > 0]
    groups, cur = [], [xs[0]]
    for x in xs[1:]:
        if x - cur[-1] > 8:
            groups.append(cur); cur = [x]
        else:
            cur.append(x)
    groups.append(cur)
    return [x0 + (g[0] + g[-1]) / 2 for g in groups]


def spaced_cuts(col, lo=36, hi=80, lam=0.35, period=(42, 63)):
    """Frame borders for a row whose frames sit roughly evenly: dynamic
    programming over columns, cost = pixels cut through + distance from the
    row's period (autocorrelation of the column profile)."""
    xs = np.nonzero(col > 1)[0]
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    c = col[x0:x1].astype(float)
    cc = c - c.mean()
    T = max(range(*period), key=lambda P: (cc[:-P] * cc[P:]).sum() / (len(cc) - P))
    n = len(c)
    INF = 1e18
    cost = np.full(n + 1, INF); prev = np.full(n + 1, -1)
    cost[0] = 0
    for x in range(1, n + 1):
        cx = c[x] if x < n else 0
        for g in range(lo, hi + 1):
            p = x - g
            if p < 0:
                break
            if cost[p] < INF:
                v = cost[p] + cx + lam * abs(g - T)
                if v < cost[x]:
                    cost[x] = v; prev[x] = p
    x = n if cost[n] < INF else min(range(max(0, n - hi), n + 1), key=lambda q: cost[q])
    out = [x]
    while prev[x] > 0:
        x = prev[x]; out.append(x)
    out.append(0)
    return [x0 + q for q in sorted(set(out))]


def soft_matte(a, hard_bg, lo, span=70):
    """Glow-friendly cut-out: pixels a bit brighter than the dark panel get
    partial alpha (colour un-mixed from the panel) instead of becoming opaque
    dark blocks; clearly coloured pixels stay solid."""
    bgc = np.median(a[hard_bg], axis=0) if hard_bg.any() else np.array([28, 16, 42])
    mx = a.max(axis=2).astype(float)
    alpha = np.clip((mx - lo) / span, 0.0, 1.0)
    alpha[hard_bg & (mx < lo)] = 0.0
    out = np.zeros(a.shape[:2] + (4,), np.uint8)
    out[..., :3] = np.clip(a, 0, 255)  # sheet colours as drawn
    out[..., 3] = np.where(alpha * 255 < 24, 0, alpha * 255).astype(np.uint8)
    return out


def solidify(canvas):
    """The figure itself is never see-through: everything inside its solid
    silhouette (dark outlines, shadows, dark clothes) becomes opaque; only
    glow outside it stays soft."""
    from scipy import ndimage
    solid = canvas[..., 3] >= 110
    if not solid.any():
        return canvas
    body = ndimage.binary_fill_holes(ndimage.binary_closing(solid, iterations=1))
    out = canvas.copy()
    out[body, 3] = 255
    return out


def align_frames(frames, masks, reach=8):
    """Shift each frame sideways so its body overlaps the previous one best:
    no jitter between frames (in-game movement comes from physics)."""
    out = [frames[0]]
    prev = masks[0]
    for f, m in zip(frames[1:], masks[1:]):
        best, best_dx = -1, 0
        if m.sum() > 30 and prev.sum() > 30:
            for dx in range(-reach, reach + 1):
                score = (np.roll(m, dx, axis=1) & prev).sum() - abs(dx) * 2
                if score > best:
                    best, best_dx = score, dx
        g = np.roll(f, best_dx, axis=1)
        if best_dx > 0:
            g[:, :best_dx] = 0
        elif best_dx < 0:
            g[:, best_dx:] = 0
        out.append(g)
        if m.sum() > 30:
            prev = np.roll(m, best_dx, axis=1)
    return out


def outline_solid(rgba, color=(16, 10, 24)):
    """1 px dark outline around the solid parts only (soft glow keeps no rim)."""
    solid = rgba[..., 3] >= 200
    grown = solid.copy()
    grown[1:] |= solid[:-1]; grown[:-1] |= solid[1:]; grown[:, 1:] |= solid[:, :-1]; grown[:, :-1] |= solid[:, 1:]
    edge = grown & ~solid & (rgba[..., 3] < 120)
    out = rgba.copy()
    out[edge, :3] = color
    out[edge, 3] = 255
    return out


def ogre2_frames(img, top, ground, band, W=160, bg_fn=None, body_fn=None, x0=25, x1=1100, min_body=150, k=1.0, by_labels=False, period=(42, 63), min_cluster=60, matte_lo=78):
    """Frames of one row: runs of non-empty columns, a run holding several
    frame numbers is split at its emptiest columns. Each frame is anchored on
    the ogre's body; frames with only dust / fire keep the last body."""
    bg_fn = bg_fn or ogre2_bg
    body_fn = body_fn or ogre2_body
    a = img[top:ground, x0:x1]
    rgba = soft_matte(a, bg_fn(a), matte_lo)
    # drop the box's header leftovers: thin lines and small bits along the top
    for ys, xs in components(rgba[..., 3] > 0):
        hgt, wid = ys.max() - ys.min() + 1, xs.max() - xs.min() + 1
        if (hgt <= 4 and wid >= 8) or (ys.max() < 14 and len(ys) < 400) or (ys.max() < 18 and xs.max() < 30):
            rgba[ys, xs, 3] = 0
    hard = rgba[..., 3] >= 96  # glow doesn't count for frame borders
    occ = hard.sum(axis=0) > 1
    runs, s = [], None
    for x, o in enumerate(occ):
        if o and s is None:
            s = x
        if not o and s is not None:
            runs.append((s, x)); s = None
    if s is not None:
        runs.append((s, len(occ)))
    labels = [c - x0 for c in label_centers(img, band, x0, x1)]
    cuts = []
    if by_labels:
        # even-ish spacing: cuts at the emptiest columns, spacing close to the
        # row's period (labels on this sheet don't line up with the pictures)
        cut_x = spaced_cuts(hard.sum(axis=0), lo=min(36, period[0] - 6), period=period)
        cuts = [(cut_x[i], cut_x[i + 1]) for i in range(len(cut_x) - 1)
                if hard[:, cut_x[i]:cut_x[i + 1]].sum() >= 150]
    for s, e in ([] if by_labels else runs):
        n_lab = sum(1 for c in labels if s - 4 <= c < e + 4)
        if e - s < 4 or n_lab == 0:
            continue
        if n_lab == 1:
            cuts.append((s, e)); continue
        col = hard[:, s:e].sum(axis=0).astype(float)
        bounds = [s]
        for i in range(1, n_lab):
            target = (e - s) * i / n_lab
            lo, hi = int(target - (e - s) / n_lab * 0.35), int(target + (e - s) / n_lab * 0.35)
            j = lo + int(np.argmin(col[lo:hi])) if hi > lo else int(target)
            bounds.append(s + j)
        bounds.append(e)
        cuts += [(bounds[i], bounds[i + 1]) for i in range(n_lab)]
    out, last_body = [], None
    pre, masks = [], []
    h = ground - top
    # whole pieces: each piece goes to the frame its centre is in (a cut
    # never slices a tail or a claw); pieces wider than a frame are split
    from scipy import ndimage
    lab, nlab = ndimage.label(rgba[..., 3] > 0, structure=np.ones((3, 3)))
    owner = np.full(nlab + 1, -1)
    slot_w = float(np.median([e - s for s, e in cuts])) if cuts else W
    for li, sl in enumerate(ndimage.find_objects(lab), start=1):
        if sl is None or sl[1].stop - sl[1].start > slot_w * 1.2:
            continue
        cx = (sl[1].start + sl[1].stop) / 2.0
        d = [0 if s <= cx < e else min(abs(cx - s), abs(cx - e)) for s, e in cuts]
        if d and min(d) < slot_w * 0.5:
            owner[li] = int(np.argmin(d))
    pad_w = int(slot_w * 0.6)
    for fi, (s, e) in enumerate(cuts):
        x0c, x1c = max(0, s - pad_w), min(rgba.shape[1], e + pad_w)
        crop = rgba[:, x0c:x1c].copy()
        own = owner[lab[:, x0c:x1c]]
        xs_ = np.arange(x0c, x1c)[None, :]
        split_px = (own == -1) & (xs_ >= s) & (xs_ < e)
        crop[~((own == fi) | split_px)] = 0
        body = body_fn(crop[..., :3].astype(int)) & (crop[..., 3] >= 96)
        canvas = np.zeros((h, W, 4), np.uint8)
        if body.sum() >= min_body:
            # whole figure = the biggest piece; anchor its body centre
            ax = int(np.nonzero(body)[1].mean())
            pieces = components(crop[..., 3] > 0)
            big = max(pieces, key=lambda c: len(c[0]))
            fig = np.zeros_like(crop)
            fig[big[0], big[1]] = crop[big[0], big[1]]
            last_body = (fig, ax)
        else:
            ax = (e - s) // 2 + (s - x0c)
            if last_body is not None:  # effect only: keep the ogre on screen
                fig, fax = last_body
                off = W // 2 - fax
                ys, xs = np.nonzero(fig[..., 3])
                ok = (xs + off >= 0) & (xs + off < W)
                canvas[ys[ok], xs[ok] + off] = fig[ys[ok], xs[ok]]
        off = W // 2 - ax
        ys, xs = np.nonzero(crop[..., 3])
        ok = (xs + off >= 0) & (xs + off < W)
        canvas[ys[ok], xs[ok] + off] = crop[ys[ok], xs[ok]]
        # pieces that had to be split: fade them out near the cut so they
        # don't end in a straight edge
        cw0 = e - s
        ramp = np.clip(np.minimum(np.arange(cw0), np.arange(cw0)[::-1]) / 6.0 + 0.15, 0, 1)
        ys2, xs2 = np.nonzero(split_px)
        cx2 = xs2 + off
        ok2 = (cx2 >= 0) & (cx2 < W)
        canvas[ys2[ok2], cx2[ok2], 3] = (canvas[ys2[ok2], cx2[ok2], 3] * ramp[xs2[ok2] - (s - x0c)]).astype(np.uint8)
        canvas = solidify(canvas)
        pre.append(canvas)
        masks.append(body_fn(canvas[..., :3].astype(int)) & (canvas[..., 3] == 255))
    for canvas in align_frames(pre, masks):
        if k * HI != 1.0:  # premultiplied resample, clean alpha edge
            canvas = crisp(downscale(canvas, k * HI))
        for _ in range(HI):
            canvas = outline_solid(pad(canvas))[1:-1, 1:-1]
        out.append(canvas)
    return out


def run_ogre_v2():
    src = os.path.join(ROOT, "art/source/ogre_skills_v2.webp")
    if not os.path.exists(src):
        return False
    img = load_rgb("ogre_skills_v2.webp")
    rows = [ogre2_frames(img, t, g, band, min_body=60, by_labels=True, period=(44, 66)) for t, g, band in OGRE2_ROWS]
    cell = (160, 72)
    clear_folder("ogre")
    # fraction of each row: windup | active | recovery (from the sheet's labels)
    split = {
        "club_swing": (0, 10 / 20, 14 / 20),
        "ground_slam": (1, 8 / 24, 12 / 24),
        "charge": (2, 6 / 26, 22 / 26),
        "leap_slam": (3, 6 / 28, 21 / 28),
        "rage_slam": (4, 9 / 20, 12 / 20),
    }
    for aid, (r, f1, f2) in split.items():
        fr = rows[r]
        n = len(fr)
        i1, i2 = round(n * f1), round(n * f2)
        save_strip(fr[:i1], "ogre", aid + "_windup", cell)
        save_strip(fr[i1:i2], "ogre", aid, cell)
        save_strip(fr[i2:], "ogre", aid + "_recovery", cell)
        print("ogre", aid, n, "frames:", i1, i2 - i1, n - i2)
    save_strip([rows[0][0], rows[0][1], rows[0][2], rows[0][1]], "ogre", "idle", cell)
    save_strip(rows[2][6:14], "ogre", "walk", cell)
    save_strip([rows[1][0]], "ogre", "hurt", cell)
    return True


# ------------------------------------------------------------------ Lizard King v2 (artist's per-skill sheet)
LIZ2_LABELS = [(49, 55), (113, 120), (178, 185), (239, 246), (304, 311), (364, 371),
               (421, 427), (476, 483), (532, 538), (593, 600), (663, 670)]


def liz2_bg(a):
    mx = a.max(axis=2); sat = mx - a.min(axis=2)
    return (mx < 62) & (sat < 38)


def liz2_body(rgb):
    """The king's gold back spikes: there in every frame he is visible."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (r > 170) & (g > 100) & (b < 110) & (r > b + 90) & (r > g + 30)


LIZ2_WIDTH = 86


def run_lizard_v2():
    src = os.path.join(ROOT, "art/source/lizard_skills_v2.webp")
    if not os.path.exists(src):
        return False
    img = load_rgb("lizard_skills_v2.webp")
    rows = []
    prev_end = -14
    for ri, band in enumerate(LIZ2_LABELS):
        top = max(12, prev_end + 26)
        period = (30, 42) if ri == 8 else (42, 63)  # venom_storm row: smaller, tighter frames
        # the sheet draws the king at different sizes per row: scale each row
        # so his first frame is LIZ2_WIDTH px wide
        probe = ogre2_frames(img, top, band[0] - 1, band, W=120, bg_fn=liz2_bg, body_fn=liz2_body,
                             x0=172, x1=1104, min_body=12, k=1.0, by_labels=True, period=period, matte_lo=60)
        xs = np.nonzero(probe[0][..., 3].any(axis=0))[0]
        k = LIZ2_WIDTH * HI / max(1, xs.max() - xs.min() + 1)
        rows.append(ogre2_frames(img, top, band[0] - 1, band, W=240, bg_fn=liz2_bg, body_fn=liz2_body,
                                 x0=172, x1=1104, min_body=12, k=k, by_labels=True, period=period, matte_lo=60))
        prev_end = band[1]
    # trim the empty sides: keep each frame's centre (the anchor), cut to
    # the widest reach any frame has from it
    reach = 0
    for r in rows:
        for f in r:
            xs = np.nonzero(f[..., 3].any(axis=0))[0]
            if len(xs):
                c = f.shape[1] // 2
                reach = max(reach, c - xs.min(), xs.max() - c + 1)
    rows = [[f[:, max(0, f.shape[1] // 2 - reach - 2):f.shape[1] // 2 + reach + 2] for f in r] for r in rows]
    h = max(f.shape[0] for r in rows for f in r)
    w = max(f.shape[1] for r in rows for f in r)
    cell = (w + w % 2, h)
    clear_folder("lizard_king")
    split = {  # attack: (row, windup end, active end) as fractions of the row (sheet's labels)
        "claw_swipe": (0, 5 / 18, 12 / 18),
        "tail_sweep": (1, 6 / 20, 15 / 20),
        "venom_lunge": (2, 5 / 24, 18 / 24),
        "acid_spit": (3, 6 / 20, 15 / 20),
        "leap_crush": (4, 6 / 28, 23 / 28),
        "venom_rain": (5, 6 / 26, 22 / 26),
        "acid_volley": (6, 5 / 24, 18 / 24),
        "summon_brood": (7, 8 / 28, 22 / 28),
        "venom_storm": (8, 8 / 32, 24 / 32),
        "shed_skin": (9, 6 / 24, 18 / 24),
        "rage_roar": (10, 5 / 20, 14 / 20),
    }
    for aid, (r, f1, f2) in split.items():
        fr = rows[r]
        n = len(fr)
        i1, i2 = round(n * f1), round(n * f2)
        save_strip(fr[:i1], "lizard_king", aid + "_windup", cell)
        save_strip(fr[i1:i2], "lizard_king", aid, cell)
        save_strip(fr[i2:], "lizard_king", aid + "_recovery", cell)
        print("lizard", aid, n, "frames:", i1, i2 - i1, n - i2)
    save_strip([rows[0][0], rows[1][0], rows[0][1], rows[1][1]], "lizard_king", "idle", cell)
    save_strip(rows[2][5:13], "lizard_king", "walk", cell)
    save_strip([rows[0][1]], "lizard_king", "hurt", cell)
    return True


# ------------------------------------------------------------------ Ogre v3 (artist's per-skill sheets, grid layout)
# (sheet, [(top, bottom, frame count)]) per animation part; x range 160..1772
OGRE3 = {
    "basic": [(110, 228, 8), (262, 381, 15), (414, 545, 10)],
    # strike: cut by the artist's numbers (1-4, 6-15; 5 is the tail of 4's arc);
    # 12 (flame pillar) is drawn over 11 (impact): one picture, held 2 frames
    "club_b": [(108, 222, 7), (249, 398, 15, 160, (), (), ((396, 412), {10})), (433, 556, 7)],  # strike: 5 = rest of 4's arc (merged), 12 = flame pillar
    "ground_slam": [(107, 234, 9), (268, 396, 8), (429, 550, 10)],
    "charge": [(104, 201, 8), (229, 324, 15), (352, 447, 1), (472, 567, 3)],
    "rage_slam": [(106, 232, 10), (270, 397, 8), (434, 555, 10)],
    "leap_slam": [(108, 218, 8, 140), (264, 384, 19, 105), (430, 538, 8, 130)],  # (.., x0) narrower title column
}
OGRE3_HEIGHT = 44  # ogre height in game pixels (matches the other strips)


def fixed_cuts(hard, n, lam=0.5, avoid=None):
    """Exactly n frames: dynamic programming over cut columns; cost = pixels
    cut through + distance from the average frame width."""
    occ = hard.sum(axis=0).astype(float)
    xs = np.nonzero(occ > 1)[0]
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    if avoid is not None:  # never cut through the figure itself
        occ = occ + avoid.sum(axis=0) * 25.0
    L = x1 - x0
    P = L / n
    lo, hi = int(P * 0.5), int(P * 1.6)
    c = occ[x0:x1 + 1]
    INF = 1e18
    cost = np.full((n + 1, L + 1), INF)
    back = np.zeros((n + 1, L + 1), int)
    cost[0, 0] = 0.0
    for k in range(1, n + 1):
        for x in range(L + 1):
            g = np.arange(lo, hi + 1)
            p = x - g
            ok = p >= 0
            if not ok.any():
                continue
            p, g = p[ok], g[ok]
            v = cost[k - 1, p] + lam * np.abs(g - P)
            j = int(np.argmin(v))
            if v[j] < INF:
                cost[k, x] = v[j] + (c[x] if x < L else 0.0)
                back[k, x] = p[j]
    cuts = [L]
    x = L
    for k in range(n, 0, -1):
        x = back[k, x]
        cuts.append(x)
    return [x0 + q for q in reversed(cuts)]


def grid_cuts(hard, n):
    """n frames laid out evenly: borders near even spacing, nudged to the
    emptiest column."""
    col = hard.sum(axis=0)
    xs = np.nonzero(col > 1)[0]
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    P = (x1 - x0) / n
    cuts = [x0]
    for i in range(1, n):
        c = x0 + P * i
        lo, hi = int(c - P * 0.3), int(c + P * 0.3)
        w = col[lo:hi] + np.abs(np.arange(lo, hi) - c) * 0.2
        cuts.append(lo + int(np.argmin(w)))
    cuts.append(x1)
    return cuts


def body_cuts(a, hard, n, merge=45):
    """Frame borders from the ogre bodies: centres = clusters of skin colour,
    borders = emptiest column between two centres. None if the count is off."""
    skin = ogre2_body(a) & hard
    col = skin.sum(axis=0)
    cl, cur = [], []
    for x in range(len(col)):
        if col[x] > 0:
            if cur and x - cur[-1] > 6:
                cl.append(cur); cur = []
            cur.append(x)
    if cur:
        cl.append(cur)
    cl = [c for c in cl if col[c[0]:c[-1] + 1].sum() > 60]
    centres = []
    for c in cl:
        m = float(np.average(np.arange(c[0], c[-1] + 1), weights=col[c[0]:c[-1] + 1]))
        if centres and m - centres[-1][-1] < merge:
            centres[-1].append(m)
        else:
            centres.append([m])
    centres = [sum(c) / len(c) for c in centres]
    if len(centres) != n:
        return None
    occ = hard.sum(axis=0)
    xs = np.nonzero(occ > 1)[0]
    cuts = [int(xs.min())]
    for i in range(n - 1):
        lo, hi = int(centres[i] + 20), int(centres[i + 1] - 20)
        if hi <= lo:
            cuts.append(int((centres[i] + centres[i + 1]) / 2)); continue
        cuts.append(lo + int(np.argmin(occ[lo:hi])))
    cuts.append(int(xs.max()) + 1)
    return cuts


def ogre3_matte(a):
    """Cut-out by colour distance from the dark purple panel (not by
    brightness): the ogre's dark trousers, legs and outlines stay; only the
    panel and its faint halo go."""
    bg = ogre2_bg(a)
    bgc = np.median(a[bg], axis=0) if bg.any() else np.array([33, 21, 44])
    d = np.sqrt(((a.astype(float) - bgc) ** 2).sum(axis=2))
    alpha = np.clip((d - 16.0) / 30.0, 0.0, 1.0)
    out = np.zeros(a.shape[:2] + (4,), np.uint8)
    out[..., :3] = a
    out[..., 3] = np.where(alpha < 0.12, 0, alpha * 255).astype(np.uint8)
    return out


def ogre3_row(img, top, bottom, n, x0=160, fx=(), merge=(), numbers=None, W=360):
    a = img[top:bottom, x0:min(img.shape[1] - 8, 1772)]
    old = soft_matte(a, ogre2_bg(a), 78)
    hard = old[..., 3] >= 96  # frame cuts: by the bright parts only
    rgba = ogre3_matte(a)
    # keep only the dark parts joined to something bright (trousers, legs,
    # outlines), not faint marks elsewhere on the panel
    from scipy import ndimage
    lab, _ = ndimage.label(rgba[..., 3] > 0)
    keep = np.unique(lab[hard & (lab > 0)])
    rgba[..., 3] = np.where(np.isin(lab, keep), rgba[..., 3], 0)
    cuts = fixed_cuts(hard, n, avoid=ogre2_body(a) & hard)
    # frames in `merge` are the tail of the previous one (an arc reaching
    # into the next slot): drop the border between them
    fx = {i - sum(1 for m in merge if m <= i) for i in fx}
    cuts = [c for i, c in enumerate(cuts) if i not in merge]
    join = ()
    if numbers:
        # cut by the frame numbers the artist wrote under the row: frame i
        # spans half way to its neighbours. `join`: numbers drawn on top of
        # the previous one (one picture) -> shared, shown twice.
        band, join = numbers
        x1 = min(img.shape[1] - 8, 1772)
        lc = [c - x0 for c in label_centers(img, band, x0, x1)]
        b = [lc[0] - (lc[1] - lc[0]) / 2] + [(lc[i] + lc[i + 1]) / 2 for i in range(len(lc) - 1)] \
            + [lc[-1] + (lc[-1] - lc[-2]) / 2]
        b = [int(np.clip(round(v), 0, a.shape[1])) for v in b]
        cuts = [v for i, v in enumerate(b) if i not in join]
        fx = set()
    h = bottom - top
    # the figure of each frame = its biggest solid piece (skin colour differs
    # between sheets, so no colour test here)
    # whole pieces: a piece goes entirely to the frame its centre is in, so
    # a cut line never slices a head, a fist or a flame (pieces wider than a
    # frame - figures touching each other - are still split at the cuts)
    lab, nlab = ndimage.label(rgba[..., 3] > 0, structure=np.ones((3, 3)))
    owner = np.full(nlab + 1, -1)
    slot_w = float(np.median(np.diff(cuts))) if len(cuts) > 1 else rgba.shape[1]
    for li, sl in enumerate(ndimage.find_objects(lab), start=1):
        if sl is None or sl[1].stop - sl[1].start > slot_w * 1.2:
            continue
        cx = (sl[1].start + sl[1].stop) / 2.0
        owner[li] = int(np.clip(np.searchsorted(cuts, cx, side="right") - 1, 0, len(cuts) - 2))
    pad_w = int(slot_w * 0.6)
    if numbers:
        # pieces holding ogre body -> frame of their centre; effect-only
        # pieces (slashes, flames: drawn to the right of their ogre) -> the
        # frame whose ogre stands nearest on their left
        body = ogre2_body(a) & hard
        objs = ndimage.find_objects(lab)
        nb = ndimage.sum(body, lab, index=range(1, nlab + 1))
        npx = ndimage.sum(np.ones_like(lab), lab, index=range(1, nlab + 1))
        region = lambda cx: int(np.clip(np.searchsorted(cuts, cx, side="right") - 1, 0, len(cuts) - 2))
        centre = lambda sl: (sl[1].start + sl[1].stop) / 2.0
        ogre_x = {}
        for li, sl in enumerate(objs, start=1):
            if sl is not None and nb[li - 1] >= 40:
                r = region(centre(sl))
                if npx[li - 1] > ogre_x.get(r, (0, 0))[0]:
                    ogre_x[r] = (npx[li - 1], centre(sl))
        owner = np.full(nlab + 1, -1)
        for li, sl in enumerate(objs, start=1):
            if sl is None:
                continue
            cx = centre(sl)
            if nb[li - 1] >= 40 or not ogre_x:
                owner[li] = region(cx)
            else:
                left = [(cx - ox, r) for r, (_, ox) in ogre_x.items() if ox <= cx + 10]
                owner[li] = min(left)[1] if left and min(left)[0] < slot_w * 1.4 else region(cx)
        pad_w = int(slot_w * 1.3)
    crops, figs = [], []
    for fi, (s, e) in enumerate(zip(cuts[:-1], cuts[1:])):
        x0c, x1c = max(0, s - pad_w), min(rgba.shape[1], e + pad_w)
        crop = rgba[:, x0c:x1c].copy()
        own = owner[lab[:, x0c:x1c]]
        xs_ = np.arange(x0c, x1c)[None, :]
        inside = (xs_ >= s) & (xs_ < e)
        mine = (own == fi) | ((own == -1) & inside)
        crop[~mine] = 0
        pieces = components(crop[..., 3] >= 200)
        big = max(pieces, key=lambda c: len(c[0])) if pieces else None
        crops.append(crop)
        figs.append(big)
    sizes = [len(f[0]) if f is not None else 0 for f in figs]
    typical = float(np.median(sizes)) if sizes else 1.0
    pre, masks = [], []
    last_ax = None
    for idx, (crop, big, size) in enumerate(zip(crops, figs, sizes)):
        effect_only = size < typical * 0.35 or idx in fx
        if big is not None and not effect_only:
            ax = int(big[1].mean())
        elif last_ax is not None:
            ax = last_ax  # effect-only: same place in its slot as the last ogre
        else:
            ax = crop.shape[1] // 2
        last_ax = ax
        canvas = np.zeros((h, W, 4), np.uint8)
        off = W // 2 - ax
        ys, xs = np.nonzero(crop[..., 3])
        ok = (xs + off >= 0) & (xs + off < W)
        canvas[ys[ok], xs[ok] + off] = crop[ys[ok], xs[ok]]
        canvas = solidify(canvas)
        if effect_only and pre:
            # effect-only frame: keep the ogre of the previous frame under it
            prev = pre[-1].copy()
            m = canvas[..., 3] > 0
            prev[m] = canvas[m]
            canvas = prev
        fig_mask = np.zeros(canvas.shape[:2], bool)
        if big is not None:
            yy, xx = big[0], big[1] + off
            okm = (xx >= 0) & (xx < W)
            fig_mask[yy[okm], xx[okm]] = True
        pre.append(canvas)
        masks.append(fig_mask if not effect_only else (masks[-1] if masks else fig_mask))
    # the row's ground = lowest solid pixel of its frames: trim below it so
    # every strip stands on the same line in game
    ground = max((int(np.nonzero((f[..., 3] >= 200).any(axis=1))[0].max()) for f in pre if (f[..., 3] >= 200).any()), default=h - 1)
    pre = [f[:ground + 1] for f in pre]
    masks = [m[:ground + 1] for m in masks]
    out = align_frames(pre, masks, reach=14)
    for j in sorted(join):
        out.insert(j, out[j - 1].copy())
    return out


def downscale(f, k):
    im = Image.fromarray(f, "RGBA")
    pm = np.asarray(im).astype(float)
    pm[..., :3] *= pm[..., 3:4] / 255.0
    size = (max(1, round(im.width * k)), max(1, round(im.height * k)))
    ch = [np.asarray(Image.fromarray(pm[..., i].astype(np.uint8)).resize(size, Image.LANCZOS)).astype(float) for i in range(4)]
    al = ch[3]
    col = np.stack(ch[:3], axis=-1) * 255.0 / np.maximum(al, 1)[..., None]
    out = np.zeros(al.shape + (4,), np.uint8)
    out[..., :3] = np.clip(col, 0, 255)
    out[..., 3] = np.where(al < 40, 0, np.where(al > 150, 255, al)).astype(np.uint8)
    return out


# Ogre v3 skin: the artist's leap / rage slam sheets are a deep yellow, the
# others a greener yellow. Every sheet's skin is mapped onto that deep yellow.
OGRE3_SKIN_REF = ("leap_slam", "rage_slam")


def _hsv(f):
    return np.asarray(Image.fromarray(f[..., :3], "RGB").convert("HSV")).astype(float)


def _skin_weight(hsv, alpha):
    # soft band around the skin hues (yellow-green), saturated, opaque
    h = hsv[..., 0] * 360.0 / 255.0
    w = np.clip((h - 28.0) / 6.0, 0, 1) * np.clip((95.0 - h) / 10.0, 0, 1)
    w *= np.clip((hsv[..., 1] - 45.0) / 25.0, 0, 1) * np.clip((hsv[..., 2] - 40.0) / 20.0, 0, 1)
    return w * (alpha > 0)


def _skin_samples(frames):
    hs, ss, vs = [], [], []
    for f in frames:
        hsv = _hsv(f)
        m = _skin_weight(hsv, f[..., 3]) > 0.5
        hs.append(hsv[..., 0][m]); ss.append(hsv[..., 1][m]); vs.append(hsv[..., 2][m])
    return [np.concatenate(x) for x in (hs, ss, vs)]


def ogre3_recolour(rows, ref):
    """Quantile-maps the skin hue / saturation / value of these frames onto `ref`."""
    frames = [f for row in rows for f in row]
    src = _skin_samples(frames)
    qs = np.linspace(0, 100, 33)
    maps = [(np.percentile(a, qs), np.percentile(b, qs)) for a, b in zip(src, ref)]
    out = []
    for row in rows:
        new = []
        for f in row:
            hsv = _hsv(f)
            w = _skin_weight(hsv, f[..., 3])
            res = hsv.copy()
            for c, (sq, rq) in enumerate(maps):
                res[..., c] = np.interp(hsv[..., c], sq, rq)
            res = hsv + (res - hsv) * w[..., None]
            rgb = np.asarray(Image.fromarray(np.clip(res, 0, 255).astype(np.uint8), "HSV").convert("RGB"))
            g = f.copy()
            g[..., :3] = np.where(w[..., None] > 0, rgb, f[..., :3])
            new.append(g)
        out.append(new)
    return out


def crisp(f):
    """Light unsharp mask on the colours (the sheets are soft webp) and a
    clean alpha edge: no half-transparent fringe."""
    from PIL import ImageFilter
    rgb = Image.fromarray(np.ascontiguousarray(f[..., :3]), "RGB").filter(ImageFilter.UnsharpMask(radius=1.2, percent=70, threshold=2))
    out = f.copy()
    out[..., :3] = np.asarray(rgb)
    a = out[..., 3].astype(int)
    out[..., 3] = np.where(a < 60, 0, np.where(a > 150, 255, a)).astype(np.uint8)
    return out


def run_ogre_v3():
    def src(n):
        for ext in ("webp", "png"):
            if os.path.exists(os.path.join(ROOT, f"art/source/ogre_v3_{n}.{ext}")):
                return f"ogre_v3_{n}.{ext}"
        return None
    if not all(src(n) for n in OGRE3):
        return False
    parts = {}
    for name, rows in OGRE3.items():
        img = load_rgb(src(name))
        parts[name] = [ogre3_row(img, *r) for r in rows]
    # scale: idle ogre body height -> OGRE3_HEIGHT
    ys = np.nonzero((parts["basic"][0][0][..., 3] == 255).any(axis=1))[0]
    k = OGRE3_HEIGHT / (ys.max() - ys.min() + 1)
    # full source resolution (sharp at any window size); sprite.cfg scale = k
    small = {n: [[crisp(f) for f in row] for row in rows] for n, rows in parts.items()}
    ref = _skin_samples([f for n in OGRE3_SKIN_REF for row in small[n] for f in row])
    small = {n: rows if n in OGRE3_SKIN_REF else ogre3_recolour(rows, ref) for n, rows in small.items()}
    anims = {
        "idle": small["basic"][0], "walk": small["basic"][1], "hurt": small["basic"][2],
        "club_swing_windup": small["club_b"][0], "club_swing": small["club_b"][1], "club_swing_recovery": small["club_b"][2],
        "ground_slam_windup": small["ground_slam"][0], "ground_slam": small["ground_slam"][1], "ground_slam_recovery": small["ground_slam"][2],
        "charge_windup": small["charge"][0], "charge": small["charge"][1], "charge_recovery": small["charge"][2] + small["charge"][3],
        "rage_slam_windup": small["rage_slam"][0], "rage_slam": small["rage_slam"][1], "rage_slam_recovery": small["rage_slam"][2],
    }
    anims.update({"leap_slam_windup": small["leap_slam"][0], "leap_slam": small["leap_slam"][1],
                  "leap_slam_recovery": small["leap_slam"][2]})
    # trim empty margins shared by all frames, then one cell for everything
    cw = max(f.shape[1] for fr in anims.values() for f in fr)
    ch = max(f.shape[0] for fr in anims.values() for f in fr)
    clear_folder("ogre")
    for name, fr in anims.items():
        save_strip(fr, "ogre", name, (cw + cw % 2, ch), draw_scale=k)
    with open(os.path.join(ART, "sprites/ogre", "sprite.cfg"), "a") as f:
        f.write("\n[fps]\nidle=8\nwalk=14\nhurt=24\n")
    print("ogre v3:", {n: len(f) for n, f in anims.items()}, "cell", cw, ch, "scale %.2f" % k)
    return True


run()
run_skills()
run_anim_skills()
run_bosses()
run_ogre_v2()
run_ogre_v3()
run_lizard_v2()
run_hero_attack()
run_death_reaper()
