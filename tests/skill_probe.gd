extends Node
## Dev tool: casts every skill in a floor with the admin character and
## prints errors. flatpak run org.godotengine.Godot --path . res://tests/skill_probe.tscn


func _ready() -> void:
	GameState.scene_changes_enabled = false
	SaveManager.save_dir = "user://probe_saves/"
	GameState.character = Admin.make_test_character(3)
	var scene: BaseFloor = load("res://floors/floor_003/floor_003.tscn").instantiate()
	add_child(scene)
	await get_tree().process_frame
	var p: Player = scene.player
	p.global_position.x = 600
	p.reset_physics_interpolation()
	scene.start_challenge()
	for s: SkillData in DataRegistry.skills():
		var c := GameState.character
		var slot := 3 if s.is_ultimate else 0
		c.set_skill_slot(slot, s.id)
		p.setup_from_character(c)
		p.mana.refill(); p.stamina.refill(); p.health.refill()
		p.skills._cooldowns[slot] = 0.0
		print("CAST ", s.id)
		var ok := p.try_cast_skill(slot) if p.has_method("try_cast_skill") else false
		if not ok:
			Input.action_press([&"skill_1", &"skill_2", &"skill_3", &"skill_4"][slot])
			await get_tree().physics_frame
			Input.action_release([&"skill_1", &"skill_2", &"skill_3", &"skill_4"][slot])
		for k in 70:
			await get_tree().physics_frame
	print("PROBE DONE")
	get_tree().quit()
