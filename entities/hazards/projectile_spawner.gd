class_name ProjectileSpawner
extends Node2D
## Fires projectiles at the player during a floor challenge. Reusable for
## arrow traps (floors 1-2) and later bosses/turrets.
##   anchor PLAYER_RELATIVE: spawns at player + offset (arrows "from the left
##   edge of the screen", "from above"...). FIXED: at this node + offset.
##   aim FIXED_DIRECTION: flies along `direction`. AT_PLAYER: aimed at the player.
## A warning marker shows `telegraph_time` before each shot.
## Difficulty: speed x projectile_speed_mult, interval / spawn_count_mult,
## damage x enemy_damage_mult; disabled below `min_difficulty` (0 easy..3 hell).

enum Anchor { FIXED, PLAYER_RELATIVE }
enum Aim { FIXED_DIRECTION, AT_PLAYER }

const DEFAULT_ORDER := 1  # practice / no character = Normal

@export var projectile_scene: PackedScene
@export var anchor: Anchor = Anchor.PLAYER_RELATIVE
@export var offset: Vector2 = Vector2(-330, -12)
## Random +/- added to the offset on each shot.
@export var offset_jitter: Vector2 = Vector2.ZERO
## If set, the y offset is picked from these (e.g. [-5, -17] = jump or crouch).
@export var heights: Array[float] = []
@export var aim: Aim = Aim.FIXED_DIRECTION
@export var direction: Vector2 = Vector2.RIGHT
@export var speed: float = 180.0
@export var gravity: float = 0.0
@export var interval: float = 2.0
@export var interval_jitter: float = 0.4
@export var burst: int = 1
@export var burst_spread_deg: float = 0.0
@export var start_delay: float = 1.0
@export var telegraph_time: float = 0.5
@export var damage: float = 10.0
@export var status_effect: StatusEffectData
@export var can_be_parried: bool = true
## Lowest difficulty order this spawner is active on (0 Easy .. 3 Hell).
@export_range(0, 3) var min_difficulty: int = 0
## Extra speed at the end of the floor (0.3 = +30% when the player is at the far right).
@export var progress_speed_bonus: float = 0.3

var enabled: bool = true
var _timer: float = 0.0
var _telegraph: float = -1.0
var _spawn_pos: Vector2
var _order: int = DEFAULT_ORDER
var _effect: StatusEffectData





func _enter_tree() -> void:
	add_to_group(&"scales_with_difficulty")
	_effect = status_effect


func apply_difficulty(d: DifficultyData) -> void:
	_order = d.order
	speed *= d.projectile_speed_mult
	interval /= maxf(d.spawn_count_mult, 0.1)
	damage *= d.enemy_damage_mult
	if status_effect:
		_effect = status_effect.duplicate()
		_effect.damage_per_tick *= d.enemy_damage_mult
		_effect.duration *= 1.0 + 0.2 * d.order


func is_running() -> bool:
	if not enabled or _order < min_difficulty:
		return false
	var floor := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	return floor != null and floor.phase == BaseFloor.Phase.CHALLENGE and floor.get_elapsed() >= start_delay


func _physics_process(delta: float) -> void:
	if not is_running():
		_telegraph = -1.0
		_timer = randf_range(0.0, interval)
		queue_redraw()
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.health.is_dead:
		return
	_timer -= delta
	if _telegraph < 0.0 and _timer <= telegraph_time:
		_telegraph = telegraph_time
		_spawn_pos = _pick_spawn(player)
	if _telegraph >= 0.0:
		_telegraph -= delta
		if _timer <= 0.0:
			_fire(player)
			_telegraph = -1.0
			_timer = interval + randf_range(-interval_jitter, interval_jitter)
	queue_redraw()


func _pick_spawn(player: Player) -> Vector2:
	var base := player.global_position if anchor == Anchor.PLAYER_RELATIVE else global_position
	var off := offset + Vector2(randf_range(-offset_jitter.x, offset_jitter.x), randf_range(-offset_jitter.y, offset_jitter.y))
	if not heights.is_empty():
		off.y = heights.pick_random()
	return base + off


func _fire(player: Player) -> void:
	var dir := direction.normalized()
	if aim == Aim.AT_PLAYER:
		dir = (player.global_position + Vector2(0, -11) - _spawn_pos).normalized()
	var spd := speed * (1.0 + progress_speed_bonus * _progress())
	AudioManager.play_sfx(&"shoot", -12.0)
	for i in burst:
		var angle := 0.0 if burst <= 1 else deg_to_rad(lerpf(-burst_spread_deg / 2.0, burst_spread_deg / 2.0, float(i) / (burst - 1)))
		var proj := projectile_scene.instantiate() as Projectile
		var info := DamageInfo.create(damage, self)
		info.can_be_parried = can_be_parried
		info.ignores_dodge = true  # trap arrows: dashing through doesn't help
		if _effect:
			info.status_effects = [_effect]
		proj.setup(self, info, dir.rotated(angle) * spd, gravity, 1, 8)
		proj.position = _spawn_pos
		get_parent().add_child(proj)


func _progress() -> float:
	var floor := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	return floor.get_progress() if floor else 0.0


func _draw() -> void:
	if _telegraph < 0.0:
		return
	# Warning marker at the spawn point, kept inside the visible screen.
	var xf := get_viewport().get_canvas_transform()
	var view := Rect2(xf.affine_inverse() * Vector2.ZERO, get_viewport_rect().size / xf.get_scale())
	var p := _spawn_pos.clamp(view.position + Vector2(8, 8), view.end - Vector2(8, 8))
	var local := p - global_position
	var blink := int(_telegraph * 12.0) % 2 == 0
	var color := Color("ffd36b") if can_be_parried else Color("ff4a4a")
	if _effect:
		color = Color("7aff6a")
	draw_circle(local, 6.0, Color(color, 0.85 if blink else 0.4))
	draw_string(ThemeDB.fallback_font, local + Vector2(-2, 4), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.BLACK)
