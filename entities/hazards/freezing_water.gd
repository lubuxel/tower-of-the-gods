@tool
class_name FreezingWater
extends FallZone
## Ice-cold lake water. Position = top-left (the water line); set `size`.
## The player who falls in loses HP, gets `chill_stacks` Chill and goes
## back to the last safe ground. Enemies that fall in drown.

@export var chill_stacks: int = 2
## Painted background shows the water: draw nothing.
@export var invisible: bool = false
@export var chill: StatusEffectData = preload("res://data/status_effects/chill.tres")

var _t := 0.0


func _ready() -> void:
	super._ready()
	collision_mask = 2 | 4
	damage_ratio = 0.12


func _on_body_entered(body: Node) -> void:
	var e := body as Enemy
	if e:
		if not e.health.is_dead:
			e.health.take_damage(DamageInfo.create(e.health.value + 1.0, self, DamageInfo.Type.TRUE))
		return
	var p := body as Player
	if p and not p.health.is_dead:
		for i in chill_stacks:
			p.status_effects.apply(chill, self)
		AudioManager.play_sfx(&"hit", -6.0)
	super._on_body_entered(body)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if invisible:
		return
	draw_rect(Rect2(Vector2(0, 2), size + Vector2(0, 40)), Color(0.12, 0.28, 0.45, 0.92))
	var x := 0.0
	while x < size.x:
		var y := sin(x * 0.05 + _t * 2.0) * 1.5
		draw_rect(Rect2(x, y, 10, 2), Color(0.6, 0.82, 0.95, 0.9))
		if int(x) % 70 == 0:
			draw_rect(Rect2(x + 3, 8 + sin(_t + x) * 2.0, 6, 1), Color(0.7, 0.9, 1.0, 0.35))
		x += 12.0
