extends Control
## Small animations on top of the menu art: twinkling stars and the pulsing
## crystal on top of the tower (positions in 640x360 menu pixels).

const CRYSTAL := Vector2(526, 14)
var _t := 0.0
var _stars: Array[Vector3] = []  # x, y, phase


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 26:
		_stars.append(Vector3(rng.randi_range(0, 319) * 2, rng.randi_range(0, 60) * 2, rng.randf() * TAU))


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	for s in _stars:
		var a := 0.5 + 0.5 * sin(_t * 1.6 + s.z)
		if a > 0.55:
			draw_rect(Rect2(s.x, s.y, 2, 2), Color(1, 0.97, 1, (a - 0.55) * 2.0))
	var p := 0.5 + 0.5 * sin(_t * 2.2)
	# soft glow: many faint rings
	for i in 10:
		var r := 4.0 + i * (3.0 + p)
		draw_circle(CRYSTAL, r, Color(0.8, 0.62, 1.0, (0.035 + 0.02 * p) * (1.0 - i / 10.0)))
	draw_rect(Rect2(CRYSTAL.x - 1, 0, 2, CRYSTAL.y - 6), Color(0.95, 0.88, 1.0, 0.35 + 0.3 * p))
