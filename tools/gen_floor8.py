#!/usr/bin/env python3
"""Writes floors/floor_008/floor_008.tscn (Frozen Lake layout). Edit the
tables, re-run. `lo` / `hi` = only from / up to that difficulty (0 Easy .. 3 Hell)."""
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


SLOPE_X, SLOPE_Y, SLOPE_LEN, SLOPE_DROP = 2520, 120, 700, 180


def slope_y(x):
    return SLOPE_Y + (x - SLOPE_X) * SLOPE_DROP / SLOPE_LEN


# (name, x, y, w, h, kind)
BLOCKS = [
    ("G0", 240, 320, 260, 40, "stone"),
    ("I1", 700, 312, 80, 48, "stone"),
    ("I2", 1080, 312, 240, 48, "stone"),
    ("I3", 1720, 312, 100, 48, "stone"),
    ("Bridge", 1820, 300, 300, 12, "stone"),
    ("I4", 2220, 312, 100, 48, "stone"),
    ("G1", 2320, 320, 200, 40, "stone"),
    ("K1", 2330, 265, 60, 6, "plank"),
    ("K2", 2420, 215, 60, 6, "plank"),
    ("K3", 2330, 165, 60, 6, "plank"),
    ("K4", 2400, 120, 120, 20, "stone"),
    ("Pillar1", 2780, 130, 18, 38, "ice"),
    ("Pillar2", 3060, 200, 18, 41, "ice"),
    ("U1", 2680, 100, 90, 6, "plank"),
    ("U2", 2860, 120, 90, 6, "plank"),
    ("G2", 3220, 300, 1100, 60, "stone"),
    ("G3", 4320, 300, 600, 60, "stone"),
    ("WallRight", 4920, -60, 16, 420, "stone"),
]
# (name, x, w, travel_x, speed)
FLOES = [("F1", 520, 60, 0, 0), ("F2", 610, 70, 0, 0), ("F3", 800, 70, 90, 35), ("F4", 980, 80, 0, 0),
         ("F5", 1340, 70, 100, 40), ("F6", 1530, 60, 0, 0), ("F7", 1610, 70, 30, 25), ("F8", 2140, 60, 0, 0)]
HOLES = [("Hole0", 900, 0), ("Hole1", 1330, 0), ("Hole2", 1600, 1), ("Hole3", 1690, 1), ("Hole4", 2130, 2), ("Hole5", 2205, 3)]
# shelters on the plateau: 4 / 3 / 3 / 2
SHELTERS = [("Shelter0", 3380, 0, 3), ("Shelter1", 3640, 0, 2), ("Shelter2", 3900, 0, 3), ("Shelter3", 4140, 0, 0)]
COLUMNS = [4460, 4620, 4780]
# wolf packs: 2x2 / 3x2 / 3x3 / 4x3
WOLVES = [("Wolf1a", 1140, 310, 0), ("Wolf1b", 1250, 310, 0), ("Wolf1c", 1195, 310, 2),
          ("Wolf2a", 3520, 298, 0), ("Wolf2b", 3600, 298, 0), ("Wolf2c", 3560, 298, 2),
          ("Wolf3a", 3980, 298, 1), ("Wolf3b", 4060, 298, 1), ("Wolf3c", 4020, 298, 2),
          ("Wolf4a", 4440, 298, 3), ("Wolf4b", 4520, 298, 3), ("Wolf4c", 4480, 298, 3)]
SENTINELS = [("Sentinel0", 1960, 298, 0), ("Sentinel1", 2060, 298, 2)]
BATS = [("Bat0", 3700, 200, 1), ("Bat1", 4000, 190, 2)]
SPIKES = [("Spike1", 2630, 28, 0), ("Spike2", 2910, 28, 0), ("Spike3", 3140, 24, 3)]

