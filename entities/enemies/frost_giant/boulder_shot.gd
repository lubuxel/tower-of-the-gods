class_name BoulderShot
extends Node2D
## Ice boulder thrown by the Frost Giant in an arc at where the player stood.
## Block it, or parry it (be in the parry pose when it lands on you) to send
## it flying back into the giant.

const STRIP := "res://art/boss/frost_giant/fx_boulder.png"

var giant: FrostGiant
var damage := 18.0
var from := Vector2.ZERO
var to := Vector2.ZERO
var flight := 1.1
var height := 110.0
var reflected := false
var _t := 0.0
var _done := false


func _ready() -> void:
	z_index = 15
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	global_position = from


func _pos(k: float) -> Vector2:
	var p := from.lerp(to, k)
	p.y -= 4.0 * height * k * (1.0 - k)
	return p


func _physics_process(delta: float) -> void:
	if _done:
		return
	_t += delta
	var k := clampf(_t / flight, 0.0, 1.0)
	global_position = _pos(k)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if not reflected and p and global_position.distance_to(p.global_position + Vector2(0, -12)) < 22.0:
		var st := p.state_machine.current_state
		if st is PlayerParryState and st.is_parrying() and p._is_facing_source(giant):
			_reflect(p)
			return
		var info := DamageInfo.create(damage, giant if is_instance_valid(giant) else self, DamageInfo.Type.PHYSICAL)
		info.can_be_parried = false
		info.knockback = Vector2(-160, -120)
		p.hurtbox.receive_hit(info)
		_burst()
		return
	if k >= 1.0:
		if reflected and is_instance_valid(giant) and not giant.health.is_dead:
			giant.health.take_damage(DamageInfo.create(giant.health.max_value * 0.05, p, DamageInfo.Type.TRUE))
			giant.on_boulder_reflected()
		_burst()
	queue_redraw()


func _reflect(p: Player) -> void:
	reflected = true
	AudioManager.play_sfx(&"parry", 2.0)
	EventBus.player_parried.emit(DamageInfo.create(0.0, self, DamageInfo.Type.PHYSICAL))
	from = global_position
	to = giant.global_position + FrostGiant.HEART_STAND if is_instance_valid(giant) else global_position + Vector2(300, -60)
	_t = 0.0
	flight = 0.6
	height = 40.0
	p.shake(2.0, 0.1)


func _burst() -> void:
	_done = true
	AudioManager.play_sfx(&"hit", -4.0)
	FxSprite.play(get_parent(), "res://art/boss/frost_giant/fx_floor_break.png", 4, global_position + Vector2(0, 14), 0.16, 14.0)
	queue_free()


func _draw() -> void:
	var s := FrameStrip.load_strip(STRIP, 4)
	var i := 2 + int(_t * 8.0) % 2
	s.draw(self, i, Vector2.ZERO, 0.17, not reflected, Vector2(0.7, 0.4))
