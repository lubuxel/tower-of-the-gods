extends Node
## Dev tool: visits spots of a floor in god mode, holding inputs, and saves
## every 3rd frame to <out_dir>/f_0000.png (to check hazards / enemies).
## flatpak run org.godotengine.Godot --path . --resolution 1280x720 res://tests/tour.tscn -- <floor n> <out_dir>

## [position, seconds, held action or ""]
const STOPS := {
	6: [
		[Vector2(740, 128), 3.0, &"move_left"],
		[Vector2(640, -67), 2.0, &"move_right"],
		[Vector2(640, -697), 3.5, &"jump"],
		[Vector2(450, -862), 3.0, &""],
		[Vector2(330, -1302), 5.0, &"attack"],
	],
	7: [
		[Vector2(300, 318), 3.5, &"move_right"],
		[Vector2(990, 318), 3.0, &"attack"],
		[Vector2(1200, 318), 2.5, &"jump"],
		[Vector2(1880, 260), 3.0, &""],
		[Vector2(1480, -382), 4.0, &"move_right"],
	],
	8: [
		[Vector2(470, 318), 3.0, &"move_right"],
		[Vector2(1100, 310), 3.0, &"attack"],
		[Vector2(1880, 298), 2.5, &"attack"],
		[Vector2(2505, 118), 4.5, &""],
		[Vector2(3420, 298), 7.0, &""],
	],
	9: [
		[Vector2(980, 298), 14.0, &"attack"],
		[Vector2(1250, 318), 6.0, &"attack"],
	],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0])
	var out_dir: String = args[1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Engine.max_fps = 60
	GameState.scene_changes_enabled = false
	SaveManager.save_dir = "user://probe_saves/"
	GameState.character = Admin.make_test_character(n)
	var f: BaseFloor = load(DataRegistry.floor_data(n).scene_path).instantiate()
	add_child(f)
	await get_tree().process_frame
	Admin.god_mode = true
	f.start_challenge()
	var i := 0
	for stop: Array in STOPS.get(n, []):
		f.player.global_position = stop[0]
		f.player.reset_physics_interpolation()
		f.player.get_node("Camera2D").reset_smoothing()
		var mist := f.get_node_or_null("Hazards/FrostMist") as FrostMist
		if mist:
			mist.surface_y = stop[0].y + 140.0  # show it just below
		var t := 0.0
		while t < stop[1]:
			if stop[2] != &"":
				if stop[2] == &"jump" or stop[2] == &"attack":
					if int(t * 60.0) % 40 == 0:
						Input.action_press(stop[2])
					elif int(t * 60.0) % 40 == 8:
						Input.action_release(stop[2])
				else:
					Input.action_press(stop[2])
			await RenderingServer.frame_post_draw
			if int(t * 60.0) % 3 == 0:
				get_viewport().get_texture().get_image().save_png(out_dir.path_join("f_%04d.png" % i))
				i += 1
			t += 1.0 / 60.0
		if stop[2] != &"":
			Input.action_release(stop[2])
	print("recorded ", i)
	get_tree().quit()
