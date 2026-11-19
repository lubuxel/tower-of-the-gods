class_name Projectile
extends HitboxComponent
## Moving hitbox (arrows, magic bolts...). Used by the player's bow/staff and,
## later, by trap launchers and ranged enemies. Destroyed on hitting a wall
## or after `pierce` targets.

@export var lifetime: float = 3.0
@export var color: Color = Color.WHITE
@export var length: float = 10.0
@export var thickness: float = 2.0

var velocity: Vector2 = Vector2.ZERO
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
	hit.connect(_on_hit)
	rotation = velocity.angle()


func _physics_process(delta: float) -> void:
	velocity.y += gravity_force * delta
	position += velocity * delta
	rotation = velocity.angle()
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_hit(_hurtbox: HurtboxComponent, _info_hit: DamageInfo) -> void:
	pierce -= 1
	if pierce <= 0:
		queue_free()


func _draw() -> void:
	draw_line(Vector2(-length, 0), Vector2.ZERO, color, thickness)
	draw_circle(Vector2.ZERO, thickness * 0.9, color.lightened(0.3))
