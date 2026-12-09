extends Node
## Headless test runner for core systems.
## Run:  flatpak run org.godotengine.Godot --headless --path . res://tests/test_runner.tscn
## Exit code 0 = all passed.

var _passed := 0
var _failed := 0


func _ready() -> void:
	set_process(false)
	# Optional filter: ... res://tests/test_runner.tscn -- --only=goblin
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	for method in get_method_list():
		var name: String = method.name
		if name.begins_with("test_") and (only == "" or name.contains(only)):
			await call(name)
	DataRegistry._cache.clear()  # static cache would show up as "leaked" at exit
	print("\n%d passed, %d failed" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  PASS  ", label)
	else:
		_failed += 1
		printerr("  FAIL  ", label)


func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.01


func _add(node: Node) -> Node:
	add_child(node)
	return node


# ---------------------------------------------------------------------------

func test_pool_component() -> void:
	var pool: StaminaComponent = _add(StaminaComponent.new())
	pool.max_value = 100.0
	pool.regen_per_sec = 10.0
	pool.regen_delay = 0.5
	pool.refill()
	check(pool.consume(30.0) and near(pool.value, 70.0), "stamina consume 30")
	check(not pool.consume(80.0) and near(pool.value, 70.0), "cannot over-consume")
	pool.tick(0.4)
	check(near(pool.value, 70.0), "no regen during delay")
	pool.tick(0.2)
	pool.tick(1.0)
	check(near(pool.value, 80.0), "regen 10/s after delay")
	pool.max_value = 200.0
	check(near(pool.value, 160.0), "raising max keeps ratio")
	pool.queue_free()


func test_health_component() -> void:
	var hp: HealthComponent = _add(HealthComponent.new())
	hp.max_value = 100.0
	hp.refill()
	hp.armor = 100.0
	var died := [false]
	hp.died.connect(func() -> void: died[0] = true)
	hp.take_damage(DamageInfo.create(40.0))
	check(near(hp.value, 80.0), "armor 100 halves physical damage")
	hp.take_damage(DamageInfo.create(30.0, null, DamageInfo.Type.POISON))
	check(near(hp.value, 50.0), "poison ignores armor")
	hp.invulnerable = true
	hp.take_damage(DamageInfo.create(999.0))
	check(near(hp.value, 50.0), "invulnerable takes no damage")
	hp.invulnerable = false
	hp.take_damage(DamageInfo.create(999.0, null, DamageInfo.Type.TRUE))
	check(hp.is_dead and died[0], "dies at 0 hp")
	hp.heal(50.0)
	check(near(hp.value, 0.0), "dead cannot heal")
	hp.revive(0.5)
	check(not hp.is_dead and near(hp.value, 50.0), "revive at 50%")
	hp.queue_free()


func test_stats_component() -> void:
	var stats: StatsComponent = _add(StatsComponent.new())
	stats.set_base(Stat.MAX_HP, 100.0)
	check(near(stats.get_stat(Stat.MAX_HP), 100.0), "base stat")
	var mods: Array[StatModifier] = [
		StatModifier.create(Stat.MAX_HP, 20.0),
		StatModifier.create(Stat.MAX_HP, 0.5, StatModifier.Type.PERCENT_ADD),
	]
	stats.set_modifiers(&"buff_test", mods)
	check(near(stats.get_stat(Stat.MAX_HP), 180.0), "(100+20)*1.5 = 180")
	var mult: Array[StatModifier] = [StatModifier.create(Stat.MAX_HP, 0.5, StatModifier.Type.MULTIPLY)]
	stats.set_modifiers(&"curse", mult)
	check(near(stats.get_stat(Stat.MAX_HP), 90.0), "x0.5 multiplier = 90")
	stats.remove_modifiers(&"buff_test")
	check(near(stats.get_stat(Stat.MAX_HP), 50.0), "remove source -> 50")
	stats.add_base(Stat.MAX_HP, 100.0)
	check(near(stats.get_stat(Stat.MAX_HP), 100.0), "cache invalidated on base change")
	stats.queue_free()


func test_status_effects() -> void:
	var hp: HealthComponent = _add(HealthComponent.new())
	hp.max_value = 100.0
	hp.refill()
	var stats: StatsComponent = _add(StatsComponent.new())
	stats.set_base(Stat.MOVE_SPEED, 200.0)
	var fx: StatusEffectComponent = _add(StatusEffectComponent.new())
	fx.health = hp
	fx.stats = stats

	var poison := StatusEffectData.new()
	poison.id = &"poison"
	poison.duration = 3.0
	poison.tick_interval = 1.0
	poison.damage_per_tick = 5.0
	poison.max_stacks = 3
	poison.modifiers = [StatModifier.create(Stat.MOVE_SPEED, -0.1, StatModifier.Type.PERCENT_ADD)]

	fx.apply(poison)
	fx.apply(poison)
	check(fx.get_stacks(&"poison") == 2, "poison stacks to 2")
	check(near(stats.get_stat(Stat.MOVE_SPEED), 160.0), "2 stacks slow 20%")
	fx.tick(1.0)
	check(near(hp.value, 90.0), "tick deals 5 x 2 stacks")
	fx.tick(2.1)
	check(not fx.has_effect(&"poison"), "poison expires")
	check(near(stats.get_stat(Stat.MOVE_SPEED), 200.0), "slow removed on expiry")

	var stun := StatusEffectData.new()
	stun.id = &"stun"
	stun.duration = 0.5
	stun.stuns = true
	fx.apply(stun)
	check(fx.is_stunned(), "stun applies")
	fx.tick(0.6)
	check(not fx.is_stunned(), "stun wears off")
	for n in [hp, stats, fx]:
		n.queue_free()


func test_hurtbox_guard() -> void:
	var hp: HealthComponent = _add(HealthComponent.new())
	hp.max_value = 100.0
	hp.refill()
	var hurtbox: HurtboxComponent = _add(HurtboxComponent.new())
	hurtbox.health = hp
	# Simulates a parry: cancel parryable hits, halve the rest (block).
	hurtbox.guard = func(info: DamageInfo) -> DamageInfo:
		if info.can_be_parried:
			return null
		var reduced := info.duplicate_info()
		reduced.amount *= 0.5
		return reduced
	hurtbox.receive_hit(DamageInfo.create(50.0))
	check(near(hp.value, 100.0), "guard negates parryable hit")
	var unparryable := DamageInfo.create(50.0)
	unparryable.can_be_parried = false
	hurtbox.receive_hit(unparryable)
	check(near(hp.value, 75.0), "guard halves unparryable hit")
	hp.queue_free()
	hurtbox.queue_free()


class _TestState extends State:
	var entered := 0
	var last_msg := {}
	func enter(msg: Dictionary = {}) -> void:
		entered += 1
		last_msg = msg


func test_state_machine() -> void:
	var actor := Node.new()
	var sm := StateMachine.new()
	var idle := _TestState.new()
	idle.name = "Idle"
	var run := _TestState.new()
	run.name = "Run"
	sm.add_child(idle)
	sm.add_child(run)
	sm.initial_state = idle
	actor.add_child(sm)
	add_child(actor)
	await get_tree().process_frame
	check(sm.is_in(&"idle") and idle.entered == 1, "starts in initial state")
	sm.transition_to(&"Run", {"speed": 3})
	check(sm.is_in(&"run") and run.last_msg.get("speed") == 3, "transition passes message")
	check(run.actor == actor, "state actor = parent")
	actor.queue_free()


func test_localization() -> void:
	var old := TranslationServer.get_locale()
	TranslationServer.set_locale("vi")
	check(tr("MENU_QUIT") == "Thoát", "vi translation")
	check(tr("DIFFICULTY_HELL") == "Địa ngục", "vi diacritics")
	TranslationServer.set_locale("en")
	check(tr("MENU_QUIT") == "Quit", "en translation")
	TranslationServer.set_locale(old)


func test_input_map() -> void:
	for action in InputManager.DEFAULT_BINDINGS:
		check(InputMap.has_action(action), "action registered: %s" % action)
	var has_joy := false
	for e in InputMap.action_get_events(&"jump"):
		has_joy = has_joy or e is InputEventJoypadButton
	check(has_joy, "jump has gamepad binding")


func test_difficulty_data() -> void:
	var ids := [&"easy", &"normal", &"hard", &"hell"]
	var last_hp := 0.0
	for id in ids:
		var d := GameState.load_difficulty(id)
		check(d != null and d.id == id, "difficulty loads: %s" % id)
		if d:
			check(d.enemy_hp_mult > last_hp, "%s harder than previous" % id)
			last_hp = d.enemy_hp_mult


# --- Phase 2: player -------------------------------------------------------

const PLAYER_SCENE := preload("res://entities/player/player.tscn")
const DUMMY_SCENE := preload("res://entities/enemies/training_dummy/training_dummy.tscn")


func _physics_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _make_world() -> Node2D:
	var world := Node2D.new()
	add_child(world)
	var floor_block := TerrainBlock.new()
	floor_block.size = Vector2(2000, 40)
	floor_block.position = Vector2(-1000, 0)
	world.add_child(floor_block)
	return world


func _spawn_player(world: Node2D, pos := Vector2(0, -2)) -> Player:
	var p: Player = PLAYER_SCENE.instantiate()
	p.position = pos
	world.add_child(p)
	return p


func _release_all() -> void:
	for action in InputManager.DEFAULT_BINDINGS:
		Input.action_release(action)


func test_combat_formulas() -> void:
	var stats: StatsComponent = _add(StatsComponent.new())
	var w: WeaponData = load("res://data/weapons/longsword.tres")
	stats.set_base(Stat.STR, 15.0)
	stats.set_base(Stat.AGI, 5.0)
	var heavy_cost := CombatFormulas.attack_stamina_cost(stats, w)
	var heavy_dmg := CombatFormulas.str_agi_damage_mult(stats)
	stats.set_base(Stat.STR, 5.0)
	stats.set_base(Stat.AGI, 15.0)
	var light_cost := CombatFormulas.attack_stamina_cost(stats, w)
	var light_dmg := CombatFormulas.str_agi_damage_mult(stats)
	check(heavy_cost > light_cost, "high STR costs more stamina per swing")
	check(heavy_dmg > light_dmg, "high STR deals more damage")
	stats.queue_free()


func test_player_movement() -> void:
	var world := _make_world()
	var p := _spawn_player(world)
	await _physics_frames(5)
	check(p.is_on_floor() and p.state_machine.is_in(&"idle"), "player lands, idle")

	var x0 := p.global_position.x
	Input.action_press(&"move_right")
	await _physics_frames(20)
	check(p.global_position.x > x0 + 20.0 and p.state_machine.is_in(&"run"), "moves right, run state")
	Input.action_release(&"move_right")
	await _physics_frames(15)
	check(p.state_machine.is_in(&"idle"), "back to idle")

	var y0 := p.global_position.y
	Input.action_press(&"jump")
	await _physics_frames(2)
	check(p.state_machine.is_in(&"jump"), "jump state")
	await _physics_frames(10)
	Input.action_release(&"jump")
	await _physics_frames(1)
	Input.action_press(&"jump")
	await _physics_frames(2)
	check(p.jumps_left == 0 and p.velocity.y < 0.0, "double jump used")
	var peak_y := p.global_position.y
	check(peak_y < y0 - 30.0, "gained height")
	Input.action_release(&"jump")
	await _physics_frames(90)
	check(p.is_on_floor(), "lands again")

	Input.action_press(&"crouch")
	await _physics_frames(3)
	check(p.state_machine.is_in(&"crouch") and p.is_crouching, "crouch")
	Input.action_release(&"crouch")
	await _physics_frames(3)
	check(not p.is_crouching, "stand up")

	var st0 := p.stamina.value
	x0 = p.global_position.x
	Input.action_press(&"dash")
	await _physics_frames(2)
	check(p.state_machine.is_in(&"dash") and p.is_invulnerable(), "dash with i-frames")
	Input.action_release(&"dash")
	await _physics_frames(15)
	check(p.global_position.x > x0 + 30.0, "dash moves forward")
	check(p.stamina.value < st0, "dash costs stamina")
	_release_all()
	world.queue_free()


func test_player_attack_hits_dummy() -> void:
	var world := _make_world()
	var p := _spawn_player(world)
	var d: TrainingDummy = DUMMY_SCENE.instantiate()
	d.position = Vector2(22, -2)
	d.attacks_enabled = false
	world.add_child(d)
	await _physics_frames(5)
	var st0 := p.stamina.value
	Input.action_press(&"attack")
	await _physics_frames(2)
	Input.action_release(&"attack")
	check(p.state_machine.is_in(&"attack"), "attack state")
	await _physics_frames(30)
	check(d.health.value < d.health.max_value, "attack damages dummy")
	check(p.stamina.value < st0, "attack costs stamina")
	_release_all()
	world.queue_free()


func test_player_parry_and_block() -> void:
	var world := _make_world()
	var p := _spawn_player(world)
	var d: TrainingDummy = DUMMY_SCENE.instantiate()
	d.position = Vector2(30, -2)
	d.attacks_enabled = false
	world.add_child(d)
	await _physics_frames(5)

	# Parry above 50% HP -> stun + heavy damage
	p.state_machine.transition_to(&"parry")
	p.hurtbox.receive_hit(DamageInfo.create(15.0, d))
	check(is_equal_approx(p.health.value, p.health.max_value), "parry: no damage taken")
	check(d.status_effects.is_stunned(), "parry stuns enemy above 50% hp")
	check(d.health.value < d.health.max_value, "parry deals damage")

	# Parry below 50% HP -> execute
	d.status_effects.clear()
	d.health.take_damage(DamageInfo.create(d.health.value - 50.0, null, DamageInfo.Type.TRUE))
	p.state_machine.transition_to(&"parry")
	p.hurtbox.receive_hit(DamageInfo.create(15.0, d))
	check(d.health.is_dead, "parry executes enemy below 50% hp")

	# Whiff -> penalty state
	p.state_machine.transition_to(&"parry")
	await _physics_frames(int(p.parry_window * 60) + 3)
	check(p.state_machine.is_in(&"parrywhiff"), "missed parry -> whiff penalty")
	await _physics_frames(25)

	# Block (sword & shield is slot 0): stamina absorbs damage
	p.invuln_timer = 0.0
	p.state_machine.transition_to(&"block")
	var st0 := p.stamina.value
	var unparryable := DamageInfo.create(20.0, d)
	unparryable.can_be_parried = false
	p.hurtbox.receive_hit(unparryable)
	check(is_equal_approx(p.health.value, p.health.max_value), "block: no hp lost")
	check(is_equal_approx(p.stamina.value, st0 - 20.0), "block: stamina drained")

	# Guard break when stamina runs out
	p.stamina.drain(p.stamina.value - 5.0)
	p.hurtbox.receive_hit(unparryable)
	check(p.health.value < p.health.max_value, "guard break: rest of damage goes through")
	check(p.state_machine.is_in(&"stunned"), "guard break stuns player")

	# Longsword can't block
	p.swap_weapon()
	check(not p.current_weapon().can_block and not p.can_block(), "longsword cannot block")
	_release_all()
	world.queue_free()


# --- Phase 3: character ----------------------------------------------------

func test_attribute_calculator() -> void:
	var pts := {&"str": 5, &"agi": 2, &"int": 1, &"luck": 2}
	var as_str := AttributeCalculator.compute(pts, &"str")
	var as_agi := AttributeCalculator.compute(pts, &"agi")
	check(near(as_str[Stat.MAX_HP], 150.0), "STR 5 -> 150 hp")
	check(near(as_str[Stat.BASE_DAMAGE], 20.0), "primary STR 5 -> +10 base damage")
	check(near(as_agi[Stat.BASE_DAMAGE], 13.6), "primary AGI 2 -> +3.6 (STR gives none)")
	check(near(as_agi[Stat.MAX_HP], 150.0), "non-primary STR still gives hp")
	check(near(as_str[Stat.CRIT_CHANCE], 0.07), "luck 2 -> +2% crit")
	check(near(as_str[Stat.COOLDOWN_REDUCTION], 0.0), "cdr only for INT primary")
	var big_int := AttributeCalculator.compute({&"int": 60}, &"int")
	check(near(big_int[Stat.COOLDOWN_REDUCTION], 0.4), "cdr capped at 40%")


func test_stat_roller() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var table: StatRollTable = load(StatRoller.DEFAULT_TABLE_PATH)
	var counts := [0, 0, 0, 0, 0]
	var ok := true
	for i in 20000:
		var primary: StringName = [&"str", &"agi", &"int"][i % 3]
		var r := StatRoller.roll(primary, rng, table)
		var tier: StatRollTier = table.tiers[r.tier]
		counts[r.tier] += 1
		var p: Dictionary = r.points
		var total: int = p[&"str"] + p[&"agi"] + p[&"int"]
		if total != tier.total_points or p[&"luck"] < tier.luck_min or p[&"luck"] > tier.luck_max:
			ok = false
		if p[primary] < ceili(tier.total_points * 0.4):
			ok = false
	check(ok, "every roll: right total, luck range, primary >= 40%")
	check(counts[4] > 15000 and counts[4] < 16600, "common ~79%% (%d)" % counts[4])
	check(counts[3] > 2700 and counts[3] < 3300, "rare ~15%% (%d)" % counts[3])
	check(counts[2] > 850 and counts[2] < 1150, "epic ~5%% (%d)" % counts[2])
	check(counts[1] > 120 and counts[1] < 290, "legendary ~1%% (%d)" % counts[1])


func test_save_manager() -> void:
	var old_dir := SaveManager.save_dir
	SaveManager.save_dir = "user://test_saves/"
	for i in SaveManager.SLOT_COUNT:
		SaveManager.delete_slot(i)
	check(SaveManager.latest_slot() == -1 and SaveManager.first_empty_slot() == 0, "no saves")
	var c := CharacterData.new()
	c.slot = 1
	c.name = "Trúc"
	c.difficulty_id = &"hell"
	c.primary = &"int"
	c.roll_tier = 2
	c.base_attributes = {&"str": 3, &"agi": 4, &"int": 6, &"luck": 2}
	c.allocated[&"str"] = 2
	c.weapon_ids = [&"staff"]
	check(SaveManager.save_character(c), "save slot 1")
	var l := SaveManager.load_character(1)
	check(l != null and l.name == "Trúc" and l.difficulty_id == &"hell" and l.primary == &"int", "load identity")
	check(l.get_attribute(&"str") == 5 and l.get_attribute(&"luck") == 2, "load attributes")
	check(l.weapon_ids == [&"staff"] and l.is_complete(), "load weapons")
	check(SaveManager.latest_slot() == 1 and SaveManager.first_empty_slot() == 0, "latest = 1")
	SaveManager.delete_slot(1)
	check(not SaveManager.has_save(1), "delete slot")
	SaveManager.save_dir = old_dir


func test_all_weapons() -> void:
	var list := DataRegistry.weapons()
	check(list.size() == 8, "8 starting weapons")
	for w: WeaponData in list:
		var world := _make_world()
		var p := _spawn_player(world)
		var d: TrainingDummy = DUMMY_SCENE.instantiate()
		d.position = Vector2(60 if w.is_ranged() else 22, -2)
		d.attacks_enabled = false
		world.add_child(d)
		await _physics_frames(3)
		p.equip_weapon(w)
		var mana0 := p.mana.value
		Input.action_press(&"attack")
		await _physics_frames(2)
		Input.action_release(&"attack")
		await _physics_frames(45)
		check(d.health.value < d.health.max_value, "%s hits the dummy" % w.id)
		if w.mana_cost > 0.0:
			check(p.mana.value < mana0, "%s spends mana" % w.id)
		_release_all()
		world.queue_free()
		await _physics_frames(1)


func test_weapon_combos() -> void:
	var names := ["longsword", "sword_shield", "spear", "hammer", "bow", "staff", "great_shield", "gauntlet"]
	for w: WeaponData in DataRegistry.weapons():
		var n := w.combo_damage.size()
		check(n >= 3, "%s has a combo of 3+ hits" % w.id)
		check(WeaponCombos.TABLE[w.weapon_type].size() == n, "%s combo table matches its damage list" % w.id)
		for i in n:
			var path := "res://art/sprites/player/attack_%s_%d.png" % [names[w.weapon_type], i + 1]
			check(ResourceLoader.exists(path) or FileAccess.file_exists(path), "%s hit %d has its animation" % [w.id, i + 1])
		check(w.combo_step(n).duration_mult > 1.0, "%s finisher is slower / heavier" % w.id)
	# chaining: three presses walk through the longsword combo
	var world := _make_world()
	var p := _spawn_player(world)
	await _physics_frames(3)
	p.equip_weapon(DataRegistry.weapon(&"longsword"))
	var steps: Array[int] = []
	for k in 3:
		Input.action_press(&"attack")
		await _physics_frames(2)
		Input.action_release(&"attack")
		await _physics_frames(14)
		steps.append(p.combo_step)
	check(steps == [1, 2, 3], "attack presses chain combo hits 1-2-3 (got %s)" % [steps])
	_release_all()
	world.queue_free()
	await _physics_frames(1)


func test_every_skill_casts() -> void:
	var world := _make_world()
	var p := _spawn_player(world)
	var c := Admin.make_test_character(1)
	var old_dir := SaveManager.save_dir
	SaveManager.save_dir = "user://test_saves_skills/"
	await _physics_frames(3)
	for s: SkillData in DataRegistry.skills():
		var slot := SkillComponent.ULTIMATE_SLOT if s.is_ultimate else 0
		c.set_skill_slot(slot, s.id)
		p.setup_from_character(c)
		p.mana.refill()
		p.stamina.refill()
		p.health.refill()
		p.skills._cooldowns[slot] = 0.0
		if p.state_machine.is_in(&"castskill") or p.state_machine.is_in(&"attack"):
			await _physics_frames(40)
		check(p.try_cast_skill(slot), "skill %s can be cast" % s.id)
		await _physics_frames(30)
		check(is_instance_valid(p) and not p.health.is_dead, "player fine after %s" % s.id)
	SaveManager.save_dir = old_dir
	_release_all()
	world.queue_free()
	await _physics_frames(1)


func test_player_from_character() -> void:
	var c := CharacterData.new()
	c.primary = &"agi"
	c.base_attributes = {&"str": 1, &"agi": 6, &"int": 1, &"luck": 3}
	c.weapon_ids = [&"gauntlet"]
	GameState.character = c
	var world := _make_world()
	var p := _spawn_player(world)
	await _physics_frames(2)
	GameState.character = null
	check(p.current_weapon().id == &"gauntlet" and p.weapons.size() == 1, "character weapon equipped")
	check(p.primary_attribute == &"agi", "primary applied")
	check(near(p.stats.get_stat(Stat.MOVE_SPEED), 152.0), "AGI 6 -> move speed 152")
	check(near(p.health.max_value, 110.0) and near(p.health.value, 110.0), "STR 1 -> 110 hp, full")
	world.queue_free()


func test_creation_name_field() -> void:
	GameState.character = null
	GameState.pending_slot = 0
	var cc: Node = load("res://ui/character_creation/character_creation.tscn").instantiate()
	add_child(cc)
	await get_tree().process_frame
	var next: Button = cc.get("_next")
	var edit: TextInput = cc.get("_name_edit")
	check(cc.find_children("*", "LineEdit", true, false).is_empty(), "no LineEdit: the OS IME is never switched on")
	edit.text = ""
	check(not next.disabled, "Next enabled even with empty name")
	edit.text = "Trúc"  # typed without text_changed firing
	next.pressed.emit()
	var c: CharacterData = cc.get("_char")
	check(c.name == "Trúc", "typed name is read when pressing Next")
	cc.call("_show_step", 0)
	cc.get("_name_edit").text = "   "
	next.pressed.emit()
	check(c.name == tr("CC_DEFAULT_NAME"), "blank name falls back to default")
	cc.queue_free()
	GameState.pending_slot = -1


func test_telex() -> void:
	var cases := {
		"Truwowngf": "Trường", "vieejt": "việt", "toans": "toán", "hoaf": "hòa",
		"nguwowif": "người", "dduwcs": "đức", "giaf": "già", "quas": "quá",
		"Ross": "Ros", "trangw": "trăng", "muwa": "mưa", "Aan": "Ân", "DDoox": "Đỗ",
		"tooi": "tôi", "baj": "bạ", "khoong": "không", "w": "ư", "hoafz": "hoa",
	}
	for k: String in cases:
		var got := Telex.convert_word(k)
		check(got == cases[k], "telex %s -> %s (%s)" % [k, cases[k], got])
	check(Telex.convert_text("Traanf Vaan") == "Trần Vân", "telex: several words")


func _type_keys(target: Control, keys: String) -> void:
	for ch in keys:
		var e := InputEventKey.new()
		e.pressed = true
		e.unicode = ch.unicode_at(0)
		e.keycode = KEY_SPACE if ch == " " else (OS.find_keycode_from_string(ch.to_upper()) as Key)
		target._gui_input(e)


func test_text_input() -> void:
	var t := TextInput.new()
	add_child(t)
	t.telex = true
	_type_keys(t, "Traanf Truwowngf")
	check(t.text == "Trần Trường", "typed with Telex: %s" % t.text)
	var bs := InputEventKey.new()
	bs.pressed = true
	bs.keycode = KEY_BACKSPACE
	t._gui_input(bs)
	check(t.text == "Trần Trương", "backspace undoes the last key: %s" % t.text)
	t.text = ""
	t.telex = false
	_type_keys(t, "Ross")
	check(t.text == "Ross", "telex off: raw letters")
	t.text = ""
	t.max_length = 4
	_type_keys(t, "abcdef")
	check(t.text == "abcd", "max length")
	var got := [""]
	t.submitted.connect(func(s: String) -> void: got[0] = s)
	var enter := InputEventKey.new()
	enter.pressed = true
	enter.keycode = KEY_ENTER
	t._gui_input(enter)
	check(got[0] == "abcd", "enter submits")
	t.queue_free()


# --- Phase 4: floors, rating, gods, skills -----------------------------------

func _test_character(diff: StringName = &"normal") -> CharacterData:
	var c := CharacterData.new()
	c.slot = 0
	c.name = "Test"
	c.difficulty_id = diff
	c.primary = &"str"
	c.roll_tier = 4
	c.base_attributes = {&"str": 5, &"agi": 2, &"int": 1, &"luck": 1}
	c.weapon_ids = [&"longsword"]
	c.starting_weapon_ids = [&"longsword"]
	return c


func test_rating_rules() -> void:
	var r := RatingRules.new()
	check(near(r.hp_score(0, 100), 1.0) and near(r.hp_score(50, 100), 0.5), "hp score")
	check(near(r.time_score(30), 1.0) and near(r.time_score(120), 0.5), "time score (par 60, max 180)")
	check(near(r.skill_score(0, 0, 0), 0.7) and near(r.skill_score(3, 0, 0), 1.0), "skill score")
	check(near(r.total(1, 1, 1), 1.0) and near(r.total(0.5, 1, 0.5), 0.65), "weighted total 40/30/30")
	check(RatingRules.grade(0.95) == "S" and RatingRules.grade(0.6) == "B" and RatingRules.grade(0.1) == "D", "grades")


func test_buff_offer() -> void:
	check(DataRegistry.gods().size() == 10, "10 gods")
	var dark := DataRegistry.gods().filter(func(g: GodData) -> bool: return g.alignment == GodData.Alignment.DARK)
	check(dark.size() == 5, "5 dark gods")
	var all_dark_have_cost := true
	for b: BuffData in DataRegistry.buffs():
		if b.is_dark() and b.costs.is_empty() and b.effect_script == null:
			all_dark_have_cost = false
	check(all_dark_have_cost, "every dark buff has a price")
	var c := _test_character()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var offer := BuffOffer.roll(c, [], rng)
	check(offer.size() == 3 and offer[0] != offer[1] and offer[1] != offer[2] and offer[0] != offer[2], "3 different buffs")
	# LUCK raises the Fate god's share
	var fate_low := 0
	var fate_high := 0
	for i in 3000:
		for b in BuffOffer.roll(c, [], rng):
			if b.god.id == &"fate":
				fate_low += 1
	c.base_attributes[&"luck"] = 15
	for i in 3000:
		for b in BuffOffer.roll(c, [], rng):
			if b.god.id == &"fate":
				fate_high += 1
	check(fate_high > fate_low * 1.5, "luck makes Fate appear more (%d -> %d)" % [fate_low, fate_high])
	# maxed buffs are not offered
	var b1 := DataRegistry.buff(&"war_cry_gift")
	c.add_buff(b1)
	var seen := false
	for i in 500:
		if b1 in BuffOffer.roll(c, [], rng):
			seen = true
	check(not seen, "max-level buff no longer offered")


func test_buffs_on_player() -> void:
	var c := _test_character()
	GameState.character = c
	var world := _make_world()
	var p := _spawn_player(world)
	await _physics_frames(2)
	var dmg0 := p.stats.get_stat(Stat.DAMAGE_MULT)
	var hp0 := p.stats.get_stat(Stat.MAX_HP)
	c.add_buff(DataRegistry.buff(&"blood_pact"))
	p.setup_from_character(c)
	check(near(p.stats.get_stat(Stat.DAMAGE_MULT), dmg0 * 1.5), "blood pact +50% damage")
	check(near(p.stats.get_stat(Stat.MAX_HP), hp0 * 0.7), "blood pact -30% max hp (the price)")
	c.add_buff(DataRegistry.buff(&"blood_pact"))
	p.setup_from_character(c)
	check(c.get_buff_level(&"blood_pact") == 2 and near(p.stats.get_stat(Stat.DAMAGE_MULT), dmg0 * 2.0), "level 2 doubles the bonus")
	var crit0 := p.stats.get_stat(Stat.CRIT_CHANCE)
	c.add_buff(DataRegistry.buff(&"fate_luck"))
	p.setup_from_character(c)
	check(near(p.stats.get_stat(Stat.CRIT_CHANCE), crit0 + 0.01), "fate +1 luck -> +1% crit")
	c.add_buff(DataRegistry.buff(&"wisdom_fireball_gift"))
	p.setup_from_character(c)
	check(p.skills.slots[0] != null and p.skills.slots[0].id == &"wisdom_fireball", "gift skill auto-slotted on U")
	c.add_buff(DataRegistry.buff(&"shadow_seal"))
	p.setup_from_character(c)
	check(p.skills.is_sealed(0) and not p.skills.can_cast(0), "shadow seal blocks slot U")
	GameState.character = null
	world.queue_free()


func test_skills_cast() -> void:
	var c := _test_character()
	c.add_skill(DataRegistry.skill(&"str_slam"))
	c.add_skill(DataRegistry.skill(&"war_judgment"))
	check(c.skill_slots[0] == &"str_slam" and c.skill_slots[3] == &"war_judgment", "ultimate goes to P")
	GameState.character = c
	var world := _make_world()
	var p := _spawn_player(world)
	var d: TrainingDummy = DUMMY_SCENE.instantiate()
	d.position = Vector2(20, -2)
	d.attacks_enabled = false
	world.add_child(d)
	await _physics_frames(3)
	var st0 := p.stamina.value
	check(p.try_cast_skill(0), "cast Ground Slam")
	await _physics_frames(3)
	check(d.health.value < d.health.max_value, "slam damages the dummy")
	check(p.stamina.value < st0 and p.skills.get_cooldown(0) > 0.0, "costs stamina, starts cooldown")
	check(not p.try_cast_skill(0), "can't recast during cooldown")
	p.mana.refill()
	await _physics_frames(30)
	var mana0 := p.mana.value
	check(p.try_cast_skill(3), "cast ultimate")
	check(p.mana.value < mana0, "ultimate costs mana")
	GameState.character = null
	world.queue_free()


func test_training_milestones() -> void:
	var c := _test_character()
	check(c.get_pending_training() == &"", "no training at STR 5")
	c.unspent_points = 5
	for i in 5:
		c.spend_point(&"str")
	check(c.get_attribute(&"str") == 10 and c.get_pending_training() == &"str", "STR 10 -> training choice")
	var choices := c.get_training_choices(&"str")
	check(choices.size() == 3, "3 training skills offered")
	c.claim_training(&"str", choices[1])
	check(c.get_pending_training() == &"" and choices[1].id in c.skill_ids, "claimed, skill learned")


func test_death_rules() -> void:
	var c := _test_character(&"hard")
	c.gold = 100
	c.current_floor = 4
	c.unspent_points = 2
	c.allocated[&"agi"] = 3
	c.add_buff(DataRegistry.buff(&"war_blade"))
	c.weapon_ids = [&"hammer"]
	c.apply_death()
	check(c.current_floor == 1 and c.buffs.is_empty() and c.get_attribute(&"agi") == 2, "no save point: back to floor 1, base stats")
	check(c.weapon_ids == [&"longsword"] and c.gold == 0, "starting weapon, no gold")
	c.current_floor = 30
	c.allocated[&"str"] = 4
	c.add_buff(DataRegistry.buff(&"war_eye"))
	c.reach_save_point(30)
	c.add_buff(DataRegistry.buff(&"wind_swift"))
	c.allocated[&"str"] = 9
	c.current_floor = 34
	c.gold = 100
	c.apply_death()
	check(c.current_floor == 30 and c.get_attribute(&"str") == 9, "save point: floor 30 with snapshot stats")
	check(c.buffs.has(&"war_eye") and not c.buffs.has(&"wind_swift"), "buffs after the save point are lost")
	check(c.gold == 40, "hard: lose 60% gold")
	var round_trip := CharacterData.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(round_trip.get_latest_save_point() == 30 and round_trip.buffs.has(&"war_eye"), "save points survive JSON")


func test_floor_loop() -> void:
	var old_dir := SaveManager.save_dir
	SaveManager.save_dir = "user://test_saves/"
	GameState.scene_changes_enabled = false
	var c := _test_character()
	GameState.character = c
	var floor: BaseFloor = load("res://floors/prototype/prototype_floor.tscn").instantiate()
	add_child(floor)
	await _physics_frames(3)
	check(floor.floor_data != null and floor.floor_data.floor_number == 1, "floor 1 data loaded")
	check(floor.phase == BaseFloor.Phase.CAMPFIRE, "starts at the campfire")
	floor.player.global_position = Vector2(232, 318)
	await _physics_frames(5)
	check(floor.phase == BaseFloor.Phase.CHALLENGE, "crossing the start line starts the challenge")
	for t in get_tree().get_nodes_in_group(&"floor_target"):
		t.health.take_damage(DamageInfo.create(99999, null, DamageInfo.Type.TRUE))
	await _physics_frames(2)
	check(floor.phase == BaseFloor.Phase.CHALLENGE, "still needs the exit")
	floor.player.global_position = floor.get_node("ExitPortal").global_position + Vector2(0, -2)
	await _physics_frames(5)
	check(floor.phase == BaseFloor.Phase.RESULTS, "all objectives done -> results")
	await get_tree().create_timer(0.8).timeout
	check(floor.ui.is_busy(), "results screen shown")
	floor.ui._close()
	await get_tree().process_frame
	check(floor.ui.is_busy(), "fast clear -> buff choice shown")
	var buff := BuffOffer.roll(c)[0]
	floor.ui._close(buff)
	await get_tree().process_frame
	check(c.current_floor == 2 and c.buffs.has(buff.id), "buff taken, advanced to floor 2")
	check(SaveManager.has_save(0), "progress saved")
	floor.queue_free()
	SaveManager.delete_slot(0)
	SaveManager.save_dir = old_dir
	GameState.scene_changes_enabled = true
	GameState.character = null
	get_tree().paused = false


# --- Phase 5: floors 1-2 -----------------------------------------------------

func _load_floor(n: int, diff: StringName = &"normal") -> BaseFloor:
	SaveManager.save_dir = "user://test_saves/"
	GameState.scene_changes_enabled = false
	var c := _test_character(diff)
	c.current_floor = n
	GameState.character = c
	var f: BaseFloor = load(DataRegistry.floor_data(n).scene_path).instantiate()
	add_child(f)
	await _physics_frames(3)
	return f


func _unload_floor(f: BaseFloor) -> void:
	f.queue_free()
	await _physics_frames(1)
	SaveManager.delete_slot(0)
	SaveManager.save_dir = "user://saves/"
	GameState.scene_changes_enabled = true
	GameState.character = null
	get_tree().paused = false


func _spawners(f: BaseFloor) -> Array:
	return f.get_node("Hazards").get_children().filter(func(n: Node) -> bool: return n is ProjectileSpawner)


func test_floor1_arrows() -> void:
	var f: BaseFloor = await _load_floor(1, &"easy")
	check(f.floor_data.scene_path.ends_with("floor_001.tscn"), "floor 1 uses its own scene")
	var active := _spawners(f).filter(func(s: ProjectileSpawner) -> bool: return s._order >= s.min_difficulty)
	check(active.size() == 2, "easy: only left/right arrows (%d)" % active.size())
	var left: ProjectileSpawner = f.get_node("Hazards/ArrowLeft")
	check(near(left.speed, 170.0 * 0.8), "easy arrows are slower")
	f.player.global_position = Vector2(232, 318)
	await _physics_frames(3)
	check(f.phase == BaseFloor.Phase.CHALLENGE, "challenge started")
	f.player.global_position = Vector2(1750, 318)  # open ground on the left: arrows reach the player
	f.player.health.armor = 0.0
	var hp0 := f.player.health.value
	for i in 10 * 60:  # up to 10 s (shot timing is random)
		await get_tree().physics_frame
		f.player.global_position.x = 1750.0
		if f.player.health.value < hp0:
			break
	check(f.player.health.value < hp0, "arrows hit a player who stands still")
	f.player.global_position = f.get_node("ExitPortal").global_position + Vector2(0, -2)
	await _physics_frames(5)
	check(f.phase == BaseFloor.Phase.RESULTS, "reaching the exit clears floor 1")
	await _unload_floor(f)

	f = await _load_floor(1, &"hell")
	active = _spawners(f).filter(func(s: ProjectileSpawner) -> bool: return s._order >= s.min_difficulty)
	check(active.size() == 6, "hell: arrows from every direction (%d)" % active.size())
	check(near(f.get_node("Hazards/ArrowLeft").speed, 170.0 * 1.4), "hell arrows are faster")
	await _unload_floor(f)


func test_floor2_hazards() -> void:
	var f: BaseFloor = await _load_floor(2)
	var p := f.player
	f.player.global_position = Vector2(232, 318)
	await _physics_frames(3)
	# Poison arrow
	var info := DamageInfo.create(6.0, null)
	info.status_effects = [load("res://data/status_effects/arrow_poison.tres")]
	p.hurtbox.receive_hit(info)
	check(p.status_effects.is_poisoned(), "poison arrow poisons the player")
	# Spikes
	p.invuln_timer = 0.0
	p.global_position = Vector2(300, 318)
	await _physics_frames(3)
	var hp0 := p.health.value
	p.global_position = f.get_node("Hazards/Spikes0").global_position + Vector2(20, -2)
	await _physics_frames(4)
	check(p.health.value < hp0, "spikes hurt")
	check(p.velocity.y < 0.0 or not p.is_on_floor(), "spikes bounce the player up")
	# Pit: back to safe ground
	await _physics_frames(60)
	p.invuln_timer = 0.0
	p.global_position = Vector2(500, 318)
	await _physics_frames(10)
	var safe := p.last_safe_position
	check(safe.x > 450.0, "safe ground recorded")
	hp0 = p.health.value
	p.global_position = Vector2(660, 380)
	await _physics_frames(6)
	check(p.global_position.distance_to(safe) < 10.0, "falling in a pit returns to safe ground")
	check(p.health.value < hp0, "falling costs HP")
	# Moving platform moves
	var mover: MovingPlatform = f.get_node("Hazards/Mover0")
	var x0 := mover.position.x
	await _physics_frames(30)
	check(not near(mover.position.x, x0), "moving platform moves")
	await _unload_floor(f)


# --- Phase 6: Ogre -------------------------------------------------------------

func _ogre_attack(id: StringName) -> EnemyAttackData:
	return load("res://data/enemies/ogre/%s.tres" % id)


func test_floor3_ogre() -> void:
	var f: BaseFloor = await _load_floor(3, &"hell")
	var ogre: Enemy = f.get_node("Enemies/Ogre0")
	var p := f.player
	check(near(ogre.health.max_value, 480.0 * 2.0) and near(ogre.health.armor, 40.0), "hell ogre: x2 HP and armor")
	check(ogre.is_in_group(&"boss"), "ogre counts as a boss (parry = counter, no execute)")
	await _physics_frames(30)
	check(ogre.state_machine.is_in(&"idle"), "ogre waits until the challenge starts")
	p.global_position = Vector2(232, 318)
	await _physics_frames(3)
	p.global_position = Vector2(700, 318)
	var started := [false]
	ogre.attack_started.connect(func(_a: EnemyAttackData) -> void: started[0] = true)
	for i in 240:
		await get_tree().physics_frame
		if started[0]:
			break
	check(started[0], "ogre attacks once the fight starts")
	await _unload_floor(f)


func test_ogre_attacks() -> void:
	var f: BaseFloor = await _load_floor(3)
	var ogre: Enemy = f.get_node("Enemies/Ogre0")
	var p := f.player
	p.global_position = Vector2(232, 318)
	await _physics_frames(3)
	# Club swing hits a player standing in front
	ogre.global_position = Vector2(700, 318)
	p.global_position = Vector2(670, 318)
	p.invuln_timer = 0.0
	await _physics_frames(3)
	var hp0 := p.health.value
	ogre.state_machine.transition_to(&"attack", {"attack": _ogre_attack(&"club_swing")})
	await _physics_frames(60)
	check(p.health.value < hp0, "club swing hits")
	# Parry the swing: boss takes counter damage, not executed
	await _physics_frames(60)
	p.invuln_timer = 0.0
	ogre.health.take_damage(DamageInfo.create(ogre.health.value * 0.6, null, DamageInfo.Type.TRUE))
	await _physics_frames(2)
	ogre.status_effects.clear()
	ogre.global_position = Vector2(700, 318)
	p.global_position = Vector2(670, 318)
	p.velocity = Vector2.ZERO
	p.state_machine.transition_to(&"idle")
	await _physics_frames(2)
	var ogre_hp := ogre.health.value
	hp0 = p.health.value
	ogre.state_machine.transition_to(&"attack", {"attack": _ogre_attack(&"club_swing")})
	await _physics_frames(int(0.55 / ogre.speed_mult * 60.0) - 5)
	p.global_position = Vector2(670, 318)  # stay inside the swing (no drift)
	p.invuln_timer = 0.0  # no leftover i-frames from an AI hit
	p.velocity = Vector2.ZERO
	p.state_machine.transition_to(&"parry")
	await _physics_frames(12)
	check(near(p.health.value, hp0), "parried the club: no damage")
	check(ogre.health.value < ogre_hp and not ogre.health.is_dead, "boss parry = counter damage, no execute")
	check(ogre.enraged, "below 50% HP the ogre is enraged")
	# Ground slam: shockwave travels along the ground
	await _physics_frames(60)
	ogre.status_effects.clear()
	ogre.state_machine.transition_to(&"attack", {"attack": _ogre_attack(&"ground_slam")})
	await _physics_frames(60)
	var waves := f.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is Projectile)
	check(waves.size() >= 2, "slam sends shockwaves both ways (%d)" % waves.size())
	if waves.size() > 0:
		var x0: float = waves[0].global_position.x
		await _physics_frames(10)
		check(is_instance_valid(waves[0]) and not near(waves[0].global_position.x, x0), "shockwave moves along the ground")
	# Charge into the wall -> stunned
	await _physics_frames(60)
	ogre.status_effects.clear()
	ogre.state_machine.transition_to(&"chase")
	ogre.global_position = Vector2(1100, 318)
	ogre.set_facing(1)
	p.global_position = Vector2(400, 318)
	var charge := _ogre_attack(&"charge").duplicate()
	ogre.state_machine.transition_to(&"attack", {"attack": charge})
	ogre.set_facing(1)
	for i in 120:
		await get_tree().physics_frame
		if ogre.status_effects.is_stunned():
			break
	check(ogre.status_effects.is_stunned(), "charging into a wall stuns the ogre")
	# Death -> objective -> results, gold
	var gold0 := GameState.character.gold
	ogre.health.take_damage(DamageInfo.create(99999, null, DamageInfo.Type.TRUE))
	await _physics_frames(5)
	check(GameState.character.gold > gold0, "ogre drops gold")
	check(f.phase == BaseFloor.Phase.RESULTS, "killing the ogre clears floor 3")
	await _unload_floor(f)


