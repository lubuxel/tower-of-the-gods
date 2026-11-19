class_name EnemyVisual
extends Node2D
## Base placeholder drawing for enemies: override draw_body(). Adds the
## shared telegraph (! yellow = parryable, red = not, green + = heal), active hitbox flash,
## stun stars, rage tint and a small HP bar (not for bosses).

const WARN := Color("ffd36b")
const DANGER := Color("ff4a4a")
const STUN := Color("b38cff")
const HEAL := Color("7ad86a")

@onready var enemy: Enemy = owner
var _dead_time := 0.0


func _process(delta: float) -> void:
	if enemy.health.is_dead:
		_dead_time += delta
		modulate.a = clampf(1.0 - _dead_time / 1.2, 0.0, 1.0)
	queue_redraw()


func draw_body(_f: float) -> void:
	pass


func _draw() -> void:
	var f := float(enemy.facing)
	draw_body(f)
	var h := enemy.get_height()
	var font := ThemeDB.fallback_font
	var a := enemy.current_attack
	match enemy.attack_phase:
		Enemy.AttackPhase.WINDUP:
			if a and a.heal_allies > 0.0:  # support cast: hit it to interrupt
				draw_string(font, Vector2(-4, -h - 6), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, HEAL)
			else:
				var c := WARN if a and a.can_be_parried else DANGER
				draw_string(font, Vector2(-3, -h - 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)
		Enemy.AttackPhase.ACTIVE:
			if a and a.hitbox_size != Vector2.ZERO:
				var shape := enemy.hit_shape.shape as RectangleShape2D
				var center := enemy.hit_shape.position * Vector2(f, 1)
				draw_rect(Rect2(center - shape.size / 2.0, shape.size), Color(WARN if a.can_be_parried else DANGER, 0.35))
	if enemy.status_effects.is_stunned() and not enemy.health.is_dead:
		draw_string(font, Vector2(-8, -h - 6), "***", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, STUN)
	if not enemy.is_boss and not enemy.health.is_dead and enemy.health.get_ratio() < 1.0:
		draw_rect(Rect2(-12, -h - 4, 24, 3), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-12, -h - 4, 24 * enemy.health.get_ratio(), 3), Color("e04848"))
