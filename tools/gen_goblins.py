#!/usr/bin/env python3
"""Builds the goblin enemies (stats, attacks, scenes) from compact tables.
Re-run after editing; output goes to data/enemies/goblin and entities/enemies/goblin."""
import os
ROOT = os.path.join(os.path.dirname(__file__), "..")
DATA = "data/enemies/goblin"
ARROW = "res://entities/projectiles/goblin_arrow.tscn"
BOLT = "res://entities/projectiles/arcane_orb.tscn"
POISON = "res://data/status_effects/arrow_poison.tres"

def val(v):
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, float): return repr(v)
    if isinstance(v, tuple): return "Vector2(%s, %s)" % v
    if isinstance(v, str) and v.startswith("&"): return '&"%s"' % v[1:]
    return str(v)

def stats(id, **kw):
    lines = ['[gd_resource type="Resource" script_class="EnemyStats" format=3]', '',
             '[ext_resource type="Script" path="res://core/resources/enemy_stats.gd" id="1"]', '',
             '[resource]', 'script = ExtResource("1")', f'id = &"goblin_{id}"', f'display_name_key = "ENEMY_GOBLIN_{id.upper()}"']
    lines += [f"{k} = {val(v)}" for k, v in kw.items()]
    open(os.path.join(ROOT, DATA, f"{id}_stats.tres"), "w").write("\n".join(lines) + "\n")

def attack(name, scene=None, effect=None, **kw):
    ext = ['[ext_resource type="Script" path="res://core/resources/enemy_attack_data.gd" id="1"]']
    props = ['script = ExtResource("1")', f'id = &"{name}"']
    if scene:
        ext.append(f'[ext_resource type="PackedScene" path="{scene}" id="2"]'); props.append('spawn_scene = ExtResource("2")')
    if effect:
        ext.append(f'[ext_resource type="Resource" path="{effect}" id="3"]'); props.append('status_effect = ExtResource("3")')
    props += [f"{k} = {val(v)}" for k, v in kw.items()]
    out = ['[gd_resource type="Resource" script_class="EnemyAttackData" format=3]', ''] + ext + ['', '[resource]'] + props
    open(os.path.join(ROOT, DATA, f"{name}.tres"), "w").write("\n".join(out) + "\n")
    return name

# kind: 0 warrior, 1 archer, 2 mage
GOBLINS = {
 "warrior": dict(kind=0, keep=0.0,
    stats=dict(max_hp=70.0, armor=10.0, damage=10.0, move_speed=95.0, aggro_range=1200.0, gold=6),
    attacks=[
      attack("gob_slash", weight=3.0, cooldown=1.1, max_range=34.0, windup=0.42, active=0.12, recovery=0.4,
             knockback=160.0, hitbox_size=(30, 22), hitbox_offset=(16, -12)),
      attack("gob_rush", weight=1.5, cooldown=3.5, min_range=50.0, max_range=130.0, windup=0.55, active=0.3, recovery=0.5,
             damage_mult=1.2, knockback=240.0, lunge_speed=260.0, hitbox_size=(22, 22), hitbox_offset=(12, -12)),
      attack("gob_frenzy", weight=2.0, cooldown=2.4, max_range=34.0, min_difficulty=2, windup=0.28, active=0.1, recovery=0.25,
             damage_mult=0.8, knockback=120.0, hitbox_size=(30, 22), hitbox_offset=(16, -12)),
    ]),
 "archer": dict(kind=1, keep=130.0,
    stats=dict(max_hp=45.0, armor=0.0, damage=8.0, move_speed=85.0, aggro_range=1200.0, gold=7),
    attacks=[
      attack("gob_shot", scene=ARROW, weight=3.0, cooldown=1.9, min_range=60.0, max_range=460.0, windup=0.7, active=0.1, recovery=0.45,
             hitbox_size=(0, 0), spawn_speed=260.0, spawn_offset=(10.0, -14.0), spawn_aimed=True, spawn_pierce=1),
      attack("gob_poison_volley", scene=ARROW, effect=POISON, weight=1.5, cooldown=5.0, min_range=60.0, max_range=460.0, min_difficulty=2,
             windup=0.9, active=0.1, recovery=0.6, hitbox_size=(0, 0), spawn_count=3, spawn_spread_deg=18.0, spawn_speed=230.0,
             spawn_damage_mult=0.7, spawn_offset=(10.0, -14.0), spawn_aimed=True, spawn_pierce=1),
      attack("gob_stab", weight=2.0, cooldown=1.6, max_range=40.0, windup=0.38, active=0.1, recovery=0.4,
             damage_mult=0.8, knockback=200.0, hitbox_size=(24, 18), hitbox_offset=(14, -12)),
    ]),
 "mage": dict(kind=2, keep=170.0,
    stats=dict(max_hp=40.0, armor=0.0, damage=12.0, move_speed=75.0, aggro_range=1200.0, gold=9),
    attacks=[
      attack("gob_arcane_bolt", scene=BOLT, weight=3.0, cooldown=2.4, min_range=40.0, max_range=480.0, windup=0.85, active=0.1, recovery=0.5,
             can_be_parried=False, damage_type=1, hitbox_size=(0, 0), spawn_speed=170.0, spawn_offset=(10.0, -16.0), spawn_aimed=True, spawn_pierce=1),
      attack("gob_mend", weight=4.0, cooldown=6.0, max_range=9999.0, windup=1.1, active=0.1, recovery=0.5,
             hitbox_size=(0, 0), heal_allies=0.3, heal_radius=170.0),
      attack("gob_arcane_burst", scene=BOLT, weight=1.5, cooldown=5.5, min_range=40.0, max_range=480.0, min_difficulty=2, windup=1.0, active=0.1, recovery=0.6,
             can_be_parried=False, damage_type=1, hitbox_size=(0, 0), spawn_count=3, spawn_spread_deg=30.0, spawn_speed=150.0,
             spawn_damage_mult=0.75, spawn_offset=(10.0, -16.0), spawn_aimed=True, spawn_pierce=1),
      attack("gob_zap", weight=1.0, cooldown=2.0, max_range=34.0, windup=0.45, active=0.1, recovery=0.5,
             damage_mult=0.6, damage_type=1, knockback=260.0, hitbox_size=(26, 22), hitbox_offset=(14, -12)),
    ]),
}