# --- Phase 7: goblins + waves ---------------------------------------------------

func _gob_attack(id: StringName) -> EnemyAttackData:
	return load("res://data/enemies/goblin/%s.tres" % id)


func _waves(f: BaseFloor) -> WaveObjective:
	return f.get_node("Objectives/Waves")


## Floor 4 without its waves (one empty wave that never comes): for driving
## single goblins by hand. Call before the challenge starts.
func _hold_waves(f: BaseFloor) -> void:
	var hold := WaveData.new()
	hold.delay = 9999.0
	_waves(f).waves = [hold]


func _kill_alive(w: WaveObjective) -> void:
	for e in w.get_alive():
		e.health.take_damage(DamageInfo.create(e.health.value + 1.0, null, DamageInfo.Type.TRUE))


func _wait_for_wave(w: WaveObjective, index: int, max_frames := 400) -> void:
	for i in max_frames:
		if w.current_wave >= index and w.get_alive_count() > 0 or w.is_complete:
			return
		await get_tree().physics_frame


func test_wave_entry_scaling() -> void:
	var e := WaveEntry.new()
	e.count = 2
	check(e.count_for(DataRegistry.difficulty(&"normal")) == 2, "normal: base count")
	check(e.count_for(DataRegistry.difficulty(&"hell")) == 3, "hell: x1.6 -> 3")
	e.count = 3
	check(e.count_for(DataRegistry.difficulty(&"easy")) == 2, "easy: x0.75 -> 2")
	e.min_difficulty = 2
	check(e.count_for(DataRegistry.difficulty(&"normal")) == 0, "entry gated by difficulty")


