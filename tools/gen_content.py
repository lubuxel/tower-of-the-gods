#!/usr/bin/env python3
"""Generates god / buff / skill / training .tres files (phase 4 content).
Edit the tables below and re-run:  python3 tools/gen_content.py
(You can also edit the generated .tres files directly in Godot.)"""
import os
ROOT = os.path.join(os.path.dirname(__file__), "..")
def w(path, text):
    with open(os.path.join(ROOT, path), "w", encoding="utf-8") as f: f.write(text)
def col(h): return "Color(%.4f, %.4f, %.4f, 1)" % tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def pyval(v):
    if isinstance(v,bool): return "true" if v else "false"
    if isinstance(v,(int,float)): return repr(float(v)) if isinstance(v,float) else str(v)
    if isinstance(v,str):
        if v.startswith("@res:"): return 'EXT:'+v[5:]
        return '"%s"' % v
    if isinstance(v,list): return "[" + ", ".join(pyval(x) for x in v) + "]"
    raise ValueError(v)
FLAT, PCT, MULT = 0, 1, 2

# ---------------------------------------------------------------- effects
STATUS = {
 "earth_stun": dict(duration=1.0, stuns=True, key="EFFECT_STUN"),
 "frost_slow": dict(duration=2.5, mods=[("move_speed",-0.4,PCT)], key="EFFECT_SLOW"),
}
for sid, d in STATUS.items():
    subs=""; refs=[]
    for i,(st,v,t) in enumerate(d.get("mods",[])):
        subs += f'[sub_resource type="Resource" id="m{i}"]\nscript = ExtResource("2")\nstat = &"{st}"\ntype = {t}\nvalue = {v}\n\n'
        refs.append(f'SubResource("m{i}")')
    w(f"data/status_effects/{sid}.tres", f'''[gd_resource type="Resource" script_class="StatusEffectData" format=3]

[ext_resource type="Script" path="res://core/resources/status_effect_data.gd" id="1"]
[ext_resource type="Script" path="res://core/resources/stat_modifier.gd" id="2"]

{subs}[resource]
script = ExtResource("1")
id = &"{sid}"
display_name_key = "{d['key']}"
duration = {d['duration']}
stuns = {"true" if d.get("stuns") else "false"}
modifiers = Array[ExtResource("2")]([{", ".join(refs)}])
''')

