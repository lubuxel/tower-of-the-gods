extends Node
## Dev tool: plays a scripted input sequence on a floor and saves every
## rendered frame to <out_dir>/f_0000.png (to check motion smoothness).
## flatpak run org.godotengine.Godot --path . res://tests/record.tscn -- <floor scene> <out_dir> [seconds]

const SCRIPT := [  # [time, action, press?]
	[0.3, &"move_right", true], [1.0, &"jump", true], [1.1, &"jump", false],
	[1.9, &"dash", true], [1.95, &"dash", false], [2.4, &"move_right", false],
	[2.5, &"attack", true], [2.55, &"attack", false], [2.8, &"attack", true], [2.85, &"attack", false],
	[3.1, &"attack", true], [3.15, &"attack", false],
]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0]
	var out_dir: String = args[1]
	var seconds: float = float(args[2]) if args.size() > 2 else 4.0
	DirAccess.make_dir_recursive_absolute(out_dir)
	Engine.max_fps = 60
	GameState.scene_changes_enabled = false
	SaveManager.save_dir = "user://probe_saves/"
	GameState.character = Admin.make_test_character(1)
	GameState.character.equipment[&"weapon_1"] = ItemInstance.create(DataRegistry.weapon(&"longsword"), 0, 1)
	var boss := args.size() > 3 and args[3] == "boss"
	var every := 3 if boss else 1
	var scene: Node = load(scene_path).instantiate()
	add_child(scene)
	await get_tree().process_frame
	if boss and scene is BaseFloor:
		Admin.god_mode = true
		scene.start_challenge()
		var foe: Node2D = null
		for e in get_tree().get_nodes_in_group(&"enemy"):
			foe = e
		if foe:
			scene.player.global_position = foe.global_position + Vector2(-90, 0)
			scene.player.reset_physics_interpolation()
	var t := 0.0
	var i := 0
	var step := 0
	while t < seconds:
		while not boss and step < SCRIPT.size() and t >= SCRIPT[step][0]:
			if SCRIPT[step][2]:
				Input.action_press(SCRIPT[step][1])
			else:
				Input.action_release(SCRIPT[step][1])
			step += 1
		await RenderingServer.frame_post_draw
		if int(t * 60.0) % every == 0:
			get_viewport().get_texture().get_image().save_png(out_dir.path_join("f_%04d.png" % i))
			i += 1
		t += 1.0 / 60.0
	print("recorded ", i)
	get_tree().quit()
