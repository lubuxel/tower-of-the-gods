extends Node
## Dev tool: opens a scene, waits, saves a PNG, quits.
## flatpak run org.godotengine.Godot --path . res://tests/screenshot.tscn -- <scene> <out.png> [frames] [locale] [player_x] [step]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0] if args.size() > 0 else "res://floors/test_room/test_room.tscn"
	var out: String = args[1] if args.size() > 1 else "user://screenshot.png"
	var frames: int = int(args[2]) if args.size() > 2 else 60
	if args.size() > 3 and args[3] != "-":
		TranslationServer.set_locale(args[3])
	var scene: Node = load(scene_path).instantiate()
	add_child(scene)
	await get_tree().process_frame
	if args.size() > 4 and args[4] != "-":
		var player := get_tree().get_first_node_in_group(&"player") as Node2D
		if player:
			player.global_position.x = float(args[4])
	if args.size() > 5 and scene.has_method("_show_step"):
		# Character creation preview: fake a rolled character and jump to a step.
		var c: CharacterData = scene.get("_char")
		c.roll_tier = 1
		c.base_attributes = {&"str": 7, &"agi": 5, &"int": 3, &"luck": 4}
		scene.call("_show_step", int(args[5]))
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()
