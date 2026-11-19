class_name PoolComponent
extends Node
## A refillable value with a maximum (HP, mana, stamina...).
## Regenerates `regen_per_sec` after `regen_delay` seconds without consumption.

signal changed(value: float, max_value: float)
signal depleted
signal filled

@export var max_value: float = 100.0:
	set = set_max_value
@export var regen_per_sec: float = 0.0
## Seconds after consume() before regeneration resumes.
@export var regen_delay: float = 0.0
@export var start_full: bool = true

var value: float = 0.0
## While true the pool does not regenerate (e.g. stamina while blocking).
var regen_paused: bool = false
var _regen_cooldown: float = 0.0


func _ready() -> void:
	if start_full:
		value = max_value
	changed.emit(value, max_value)


func _process(delta: float) -> void:
	tick(delta)


## Advances regeneration. Called every frame; public so tests can drive it.
func tick(delta: float) -> void:
	if regen_paused:
		return
	if _regen_cooldown > 0.0:
		_regen_cooldown -= delta
		return
	if regen_per_sec > 0.0 and value < max_value:
		_set_value(value + regen_per_sec * delta)


func can_consume(amount: float) -> bool:
	return value >= amount


## Spends `amount` if available. Returns false (and spends nothing) otherwise.
func consume(amount: float) -> bool:
	if not can_consume(amount):
		return false
	_regen_cooldown = regen_delay
	_set_value(value - amount)
	return true


## Spends as much as possible; returns the part that could NOT be paid.
func drain(amount: float) -> float:
	_regen_cooldown = regen_delay
	var paid := minf(amount, value)
	_set_value(value - paid)
	return amount - paid


func restore(amount: float) -> void:
	_set_value(value + amount)


func refill() -> void:
	_set_value(max_value)


func get_ratio() -> float:
	return value / max_value if max_value > 0.0 else 0.0


## Changing max keeps the current ratio (so leveling STR doesn't "heal").
func set_max_value(new_max: float) -> void:
	new_max = maxf(new_max, 1.0)
	var ratio := get_ratio() if is_node_ready() else 1.0
	max_value = new_max
	if is_node_ready():
		_set_value(max_value * ratio)


func _set_value(new_value: float) -> void:
	var old := value
	value = clampf(new_value, 0.0, max_value)
	if is_equal_approx(old, value):
		return
	changed.emit(value, max_value)
	if value <= 0.0:
		depleted.emit()
	elif value >= max_value:
		filled.emit()
