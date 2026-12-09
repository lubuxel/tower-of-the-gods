class_name BaseFloor
extends Node2D
## Parent of every floor scene. Handles the floor loop:
##   campfire -> cross the start line (gate closes) -> objectives ->
##   rating -> reward (buff >= 60%, else +1 stat point) -> next floor.
## Death: CharacterData.apply_death() and reload.
## Floor scenes inherit base_floor.tscn and only add terrain, enemies,
## objectives (under "Objectives") and set room_size.

const MAIN_MENU := "res://ui/main_menu/main_menu.tscn"

enum Phase { CAMPFIRE, CHALLENGE, RESULTS, DEAD }

@export var room_size: Vector2 = Vector2(1600, 360)
## Climbing floors: the room goes up to this y (negative). The camera scrolls
## up and progress is measured by height instead of distance.
@export var room_top: float = 0.0
## Seconds between the last objective done and the results screen (a boss
## floor waits for the death animation).
@export var results_delay: float = 0.6

var phase: Phase = Phase.CAMPFIRE
var floor_data: FloorData

@onready var player: Player = $Player
@onready var spawn: Marker2D = $PlayerSpawn
@onready var campfire: Campfire = $Campfire
@onready var start_line: Area2D = $StartLine
@onready var gate: CollisionShape2D = $Gate/Shape
@onready var gate_visual: CanvasItem = $Gate
@onready var objectives_root: Node = $Objectives
@onready var tracker: RatingTracker = $RatingTracker
@onready var ui: FloorUI = $FloorUI


func _ready() -> void:
	add_to_group(&"floor")
	var c := GameState.character
	floor_data = DataRegistry.floor_data(c.current_floor if c else 1)
	if c and floor_data and floor_data.is_save_point:
		c.reach_save_point(floor_data.floor_number)

	var cam: Camera2D = player.get_node("Camera2D")
	cam.limit_left = 0
	cam.limit_top = int(room_top)
	cam.limit_right = int(room_size.x)
	cam.limit_bottom = int(room_size.y)
	player.global_position = spawn.global_position
	player.reset_physics_interpolation()  # no slide from (0, 0) to the spawn
	cam.reset_smoothing()

	_apply_difficulty()
	_set_gate(false)
	start_line.body_entered.connect(_on_start_line)
	campfire.interacted.connect(func(_p: Node) -> void: open_campfire())
	EventBus.player_died.connect(_on_player_died)
	for o in get_objectives():
		o.completed.connect(func(_o: FloorObjective) -> void: _check_objectives())
	for chest in find_children("*", "Chest", true, false):
		(chest as Chest).opened.connect(ui.show_loot)
	player.notice.connect(ui.toast)

	if c:
		GameState.save()
	ui.banner(get_floor_title(), tr(floor_data.description_key) if floor_data else "")
	AudioManager.play_music(&"campfire")


func get_floor_number() -> int:
	return floor_data.floor_number if floor_data else 0


func get_floor_title() -> String:
	if floor_data == null:
		return tr("FLOOR_PRACTICE")
	return tr("FLOOR_N") % floor_data.floor_number + " — " + tr(floor_data.display_name_key)


func get_objectives() -> Array[FloorObjective]:
	var list: Array[FloorObjective] = []
	for n in objectives_root.get_children():
		if n is FloorObjective:
			list.append(n)
	return list


## HUD text: objectives during the challenge, a hint at the campfire.
func get_objective_text() -> String:
	if phase == Phase.CAMPFIRE:
		return tr("OBJ_GO_RIGHT")
	var lines := PackedStringArray()
	for o in get_objectives():
		lines.append(o.get_text())
	return "\n".join(lines)


func get_elapsed() -> float:
	return tracker.elapsed


