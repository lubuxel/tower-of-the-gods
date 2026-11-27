#!/usr/bin/env python3
"""Writes floors/floor_007/floor_007.tscn (Frozen Crypt layout). Edit the
tables, re-run. Nodes with `lo` / `hi` only exist from / up to that
difficulty (0 Easy .. 3 Hell)."""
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


# (name, x, y, w, h, kind)  kind: stone / plank / crack / wall
BLOCKS = [
    # 1. entrance hall
    ("G0", 240, 320, 460, 40, "stone"),
    ("LeftMass", 240, -800, 360, 900, "wall"),
    ("HallWall", 600, 100, 100, 100, "wall"),
    ("P1", 380, 262, 70, 6, "plank"),
    ("P2", 520, 214, 70, 6, "plank"),
    # 2. crypt corridor (pit in the dark at 900..980)
    ("G1", 700, 320, 200, 40, "stone"),
    ("G2", 980, 320, 740, 40, "stone"),
    ("CorrCeilA", 700, 200, 800, 20, "stone"),
    ("CorrCeilB", 1560, 200, 140, 20, "stone"),
    ("GapPlank", 1505, 262, 50, 6, "plank"),
    ("AlcoveCeil", 1300, 60, 400, 20, "stone"),
    # 3. shaft of cracking ice
    ("ShaftWallL", 1700, -360, 20, 560, "wall"),
    ("G3", 1720, 320, 320, 40, "stone"),
    ("C1", 1880, 262, 70, 8, "crack"),
    ("C2", 1760, 205, 70, 8, "crack"),
    ("C3", 1920, 150, 70, 8, "crack"),
    ("C4", 1780, 95, 80, 10, "stone"),
    ("C5", 1940, 40, 70, 8, "crack"),
    ("C6", 1790, -15, 70, 8, "crack"),
    ("C7", 1930, -70, 70, 6, "plank"),
    ("C8", 1780, -125, 70, 8, "crack"),
    ("C9", 1920, -180, 70, 8, "crack"),
    ("C10", 1790, -235, 70, 6, "plank"),
    ("C11", 1930, -290, 70, 8, "crack"),
    ("C12", 1800, -345, 80, 8, "crack"),
    ("ShaftCeil", 1720, -440, 320, 20, "stone"),
    # 4. bell tower
    ("TowerFloor", 600, -380, 1120, 20, "stone"),
    ("T1", 1400, -440, 80, 6, "plank"),
    ("T2", 1220, -495, 90, 8, "crack"),
    ("T3", 1000, -555, 140, 14, "stone"),
    ("T4", 830, -610, 70, 6, "plank"),
    ("T5", 600, -665, 180, 14, "stone"),
    ("TowerCeil", 600, -820, 1440, 20, "stone"),
    ("WallRight", 2040, -820, 16, 1180, "wall"),
]
# braziers on the way (cold, light them by touching): 5 / 4 / 3 / 2
BRAZIERS = [("BrazierA", 560, 320, 0, 3), ("BrazierB", 1815, 95, 0, 3), ("BrazierC", 1250, 320, 0, 2),
            ("BrazierD", 1150, -380, 0, 1), ("BrazierE", 850, 320, 0, 0)]
BEACONS = [("Beacon1", 1560, -380), ("Beacon2", 1060, -555), ("Beacon3", 680, -665)]
# (name, x, y, drop)
LANTERNS = [("Lantern0", 400, 100, 40), ("Lantern1", 940, 220, 26), ("Lantern2", 1200, 220, 26),
            ("Lantern3", 1400, 220, 26), ("Lantern4", 1450, -820, 370), ("Lantern5", 900, -820, 240)]
SENTINELS = [("Sentinel0", 1050, 318, 0), ("Sentinel1", 1450, 318, 1), ("Sentinel2", 1300, -382, 2), ("Sentinel3", 900, -382, 3)]
WRAITHS = [("Wraith0", 1150, 260, 0), ("Wraith1", 1350, 260, 1), ("Wraith2", 800, 260, 2), ("Wraith3", 1600, 260, 3)]
BATS = [("Bat0", 1860, 120, 0), ("Bat1", 1860, -200, 2)]

