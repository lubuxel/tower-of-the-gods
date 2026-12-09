class_name EnemySpawner
extends Node2D
## Keeps enemies coming in an area while the player is inside it: one every
## `interval` s, at most `max_alive` (per difficulty, Easy .. Hell) at once.
## Stops for good once every node in `stop_group` is "lit" (beacons) or
## when `stop_when` objective completes. Position = top-left of `area`.

@export var scene: PackedScene
@export var area: Vector2 = Vector2(600, 300)
@export var interval: float = 6.0
@export var max_alive: Array[int] = [1, 2, 3, 4]
@export var first_delay: float = 2.0
@export var stop_group: StringName = &"beacon"
## Only spawns while no node of this group is lit (wraiths come when the
## Sacred Flame is out). Empty = always.
@export var only_dark_group: StringName = &""

var _timer := 0.0
var _alive: Array[Node] = []
var _cap := 2
var _difficulty: DifficultyData


func _ready() -> void:
	add_to_group(&"scales_with_difficulty")
	_timer = first_delay


func apply_difficulty(d: DifficultyData) -> void:
	_difficulty = d
	_cap = max_alive[clampi(d.order, 0, max_alive.size() - 1)]


func _dark_ok() -> bool:
	if only_dark_group == &"":
		return true
	for n in get_tree().get_nodes_in_group(only_dark_group):
		if n.has_method(&"is_lit") and n.is_lit():
			return false
	return true


func _done() -> bool:
	if only_dark_group != &"":
		return false
	var group := get_tree().get_nodes_in_group(stop_group)
	if group.is_empty():
		return false
	for b in group:
		if "lit" in b and not b.lit:
			return false
	return true


func _physics_process(delta: float) -> void:
	var f := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	if f and f.phase != BaseFloor.Phase.CHALLENGE:
		return
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p == null or not Rect2(global_position, area).has_point(p.global_position) or _done() or not _dark_ok():
		return
	_alive = _alive.filter(func(e: Node) -> bool: return is_instance_valid(e) and not e.health.is_dead)
	_timer -= delta
	if _timer > 0.0 or _alive.size() >= _cap:
		return
	_timer = interval
	var e := scene.instantiate() as Enemy
	# appear away from the player, inside the area
	var x := randf_range(0.1, 0.9) * area.x
	if absf(global_position.x + x - p.global_position.x) < 120.0:
		x = fposmod(x + area.x * 0.5, area.x)
	e.position = get_parent().to_local(global_position + Vector2(x, randf_range(0.2, 0.5) * area.y)) if get_parent() is Node2D else global_position + Vector2(x, area.y * 0.3)
	var enemies := f.get_node_or_null("Enemies") if f else null
	(enemies if enemies else get_parent()).add_child(e)
	e.global_position = global_position + Vector2(x, randf_range(0.2, 0.5) * area.y)
	if _difficulty:
		e.apply_difficulty(_difficulty)
	e.always_aggro = true
	_alive.append(e)
