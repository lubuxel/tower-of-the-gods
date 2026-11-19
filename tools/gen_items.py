#!/usr/bin/env python3
"""Builds item data from compact tables: rarities, armour/accessories,
bonus lines (affixes), potions and Hero weapons. Re-run after editing."""
import os, re
ROOT = os.path.join(os.path.dirname(__file__), "..")
FLAT, PCT, MULT = 0, 1, 2
# ItemData.Slot
WEAPON, HELMET, ARMOR, PANTS, SHOES, ACC, CONS = range(7)

def w(path, text):
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    open(full, "w").write(text)

def col(h): return "Color(%s, %s, %s, 1)" % tuple(round(int(h[i:i+2], 16) / 255, 3) for i in (0, 2, 4))

def mods_block(mods, start=0):
    subs, refs = "", []
    for i, (st, v, t) in enumerate(mods, start):
        subs += f'[sub_resource type="Resource" id="m{i}"]\nscript = ExtResource("2")\nstat = &"{st}"\ntype = {t}\nvalue = {float(v)}\n\n'
        refs.append(f'SubResource("m{i}")')
    return subs, refs

# ---------------------------------------------------------------- rarities
# id, order, color, stat_mult, affixes, weight, luck_factor, price_mult
RARITIES = [
 ("junk", 0, "9a94b8", 1.0, 0, 30.0, 0.0, 0.6),
 ("common", 1, "e8e6f0", 1.15, 1, 45.0, 0.0, 1.0),
 ("rare", 2, "4aa8ff", 1.35, 2, 18.0, 0.06, 2.0),
 ("unique", 3, "c77dff", 1.6, 3, 5.0, 0.1, 4.0),
 ("divine", 4, "ffb43a", 2.0, 4, 0.8, 0.14, 8.0),
]
for rid, order, c, mult, aff, weight, luck, price in RARITIES:
    w(f"data/rarity/{rid}.tres", f'''[gd_resource type="Resource" script_class="RarityData" format=3]

[ext_resource type="Script" path="res://core/resources/rarity_data.gd" id="1"]

[resource]
script = ExtResource("1")
id = &"{rid}"
order = {order}
name_key = "RARITY_ITEM_{rid.upper()}"
color = {col(c)}
stat_mult = {mult}
affix_count = {aff}
weight = {weight}
luck_factor = {luck}
price_mult = {price}
''')