n('''[gd_scene format=3]

[ext_resource type="PackedScene" path="res://floors/base/base_floor.tscn" id="base"]
[ext_resource type="Script" path="res://floors/base/terrain_block.gd" id="block"]
[ext_resource type="Script" path="res://entities/hazards/cracking_ice.gd" id="crack"]
[ext_resource type="Script" path="res://entities/hazards/brazier.gd" id="brazier"]
[ext_resource type="Script" path="res://entities/hazards/hanging_lantern.gd" id="lantern"]
[ext_resource type="Script" path="res://entities/hazards/fall_zone.gd" id="fall"]
[ext_resource type="Script" path="res://entities/hazards/wind_zone.gd" id="wind"]
[ext_resource type="Script" path="res://entities/hazards/enemy_spawner.gd" id="spawner"]
[ext_resource type="Script" path="res://systems/light/cold_darkness.gd" id="dark"]
[ext_resource type="Script" path="res://floors/floor_006/ice_shaft_background.gd" id="bg"]
[ext_resource type="Script" path="res://entities/interactables/exit_portal/exit_portal.gd" id="exit"]
[ext_resource type="Script" path="res://floors/base/objectives/reach_exit_objective.gd" id="reach"]
[ext_resource type="Script" path="res://floors/base/objectives/light_beacons_objective.gd" id="beacons"]
[ext_resource type="PackedScene" path="res://entities/enemies/frost_crypt/frost_sentinel.tscn" id="sentinel"]
[ext_resource type="PackedScene" path="res://entities/enemies/frost_crypt/frost_wraith.tscn" id="wraith"]
[ext_resource type="PackedScene" path="res://entities/enemies/frost_bat/frost_bat.tscn" id="bat"]
[ext_resource type="Script" path="res://entities/interactables/chest/chest.gd" id="chest"]

[node name="Floor007" instance=ExtResource("base")]
room_size = Vector2(2040, 360)
room_top = -800.0

[node name="Background" parent="."]
visible = false

[node name="Parallax" parent="."]
visible = false

[node name="Crypt" type="Node2D" parent="."]
script = ExtResource("bg")
area = Rect2(-200, -900, 2400, 1400)

[node name="ColdDarkness" type="Node2D" parent="."]
script = ExtResource("dark")

[node name="CampGround" parent="World"]
frosty = true
''')
for name, x, y, w, h, kind in BLOCKS:
    script = "crack" if kind == "crack" else "block"
    n(f'''[node name="{name}" type="StaticBody2D" parent="World"]
script = ExtResource("{script}")
position = Vector2({x}, {y})
size = Vector2({w}, {h})''')
    if kind == "plank":
        n('color = Color(0.42, 0.35, 0.56, 1)\none_way = true')
    elif kind in ("stone", "wall"):
        n('color = Color(0.33, 0.37, 0.52, 1)\nfrosty = true')
    n('')
n('[node name="Hazards" type="Node2D" parent="."]\n')
n('''[node name="Pit0" type="Area2D" parent="Hazards"]
script = ExtResource("fall")
position = Vector2(900, 372)
size = Vector2(80, 40)
''')
for name, x, y, lo, hi in BRAZIERS:
    n(f'''[node name="{name}" type="Node2D" parent="Hazards"]
script = ExtResource("brazier")
position = Vector2({x}, {y})
lit = false
cast_light = true{meta(lo, hi)}
''')
for name, x, y in BEACONS:
    n(f'''[node name="{name}" type="Node2D" parent="Hazards"]
script = ExtResource("brazier")
position = Vector2({x}, {y})
lit = false
beacon = true
cast_light = true
''')
for name, x, y, drop in LANTERNS:
    n(f'''[node name="{name}" type="Node2D" parent="Hazards"]
script = ExtResource("lantern")
position = Vector2({x}, {y})
drop = {drop}.0
''')
n('''[node name="ShaftWind" type="Node2D" parent="Hazards"]
script = ExtResource("wind")
position = Vector2(1720, -260)
size = Vector2(320, 140)
strength = 90.0
alternate = true
metadata/min_difficulty = 1

[node name="TowerWraiths" type="Node2D" parent="Hazards"]
script = ExtResource("spawner")
position = Vector2(600, -820)
scene = ExtResource("wraith")
area = Vector2(1120, 440)
''')
for name, x, y, lo in SENTINELS:
    n(f'''[node name="{name}" parent="Enemies" instance=ExtResource("sentinel")]
position = Vector2({x}, {y}){meta(lo)}
''')
for name, x, y, lo in WRAITHS:
    n(f'''[node name="{name}" parent="Enemies" instance=ExtResource("wraith")]
position = Vector2({x}, {y}){meta(lo)}
''')
for name, x, y, lo in BATS:
    n(f'''[node name="{name}" parent="Enemies" instance=ExtResource("bat")]
position = Vector2({x}, {y}){meta(lo)}
''')
n('''[node name="Chest0" type="Area2D" parent="."]
script = ExtResource("chest")
position = Vector2(1440, 200)

[node name="ExitPortal" type="Area2D" parent="."]
script = ExtResource("exit")
position = Vector2(755, -665)

[node name="LightBeacons" type="Node" parent="Objectives"]
script = ExtResource("beacons")

[node name="ReachExit" type="Node" parent="Objectives" node_paths=PackedStringArray("exit_zone")]
script = ExtResource("reach")
exit_zone = NodePath("../../ExitPortal")
''')
os.makedirs(os.path.join(ROOT, "floors/floor_007"), exist_ok=True)
open(os.path.join(ROOT, "floors/floor_007/floor_007.tscn"), "w").write("\n".join(out))
print("ok")
