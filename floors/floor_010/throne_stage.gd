class_name ThroneStage
extends Node2D
## The Frozen Throne's stage. Paints the background of the current phase
## (the artist's three paintings, scaled so the painted floor is the game's
## ground) and swaps the ground / platforms / water that match each painting:
## children "Phase1", "Phase2", "Phase3" hold them; only the current one is in
## the tree. Phase 2: the floor breaks into a lake. Phase 3: night - dark,
## blizzard, braziers.

const BG := ["res://art/boss/frost_giant/bg_great_hall.png", "res://art/boss/frost_giant/bg_broken_lake.png",
	"res://art/boss/frost_giant/bg_dark_night.png"]
## Painting -> world: x = X0 + src_x * S, y = Y0[phase] + src_y * S.
## One painting = one screen: during the fight the camera is locked on it.
const X0 := 240.0
const S := 0.4
const Y0 := [60.0, 64.0, 12.0]
## Camera top per phase (the painting fills the 360 px tall view).
const VIEW_TOP := [60, 64, 12]
## Where the giant stands in each phase.
const GIANT_AT := [Vector2(800, 320), Vector2(806, 316), Vector2(800, 320)]

var phase := 1
var _sets: Array[Node2D] = []
var _fade := 0.0
var _prev := 0


func _ready() -> void:
	add_to_group(&"throne_stage")
	z_index = -20
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for n in ["Phase1", "Phase2", "Phase3"]:
		_sets.append(get_node(n) as Node2D)
	for i in range(1, 3):
		remove_child(_sets[i])


func _physics_process(_delta: float) -> void:
	# lock the camera on the painting once the fight starts
	var f := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	if f == null:
		return
	var cam: Camera2D = f.player.get_node("Camera2D")
	if f.phase == BaseFloor.Phase.CHALLENGE:
		cam.limit_left = int(X0)
	cam.limit_top = VIEW_TOP[phase - 1]
	cam.limit_bottom = VIEW_TOP[phase - 1] + 360


func _exit_tree() -> void:
	for s in _sets:
		if s and not s.is_inside_tree():
			s.free()


func set_phase(p: int) -> void:
	if p == phase or p < 1 or p > 3:
		return
	_prev = phase
	phase = p
	_fade = 1.0
	var f := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	var player := f.player if f else null
	if p == 2:
		# the floor bursts into a lake
		for i in 6:
			var x := 300.0 + i * 110.0
			FxSprite.play(get_parent(), "res://art/boss/frost_giant/x_floor.png", 14, Vector2(x, 330), 0.62, 18.0, false, Vector2(0.5, 0.856))
		AudioManager.play_sfx(&"slam", 4.0)
	_swap.call_deferred(p, player)


func _swap(p: int, player: Player) -> void:
	for i in 3:
		var want := i == p - 1
		if want and not _sets[i].is_inside_tree():
			add_child(_sets[i])
			_prepare(_sets[i])
		elif not want and _sets[i].is_inside_tree():
			remove_child(_sets[i])
	var giant := get_tree().get_first_node_in_group(&"boss") as Node2D
	if giant:
		giant.global_position = GIANT_AT[p - 1]
		giant.reset_physics_interpolation()
	if player:
		if p == 2:  # onto the shore, so falling in never loops
			player.global_position = Vector2(300, 318)
			player.velocity = Vector2.ZERO
			player.last_safe_position = Vector2(300, 318)
			for w in get_tree().get_nodes_in_group(&"enemy"):
				if w != get_tree().get_first_node_in_group(&"boss") and w is Enemy:
					w.global_position = Vector2(560, 300)
			player.reset_physics_interpolation()
		player.shake(6.0, 0.5)
	var dark := get_tree().get_first_node_in_group(&"cold_darkness") as ColdDarkness
	if dark:
		dark.active = p == 3
	for b in get_tree().get_nodes_in_group(&"arena_blizzard"):
		if p == 3:
			b.start_now()
		else:
			b.enabled = false


## A set joining late: difficulty pruning + scaling like the floor did at start.
func _prepare(set_node: Node2D) -> void:
	var d := GameState.difficulty
	var f := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	if f:
		f._prune_by_difficulty(d.order if d else 1)
	if d == null:
		return
	for n in set_node.find_children("*", "", true, false):
		if n.is_queued_for_deletion() or not n.is_inside_tree():
			continue
		if n.has_method(&"apply_difficulty") and n.is_in_group(&"scales_with_difficulty"):
			n.apply_difficulty(d)


## Where the giant's wolves land in phase 2 (the big floe, the shore).
func wolf_spots() -> Array:
	return [Vector2(560, 312), Vector2(300, 316)]


func _process(delta: float) -> void:
	if _fade > 0.0:
		_fade = maxf(_fade - delta * 0.8, 0.0)
		queue_redraw()


func _draw() -> void:
	# the hall goes on behind the campfire (mirrored)
	var hall := SpriteAnimator.load_texture(BG[0])
	if hall:
		var size := Vector2(hall.get_width(), hall.get_height()) * S
		# mirrored about x = X0 (a negative-width rect draws nothing)
		draw_set_transform(Vector2(2.0 * X0, 0.0), 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect(hall, Rect2(Vector2(X0, Y0[0]), size), false, Color(0.7, 0.7, 0.8))
		draw_set_transform(Vector2.ZERO)
	_paint(phase, 1.0)
	if _fade > 0.0:
		_paint(_prev, _fade)


func _paint(p: int, alpha: float) -> void:
	var tex := SpriteAnimator.load_texture(BG[p - 1])
	if tex == null:
		return
	var size := Vector2(tex.get_width(), tex.get_height()) * S
	draw_texture_rect(tex, Rect2(Vector2(X0, Y0[p - 1]), size), false, Color(1, 1, 1, alpha))
