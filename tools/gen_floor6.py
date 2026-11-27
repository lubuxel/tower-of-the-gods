#!/usr/bin/env python3
"""Writes floors/floor_006/floor_006.tscn (Frozen Ascent layout). Edit the tables, re-run."""
# Generates floors/floor_006/floor_006.tscn (the Frozen Ascent layout).
import os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
out = []
def n(s): out.append(s)

# (name, x, y, w, h, kind)  kind: stone / ice / plank
blocks = [
    ("Ground0", 240, 320, 140, 40, "stone"),
    ("Ground1", 380, 320, 240, 40, "ice"),
    ("Ground2", 620, 320, 260, 40, "stone"),
    ("P1", 780, 268, 70, 6, "plank"),
    ("P2", 620, 222, 100, 10, "ice"),
    ("P3", 790, 176, 70, 6, "plank"),
    ("CorridorFloor", 300, 130, 460, 14, "stone"),
    ("CorridorCeiling", 300, 40, 440, 16, "stone"),
    ("P4", 245, 75, 50, 6, "plank"),
    ("P6", 780, -15, 70, 6, "plank"),
    ("P7", 620, -65, 100, 10, "ice"),
    ("P8", 470, -115, 70, 6, "plank"),
    ("P9", 245, -165, 140, 14, "stone"),
    ("P10", 440, -220, 70, 6, "plank"),
    ("P11", 590, -270, 100, 10, "ice"),
    ("P12", 760, -325, 70, 6, "plank"),
    ("Pocket", 810, -395, 70, 12, "stone"),
    ("P13", 600, -380, 70, 6, "plank"),
    ("P14", 430, -430, 100, 10, "ice"),
    ("P15", 245, -485, 170, 14, "stone"),
    ("P16", 480, -535, 70, 6, "plank"),
    ("P17", 640, -585, 90, 10, "ice"),
    ("P18", 790, -640, 70, 6, "plank"),
    ("P19", 620, -695, 70, 6, "plank"),
    ("P20", 430, -750, 90, 10, "ice"),
    ("P21", 270, -805, 70, 6, "plank"),
    ("P22", 440, -860, 70, 6, "plank"),
    ("P23", 610, -915, 70, 6, "plank"),
    ("P24", 740, -970, 140, 14, "stone"),
    ("P25", 590, -1025, 70, 6, "plank"),
    ("P26", 420, -1080, 90, 10, "ice"),
    ("P27", 270, -1135, 70, 6, "plank"),
    ("P28", 430, -1190, 70, 6, "plank"),
    ("P29", 600, -1245, 70, 6, "plank"),
    ("SummitLeft", 240, -1300, 330, 20, "stone"),
    ("SummitRight", 700, -1300, 180, 20, "stone"),
    ("SummitCeiling", 240, -1490, 640, 20, "stone"),
    ("ShaftWallLeft", 224, -1540, 16, 1740, "wall"),
    ("WallRight", 880, -1540, 16, 1900, "wall"),
]
n('''[gd_scene format=3]

[ext_resource type="PackedScene" path="res://floors/base/base_floor.tscn" id="base"]
[ext_resource type="Script" path="res://floors/base/terrain_block.gd" id="block"]
[ext_resource type="Script" path="res://entities/hazards/icicle.gd" id="icicle"]
[ext_resource type="Script" path="res://entities/hazards/wind_zone.gd" id="wind"]
[ext_resource type="Script" path="res://entities/hazards/frost_mist.gd" id="mist"]
[ext_resource type="Script" path="res://entities/hazards/brazier.gd" id="brazier"]
[ext_resource type="Script" path="res://floors/floor_006/ice_shaft_background.gd" id="bg"]
[ext_resource type="Script" path="res://entities/interactables/exit_portal/exit_portal.gd" id="exit"]
[ext_resource type="Script" path="res://floors/base/objectives/reach_exit_objective.gd" id="reach"]
[ext_resource type="Script" path="res://floors/base/objectives/kill_targets_objective.gd" id="kill"]
[ext_resource type="PackedScene" path="res://entities/enemies/frost_bat/frost_bat.tscn" id="bat"]
[ext_resource type="PackedScene" path="res://entities/enemies/frost_bat/frost_bat_leader.tscn" id="leader"]
[ext_resource type="Script" path="res://entities/interactables/chest/chest.gd" id="chest"]

[node name="Floor006" instance=ExtResource("base")]
room_size = Vector2(880, 360)
room_top = -1520.0

[node name="Background" parent="." index="0"]
visible = false

[node name="Parallax" parent="." index="1"]
visible = false

[node name="IceShaft" type="Node2D" parent="." index="2"]
script = ExtResource("bg")

[node name="CampGround" parent="World" index="0"]
frosty = true
''')
for name, x, y, w, h, kind in blocks:
    n(f'''[node name="{name}" type="StaticBody2D" parent="World"]
script = ExtResource("block")
position = Vector2({x}, {y})
size = Vector2({w}, {h})''')
    if kind == "ice":
        n('icy = true')
    elif kind == "plank":
        n('color = Color(0.42, 0.35, 0.56, 1)\none_way = true')
    elif kind == "stone":
        n('color = Color(0.36, 0.42, 0.58, 1)\nfrosty = true')
    elif kind == "wall":
        n('color = Color(0.3, 0.34, 0.5, 1)\nfrosty = true')
    n('')
