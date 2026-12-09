class_name GiantHand
extends Node2D
## One of the Frost Giant's hands. slam_at(x): its shadow grows on the ground
## while the hand reaches out from the giant's shoulder (`warn` s), crashes
## down (hurts / knocks floes under), then rests there `rest` s - hit it!
## Breaking it (its own HP) makes the giant kneel.

enum HState { IDLE, WARN, SLAM, REST, LIFT }

## v2 art: a_hand (25 frames: 0-11 the hand rises, 12-13 comes down, 14-19
## pinned in the ice, 20-24 pulled back) and the shadow on the ground
## (x_shadow_warn 9 frames) that bursts into ice (x_shadow_hit 4).
const HAND := "res://art/boss/frost_giant/a_hand.png"
const SHADOW := "res://art/boss/frost_giant/x_shadow_warn.png"
const BURST := "res://art/boss/frost_giant/x_shadow_hit.png"
const SPLASH := "res://art/boss/frost_giant/s_splash.png"
const SCALE := 0.5
const HAND_ANCHOR := Vector2(0.5, 0.867)

var giant: FrostGiant
var side := 0
var state: HState = HState.IDLE
var broken := false
var warn := 0.9
var rest := 2.0
var damage := 20.0
var ground_y := 320.0
var health: HealthComponent
var hurtbox: HurtboxComponent
var _t := 0.0
var _shape: CollisionShape2D
var _hit := false


func _ready() -> void:
	top_level = true
	z_index = 8
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	health = HealthComponent.new()
	health.max_value = 70.0
	add_child(health)
	health.refill()
	health.died.connect(_on_broken)
	health.damaged.connect(func(info: DamageInfo, amount: float) -> void:
		DamageNumber.spawn(get_parent(), global_position + Vector2(0, -40), amount, info.is_crit))
	hurtbox = HurtboxComponent.new()
	hurtbox.collision_layer = 16
	hurtbox.collision_mask = 0
	hurtbox.health = health
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(56, 34)
	_shape.shape = r
	_shape.position = Vector2(0, -17)
	_shape.disabled = true
	hurtbox.add_child(_shape)
	add_child(hurtbox)
	visible = false


func setup_hp(hp: float) -> void:
	health.max_value = hp
	health.refill()


func is_busy() -> bool:
	return state != HState.IDLE


func slam_at(x: float, p_ground_y: float = 320.0) -> void:
	if broken or is_busy():
		return
	global_position = Vector2(x, p_ground_y)
	ground_y = p_ground_y
	state = HState.WARN
	_t = 0.0
	_hit = false
	visible = true
	AudioManager.play_sfx(&"warn", -6.0)


func restore() -> void:
	broken = false
	health.refill()
	if state != HState.IDLE:
		state = HState.LIFT
		_t = 0.0
	_shape.set_deferred("disabled", true)


func _on_broken() -> void:
	broken = true
	_shape.set_deferred("disabled", true)
	state = HState.LIFT
	_t = 0.0
	AudioManager.play_sfx(&"slam", -4.0)
	if giant:
		giant.on_hand_broken()


func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		HState.WARN:
			if _t >= warn:
				state = HState.SLAM
				_t = 0.0
				_impact()
		HState.SLAM:
			if _t >= 0.25:
				state = HState.REST
				_t = 0.0
				if not broken:
					_shape.set_deferred("disabled", false)
		HState.REST:
			if _t >= rest:
				state = HState.LIFT
				_t = 0.0
				_shape.set_deferred("disabled", true)
		HState.LIFT:
			if _t >= 0.4:
				state = HState.IDLE
				visible = false
	queue_redraw()


func _impact() -> void:
	AudioManager.play_sfx(&"slam", -2.0)
	FxSprite.play(get_parent(), BURST, 4, global_position + Vector2(0, 6), 0.5, 10.0, false, Vector2(0.5, 0.81))
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p:
		p.shake(4.0, 0.25)
		if absf(p.global_position.x - global_position.x) < 40.0 and p.global_position.y > ground_y - 46.0:
			var info := DamageInfo.create(damage, giant if giant else self, DamageInfo.Type.PHYSICAL)
			info.can_be_parried = false
			info.knockback = Vector2(signf(p.global_position.x - global_position.x) * 220.0, -160.0)
			p.hurtbox.receive_hit(info)
	# a floe under the hand goes under
	for f in get_tree().get_nodes_in_group(&"scales_with_difficulty"):
		var floe := f as IceFloe
		if floe and floe.global_position.x <= global_position.x and global_position.x <= floe.global_position.x + floe.size.x:
			floe._sink = 1.0
			FxSprite.play(get_parent(), SPLASH, 15, global_position + Vector2(0, 8), 0.6, 18.0)


## Where the hand comes from / goes back to: the giant's shoulder, in this
## node's space (the hand sits at the slam spot).
func _shoulder() -> Vector2:
	if giant == null:
		return Vector2(80, -140)
	return giant.global_position + Vector2(-30, -110) - global_position


func _draw() -> void:
	var hand := FrameStrip.load_strip(HAND, 25)
	var above := Vector2(0, -95)
	match state:
		HState.WARN:
			var k := clampf(_t / warn, 0.0, 1.0)
			# the shadow grows on the ground while the hand reaches out from
			# the giant's shoulder, hangs over the target, then comes down hard
			FrameStrip.load_strip(SHADOW, 9).draw(self, int(k * 8.99), Vector2(0, 6), 0.42, false, Vector2(0.5, 0.68), Color(1, 1, 1, 0.3 + 0.7 * k))
			var reach := clampf(k / 0.55, 0.0, 1.0)
			var pos := _shoulder().lerp(above, ease(reach, -2.0))  # ease in-out
			pos.y -= sin(clampf((k - 0.55) / 0.3, 0.0, 1.0) * PI * 0.5) * 8.0  # lifts before it falls
			var fall := clampf((k - 0.85) / 0.15, 0.0, 1.0)
			pos = pos.lerp(Vector2.ZERO, fall * fall)
			var i := 12 if fall > 0.0 else int(k * 11.99)
			hand.draw(self, i, pos, SCALE, true, HAND_ANCHOR, Color(1, 1, 1, minf(1.0, 0.3 + reach)))
		HState.SLAM:
			hand.draw(self, 13, Vector2.ZERO, SCALE, true, HAND_ANCHOR)
		HState.REST:
			hand.draw(self, 14 + mini(int(_t / rest * 6.0), 5), Vector2.ZERO, SCALE, true, HAND_ANCHOR)
			if not broken:
				draw_rect(Rect2(-22, -64, 44, 4), Color(0, 0, 0, 0.6))
				draw_rect(Rect2(-22, -64, 44 * health.get_ratio(), 4), Color("8ff0ff"))
		HState.LIFT:
			# pulled back to the shoulder
			var k := clampf(_t / 0.4, 0.0, 1.0)
			hand.draw(self, 20 + mini(int(k * 5.0), 4), Vector2.ZERO.lerp(_shoulder(), ease(k, 2.0)), SCALE, true, HAND_ANCHOR, Color(1, 1, 1, 1.0 - k * k))
