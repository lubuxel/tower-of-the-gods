#!/usr/bin/env python3
"""Writes floors/floor_009/floor_009.tscn (Frozen Bastion: defend the Sacred
Flame). Edit the tables, re-run. Waves: entries (scene, count, side, lo, hi,
exact); sides L / R / B (both) / T (top gate)."""
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
out = []


def n(s):
    out.append(s)


def meta(lo=0, hi=3):
    s = ""
    if lo > 0:
        s += f"\nmetadata/min_difficulty = {lo}"
    if hi < 3:
        s += f"\nmetadata/max_difficulty = {hi}"
    return s


FLAME_X = 870
BLOCKS = [  # (name, x, y, w, h, kind)
    ("G", 240, 320, 1260, 40, "stone"),
    ("GateArchL", 290, 200, 80, 16, "stone"),
    ("GateArchR", 1370, 200, 80, 16, "stone"),
    ("P1", 560, 240, 90, 6, "plank"),
    ("P2", 820, 200, 100, 6, "plank"),
    ("P3", 1090, 240, 90, 6, "plank"),
    ("P4", 1180, 170, 70, 6, "plank"),
    ("WallRight", 1500, -60, 16, 420, "stone"),
]
SHELTERS = [(820, 270, 100, 50), (560, 246, 90, 74), (1090, 246, 90, 74)]
SCENES = {
    "wolf": "res://entities/enemies/snow_wolf/snow_wolf.tscn",
    "snuffer": "res://entities/enemies/bastion/snow_snuffer.tscn",
    "sentinel": "res://entities/enemies/frost_crypt/frost_sentinel.tscn",
    "bat": "res://entities/enemies/frost_bat/frost_bat_raider.tscn",
    "shaman": "res://entities/enemies/bastion/frost_shaman.tscn",
}
SIDE = {"L": 0, "R": 1, "B": 2, "T": 3}
# (delay, wave lo, wave hi, [(scene, count, side, lo, hi, exact)])
WAVES = [
    (2.5, 0, 3, [("wolf", 3, "L", 0, 3, False)]),
    (8.0, 0, 3, [("snuffer", 1, "R", 0, 3, True), ("wolf", 2, "R", 0, 3, False)]),
    (8.0, 0, 3, [("sentinel", 1, "L", 0, 3, True), ("snuffer", 1, "L", 0, 3, True), ("wolf", 2, "R", 0, 3, False)]),
    (8.0, 0, 3, [("bat", 3, "T", 1, 3, False), ("snuffer", 1, "R", 0, 3, True)]),
    (8.0, 1, 3, [("wolf", 2, "L", 1, 3, False), ("sentinel", 1, "R", 1, 3, True), ("snuffer", 1, "R", 1, 3, True), ("bat", 2, "T", 1, 3, False)]),
    (8.0, 1, 3, [("snuffer", 2, "B", 1, 3, True), ("sentinel", 1, "L", 1, 3, True), ("wolf", 2, "R", 1, 3, False),
                 ("shaman", 1, "T", 2, 2, True)]),
    (8.0, 3, 3, [("snuffer", 2, "B", 3, 3, False), ("bat", 2, "T", 3, 3, False), ("wolf", 3, "B", 3, 3, False),
                 ("shaman", 1, "T", 3, 3, True)]),
]

ext = ['[ext_resource type="PackedScene" path="res://floors/base/base_floor.tscn" id="base"]',
       '[ext_resource type="Script" path="res://floors/base/terrain_block.gd" id="block"]',
       '[ext_resource type="Script" path="res://entities/interactables/bastion/sacred_flame.gd" id="flame"]',
       '[ext_resource type="Script" path="res://entities/interactables/bastion/ice_wall_lever.gd" id="lever"]',
       '[ext_resource type="Script" path="res://entities/interactables/bastion/frost_trap.gd" id="trap"]',
       '[ext_resource type="Script" path="res://entities/interactables/bastion/gate_marker.gd" id="marker"]',
       '[ext_resource type="Script" path="res://entities/hazards/blizzard.gd" id="blizzard"]',
       '[ext_resource type="Script" path="res://entities/hazards/shelter.gd" id="shelter"]',
       '[ext_resource type="Script" path="res://entities/hazards/enemy_spawner.gd" id="spawner"]',
       '[ext_resource type="Script" path="res://systems/light/cold_darkness.gd" id="dark"]',
       '[ext_resource type="Script" path="res://floors/floor_006/ice_shaft_background.gd" id="bg"]',
       '[ext_resource type="Script" path="res://floors/base/objectives/wave_objective.gd" id="waveobj"]',
       '[ext_resource type="Script" path="res://core/resources/wave_data.gd" id="wavedata"]',
       '[ext_resource type="Script" path="res://core/resources/wave_entry.gd" id="waveentry"]',
       '[ext_resource type="PackedScene" path="res://entities/enemies/frost_crypt/frost_wraith.tscn" id="wraith"]',
       '[ext_resource type="Script" path="res://entities/interactables/chest/chest.gd" id="chest"]']
