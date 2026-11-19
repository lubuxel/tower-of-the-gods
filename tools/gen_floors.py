#!/usr/bin/env python3
"""Builds floor scenes 1-5 from compact tables (re-run after editing).
Scenes inherit floors/base/base_floor.tscn; you can also edit them in Godot."""
import os
ROOT = os.path.join(os.path.dirname(__file__), "..")
EXT = {
 "base": ('PackedScene', "res://floors/base/base_floor.tscn"),
 "block": ('Script', "res://floors/base/terrain_block.gd"),
 "spikes": ('Script', "res://entities/hazards/spikes.gd"),
 "fall": ('Script', "res://entities/hazards/fall_zone.gd"),
 "mover": ('Script', "res://entities/hazards/moving_platform.gd"),
 "spawner": ('Script', "res://entities/hazards/projectile_spawner.gd"),
 "exit": ('Script', "res://entities/interactables/exit_portal/exit_portal.gd"),
 "reach": ('Script', "res://floors/base/objectives/reach_exit_objective.gd"),
 "arrow": ('PackedScene', "res://entities/projectiles/arrow.tscn"),
 "parrow": ('PackedScene', "res://entities/projectiles/poison_arrow.tscn"),
 "poison": ('Resource', "res://data/status_effects/arrow_poison.tres"),
 "kill": ('Script', "res://floors/base/objectives/kill_targets_objective.gd"),
 "ogre": ('PackedScene', "res://entities/enemies/ogre/ogre.tscn"),
 "waveobj": ('Script', "res://floors/base/objectives/wave_objective.gd"),
 "wavedata": ('Script', "res://core/resources/wave_data.gd"),
 "waveentry": ('Script', "res://core/resources/wave_entry.gd"),
 "warrior": ('PackedScene', "res://entities/enemies/goblin/goblin_warrior.tscn"),
 "archer": ('PackedScene', "res://entities/enemies/goblin/goblin_archer.tscn"),
 "mage": ('PackedScene', "res://entities/enemies/goblin/goblin_mage.tscn"),
 "lizard": ('PackedScene', "res://entities/enemies/lizard/lizard_king.tscn"),
 "chest": ('Script', "res://entities/interactables/chest/chest.gd"),
}
SIDES = {"L": 0, "R": 1, "B": 2}
PLAT = "Color(0.42, 0.35, 0.56, 1)"