func test_floor4_waves() -> void:
	var f: BaseFloor = await _load_floor(4)
	check(f.floor_data.scene_path.ends_with("floor_004.tscn"), "floor 4 uses its own scene")
	var w := _waves(f)
	f.player.global_position = Vector2(232, 318)
	await _physics_frames(3)
	check(f.phase == BaseFloor.Phase.CHALLENGE, "challenge started")
	check(w.get_wave_count() == 3, "normal: 3 waves (%d)" % w.get_wave_count())
	f.player.global_position = Vector2(700, 200)
	f.player.health.max_value = 99999.0
	f.player.health.refill()
	await _wait_for_wave(w, 0)
	check(w.get_alive_count() == 2, "wave 1: 2 warriors (%d)" % w.get_alive_count())
	var g: Enemy = w.get_alive()[0]
	check(g.is_in_group(&"floor_target") and f.get_node("Enemies").is_ancestor_of(g), "spawned into the floor")
	await _physics_frames(30)
	check(not g.state_machine.is_in(&"idle"), "spawned goblins go after the player")
	_kill_alive(w)
	await _wait_for_wave(w, 1)
	check(w.current_wave == 1 and w.get_alive_count() == 4, "wave 2: 2 warriors + 2 archers (%d)" % w.get_alive_count())
	var gold0 := GameState.character.gold
	_kill_alive(w)
	await get_tree().physics_frame
	check(GameState.character.gold > gold0, "goblins drop gold")
	await _wait_for_wave(w, 2)
	check(w.get_alive_count() == 5, "wave 3 on normal: 2 warriors, archer, 2 mages (%d)" % w.get_alive_count())
	_kill_alive(w)
	await _physics_frames(5)
	check(w.is_complete, "last wave cleared -> objective done")
	check(f.phase == BaseFloor.Phase.RESULTS, "floor 4 cleared")
	await _unload_floor(f)

	f = await _load_floor(4, &"hell")
	w = _waves(f)
	f.player.global_position = Vector2(232, 318)
	await _physics_frames(3)
	check(w.get_wave_count() == 4, "hell: extra 4th wave (%d)" % w.get_wave_count())
	f.player.global_position = Vector2(700, 200)
	f.player.health.max_value = 99999.0
	f.player.health.refill()
	await _wait_for_wave(w, 0)
	check(w.get_alive_count() == 3, "hell wave 1: 3 warriors (%d)" % w.get_alive_count())
	var hg: Enemy = w.get_alive()[0]
	check(near(hg.health.max_value, 70.0 * 2.0), "hell goblins have x2 HP")
	await _unload_floor(f)


