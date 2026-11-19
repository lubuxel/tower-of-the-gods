extends Node
## Headless test runner for core systems.
## Run:  flatpak run org.godotengine.Godot --headless --path . res://tests/test_runner.tscn
## Exit code 0 = all passed.

var _passed := 0
var _failed := 0


func _ready() -> void:
	set_process(false)
	for method in get_method_list():
		var name: String = method.name
		if name.begins_with("test_"):
			await call(name)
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
