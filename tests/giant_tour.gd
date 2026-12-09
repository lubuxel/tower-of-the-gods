extends Node
## Dev tool: records the Frost Giant fight through its three phases (god
## mode): <out_dir>/f_0000.png.. every 3rd frame.
## flatpak run org.godotengine.Godot --path . --resolution 1280x720 res://tests/giant_tour.tscn -- <out_dir> [seconds per phase] [difficulty]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var per := float(args[1]) if args.size() > 1 else 9.0
	DirAccess.make_dir_recursive_absolute(out_dir)
	Engine.max_fps = 60
	GameState.scene_changes_enabled = false
	SaveManager.save_dir = "user://probe_saves/"
	if args.size() > 2:
		Admin.difficulty_id = StringName(args[2])
	GameState.character = Admin.make_test_character(10)
	var f: BaseFloor = load(DataRegistry.floor_data(10).scene_path).instantiate()
	add_child(f)
	await get_tree().process_frame
	Admin.god_mode = true
	f.start_challenge()
	var giant: FrostGiant = f.get_node("Enemies/FrostGiant")
	var spots := [Vector2(600, 318), Vector2(300, 318), Vector2(500, 318)]
	var i := 0
	for ph in 3:
		if ph == 1:
			giant.health.take_damage(DamageInfo.create(giant.health.value - giant.health.max_value * 0.6, null, DamageInfo.Type.TRUE))
		elif ph == 2:
			giant.health.take_damage(DamageInfo.create(giant.health.value - giant.health.max_value * 0.3, null, DamageInfo.Type.TRUE))
		await get_tree().physics_frame
		await get_tree().physics_frame
		f.player.global_position = spots[ph]
		f.player.reset_physics_interpolation()
		f.player.get_node("Camera2D").reset_smoothing()
		var t := 0.0
		while t < per:
			var k := int(t * 60.0)
			if k % 50 == 0:
				Input.action_press(&"jump")
			elif k % 50 == 6:
				Input.action_release(&"jump")
			await RenderingServer.frame_post_draw
			if k % 3 == 0:
				get_viewport().get_texture().get_image().save_png(out_dir.path_join("f_%04d.png" % i))
				i += 1
			t += 1.0 / 60.0
	print("recorded ", i)
	get_tree().quit()
