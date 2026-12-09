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
## Dead enemies fade out over 1.2 s, starting this long after death (a boss
## with a death animation waits for it to play).
var death_fade_after := 0.0
## Artist sprites (res://art/sprites/<stats id>/), null = placeholder shapes.
var sprite: SpriteAnimator
var _phase_seen := -1
## Smooth 60 FPS breathing / bob / squash / afterimages on top of the frames.
var juice: SpriteJuice
var _last_state: StringName = &""


func _ready() -> void:
	if enemy.stats:
		sprite = SpriteAnimator.create(String(enemy.stats.id))
		if sprite:
			add_child(sprite)
			juice = SpriteJuice.new(sprite)
			juice.ghost_color = Color(1.0, 0.6, 0.6, 0.45)
			juice.strength = 0.6 if enemy.stats.max_hp >= 300.0 else 1.0  # bosses move heavier


func _process(delta: float) -> void:
	if enemy.health.is_dead:
		_dead_time += delta
		modulate.a = clampf(1.0 - (_dead_time - death_fade_after) / 1.2, 0.0, 1.0)
	if sprite:
		_update_sprite()
		_update_juice(delta)
	queue_redraw()


func _update_juice(delta: float) -> void:
	if enemy.health.is_dead:
		return
	var state := enemy.state_machine.get_current_name()
	if state == &"hurt" and _last_state != &"hurt":
		juice.shake(0.15)
		juice.punch(Vector2(0.08, -0.06))
	_last_state = state
	var mood := state
	if state == &"attack":
		mood = &"other"
	var ghosts := state == &"attack" and absf(enemy.velocity.x) > 180.0  # charges, lunges
	juice.update(delta, mood, enemy.velocity, enemy.facing, ghosts, enemy.get_parent())


## Animation names (first existing one is used), see docs/ART_GUIDE.md.
func animation_candidates() -> Array:
	var state := enemy.state_machine.get_current_name()
	var a := enemy.current_attack
	match state:
		&"attack":
			var id := String(a.id) if a else "attack"
			# Partial art sets fall back to idle instead of placeholder shapes.
			match enemy.attack_phase:
				Enemy.AttackPhase.WINDUP:
					return [id + "_windup", "attack_windup", id, "attack", "idle"]
				Enemy.AttackPhase.RECOVERY:
					return [id + "_recovery", "idle", id, "attack"]
			return [id, "attack", "idle"]
		&"chase":
			return ["walk", "idle"]
		&"dead":
			return ["dead", "hurt", "idle"]
		&"hurt", &"stunned":
			return [String(state), "hurt", "idle"]
	return ["idle"]


func _update_sprite() -> void:
	sprite.flip_h = enemy.facing < 0
	var length := 0.0
	var a := enemy.current_attack
	if enemy.state_machine.is_in(&"attack") and a:
		var t := {Enemy.AttackPhase.WINDUP: a.windup, Enemy.AttackPhase.ACTIVE: a.active, Enemy.AttackPhase.RECOVERY: a.recovery}
		length = float(t.get(enemy.attack_phase, 0.0)) / maxf(enemy.speed_mult, 0.1)
		if enemy.attack_phase != _phase_seen:
			_phase_seen = enemy.attack_phase
			sprite.restart()
			if juice and enemy.attack_phase == Enemy.AttackPhase.ACTIVE:
				juice.punch(Vector2(0.1, -0.08))  # the blow lands
	else:
		_phase_seen = -1
	sprite.modulate = Color(1.0, 0.75, 0.7) if enemy.enraged else Color.WHITE
	sprite.play_first(animation_candidates(), length)


func draw_body(_f: float) -> void:
	pass


func _draw() -> void:
	var f := float(enemy.facing)
	if not (sprite and sprite.visible):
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
			# hitbox flash only for placeholder shapes: with art the swing shows it
			if a and a.hitbox_size != Vector2.ZERO and not (sprite and sprite.visible) and not enemy.flying:
				var shape := enemy.hit_shape.shape as RectangleShape2D
				var center := enemy.hit_shape.position * Vector2(f, 1)
				draw_rect(Rect2(center - shape.size / 2.0, shape.size), Color(WARN if a.can_be_parried else DANGER, 0.35))
	if enemy.ice_shield > 0 and not enemy.health.is_dead:  # Frost Shaman's ice shield
		var r := maxf(h * 0.6, 14.0)
		draw_circle(Vector2(0, -h / 2.0), r, Color(0.7, 0.9, 1.0, 0.22))
		draw_arc(Vector2(0, -h / 2.0), r, 0, TAU, 28, Color(0.85, 0.96, 1.0, 0.85), 1.5)
		for i in enemy.ice_shield:
			draw_rect(Rect2(-6 + i * 5, -h - 10, 3, 3), Color("bfe6ff"))
	if enemy.status_effects.is_stunned() and not enemy.health.is_dead:
		draw_string(font, Vector2(-8, -h - 6), "***", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, STUN)
	if not enemy.is_boss and not enemy.health.is_dead and enemy.health.get_ratio() < 1.0:
		draw_rect(Rect2(-12, -h - 4, 24, 3), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-12, -h - 4, 24 * enemy.health.get_ratio(), 3), Color("e04848"))