# ---------------------------------------------------------------- skills
FX = {"area":"area_burst_effect","proj":"projectile_effect","self":"self_buff_effect","dash":"dash_strike_effect"}
SK = [ # id, source, fx, color, ult, mana, stamina, hp, cd, cast, params
 ("war_cry","GOD","self","ff7a5c",False,15,0,0,14,0.2,{"modifiers":[["damage_mult",0.3,PCT]],"duration":6.0}),
 ("war_judgment","GOD","area","ff5a3a",True,30,0,0,20,0.45,{"damage_mult":4.0,"radius":52.0,"offset_x":28.0,"knockback":280.0,"delay":0.25}),
 ("wind_blades","GOD","proj","8ff0c8",False,12,0,0,6,0.2,{"damage_mult":0.9,"count":3,"spread_deg":20.0,"speed":380.0,"pierce":3}),
 ("wisdom_fireball","GOD","proj","ff9f40",False,15,0,0,5,0.25,{"damage_mult":2.5,"speed":240.0,"damage_type":1,"length":4.0,"thickness":7.0}),
 ("wisdom_meteor","GOD","proj","ff6a2a",True,40,0,0,25,0.4,{"damage_mult":1.6,"count":5,"speed":340.0,"pierce":2,"from_sky":True,"damage_type":1,"length":14.0,"thickness":6.0}),
 ("earth_quake","GOD","area","c08a3e",False,18,0,0,10,0.35,{"damage_mult":1.5,"radius":56.0,"knockback":120.0,"status_effect":"@res:res://data/status_effects/earth_stun.tres"}),
 ("earth_skin","GOD","self","d6a86a",False,12,0,0,15,0.2,{"modifiers":[["armor",60.0,FLAT]],"duration":6.0}),
 ("fate_coin","GOD","self","ffd36b",False,10,0,0,12,0.2,{"modifiers":[["crit_chance",0.3,FLAT]],"duration":6.0}),
 ("blood_rite","GOD","area","c0203a",False,0,0,0.15,8,0.3,{"damage_mult":3.0,"radius":46.0,"knockback":180.0}),
 ("chaos_rift","GOD","area","b35cff",False,16,0,0,9,0.25,{"damage_mult":2.2,"radius":48.0,"offset_x":50.0,"delay":0.4,"knockback":200.0}),
 ("death_reaper","GOD","dash","8a8aa0",True,35,0,0,22,0.3,{"damage_mult":5.0,"distance":140.0,"duration":0.22}),
 ("greed_rain","GOD","proj","ffd36b",False,14,0,0,10,0.3,{"damage_mult":1.2,"count":4,"speed":300.0,"from_sky":True,"length":5.0,"thickness":5.0}),
 ("shadow_step","GOD","dash","6a5a9e",False,12,0,0,6,0.2,{"damage_mult":1.8,"distance":110.0,"duration":0.16}),
 ("str_slam","TRAINING","area","ff7a5c",False,0,25,0,8,0.35,{"damage_mult":1.6,"radius":40.0,"offset_x":16.0,"knockback":200.0,"status_effect":"@res:res://data/status_effects/hammer_stun.tres"}),
 ("str_roar","TRAINING","self","ff7a5c",False,0,20,0,16,0.25,{"modifiers":[["damage_mult",0.25,PCT]],"duration":6.0}),
 ("str_iron","TRAINING","self","ff9f7a",False,0,15,0,14,0.2,{"modifiers":[["armor",50.0,FLAT]],"duration":5.0}),
 ("agi_slash","TRAINING","dash","5ccf6a",False,0,20,0,5,0.15,{"damage_mult":1.5,"distance":100.0,"duration":0.15}),
 ("agi_knives","TRAINING","proj","9be8a5",False,0,15,0,6,0.2,{"damage_mult":0.7,"count":3,"spread_deg":24.0,"speed":420.0}),
 ("agi_haste","TRAINING","self","5ccf6a",False,0,10,0,15,0.15,{"modifiers":[["move_speed",0.3,PCT],["attack_speed",0.25,PCT]],"duration":6.0}),
 ("int_bolt","TRAINING","proj","6aa8ff",False,10,0,0,3,0.2,{"damage_mult":2.0,"speed":360.0,"damage_type":1,"length":8.0,"thickness":4.0}),
 ("int_frost","TRAINING","area","9fd8ff",False,18,0,0,10,0.3,{"damage_mult":1.2,"radius":56.0,"knockback":60.0,"damage_type":1,"status_effect":"@res:res://data/status_effects/frost_slow.tres"}),
 ("int_heal","TRAINING","self","7affb0",False,25,0,0,20,0.3,{"heal_ratio":0.3,"cleanse":True}),
]
def dict_tres(d, ext_map):
    items=[]
    for k,v in d.items():
        s=pyval(v)
        if s.startswith("EXT:"):
            path=s[4:]; s=f'ExtResource("{ext_map[path]}")'
        items.append(f'"{k}": {s}')
    return "{\n" + ",\n".join(items) + "\n}"
for (sid,src,fx,c,ult,mana,stam,hp,cd,cast,params) in SK:
    ext=[f'[ext_resource type="Script" path="res://core/resources/skill_data.gd" id="1"]',
         f'[ext_resource type="Script" path="res://systems/skills/effects/{FX[fx]}.gd" id="2"]']
    ext_map={}
    for v in params.values():
        if isinstance(v,str) and v.startswith("@res:"):
            ext_map[v[5:]]=str(3+len(ext_map)); ext.append(f'[ext_resource type="Resource" path="{v[5:]}" id="{ext_map[v[5:]]}"]')
    w(f"data/skills/{sid}.tres", f'''[gd_resource type="Resource" script_class="SkillData" format=3]

{chr(10).join(ext)}

[resource]
script = ExtResource("1")
id = &"{sid}"
name_key = "SKILL_{sid.upper()}"
description_key = "SKILL_{sid.upper()}_DESC"
color = {col(c)}
source = {0 if src=="GOD" else 1}
is_ultimate = {"true" if ult else "false"}
mana_cost = {float(mana)}
stamina_cost = {float(stam)}
hp_cost_ratio = {float(hp)}
cooldown = {float(cd)}
cast_time = {cast}
effect_script = ExtResource("2")
params = {dict_tres(params, ext_map)}
''')

# ---------------------------------------------------------------- training
for attr, skills in {"str":["str_slam","str_roar","str_iron"],"agi":["agi_slash","agi_knives","agi_haste"],"int":["int_bolt","int_frost","int_heal"]}.items():
    ext="\n".join(f'[ext_resource type="Resource" path="res://data/skills/{s}.tres" id="s{i}"]' for i,s in enumerate(skills))
    w(f"data/training/{attr}.tres", f'''[gd_resource type="Resource" script_class="TrainingTrack" format=3]

[ext_resource type="Script" path="res://core/resources/training_track.gd" id="1"]
[ext_resource type="Script" path="res://core/resources/skill_data.gd" id="2"]
{ext}

[resource]
script = ExtResource("1")
attribute = &"{attr}"
thresholds = Array[int]([10, 20, 35, 50])
skill_pool = Array[ExtResource("2")]([{", ".join(f'ExtResource("s{i}")' for i in range(len(skills)))}])
''')