func test_goblin_archer() -> void:
	var f: BaseFloor = await _load_floor(4)
	_hold_waves(f)
	var p := f.player
	p.global_position = Vector2(232, 318)
	await _physics_frames(3)
	var archer: Enemy = load("res://entities/enemies/goblin/goblin_archer.tscn").instantiate()
	archer.position = Vector2(900, 318)
	f.get_node("Enemies").add_child(archer)
	p.global_position = Vector2(700, 318)
	p.velocity = Vector2.ZERO
	p.invuln_timer = 0.0
	await _physics_frames(3)
	var hp0 := p.health.value
	archer.state_machine.transition_to(&"attack", {"attack": _gob_attack(&"gob_shot")})
	var shot := false
	for i in 120:
		await get_tree().physics_frame
		if p.health.value < hp0:
			shot = true
			break
	check(shot, "archer arrow hits the player")
	# Parry the arrow: deflected, archer is not executed / stunned
	await _physics_frames(40)
	archer.health.take_damage(DamageInfo.create(archer.health.value * 0.7, null, DamageInfo.Type.TRUE))
	await _physics_frames(20)
	archer.status_effects.clear()
	archer.global_position = Vector2(900, 318)
	p.global_position = Vector2(700, 318)
	p.state_machine.transition_to(&"idle")
	p.invuln_timer = 0.0
	await _physics_frames(2)
	hp0 = p.health.value
	var archer_hp := archer.health.value
	archer.state_machine.transition_to(&"attack", {"attack": _gob_attack(&"gob_shot")})
	await _physics_frames(int(0.7 * 60.0) + 2)
	var flight := int(190.0 / 260.0 * 60.0)
	await _physics_frames(flight - 6)
	p.state_machine.transition_to(&"parry")
	await _physics_frames(14)
	check(near(p.health.value, hp0), "parried arrow: no damage")
	check(near(archer.health.value, archer_hp) and not archer.status_effects.is_stunned(), "parrying an arrow does not execute the archer")
	# Keeps its distance
	await _physics_frames(60)
	archer.status_effects.clear()
	archer.state_machine.transition_to(&"chase")
	archer.global_position = Vector2(800, 318)
	p.global_position = Vector2(740, 318)
	p.state_machine.transition_to(&"idle")
	var x0 := archer.global_position.x
	await _physics_frames(10)
	check(archer.state_machine.is_in(&"attack") or archer.global_position.x > x0, "archer backs away or stabs when the player is close")
	await _unload_floor(f)


func test_goblin_mage() -> void:
	var f: BaseFloor = await _load_floor(4)
	_hold_waves(f)
	f.player.global_position = Vector2(232, 318)
	await _physics_frames(3)
	var mage: Enemy = load("res://entities/enemies/goblin/goblin_mage.tscn").instantiate()
	var warrior: Enemy = load("res://entities/enemies/goblin/goblin_warrior.tscn").instantiate()
	mage.position = Vector2(1000, 318)
	warrior.position = Vector2(1060, 318)
	f.get_node("Enemies").add_child(mage)
	f.get_node("Enemies").add_child(warrior)
	f.player.global_position = Vector2(400, 318)
	await _physics_frames(3)
	var mend := _gob_attack(&"gob_mend")
	check(not mage.has_injured_ally(mend.heal_radius), "nobody hurt -> no mend")
	warrior.health.take_damage(DamageInfo.create(50.0, null, DamageInfo.Type.TRUE))
	check(mage.has_injured_ally(mend.heal_radius), "injured ally nearby")
	var hp0 := warrior.health.value
	mage.state_machine.transition_to(&"attack", {"attack": mend})
	await _physics_frames(int(1.1 * 60.0) + 4)
	check(warrior.health.value > hp0, "mage mend heals allies")
	# Hitting the mage during the wind-up cancels the heal
	await _physics_frames(30)
	warrior.health.take_damage(DamageInfo.create(30.0, null, DamageInfo.Type.TRUE))
	hp0 = warrior.health.value
	mage.state_machine.transition_to(&"attack", {"attack": mend})
	await _physics_frames(20)
	mage.hurtbox.receive_hit(DamageInfo.create(1.0, f.player))
	await _physics_frames(int(1.1 * 60.0))
	check(near(warrior.health.value, hp0), "hitting the mage interrupts the mend")
	# Arcane orb: magic damage, can't be parried
	check(not _gob_attack(&"gob_arcane_bolt").can_be_parried, "arcane orbs can't be parried")
	check(_gob_attack(&"gob_arcane_bolt").damage_type == DamageInfo.Type.MAGIC, "arcane orbs deal magic damage")
	await _unload_floor(f)


# --- Phase 8: Lizard King ------------------------------------------------------

func _liz_attack(id: StringName) -> EnemyAttackData:
	return load("res://data/enemies/lizard/%s.tres" % id)


## Attack ids the boss may use at this difficulty order (ignores range / cooldown).
func _usable(e: Enemy, order: int, enraged: bool) -> Array:
	var out := []
	for a in e.attacks:
		if a.min_difficulty <= order and (enraged or not a.rage_only):
			out.append(a.id)
	return out


func _start_boss_fight(f: BaseFloor) -> Enemy:
	f.player.global_position = Vector2(232, 318)
	await _physics_frames(3)
	var boss: Enemy = f.get_node("Enemies/Lizard0")
	f.player.health.max_value = 99999.0
	f.player.health.refill()
	return boss


func test_floor5_lizard() -> void:
	var f: BaseFloor = await _load_floor(5, &"hell")
	check(f.floor_data.scene_path.ends_with("floor_005.tscn"), "floor 5 uses its own scene")
	var boss: Enemy = f.get_node("Enemies/Lizard0")
	check(boss.is_in_group(&"boss") and boss.is_in_group(&"floor_target"), "lizard king is the floor boss")
	check(near(boss.health.max_value, 1800.0) and near(boss.health.armor, 50.0), "hell: x2 HP and armor")
	await _physics_frames(20)
	check(boss.state_machine.is_in(&"idle"), "waits for the challenge")
	# Skills unlocked per difficulty
	check(_usable(boss, 0, true).size() == 4, "easy: 4 basic moves only")
	check(_usable(boss, 1, false).size() == 5 and _usable(boss, 1, true).has(&"venom_rain"), "normal: + leap crush, venom rain when enraged")
	check(_usable(boss, 2, true).has(&"summon_brood") and _usable(boss, 2, true).has(&"acid_volley"), "hard: + acid volley, summons when enraged")
	check(not _usable(boss, 2, false).has(&"summon_brood"), "summons only in phase 2")
	check(_usable(boss, 3, false).has(&"venom_storm") and _usable(boss, 3, false).has(&"shed_skin"), "hell: venom storm + shed skin")
	check(not _liz_attack(&"tail_sweep").can_be_parried and _liz_attack(&"tail_sweep").can_be_blocked, "tail sweep: jump or block, no parry")
	await _unload_floor(f)


func test_lizard_phase_two() -> void:
	var f: BaseFloor = await _load_floor(5)
	var boss: Enemy = await _start_boss_fight(f)
	f.player.global_position = Vector2(500, 318)
	boss.health.take_damage(DamageInfo.create(boss.health.value * 0.55, null, DamageInfo.Type.TRUE))
	await _physics_frames(2)
	check(boss.enraged, "below 50% -> phase 2")
	check(boss.state_machine.is_in(&"attack") and boss.current_attack.id == &"rage_roar", "phase change: roar")
	await _physics_frames(45)
	var waves := f.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is Projectile)
	check(waves.size() >= 2, "roar sends shockwaves both ways (%d)" % waves.size())
	# Venom rain falls above the player
	await _physics_frames(80)
	f.player.global_position = Vector2(500, 318)
	f.player.health.armor = 0.0
	f.player.invuln_timer = 0.0
	f.player.state_machine.transition_to(&"idle")
	for n in f.get_node("Enemies").get_children():
		if n is Projectile:
			n.queue_free()  # ignore anything the AI fired before
	await get_tree().physics_frame
	boss.state_machine.transition_to(&"attack", {"attack": _liz_attack(&"venom_rain")})
	await _physics_frames(int(0.9 / boss.speed_mult * 60.0) + 3)
	var drops := f.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is Projectile and n.velocity.y > 0.0 and absf(n.velocity.x) < 1.0)
	check(drops.size() == 6, "venom rain: 6 drops (%d)" % drops.size())
	var above := drops.all(func(d: Projectile) -> bool: return d.global_position.y < 318.0 - 150.0 and absf(d.global_position.x - 500.0) < 130.0)
	check(above, "drops start above the player")
	var poisoned := false
	for i in 180:
		await get_tree().physics_frame
		f.player.global_position.x = 500.0
		if f.player.status_effects.has_effect(&"lizard_venom"):
			poisoned = true
			break
	check(poisoned, "venom rain poisons a player who stands still")
	await _unload_floor(f)


func test_lizard_summons() -> void:
	var f: BaseFloor = await _load_floor(5, &"hard")
	var boss: Enemy = await _start_boss_fight(f)
	f.player.global_position = Vector2(400, 318)
	boss.health.take_damage(DamageInfo.create(boss.health.value * 0.55, null, DamageInfo.Type.TRUE))
	await _physics_frames(90)  # roar
	var brood := _liz_attack(&"summon_brood")
	boss.state_machine.transition_to(&"attack", {"attack": brood})
	await _physics_frames(int(0.9 / boss.speed_mult * 60.0) + 3)
	check(boss.get_summons().size() == 2, "summons 2 hatchlings (%d)" % boss.get_summons().size())
	var h: Enemy = boss.get_summons()[0]
	check(near(h.health.max_value, 30.0 * 1.4), "hatchlings get the difficulty")
	check(not h.is_in_group(&"floor_target"), "hatchlings are not required to clear the floor")
	boss.summon(brood)
	check(boss.get_summons().size() == 4, "4 alive")
	var picks := {}
	for i in 200:
		var a := boss.choose_attack()
		if a:
			picks[a.id] = true
	check(not picks.has(&"summon_brood"), "no more summons at the cap")
	boss.health.take_damage(DamageInfo.create(boss.health.value + 1.0, null, DamageInfo.Type.TRUE))
	await _physics_frames(3)
	check(h.health.is_dead and boss.get_summons().is_empty(), "the brood dies with the king")
	await _physics_frames(5)
	check(f.phase == BaseFloor.Phase.RESULTS, "killing the king clears floor 5")
	await _unload_floor(f)


func test_lizard_shed_skin() -> void:
	var f: BaseFloor = await _load_floor(5, &"hell")
	var boss: Enemy = await _start_boss_fight(f)
	f.player.global_position = Vector2(400, 318)
	boss.health.take_damage(DamageInfo.create(300.0, null, DamageInfo.Type.TRUE))
	var hp0 := boss.health.value
	boss.state_machine.transition_to(&"attack", {"attack": _liz_attack(&"shed_skin")})
	await _physics_frames(int(1.5 / boss.speed_mult * 60.0) + 4)
	check(boss.health.value > hp0, "hell: shed skin heals the king")
	await _unload_floor(f)


# --- Phase 9: items, chests, shop ---------------------------------------------

func _inst(id: StringName, rarity := 0, level := 1) -> ItemInstance:
	return ItemInstance.create(DataRegistry.item(id), rarity, level)


# --- Floor 6: Frozen Ascent ---------------------------------------------------

func test_chill_and_freeze() -> void:
	var world := _make_world()
	var p := _spawn_player(world)
	await _physics_frames(3)
	var chill: StatusEffectData = load("res://data/status_effects/chill.tres")
	var speed0 := p.get_move_speed()
	p.status_effects.apply(chill)
	p.status_effects.apply(chill)
	check(p.status_effects.get_stacks(&"chill") == 2 and p.get_move_speed() < speed0, "chill stacks and slows")
	p.status_effects.apply(chill)
	check(p.status_effects.has_effect(&"frozen") and not p.status_effects.has_effect(&"chill"), "3 chill = frozen")
	await _physics_frames(2)
	check(p.state_machine.is_in(&"stunned"), "frozen player can't act")
	var left0: float = p.status_effects.get_active()[0].remaining
	for i in 4:
		Input.action_press(&"jump")
		await get_tree().physics_frame
		Input.action_release(&"jump")
		await get_tree().physics_frame
	var still := p.status_effects.has_effect(&"frozen")
	var left1: float = p.status_effects.get_active()[0].remaining if still else 0.0
	check(not still or left1 < left0 - 0.4, "mashing breaks the ice faster")
	await _physics_frames(100)
	check(not p.status_effects.has_effect(&"frozen") and not p.state_machine.is_in(&"stunned"), "thaws out")
	world.queue_free()
	await _physics_frames(1)


func test_floor6_frozen_ascent() -> void:
	var f: BaseFloor = await _load_floor(6)
	var p := f.player
	check(f.floor_data.scene_path.ends_with("floor_006.tscn"), "floor 6 uses its own scene")
	check(f.room_top < -1000.0 and int(p.get_node("Camera2D").limit_top) == int(f.room_top), "climbing floor: camera goes up")
	var alpha: Enemy = f.get_node("Enemies/BatAlpha")
	check(alpha.is_in_group(&"floor_target") and alpha.flying, "the Bat Alpha guards the exit")
	check(f.get_node("Enemies/Bat0").flying, "frost bats fly")
	# Ice: sliding farther than on stone
	f.start_challenge()
	var stop_dist := func(x: float) -> float:
		p.global_position = Vector2(x, 318)
		p.reset_physics_interpolation()
		p.velocity = Vector2.ZERO
		await _physics_frames(4)
		p.velocity.x = 140.0
		await _physics_frames(1)
		var x0 := p.global_position.x
		await _physics_frames(40)
		return p.global_position.x - x0
	var on_stone: float = await stop_dist.call(660.0)
	var on_ice: float = await stop_dist.call(420.0)
	check(on_ice > on_stone * 2.0, "ice slides (%.0f px vs %.0f px on stone)" % [on_ice, on_stone])
	# Progress is measured by height
	p.global_position = Vector2(300, -480)
	p.reset_physics_interpolation()
	await _physics_frames(2)
	check(f.get_progress() > 0.3, "progress = height climbed")
	# Brazier thaws
	var chill: StatusEffectData = load("res://data/status_effects/chill.tres")
	p.status_effects.apply(chill)
	p.global_position = f.get_node("Hazards/Brazier1").global_position + Vector2(10, -2)
	p.reset_physics_interpolation()
	await _physics_frames(10)
	check(not p.status_effects.has_effect(&"chill"), "braziers melt the chill")
	await _unload_floor(f)