for k, path in SCENES.items():
    ext.append(f'[ext_resource type="PackedScene" path="{path}" id="{k}"]')
n("[gd_scene format=3]\n\n" + "\n".join(ext) + "\n")
# wave sub-resources
wave_ids = []
for wi, (delay, wlo, whi, entries) in enumerate(WAVES):
    eids = []
    for ei, (sc, cnt, side, lo, hi, exact) in enumerate(entries):
        eid = f"w{wi}e{ei}"
        eids.append(eid)
        n(f'''[sub_resource type="Resource" id="{eid}"]
script = ExtResource("waveentry")
scene = ExtResource("{sc}")
count = {cnt}
side = {SIDE[side]}
min_difficulty = {lo}
max_difficulty = {hi}
exact = {"true" if exact else "false"}
''')
    wid = f"w{wi}"
    wave_ids.append(wid)
    n(f'''[sub_resource type="Resource" id="{wid}"]
script = ExtResource("wavedata")
entries = Array[ExtResource("waveentry")]([{", ".join(f'SubResource("{e}")' for e in eids)}])
delay = {delay}
min_difficulty = {wlo}
max_difficulty = {whi}
''')
n('''[node name="Floor009" instance=ExtResource("base")]
room_size = Vector2(1500, 360)
room_top = -60.0

[node name="Background" parent="."]
visible = false

[node name="Parallax" parent="."]
visible = false

[node name="Fortress" type="Node2D" parent="."]
script = ExtResource("bg")
area = Rect2(-200, -260, 1900, 760)

[node name="ColdDarkness" type="Node2D" parent="."]
script = ExtResource("dark")
active = false

[node name="CampGround" parent="World"]
frosty = true
''')
for name, x, y, w, h, kind in BLOCKS:
    n(f'''[node name="{name}" type="StaticBody2D" parent="World"]
script = ExtResource("block")
position = Vector2({x}, {y})
size = Vector2({w}, {h})''')
    n('color = Color(0.42, 0.35, 0.56, 1)\none_way = true' if kind == "plank" else 'color = Color(0.36, 0.42, 0.58, 1)\nfrosty = true')
    n('')
n(f'''[node name="SacredFlame" type="Node2D" parent="."]
script = ExtResource("flame")
position = Vector2({FLAME_X}, 320)

[node name="Hazards" type="Node2D" parent="."]

[node name="LeverL" type="Area2D" parent="Hazards"]
script = ExtResource("lever")
position = Vector2(430, 320)
wall_at = Vector2(-60, 0)

[node name="LeverR" type="Area2D" parent="Hazards"]
script = ExtResource("lever")
position = Vector2(1310, 320)
wall_at = Vector2(60, 0)

[node name="TrapL" type="Node2D" parent="Hazards"]
script = ExtResource("trap")
position = Vector2(470, 320)

[node name="TrapR" type="Node2D" parent="Hazards"]
script = ExtResource("trap")
position = Vector2(1270, 320)

[node name="MarkerL" type="Node2D" parent="Hazards"]
script = ExtResource("marker")
position = Vector2(330, 216)
side = 0
waves = NodePath("../../Objectives/Waves")

[node name="MarkerR" type="Node2D" parent="Hazards"]
script = ExtResource("marker")
position = Vector2(1410, 216)
side = 1
waves = NodePath("../../Objectives/Waves")

[node name="MarkerT" type="Node2D" parent="Hazards"]
script = ExtResource("marker")
position = Vector2({FLAME_X}, -50)
side = 3
waves = NodePath("../../Objectives/Waves"){meta(1)}

[node name="Storm" type="Node2D" parent="Hazards"]
script = ExtResource("blizzard")
x_from = 240.0
x_to = 1500.0
waves = NodePath("../../Objectives/Waves")
on_waves = Array[int]([4, 6])

[node name="Wraiths" type="Node2D" parent="Hazards"]
script = ExtResource("spawner")
position = Vector2(240, -60)
scene = ExtResource("wraith")
area = Vector2(1260, 400)
interval = 4.0
only_dark_group = &"sacred_flame"
''')
for i, (x, y, w, h) in enumerate(SHELTERS):
    n(f'''[node name="Shelter{i}" type="Node2D" parent="Hazards"]
script = ExtResource("shelter")
position = Vector2({x}, {y})
size = Vector2({w}, {h})
''')
n(f'''[node name="Chest0" type="Area2D" parent="."]
script = ExtResource("chest")
position = Vector2(1215, 170)

[node name="Waves" type="Node" parent="Objectives"]
script = ExtResource("waveobj")
waves = Array[ExtResource("wavedata")]([{", ".join(f'SubResource("{w}")' for w in wave_ids)}])
spawn_left = Vector2(320, 300)
spawn_right = Vector2(1420, 300)
spawn_top = Vector2({FLAME_X}, -30)
''')
os.makedirs(os.path.join(ROOT, "floors/floor_009"), exist_ok=True)
open(os.path.join(ROOT, "floors/floor_009/floor_009.tscn"), "w").write("\n".join(out))
print("ok")
