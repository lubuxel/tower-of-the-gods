class_name FrostWraith
extends Enemy
## Ghost of the crypt: almost invisible in the dark, clear and slowed in
## light. Blinks behind the player and touches (parryable): Chill + Warmth
## drained. On Hell its touch also snuffs lit beacons it brushes past.

## Speed in full light.
@export var light_slow: float = 0.55
## Warmth taken by a touch (ColdDarkness).
@export var warmth_drain: float = 0.25

## 0 (dark) .. 1 (lit), smoothed. The visual fades with it.
var lit := 0.0
var _base_speed := 1.0


func _ready() -> void:
	super._ready()
	_base_speed = speed_mult
	hitbox.hit.connect(_on_touch)


func apply_difficulty(d: DifficultyData) -> void:
	super.apply_difficulty(d)
	_base_speed = speed_mult


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if health.is_dead:
		return
	var l := LightSources.light_at(get_tree(), global_position + Vector2(0, -12))
	lit = lerpf(lit, l, 1.0 - exp(-8.0 * delta))
	speed_mult = _base_speed * lerpf(1.0, light_slow, lit)
	if difficulty_order >= 3:
		for b in get_tree().get_nodes_in_group(&"beacon"):
			var br := b as Brazier
			if br and br.lit and br.global_position.distance_to(global_position) < 22.0:
				br.extinguish()


func _on_touch(_hb: HurtboxComponent, _info: DamageInfo) -> void:
	var dark := get_tree().get_first_node_in_group(&"cold_darkness") as ColdDarkness
	if dark:
		dark.drain(warmth_drain)
