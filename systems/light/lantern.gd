class_name Lantern
extends Node2D
## The player's lantern on dark floors (made by ColdDarkness): a warm light
## that shrinks as Warmth runs out. Also a light source for wraiths.

var darkness: ColdDarkness
var _light: PointLight2D


func _ready() -> void:
	add_to_group(&"light_source")
	_light = LightSources.make_light(get_light_radius(), Color("ffd9a0"), 1.1)
	add_child(_light)


func get_light_radius() -> float:
	if darkness and not darkness.active:
		return 0.0
	return darkness.lantern_light() if darkness else 90.0


func _process(_delta: float) -> void:
	var r := get_light_radius()
	_light.texture_scale = lerpf(_light.texture_scale, r / 128.0, 0.2)
	_light.energy = 1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.009)