# ---------------------------------------------------------------- gods
GODS = [ # id, order, dark, color, base, luck
 ("war",0,False,"ff7a5c",12,0), ("wind",1,False,"8ff0c8",12,0), ("wisdom",2,False,"6aa8ff",12,0),
 ("earth",3,False,"c08a3e",12,0), ("fate",4,False,"ffd36b",5,1.5),
 ("blood",5,True,"c0203a",7,0), ("chaos",6,True,"b35cff",7,0), ("death",7,True,"8a8aa0",6,0),
 ("greed",8,True,"e0b030",6,0.5), ("shadow",9,True,"6a5a9e",7,0),
]
for gid,order,dark,c,base,luck in GODS:
    w(f"data/gods/{gid}.tres", f'''[gd_resource type="Resource" script_class="GodData" format=3]

[ext_resource type="Script" path="res://core/resources/god_data.gd" id="1"]

[resource]
script = ExtResource("1")
id = &"{gid}"
name_key = "GOD_{gid.upper()}"
title_key = "GOD_{gid.upper()}_TITLE"
order = {order}
alignment = {1 if dark else 0}
color = {col(c)}
base_weight = {float(base)}
luck_weight = {float(luck)}
''')

# ---------------------------------------------------------------- buffs
C,R,E,L = 0,1,2,3
B = [ # id, god, rarity, max_lvl, benefits, costs, attr_bonus, skill, effect, has_desc
 ("war_blade","war",C,3,[("damage_mult",0.12,PCT)],[],{},None,None,False),
 ("war_eye","war",R,3,[("crit_chance",0.06,FLAT),("crit_damage",0.25,FLAT)],[],{},None,None,False),
 ("war_thirst","war",E,3,[("lifesteal",0.06,FLAT)],[],{},None,None,False),
 ("war_cry_gift","war",R,1,[],[],{},"war_cry",None,False),
 ("war_judgment_gift","war",L,1,[("damage_mult",0.05,PCT)],[],{},"war_judgment",None,False),
 ("wind_swift","wind",C,3,[("move_speed",0.12,PCT)],[],{},None,None,False),
 ("wind_breath","wind",C,3,[("dash_stamina_cost",-0.25,PCT),("stamina_regen",0.2,PCT)],[],{},None,None,False),
 ("wind_fury","wind",R,3,[("attack_speed",0.12,PCT)],[],{},None,None,False),
 ("wind_blades_gift","wind",R,1,[],[],{},"wind_blades",None,False),
 ("wisdom_mind","wisdom",C,3,[("max_mana",25.0,FLAT),("mana_regen",0.4,PCT)],[],{},None,None,False),
 ("wisdom_focus","wisdom",R,3,[("cooldown_reduction",0.08,FLAT)],[],{},None,None,False),
 ("wisdom_fireball_gift","wisdom",R,1,[],[],{},"wisdom_fireball",None,False),
 ("wisdom_meteor_gift","wisdom",L,1,[("max_mana",20.0,FLAT)],[],{},"wisdom_meteor",None,False),
 ("earth_vigor","earth",C,3,[("max_hp",0.15,PCT)],[],{},None,None,False),
 ("earth_hide","earth",C,3,[("armor",12.0,FLAT)],[],{},None,None,False),
 ("earth_endurance","earth",R,3,[("max_stamina",30.0,FLAT),("stamina_regen",0.2,PCT)],[],{},None,None,False),
 ("earth_quake_gift","earth",R,1,[],[],{},"earth_quake",None,False),
 ("earth_skin_gift","earth",E,1,[("armor",5.0,FLAT)],[],{},"earth_skin",None,False),
 ("fate_gold","fate",C,3,[("gold_mult",0.25,PCT)],[],{},None,None,False),
 ("fate_luck","fate",R,3,[],[],{"luck":1},None,None,False),
 ("fate_fortune","fate",E,2,[("crit_damage",0.3,FLAT)],[],{"luck":2},None,None,False),
 ("fate_coin_gift","fate",R,1,[],[],{},"fate_coin",None,False),
 ("blood_pact","blood",R,2,[("damage_mult",0.5,PCT)],[("max_hp",-0.3,PCT)],{},None,None,False),
 ("blood_feast","blood",E,2,[("lifesteal",0.12,FLAT)],[("hp_regen",0.0,MULT)],{},None,None,True),
 ("blood_rite_gift","blood",R,1,[],[("max_hp",-0.1,PCT)],{},"blood_rite",None,False),
 ("chaos_swap","chaos",R,1,[("damage_mult",0.25,PCT)],[],{},None,"chaos_swap",True),
 ("chaos_blast","chaos",E,3,[("explode_chance",0.15,FLAT)],[("armor",-10.0,FLAT)],{},None,None,True),
 ("chaos_rift_gift","chaos",R,1,[],[("crit_chance",-0.03,FLAT)],{},"chaos_rift",None,False),
 ("death_desperation","death",E,3,[],[("hp_regen",0.0,MULT)],{},None,"low_hp_rage",True),
 ("death_edge","death",R,3,[("crit_damage",0.6,FLAT)],[("max_hp",-0.15,PCT)],{},None,None,False),
 ("death_reaper_gift","death",L,1,[],[("max_hp",-0.1,PCT)],{},"death_reaper",None,False),
 ("greed_hoard","greed",R,3,[("gold_mult",0.5,PCT)],[],{"luck":2},None,"greed_tax",True),
 ("greed_rain_gift","greed",R,1,[],[("armor",-5.0,FLAT)],{},"greed_rain",None,False),
 ("shadow_seal","shadow",E,1,[("attack_speed",0.4,PCT),("damage_mult",0.25,PCT)],[("sealed_skill_slots",1.0,FLAT)],{},None,None,True),
 ("shadow_step_gift","shadow",R,1,[],[("max_mana",-0.2,PCT)],{},"shadow_step",None,False),
 ("shadow_veil","shadow",R,3,[("dash_stamina_cost",-0.3,PCT)],[("max_hp",-0.1,PCT)],{},None,None,False),
 # Hero weapon gifts (see HERO_GRANTS / tools/gen_items.py)
 ("war_hero_gift","war",L,1,[],[],{},None,None,True),
 ("blood_hero_gift","blood",E,1,[],[("max_hp",-0.05,PCT)],{},None,None,True),
 ("wind_hero_gift","wind",E,1,[],[],{},None,None,True),
 ("fate_hero_gift","fate",E,1,[],[],{},None,None,True),
]
# buff id -> Hero weapon (data/hero_weapons/) given when the buff is taken
HERO_GRANTS = {"war_hero_gift": "thunder_maul", "blood_hero_gift": "blood_reaper",
               "wind_hero_gift": "gale_bow", "fate_hero_gift": "fate_staff"}
