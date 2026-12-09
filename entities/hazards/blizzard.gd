class_name Blizzard
extends Node2D
## Snowstorm over a stretch of the floor (x from `x_from` to `x_to`). Every
## `periods` s: the sky darkens and a whistle warns `warns` s before, then
## the storm blows `durations` s (per difficulty, Easy .. Hell): white-out,
## strong wind (`push`), a Chill stack every `chill_interval` s - unless
## the player stands in a Shelter. `enabled` off = waits (the Frost Alpha
## calls it up in its arena).

@export var x_from: float = 0.0
@export var x_to: float = 1000.0
@export var enabled: bool = true
@export var periods: Array[float] = [20.0, 15.0, 13.0, 11.0]
@export var durations: Array[float] = [4.0, 5.0, 5.0, 6.0]
@export var warns: Array[float] = [3.0, 2.0, 1.5, 1.0]
@export var push: float = -150.0
@export var chill_interval: float = 1.0
@export var first_delay: float = 6.0
@export var chill: StatusEffectData = preload("res://data/status_effects/chill.tres")
## Bastion: blows only during these waves (indexes) of this WaveObjective.
@export var waves: NodePath
@export var on_waves: Array[int] = []

var period := 15.0
var duration := 5.0
var warn := 2.0
var _cycle := 0.0
var _chill_timer := 0.0
var _warned := false
var _amount := 0.0  # 0 .. 1 how stormy it looks
var _t := 0.0


func _ready() -> void:
	add_to_group(&"scales_with_difficulty")
	_cycle = -first_delay
	z_index = 40  # over the world, under the HUD
	var w := get_node_or_null(waves) as WaveObjective
	if w:
		enabled = false
		w.wave_started.connect(func(i: int) -> void:
			if i in on_waves:
				start_now()
			else:
				enabled = false)


func apply_difficulty(d: DifficultyData) -> void:
	var o := clampi(d.order, 0, 3)
	period = periods[o]
	duration = durations[o]
	warn = warns[o]


## Storm blowing right now.
func is_blowing() -> bool:
	return enabled and _cycle >= period - duration and _cycle >= 0.0


func is_warning() -> bool:
	return enabled and _cycle >= period - duration - warn and not is_blowing()


func _player_in_range(p: Player) -> bool:
	return p.global_position.x >= x_from and p.global_position.x <= x_to


## Start the storm cycle right away with a warning (the Alpha's call).
func start_now() -> void:
	enabled = true
	_cycle = period - duration - warn


func _physics_process(delta: float) -> void:
	_t += delta
	var f := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	var running := enabled and (f == null or f.phase == BaseFloor.Phase.CHALLENGE)
	if running:
		_cycle += delta
		if _cycle >= period:
			_cycle -= period
			_warned = false
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var here := p != null and _player_in_range(p) and running
	var target := 0.0
	if here and is_blowing():
		target = 1.0
	elif here and is_warning():
		target = 0.25
		if not _warned:
			_warned = true
			AudioManager.play_sfx(&"warn", -2.0)
			p.notice.emit(tr("BLIZZARD_WARN"))
	_amount = move_toward(_amount, target, delta * 2.0)
	if here and is_blowing() and not p.health.is_dead and not Shelter.covers(p):
		p.push_wind(push * (1.0 if not p.is_on_floor() else 0.5))
		_chill_timer -= delta
		if _chill_timer <= 0.0:
			_chill_timer = chill_interval
			p.status_effects.apply(chill, self)
	else:
		_chill_timer = minf(_chill_timer, 0.4)
	queue_redraw()


func _draw() -> void:
	if _amount <= 0.01:
		return
	# the visible part of the world
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var vis := Rect2(inv.origin, get_viewport_rect().size * inv.get_scale())
	var top_left := vis.position - global_position
	var sz := vis.size
	draw_rect(Rect2(top_left, sz), Color(0.85, 0.92, 1.0, 0.55 * _amount))
	var dir := signf(push) if push != 0.0 else -1.0
	for i in int(110 * _amount):
		var x := fposmod(i * 53.0 + _t * dir * (420.0 + (i % 5) * 60.0), sz.x)
		var y := fposmod(i * 37.0 + _t * (60.0 + (i % 3) * 30.0), sz.y)
		var a := top_left + Vector2(x, y)
		draw_line(a, a - Vector2(dir * 10.0, 1.5), Color(1, 1, 1, 0.8 * _amount), 1.0)
