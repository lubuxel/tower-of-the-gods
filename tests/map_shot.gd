extends Node
## Dev tool: screenshots a whole floor screen by screen (rows from the
## bottom up, columns left to right) into <out_dir>/m_<row>_<col>.png.
## flatpak run org.godotengine.Godot --path . --resolution 1280x720 res://tests/map_shot.tscn -- <floor n> <out_dir> [challenge] [lit]
## `lit`: hide the darkness of dark floors (overview).


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0])
	var out_dir: String = args[1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	GameState.scene_changes_enabled = false
	SaveManager.save_dir = "user://probe_saves/"
	GameState.character = Admin.make_test_character(n)
	var f: BaseFloor = load(DataRegistry.floor_data(n).scene_path).instantiate()
	add_child(f)
	await get_tree().process_frame
	if "challenge" in args:
		Admin.god_mode = true
		f.start_challenge()
	if "lit" in args:
		for cm in f.find_children("*", "CanvasModulate", true, false):
			cm.visible = false
	for c in f.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	f.player.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera2D.new()
	f.add_child(cam)
	cam.make_current()
	var xs: Array[float] = []
	var x := 320.0
	while x < f.room_size.x - 320.0:
		xs.append(x)
		x += 640.0
	xs.append(f.room_size.x - 320.0)
	var y := 180.0
	var row := 0
	while y > f.room_top + 100.0:
		for col in xs.size():
			cam.global_position = Vector2(xs[col], y)
			for k in 8:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out_dir.path_join("m_%02d_%02d.png" % [row, col]))
		y -= 360.0
		row += 1
	print("shots ", row, " x ", xs.size(), " cols ", xs)
	get_tree().quit()
