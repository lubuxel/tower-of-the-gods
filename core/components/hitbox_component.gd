class_name HitboxComponent
extends Area2D
## Deals damage to HurtboxComponents it overlaps while active.
## Each target is hit at most once per activation (one swing = one hit).
## Set `damage_provider` to build the DamageInfo at hit time (crit rolls etc.),
## otherwise `damage` is used.

signal hit(hurtbox: HurtboxComponent, info: DamageInfo)

@export var damage: float = 10.0
@export var damage_type: DamageInfo.Type = DamageInfo.Type.PHYSICAL
@export var knockback_force: float = 120.0
@export var status_effects: Array[StatusEffectData] = []
## Starts active (good for projectiles / hazards). Melee attacks call activate().
@export var active_on_start: bool = false

var damage_provider: Callable
var source: Node
var _already_hit: Array[HurtboxComponent] = []


func _ready() -> void:
	if source == null:
		source = owner
	# Keep monitorable on: in Godot 4.7 an Area2D with monitorable = false no
	# longer detects static bodies, so projectiles flew through walls. Hitboxes
	# sit on layer 0, so nothing detects them anyway.
	area_entered.connect(_on_area_entered)
	set_active(active_on_start)


func activate() -> void:
	_already_hit.clear()
	set_active(true)


func deactivate() -> void:
	set_active(false)


func set_active(on: bool) -> void:
	set_deferred("monitoring", on)


func build_damage_info(target: HurtboxComponent) -> DamageInfo:
	var info: DamageInfo
	if damage_provider.is_valid():
		info = damage_provider.call(target)
	else:
		info = DamageInfo.create(damage, source, damage_type)
		info.status_effects = status_effects.duplicate()
	var dir := signf(target.global_position.x - global_position.x)
	info.knockback = Vector2(dir if dir != 0.0 else 1.0, -0.3).normalized() * knockback_force
	return info


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as HurtboxComponent
	if hurtbox == null or hurtbox in _already_hit or hurtbox.owner == source:
		return
	_already_hit.append(hurtbox)
	var info := build_damage_info(hurtbox)
	hurtbox.receive_hit(info)
	hit.emit(hurtbox, info)