for (bid,god,rar,maxl,ben,cost,attr,skill,effect,has_desc) in B:
    ext=['[ext_resource type="Script" path="res://core/resources/buff_data.gd" id="1"]',
         '[ext_resource type="Script" path="res://core/resources/stat_modifier.gd" id="2"]',
         f'[ext_resource type="Resource" path="res://data/gods/{god}.tres" id="3"]']
    if skill: ext.append(f'[ext_resource type="Resource" path="res://data/skills/{skill}.tres" id="4"]')
    if effect: ext.append(f'[ext_resource type="Script" path="res://systems/buffs/effects/{effect}.gd" id="5"]')
    if bid in HERO_GRANTS: ext.append(f'[ext_resource type="Resource" path="res://data/hero_weapons/{HERO_GRANTS[bid]}.tres" id="6"]')
    subs=""; br=[]; cr=[]
    for i,(st,v,t) in enumerate(ben+cost):
        subs+=f'[sub_resource type="Resource" id="m{i}"]\nscript = ExtResource("2")\nstat = &"{st}"\ntype = {t}\nvalue = {v}\n\n'
        (br if i < len(ben) else cr).append(f'SubResource("m{i}")')
    lines=['[resource]','script = ExtResource("1")',f'id = &"{bid}"','god = ExtResource("3")',f'name_key = "BUFF_{bid.upper()}"',
           f'description_key = "{"BUFF_"+bid.upper()+"_DESC" if has_desc else ""}"',f'rarity = {rar}',f'max_level = {maxl}',
           f'benefits = Array[ExtResource("2")]([{", ".join(br)}])',f'costs = Array[ExtResource("2")]([{", ".join(cr)}])']
    if attr: lines.append('attribute_bonus = Dictionary[StringName, int]({'+", ".join(f'&"{k}": {v}' for k,v in attr.items())+'})')
    if skill: lines.append('grants_skill = ExtResource("4")')
    if effect: lines.append('effect_script = ExtResource("5")')
    if bid in HERO_GRANTS: lines.append('grants_weapon = ExtResource("6")')
    w(f"data/buffs/{bid}.tres", f'[gd_resource type="Resource" script_class="BuffData" format=3]\n\n'+"\n".join(ext)+"\n\n"+subs+"\n".join(lines)+"\n")
print("skills", len(SK), "buffs", len(B), "gods", len(GODS))
