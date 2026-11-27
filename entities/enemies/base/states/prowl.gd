extends EnemyState
## Pack hunters (wolves): circle the player at `orbit` px, switching sides
## every few seconds instead of running straight in, never off a ledge, and
## strike when an attack fits.

const THINK_TIME := 0.2
@export var orbit: float = 80.0
@export var switch_min: float = 1.2
@export var switch_max: float = 2.4

var _think := 0.0
var _side := 1.0
var _switch := 0.0


func enter(_msg: Dictionary = {}) -> void:
	_think = randf_range(0.2, 0.5)
	_switch = randf_range(switch_min, switch_max)
	var t := enemy.get_target()
	if t:
		_side = signf(enemy.global_position.x - t.global_position.x)
		if _side == 0.0:
			_side = 1.0


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	var t := enemy.get_target()
	if t == null:
		enemy.brake(delta)
		enemy.move_and_slide()
		transition_to(&"idle")
		return
	enemy.face_target()
	_think -= delta
	if _think <= 0.0:
		_think = THINK_TIME
		var a := enemy.choose_attack()
		if a:
			transition_to(&"attack", {"attack": a})
			return
	_switch -= delta
	if _switch <= 0.0:
		_switch = randf_range(switch_min, switch_max)
		_side = -_side
	var spot := t.global_position.x + _side * orbit
	var dx := spot - enemy.global_position.x
	var dir := signf(dx) if absf(dx) > 8.0 else 0.0
	if dir != 0.0 and enemy.is_on_floor() and _ledge_ahead(dir):
		dir = 0.0
		_side = -_side
	enemy.velocity.x = move_toward(enemy.velocity.x, dir * enemy.get_move_speed(), 900.0 * delta)
	enemy.move_and_slide()


func _ledge_ahead(dir: float) -> bool:
	var probe := enemy.global_transform.translated(Vector2(dir * 16.0, 0.0))
	return not enemy.test_move(probe, Vector2(0, 18))
