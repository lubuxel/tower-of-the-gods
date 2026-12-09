#!/usr/bin/env python3
"""Writes floors/floor_010/floor_010.tscn (Frozen Throne: the Frost Giant).
The ground of each phase follows the matching painting (ThroneStage maps
painting -> world as x = 240 + src_x / 2, y = Y0 + src_y / 2). `lo` / `hi`:
only from / up to that difficulty (0 Easy .. 3 Hell)."""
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


# per phase: blocks (name, x, y, w, h, kind)  kind: solid / oneway / ice
PHASE_BLOCKS = {
    1: [("Floor", 240, 320, 669, 100, "solid"), ("SmallLedge", 388, 238, 80, 6, "oneway"),
        ("MidLedge", 490, 210, 108, 6, "oneway"), ("HighLedge", 660, 192, 102, 6, "oneway"),
        ("PillarBaseL", 312, 262, 56, 6, "oneway"), ("PillarBaseR", 606, 262, 74, 6, "oneway"),
        ("GiantWall", 775, -60, 20, 480, "solid")],
    2: [("Shore", 240, 320, 120, 100, "solid"), ("ThroneLedge", 752, 316, 157, 104, "solid"),
        ("GiantWall", 782, -60, 20, 480, "solid")],
    3: [("Floor", 240, 320, 669, 100, "solid"), ("LeftLedge", 300, 212, 120, 6, "oneway"),
        ("MidLedge", 496, 202, 178, 6, "oneway"), ("IceStep", 430, 262, 40, 8, "ice"),
        ("GiantWall", 775, -60, 20, 480, "solid")],
}
SHELTERS = {1: [(276, 262, 36, 58), (570, 262, 36, 58)], 3: [(262, 260, 70, 60), (586, 140, 60, 62)]}
FLOES = [("F1", 368, 45, 0, 0), ("F2", 430, 45, 30, 22), ("F3", 505, 120, 0, 0), ("F4", 640, 50, 30, 26), ("F5", 715, 35, 0, 0)]
BRAZIERS = [("BrazierL", 298, 320), ("BrazierM", 616, 202)]

n('''[gd_scene format=3]

[ext_resource type="PackedScene" path="res://floors/base/base_floor.tscn" id="base"]
[ext_resource type="Script" path="res://floors/base/terrain_block.gd" id="block"]
[ext_resource type="Script" path="res://floors/floor_010/throne_stage.gd" id="stage"]
[ext_resource type="Script" path="res://entities/hazards/ice_floe.gd" id="floe"]
[ext_resource type="Script" path="res://entities/hazards/freezing_water.gd" id="water"]
[ext_resource type="Script" path="res://entities/hazards/shelter.gd" id="shelter"]
[ext_resource type="Script" path="res://entities/hazards/brazier.gd" id="brazier"]
[ext_resource type="Script" path="res://entities/hazards/blizzard.gd" id="blizzard"]
[ext_resource type="Script" path="res://entities/hazards/enemy_spawner.gd" id="spawner"]
[ext_resource type="Script" path="res://systems/light/cold_darkness.gd" id="dark"]
[ext_resource type="Script" path="res://floors/base/objectives/kill_targets_objective.gd" id="kill"]
[ext_resource type="PackedScene" path="res://entities/enemies/frost_giant/frost_giant.tscn" id="giant"]
[ext_resource type="PackedScene" path="res://entities/enemies/frost_crypt/frost_wraith.tscn" id="wraith"]

[node name="Floor010" instance=ExtResource("base")]
room_size = Vector2(909, 420)
results_delay = 4.0

[node name="Background" parent="."]
visible = false

[node name="Parallax" parent="."]
visible = false

[node name="CampGround" parent="World"]
invisible = true

[node name="Stage" type="Node2D" parent="."]
script = ExtResource("stage")

[node name="ColdDarkness" type="Node2D" parent="."]
script = ExtResource("dark")
active = false
''')
for ph, blocks in PHASE_BLOCKS.items():
    n(f'[node name="Phase{ph}" type="Node2D" parent="Stage"]\n')
    for name, x, y, w, h, kind in blocks:
        n(f'''[node name="{name}" type="StaticBody2D" parent="Stage/Phase{ph}"]
script = ExtResource("block")
position = Vector2({x}, {y})
size = Vector2({w}, {h})''')
        if kind == "oneway":
            n("one_way = true\ninvisible = true")
        elif kind == "ice":
            n("icy = true")
        else:
            n("invisible = true")
        n("")
    for i, (x, y, w, h) in enumerate(SHELTERS.get(ph, [])):
        n(f'''[node name="Shelter{i}" type="Node2D" parent="Stage/Phase{ph}"]
script = ExtResource("shelter")
position = Vector2({x}, {y})
size = Vector2({w}, {h})
''')
    if ph == 2:
        n('''[node name="Water" type="Area2D" parent="Stage/Phase2"]
script = ExtResource("water")
position = Vector2(360, 326)
size = Vector2(392, 60)
invisible = true
''')
        for name, x, w, tx, sp in FLOES:
            n(f'''[node name="{name}" type="AnimatableBody2D" parent="Stage/Phase2"]
script = ExtResource("floe")
position = Vector2({x}, 316)
size = Vector2({w}, 10)
travel = Vector2({tx}, 0)
speed = {sp}.0
art_strip = "res://art/boss/frost_giant/s_floe.png"
''')
    if ph == 3:
        for name, x, y in BRAZIERS:
            n(f'''[node name="{name}" type="Node2D" parent="Stage/Phase3"]
script = ExtResource("brazier")
position = Vector2({x}, {y})
cast_light = true
painted = true
''')
        n('''[node name="Wraiths" type="Node2D" parent="Stage/Phase3"]
script = ExtResource("spawner")
position = Vector2(240, -40)
scene = ExtResource("wraith")
area = Vector2(560, 420)
interval = 5.0
max_alive = Array[int]([0, 1, 2, 3])
first_delay = 6.0
stop_group = &"none"
''')
n('''[node name="NightStorm" type="Node2D" parent="Stage" groups=["arena_blizzard"]]
script = ExtResource("blizzard")
x_from = 240.0
x_to = 909.0
enabled = false
periods = Array[float]([16.0, 13.0, 11.0, 9.0])
durations = Array[float]([3.0, 4.0, 4.0, 5.0])

[node name="FrostGiant" parent="Enemies" groups=["floor_target"] instance=ExtResource("giant")]
position = Vector2(800, 320)

[node name="KillTargets" type="Node" parent="Objectives"]
script = ExtResource("kill")
''')
os.makedirs(os.path.join(ROOT, "floors/floor_010"), exist_ok=True)
open(os.path.join(ROOT, "floors/floor_010/floor_010.tscn"), "w").write("\n".join(out))
print("ok")
