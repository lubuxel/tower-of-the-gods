#!/usr/bin/env python3
"""Builds enemies (stats, attacks, scenes) from compact tables: goblins
(floor 4) and the Lizard King + hatchlings (floor 5). Re-run after editing;
output goes to data/enemies/<family>/ and entities/enemies/<family>/."""
import os
ROOT = os.path.join(os.path.dirname(__file__), "..")
DATA = "data/enemies/goblin"  # current family (set by family())
ARROW = "res://entities/projectiles/goblin_arrow.tscn"
BOLT = "res://entities/projectiles/arcane_orb.tscn"
POISON = "res://data/status_effects/arrow_poison.tres"

def val(v):
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, float): return repr(v)
    if isinstance(v, tuple): return "Vector2(%s, %s)" % v
    if isinstance(v, str) and v.startswith("&"): return '&"%s"' % v[1:]
    return str(v)

def family(name):
    global DATA
    DATA = f"data/enemies/{name}"
    os.makedirs(os.path.join(ROOT, DATA), exist_ok=True)
    os.makedirs(os.path.join(ROOT, f"entities/enemies/{name}"), exist_ok=True)

def stats(id, prefix="goblin_", **kw):
    lines = ['[gd_resource type="Resource" script_class="EnemyStats" format=3]', '',
             '[ext_resource type="Script" path="res://core/resources/enemy_stats.gd" id="1"]', '',
             '[resource]', 'script = ExtResource("1")', f'id = &"{prefix}{id}"', f'display_name_key = "ENEMY_{(prefix + id).upper()}"']
    lines += [f"{k} = {val(v)}" for k, v in kw.items()]
    open(os.path.join(ROOT, DATA, f"{id}_stats.tres"), "w").write("\n".join(lines) + "\n")

def attack(name, scene=None, effect=None, summon=None, **kw):
    ext = ['[ext_resource type="Script" path="res://core/resources/enemy_attack_data.gd" id="1"]']
    props = ['script = ExtResource("1")', f'id = &"{name}"']
    if scene:
        ext.append(f'[ext_resource type="PackedScene" path="{scene}" id="2"]'); props.append('spawn_scene = ExtResource("2")')
    if effect:
        ext.append(f'[ext_resource type="Resource" path="{effect}" id="3"]'); props.append('status_effect = ExtResource("3")')
    if summon:
        ext.append(f'[ext_resource type="PackedScene" path="{summon}" id="4"]'); props.append('summon_scene = ExtResource("4")')
    props += [f"{k} = {val(v)}" for k, v in kw.items()]
    out = ['[gd_resource type="Resource" script_class="EnemyAttackData" format=3]', ''] + ext + ['', '[resource]'] + props
    open(os.path.join(ROOT, DATA, f"{name}.tres"), "w").write("\n".join(out) + "\n")
    return name

