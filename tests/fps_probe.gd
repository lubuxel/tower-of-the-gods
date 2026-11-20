extends Node
## Dev tool: frame-time probe. Opens a scene, lets it run, prints FPS and
## where the time goes. Run (windowed):
## flatpak run org.godotengine.Godot --path . res://tests/fps_probe.tscn -- <scene> [seconds] [player_x]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0] if args.size() > 0 else "res://floors/floor_001/floor_001.tscn"
	var seconds: float = float(args[1]) if args.size() > 1 else 6.0
	if scene_path.contains("floor"):
		GameState.scene_changes_enabled = false
		GameState.character = Admin.make_test_character(int(RegEx.create_from_string("floor_(\\d+)").search(scene_path).get_string(1)))
		SaveManager.save_dir = "user://probe_saves/"
	if "--cap60" in args:
		Engine.max_fps = 60
	if "--novsync" in args:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	var scene: Node = load(scene_path).instantiate()
	add_child(scene)
	await get_tree().process_frame
	if args.size() > 2 and args[2].is_valid_float():
		var p := get_tree().get_first_node_in_group(&"player") as Node2D
		if p:
			p.global_position.x = float(args[2])
	var t := 0.0
	var frames := 0
	var worst := 0.0
	var proc := 0.0
	var phys := 0.0
	await get_tree().create_timer(1.0).timeout  # warm-up
	while t < seconds:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		frames += 1
		worst = maxf(worst, dt)
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	print("PROBE fps=%.1f avg_ms=%.2f worst_ms=%.1f process_ms=%.2f physics_ms=%.2f draw_calls=%d objects=%d nodes=%d" % [
		frames / t, t / frames * 1000.0, worst * 1000.0, proc / frames * 1000.0, phys / frames * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	get_tree().quit()
