extends Node2D
## Dev tool: captures the current placeholder look of every
## animation / skill / enemy attack / projectile into build/art_ref/raw/ and
## writes build/art_ref/manifest.json + data.json (names, timings).
## tools/gen_art_guide.py turns them into docs/ART_GUIDE.md + sheets.
## Renders into an off-screen SubViewport; the real window is tiny and
## placed off-screen, so nothing shows up on the desktop:
##   flatpak run org.godotengine.Godot --path . --resolution 32x32 --position 6000,6000 res://tests/art_reference.tscn

const OUT := "res://build/art_ref/"
const FEET := Vector2(320, 300)

var _manifest: Array = []
var _world: Node2D
var _vp: SubViewport


func _ready() -> void:
	TranslationServer.set_locale("vi")
	GameState.scene_changes_enabled = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "raw"))
	_vp = SubViewport.new()
	_vp.size = Vector2i(640, 360)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var cam := Camera2D.new()
	cam.position = Vector2(320, 180)
	_vp.add_child(cam)
	cam.make_current()
	var bg := ColorRect.new()
	bg.color = Color("2a2140")
	bg.position = Vector2(-200, -200)
	bg.size = Vector2(1100, 800)
	bg.z_index = -10
	_vp.add_child(bg)
	_world = Node2D.new()
	_vp.add_child(_world)
	var ground := TerrainBlock.new()
	ground.size = Vector2(2000, 60)
	ground.position = Vector2(-600, 300)
	_world.add_child(ground)
	await _frames(3)
	# Optional: -- from=enemies  (skip the parts already captured)
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("from="):
			from = a.trim_prefix("from=")
	if from == "":
		await _player_states()
		await _weapon_attacks()
	if from in ["", "skills"]:
		await _skills()
	if from in ["", "skills", "enemies"]:
		await _enemies()
	await _projectiles()
	await _objects()
	_merge_manifest()
	_save_json("manifest.json", _manifest)
	_save_json("data.json", _data())
	print("art reference: %d captures" % _manifest.size())
	get_tree().quit()


# --- helpers ---------------------------------------------------------------------

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _snap(group: String, name: String, label: String, size: Vector2, center: Vector2 = FEET + Vector2(0, -20)) -> void:
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	var vp := Vector2(img.get_width(), img.get_height())
	var scale := vp / Vector2(640, 360)
	var r := Rect2i(Vector2i((center - size / 2.0) * scale), Vector2i(size * scale))
	r = r.intersection(Rect2i(Vector2i.ZERO, Vector2i(vp)))
	var crop := img.get_region(r)
	crop.resize(int(size.x), int(size.y), Image.INTERPOLATE_NEAREST)
	var file := "%s__%s.png" % [group, name]
	crop.save_png(ProjectSettings.globalize_path(OUT + "raw/" + file))
	_manifest.append({"group": group, "name": name, "label": label, "file": file})


func _player() -> Player:
	var p: Player = load("res://entities/player/player.tscn").instantiate()
	p.position = FEET + Vector2(0, -1)
	_world.add_child(p)
	(p.get_node("Camera2D") as Camera2D).enabled = false
	await _frames(4)
	return p


func _clear() -> void:
	for c in _world.get_children():
		if not c is TerrainBlock:
			c.queue_free()
	await _frames(2)


# --- player ------------------------------------------------------------------------

func _player_states() -> void:
	var size := Vector2(110, 70)
	var states := [
		["idle", "idle", {}], ["run", "run", {}], ["jump", "jump", {}], ["fall", "fall", {}],
		["crouch", "crouch", {}], ["dash", "dash", {}], ["parry", "parry", {}], ["parry_whiff", "parrywhiff", {}],
		["block", "block", {}], ["hurt", "hurt", {"knockback": Vector2.ZERO}], ["stunned", "stunned", {"duration": 2.0}],
		["cast", "castskill", {"duration": 1.0}], ["dead", "dead", {}],
	]
	for s in states:
		var p := await _player()
		if s[0] == "block":
			p.equip_weapon(DataRegistry.weapon(&"sword_shield"))
		if s[0] == "crouch":
			p.set_crouching(true)
		if s[0] == "jump":
			p.velocity.y = -200
		p.state_machine.transition_to(StringName(s[1]), s[2])
		await _frames(2)
		await _snap("player", s[0], "%s.png" % s[0], size)
		p.queue_free()
		await _frames(2)


