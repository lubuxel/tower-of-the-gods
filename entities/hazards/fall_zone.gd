@tool
class_name FallZone
extends Area2D
## Bottom of a pit. The player loses some HP and returns to the last safe
## ground. Position = top-left; set `size`.

@export var size: Vector2 = Vector2(100, 40):
	set(v):
		size = v
		_rebuild()
## Fraction of max HP lost.
@export var damage_ratio: float = 0.15

var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = size / 2.0
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	var player := body as Player
	if player == null or player.health.is_dead:
		return
	player.invuln_timer = 0.0
	player.dash_invulnerable = false
	var info := DamageInfo.create(player.health.max_value * damage_ratio, self, DamageInfo.Type.TRUE)
	info.can_be_parried = false
	info.can_be_blocked = false
	info.ignores_dodge = true
	player.hurtbox.receive_hit(info)
	player.return_to_safe_ground()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0, 0, 0.2))