n('[node name="Hazards" type="Node2D" parent="."]\n')
# corridor icicles: rhythm (timer) + trigger
for i, x in enumerate([360, 420, 480, 540, 600, 660, 720]):
    n(f'''[node name="CorridorIcicle{i}" type="Node2D" parent="Hazards"]
script = ExtResource("icicle")
position = Vector2({x}, 56)
interval = {2.6 if i % 2 else 3.2}
start_delay = {0.4 + (i % 3) * 0.7:.1f}
''')
for i, x in enumerate([330, 430, 530, 780]):
    n(f'''[node name="SummitIcicle{i}" type="Node2D" parent="Hazards"]
script = ExtResource("icicle")
position = Vector2({x}, -1470)
length = 22.0
''')
# icicles under some platforms over the path
for i, (x, y, lo) in enumerate([(670, -55, 0), (480, -420, 0), (660, -575, 0), (470, -854, 3), (460, -1070, 3)]):
    n(f'''[node name="Icicle{i}" type="Node2D" parent="Hazards"]
script = ExtResource("icicle")
position = Vector2({x}, {y})
length = 14.0
metadata/min_difficulty = {lo}
''')
n('''[node name="Wind0" type="Node2D" parent="Hazards"]
script = ExtResource("wind")
position = Vector2(240, -800)
size = Vector2(640, 170)
direction = -1
strength = 110.0
blow_time = 2.2
rest_time = 2.2
alternate = true

[node name="Wind1" type="Node2D" parent="Hazards"]
script = ExtResource("wind")
position = Vector2(240, -1140)
size = Vector2(640, 160)
strength = 120.0
blow_time = 2.0
rest_time = 1.8
start_delay = 1.0
alternate = true

[node name="Brazier0" type="Node2D" parent="Hazards"]
script = ExtResource("brazier")
position = Vector2(290, -165)

[node name="Brazier1" type="Node2D" parent="Hazards"]
script = ExtResource("brazier")
position = Vector2(290, -485)
metadata/max_difficulty = 2

[node name="BrazierEasy" type="Node2D" parent="Hazards"]
script = ExtResource("brazier")
position = Vector2(300, -805)
metadata/max_difficulty = 0

[node name="Brazier2" type="Node2D" parent="Hazards"]
script = ExtResource("brazier")
position = Vector2(820, -970)

[node name="FrostMist" type="Node2D" parent="Hazards"]
script = ExtResource("mist")
start_y = 340.0
top_y = -1290.0
speed = 11.0
start_delay = 10.0
width = 900.0
''')
for i, (x, y, lo) in enumerate([(560, -630, 0), (380, -840, 1), (650, -1010, 0), (400, -1170, 1), (700, -760, 2), (330, -520, 3)]):
    n(f'''[node name="Bat{i}" parent="Enemies" instance=ExtResource("bat")]
position = Vector2({x}, {y})
metadata/min_difficulty = {lo}
''')
n('''[node name="BatAlpha" parent="Enemies" groups=["floor_target"] instance=ExtResource("leader")]
position = Vector2(520, -1360)

[node name="Chest0" type="Area2D" parent="."]
script = ExtResource("chest")
position = Vector2(850, -395)

[node name="ExitPortal" type="Area2D" parent="."]
script = ExtResource("exit")
position = Vector2(845, -1300)
lock_group = &"floor_target"
lock_min_difficulty = 2

[node name="ReachExit" type="Node" parent="Objectives" node_paths=PackedStringArray("exit_zone")]
script = ExtResource("reach")
exit_zone = NodePath("../../ExitPortal")

[node name="KillTargets" type="Node" parent="Objectives"]
script = ExtResource("kill")
''')
open(os.path.join(ROOT, "floors/floor_006/floor_006.tscn"), "w").write("\n".join(out))
print("ok")