# ---------------------------------------------------------------- gear
# id, slot, price, min_floor, mods, attr_bonus, color
GEAR = [
 ("leather_cap", HELMET, 18, 1, [("armor", 3), ("max_hp", 8)], {}, "8a6a44"),
 ("mage_hood", HELMET, 22, 1, [("max_mana", 12), ("mana_regen", 0.2)], {}, "6a3e8e"),
 ("iron_helm", HELMET, 40, 3, [("armor", 6), ("max_hp", 12)], {}, "a0a0b0"),
 ("cloth_tunic", ARMOR, 20, 1, [("armor", 4), ("max_hp", 10)], {}, "b09a70"),
 ("ranger_vest", ARMOR, 26, 1, [("armor", 5), ("stamina_regen", 4)], {}, "4a6e3a"),
 ("chainmail", ARMOR, 50, 3, [("armor", 10), ("max_hp", 15)], {}, "a0a0b0"),
 ("leather_pants", PANTS, 16, 1, [("armor", 3), ("max_stamina", 8)], {}, "8a6a44"),
 ("plated_greaves", PANTS, 38, 3, [("armor", 6), ("max_hp", 10)], {}, "a0a0b0"),
 ("worn_boots", SHOES, 15, 1, [("move_speed", 6)], {}, "6b4a2c"),
 ("swift_boots", SHOES, 34, 2, [("move_speed", 10), ("dash_stamina_cost", -2)], {}, "8ff0c8"),
 ("copper_ring", ACC, 24, 1, [("crit_chance", 0.02)], {}, "c08a3e"),
 ("power_band", ACC, 30, 1, [("base_damage", 1.5)], {}, "ff7a5c"),
 ("vigor_amulet", ACC, 30, 1, [("max_hp", 15), ("hp_regen", 0.2)], {}, "e04848"),
 ("focus_pendant", ACC, 36, 2, [("cooldown_reduction", 0.03), ("max_mana", 6)], {}, "6aa8ff"),
 ("lucky_charm", ACC, 60, 2, [], {"luck": 1}, "ffd36b"),
]
for i, (gid, slot, price, minf, mods, attr, c) in enumerate(GEAR):
    subs, refs = mods_block([(st, v, FLAT) for st, v in mods])
    lines = ['[resource]', 'script = ExtResource("1")', f'id = &"{gid}"', f'display_name_key = "ITEM_{gid.upper()}"',
             f'order = {100 + i}', f'slot = {slot}', f'base_price = {price}', f'modifiers = Array[ExtResource("2")]([{", ".join(refs)}])',
             f'min_floor = {minf}', f'icon_color = {col(c)}']
    if attr:
        lines.append('attribute_bonus = Dictionary[StringName, int]({' + ", ".join(f'&"{k}": {v}' for k, v in attr.items()) + '})')
    w(f"data/items/{gid}.tres", '[gd_resource type="Resource" script_class="ItemData" format=3]\n\n'
      '[ext_resource type="Script" path="res://core/resources/item_data.gd" id="1"]\n'
      '[ext_resource type="Script" path="res://core/resources/stat_modifier.gd" id="2"]\n\n' + subs + "\n".join(lines) + "\n")

# ---------------------------------------------------------------- affixes
# id, stat, type, min, max, whole, slots (empty = any), weight
AFFIXES = [
 ("hp", "max_hp", FLAT, 6, 14, True, [], 3.0),
 ("armor", "armor", FLAT, 2, 5, True, [HELMET, ARMOR, PANTS, SHOES], 3.0),
 ("stamina", "max_stamina", FLAT, 5, 12, True, [], 2.0),
 ("mana", "max_mana", FLAT, 5, 12, True, [], 2.0),
 ("hp_regen", "hp_regen", FLAT, 0.1, 0.3, False, [], 1.5),
 ("damage", "base_damage", FLAT, 0.6, 1.5, False, [WEAPON, ACC], 2.5),
 ("crit", "crit_chance", FLAT, 0.01, 0.03, False, [WEAPON, ACC, HELMET], 2.0),
 ("crit_dmg", "crit_damage", FLAT, 0.05, 0.15, False, [WEAPON, ACC], 1.5),
 ("atk_speed", "attack_speed", PCT, 0.03, 0.07, False, [WEAPON, ACC], 1.5),
 ("move", "move_speed", FLAT, 3, 8, True, [SHOES, PANTS], 2.0),
 ("cdr", "cooldown_reduction", FLAT, 0.01, 0.03, False, [ACC, HELMET], 1.0),
 ("lifesteal", "lifesteal", FLAT, 0.01, 0.03, False, [WEAPON, ACC], 0.8),
 ("str", "str", FLAT, 1, 2, True, [], 1.2),
 ("agi", "agi", FLAT, 1, 2, True, [], 1.2),
 ("int", "int", FLAT, 1, 2, True, [], 1.2),
 ("luck", "luck", FLAT, 1, 1, True, [ACC], 0.5),
]
for aid, stat, t, lo, hi, whole, slots, weight in AFFIXES:
    w(f"data/affixes/{aid}.tres", f'''[gd_resource type="Resource" script_class="AffixData" format=3]

[ext_resource type="Script" path="res://core/resources/affix_data.gd" id="1"]

[resource]
script = ExtResource("1")
id = &"{aid}"
stat = &"{stat}"
type = {t}
min_value = {float(lo)}
max_value = {float(hi)}
whole = {"true" if whole else "false"}
slots = Array[int]([{", ".join(str(s) for s in slots)}])
weight = {weight}
''')