func _weapon_attacks() -> void:
	for w: WeaponData in DataRegistry.weapons():
		var p := await _player()
		p.equip_weapon(w)
		p.set_facing(1)
		var wname: String = p.get_node("Visual").WEAPON_NAMES[w.weapon_type]
		for hit in w.combo_damage.size():
			p.combo_timer = 1.0
			p.combo_step = hit
			p.stamina.refill()
			p.mana.refill()
			p.state_machine.transition_to(&"attack")
			var dur: float = p.state_machine.current_state.get("_duration")
			var at := w.fire_at if w.is_ranged() else (w.active_start + w.active_end) / 2.0
			await _wait(dur * at + 0.02)
			await _snap("weapon", "%s_%d" % [wname, hit + 1], "attack_%s_%d.png" % [wname, hit + 1], Vector2(130, 70), FEET + Vector2(25, -20))
			await _wait(dur)
			p.state_machine.transition_to(&"idle")
			await _frames(2)
		p.queue_free()
		await _frames(2)


# --- skills ------------------------------------------------------------------------

func _skills() -> void:
	for s: SkillData in DataRegistry.skills():
		await _clear()
		var dummy: Node2D = load("res://entities/enemies/training_dummy/training_dummy.tscn").instantiate()
		dummy.position = FEET + Vector2(60, 0)
		_world.add_child(dummy)
		var p := await _player()
		p.set_facing(1)
		p.global_position = FEET + Vector2(-40, -1)
		var slot := 3 if s.is_ultimate else 0
		p.skills.set_slot(slot, s)
		p.mana.max_value = 999.0
		p.mana.refill()
		p.stamina.refill()
		p.try_cast_skill(slot)
		await _wait(0.1 + float(s.param("delay", 0.0)))  # effects show right after the cast
		var big := String(s.effect_script.resource_path).contains("projectile") and bool(s.param("from_sky", false))
		await _snap("skill", String(s.id), tr(s.name_key), Vector2(260, 200) if big else Vector2(220, 110), FEET + Vector2(10, -70 if big else -30))
	await _clear()


# --- enemies -----------------------------------------------------------------------

const ENEMIES := [
	["ogre", "res://entities/enemies/ogre/ogre.tscn", Vector2(200, 110)],
	["goblin_warrior", "res://entities/enemies/goblin/goblin_warrior.tscn", Vector2(120, 70)],
	["goblin_archer", "res://entities/enemies/goblin/goblin_archer.tscn", Vector2(120, 70)],
	["goblin_mage", "res://entities/enemies/goblin/goblin_mage.tscn", Vector2(120, 70)],
	["lizard_king", "res://entities/enemies/lizard/lizard_king.tscn", Vector2(240, 130)],
	["lizard_hatchling", "res://entities/enemies/lizard/lizard_hatchling.tscn", Vector2(90, 50)],
]


func _enemy(path: String) -> Enemy:
	var e: Enemy = load(path).instantiate()
	e.position = FEET + Vector2(0, -1)
	_world.add_child(e)
	e.set_facing(-1)
	await _frames(4)
	return e


