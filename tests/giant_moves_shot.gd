extends Node
## Dev tool: records each Frost Giant move on its own (god mode), for checking
## the art: <out_dir>/<move>_<nn>.png every 4th frame.
## flatpak run org.godotengine.Godot --path . --resolution 1280x720 res://tests/giant_moves_shot.tscn -- <out_dir>

const MOVES := [[&"club", 1, 2.2], [&"slam", 1, 3.6], [&"stomp", 1, 2.0], [&"kneel", 1, 3.0],
	[&"breath", 1, 3.0], [&"boulder", 2, 2.6], [&"ultimate", 3, 6.0], [&"death", 3, 4.6]]


func _ready() -> void:
	var out_dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Engine.max_fps = 60
	GameState.scene_changes_enabled = false
	SaveManager.save_dir = "user://probe_saves/"
	Admin.difficulty_id = &"hard"
	GameState.character = Admin.make_test_character(10)
	var f: BaseFloor = load(DataRegistry.floor_data(10).scene_path).instantiate()
	add_child(f)
	await get_tree().process_frame
	Admin.god_mode = true
	f.start_challenge()
	var giant: FrostGiant = f.get_node("Enemies/FrostGiant")
	var brain = giant.get_node("StateMachine/Chase")
	for m in MOVES:
		var mv: StringName = m[0]
		var ph: int = m[1]
		if giant.phase < ph:
			var keep: float = [1.0, 0.6, 0.12][ph - 1]
			giant.health.take_damage(DamageInfo.create(giant.health.value - giant.health.max_value * keep, null, DamageInfo.Type.TRUE))
			for i in 90:
				await get_tree().physics_frame
		f.player.global_position = [Vector2(560, 318), Vector2(300, 318), Vector2(320, 318)][ph - 1]
		f.player.reset_physics_interpolation()
		brain._cancel()
		match mv:
			&"kneel":
				giant.kneel()
			&"death":
				giant.health.take_damage(DamageInfo.create(giant.health.value + 10.0, null, DamageInfo.Type.TRUE))
			_:
				brain.start(mv, f.player)
		var t := 0.0
		var i := 0
		while t < m[2]:
			await RenderingServer.frame_post_draw
			if int(t * 60.0) % 4 == 0:
				get_viewport().get_texture().get_image().save_png(out_dir.path_join("%s_%02d.png" % [mv, i]))
				i += 1
			t += 1.0 / 60.0
	get_tree().quit()