def scene(name, room, blocks, spikes, falls, movers, spawners, exit_x=None, exit_y=320, plats=(), enemies=(), waves=None, chests=()):
    """waves: dict(left=(x, y), right=(x, y), list=[(delay, min_diff, [(kind, count, side, min_diff), ...]), ...])"""
    out = ['[gd_scene format=3]', '']
    for k, (t, p) in EXT.items():
        out.append(f'[ext_resource type="{t}" path="{p}" id="{k}"]')
    out.append('')
    wave_ids = []
    if waves:
        for wi, (delay, wmin, entries) in enumerate(waves["list"]):
            eids = []
            for ei, (kind, count, side, emin) in enumerate(entries):
                eid = f"w{wi}e{ei}"; eids.append(eid)
                out += [f'[sub_resource type="Resource" id="{eid}"]', 'script = ExtResource("waveentry")', f'scene = ExtResource("{kind}")',
                        f'count = {count}', f'side = {SIDES[side]}', f'min_difficulty = {emin}', '']
            wid = f"w{wi}"; wave_ids.append(wid)
            out += [f'[sub_resource type="Resource" id="{wid}"]', 'script = ExtResource("wavedata")',
                    'entries = Array[ExtResource("waveentry")]([%s])' % ", ".join(f'SubResource("{e}")' for e in eids),
                    f'delay = {float(delay)}', f'min_difficulty = {wmin}', '']
    out += [f'[node name="{name}" instance=ExtResource("base")]', f'room_size = Vector2({room}, 360)', '']
    def node(n, typ, parent, script, props):
        out.append(f'[node name="{n}" type="{typ}" parent="{parent}"]')
        if script: out.append(f'script = ExtResource("{script}")')
        out.extend(props); out.append('')
    for i, (x, y, w, h) in enumerate(blocks):
        node(f"Block{i}", "StaticBody2D", "World", "block", [f'position = Vector2({x}, {y})', f'size = Vector2({w}, {h})'])
    for i, (x, y, w) in enumerate(plats):
        node(f"Plat{i}", "StaticBody2D", "World", "block", [f'position = Vector2({x}, {y})', f'size = Vector2({w}, 6)', f'color = {PLAT}', 'one_way = true'])
    node("WallRight", "StaticBody2D", "World", "block", [f'position = Vector2({room}, -200)', 'size = Vector2(16, 560)'])
    out.append('[node name="Hazards" type="Node2D" parent="."]'); out.append('')
    for i, (x, w) in enumerate(spikes):
        node(f"Spikes{i}", "Area2D", "Hazards", "spikes", [f'position = Vector2({x}, 320)', f'width = {w}.0'])
    for i, (x, w) in enumerate(falls):
        node(f"Pit{i}", "Area2D", "Hazards", "fall", [f'position = Vector2({x}, 372)', f'size = Vector2({w}, 40)'])
    for i, (x, y, w, tx, ty, spd) in enumerate(movers):
        node(f"Mover{i}", "AnimatableBody2D", "Hazards", "mover", [f'position = Vector2({x}, {y})', f'size = Vector2({w}, 8)', f'travel = Vector2({tx}, {ty})', f'speed = {spd}.0'])
    for s in spawners:
        props = [f'projectile_scene = ExtResource("{s.get("proj","arrow")}")']
        if s.get("poison"): props.append('status_effect = ExtResource("poison")')
        for k in ("anchor", "aim", "burst", "min_difficulty"):
            if k in s: props.append(f'{k} = {s[k]}')
        for k in ("speed", "interval", "start_delay", "damage", "burst_spread_deg", "interval_jitter"):
            if k in s: props.append(f'{k} = {float(s[k])}')
        if "offset" in s: props.append('offset = Vector2(%s, %s)' % s["offset"])
        if "jitter" in s: props.append('offset_jitter = Vector2(%s, %s)' % s["jitter"])
        if "dir" in s: props.append('direction = Vector2(%s, %s)' % s["dir"])
        if "heights" in s: props.append('heights = Array[float]([%s])' % ", ".join(f"{h}.0" for h in s["heights"]))
        node(s["name"], "Node2D", "Hazards", "spawner", props)
    for i, (kind, x, y) in enumerate(enemies):
        out += [f'[node name="{kind.capitalize()}{i}" parent="Enemies" groups=["floor_target"] instance=ExtResource("{kind}")]', f'position = Vector2({x}, {y})', '']
    if enemies:
        out += ['[node name="KillTargets" type="Node" parent="Objectives"]', 'script = ExtResource("kill")', '']
    for i, (x, y) in enumerate(chests):
        node(f"Chest{i}", "Area2D", ".", "chest", [f'position = Vector2({x}, {y})'])
    if waves:
        out += ['[node name="Waves" type="Node" parent="Objectives"]', 'script = ExtResource("waveobj")',
                'waves = Array[ExtResource("wavedata")]([%s])' % ", ".join(f'SubResource("{w}")' for w in wave_ids),
                'spawn_left = Vector2(%s, %s)' % waves["left"], 'spawn_right = Vector2(%s, %s)' % waves["right"], '']
    if exit_x is not None:
        node("ExitPortal", "Area2D", ".", "exit", [f'position = Vector2({exit_x}, {exit_y})'])
        out += ['[node name="ReachExit" type="Node" parent="Objectives" node_paths=PackedStringArray("exit_zone")]',
                'script = ExtResource("reach")', 'exit_zone = NodePath("../../ExitPortal")', '']
    return "\n".join(out)

LOW, HIGH = -5, -17   # arrow heights: jump over / crouch under
# ---------------------------------------------------------------- Floor 1
f1 = scene("Floor001", 2600,
    blocks=[(240, 320, 1240, 40), (1480, 350, 60, 10), (1540, 320, 1060, 40),
            (520, 296, 16, 24), (800, 240, 140, 63), (1100, 300, 100, 20), (1200, 280, 100, 40),
            (1300, 300, 80, 20), (2000, 296, 16, 24), (2200, 240, 110, 63)],
    plats=[(1650, 272, 60), (1760, 240, 60)],
    spikes=[], falls=[], movers=[],
    spawners=[
        dict(name="ArrowLeft", offset=(-320, 0), heights=[LOW, HIGH], dir=(1, 0), speed=170, interval=2.4, start_delay=1.0),
        dict(name="ArrowRight", offset=(320, 0), heights=[LOW, HIGH], dir=(-1, 0), speed=170, interval=2.7, start_delay=2.2),
        dict(name="ArrowTop", offset=(0, -210), jitter=(120, 0), aim=1, speed=160, interval=3.0, start_delay=3.0, min_difficulty=1),
        dict(name="ArrowDiagLeft", offset=(-250, -190), aim=1, speed=170, interval=3.4, start_delay=4.0, min_difficulty=2),
        dict(name="ArrowDiagRight", offset=(250, -190), aim=1, speed=170, interval=3.6, start_delay=5.0, min_difficulty=2),
        dict(name="VolleyRight", offset=(320, 0), heights=[LOW, HIGH], dir=(-1, 0), speed=190, interval=4.2, burst=3, burst_spread_deg=14, start_delay=6.0, min_difficulty=3),
    ],
    exit_x=2540, chests=[(1790, 240)])
