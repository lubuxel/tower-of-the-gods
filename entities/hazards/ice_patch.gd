class_name IcePatch
extends Node2D
## Slippery ice left on the ground (Frost Alpha's dash, its frost roar).
## Melts after `lifetime` s. `chilling`: standing on it also chills.
## Position = centre of the ground strip; `width` wide.

@export var width: float = 80.0
@export var lifetime: float = 6.0
@export var chilling: bool = false
@export var chill: StatusEffectData = preload("res://data/status_effects/chill.tres")

var _age := 0.0
var _chill_timer := 0.0


func _ready() -> void:
	add_to_group(&"ice_patch")


## True when `feet` stands on this patch.
func covers(feet: Vector2) -> bool:
	return absf(feet.x - global_position.x) <= width / 2.0 and absf(feet.y - global_position.y) <= 6.0


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	if chilling:
		var p := get_tree().get_first_node_in_group(&"player") as Player
		if p and p.is_on_floor() and covers(p.global_position):
			_chill_timer -= delta
			if _chill_timer <= 0.0:
				_chill_timer = 1.0
				p.status_effects.apply(chill, self)
	queue_redraw()


func _draw() -> void:
	var a := clampf((lifetime - _age) / 1.0, 0.0, 1.0)
	var c := Color(0.75, 0.92, 1.0, 0.75 * a) if not chilling else Color(0.6, 0.85, 1.0, 0.85 * a)
	draw_rect(Rect2(-width / 2.0, -2, width, 3), c)
	var x := -width / 2.0 + 4.0
	while x < width / 2.0 - 4.0:
		draw_line(Vector2(x, -1), Vector2(x + 5, -1), Color(1, 1, 1, 0.6 * a), 1.0)
		x += 13.0
	if chilling:
		for i in 4:
			var px := fposmod(i * 23.0 + _age * 12.0, width) - width / 2.0
			draw_rect(Rect2(px, -6 - fposmod(_age * 10.0 + i * 5.0, 10.0), 2, 2), Color(0.9, 0.97, 1.0, 0.7 * a))