n('''[gd_scene format=3]

[ext_resource type="PackedScene" path="res://floors/base/base_floor.tscn" id="base"]
[ext_resource type="Script" path="res://floors/base/terrain_block.gd" id="block"]
[ext_resource type="Script" path="res://entities/hazards/ice_floe.gd" id="floe"]
[ext_resource type="Script" path="res://entities/hazards/freezing_water.gd" id="water"]
[ext_resource type="Script" path="res://entities/hazards/slope_block.gd" id="slope"]
[ext_resource type="Script" path="res://entities/hazards/slide_zone.gd" id="slide"]
[ext_resource type="Script" path="res://entities/hazards/spikes.gd" id="spikes"]
[ext_resource type="Script" path="res://entities/hazards/blizzard.gd" id="blizzard"]
[ext_resource type="Script" path="res://entities/hazards/shelter.gd" id="shelter"]
[ext_resource type="Script" path="res://entities/hazards/ice_pike_hole.gd" id="hole"]
[ext_resource type="Script" path="res://floors/floor_008/frozen_lake_background.gd" id="bg"]
[ext_resource type="Script" path="res://entities/interactables/exit_portal/exit_portal.gd" id="exit"]
[ext_resource type="Script" path="res://floors/base/objectives/reach_exit_objective.gd" id="reach"]
[ext_resource type="Script" path="res://floors/base/objectives/kill_targets_objective.gd" id="kill"]
[ext_resource type="PackedScene" path="res://entities/enemies/snow_wolf/snow_wolf.tscn" id="wolf"]
[ext_resource type="PackedScene" path="res://entities/enemies/snow_wolf/frost_alpha.tscn" id="alpha"]
[ext_resource type="PackedScene" path="res://entities/enemies/frost_crypt/frost_sentinel.tscn" id="sentinel"]
[ext_resource type="PackedScene" path="res://entities/enemies/frost_bat/frost_bat.tscn" id="bat"]
[ext_resource type="Script" path="res://entities/interactables/chest/chest.gd" id="chest"]

[node name="Floor008" instance=ExtResource("base")]
room_size = Vector2(4920, 360)
room_top = -40.0

[node name="Background" parent="."]
visible = false

[node name="Parallax" parent="."]
visible = false

[node name="Lake" type="Node2D" parent="."]
script = ExtResource("bg")

[node name="CampGround" parent="World"]
frosty = true
''')
for name, x, y, w, h, kind in BLOCKS:
    n(f'''[node name="{name}" type="StaticBody2D" parent="World"]
script = ExtResource("block")
position = Vector2({x}, {y})
size = Vector2({w}, {h})''')
    if kind == "plank":
        n('color = Color(0.42, 0.35, 0.56, 1)\none_way = true')
    elif kind == "ice":
        n('icy = true')
    else:
        n('color = Color(0.36, 0.42, 0.58, 1)\nfrosty = true')
    n('')
