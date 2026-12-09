class_name ColdDarkness
extends Node2D
## Makes a floor dark and cold (Frozen Crypt). Put one in the floor scene:
##  - darkens everything (CanvasModulate); lights cut through it
##  - gives the player a lantern whose light shrinks with their Warmth
##  - Warmth drains in the dark, refills near warm lights (lit braziers);
##    empty = a Chill stack every `chill_interval` s
##  - draws the Warmth bar on the HUD
## Numbers per difficulty (Easy .. Hell).

@export var darkness: Color = Color(0.1, 0.11, 0.19)
@export var lantern_radius: Array[float] = [120.0, 90.0, 75.0, 60.0]
## Seconds for full Warmth to drain in the dark.
@export var drain_time: Array[float] = [60.0, 40.0, 30.0, 22.0]
## Seconds to refill fully near a warm light.
@export var refill_time: float = 2.0
@export var chill_interval: float = 2.0
@export var chill: StatusEffectData = preload("res://data/status_effects/chill.tres")
## Off = no darkness, no cold (turned on when the Sacred Flame goes out).
@export var active: bool = true:
	set(v):
		active = v
		if _cm:
			_cm.visible = v
		if _bar:
			_bar.visible = v
		if _lantern:
			_lantern.visible = v
		if v:
			warmth = maxf(warmth, 0.6)

## 0 .. 1
var warmth := 1.0
var _order := 1
var _lantern: Lantern
var _chill_timer := 0.0
var _bar: Control
var _cm: CanvasModulate


func _ready() -> void:
	add_to_group(&"cold_darkness")
	_cm = CanvasModulate.new()
	_cm.color = darkness
	_cm.visible = active
	add_child(_cm)
	add_to_group(&"scales_with_difficulty")
	_build_bar()
	_bar.visible = active
	_attach_lantern.call_deferred()


func apply_difficulty(d: DifficultyData) -> void:
	_order = clampi(d.order, 0, 3)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _attach_lantern() -> void:
	var p := _player()
	if p == null:
		return
	_lantern = Lantern.new()
	_lantern.darkness = self
	p.add_child(_lantern)
	_lantern.position = Vector2(0, -14)
	_lantern.visible = active


## Light radius of the lantern now (shrinks to 55% as Warmth runs out).
func lantern_light() -> float:
	return lantern_radius[_order] * lerpf(0.55, 1.0, warmth)


func _floor() -> BaseFloor:
	var f := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	return f if f and f.is_ancestor_of(self) else null


func _physics_process(delta: float) -> void:
	var p := _player()
	if p == null or p.health.is_dead or not active:
		return
	if LightSources.is_warm_at(get_tree(), p.global_position):
		warmth = minf(warmth + delta / refill_time, 1.0)
		_chill_timer = chill_interval
	else:
		var f := _floor()
		if f == null or f.phase == BaseFloor.Phase.CHALLENGE:
			warmth = maxf(warmth - delta / drain_time[_order], 0.0)
		if warmth <= 0.0:
			_chill_timer -= delta
			if _chill_timer <= 0.0:
				_chill_timer = chill_interval
				p.status_effects.apply(chill, self)
	if _bar:
		_bar.queue_redraw()


## Takes some Warmth away (a wraith's touch).
func drain(amount: float) -> void:
	warmth = maxf(warmth - amount, 0.0)


func _build_bar() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_bar = Control.new()
	_bar.position = Vector2(270, 6)
	_bar.size = Vector2(100, 14)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	layer.add_child(_bar)


func _draw_bar() -> void:
	var w := 80.0
	var x0 := 16.0
	var low := warmth < 0.25
	var blink := low and int(Time.get_ticks_msec() / 250) % 2 == 0
	# flame icon
	_bar.draw_colored_polygon(PackedVector2Array([Vector2(3, 12), Vector2(11, 12), Vector2(7, 1)]), Color("ff9f40") if warmth > 0.0 else Color("6a7a90"))
	_bar.draw_colored_polygon(PackedVector2Array([Vector2(5, 12), Vector2(9, 12), Vector2(7, 6)]), Color("ffe08a") if warmth > 0.0 else Color("9fb0c8"))
	_bar.draw_rect(Rect2(x0 - 1, 3, w + 2, 8), Color(0, 0, 0, 0.7))
	var c := Color("ffb347").lerp(Color("8fd0ff"), 1.0 - warmth)
	if blink:
		c = Color("dff4ff")
	_bar.draw_rect(Rect2(x0, 4, w * warmth, 6), c)
	_bar.draw_rect(Rect2(x0 - 1, 3, w + 2, 8), Color(1, 1, 1, 0.25), false, 1.0)
