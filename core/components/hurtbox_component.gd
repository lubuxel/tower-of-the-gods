class_name HurtboxComponent
extends Area2D
## Receives hits and forwards them to HealthComponent / StatusEffectComponent.
## `guard` lets the owner intercept a hit first (parry, block, i-frames):
##   guard(info: DamageInfo) -> DamageInfo   (return null to cancel the hit)

signal hit_received(info: DamageInfo)
signal hit_negated(info: DamageInfo)

@export var health: HealthComponent
@export var status_effects: StatusEffectComponent

var guard: Callable
var enabled: bool = true


func _ready() -> void:
	monitoring = false


func receive_hit(info: DamageInfo) -> void:
	if not enabled:
		return
	var final_info := info
	if guard.is_valid():
		final_info = guard.call(info)
		if final_info == null:
			hit_negated.emit(info)
			return
	if health:
		health.take_damage(final_info)
	if status_effects:
		for effect in final_info.status_effects:
			status_effects.apply(effect, final_info.source)
	hit_received.emit(final_info)