# ---------------------------------------------------------------- potions
for pid, order, price, heal, mana, action, c in [
        ("hp_potion", 200, 15, 0.4, 0.0, "potion_hp", "e04848"),
        ("mana_potion", 201, 12, 0.0, 0.5, "potion_mana", "4a7aff")]:
    w(f"data/consumables/{pid}.tres", f'''[gd_resource type="Resource" script_class="ConsumableData" format=3]

[ext_resource type="Script" path="res://core/resources/consumable_data.gd" id="1"]

[resource]
script = ExtResource("1")
id = &"{pid}"
display_name_key = "ITEM_{pid.upper()}"
description_key = "ITEM_{pid.upper()}_DESC"
order = {order}
slot = 6
base_price = {price}
heal_ratio = {heal}
mana_ratio = {mana}
action = &"{action}"
icon_color = {col(c)}
''')

# ---------------------------------------------------------------- Hero weapons
# Built from a starting weapon file (same moves), stronger and with a
# usage condition. kind: 0 boss fight, 1 HP below, 2 primary is, 3 god buffs
HERO = [
 ("thunder_maul", "hammer", 2.1, 0, 0.0, "", [("base_damage", 3)]),
 ("blood_reaper", "longsword", 1.7, 1, 0.35, "", [("lifesteal", 0.1)]),
 ("gale_bow", "bow", 1.4, 2, 0.0, "agi", [("attack_speed", 0.1)]),
 ("fate_staff", "staff", 1.5, 3, 2.0, "fate", [("crit_chance", 0.08)]),
]
for i, (hid, base, dmg, kind, value, cid, mods) in enumerate(HERO):
    src = open(os.path.join(ROOT, f"data/weapons/{base}.tres")).read()
    head, res = src.split("[resource]", 1)
    head = head.replace('[gd_resource type="Resource" script_class="WeaponData" load_steps=4 format=3]', '[gd_resource type="Resource" script_class="WeaponData" format=3]')
    head = head.rstrip() + '\n[ext_resource type="Script" path="res://core/resources/hero_condition.gd" id="hc"]\n' \
        '[ext_resource type="Script" path="res://core/resources/stat_modifier.gd" id="sm"]\n\n'
    head += f'[sub_resource type="Resource" id="cond"]\nscript = ExtResource("hc")\nkind = {kind}\nvalue = {float(value)}\nid = &"{cid}"\n\n'
    refs = []
    for j, (st, v) in enumerate(mods):
        head += f'[sub_resource type="Resource" id="hm{j}"]\nscript = ExtResource("sm")\nstat = &"{st}"\nvalue = {float(v)}\n\n'
        refs.append(f'SubResource("hm{j}")')
    res = re.sub(r'^id = .*$', f'id = &"{hid}"', res, flags=re.M)
    res = re.sub(r'^display_name_key = .*$', f'display_name_key = "HERO_{hid.upper()}"', res, flags=re.M)
    res = re.sub(r'^description_key = .*$', f'description_key = "HERO_{hid.upper()}_DESC"', res, flags=re.M)
    res = re.sub(r'^order = .*$', f'order = {300 + i}', res, flags=re.M)
    if re.search(r'^damage_mult = ', res, flags=re.M):
        res = re.sub(r'^damage_mult = .*$', f'damage_mult = {dmg}', res, flags=re.M)
    else:
        res = res.rstrip() + f"\ndamage_mult = {dmg}\n"
    res = res.rstrip() + "\n" + "\n".join([
        "droppable = false", "base_price = 200", "is_hero = true", "hero_rarity = 3",
        'hero_conditions = Array[ExtResource("hc")]([SubResource("cond")])',
        f'modifiers = Array[ExtResource("sm")]([{", ".join(refs)}])']) + "\n"
    w(f"data/hero_weapons/{hid}.tres", head + "[resource]" + res)
print("ok")
