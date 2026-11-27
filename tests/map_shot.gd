extends Node
## Dev tool: screenshots a whole floor, one screen at a time from the bottom
## up (climbing floors) and saves <out_dir>/m_00.png.. to stitch together.
## flatpak run org.godotengine.Godot --path . --resolution 1280x720 res://tests/map_shot.tscn -- <floor n> <out_dir> [challenge]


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
	if args.size() > 2:
		Admin.god_mode = true
		f.start_challenge()
	f.ui.visible = false
	for c in f.get_children():
		if c is CanvasLayer:
			c.visible = false
	f.player.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera2D.new()
	f.add_child(cam)
	cam.make_current()
	var y := 360.0 - 180.0
	var i := 0
	while y > f.room_top + 100.0:
		for x in [320.0, 560.0]:
			cam.global_position = Vector2(x, y)
			cam.force_update_scroll()
			for k in 8:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out_dir.path_join("m_%02d_%d.png" % [i, int(x)]))
		y -= 300.0
		i += 1
	print("shots ", i)
	get_tree().quit()
