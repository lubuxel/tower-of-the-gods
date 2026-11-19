class_name StatusEffectData
extends Resource
## A timed effect (poison, stun, slow, buff...). Pure data; applied by StatusEffectComponent.

@export var id: StringName
@export var display_name_key: String
@export var icon: Texture2D
@export var duration: float = 3.0
@export_group("Damage over time")
@export var tick_interval: float = 1.0
@export var damage_per_tick: float = 0.0
@export var damage_type: DamageInfo.Type = DamageInfo.Type.POISON
@export_group("Stats")
@export var modifiers: Array[StatModifier] = []
@export_group("Control")
@export var stuns: bool = false
@export_group("Stacking")
@export var max_stacks: int = 1
## When re-applied: true = reset duration, false = keep remaining time.
@export var refresh_duration: bool = true