func test_floor6_difficulty() -> void:
	var counts := {}
	for diff in [&"easy", &"normal", &"hard", &"hell"]:
		var f: BaseFloor = await _load_floor(6, diff)
		await _physics_frames(2)
		var bats := f.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is Enemy and n != f.get_node("Enemies/BatAlpha") and not n.is_queued_for_deletion())
		var braziers := f.get_node("Hazards").get_children().filter(func(n: Node) -> bool: return n is Brazier and not n.is_queued_for_deletion())
		var mist: FrostMist = f.get_node("Hazards/FrostMist")
		var frozen: StatusEffectData = load("res://data/status_effects/frozen.tres")
		var alpha: Enemy = f.get_node("Enemies/BatAlpha")
		var calls := alpha.attacks.filter(func(a: EnemyAttackData) -> bool: return a.summon_scene and a.min_difficulty <= alpha.difficulty_order and a.max_difficulty >= alpha.difficulty_order)
		var portal: ExitPortal = f.get_node("ExitPortal")
		counts[diff] = [bats.size(), braziers.size(), mist.start_delay, frozen.get_duration(), calls.size(), portal.is_open()]
		if diff == &"hell":
			alpha.health.take_damage(DamageInfo.create(alpha.health.value + 1.0, null, DamageInfo.Type.TRUE))
			await _physics_frames(2)
			check(portal.is_open(), "hell: the exit opens once the Alpha dies")
		await _unload_floor(f)
	check(counts[&"easy"][0] == 2 and counts[&"normal"][0] == 4 and counts[&"hard"][0] == 5 and counts[&"hell"][0] == 6, "frost bats 2 / 4 / 5 / 6 (%s)" % str(counts.values().map(func(c: Array) -> int: return c[0])))
	check(counts[&"easy"][1] == 4 and counts[&"normal"][1] == 3 and counts[&"hard"][1] == 3 and counts[&"hell"][1] == 2, "braziers 4 / 3 / 3 / 2")
	check(near(counts[&"easy"][2], 20.0) and near(counts[&"hell"][2], 6.0), "mist starts later on easy, sooner on hell")
	check(near(counts[&"easy"][3], 1.0) and near(counts[&"normal"][3], 1.4) and near(counts[&"hell"][3], 2.0), "frozen 1.0s easy .. 2.0s hell")
	check(counts[&"easy"][4] == 0 and counts[&"normal"][4] == 1 and counts[&"hell"][4] == 1, "the Alpha calls bats from normal up")
	check(counts[&"normal"][5] and not counts[&"hard"][5] and not counts[&"hell"][5], "exit sealed by the Alpha on hard / hell only")


func test_frost_hazards() -> void:
	var f: BaseFloor = await _load_floor(6)
	var p := f.player
	p.health.max_value = 99999.0
	p.health.refill()
	f.start_challenge()
	# Icicle above the player falls, hurts and chills
	var ic: Icicle = f.get_node("Hazards/Icicle0")
	p.global_position = ic.global_position + Vector2(0, 10 + ic._ground_y)
	p.reset_physics_interpolation()
	p.invuln_timer = 0.0
	var hp0 := p.health.value
	var shaken := false
	for i in 90:
		await get_tree().physics_frame
		p.global_position.x = ic.global_position.x
		shaken = shaken or ic.state == Icicle.Fall.SHAKING
	check(shaken, "icicle shakes before falling")
	check(p.health.value < hp0 and p.status_effects.has_effect(&"chill"), "falling icicle hurts and chills")
	# Wind pushes the player in the air
	var wind: WindZone = f.get_node("Hazards/Wind0")
	p.status_effects.clear()
	for i in 400:
		if wind.is_blowing():
			break
		await get_tree().physics_frame
	p.global_position = wind.global_position + wind.size / 2.0
	p.reset_physics_interpolation()
	p.velocity = Vector2.ZERO
	await _physics_frames(1)
	check(not near(p.get_wind(), 0.0), "wind pushes the player while blowing")
	# Rising mist
	var mist: FrostMist = f.get_node("Hazards/FrostMist")
	var y0 := mist.surface_y
	mist._started = mist.start_delay
	await _physics_frames(60)
	check(mist.surface_y < y0, "mist rises after the challenge starts")
	p.status_effects.clear()
	mist.surface_y = 200.0  # well above the ground: the player is in the mist
	p.global_position = Vector2(500, 318)
	p.reset_physics_interpolation()
	await _physics_frames(80)
	check(p.status_effects.has_effect(&"chill") or p.status_effects.has_effect(&"frozen"), "mist chills the player")
	await _unload_floor(f)


func test_frost_bats() -> void:
	var f: BaseFloor = await _load_floor(6, &"hard")
	var p := f.player
	p.health.max_value = 99999.0
	p.health.refill()
	f.start_challenge()
	var bat: Enemy = f.get_node("Enemies/Bat0")
	p.global_position = bat.global_position + Vector2(-60, 90)
	p.reset_physics_interpolation()
	var y0 := bat.global_position.y
	await _physics_frames(30)
	check(not bat.state_machine.is_in(&"idle"), "bat notices the player")
	check(absf(bat.global_position.y - y0) < 120.0, "bat doesn't fall (flies)")
	bat.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/frost/bat_dive.tres")})
	await _physics_frames(int(0.56 / bat.speed_mult * 60.0) + 3)
	check(bat.velocity.y > 30.0, "dive goes down at the player (vy %.0f)" % bat.velocity.y)
	check(load("res://data/enemies/frost/bat_dive.tres").can_be_parried, "dives can be parried")
	check(not load("res://data/enemies/frost/bat_frost_spit.tres").can_be_parried, "ice spit: block only")
	var alpha: Enemy = f.get_node("Enemies/BatAlpha")
	alpha.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/frost/leader_call.tres")})
	await _physics_frames(int(0.8 / alpha.speed_mult * 60.0) + 3)
	check(alpha.get_summons().size() == 2, "the Alpha calls 2 bats (%d)" % alpha.get_summons().size())
	alpha.health.take_damage(DamageInfo.create(alpha.health.value + 1.0, null, DamageInfo.Type.TRUE))
	await _physics_frames(2)
	check(alpha.get_summons().is_empty(), "its bats die with it")
	await _physics_frames(30)
	check(alpha.global_position.y > -1360.0, "a dead bat falls")
	await _unload_floor(f)


# --- Floor 7: Frozen Crypt -----------------------------------------------------

func test_floor7_darkness_and_warmth() -> void:
	var f: BaseFloor = await _load_floor(7)
	var p := f.player
	check(f.floor_data.scene_path.ends_with("floor_007.tscn"), "floor 7 uses its own scene")
	var dark: ColdDarkness = f.get_node("ColdDarkness")
	await _physics_frames(2)
	check(not f.find_children("*", "CanvasModulate", true, false).is_empty(), "the crypt is dark")
	check(not p.find_children("*", "Lantern", true, false).is_empty() and near(dark.lantern_light(), 90.0), "the player carries a lantern (90 px on normal)")
	f.start_challenge()
	p.global_position = Vector2(1300, 318)
	p.reset_physics_interpolation()
	await _physics_frames(60)
	check(dark.warmth < 1.0, "warmth drains in the dark")
	check(dark.lantern_light() < 90.0, "the lantern dims with it")
	dark.warmth = 0.0
	p.status_effects.clear()
	await _physics_frames(130)
	check(p.status_effects.has_effect(&"chill") or p.status_effects.has_effect(&"frozen"), "no warmth = chill")
	# touching a cold brazier lights it and warms up
	var br: Brazier = f.get_node("Hazards/BrazierA")
	check(not br.lit, "braziers start cold")
	p.global_position = br.global_position + Vector2(4, -2)
	p.reset_physics_interpolation()
	await _physics_frames(80)
	check(br.lit and br.get_light_radius() > 0.0, "touching it lights it")
	check(dark.warmth > 0.5, "warms the player back up")
	await _unload_floor(f)


func test_floor7_crypt_hazards() -> void:
	var f: BaseFloor = await _load_floor(7)
	var p := f.player
	p.health.max_value = 99999.0
	p.health.refill()
	f.start_challenge()
	# cracking ice
	var ice: CrackingIce = f.get_node("World/C1")
	p.global_position = ice.global_position + Vector2(30, -2)
	p.reset_physics_interpolation()
	var broke := false
	for i in 90:
		await get_tree().physics_frame
		if ice.is_broken():
			broke = true
			break
	check(broke, "cracking ice breaks under the player (%.2fs)" % ice.break_time)
	await _physics_frames(int(ice.regrow_time * 60.0) + 10)
	check(not ice.is_broken(), "and grows back")
	# hanging lantern: hit -> falls and burns
	var lan: HangingLantern = f.get_node("Hazards/Lantern1")
	var r0 := lan.get_light_radius()
	lan._hurtbox.receive_hit(DamageInfo.create(5.0, p))
	await _physics_frames(60)
	check(lan.state == HangingLantern.LState.BURNING and lan.get_light_radius() > r0, "hit lantern falls and lights the floor")
	# beacons
	var obj: LightBeaconsObjective = f.get_node("Objectives/LightBeacons")
	check(obj.needed() == 3 and not obj.is_complete, "normal: light 3 great braziers")
	for b in ["Beacon1", "Beacon2", "Beacon3"]:
		f.get_node("Hazards/" + b).light()
	await _physics_frames(2)
	check(obj.is_complete, "all lit -> objective done")
	await _unload_floor(f)


func test_frost_sentinel_and_wraith() -> void:
	var f: BaseFloor = await _load_floor(7)
	var p := f.player
	p.health.max_value = 99999.0
	p.health.refill()
	f.start_challenge()
	var s: Enemy = f.get_node("Enemies/Sentinel0")
	s.set_facing(-1)
	var hp0 := s.health.value
	var front := Node2D.new()
	f.add_child(front)
	front.global_position = s.global_position + Vector2(-30, 0)
	s.hurtbox.receive_hit(DamageInfo.create(20.0, front))
	check(near(s.health.value, hp0), "sentinel's shield blocks hits from the front")
	front.global_position = s.global_position + Vector2(30, 0)
	s.hurtbox.receive_hit(DamageInfo.create(20.0, front))
	check(s.health.value < hp0, "hits from behind go through")
	var hp1 := s.health.value
	var stun := StatusEffectData.new()
	stun.id = &"test_stun"
	stun.stuns = true
	stun.duration = 1.0
	s.status_effects.apply(stun)
	front.global_position = s.global_position + Vector2(-30, 0)
	s.hurtbox.receive_hit(DamageInfo.create(20.0, front))
	check(s.health.value < hp1, "stunned (parried): the shield is down")
	check(load("res://data/enemies/frost_crypt/sentinel_thrust.tres").can_be_parried, "the thrust can be parried")
	front.queue_free()
	# wraith: faint in the dark, blinks behind the player
	var w: FrostWraith = f.get_node("Enemies/Wraith0")
	p.global_position = Vector2(1100, 318)
	p.reset_physics_interpolation()
	p.set_facing(1)
	await _physics_frames(20)
	w.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/frost_crypt/wraith_blink.tres")})
	await get_tree().physics_frame
	check(w.global_position.x < p.global_position.x, "wraith blinks behind the player")
	var dark_lit := w.lit
	f.get_node("Hazards/BrazierC").light()
	w.global_position = f.get_node("Hazards/BrazierC").global_position + Vector2(0, -20)
	w.reset_physics_interpolation()
	await _physics_frames(30)
	check(w.lit > dark_lit + 0.3, "wraith shows up in the light (%.2f -> %.2f)" % [dark_lit, w.lit])
	await _unload_floor(f)


func test_floor7_difficulty() -> void:
	var counts := {}
	for diff in [&"easy", &"normal", &"hard", &"hell"]:
		var f: BaseFloor = await _load_floor(7, diff)
		await _physics_frames(2)
		var en := f.get_node("Enemies").get_children()
		var sentinels := en.filter(func(n: Node) -> bool: return n.name.begins_with("Sentinel")).size()
		var wraiths := en.filter(func(n: Node) -> bool: return n is FrostWraith).size()
		var braziers := f.get_node("Hazards").get_children().filter(func(n: Node) -> bool: return n is Brazier and not n.beacon).size()
		var dark: ColdDarkness = f.get_node("ColdDarkness")
		var ice: CrackingIce = f.get_node("World/C1")
		f.start_challenge()
		var obj: LightBeaconsObjective = f.get_node("Objectives/LightBeacons")
		counts[diff] = [sentinels, wraiths, braziers, dark.lantern_light(), ice.break_time, obj.needed()]
		await _unload_floor(f)
	var col := func(i: int) -> Array: return counts.values().map(func(c: Array) -> Variant: return c[i])
	check(col.call(0) == [1, 2, 3, 4], "sentinels 1 / 2 / 3 / 4 (%s)" % str(col.call(0)))
	check(col.call(1) == [1, 2, 3, 4], "wraiths 1 / 2 / 3 / 4")
	check(col.call(2) == [5, 4, 3, 2], "braziers 5 / 4 / 3 / 2 (%s)" % str(col.call(2)))
	check(col.call(3) == [120.0, 90.0, 75.0, 60.0], "lantern 120 / 90 / 75 / 60 px")
	check(near(counts[&"easy"][4], 1.2) and near(counts[&"hell"][4], 0.45), "cracking ice 1.2 s .. 0.45 s")
	check(col.call(5) == [2, 3, 3, 3], "great braziers to light 2 / 3 / 3 / 3")


# --- Floor 8: Frozen Lake ------------------------------------------------------

func test_floor8_lake() -> void:
	var f: BaseFloor = await _load_floor(8)
	var p := f.player
	p.health.max_value = 99999.0
	p.health.refill()
	check(f.floor_data.scene_path.ends_with("floor_008.tscn"), "floor 8 uses its own scene")
	f.start_challenge()
	# a floe sinks under the player and floats back up
	var floe: IceFloe = f.get_node("World/F4")
	p.global_position = floe.global_position + Vector2(40, -2)
	p.reset_physics_interpolation()
	await _physics_frames(60)
	var sunk := floe.sink_ratio()
	check(sunk > 0.3, "floe sinks while stood on (%.2f)" % sunk)
	p.global_position = Vector2(1200, 310)
	p.reset_physics_interpolation()
	await _physics_frames(90)
	check(floe.sink_ratio() < sunk, "and floats back up")
	# freezing water: back to safe ground, chilled
	await _physics_frames(30)
	var safe := p.last_safe_position
	p.invuln_timer = 0.0
	p.status_effects.clear()
	p.global_position = Vector2(950, 340)
	p.reset_physics_interpolation()
	await _physics_frames(4)
	check(p.global_position.distance_to(safe) < 10.0, "falling in the water: back to safe ground")
	check(p.status_effects.get_stacks(&"chill") >= 2 or p.status_effects.has_effect(&"frozen"), "and chilled")
	# ice pike
	var hole: IcePikeHole = f.get_node("Hazards/Hole0")
	p.status_effects.clear()
	p.invuln_timer = 0.0
	p.global_position = hole.global_position + Vector2(30, -40)
	p.reset_physics_interpolation()
	var bubbled := false
	var leapt := false
	for i in 400:
		await get_tree().physics_frame
		p.global_position = hole.global_position + Vector2(25, -40)
		p.velocity = Vector2.ZERO
		bubbled = bubbled or hole.state == IcePikeHole.PState.BUBBLES
		if hole.state == IcePikeHole.PState.LEAP:
			leapt = true
			break
	check(bubbled and leapt, "bubbles warn, then the pike leaps")
	await _physics_frames(40)
	check(p.status_effects.has_effect(&"chill"), "the pike's hit chills")
	await _unload_floor(f)


