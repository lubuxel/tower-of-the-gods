extends Node2D
## Placeholder graphics drawn with shapes. Replace with an AnimatedSprite2D
## later; nothing else depends on this node.

const BODY := Color("7ec8e3")
const BODY_DARK := Color("3d7a96")
const SKIN := Color("f2d0a4")
const BLADE := Color("e8e8f0")
const SHIELD := Color("c08a3e")
const PARRY := Color("ffd36b")
const HURT := Color("ff5a5a")
const STUN := Color("b38cff")

const WEAPON_NAMES := ["longsword", "sword_shield", "spear", "hammer", "bow", "staff", "great_shield", "gauntlet"]

@onready var player: Player = owner
## Artist sprites (res://art/sprites/player/), null = draw placeholder shapes.
var sprite: SpriteAnimator
var _combo_seen := -1
## Smooth 60 FPS squash / lean / afterimages on top of the frames.
var juice: SpriteJuice
var _was_on_floor := true
var _last_vy := 0.0
var _last_state: StringName = &""
var _hit_seen := false


func _ready() -> void:
	sprite = SpriteAnimator.create("player")
	if sprite:
		add_child(sprite)
		juice = SpriteJuice.new(sprite)


func _process(delta: float) -> void:
	# Flicker during i-frames after a hit.
	visible = not (player.invuln_timer > 0.0 and int(player.invuln_timer * 20.0) % 2 == 0)
	if sprite:
		_update_sprite()
		_update_juice(delta)
	queue_redraw()


func _update_juice(delta: float) -> void:
	var state := player.state_machine.get_current_name()
	var on_floor := player.is_on_floor()
	if on_floor and not _was_on_floor and _last_vy > 120.0:
		juice.punch(Vector2(0.22, -0.2) * clampf(_last_vy / 400.0, 0.4, 1.0))  # landing squash
	if state == &"jump" and _last_state != &"jump":
		juice.punch(Vector2(-0.12, 0.16))  # take-off stretch
	if state == &"hurt" and _last_state != &"hurt":
		juice.shake(0.18)
		juice.punch(Vector2(0.1, -0.08))
	var hit_on := state == &"attack" and player.hitbox.monitoring
	if hit_on and not _hit_seen:
		juice.punch(Vector2(0.1, -0.07))  # weight of the blow
	_hit_seen = hit_on
	var ghosts := state == &"dash" or (state == &"attack" and absf(player.velocity.x) > 70.0) \
		or (state == &"castskill" and absf(player.velocity.x) > 150.0)
	var mood: StringName = state
	if state == &"run" and absf(player.velocity.x) < 5.0:
		mood = &"idle"
	juice.update(delta, mood, player.velocity, player.facing, ghosts, player.get_parent())
	_was_on_floor = on_floor
	_last_vy = player.velocity.y
	_last_state = state


## Animation names (first existing one is used), see docs/ART_GUIDE.md.
func animation_candidates() -> Array:
	var sm := player.state_machine
	var state := sm.get_current_name()
	var w := player.current_weapon()
	var wname: String = WEAPON_NAMES[clampi(w.weapon_type, 0, 7)] if w else "longsword"
	match state:
		&"attack":
			var n := maxi(player.combo_step, 1)
			return ["attack_%s_%d" % [wname, n], "attack_%s" % wname, "attack_%d" % n, "attack", "idle"]
		&"castskill":
			var cast_state = sm.current_state
			var s: SkillData = cast_state.get("skill") if cast_state else null
			if s == null:
				return ["cast", "idle"]
			return ["cast_" + String(s.id), "cast_ultimate" if s.is_ultimate else "cast", "cast", "idle"]
		&"parrywhiff":
			return ["parry_whiff", "parry", "idle"]
		&"block":
			return ["block_%s" % wname, "block", "idle"]
		&"idle", &"run", &"jump", &"fall", &"crouch", &"dash", &"parry", &"hurt", &"stunned", &"dead":
			return [String(state), "idle"] if state != &"dead" else ["dead", "hurt", "idle"]
	return ["idle"]


func _update_sprite() -> void:
	var length := 0.0
	if player.state_machine.is_in(&"attack"):
		length = float(player.state_machine.current_state.get("_duration"))
		if player.combo_step != _combo_seen:
			_combo_seen = player.combo_step
			sprite.restart()
	else:
		_combo_seen = -1
	sprite.flip_h = player.facing < 0
	sprite.modulate = _tint()
	sprite.play_first(animation_candidates(), length)


## Poison green, chill blue, frozen icy white.
func _tint() -> Color:
	var se := player.status_effects
	if se.has_effect(&"frozen"):
		return Color("bfeaff")
	if se.has_effect(&"chill"):
		return Color.WHITE.lerp(Color("9fd8ff"), 0.25 * se.get_stacks(&"chill"))
	if se.is_poisoned():
		return Color("9cffa0")
	return Color.WHITE