n(f'''[node name="Slope" type="StaticBody2D" parent="World"]
script = ExtResource("slope")
position = Vector2({SLOPE_X}, {SLOPE_Y})
length = {SLOPE_LEN}.0
drop = {SLOPE_DROP}.0
''')
# shelter roofs + wind walls (the storm blows from the right)
for name, x, lo, hi in SHELTERS:
    n(f'''[node name="{name}Roof" type="StaticBody2D" parent="World"]
script = ExtResource("block")
position = Vector2({x}, 236)
size = Vector2(90, 12)
color = Color(0.36, 0.42, 0.58, 1)
frosty = true{meta(lo, hi)}

[node name="{name}Wall" type="StaticBody2D" parent="World"]
script = ExtResource("block")
position = Vector2({x + 80}, 248)
size = Vector2(10, 30)
color = Color(0.36, 0.42, 0.58, 1)
frosty = true{meta(lo, hi)}
''')
for i, x in enumerate(COLUMNS):
    n(f'''[node name="Column{i}" type="StaticBody2D" parent="World"]
script = ExtResource("block")
position = Vector2({x}, 240)
size = Vector2(14, 60)
icy = true
''')
for name, x, w, tx, sp in FLOES:
    n(f'''[node name="{name}" type="AnimatableBody2D" parent="World"]
script = ExtResource("floe")
position = Vector2({x}, 316)
size = Vector2({w}, 10)
travel = Vector2({tx}, 0)
speed = {sp}.0
''')
n('[node name="Hazards" type="Node2D" parent="."]\n')
n('''[node name="Water" type="Area2D" parent="Hazards"]
script = ExtResource("water")
position = Vector2(500, 326)
size = Vector2(1800, 40)
''')
for name, x, lo in HOLES:
    n(f'''[node name="{name}" type="Node2D" parent="Hazards"]
script = ExtResource("hole")
position = Vector2({x}, 326){meta(lo)}
''')
n(f'''[node name="Slide" type="Node2D" parent="Hazards"]
script = ExtResource("slide")
position = Vector2({SLOPE_X}, -40)
size = Vector2({SLOPE_LEN}, 360)
''')
for name, x, w, lo in SPIKES:
    n(f'''[node name="{name}" type="Area2D" parent="Hazards"]
script = ExtResource("spikes")
position = Vector2({x}, {slope_y(x + w / 2) - 1:.0f})
width = {w}.0{meta(lo)}
''')
n('''[node name="Blizzard" type="Node2D" parent="Hazards"]
script = ExtResource("blizzard")
x_from = 3220.0
x_to = 4320.0

[node name="ArenaBlizzard" type="Node2D" parent="Hazards" groups=["arena_blizzard"]]
script = ExtResource("blizzard")
x_from = 4320.0
x_to = 4920.0
enabled = false
metadata/min_difficulty = 2
''')
for name, x, lo, hi in SHELTERS:
    n(f'''[node name="{name}" type="Node2D" parent="Hazards"]
script = ExtResource("shelter")
position = Vector2({x}, 248)
size = Vector2(80, 52){meta(lo, hi)}
''')
for i, x in enumerate(COLUMNS):
    n(f'''[node name="ColumnShelter{i}" type="Node2D" parent="Hazards"]
script = ExtResource("shelter")
position = Vector2({x - 30}, 240)
size = Vector2(30, 60)
''')
for name, x, y, lo in WOLVES:
    n(f'''[node name="{name}" parent="Enemies" instance=ExtResource("wolf")]
position = Vector2({x}, {y}){meta(lo)}
''')
for name, x, y, lo in SENTINELS:
    n(f'''[node name="{name}" parent="Enemies" instance=ExtResource("sentinel")]
position = Vector2({x}, {y}){meta(lo)}
''')
for name, x, y, lo in BATS:
    n(f'''[node name="{name}" parent="Enemies" instance=ExtResource("bat")]
position = Vector2({x}, {y}){meta(lo)}
''')
n(f'''[node name="FrostAlpha" parent="Enemies" groups=["floor_target"] instance=ExtResource("alpha")]
position = Vector2(4720, 298){meta(2)}

[node name="Chest0" type="Area2D" parent="."]
script = ExtResource("chest")
position = Vector2(2905, 120)

[node name="ExitPortal" type="Area2D" parent="."]
script = ExtResource("exit")
position = Vector2(4880, 300)
lock_group = &"floor_target"
lock_min_difficulty = 2

[node name="ReachExit" type="Node" parent="Objectives" node_paths=PackedStringArray("exit_zone")]
script = ExtResource("reach")
exit_zone = NodePath("../../ExitPortal")

[node name="KillTargets" type="Node" parent="Objectives"]
script = ExtResource("kill"){meta(2)}
''')
os.makedirs(os.path.join(ROOT, "floors/floor_008"), exist_ok=True)
open(os.path.join(ROOT, "floors/floor_008/floor_008.tscn"), "w").write("\n".join(out))
print("ok")
