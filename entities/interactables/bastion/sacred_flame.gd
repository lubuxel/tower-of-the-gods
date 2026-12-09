class_name SacredFlame
extends Node2D
## The fire the bastion is defended for. Enemies' hits / projectiles weaken
## it (it has a hurtbox on the player's layer, so enemy attacks reach it; the
## player's own attacks don't). At 0 it goes out: the floor turns dark and
## cold (ColdDarkness on), the rating loses `out_penalty`, wraiths come. Stand
## next to it for `relight_times` s (per difficulty) to light it again.
## Lit, it warms (thaws the player, light source) and heals a little.

signal went_out
signal relit

@export var strength_mult: Array[float] = [1.5, 1.0, 0.8, 0.6]
@export var base_strength: float = 160.0
@export var relight_times: Array[float] = [2.0, 3.0, 4.0, 5.0]
@export var out_penalty: float = 0.1
@export var relight_strength: float = 0.6
@export var warm_radius: float = 60.0
@export var heal_per_second: float = 2.0

var relight_time := 3.0
var health: HealthComponent
var hurtbox: HurtboxComponent
var _lit := true
var _relight := 0.0
var _t := 0.0
var _flash := 0.0
var _light: PointLight2D
var _darkness: ColdDarkness


func _ready() -> void:
	add_to_group(&"sacred_flame")
	add_to_group(&"light_source")
	add_to_group(&"scales_with_difficulty")
	health = HealthComponent.new()
	health.max_value = base_strength
	add_child(health)
	health.refill()
	health.damaged.connect(func(_i: DamageInfo, _a: float) -> void: _flash = 1.0)
	health.died.connect(_go_out)
	hurtbox = HurtboxComponent.new()
	hurtbox.collision_layer = 8  # enemy attacks hit it like the player
	hurtbox.collision_mask = 0
	hurtbox.health = health
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26, 34)
	shape.shape = r
	shape.position = Vector2(0, -17)
	hurtbox.add_child(shape)
	add_child(hurtbox)
	hurtbox.guard = func(info: DamageInfo) -> DamageInfo:
		if not _lit:
			return null
		info.status_effects = []
		info.knockback = Vector2.ZERO
		return info
	_light = LightSources.make_light(140.0, Color("ffb066"), 1.3)
	_light.position = Vector2(0, -24)
	add_child(_light)
	_find_darkness.call_deferred()


func _find_darkness() -> void:
	_darkness = get_tree().get_first_node_in_group(&"cold_darkness") as ColdDarkness
	if _darkness:
		_darkness.active = not _lit


func apply_difficulty(d: DifficultyData) -> void:
	var o := clampi(d.order, 0, 3)
	health.max_value = base_strength * strength_mult[o]
	health.refill()
	relight_time = relight_times[o]


func is_lit() -> bool:
	return _lit


func get_light_radius() -> float:
	return 140.0 if _lit else 0.0


func is_warm() -> bool:
	return _lit


func strength_ratio() -> float:
	return health.get_ratio() if _lit else 0.0


## A spell weakening the fire (Frost Shaman's storm): `ratio` of max strength.
func weaken(ratio: float) -> void:
	if not _lit:
		return
	var info := DamageInfo.create(health.max_value * ratio, self, DamageInfo.Type.TRUE)
	info.can_be_parried = false
	info.can_be_blocked = false
	health.take_damage(info)


func _go_out() -> void:
	if not _lit:
		return
	_lit = false
	_relight = 0.0
	_light.enabled = false
	if _darkness:
		_darkness.active = true
	var f := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	if f:
		f.tracker.add_penalty(out_penalty)
		f.player.notice.emit(tr("FLAME_OUT"))
	AudioManager.play_sfx(&"warn", 0.0)
	went_out.emit()


func relight() -> void:
	_lit = true
	health.revive(relight_strength)
	_light.enabled = true
	_flash = 1.0
	if _darkness:
		_darkness.active = false
	AudioManager.play_sfx(&"magic", -2.0)
	relit.emit()


## 0 .. 1 progress of relighting.
func relight_progress() -> float:
	return clampf(_relight / maxf(relight_time, 0.1), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta * 3.0, 0.0)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p == null or p.health.is_dead:
		return
	var near := global_position.distance_to(p.global_position) <= warm_radius
	if not _lit:
		_relight = _relight + delta if near else maxf(_relight - delta * 0.5, 0.0)
		if _relight >= relight_time:
			relight()
	elif near:
		p.status_effects.remove(&"frozen")
		if p.status_effects.has_effect(&"chill") and int(_t * 2.0) != int((_t - delta) * 2.0):
			p.status_effects.remove(&"chill")
		p.health.heal(heal_per_second * delta)
	queue_redraw()


func _draw() -> void:
	# altar
	draw_rect(Rect2(-18, -6, 36, 6), Color("4a5672"))
	draw_rect(Rect2(-14, -10, 28, 4), Color("5e6c8c"))
	draw_rect(Rect2(-18, -6, 36, 1), Color("9fb4d4"))
	if _lit:
		var k := health.get_ratio()
		for i in 5:
			draw_circle(Vector2(0, -24), (18.0 + i * 12.0) * (0.5 + 0.5 * k), Color(1.0, 0.6, 0.25, 0.05))
		var flick := 0.85 + 0.15 * sin(_t * 11.0) + 0.08 * sin(_t * 23.0)
		for i in 3:
			var x := (i - 1) * 7.0
			var h := (18.0 + 8.0 * sin(_t * 8.0 + i * 2.0)) * flick * (0.45 + 0.55 * k)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 6, -10), Vector2(x + 6, -10), Vector2(x + sin(_t * 6.0 + i) * 2.0, -10 - h)]), Color("ff9f40").lerp(Color.WHITE, _flash * 0.6))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 3, -10), Vector2(x + 3, -10), Vector2(x, -10 - h * 0.6)]), Color("ffe08a"))
		# strength bar above
		draw_rect(Rect2(-20, -58, 40, 4), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-20, -58, 40 * k, 4), Color("ffb347") if k > 0.3 else Color("ff5a3a"))
	else:
		draw_rect(Rect2(-12, -12, 24, 2), Color("dff0ff"))
		var a := 0.4 + 0.3 * sin(_t * 3.0)
		draw_rect(Rect2(-1, -13, 2, 1), Color(1.0, 0.5, 0.2, a))
		var pr := relight_progress()
		if pr > 0.0:
			draw_arc(Vector2(0, -24), 16.0, -PI / 2.0, -PI / 2.0 + TAU * pr, 24, Color("ffd36b"), 3.0)