## 0 at the start line .. 1 at the right end of the room (or the top of a climb).
func get_progress() -> float:
	if room_top < 0.0:
		return clampf((spawn.global_position.y - player.global_position.y) / maxf(spawn.global_position.y - room_top, 1.0), 0.0, 1.0)
	return clampf((player.global_position.x - start_line.global_position.x) / maxf(room_size.x - start_line.global_position.x, 1.0), 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and phase != Phase.DEAD and not ui.is_busy():
		get_viewport().set_input_as_handled()
		ui.open_pause_menu()


# --- Campfire ------------------------------------------------------------------

func open_campfire() -> void:
	if phase != Phase.CAMPFIRE:
		return
	await ui.open_campfire(player)


# --- Challenge -----------------------------------------------------------------

func _on_start_line(body: Node) -> void:
	if body is Player and phase == Phase.CAMPFIRE:
		start_challenge()


func start_challenge() -> void:
	phase = Phase.CHALLENGE
	_set_gate(true)
	tracker.start(player)
	for o in get_objectives():
		o.activate(self)
	EventBus.floor_started.emit(get_floor_number())
	_check_objectives()


func _set_gate(closed: bool) -> void:
	gate.set_deferred("disabled", not closed)
	gate_visual.visible = closed


func _check_objectives() -> void:
	if phase != Phase.CHALLENGE:
		return
	for o in get_objectives():
		if not o.is_complete:
			return
	_finish()


func _finish() -> void:
	phase = Phase.RESULTS
	tracker.stop()
	var rules := floor_data.get_rules() if floor_data else RatingRules.new()
	var result := tracker.compute(rules, player.health.max_value)
	var c0 := GameState.character
	if c0 and floor_data:
		result["gold"] = roundi(floor_data.gold_reward * (0.5 + result.total) * player.stats.get_stat(Stat.GOLD_MULT, 1.0))
		c0.gold += result.gold
		var lv0 := c0.level
		var gained := c0.add_exp(roundi(floor_data.exp_reward * (0.5 + result.total)))
		result["exp"] = roundi(floor_data.exp_reward * (0.5 + result.total) * (c0.get_difficulty().exp_mult if c0.get_difficulty() else 1.0))
		result["level"] = c0.level
		result["levels_gained"] = c0.level - lv0
		if gained > 0:
			EventBus.level_up.emit(c0.level)
	EventBus.floor_completed.emit(get_floor_number(), result.total)
	await get_tree().create_timer(results_delay).timeout
	await ui.show_results(result)

	var c := GameState.character
	if c == null:
		get_tree().change_scene_to_file(MAIN_MENU)
		return
	if result.passed:
		var offers := BuffOffer.roll(c, floor_data.buff_pool if floor_data else [])
		if offers.is_empty():
			c.unspent_points += 1
		else:
			var chosen: BuffData = await ui.choose_buff(offers, c)
			c.add_buff(chosen)
			EventBus.buff_chosen.emit(chosen)
	else:
		c.unspent_points += 1
		EventBus.stat_point_gained.emit(1)
	c.advance_floor()
	GameState.save()
	GameState.enter_current_floor()


# --- Death ---------------------------------------------------------------------

func _on_player_died() -> void:
	if phase == Phase.DEAD:
		return
	phase = Phase.DEAD
	tracker.stop()
	var c := GameState.character
	await get_tree().create_timer(1.0).timeout
	if c == null:
		await ui.show_death("")
		get_tree().reload_current_scene()
		return
	var sp := c.get_latest_save_point()
	await ui.show_death(tr("DEATH_TO_SAVE_POINT") % sp if sp > 0 else tr("DEATH_TO_START"))
	c.apply_death()
	GameState.save()
	GameState.enter_current_floor()


# --- Difficulty ----------------------------------------------------------------

func _apply_difficulty() -> void:
	var d := GameState.difficulty
	_prune_by_difficulty(d.order if d else 1)
	if d == null:
		return
	# Enemies, traps, spawners, platforms... anything with apply_difficulty().
	var nodes := get_tree().get_nodes_in_group(&"enemy") + get_tree().get_nodes_in_group(&"scales_with_difficulty")
	var done := {}
	for e in nodes:
		if not done.has(e) and is_ancestor_of(e) and e.has_method(&"apply_difficulty"):
			done[e] = true
			e.apply_difficulty(d)


## Nodes with metadata min_difficulty / max_difficulty (0 Easy .. 3 Hell)
## only exist on those difficulties (extra enemies, fewer braziers...).
func _prune_by_difficulty(order: int) -> void:
	for n in find_children("*", "", true, false):
		var lo := int(n.get_meta(&"min_difficulty", 0))
		var hi := int(n.get_meta(&"max_difficulty", 3))
		if order < lo or order > hi:
			n.get_parent().remove_child(n)
			n.queue_free()
