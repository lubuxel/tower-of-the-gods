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


def scale(rgba, k):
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


def save(img, path, cell=None, origin=None):
    full = os.path.join(ART, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    img.save(full)
    if cell and (cell[0] != cell[1] or origin):
        cfg = os.path.join(os.path.dirname(full), "sprite.cfg")
        ox, oy = origin or (cell[0] // 2, cell[1])
        open(cfg, "w").write(f"[sheet]\ncell_w={cell[0]}\ncell_h={cell[1]}\norigin_x={ox}\norigin_y={oy}\n")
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
        s = strip(fr, PLAYER_CELL)
        save(s, f"sprites/player/{anim}.png", PLAYER_CELL, (64, 64))
        previews.append((f"player/{anim} ({len(fr)})", s))
    # weapon attacks: all frames of the row = one strip used for every combo hit
    for wname, box in WEAPON_ROWS.items():
        fr = frames_of(box, PK)
        s = strip(fr, PLAYER_CELL)
        save(s, f"sprites/player/attack_{wname}.png", PLAYER_CELL, (64, 64))
        previews.append((f"attack_{wname} ({len(fr)})", s))
        if wname == "longsword":
            save(s, "sprites/player/attack.png", PLAYER_CELL, (64, 64))  # generic fallback
        if wname == "sword_shield":
            pass
    # the block pose with a shield also for the great shield
    # enemies from the roster (single pose = idle)
    for eid, (box, k, cell) in ROSTER.items():
        fr = frames_of(box, k, min_gap=6)
        f = max(fr, key=lambda a: a.shape[0] * a.shape[1])
        s = strip([f], cell)
        save(s, f"sprites/{eid}/idle.png", cell, (cell[0] // 2, cell[1]))
        previews.append((f"{eid}/idle", s))
    # Ogre sequences (scale so the ogre is ~46 px tall)
    # frames given one by one (effects join them together in the sheet)
    club = [scale(trim(cutout(b)), 0.95) for b in [(955, 146, 1027, 226), (1050, 146, 1107, 226), (1120, 146, 1242, 226), (1248, 146, 1317, 226)]]
    slam = [scale(trim(cutout(b)), 0.95) for b in [(958, 268, 1035, 331), (1050, 262, 1102, 331), (1115, 270, 1235, 331), (1238, 268, 1310, 331)]]
    cell = (128, 96)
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
    cell = (192, 96)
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
        f = scale(f, height / f.shape[0])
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


run()
run_skills()
run_anim_skills()