func _enemies() -> void:
	for entry in ENEMIES:
		var id: String = entry[0]
		var size: Vector2 = entry[2]
		var center := FEET + Vector2(0, -size.y * 0.3)
		for st in ["idle", "hurt", "stunned", "dead"]:
			await _clear()
			var e := await _enemy(entry[1])
			match st:
				"hurt": e.state_machine.transition_to(&"hurt")
				"stunned":
					var stun := StatusEffectData.new()
					stun.id = &"ref_stun"
					stun.duration = 3.0
					stun.stuns = true
					e.status_effects.apply(stun)
				"dead": e.health.take_damage(DamageInfo.create(99999.0, null, DamageInfo.Type.TRUE))
			await _wait(0.15 if st != "dead" else 0.3)
			await _snap("enemy_" + id, st, "%s.png" % st, size, center)
		var attacks: Array = (await _enemy(entry[1])).attacks.duplicate()
		var probe := _world.get_child(_world.get_child_count() - 1) as Enemy
		if probe.rage_attack:
			attacks.append(probe.rage_attack)
		for a: EnemyAttackData in attacks:
			await _clear()
			var e := await _enemy(entry[1])
			e.state_machine.transition_to(&"attack", {"attack": a})
			e.set_facing(-1)
			await _wait(a.windup * 0.6)
			await _snap("enemy_" + id, String(a.id) + "_windup", "%s_windup.png" % a.id, size, center)
			await _wait(a.windup * 0.4 + (0.35 if a.leap else minf(a.active * 0.5, 0.08)) + (0.12 if a.spawn_scene else 0.0))
			if a.spawn_at_target:  # rain falls from high above
				await _wait(0.35)
				await _snap("enemy_" + id, String(a.id), "%s.png" % a.id, Vector2(320, 240), FEET + Vector2(0, -110))
			elif a.leap:  # mid-air: taller frame
				await _snap("enemy_" + id, String(a.id), "%s.png" % a.id, size * Vector2(1.2, 2.0), center + Vector2(0, -size.y * 0.5))
			else:
				await _snap("enemy_" + id, String(a.id), "%s.png" % a.id, size * Vector2(1.4 if a.spawn_scene or a.lunge_speed > 0 else 1.0, 1.0), center)
	await _clear()


# --- projectiles & objects ----------------------------------------------------------------

func _projectiles() -> void:
	for n in ["arrow", "poison_arrow", "magic_bolt", "goblin_arrow", "arcane_orb", "acid_glob", "shockwave"]:
		await _clear()
		var proj: Projectile = load("res://entities/projectiles/%s.tscn" % n).instantiate()
		proj.setup(null, DamageInfo.create(1.0, null), Vector2(0.01, 0), 0.0, 99, 0)
		proj.lifetime = 99.0
		proj.position = FEET + Vector2(0, -12 if n != "shockwave" else 0)
		_world.add_child(proj)
		await _frames(3)
		await _snap("projectile", n, "projectiles/%s/fly.png" % n, Vector2(48, 32), FEET + Vector2(0, -12))


func _objects() -> void:
	var items := [
		["campfire", "res://entities/interactables/campfire/campfire.gd", Vector2(60, 50)],
		["chest", "res://entities/interactables/chest/chest.gd", Vector2(60, 44)],
		["chest_open", "res://entities/interactables/chest/chest.gd", Vector2(60, 44)],
		["exit_portal", "res://entities/interactables/exit_portal/exit_portal.gd", Vector2(60, 70)],
		["spikes", "res://entities/hazards/spikes.gd", Vector2(70, 30)],
	]
	for it in items:
		await _clear()
		var n: Node2D = load(it[1]).new()
		n.position = FEET + (Vector2(-24, 0) if it[0] == "spikes" else Vector2.ZERO)
		_world.add_child(n)
		if it[0] == "chest_open":
			n.set("is_open", true)
		await _frames(4)
		await _snap("object", it[0], it[0], it[2], FEET + Vector2(0, -it[2].y * 0.4))
	await _clear()
	var dummy: Node2D = load("res://entities/enemies/training_dummy/training_dummy.tscn").instantiate()
	dummy.position = FEET
	_world.add_child(dummy)
	await _frames(4)
	await _snap("object", "training_dummy", "training_dummy", Vector2(60, 60), FEET + Vector2(0, -24))


