class_name GiantHand
extends Node2D
## One of the Frost Giant's hands. slam_at(x): its shadow grows on the ground
## (`warn` s), the hand crashes down (hurts / knocks floes under), then rests
## there `rest` s - hit it! Breaking it (its own HP) stuns the giant.

enum HState { IDLE, WARN, SLAM, REST, LIFT }

const STRIP_A := "res://art/boss/frost_giant/hand_a.png"
const STRIP_B := "res://art/boss/frost_giant/hand_b.png"
const SCALE := 0.3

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
	FxSprite.play(get_parent(), "res://art/boss/frost_giant/fx_stomp.png", 4, global_position + Vector2(0, 4), 0.3, 12.0)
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


func _draw() -> void:
	var a := FrameStrip.load_strip(STRIP_A, 4)
	var b := FrameStrip.load_strip(STRIP_B, 4)
	var anchor := Vector2(0.62, 0.9)
	match state:
		HState.WARN:
			var k := clampf(_t / warn, 0.0, 1.0)
			# growing shadow on the ground + the hand rising high above it
			draw_set_transform(Vector2(0, 0), 0.0, Vector2(1.0, 0.25))
			draw_circle(Vector2.ZERO, 14.0 + 30.0 * k, Color(0.05, 0.1, 0.2, 0.25 + 0.35 * k))
			draw_set_transform(Vector2.ZERO)
			a.draw(self, mini(int(k * 3.0), 2), Vector2(10, -110 - 30 * (1.0 - k)), SCALE, true, anchor, Color(1, 1, 1, 0.4 + 0.6 * k))
		HState.SLAM:
			b.draw(self, 0, Vector2.ZERO, SCALE, true, anchor)
		HState.REST:
			b.draw(self, 1 if int(_t * 3.0) % 2 == 0 else 2, Vector2.ZERO, SCALE, true, anchor)
			if not broken:
				draw_rect(Rect2(-22, -64, 44, 4), Color(0, 0, 0, 0.6))
				draw_rect(Rect2(-22, -64, 44 * health.get_ratio(), 4), Color("8ff0ff"))
		HState.LIFT:
			var k := clampf(_t / 0.4, 0.0, 1.0)
			b.draw(self, 3, Vector2(0, -60 * k), SCALE, true, anchor, Color(1, 1, 1, 1.0 - k))
