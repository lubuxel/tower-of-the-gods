class_name Projectile
extends HitboxComponent
## Moving hitbox (arrows, magic bolts...). Used by the player's bow/staff and,
## later, by trap launchers and ranged enemies. Destroyed on hitting a wall
## or after `pierce` targets.

@export var lifetime: float = 3.0
@export var color: Color = Color.WHITE
@export var length: float = 10.0
@export var thickness: float = 2.0
enum Style { LINE, WAVE, ORB }
@export var style: Style = Style.LINE
## Rotate to face the travel direction (off for ground shockwaves).
@export var align_to_velocity: bool = true

var velocity: Vector2 = Vector2.ZERO
## Artist sprite (res://art/sprites/projectiles/<scene name>/fly.png).
var sprite: SpriteAnimator
## Sprite set to use (default: projectiles/<scene name>).
var sprite_set: String = ""
var gravity_force: float = 0.0
var pierce: int = 1
var _info: DamageInfo


## Call before add_child. `target_mask` = hurtbox layer(s) to hit; walls (layer 1) always stop it.
func setup(p_source: Node, info: DamageInfo, p_velocity: Vector2, p_gravity: float = 0.0, p_pierce: int = 1, target_mask: int = 16) -> void:
	source = p_source
	_info = info
	velocity = p_velocity
	gravity_force = p_gravity
	pierce = p_pierce
	collision_layer = 0
	collision_mask = target_mask | 1
	damage_provider = func(_target: HurtboxComponent) -> DamageInfo: return _info.duplicate_info()


func _ready() -> void:
	active_on_start = true
	super._ready()
	body_entered.connect(func(_b: Node) -> void: queue_free())
	sprite = SpriteAnimator.create(sprite_set if sprite_set != "" else "projectiles/" + String(name).to_snake_case())
	if sprite and not sprite.has_anim(&"fly"):
		sprite = null
	if sprite:
		sprite.centered = true
		sprite.offset = Vector2.ZERO
		add_child(sprite)
		sprite.play_first(["fly"])
	hit.connect(_on_hit)
	if align_to_velocity:
		rotation = velocity.angle()


func _physics_process(delta: float) -> void:
	velocity.y += gravity_force * delta
	position += velocity * delta
	if align_to_velocity:
		rotation = velocity.angle()
	else:
		queue_redraw()
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_hit(_hurtbox: HurtboxComponent, _info_hit: DamageInfo) -> void:
	pierce -= 1
	if pierce <= 0:
		queue_free()


func _draw() -> void:
	if sprite:
		return
	match style:
		Style.WAVE:
			var d := signf(velocity.x) if velocity.x != 0.0 else 1.0
			for i in 3:
				var h := length * (1.0 - i * 0.25)
				var x := -i * 5.0 * d
				draw_colored_polygon(PackedVector2Array([Vector2(x - 4, 0), Vector2(x + 4, 0), Vector2(x + 2 * d, -h)]), Color(color, 1.0 - i * 0.3))
		Style.ORB:
			draw_circle(Vector2.ZERO, thickness, Color(color, 0.5))
			draw_circle(Vector2.ZERO, thickness * 0.6, color.lightened(0.3))
		_:
			draw_line(Vector2(-length, 0), Vector2.ZERO, color, thickness)
			draw_circle(Vector2.ZERO, thickness * 0.9, color.lightened(0.3))
