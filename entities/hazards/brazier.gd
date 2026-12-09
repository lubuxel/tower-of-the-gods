@tool
class_name Brazier
extends Node2D
## Warm fire on the climb. Within `radius` the player thaws: Chill and Frozen
## melt away, and the rising Frost Mist can't hurt them. Position = its base.
## Dark floors: braziers start cold (`lit` off) and light up when the player
## touches them; they then glow (a light source) and refill Warmth.
## `beacon`: a big one counted by LightBeaconsObjective.

signal lit_changed(brazier: Brazier)

@export var radius: float = 54.0
## Seconds between melting one Chill stack.
@export var thaw_interval: float = 0.5
@export var lit: bool = true:
	set(v):
		lit = v
		queue_redraw()
@export var beacon: bool = false
## Adds a real light (for floors darkened by ColdDarkness).
@export var cast_light: bool = false
## Stands on a painted brazier: draws no bowl, only covers the painted fire
## with frost while it is out.
@export var painted: bool = false

var _t := 0.0
var _thaw := 0.0
var _flash := 0.0
var _light: PointLight2D


func _ready() -> void:
	add_to_group(&"brazier")
	add_to_group(&"light_source")
	if beacon:
		add_to_group(&"beacon")
		scale = Vector2(1.6, 1.6)
	if cast_light and not Engine.is_editor_hint():
		_light = LightSources.make_light((get_light_radius() if lit else 1.0) / scale.x, Color("ffb066"), 1.2)
		_light.position = Vector2(0, -14)
		_light.enabled = lit
		add_child(_light)


func get_light_radius() -> float:
	return radius * (2.4 if beacon else 1.6) if lit else 0.0


func is_warm() -> bool:
	return lit


func light() -> void:
	if lit:
		return
	lit = true
	_flash = 1.0
	if _light:
		_light.enabled = true
		_light.texture_scale = get_light_radius() / scale.x / 128.0
	AudioManager.play_sfx(&"magic", -6.0)
	lit_changed.emit(self)


func extinguish() -> void:
	if not lit:
		return
	lit = false
	if _light:
		_light.enabled = false
	lit_changed.emit(self)


## True when `p` stands in the warmth of any brazier.
static func protects(p: Node2D) -> bool:
	for b in p.get_tree().get_nodes_in_group(&"brazier"):
		var br := b as Brazier
		if br and br.lit and br.is_inside_tree() and br.global_position.distance_to(p.global_position) <= br.radius:
			return true
	return false


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p and not lit and global_position.distance_to(p.global_position + Vector2(0, -10)) <= 24.0:
		light()
	if p and lit and global_position.distance_to(p.global_position) <= radius:
		p.status_effects.remove(&"frozen")
		_thaw -= delta
		if _thaw <= 0.0 and p.status_effects.has_effect(&"chill"):
			_thaw = thaw_interval
			p.status_effects.remove(&"chill")


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta * 1.5, 0.0)
	queue_redraw()


func _draw() -> void:
	if painted:
		if not lit:  # frost over the painted flames
			draw_circle(Vector2(0, -16), 15.0, Color(0.06, 0.1, 0.2, 0.92))
			draw_circle(Vector2(0, -12), 12.0, Color(0.55, 0.75, 0.95, 0.55))
			for i in 5:
				draw_line(Vector2(-10 + i * 5, -4), Vector2(-8 + i * 5, -22 + (i % 2) * 5), Color(0.85, 0.95, 1.0, 0.8), 1.0)
		elif _flash > 0.0:
			draw_circle(Vector2(0, -12), 30.0 * (1.0 - _flash) + 8.0, Color(1.0, 0.85, 0.5, _flash * 0.6))
		return
	if not lit:
		_draw_cold()
		return
	if _flash > 0.0:
		draw_circle(Vector2(0, -12), 30.0 * (1.0 - _flash) + 8.0, Color(1.0, 0.85, 0.5, _flash * 0.6))
	# warm glow
	for i in 5:
		draw_circle(Vector2(0, -10), radius * (0.35 + i * 0.16), Color(1.0, 0.6, 0.25, 0.035))
	# iron bowl on a stand
	draw_rect(Rect2(-2, -8, 4, 8), Color("3a2c2a"))
	draw_rect(Rect2(-8, -1, 16, 2), Color("3a2c2a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -12), Vector2(10, -12), Vector2(6, -7), Vector2(-6, -7)]), Color("5a4038"))
	# flames
	var flick := 0.85 + 0.15 * sin(_t * 11.0) + 0.08 * sin(_t * 23.0)
	for i in 3:
		var x := (i - 1) * 5.0
		var h := (12.0 + 4.0 * sin(_t * 9.0 + i * 2.1)) * flick
		draw_colored_polygon(PackedVector2Array([Vector2(x - 4, -12), Vector2(x + 4, -12), Vector2(x + sin(_t * 7.0 + i) * 1.5, -12 - h)]), Color("ff9f40"))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2, -12), Vector2(x + 2, -12), Vector2(x, -12 - h * 0.55)]), Color("ffe08a"))


func _draw_cold() -> void:
	draw_rect(Rect2(-2, -8, 4, 8), Color("3a2c2a"))
	draw_rect(Rect2(-8, -1, 16, 2), Color("3a2c2a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -12), Vector2(10, -12), Vector2(6, -7), Vector2(-6, -7)]), Color("4a4048"))
	draw_rect(Rect2(-9, -14, 18, 2), Color("dff0ff"))  # frost on the cold ashes
	# a faint ember hint so it can be found in the dark
	var a := 0.35 + 0.25 * sin(_t * 3.0)
	draw_rect(Rect2(-1, -13, 2, 1), Color(1.0, 0.5, 0.2, a))