family("goblin")
# kind: 0 warrior, 1 archer, 2 mage
GOBLINS = {
 "warrior": dict(kind=0, keep=0.0,
    stats=dict(max_hp=70.0, armor=10.0, damage=10.0, move_speed=95.0, aggro_range=1200.0, gold=6, exp=8),
    attacks=[
      attack("gob_slash", weight=3.0, cooldown=1.1, max_range=34.0, windup=0.42, active=0.12, recovery=0.4,
             knockback=160.0, hitbox_size=(30, 22), hitbox_offset=(16, -12)),
      attack("gob_rush", weight=1.5, cooldown=3.5, min_range=50.0, max_range=130.0, windup=0.55, active=0.3, recovery=0.5,
             damage_mult=1.2, knockback=240.0, lunge_speed=260.0, hitbox_size=(22, 22), hitbox_offset=(12, -12)),
      attack("gob_frenzy", weight=2.0, cooldown=2.4, max_range=34.0, min_difficulty=2, windup=0.28, active=0.1, recovery=0.25,
             damage_mult=0.8, knockback=120.0, hitbox_size=(30, 22), hitbox_offset=(16, -12)),
    ]),
 "archer": dict(kind=1, keep=130.0,
    stats=dict(max_hp=45.0, armor=0.0, damage=8.0, move_speed=85.0, aggro_range=1200.0, gold=7, exp=8),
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
    stats=dict(max_hp=40.0, armor=0.0, damage=12.0, move_speed=75.0, aggro_range=1200.0, gold=9, exp=10),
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
[ext_resource type="Resource" path="res://{data}/{stats_file}_stats.tres" id="2"]
[ext_resource type="Script" path="res://core/resources/enemy_attack_data.gd" id="3"]
{attack_ext}
[ext_resource type="Script" path="{visual}" id="4"]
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
size = Vector2({bw}, {bh})

[node name="{Name}" type="CharacterBody2D"]
collision_layer = 4
collision_mask = 1
script = ExtResource("1")
stats = ExtResource("2")
attacks = Array[ExtResource("3")]([{attack_list}])
{extra}body_height = {height}
display_name_key = "{name_key}"
keep_distance = {keep}

[node name="BodyShape" type="CollisionShape2D" parent="."]
position = Vector2(0, {by})
shape = SubResource("body")

[node name="Visual" type="Node2D" parent="."]
script = ExtResource("4")
{visual_props}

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
position = Vector2(0, {by})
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

def write_scene(path, name, name_key, stats_file, attacks, visual, visual_props="", body=(14, 22), height=24.0,
                keep=0.0, flinch=True, boss=False, rage_attack=None):
    ext = "\n".join(f'[ext_resource type="Resource" path="res://{DATA}/{a}.tres" id="a{i}"]' for i, a in enumerate(attacks))
    lst = ", ".join(f'ExtResource("a{i}")' for i in range(len(attacks)))
    extra = ""
    if rage_attack:
        ext += f'\n[ext_resource type="Resource" path="res://{DATA}/{rage_attack}.tres" id="ra"]'
        extra += 'rage_attack = ExtResource("ra")\n'
    if boss: extra += "is_boss = true\n"
    if flinch: extra += "flinch_on_hit = true\n"
    open(os.path.join(ROOT, path), "w").write(SCENE.format(
        data=DATA, stats_file=stats_file, attack_ext=ext, attack_list=lst, visual=visual, visual_props=visual_props,
        bw=body[0], bh=body[1], by=-body[1] / 2.0, Name=name, extra=extra, height=float(height), name_key=name_key, keep=float(keep)))

for id, g in GOBLINS.items():
    stats(id, **g["stats"])
    write_scene(f"entities/enemies/goblin/goblin_{id}.tscn", f"Goblin{id.capitalize()}", f"ENEMY_GOBLIN_{id.upper()}", id,
                g["attacks"], "res://entities/enemies/goblin/goblin_visual.gd", f"kind = {g['kind']}", keep=g["keep"])

# ------------------------------------------------------------ Lizard King (floor 5)
family("lizard")
VENOM = "res://data/status_effects/lizard_venom.tres"
ACID = "res://entities/projectiles/acid_glob.tscn"
WAVE = "res://entities/projectiles/shockwave.tscn"
HATCHLING = "res://entities/enemies/lizard/lizard_hatchling.tscn"

stats("hatchling", prefix="lizard_", max_hp=30.0, armor=0.0, damage=7.0, move_speed=140.0, aggro_range=1200.0, gold=2, exp=3)
write_scene("entities/enemies/lizard/lizard_hatchling.tscn", "LizardHatchling", "ENEMY_LIZARD_HATCHLING", "hatchling", [
    attack("hatch_bite", weight=3.0, cooldown=1.0, max_range=26.0, windup=0.35, active=0.1, recovery=0.4,
           knockback=120.0, hitbox_size=(20, 14), hitbox_offset=(12, -7)),
    attack("hatch_pounce", weight=1.5, cooldown=3.0, min_range=40.0, max_range=120.0, windup=0.45, active=0.25, recovery=0.45,
           knockback=160.0, lunge_speed=280.0, hitbox_size=(18, 14), hitbox_offset=(10, -7)),
], "res://entities/enemies/lizard/lizard_visual.gd", "small = true", body=(18, 10), height=14.0)

# Difficulty gates (min_difficulty): 0 Easy, 1 Normal, 2 Hard, 3 Hell.
#  Easy: claw, tail sweep, venom lunge, acid spit
#  Normal+: leap crush; when enraged: venom rain
#  Hard+: acid volley; when enraged: summons hatchlings
#  Hell: venom storm (rain in both phases), shed skin (self heal)
stats("king", prefix="lizard_", max_hp=900.0, armor=25.0, damage=19.0, move_speed=105.0, aggro_range=1200.0, gold=120, exp=150,
      rage_threshold=0.5, rage_speed_mult=1.2, rage_cooldown_mult=0.7)
write_scene("entities/enemies/lizard/lizard_king.tscn", "LizardKing", "ENEMY_LIZARD_KING", "king", [
    attack("claw_swipe", weight=3.0, cooldown=1.0, max_range=50.0, windup=0.42, active=0.12, recovery=0.35,
           knockback=200.0, hitbox_size=(44, 26), hitbox_offset=(26, -14)),
    attack("tail_sweep", weight=2.0, cooldown=3.5, max_range=70.0, windup=0.6, active=0.15, recovery=0.5,
           damage_mult=1.2, knockback=260.0, can_be_parried=False, hitbox_size=(100, 14), hitbox_offset=(6, -7)),
    attack("venom_lunge", effect=VENOM, weight=2.0, cooldown=4.0, min_range=70.0, max_range=220.0, windup=0.55, active=0.35,
           recovery=0.55, damage_mult=1.1, knockback=220.0, lunge_speed=320.0, hitbox_size=(30, 24), hitbox_offset=(16, -14)),
    attack("acid_spit", scene=ACID, effect=VENOM, weight=2.0, cooldown=3.0, min_range=90.0, max_range=440.0, windup=0.7,
           active=0.1, recovery=0.5, can_be_parried=False, hitbox_size=(0, 0), spawn_speed=210.0, spawn_damage_mult=0.8,
           spawn_offset=(18.0, -22.0), spawn_aimed=True, spawn_pierce=1),
    attack("leap_crush", scene=WAVE, weight=2.0, cooldown=7.0, min_range=90.0, max_range=420.0, min_difficulty=1,
           windup=0.6, active=1.4, recovery=0.9, damage_mult=1.4, knockback=260.0, can_be_parried=False,
           hitbox_size=(60, 22), hitbox_offset=(0, -11), leap=True, leap_height=100.0, spawn_both_sides=True,
           spawn_speed=220.0, spawn_damage_mult=0.8, spawn_offset=(26.0, 0.0)),
    attack("venom_rain", scene=ACID, effect=VENOM, weight=2.5, cooldown=8.0, max_range=9999.0, min_difficulty=1, rage_only=True,
           windup=0.9, active=0.1, recovery=0.6, can_be_parried=False, hitbox_size=(0, 0), spawn_count=6,
           spawn_speed=190.0, spawn_damage_mult=0.7, spawn_at_target=True, spawn_area_width=200.0, spawn_pierce=1),
    attack("acid_volley", scene=ACID, effect=VENOM, weight=1.5, cooldown=5.0, min_range=90.0, max_range=440.0, min_difficulty=2,
           windup=0.85, active=0.1, recovery=0.6, can_be_parried=False, hitbox_size=(0, 0), spawn_count=3, spawn_spread_deg=24.0,
           spawn_speed=200.0, spawn_damage_mult=0.7, spawn_offset=(18.0, -22.0), spawn_aimed=True, spawn_pierce=1),
    attack("summon_brood", summon=HATCHLING, weight=3.0, cooldown=12.0, max_range=9999.0, min_difficulty=2, rage_only=True,
           windup=0.9, active=0.1, recovery=0.6, hitbox_size=(0, 0), summon_count=2, summon_max=4),
    attack("venom_storm", scene=ACID, effect=VENOM, weight=1.5, cooldown=9.0, max_range=9999.0, min_difficulty=3,
           windup=1.0, active=0.1, recovery=0.6, can_be_parried=False, hitbox_size=(0, 0), spawn_count=9,
           spawn_speed=200.0, spawn_damage_mult=0.7, spawn_at_target=True, spawn_area_width=320.0, spawn_pierce=1),
    attack("shed_skin", weight=2.0, cooldown=18.0, max_range=9999.0, min_difficulty=3, windup=1.5, active=0.1, recovery=0.6,
           hitbox_size=(0, 0), heal_allies=0.1, heal_radius=8.0),
], "res://entities/enemies/lizard/lizard_visual.gd", body=(34, 30), height=36.0, flinch=False, boss=True,
   rage_attack=attack("rage_roar", scene=WAVE, weight=0.0, cooldown=0.0, max_range=9999.0, windup=0.5, active=0.1, recovery=0.7,
                      can_be_parried=False, hitbox_size=(0, 0), spawn_both_sides=True, spawn_speed=240.0,
                      spawn_damage_mult=0.9, spawn_offset=(20.0, 0.0)))
print("ok")