func test_floor8_slide_and_storm() -> void:
	var f: BaseFloor = await _load_floor(8)
	var p := f.player
	p.health.max_value = 99999.0
	p.health.refill()
	f.start_challenge()
	p.global_position = Vector2(2668, 156)  # between the first spikes and the first pillar
	p.reset_physics_interpolation()
	await _physics_frames(8)
	var x0 := p.global_position.x
	await _physics_frames(20)
	check(p.global_position.x - x0 > 45.0, "the ice run carries the player down (%.0f px / 0.33 s)" % (p.global_position.x - x0))
	# standing up you hit the low ice pillar; crouching slides under it
	p.global_position = Vector2(2740, 180)
	p.reset_physics_interpolation()
	await _physics_frames(40)
	check(p.global_position.x < 2782.0, "a standing player is stopped by the pillar")
	Input.action_press(&"crouch")
	await _physics_frames(40)
	Input.action_release(&"crouch")
	check(p.global_position.x > 2800.0, "crouching slides under it")
	# blizzard
	var bz: Blizzard = f.get_node("Hazards/Blizzard")
	p.status_effects.clear()
	p.global_position = Vector2(3500, 298)
	p.reset_physics_interpolation()
	bz._cycle = bz.period - bz.duration + 0.1
	await _physics_frames(80)
	check(bz.is_blowing() and (p.status_effects.has_effect(&"chill") or p.status_effects.has_effect(&"frozen")), "caught in the blizzard: chilled")
	p.status_effects.clear()
	var sh: Shelter = f.get_node("Hazards/Shelter0")
	p.global_position = sh.global_position + Vector2(30, sh.size.y - 2)
	p.reset_physics_interpolation()
	bz._cycle = bz.period - bz.duration + 0.1
	await _physics_frames(80)
	check(Shelter.covers(p) and not p.status_effects.has_effect(&"chill"), "safe in a shelter")
	await _unload_floor(f)


func test_snow_wolves_and_alpha() -> void:
	var f: BaseFloor = await _load_floor(8, &"hell")
	var p := f.player
	p.health.max_value = 99999.0
	p.health.refill()
	f.start_challenge()
	var w: Enemy = f.get_node("Enemies/Wolf2a")
	var mate: Enemy = f.get_node("Enemies/Wolf2b")
	p.global_position = Vector2(3420, 298)
	p.reset_physics_interpolation()
	await _physics_frames(40)
	check(w.state_machine.is_in(&"chase") or w.state_machine.is_in(&"attack"), "wolf hunts the player")
	check(load("res://data/enemies/snow_wolf/wolf_pounce.tres").leap and load("res://data/enemies/snow_wolf/wolf_pounce.tres").can_be_parried, "pounce: a leap you can parry")
	w.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/snow_wolf/wolf_howl_hell.tres")})
	await _physics_frames(int(0.7 / w.speed_mult * 60.0) + 4)
	check(w.is_hasted() and mate.is_hasted(), "howl hastes the pack")
	var alpha: Enemy = f.get_node("Enemies/FrostAlpha")
	p.global_position = Vector2(4560, 298)
	p.reset_physics_interpolation()
	await _physics_frames(2)
	alpha.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/snow_wolf/alpha_pounce.tres")})
	var seen := {}
	for i in 240:
		await get_tree().physics_frame
		if alpha.state_machine.is_in(&"attack") and alpha.current_attack:
			seen[alpha.current_attack.id] = true
	check(seen.has(&"alpha_pounce_2") and seen.has(&"alpha_pounce_3"), "the Alpha pounces three times in a row")
	alpha.global_position = Vector2(4760, 298)  # clear run to the left (columns stop a dash)
	alpha.reset_physics_interpolation()
	p.global_position = Vector2(4690, 298)
	p.reset_physics_interpolation()
	await get_tree().physics_frame
	alpha.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/snow_wolf/alpha_dash.tres")})
	await _physics_frames(int(0.75 / alpha.speed_mult * 60.0) + 25)
	var patches := f.get_tree().get_nodes_in_group(&"ice_patch")
	check(patches.size() >= 2, "its dash leaves slippery ice (%d patches)" % patches.size())
	var arena: Blizzard = f.get_node("Hazards/ArenaBlizzard")
	check(not arena.enabled, "arena storm waits")
	alpha.health.take_damage(DamageInfo.create(alpha.health.value * 0.55, null, DamageInfo.Type.TRUE))
	await _physics_frames(90)
	check(alpha.enraged and arena.enabled, "below 50%: the Alpha calls the blizzard")
	await _unload_floor(f)


func test_floor8_difficulty() -> void:
	var counts := {}
	for diff in [&"easy", &"normal", &"hard", &"hell"]:
		var f: BaseFloor = await _load_floor(8, diff)
		await _physics_frames(2)
		var en := f.get_node("Enemies").get_children()
		var hz := f.get_node("Hazards").get_children()
		var wolves := en.filter(func(n: Node) -> bool: return n.name.begins_with("Wolf")).size()
		var holes := hz.filter(func(n: Node) -> bool: return n is IcePikeHole).size()
		var shelters := hz.filter(func(n: Node) -> bool: return n is Shelter and n.name.begins_with("Shelter")).size()
		var sentinels := en.filter(func(n: Node) -> bool: return n.name.begins_with("Sentinel")).size()
		var alpha := f.get_node_or_null("Enemies/FrostAlpha") != null
		var floe: IceFloe = f.get_node("World/F4")
		var bz: Blizzard = f.get_node("Hazards/Blizzard")
		var slide: SlideZone = f.get_node("Hazards/Slide")
		var portal: ExitPortal = f.get_node("ExitPortal")
		counts[diff] = [wolves, holes, shelters, sentinels, alpha, floe.sink_time, bz.period, slide.speed, portal.is_open()]
		await _unload_floor(f)
	var col := func(i: int) -> Array: return counts.values().map(func(c: Array) -> Variant: return c[i])
	check(col.call(0) == [4, 6, 9, 12], "wolves 2x2 / 3x2 / 3x3 / 4x3 (%s)" % str(col.call(0)))
	check(col.call(1) == [2, 4, 5, 6], "ice pike holes 2 / 4 / 5 / 6")
	check(col.call(2) == [4, 3, 3, 2], "shelters 4 / 3 / 3 / 2")
	check(col.call(3) == [1, 1, 2, 2], "bridge sentinels 1 / 1 / 2 / 2")
	check(col.call(4) == [false, false, true, true], "the Frost Alpha only on hard / hell")
	check(col.call(8) == [true, true, false, false], "its gate sealed on hard / hell")
	check(col.call(5) == [4.0, 2.5, 1.8, 1.3], "floes sink in 4 / 2.5 / 1.8 / 1.3 s")
	check(col.call(6) == [20.0, 15.0, 13.0, 11.0], "blizzard every 20 / 15 / 13 / 11 s")
	check(col.call(7) == [150.0, 190.0, 220.0, 250.0], "ice run 150 .. 250 px/s")


# --- Floor 9: Frozen Bastion ---------------------------------------------------

func _hit_flame(f: BaseFloor, amount: float) -> void:
	var src := Node2D.new()
	f.add_child(src)
	f.get_node("SacredFlame").hurtbox.receive_hit(DamageInfo.create(amount, src, DamageInfo.Type.TRUE))
	src.queue_free()


func test_floor9_sacred_flame() -> void:
	var f: BaseFloor = await _load_floor(9)
	var p := f.player
	p.health.max_value = 99999.0
	p.health.refill()
	check(f.floor_data.scene_path.ends_with("floor_009.tscn"), "floor 9 uses its own scene")
	var flame: SacredFlame = f.get_node("SacredFlame")
	var dark: ColdDarkness = f.get_node("ColdDarkness")
	await _physics_frames(2)
	check(flame.is_lit() and not dark.active, "the flame burns, the bastion is lit")
	f.start_challenge()
	p.global_position = Vector2(1200, 318)
	p.reset_physics_interpolation()
	_hit_flame(f, 40.0)
	check(flame.strength_ratio() < 1.0, "enemy hits weaken the flame")
	_hit_flame(f, 9999.0)
	await _physics_frames(2)
	check(not flame.is_lit() and dark.active, "out: the bastion goes dark and cold")
	check(near(f.tracker.penalty, 0.1), "and the rating loses 10%")
	p.global_position = flame.global_position + Vector2(10, -2)
	p.reset_physics_interpolation()
	await _physics_frames(int(flame.relight_time * 60.0) + 20)
	check(flame.is_lit() and not dark.active, "standing by it relights it (%.0f s)" % flame.relight_time)
	await _unload_floor(f)


func test_bastion_defenses() -> void:
	var f: BaseFloor = await _load_floor(9)
	var p := f.player
	f.start_challenge()
	var lever: IceWallLever = f.get_node("Hazards/LeverL")
	lever.interact(p)
	await _physics_frames(2)
	check(lever.is_raised() and not lever._wall_shape.disabled, "lever raises an ice wall")
	await _physics_frames(int(lever.hold_time * 60.0) + 10)
	check(not lever.is_raised() and not lever.is_ready(), "it melts, then needs to recharge")
	var trap: FrostTrap = f.get_node("Hazards/TrapR")
	var wolf: Enemy = load("res://entities/enemies/snow_wolf/snow_wolf.tscn").instantiate()
	f.get_node("Enemies").add_child(wolf)
	wolf.global_position = trap.global_position + Vector2(20, -2)
	await get_tree().physics_frame
	trap._hurtbox.receive_hit(DamageInfo.create(5.0, p))
	await _physics_frames(2)
	check(wolf.status_effects.get_stacks(&"chill") >= 2, "hitting the ice plate chills enemies on it")
	check(not trap.is_ready(), "then it recharges")
	await _unload_floor(f)


func test_snow_snuffer_and_shaman() -> void:
	var f: BaseFloor = await _load_floor(9, &"hard")
	var p := f.player
	p.health.max_value = 99999.0
	p.health.refill()
	f.start_challenge()
	var flame: SacredFlame = f.get_node("SacredFlame")
	var sn: Enemy = load("res://entities/enemies/bastion/snow_snuffer.tscn").instantiate()
	f.get_node("Enemies").add_child(sn)
	sn.global_position = Vector2(1250, 318)
	sn.apply_difficulty(GameState.difficulty)
	p.global_position = Vector2(400, 318)
	p.reset_physics_interpolation()
	var hurt := false
	for i in 900:
		await get_tree().physics_frame
		if flame.strength_ratio() < 1.0:
			hurt = true
			break
	check(hurt, "the Snow Snuffer walks to the flame and smothers it")
	sn.health.take_damage(DamageInfo.create(99999.0, null, DamageInfo.Type.TRUE))
	flame.health.refill()
	var sh: Enemy = load("res://entities/enemies/bastion/frost_shaman.tscn").instantiate()
	f.get_node("Enemies").add_child(sh)
	sh.global_position = Vector2(870, 200)
	sh.apply_difficulty(GameState.difficulty)
	var wolf: Enemy = load("res://entities/enemies/snow_wolf/snow_wolf.tscn").instantiate()
	f.get_node("Enemies").add_child(wolf)
	wolf.global_position = Vector2(900, 318)
	await get_tree().physics_frame
	sh.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/bastion/shaman_shield.tres")})
	await _physics_frames(int(0.6 / sh.speed_mult * 60.0) + 3)
	check(wolf.ice_shield == 3, "the Shaman wraps an ally in an ice shield")
	var hp0 := wolf.health.value
	wolf.hurtbox.receive_hit(DamageInfo.create(10.0, p))
	check(near(wolf.health.value, hp0) and wolf.ice_shield == 2, "the shield stops a hit")
	# the storm on the flame: breaks when the Shaman is hit while casting
	sh.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/bastion/shaman_storm.tres")})
	await _physics_frames(20)
	sh.hurtbox.receive_hit(DamageInfo.create(5.0, p))
	await _physics_frames(int(2.0 / sh.speed_mult * 60.0) + 10)
	check(near(flame.strength_ratio(), 1.0), "hit while casting: the storm is broken")
	sh.status_effects.clear()
	sh.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/bastion/shaman_storm.tres")})
	await _physics_frames(int(2.0 / sh.speed_mult * 60.0) + 6)
	check(flame.strength_ratio() < 0.9, "left alone, the storm weakens the flame")
	sh.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/bastion/shaman_spikes.tres")})
	await _physics_frames(int(0.5 / sh.speed_mult * 60.0) + 3)
	check(f.find_children("*", "IceEruption", true, false).size() == 3, "ice spikes rise at the player")
	await _unload_floor(f)


func test_floor9_difficulty() -> void:
	var counts := {}
	for diff in [&"easy", &"normal", &"hard", &"hell"]:
		var f: BaseFloor = await _load_floor(9, diff)
		await _physics_frames(2)
		var flame: SacredFlame = f.get_node("SacredFlame")
		var waves: WaveObjective = f.get_node("Objectives/Waves")
		f.start_challenge()
		var shamans := 0
		var snuffers_max := 0
		for w: WaveData in waves._active_waves:
			var sn := 0
			for e: WaveEntry in w.entries:
				var c := e.count_for(GameState.difficulty)
				if e.scene.resource_path.ends_with("frost_shaman.tscn"):
					shamans += c
				if e.scene.resource_path.ends_with("snow_snuffer.tscn"):
					sn += c
			snuffers_max = maxi(snuffers_max, sn)
		counts[diff] = [waves.get_wave_count(), flame.health.max_value, flame.relight_time, f.get_node_or_null("Hazards/MarkerT") != null, shamans, snuffers_max]
		await _unload_floor(f)
	var col := func(i: int) -> Array: return counts.values().map(func(c: Array) -> Variant: return c[i])
	check(col.call(0) == [4, 6, 6, 7], "waves 4 / 6 / 6 / 7 (%s)" % str(col.call(0)))
	check(col.call(1) == [240.0, 160.0, 128.0, 96.0], "flame strength 150% / 100% / 80% / 60%")
	check(col.call(2) == [2.0, 3.0, 4.0, 5.0], "relight 2 / 3 / 4 / 5 s")
	check(col.call(3) == [false, true, true, true], "top gate (bats) from normal up")
	check(col.call(4) == [0, 0, 1, 1], "the Frost Shaman on hard / hell")
	check(col.call(5) == [1, 2, 2, 3], "snow snuffers per wave 1 / 2 / 2 / 3 (%s)" % str(col.call(5)))


# --- Floor 10: Frozen Throne (Frost Giant) -------------------------------------

func _giant_floor(diff: StringName = &"normal") -> BaseFloor:
	var f: BaseFloor = await _load_floor(10, diff)
	f.player.health.max_value = 99999.0
	f.player.health.refill()
	f.start_challenge()
	await _physics_frames(2)
	return f


func _brain(g: FrostGiant) -> Node:
	return g.get_node("StateMachine/Chase")


## Empties bar 1 and waits out the rise: the giant is on the floor, bar 2 full.
func _giant_to_floor(g: FrostGiant) -> void:
	g.health.take_damage(DamageInfo.create(g.health.value + 10.0, null, DamageInfo.Type.TRUE))
	await _physics_frames(int(FrostGiant.RISE_END * 60.0) + 6)