# --- data for the guide -------------------------------------------------------------------

func _data() -> Dictionary:
	var skills := []
	for s: SkillData in DataRegistry.skills():
		var source := "Rèn luyện"
		if s.source == SkillData.Source.GOD:
			source = "Thần"
			for b: BuffData in DataRegistry.buffs():
				if b.grants_skill == s and b.god:
					source = tr(b.god.name_key)
		else:
			for t: TrainingTrack in DataRegistry.training_tracks():
				if s in t.skill_pool:
					source = "Rèn luyện " + tr(DataRegistry.attribute(t.attribute).name_key)
		skills.append({"id": String(s.id), "name": tr(s.name_key), "desc": tr(s.description_key), "source": source,
			"ultimate": s.is_ultimate, "effect": s.effect_script.resource_path.get_file().get_basename().trim_suffix("_effect"),
			"from_sky": bool(s.param("from_sky", false)), "count": int(s.param("count", 1)), "radius": float(s.param("radius", 0.0)),
			"cast_time": s.cast_time, "color": s.color.to_html(false)})
	var enemies := []
	for entry in ENEMIES:
		var e: Enemy = load(entry[1]).instantiate()
		var atts := []
		var list: Array = e.attacks.duplicate()
		if e.rage_attack:
			list.append(e.rage_attack)
		for a: EnemyAttackData in list:
			atts.append({"id": String(a.id), "windup": a.windup, "active": a.active, "recovery": a.recovery,
				"parry": a.can_be_parried, "block": a.can_be_blocked, "leap": a.leap, "lunge": a.lunge_speed > 0.0,
				"projectile": a.spawn_scene.resource_path.get_file().get_basename() if a.spawn_scene else "",
				"rain": a.spawn_at_target, "summon": a.summon_scene != null, "heal": a.heal_allies > 0.0,
				"rage_only": a.rage_only, "min_difficulty": a.min_difficulty, "is_rage_attack": a == e.rage_attack})
		enemies.append({"id": entry[0], "name": tr(e.display_name_key), "boss": e.is_boss, "height": e.body_height, "attacks": atts})
		e.free()
	var weapons := []
	for w: WeaponData in DataRegistry.weapons():
		weapons.append({"id": String(w.id), "name": tr(w.display_name_key), "combo": w.combo_damage.size(),
			"duration": w.attack_duration, "ranged": w.is_ranged(), "block": w.can_block,
			"type": ["longsword", "sword_shield", "spear", "hammer", "bow", "staff", "great_shield", "gauntlet"][w.weapon_type]})
	var items := []
	for dir in [DataRegistry.WEAPONS_DIR, DataRegistry.HERO_WEAPONS_DIR, DataRegistry.ITEMS_DIR, DataRegistry.CONSUMABLES_DIR]:
		for it: ItemData in DataRegistry.load_all(dir):
			items.append({"id": String(it.id), "name": tr(it.display_name_key), "slot": ["Vũ khí", "Mũ", "Giáp", "Quần", "Giày", "Phụ kiện", "Tiêu hao"][it.slot],
				"hero": it is WeaponData and (it as WeaponData).is_hero})
	var gods := []
	for g: GodData in DataRegistry.gods():
		gods.append({"id": String(g.id), "name": tr(g.name_key)})
	return {"skills": skills, "enemies": enemies, "weapons": weapons, "items": items, "gods": gods}


## Keeps entries of earlier (partial) runs that this run did not redo.
func _merge_manifest() -> void:
	var f := FileAccess.open(OUT + "manifest.json", FileAccess.READ)
	if f == null:
		return
	var old = JSON.parse_string(f.get_as_text())
	if not old is Array:
		return
	var have := {}
	for m in _manifest:
		have[m.file] = true
	for m in old:
		if not have.has(m.file):
			_manifest.append(m)


func _save_json(name: String, data: Variant) -> void:
	var f := FileAccess.open(OUT + name, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "  "))