# ---------------------------------------------------------------- Floor 2
f2 = scene("Floor002", 2800,
    blocks=[(240, 320, 380, 40), (700, 320, 260, 40), (860, 290, 100, 30), (1240, 320, 340, 40),
            (1580, 200, 320, 160), (2200, 320, 600, 40)],
    plats=[(1505, 262, 50)],
    spikes=[(420, 40), (1320, 48), (1440, 32), (2300, 40)],
    falls=[(620, 80), (960, 280), (1900, 300)],
    movers=[(990, 290, 56, 170, 0, 50), (1925, 225, 48, 0, 70, 40), (2050, 270, 52, 90, 0, 55)],
    spawners=[
        dict(name="PoisonLeft", proj="parrow", poison=True, offset=(-320, 0), heights=[LOW, HIGH], dir=(1, 0), speed=160, interval=3.2, damage=6, start_delay=1.5),
        dict(name="PoisonRight", proj="parrow", poison=True, offset=(320, 0), heights=[LOW, HIGH], dir=(-1, 0), speed=160, interval=3.6, damage=6, start_delay=3.0),
        dict(name="PoisonTop", proj="parrow", poison=True, offset=(0, -210), jitter=(110, 0), aim=1, speed=150, interval=3.8, damage=6, start_delay=4.0, min_difficulty=1),
        dict(name="PoisonDiag", proj="parrow", poison=True, offset=(-240, -190), aim=1, speed=160, interval=4.2, damage=6, start_delay=5.0, min_difficulty=2),
        dict(name="PoisonVolley", proj="parrow", poison=True, offset=(320, 0), heights=[LOW, HIGH], dir=(-1, 0), speed=180, interval=5.0, burst=3, burst_spread_deg=12, damage=6, start_delay=6.0, min_difficulty=3),
    ],
    exit_x=2740, chests=[(1530, 262)])
# ---------------------------------------------------------------- Floor 3
f3 = scene("Floor003", 1200,
    blocks=[(240, 320, 960, 40)],
    plats=[(420, 250, 70), (690, 222, 90), (960, 250, 70)],
    spikes=[], falls=[], movers=[], spawners=[],
    enemies=[("ogre", 860, 318)], chests=[(735, 222)])
# ---------------------------------------------------------------- Floor 4
# Goblin warband: waves of warriors / archers / mages. Counts are for Normal
# and scale with the difficulty (spawn_count_mult); wave 4 is Hard+ only.
f4 = scene("Floor004", 1440,
    # Flat ground on purpose: steps would stop the goblins and make it too easy.
    blocks=[(240, 320, 1200, 40)],
    plats=[(380, 250, 80), (660, 220, 120), (980, 250, 80), (1250, 230, 90)],
    spikes=[], falls=[], movers=[], spawners=[], chests=[(720, 220)],
    waves=dict(left=(330, 280), right=(1380, 280), list=[
        (1.0, 0, [("warrior", 2, "R", 0)]),
        (2.0, 0, [("warrior", 2, "R", 0), ("archer", 2, "L", 0)]),
        (2.0, 0, [("warrior", 2, "B", 0), ("archer", 1, "R", 0), ("mage", 1, "R", 0), ("mage", 1, "L", 1)]),
        (2.5, 2, [("warrior", 3, "B", 0), ("archer", 2, "B", 0), ("mage", 2, "B", 0)]),
    ]))
os.makedirs(os.path.join(ROOT, "floors/floor_004"), exist_ok=True)
open(os.path.join(ROOT, "floors/floor_004/floor_004.tscn"), "w").write(f4)
# ---------------------------------------------------------------- Floor 5
# Lizard King arena: wide, with platforms to jump the tail sweep / leave the rain.
f5 = scene("Floor005", 1360,
    blocks=[(240, 320, 1120, 40)],
    plats=[(400, 252, 80), (600, 214, 90), (820, 252, 80), (1040, 214, 90), (1220, 252, 80)],
    spikes=[], falls=[], movers=[], spawners=[],
    enemies=[("lizard", 1050, 318)], chests=[(645, 214)])
os.makedirs(os.path.join(ROOT, "floors/floor_005"), exist_ok=True)
open(os.path.join(ROOT, "floors/floor_005/floor_005.tscn"), "w").write(f5)
open(os.path.join(ROOT, "floors/floor_003/floor_003.tscn"), "w").write(f3)
open(os.path.join(ROOT, "floors/floor_001/floor_001.tscn"), "w").write(f1)
open(os.path.join(ROOT, "floors/floor_002/floor_002.tscn"), "w").write(f2)
print("ok")