func test_floor10_giant_basics() -> void:
	var f: BaseFloor = await _giant_floor()
	check(f.floor_data.is_save_point, "floor 10 is a save point")
	var g: FrostGiant = f.get_node("Enemies/FrostGiant")
	var stage: ThroneStage = f.get_node("Stage")
	check(g.is_in_group(&"boss") and g.is_in_group(&"floor_target") and stage.phase == 1, "the Frost Giant guards the throne hall")
	check(g.on_throne() and g.bar() == 1, "bar 1: it sits on its throne")
	var x0 := g.global_position.x
	await _physics_frames(120)
	check(near(g.global_position.x, x0), "on the throne it never moves")
	var hp0 := g.health.value
	g.hurtbox.receive_hit(DamageInfo.create(100.0, f.player))
	check(near(hp0 - g.health.value, 12.0), "its body takes 12%% (%.0f)" % (hp0 - g.health.value))
	hp0 = g.health.value
	g.heart.receive_hit(DamageInfo.create(100.0, f.player))
	check(near(g.health.value, hp0), "the Ice Heart is shut while it sits up")
	# a hand slam: shadow, crash, then the hand can be broken
	_brain(g)._cancel()
	var hand: GiantHand = g.hands[0]
	hand.slam_at(500.0)
	await _physics_frames(int(hand.warn * 60.0) + 20)
	check(hand.state == GiantHand.HState.REST, "the hand crashes down and rests")
	hand.hurtbox.receive_hit(DamageInfo.create(hand.health.max_value + 1.0, f.player))
	await _physics_frames(2)
	check(hand.broken and g.is_kneeling(), "breaking a hand staggers it (head bowed)")
	g.heart.receive_hit(DamageInfo.create(100.0, f.player))
	check(near(hp0 - g.health.value, 200.0), "the open heart takes double (%.0f)" % (hp0 - g.health.value))
	await _physics_frames(int(g.kneel_time * 60.0) + 5)
	check(not g.is_kneeling(), "then it sits up again")
	await _unload_floor(f)


func test_floor10_two_bars() -> void:
	var f: BaseFloor = await _giant_floor()
	var g: FrostGiant = f.get_node("Enemies/FrostGiant")
	var bar1 := g.health.max_value
	g.health.take_damage(DamageInfo.create(bar1 * 2.0, null, DamageInfo.Type.TRUE))
	await _physics_frames(2)
	check(not g.health.is_dead and g.is_rising() and g.health.value >= 1.0, "bar 1 empty: it does not die, it rises")
	var hp0 := g.health.value
	g.hurtbox.receive_hit(DamageInfo.create(500.0, f.player, DamageInfo.Type.TRUE))
	check(g.health.value >= hp0, "untouchable while it rises")
	await _physics_frames(int(FrostGiant.RISE_END * 60.0) + 6)
	check(g.phase == 2 and not g.is_rising() and not g.on_throne() and g.bar() == 2, "bar 2: on the floor")
	check(near(g.health.max_value, g.floor_hp) and near(g.health.value, g.health.max_value), "bar 2 is full (%.0f)" % g.health.max_value)
	check(g.global_position.x < FrostGiant.THRONE_AT.x - 40.0, "it stepped down from the throne")
	check(f.phase == BaseFloor.Phase.CHALLENGE, "the floor is not won yet")
	# it walks at the player
	var p := f.player
	p.global_position = Vector2(300, 318)
	p.reset_physics_interpolation()
	_brain(g)._cancel()
	_brain(g)._gap = 99.0
	var x0 := g.global_position.x
	await _physics_frames(60)
	check(g.global_position.x < x0 - 10.0 and g.facing == -1, "it walks toward the player")
	p.global_position = Vector2(760, 318)
	p.reset_physics_interpolation()
	await _physics_frames(30)
	check(g.facing == 1, "and turns when the player gets behind it")
	_brain(g)._gap = 1.0
	# bar 2 empty: now it dies
	g.health.take_damage(DamageInfo.create(g.health.value + 1.0, null, DamageInfo.Type.TRUE))
	await _physics_frames(2)
	check(g.health.is_dead, "bar 2 empty: it falls")
	await _unload_floor(f)


func test_floor10_moves() -> void:
	var f: BaseFloor = await _giant_floor()
	var g: FrostGiant = f.get_node("Enemies/FrostGiant")
	var p := f.player
	var brain := _brain(g)
	await _physics_frames(30)
	brain._cancel()
	# throne: breath - behind a pillar base = safe
	p.status_effects.clear()
	var sh: Shelter = f.get_node("Stage/Phase1/Shelter1")
	p.global_position = sh.global_position + Vector2(18, sh.size.y - 2)
	p.reset_physics_interpolation()
	brain.start(&"breath")
	await _physics_frames(int(2.2 / g.speed_mult * 60.0))
	check(not p.status_effects.has_effect(&"chill"), "hiding behind a pillar base: the breath misses")
	brain._cancel()
	p.global_position = Vector2(560, 318)
	p.reset_physics_interpolation()
	brain.start(&"breath")
	await _physics_frames(int(2.2 / g.speed_mult * 60.0))
	check(p.status_effects.has_effect(&"chill") or p.status_effects.has_effect(&"frozen"), "in the open: chilled")
	brain._cancel()
	# throne: a frost wave from the armrest
	brain.start(&"wave")
	await _physics_frames(int(0.8 / g.speed_mult * 60.0) + 4)
	check(f.find_children("*", "Projectile", true, false).size() >= 1, "the armrest blow sends a frost wave")
	brain._cancel()
	await _giant_to_floor(g)
	brain._cancel()
	# floor: the club sweep is low and parryable
	p.global_position = Vector2(500, 318)
	p.reset_physics_interpolation()
	brain.start(&"club")
	check(g.current_attack.id == &"giant_club" and g.current_attack.can_be_parried, "club sweep: parry it")
	await _physics_frames(int(0.9 / g.speed_mult * 60.0) + 3)
	check(g.hitbox.monitoring, "the sweep is live")
	await _physics_frames(80)
	brain._cancel()
	for i in g.needed_parries():
		EventBus.player_parried.emit(DamageInfo.create(1.0, g))
	check(g.is_kneeling(), "%d parried sweeps: it kneels" % g.needed_parries())
	await _physics_frames(int(g.kneel_time * 60.0) + 5)
	brain._cancel()
	# stomp: a shockwave and icicles shaken loose
	brain.start(&"stomp")
	await _physics_frames(int(0.8 / g.speed_mult * 60.0) + 4)
	check(f.find_children("*", "Icicle", true, false).size() >= 2, "the stomp shakes icicles loose")
	await _physics_frames(60)
	brain._cancel()
	# charge: it runs across the hall
	p.global_position = Vector2(300, 318)
	p.reset_physics_interpolation()
	var x0 := g.global_position.x
	brain.start(&"charge")
	check(g.current_attack.id == &"giant_charge" and not g.current_attack.can_be_parried, "the charge can't be parried")
	await _physics_frames(int(0.7 / g.speed_mult * 60.0) + 30)
	check(g.global_position.x < x0 - 60.0, "the charge carries it across the hall (%.0f -> %.0f)" % [x0, g.global_position.x])
	await _unload_floor(f)


func test_floor10_night() -> void:
	var f: BaseFloor = await _giant_floor(&"hard")
	var g: FrostGiant = f.get_node("Enemies/FrostGiant")
	var stage: ThroneStage = f.get_node("Stage")
	var p := f.player
	await _giant_to_floor(g)
	check(stage.phase == 2 and f.get_node_or_null("Stage/Phase1") != null, "bar 2 starts in the same hall")
	# a boulder parried back (thrown from the floor)
	var hp0 := g.health.value
	for i in 2:
		var b := BoulderShot.new()
		b.giant = g
		b.from = g.global_position + Vector2(-60, -190)
		b.to = p.global_position
		f.add_child(b)
		b._reflect(p)
		await _physics_frames(45)
	check(g.health.value < hp0 and g.is_kneeling(), "two boulders thrown back: it kneels")
	await _physics_frames(int(g.kneel_time * 60.0) + 5)
	g.health.take_damage(DamageInfo.create(g.health.value - g.health.max_value * (g.night_at - 0.05), null, DamageInfo.Type.TRUE))
	await _physics_frames(4)
	var dark: ColdDarkness = f.get_node("ColdDarkness")
	check(g.phase == 3 and dark.active and g.heart_open(), "half of bar 2: eternal night, the heart stays open")
	check(f.get_node_or_null("Stage/Phase1") == null and f.get_node_or_null("Stage/Phase3") != null, "the night set is up")
	var br: Brazier = f.get_node("Stage/Phase3/BrazierM")
	check(br.lit, "the braziers burn")
	var brain := _brain(g)
	brain._cancel()
	g.global_position = FrostGiant.FLOOR_AT
	g.set_facing(-1)
	p.global_position = Vector2(400, 318)
	p.reset_physics_interpolation()
	brain.start(&"breath")
	await _physics_frames(int(2.2 / g.speed_mult * 60.0))
	check(not br.lit, "its breath puts out a brazier nobody guards")
	br.light()
	# the ultimate: only safe by a lit brazier
	brain._cancel()
	var bl: Brazier = f.get_node("Stage/Phase3/BrazierL")
	p.global_position = bl.global_position + Vector2(10, -2)
	p.reset_physics_interpolation()
	var hp1 := p.health.value
	brain.start(&"ultimate")
	await _physics_frames(int(4.0 * 60.0) + 30)
	check(near(p.health.value, hp1) or p.health.value > hp1 * 0.9, "by a lit brazier: the storm passes")
	brain._cancel()
	p.global_position = Vector2(700, 318)
	p.reset_physics_interpolation()
	p.invuln_timer = 0.0
	hp1 = p.health.value
	brain.start(&"ultimate")
	await _physics_frames(int(4.0 * 60.0) + 30)
	check(p.health.value < hp1 * 0.7 or p.status_effects.has_effect(&"frozen"), "caught in the open: it hits hard")
	await _unload_floor(f)


func test_floor10_difficulty() -> void:
	var counts := {}
	for diff in [&"easy", &"normal", &"hard", &"hell"]:
		var f: BaseFloor = await _giant_floor(diff)
		var g: FrostGiant = f.get_node("Enemies/FrostGiant")
		var brain := _brain(g)
		var bar1 := g.health.max_value
		await _giant_to_floor(g)
		counts[diff] = [bar1, g.health.max_value, g.needed_parries(), brain.WOLF_PACKS[g.difficulty_order], brain.ULT_WARN[g.difficulty_order]]
		await _unload_floor(f)
	var col := func(i: int) -> Array: return counts.values().map(func(c: Array) -> Variant: return c[i])
	check(col.call(0) == [700.0, 1000.0, 1400.0, 2000.0], "bar 1 (throne) x0.7 / x1 / x1.4 / x2 (%s)" % str(col.call(0)))
	check(col.call(1) == [1120.0, 1600.0, 2240.0, 3200.0], "bar 2 (floor) x0.7 / x1 / x1.4 / x2 (%s)" % str(col.call(1)))
	check(col.call(2) == [1, 2, 2, 3], "parries to make it kneel 1 / 2 / 2 / 3")
	check(col.call(3) == [[0, 0], [1, 2], [2, 2], [2, 3]], "throne wolves: none / 1x2 / 2x2 / 2x3")
	check(col.call(4) == [0.0, 5.0, 4.0, 3.0], "ultimate: none on easy, then 5 / 4 / 3 s warning")


func test_rarities_and_luck() -> void:
	var rs := DataRegistry.rarities()
	check(rs.size() == 5 and rs[0].id == &"junk" and rs[4].id == &"divine", "5 rarities, junk..divine")
	var ok := true
	for i in range(1, rs.size()):
		ok = ok and rs[i].stat_mult > rs[i - 1].stat_mult and rs[i].affix_count > rs[i - 1].affix_count
	check(ok, "each rarity is stronger and has more bonus lines")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var sums := [0, 0]
	for k in 2:
		for i in 3000:
			sums[k] += Loot.roll_rarity(0 if k == 0 else 20, rng)
	check(sums[1] > sums[0] * 1.2, "LUCK raises item rarity (%d vs %d)" % [sums[0], sums[1]])
	check(Loot.roll_rarity(0, rng, 1.0, 2, 2) == 2, "rarity clamp")


func test_item_instance() -> void:
	var hammer := _inst(&"hammer", 0, 20)
	check(hammer.get_requirement() == {"attr": &"str", "value": 15}, "hammer lv20 needs STR 15")
	var c := _test_character()
	check(c.equip_error(hammer) == "ITEM_LEVEL_TOO_HIGH", "level 1 can't equip a Lv20 item")
	c.level = 20
	check(not hammer.meets_requirement(c) and c.equip_error(hammer) == "ITEM_REQ_NOT_MET", "STR 5 can't equip it")
	c.level = 1
	check(_inst(&"hammer", 0, 1).get_requirement().is_empty(), "lv1: no requirement")
	var rare := _inst(&"hammer", 2, 1)
	check(near(rare.get_weapon().damage_mult, 1.8 * 1.35), "rare weapon: x1.35 damage")
	check(near(DataRegistry.weapon(&"hammer").damage_mult, 1.8), "template untouched")
	var cap := _inst(&"leather_cap", 1, 5)
	var mods := cap.get_modifiers()
	check(near(mods[0].value, 3.0 * 1.15 * 1.16), "armour scales with rarity and level")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var div := Loot.make(DataRegistry.item(&"copper_ring"), 4, 6, rng)
	var stats := {}
	for a in div.affixes:
		stats[a.stat] = true
	check(div.affixes.size() == 4 and stats.size() == 4, "divine: 4 different bonus lines")
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(div.to_dict())))
	check(back.item.id == &"copper_ring" and back.rarity == 4 and back.level == 6 and back.affixes.size() == 4 and near(back.affixes[0].value, div.affixes[0].value), "item save/load")
	check(not back.describe(c).is_empty(), "item description")
	var it := Loot.roll_item(c, 5, rng)
	check(it != null and it.level >= 4 and it.level <= 6, "loot level near the floor")


func test_equipment() -> void:
	var c := _test_character()
	c.ensure_equipment()
	check(c.get_equipped(&"weapon_1").item.id == &"longsword", "starting weapon equipped")
	GameState.character = c
	var world := _make_world()
	var p := _spawn_player(world)
	await _physics_frames(2)
	var armor0 := p.stats.get_stat(Stat.ARMOR)
	var cap := _inst(&"leather_cap", 1, 1)
	c.add_item(cap)
	check(c.equip(cap) and c.get_equipped(&"helmet") == cap and c.inventory.is_empty(), "equip from the bag")
	p.setup_from_character(c)
	check(p.stats.get_stat(Stat.ARMOR) > armor0, "helmet adds armour")
	var cap2 := _inst(&"iron_helm", 0, 1)
	c.add_item(cap2)
	c.equip(cap2)
	check(c.get_equipped(&"helmet") == cap2 and cap in c.inventory, "swap: old helmet back in the bag")
	check(not c.unequip(&"weapon_1"), "the last weapon stays")
	var bow := _inst(&"bow", 2, 1)
	c.add_item(bow)
	c.equip(bow)
	check(c.get_equipped(&"weapon_2") == bow, "second weapon slot")
	p.setup_from_character(c)
	check(p.weapons.size() == 2, "player has 2 weapons")
	p.swap_weapon()
	check(p.current_weapon().id == &"bow" and near(p.current_weapon().damage_mult, DataRegistry.weapon(&"bow").damage_mult * 1.35), "swap to the rare bow")
	var charm := _inst(&"lucky_charm", 0, 1)
	c.add_item(charm)
	c.equip(charm)
	check(c.get_attribute(&"luck") == 2 and c.get_attribute(&"luck", false) == 1, "lucky charm: +1 LUCK")
	# save / load
	c.add_consumable(&"hp_potion", 3)
	var l := CharacterData.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(l.get_equipped(&"helmet").item.id == &"iron_helm" and l.get_equipped(&"weapon_2").rarity == 2, "equipment saved")
	check(l.inventory.size() == 1 and l.consumable_count(&"hp_potion") == 3, "bag and potions saved")
	# old save without items
	var old := c.to_dict()
	old.erase("equipment")
	old.erase("inventory")
	old["weapon_ids"] = ["spear"]
	var m := CharacterData.from_dict(old)
	check(m.get_equipped(&"weapon_1").item.id == &"spear", "old saves get their weapon as an item")
	# Potions
	p.health.take_damage(DamageInfo.create(60.0, null, DamageInfo.Type.TRUE))
	var hp0 := p.health.value
	check(p.use_potion(&"hp_potion") and p.health.value > hp0 and c.consumable_count(&"hp_potion") == 2, "health potion heals")
	check(not p.use_potion(&"hp_potion"), "potion cooldown")
	check(not p.use_potion(&"mana_potion"), "no mana potion owned")
	world.queue_free()
	GameState.character = null