SCENE = """[gd_scene format=3]

[ext_resource type="Script" path="res://entities/enemies/base/enemy.gd" id="1"]
[ext_resource type="Resource" path="res://{data}/{id}_stats.tres" id="2"]
[ext_resource type="Script" path="res://core/resources/enemy_attack_data.gd" id="3"]
{attack_ext}
[ext_resource type="Script" path="res://entities/enemies/goblin/goblin_visual.gd" id="4"]
[ext_resource type="Script" path="res://core/components/health_component.gd" id="5"]
[ext_resource type="Script" path="res://core/components/status_effect_component.gd" id="6"]
[ext_resource type="Script" path="res://core/components/hurtbox_component.gd" id="7"]
[ext_resource type="Script" path="res://core/components/hitbox_component.gd" id="8"]
[ext_resource type="Script" path="res://core/state_machine/state_machine.gd" id="9"]
[ext_resource type="Script" path="res://entities/enemies/base/states/idle.gd" id="s1"]
[ext_resource type="Script" path="res://entities/enemies/base/states/chase.gd" id="s2"]
[ext_resource type="Script" path="res://entities/enemies/base/states/attack.gd" id="s3"]
[ext_resource type="Script" path="res://entities/enemies/base/states/stunned.gd" id="s4"]
[ext_resource type="Script" path="res://entities/enemies/base/states/hurt.gd" id="s5"]
[ext_resource type="Script" path="res://entities/enemies/base/states/dead.gd" id="s6"]

[sub_resource type="RectangleShape2D" id="body"]
size = Vector2(14, 22)

[node name="Goblin{Name}" type="CharacterBody2D"]
collision_layer = 4
collision_mask = 1
script = ExtResource("1")
stats = ExtResource("2")
attacks = Array[ExtResource("3")]([{attack_list}])
flinch_on_hit = true
body_height = 24.0
display_name_key = "ENEMY_GOBLIN_{ID}"
keep_distance = {keep}

[node name="BodyShape" type="CollisionShape2D" parent="."]
position = Vector2(0, -11)
shape = SubResource("body")

[node name="Visual" type="Node2D" parent="."]
script = ExtResource("4")
kind = {kind}

[node name="HealthComponent" type="Node" parent="."]
script = ExtResource("5")

[node name="StatusEffectComponent" type="Node" parent="." node_paths=PackedStringArray("health")]
script = ExtResource("6")
health = NodePath("../HealthComponent")

[node name="HurtboxComponent" type="Area2D" parent="." node_paths=PackedStringArray("health", "status_effects")]
collision_layer = 16
collision_mask = 0
script = ExtResource("7")
health = NodePath("../HealthComponent")
status_effects = NodePath("../StatusEffectComponent")

[node name="Shape" type="CollisionShape2D" parent="HurtboxComponent"]
position = Vector2(0, -11)
shape = SubResource("body")

[node name="AttackPivot" type="Node2D" parent="."]

[node name="HitboxComponent" type="Area2D" parent="AttackPivot"]
collision_layer = 0
collision_mask = 8
script = ExtResource("8")

[node name="Shape" type="CollisionShape2D" parent="AttackPivot/HitboxComponent"]

[node name="StateMachine" type="Node" parent="." node_paths=PackedStringArray("initial_state")]
script = ExtResource("9")
initial_state = NodePath("Idle")

[node name="Idle" type="Node" parent="StateMachine"]
script = ExtResource("s1")

[node name="Chase" type="Node" parent="StateMachine"]
script = ExtResource("s2")

[node name="Attack" type="Node" parent="StateMachine"]
script = ExtResource("s3")

[node name="Stunned" type="Node" parent="StateMachine"]
script = ExtResource("s4")

[node name="Hurt" type="Node" parent="StateMachine"]
script = ExtResource("s5")

[node name="Dead" type="Node" parent="StateMachine"]
script = ExtResource("s6")
"""

for id, g in GOBLINS.items():
    stats(id, **g["stats"])
    ext = "\n".join(f'[ext_resource type="Resource" path="res://{DATA}/{a}.tres" id="a{i}"]' for i, a in enumerate(g["attacks"]))
    lst = ", ".join(f'ExtResource("a{i}")' for i in range(len(g["attacks"])))
    open(os.path.join(ROOT, f"entities/enemies/goblin/goblin_{id}.tscn"), "w").write(
        SCENE.format(data=DATA, id=id, ID=id.upper(), Name=id.capitalize(), attack_ext=ext, attack_list=lst, keep=g["keep"], kind=g["kind"]))
print("ok")
