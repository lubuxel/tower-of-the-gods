extends Node
## Dev tool: records each Frost Giant move on its own (god mode), for checking
## the art: <out_dir>/<move>_<nn>.png every 4th frame.
## flatpak run org.godotengine.Godot --path . --resolution 1280x720 res://tests/giant_moves_shot.tscn -- <out_dir> [move,move,...]
## With a move list, only those are recorded ("rise" always runs: it ends bar 1).

## [move, phase, seconds]: phase 1 on the throne, "rise" empties bar 1,
## 2 on the floor, 3 the night.
const MOVES := [[&"idle", 1, 1.5], [&"slam", 1, 3.6], [&"breath", 1, 3.0], [&"wave", 1, 2.0],
	[&"boulder", 1, 2.6], [&"kneel", 1, 4.6], [&"rise", 1, 3.8], [&"walk", 2, 2.0], [&"club", 2, 2.2],
	[&"stomp", 2, 2.0], [&"charge", 2, 2.6], [&"kneel", 2, 3.0], [&"ultimate", 3, 6.0], [&"death", 3, 4.6]]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var only: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray()
	Engine.max_physics_steps_per_frame = 1  # slow PNG saves must not skip game time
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
		if not only.is_empty() and not only.has(String(mv)) and mv != &"rise":
			continue
		if giant.phase < ph:
			if giant.phase == 1:
				giant.health.take_damage(DamageInfo.create(giant.health.value + 10.0, null, DamageInfo.Type.TRUE))
				for i in int(FrostGiant.RISE_END * 60.0) + 10:
					await get_tree().physics_frame
			if ph == 3:
				giant.health.take_damage(DamageInfo.create(giant.health.value - giant.health.max_value * 0.12, null, DamageInfo.Type.TRUE))
				for i in 90:
					await get_tree().physics_frame
		f.player.global_position = [Vector2(470, 318), Vector2(300, 318), Vector2(320, 318)][ph - 1]
		f.player.reset_physics_interpolation()
		brain._cancel()
		brain._gap = 99.0
		match mv:
			&"idle", &"walk":
				pass
			&"rise":
				giant.health.take_damage(DamageInfo.create(giant.health.value + 10.0, null, DamageInfo.Type.TRUE))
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
