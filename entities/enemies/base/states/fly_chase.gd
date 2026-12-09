extends EnemyState
## Flyers: hover beside and above the player (bobbing), keep to their side,
## and start an attack when one fits the distance.

const THINK_TIME := 0.2
@export var hover_dx: float = 60.0
@export var hover_dy: float = 64.0
@export var accel: float = 520.0

var _think := 0.0
var _side := 1.0
var _t := 0.0


func enter(_msg: Dictionary = {}) -> void:
	_think = randf_range(0.2, 0.6)  # a breath after each attack
	_t = randf() * TAU
	var t := enemy.get_target()
	if t:
		_side = signf(enemy.global_position.x - t.global_position.x)
		if _side == 0.0:
			_side = 1.0


func physics_update(delta: float) -> void:
	_t += delta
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
	var spot := enemy.aim_point() + Vector2(0, 11) + Vector2(_side * hover_dx, -hover_dy + sin(_t * 3.0) * 8.0)
	var to := spot - enemy.global_position
	var want := to.normalized() * minf(enemy.get_move_speed(), to.length() * 3.0)
	enemy.velocity = enemy.velocity.move_toward(want, accel * delta)
	enemy.move_and_slide()