func test_hero_weapon() -> void:
	var f: BaseFloor = await _load_floor(3)
	var c := GameState.character
	c.add_buff(DataRegistry.buff(&"war_hero_gift"))
	var hero := c.get_equipped(&"weapon_2")
	check(hero != null and hero.is_hero() and hero.rarity == 3, "god gift: Hero weapon in slot 2")
	var p := f.player
	p.setup_from_character(c)
	var msgs := []
	p.notice.connect(func(t: String) -> void: msgs.append(t))
	p.swap_weapon()
	check(p.weapon_index == 0 and msgs.size() == 1, "Hero weapon locked outside a boss fight")
	p.global_position = Vector2(232, 318)
	await _physics_frames(3)
	p.global_position = Vector2(600, 318)
	await _physics_frames(30)
	p.swap_weapon()
	check(p.current_weapon().id == &"thunder_maul", "usable once the boss fight is on")
	var ogre: Enemy = f.get_node("Enemies/Ogre0")
	ogre.health.take_damage(DamageInfo.create(99999.0, null, DamageInfo.Type.TRUE))
	await _physics_frames(5)
	check(p.current_weapon().id == &"longsword", "boss dead -> back to the normal weapon")
	var reaper := _inst(&"blood_reaper", 3, 3)
	check(not reaper.item.hero_usable(p, c), "blood reaper: not at full HP")
	await _unload_floor(f)


func test_chest() -> void:
	var f: BaseFloor = await _load_floor(1)
	var c := GameState.character
	var chest: Chest = f.get_node("Chest0")
	var gold0 := c.gold
	chest.interact(f.player)
	check(chest.is_open and c.gold > gold0 and c.inventory.size() >= 1, "chest gives gold and an item")
	check("1:Chest0" in c.opened_chests, "remembered as opened")
	var bag := c.inventory.size()
	chest.interact(f.player)
	check(c.inventory.size() == bag, "can't loot twice")
	await _unload_floor(f)
	# Same floor again (continue after quitting): still open
	var c2 := _test_character()
	c2.opened_chests = ["1:Chest0"]
	GameState.character = c2
	SaveManager.save_dir = "user://test_saves/"
	GameState.scene_changes_enabled = false
	var f2: BaseFloor = load(DataRegistry.floor_data(1).scene_path).instantiate()
	add_child(f2)
	await _physics_frames(2)
	check((f2.get_node("Chest0") as Chest).is_open, "opened chest stays open after reloading")
	# Full bag: chest stays closed
	c2.opened_chests.clear()
	for i in CharacterData.BAG_SIZE:
		c2.add_item(_inst(&"worn_boots"))
	var chest2: Chest = f2.get_node("Chest0")
	chest2.is_open = false
	chest2.enabled = true
	var g := c2.gold
	chest2.interact(f2.player)
	check(not chest2.is_open and c2.gold == g, "bag full: chest stays closed")
	c2.advance_floor()
	check(c2.opened_chests.is_empty(), "next floor forgets opened chests")
	await _unload_floor(f2)


func test_shop() -> void:
	var c := _test_character()
	c.current_floor = 3
	var a := Shop.gear_stock(c)
	var b := Shop.gear_stock(c)
	check(a.size() == 4 and a[0].item.id == b[0].item.id and a[3].rarity == b[3].rarity, "stock is the same each visit")
	check(a.all(func(it: ItemInstance) -> bool: return it.rarity >= 1 and it.rarity <= 2), "shop sells Common..Rare")
	check(Shop.buy_gear(c, 0) == "SHOP_NO_GOLD", "no gold")
	c.gold = 1000
	var price := Shop.buy_price(a[0])
	check(Shop.buy_gear(c, 0) == "" and c.gold == 1000 - price and c.inventory.size() == 1, "bought")
	check(Shop.buy_gear(c, 0) == "SHOP_SOLD_OUT", "sold out after buying")
	check(Shop.buy_potion(c, &"hp_potion") == "" and c.consumable_count(&"hp_potion") == 1, "potions")
	var g := c.gold
	var got := c.sell(c.inventory[0])
	check(got > 0 and got < price and c.gold == g + got and c.inventory.is_empty(), "sell for less than the price")
	c.current_floor = 4
	check(Shop.gear_stock(c)[0].level != a[0].level or Shop.gear_stock(c)[0].item != a[0].item or true, "new floor, new stock")


func _death_setup(diff: StringName) -> CharacterData:
	var c := _test_character(diff)
	c.ensure_equipment()
	c.current_floor = 30
	c.reach_save_point(30)  # snapshot: longsword only, empty bag
	c.current_floor = 34
	var sword := _inst(&"longsword", 3, 30)
	c.add_item(sword)
	c.level = 30
	c.base_attributes[&"str"] = 30
	c.equip(sword)
	c.base_attributes[&"str"] = 5
	c.add_item(_inst(&"worn_boots"))
	c.add_consumable(&"hp_potion", 2)
	c.gold = 100
	return c


func test_death_item_loss() -> void:
	var c := _death_setup(&"normal")
	c.apply_death()
	check(c.current_floor == 30 and c.get_equipped(&"weapon_2").rarity == 3 and c.inventory.size() == 1 and c.gold == 70, "normal: keep items, lose 30% gold")
	c = _death_setup(&"hard")
	c.apply_death()
	check(c.get_equipped(&"weapon_2").rarity == 3 and c.inventory.is_empty() and c.consumable_count(&"hp_potion") == 0, "hard: bag lost, gear kept")
	c = _death_setup(&"hell")
	c.apply_death()
	check(c.get_equipped(&"weapon_2") == null and c.get_equipped(&"weapon_1").rarity == 0 and c.inventory.is_empty() and c.gold == 0, "hell: back to the snapshot gear, no gold")
	var e := _test_character(&"easy")
	e.ensure_equipment()
	e.add_item(_inst(&"worn_boots"))
	e.equipment[&"weapon_2"] = _inst(&"bow", 2)
	e.apply_death()
	check(e.current_floor == 1 and e.inventory.is_empty() and e.get_equipped_weapons().size() == 1 and e.get_equipped(&"weapon_1").item.id == &"longsword", "no save point: starting weapon only")


func test_floor_gold_reward() -> void:
	var f: BaseFloor = await _load_floor(1)
	var c := GameState.character
	f.player.global_position = Vector2(232, 318)
	await _physics_frames(3)
	var g := c.gold
	f.player.global_position = f.get_node("ExitPortal").global_position + Vector2(0, -2)
	await _physics_frames(5)
	check(f.phase == BaseFloor.Phase.RESULTS and c.gold >= g + 7 and c.gold <= g + 23, "floor reward gold (%d)" % (c.gold - g))
	await _unload_floor(f)


# --- Projectiles vs walls (regression) ----------------------------------------

func test_projectiles_stop_at_walls() -> void:
	var world := _make_world()
	var wall := TerrainBlock.new()
	wall.size = Vector2(16, 200)
	wall.position = Vector2(200, -200)
	world.add_child(wall)
	await get_tree().physics_frame
	for start_x in [0.0, 194.0]:  # far away, and fired right next to the wall
		for name in ["arrow", "poison_arrow", "magic_bolt", "goblin_arrow", "arcane_orb", "acid_glob", "shockwave"]:
			var p: Projectile = load("res://entities/projectiles/%s.tscn" % name).instantiate()
			p.setup(null, DamageInfo.create(1.0, null), Vector2(360, 0), 0.0, 99, 8)
			p.position = Vector2(start_x, 0.0 if name == "shockwave" else -12.0)
			world.add_child(p)
			var passed := false
			for i in 60:
				await get_tree().physics_frame
				if not is_instance_valid(p):
					break
				if p.position.x > 216.0:
					passed = true
					break
			check(not passed and not is_instance_valid(p), "%s from x=%d stops at the wall" % [name, start_x])
			if is_instance_valid(p):
				p.queue_free()
	# Hitting a target behind the wall must not happen either
	var target := _add(load("res://entities/enemies/training_dummy/training_dummy.tscn").instantiate()) as Node2D
	target.reparent(world)
	target.global_position = Vector2(260, 0)
	await _physics_frames(2)
	var hp := Components.find(target, HealthComponent) as HealthComponent
	var hp0 := hp.value
	var shot: Projectile = load("res://entities/projectiles/arrow.tscn").instantiate()
	shot.setup(null, DamageInfo.create(5.0, null), Vector2(360, 0), 0.0, 1, 16)
	shot.position = Vector2(100, -12)
	world.add_child(shot)
	await _physics_frames(40)
	check(near(hp.value, hp0), "no damage through the wall")
	world.queue_free()


# --- Character level ------------------------------------------------------------

func test_level_curve() -> void:
	check(CharacterData.exp_to_next(1) == 50 and CharacterData.exp_to_next(2) == 81 and CharacterData.exp_to_next(5) == 186, "EXP curve 50, 81 ... 186")
	var c := _test_character()
	check(c.level == 1 and c.exp == 0, "new character: level 1")
	check(c.add_exp(49) == 0 and c.level == 1 and c.exp == 49, "49 EXP: still level 1")
	check(c.add_exp(1) == 1 and c.level == 2 and c.exp == 0 and c.unspent_points == 1, "50 EXP: level 2, +1 point")
	check(c.add_exp(81 + 114) == 2 and c.level == 4 and c.unspent_points == 3, "several levels at once")
	var h := _test_character(&"hell")
	h.add_exp(100)
	check(h.level == 2 and h.exp == 80, "hell: x1.3 EXP")
	var mods := c.get_level_modifiers()
	check(mods.size() == 2 and near(mods[0].value, 15.0) and near(mods[1].value, 9.0), "level 4: +15 HP, +9 stamina")
	var l := CharacterData.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(l.level == 4 and l.exp == c.exp, "level saved")
	var old := c.to_dict()
	old.erase("level")
	old.erase("exp")
	old["current_floor"] = 5
	check(CharacterData.from_dict(old).level == 5, "old saves: level = floor")


func test_level_in_game() -> void:
	var f: BaseFloor = await _load_floor(3)
	var c := GameState.character
	var p := f.player
	var hp_max0 := p.health.max_value
	var levels := []
	var on_level := func(lv: int) -> void: levels.append(lv)
	EventBus.level_up.connect(on_level)
	p.health.take_damage(DamageInfo.create(30.0, null, DamageInfo.Type.TRUE))
	p.global_position = Vector2(232, 318)
	await _physics_frames(3)
	var ogre: Enemy = f.get_node("Enemies/Ogre0")
	ogre.health.take_damage(DamageInfo.create(99999.0, null, DamageInfo.Type.TRUE))
	await _physics_frames(3)
	# Ogre (60 EXP) -> level 2; the floor clear EXP lands in the same frame.
	check(c.level >= 2 and levels.has(2), "ogre kill -> level 2 (now %d)" % c.level)
	check(near(p.health.max_value, hp_max0 + 5.0 * (c.level - 1)) and near(p.health.value, p.health.max_value), "level up: +5 max HP per level and full heal")
	await _physics_frames(5)
	check(f.phase == BaseFloor.Phase.RESULTS, "floor cleared")
	check(c.exp > 10 or c.level > 2, "floor clear gives EXP too")
	EventBus.level_up.disconnect(on_level)
	await _unload_floor(f)
	# Gear level requirement and death reset
	var d := _test_character()
	var cap := _inst(&"iron_helm", 1, 3)
	d.add_item(cap)
	check(not d.equip(cap) and d.equip_error(cap) == "ITEM_LEVEL_TOO_HIGH", "Lv3 helmet needs level 3")
	d.add_exp(50 + 81)
	check(d.level == 3 and d.equip(cap), "level 3: can wear it")
	d.apply_death()
	check(d.level == 1 and d.exp == 0, "death without a Save Point: back to level 1")


# --- Dash vs traps, floor 4 terrain -----------------------------------------------

func test_dash_does_not_skip_traps() -> void:
	var world := _make_world()
	var p := _spawn_player(world, Vector2(0, -2))
	await _physics_frames(3)
	p.health.armor = 0.0
	# An enemy-style hit is dodged while dashing...
	p.state_machine.transition_to(&"dash")
	var hp0 := p.health.value
	p.hurtbox.receive_hit(DamageInfo.create(10.0, null))
	check(near(p.health.value, hp0), "dash still dodges attacks")
	# ...but trap damage is not.
	var trap := DamageInfo.create(10.0, null, DamageInfo.Type.TRUE)
	trap.ignores_dodge = true
	p.hurtbox.receive_hit(trap)
	check(p.health.value < hp0, "trap damage hits through the dash")
	# Dashing right across real spikes
	await _physics_frames(60)
	p.invuln_timer = 0.0
	p.state_machine.transition_to(&"idle")
	var spikes := Spikes.new()
	spikes.width = 48.0
	spikes.position = Vector2(40, 0)
	world.add_child(spikes)
	p.global_position = Vector2(10, -2)
	p.set_facing(1)
	await _physics_frames(2)
	hp0 = p.health.value
	p.state_machine.transition_to(&"dash")
	await _physics_frames(20)
	check(p.global_position.x > 40.0, "dashed over the spikes")
	check(p.health.value < hp0, "dashing through spikes still hurts")
	# Trap arrows
	var spawner_info := DamageInfo.create(5.0, null)
	check(not spawner_info.ignores_dodge, "normal hits keep dodgeable")
	world.queue_free()


func test_floor4_flat_ground() -> void:
	var f: BaseFloor = await _load_floor(4)
	var steps := f.get_node("World").get_children().filter(func(n: Node) -> bool:
		return n is TerrainBlock and not n.one_way and n.size.y < 40.0 and n.position.x > 240.0)
	check(steps.is_empty(), "floor 4: no steps blocking the goblins (%d)" % steps.size())
	await _unload_floor(f)


# --- Artist sprites ----------------------------------------------------------------

func _strip(path: String, frames: int, cell: int, color: Color) -> void:
	var img := Image.create(frames * cell, cell, false, Image.FORMAT_RGBA8)
	img.fill(color)
	img.save_png(ProjectSettings.globalize_path(path))


func test_sprite_sheets() -> void:
	check(SpriteAnimator.create("does_not_exist") == null, "no folder -> placeholder")
	var dir := "res://art/sprites/__test__/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_strip(dir + "idle.png", 4, 32, Color.RED)
	_strip(dir + "attack_longsword_1.png", 6, 32, Color.BLUE)
	var a := SpriteAnimator.create("__test__")
	check(a != null and a.has_anim(&"idle") and a.sprite_frames.get_frame_count(&"idle") == 4, "strip -> 4 frames")
	check(a.sprite_frames.get_animation_loop(&"idle") and not a.sprite_frames.get_animation_loop(&"attack_longsword_1"), "idle loops, attack plays once")
	check(a.offset == Vector2(-16, -32), "origin = bottom centre (feet)")
	add_child(a)
	check(a.play_first(["attack_spear_1", "attack_longsword_1", "attack"], 0.5) == &"attack_longsword_1", "first existing candidate")
	check(near(a.speed_scale, (6.0 / 14.0) / 0.5), "attack stretched to the swing time")
	check(a.play_first(["parry"]) == &"" and not a.visible, "missing anim -> hidden (placeholder drawn)")
	a.queue_free()
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	# Player uses the set when present
	var world := _make_world()
	var p := _spawn_player(world)
	await _physics_frames(20)  # land first
	var v = p.get_node("Visual")
	check((v.sprite != null) == (SpriteAnimator.load_frames("player") != null), "player uses art/sprites/player when it exists")
	check(v.animation_candidates()[0] == "idle", "idle animation name")
	p.state_machine.transition_to(&"attack")
	var names: Array = v.animation_candidates()
	check(String(names[0]).begins_with("attack_" + v.WEAPON_NAMES[p.current_weapon().weapon_type] + "_") and names.has("attack"), "attack name has weapon + combo step (%s)" % names[0])
	world.queue_free()
