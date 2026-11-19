extends Node
## Repro (windowed): create a character through the real UI with REAL key
## events typed into the name field (sent by tools/xkeys.py over XTest),
## start the run, then hold a real "D" key and check the player moves.
## Run: godot --path . res://tests/repro_new_run.tscn  &  python3 tools/xkeys.py

const DIR := "res://build/repro/"


func _ready() -> void:
	SaveManager.save_dir = "user://repro_saves/"
	SaveManager.delete_slot(0)
	var holder := Node.new()
	get_tree().root.add_child.call_deferred(holder)
	await get_tree().process_frame
	get_tree().current_scene = holder
	GameState.create_in_slot(0)
	await _frames(20)
	var cc := get_tree().current_scene
	var skip_name := OS.get_cmdline_user_args().has("nofocus")
	if not skip_name:
		cc._name_edit.grab_focus()
		cc._name_edit.telex = true
		if OS.get_cmdline_user_args().has("imeoff"):
			await _frames(2)
			DisplayServer.window_set_ime_active(false)
	await _frames(10)
	print("ime focus on name field; requesting typing")
	await _handshake("type")
	print("name field text: '", cc._name_edit.text, "'")
	cc._on_next()  # identity -> primary
	await _frames(2)
	cc._on_next()  # primary -> roll
	await _frames(2)
	var roll: Button = null
	for b in cc._content.find_children("*", "Button", true, false):
		roll = b
	roll.pressed.emit()
	await _frames(120)
	cc._on_next()  # roll -> weapon
	await _frames(2)
	cc._select_weapon(DataRegistry.weapon(&"longsword"))
	cc._next.pressed.emit()  # start
	await _frames(30)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	print("in game: ", get_tree().current_scene.scene_file_path)
	var args := OS.get_cmdline_user_args()
	if args.has("toggle"):
		DisplayServer.window_set_ime_active(true)
		await _frames(3)
		DisplayServer.window_set_ime_active(false)
		await _frames(3)
	if args.has("refocus"):
		# focus loss/gain of the window resets the X input context
		DisplayServer.window_move_to_foreground()
		await _frames(3)
	var x0 := p.global_position.x
	await _handshake("move")
	print("RESULT moved=", p.global_position.x - x0, " name=", GameState.character.name)
	SaveManager.delete_slot(0)
	get_tree().quit()


func _handshake(step: String) -> void:
	FileAccess.open(DIR + step, FileAccess.WRITE).store_string("go")
	while not FileAccess.file_exists(DIR + step + "_done"):
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