## Ice block around a frozen player, frost specks when chilled.
func _draw_frost() -> void:
	var size := Player.CROUCH_SIZE if player.is_crouching else Player.STAND_SIZE
	var se := player.status_effects
	if se.has_effect(&"frozen"):
		var r := Rect2(Vector2(-size.x / 2.0 - 4, -size.y - 4), size + Vector2(8, 4))
		draw_rect(r, Color(0.7, 0.9, 1.0, 0.45))
		draw_rect(r, Color(0.9, 0.97, 1.0, 0.9), false, 1.0)
		draw_line(r.position + Vector2(3, 3), r.position + Vector2(7, 10), Color(1, 1, 1, 0.8), 1.0)
	elif se.has_effect(&"chill"):
		for i in se.get_stacks(&"chill") * 2:
			var p := Vector2(sin(i * 2.3 + Time.get_ticks_msec() * 0.002) * 7.0, -size.y * (0.2 + 0.13 * i))
			draw_rect(Rect2(p, Vector2(2, 2)), Color("dff4ff"))


func _draw() -> void:
	if sprite and sprite.visible:
		_draw_overlays()
		_draw_frost()
		return
	var sm := player.state_machine
	var f := float(player.facing)
	var size := Player.CROUCH_SIZE if player.is_crouching else Player.STAND_SIZE
	var body_color := BODY
	if player.status_effects.is_poisoned():
		body_color = Color("7ad86a")
	if sm.is_in(&"hurt"):
		body_color = HURT
	elif sm.is_in(&"stunned"):
		body_color = STUN
	elif sm.is_in(&"dead"):
		body_color = Color(0.35, 0.35, 0.4)
	elif sm.is_in(&"dash"):
		body_color = BODY.lightened(0.4)
		# Afterimage
		draw_rect(Rect2(Vector2(-size.x / 2.0 - player.velocity.x * 0.03, -size.y), size), Color(BODY, 0.3))

	# Body + head
	draw_rect(Rect2(Vector2(-size.x / 2.0, -size.y), size), body_color)
	draw_rect(Rect2(Vector2(-size.x / 2.0, -size.y), Vector2(size.x, 7)), SKIN)
	draw_rect(Rect2(Vector2(f * 2.0 - 1.0, -size.y + 2), Vector2(2, 2)), Color.BLACK)  # eye
	draw_rect(Rect2(Vector2(-size.x / 2.0, -4), Vector2(size.x, 4)), BODY_DARK)  # legs

	var weapon := player.current_weapon()
	var hand := Vector2(f * size.x / 2.0, -size.y * 0.45)

	# Shield
	if weapon and weapon.can_block:
		var blocking := sm.is_in(&"block")
		var shield_pos := hand + Vector2(f * (3.0 if blocking else 0.0), -6)
		draw_rect(Rect2(shield_pos - Vector2(2, 0), Vector2(4, 12 if blocking else 9)), SHIELD.lightened(0.2) if blocking else SHIELD)

	# Weapon / swing
	if sm.is_in(&"attack") and player.hitbox.monitoring:
		var shape: RectangleShape2D = player.hitbox.get_node("Shape").shape
		var center: Vector2 = player.hitbox.get_node("Shape").position * Vector2(f, 1)
		draw_rect(Rect2(center - shape.size / 2.0, shape.size), Color(BLADE, 0.55))
	elif weapon and not weapon.can_block:
		WeaponIcon.draw(self, weapon.weapon_type, hand + Vector2(f * 3.0, -2.0), 0.6)
	elif weapon:
		draw_line(hand, hand + Vector2(f * 10.0, -6.0), BLADE, 2.0)

	_draw_overlays()
	_draw_frost()


## Parry flash / stun stars (also drawn over the artist sprites).
func _draw_overlays() -> void:
	var sm := player.state_machine
	var f := float(player.facing)
	var size := Player.CROUCH_SIZE if player.is_crouching else Player.STAND_SIZE
	if sm.is_in(&"parry"):
		var start := -PI / 2.0 if f > 0 else PI / 2.0
		draw_arc(Vector2(f * 8.0, -size.y / 2.0), 12.0, start, start + PI, 12, PARRY, 2.0)
	elif sm.is_in(&"parrywhiff"):
		draw_string(ThemeDB.fallback_font, Vector2(-4, -size.y - 4), "?", HORIZONTAL_ALIGNMENT_CENTER, -1, 10, PARRY)

	if sm.is_in(&"stunned"):
		draw_string(ThemeDB.fallback_font, Vector2(-8, -size.y - 4), "***", HORIZONTAL_ALIGNMENT_CENTER, -1, 10, STUN)
