class_name Enemy
extends CharacterBody2D
## Base for every fighting enemy (Ogre, goblins, bosses). Behaviour lives in
## the StateMachine states under base/states/; attacks are EnemyAttackData.
## Needs children: HealthComponent, StatusEffectComponent, HurtboxComponent,
## AttackPivot/HitboxComponent/Shape, StateMachine, Visual.

signal attack_started(attack: EnemyAttackData)

enum AttackPhase { NONE, WINDUP, ACTIVE, RECOVERY }

@export var stats: EnemyStats
@export var attacks: Array[EnemyAttackData] = []
@export var is_boss: bool = false
## Small enemies get interrupted when hit; big ones don't.
@export var flinch_on_hit: bool = false
@export var gravity: float = 980.0
## Visual height (damage numbers, bars, telegraph).
@export var body_height: float = 26.0
@export var display_name_key: String = ""
## Forced right away when the enemy enrages (boss phase change roar...).
@export var rage_attack: EnemyAttackData
## Ranged enemies back away when the player is closer than this (0 = never).
@export var keep_distance: float = 0.0
## Flyers: no gravity, brake on both axes, ranges measured in 2D.
@export var flying: bool = false
## Shield: blocks every hit from the front (not while stunned or attacking).
@export var front_shield: bool = false
## Turns around only after the player stayed behind it this long (s).
@export var turn_delay: float = 0.0
## Goes for the first lit node of this group instead of the player (the
## Sacred Flame): walks / flies to it and aims its attacks at it.
@export var focus_group: StringName = &""

## Hits an ice shield (Frost Shaman) still stops.
var ice_shield := 0
## Wave / summoned enemies: hunt right away, whatever the distance.
var always_aggro := false

## Hits stopped by the shield (for effects / tests).
signal shield_blocked(info: DamageInfo)
var _behind_time := 0.0
var _haste := 1.0
var _haste_time := 0.0

@onready var health: HealthComponent = $HealthComponent
@onready var status_effects: StatusEffectComponent = $StatusEffectComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var attack_pivot: Node2D = $AttackPivot
@onready var hitbox: HitboxComponent = $AttackPivot/HitboxComponent
@onready var hit_shape: CollisionShape2D = $AttackPivot/HitboxComponent/Shape
@onready var state_machine: StateMachine = $StateMachine

var facing: int = -1
var speed_mult: float = 1.0
var damage_mult: float = 1.0
var difficulty_order: int = 1
var enraged: bool = false
var current_attack: EnemyAttackData
var attack_phase: AttackPhase = AttackPhase.NONE
var _cooldowns: Dictionary = {}
var _difficulty: DifficultyData
var _summons: Array[Enemy] = []
var _gold_given: bool = false


func _ready() -> void:
	add_to_group(&"enemy")
	if is_boss:
		add_to_group(&"boss")
	hit_shape.shape = RectangleShape2D.new()
	if stats:
		health.max_value = stats.max_hp
		health.armor = stats.armor
	health.refill()
	hitbox.damage_provider = _make_damage
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	hurtbox.guard = _guard_all
	set_facing(facing)


## Called by the floor with the run's difficulty.
func apply_difficulty(d: DifficultyData) -> void:
	difficulty_order = d.order
	_difficulty = d
	health.max_value = stats.max_hp * d.enemy_hp_mult
	health.refill()
	health.armor = stats.armor * d.enemy_armor_mult
	damage_mult = d.enemy_damage_mult
	speed_mult = d.enemy_speed_mult


func _physics_process(delta: float) -> void:
	for id in _cooldowns.keys():
		_cooldowns[id] = maxf(_cooldowns[id] - delta, 0.0)
	if _haste_time > 0.0:
		_haste_time -= delta
		if _haste_time <= 0.0:
			_haste = 1.0
	if health.is_dead:
		return
	if not enraged and stats and stats.rage_threshold > 0.0 and health.get_ratio() < stats.rage_threshold:
		enraged = true
		speed_mult *= stats.rage_speed_mult
		if is_boss:
			AudioManager.play_sfx(&"roar")
		if rage_attack:
			status_effects.clear()  # the phase change breaks stuns
			state_machine.transition_to(&"attack", {"attack": rage_attack})
	if status_effects.is_stunned() and not state_machine.is_in(&"stunned"):
		state_machine.transition_to(&"stunned")


# --- Helpers for states -------------------------------------------------------

func get_target() -> Player:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	return p if p and not p.health.is_dead else null


## The lit focus node (Sacred Flame) this enemy goes for, or null.
func get_focus() -> Node2D:
	if focus_group == &"":
		return null
	for n in get_tree().get_nodes_in_group(focus_group):
		if n.has_method(&"is_lit") and n.is_lit():
			return n as Node2D
	return null


## Where it walks to / aims at: its focus, else the player.
func aim_point() -> Vector2:
	var f := get_focus()
	if f:
		return f.global_position + Vector2(0, -12)
	var t := get_target()
	return t.global_position + Vector2(0, -11) if t else global_position


func distance_to_target() -> float:
	var t := get_target()
	if t == null:
		return INF
	var p := aim_point() + Vector2(0, 11)
	if flying:
		return global_position.distance_to(p + Vector2(0, -12))
	return absf(p.x - global_position.x)


func is_target_in_aggro() -> bool:
	# On a floor, enemies wake up only once the challenge has started.
	var floor := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	if floor and floor.is_ancestor_of(self) and floor.phase != BaseFloor.Phase.CHALLENGE:
		return false
	var t := get_target()
	if t != null and (get_focus() != null or always_aggro):
		return true
	return t != null and global_position.distance_to(t.global_position) <= (stats.aggro_range if stats else 400.0)


func face_target() -> void:
	var t := get_target()
	if t:
		var d := int(signf(aim_point().x - global_position.x))
		if d != 0 and d != facing and turn_delay > 0.0:
			# slow to turn: the player can slip behind it
			_behind_time += get_physics_process_delta_time()
			if _behind_time < turn_delay:
				return
		_behind_time = 0.0
		if d != 0:
			set_facing(d)


## True when `pos` is in front of the shield.
func is_in_front(pos: Vector2) -> bool:
	return signf(pos.x - global_position.x) == float(facing)


func _guard_all(info: DamageInfo) -> DamageInfo:
	if ice_shield > 0 and info.type != DamageInfo.Type.TRUE and info.type != DamageInfo.Type.POISON:
		ice_shield -= 1
		shield_blocked.emit(info)
		AudioManager.play_sfx(&"block", -8.0)
		return null
	if front_shield:
		return _shield_guard(info)
	return info


## Frost Shaman: the next `hits` hits are stopped by ice.
func give_ice_shield(hits: int) -> void:
	ice_shield = maxi(ice_shield, hits)


func _shield_guard(info: DamageInfo) -> DamageInfo:
	if info.type == DamageInfo.Type.TRUE or info.type == DamageInfo.Type.POISON:
		return info
	if status_effects.is_stunned() or attack_phase == AttackPhase.ACTIVE or attack_phase == AttackPhase.RECOVERY:
		return info
	var src := info.source as Node2D
	if src == null or not is_in_front(src.global_position):
		return info
	shield_blocked.emit(info)
	AudioManager.play_sfx(&"block", -6.0)
	return null


func set_facing(d: int) -> void:
	facing = d
	attack_pivot.scale.x = d


func get_move_speed() -> float:
	return (stats.move_speed if stats else 80.0) * speed_mult * _haste


## Howl: allies nearby (and itself) run faster for a while.
func buff_allies(a: EnemyAttackData) -> void:
	for e in get_allies_in(a.heal_radius):
		e._haste = maxf(e._haste, a.buff_allies_speed)
		e._haste_time = a.buff_time


func is_hasted() -> bool:
	return _haste_time > 0.0


func apply_gravity(delta: float) -> void:
	if flying and not health.is_dead:
		return
	velocity.y = minf(velocity.y + gravity * delta, 600.0)


func brake(delta: float, rate: float = 900.0) -> void:
	velocity.x = move_toward(velocity.x, 0.0, rate * delta)
	if flying and not health.is_dead:
		velocity.y = move_toward(velocity.y, 0.0, rate * delta)


## Picks a usable attack for the current distance (weighted), or null.
func choose_attack() -> EnemyAttackData:
	var dist := distance_to_target()
	var options: Array[EnemyAttackData] = []
	var total := 0.0
	for a in attacks:
		if _cooldowns.get(a.id, 0.0) > 0.0 or a.min_difficulty > difficulty_order or a.max_difficulty < difficulty_order:
			continue
		if a.rage_only and not enraged:
			continue
		if dist < a.min_range or dist > a.max_range:
			continue
		if a.heal_allies > 0.0 and not has_injured_ally(a.heal_radius):
			continue
		if a.summon_scene and get_summons().size() >= a.summon_max:
			continue
		options.append(a)
		total += a.weight
	if options.is_empty():
		return null
	var r := randf() * total
	for a in options:
		r -= a.weight
		if r <= 0.0:
			return a
	return options[-1]


func get_allies_in(radius: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for n in get_tree().get_nodes_in_group(&"enemy"):
		var e := n as Enemy
		if e and not e.health.is_dead and e.global_position.distance_to(global_position) <= radius:
			out.append(e)
	return out


func has_injured_ally(radius: float) -> bool:
	for e in get_allies_in(radius):
		if e.health.get_ratio() < 0.95:
			return true
	return false


func heal_allies(a: EnemyAttackData) -> void:
	for e in get_allies_in(a.heal_radius):
		var amount := e.health.max_value * a.heal_allies
		e.health.heal(amount)
		DamageNumber.spawn(e.get_parent(), e.global_position + Vector2(0, -e.get_height() - 8), amount, false, Color("7ad86a"))


func get_summons() -> Array[Enemy]:
	_summons = _summons.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and not e.health.is_dead)
	return _summons


func summon(a: EnemyAttackData) -> void:
	for i in a.summon_count:
		var e := a.summon_scene.instantiate() as Enemy
		var side := 1 if i % 2 == 0 else -1
		e.position = global_position + Vector2(side * (30 + 16 * (i / 2)), -10)
		get_parent().add_child(e)
		e.set_facing(side)
		if _difficulty:
			e.apply_difficulty(_difficulty)
		_summons.append(e)


func start_cooldown(a: EnemyAttackData) -> void:
	_cooldowns[a.id] = a.cooldown * (stats.rage_cooldown_mult if enraged and stats else 1.0)


## Shortest range among attacks that are off cooldown (where to walk to).
func preferred_range() -> float:
	var best := INF
	for a in attacks:
		if _cooldowns.get(a.id, 0.0) <= 0.0 and a.min_difficulty <= difficulty_order and a.max_difficulty >= difficulty_order and (not a.rage_only or enraged):
			best = minf(best, a.max_range)
	return 30.0 if best == INF else best * 0.8


func configure_hitbox(a: EnemyAttackData) -> void:
	(hit_shape.shape as RectangleShape2D).size = a.hitbox_size
	hit_shape.position = a.hitbox_offset
	hitbox.knockback_force = a.knockback


func spawn_projectiles(a: EnemyAttackData) -> void:
	if a.spawn_scene == null:
		return
	if a.spawn_at_target:
		_spawn_rain(a)
		return
	_projectile_sound(a.spawn_scene)
	var dirs: Array[int] = [facing]
	if a.spawn_both_sides:
		dirs = [facing, -facing]
	var t := get_target()
	for d in dirs:
		for i in a.spawn_count:
			var proj := a.spawn_scene.instantiate() as Projectile
			var info := DamageInfo.create((stats.damage if stats else 10.0) * a.spawn_damage_mult * damage_mult, self, a.damage_type)
			info.is_ranged = true
			info.can_be_parried = a.can_be_parried
			info.can_be_blocked = a.can_be_blocked
			if a.status_effect:
				info.status_effects = [a.status_effect]
			var pos := global_position + Vector2(a.spawn_offset.x * d, a.spawn_offset.y)
			var dir := Vector2(d, 0)
			if a.spawn_aimed and t:
				dir = (aim_point() - pos).normalized()
			if a.spawn_count > 1:
				dir = dir.rotated(deg_to_rad(lerpf(-a.spawn_spread_deg / 2.0, a.spawn_spread_deg / 2.0, float(i) / (a.spawn_count - 1))))
			proj.setup(self, info, dir * a.spawn_speed, a.spawn_gravity, a.spawn_pierce, 8)
			proj.position = pos
			get_parent().add_child(proj)


## Projectiles falling from above the player, evenly spread with jitter
## (one always right above them).
func _spawn_rain(a: EnemyAttackData) -> void:
	_projectile_sound(a.spawn_scene)
	var t := get_target()
	var center := t.global_position if t else global_position
	for i in a.spawn_count:
		var proj := a.spawn_scene.instantiate() as Projectile
		var info := DamageInfo.create((stats.damage if stats else 10.0) * a.spawn_damage_mult * damage_mult, self, a.damage_type)
		info.is_ranged = true
		info.can_be_parried = a.can_be_parried
		info.can_be_blocked = a.can_be_blocked
		if a.status_effect:
			info.status_effects = [a.status_effect]
		var f := 0.5 if a.spawn_count <= 1 else float(i) / (a.spawn_count - 1)
		var x := center.x + lerpf(-a.spawn_area_width / 2.0, a.spawn_area_width / 2.0, f) + randf_range(-8.0, 8.0)
		if i == a.spawn_count / 2:
			x = center.x  # one drop right on the player: standing still is not safe
		proj.setup(self, info, Vector2(0, a.spawn_speed), a.spawn_gravity, a.spawn_pierce, 8)
		proj.position = Vector2(x, center.y - a.spawn_height - randf_range(0.0, 40.0))
		get_parent().add_child(proj)


## One sound per volley, picked from how the projectile looks.
func _projectile_sound(scene: PackedScene) -> void:
	var p := scene.instantiate() as Projectile
	match p.style:
		Projectile.Style.WAVE:
			AudioManager.play_sfx(&"slam")
			var t := get_target()
			if t and t.global_position.distance_to(global_position) < 360.0:
				t.shake(4.0 if is_boss else 2.0, 0.25)
		Projectile.Style.ORB:
			AudioManager.play_sfx(&"magic", -4.0)
		_:
			AudioManager.play_sfx(&"shoot", -4.0)
	p.free()


func _make_damage(_target: HurtboxComponent) -> DamageInfo:
	var a := current_attack
	var info := DamageInfo.create((stats.damage if stats else 10.0) * (a.damage_mult if a else 1.0) * damage_mult, self, a.damage_type if a else DamageInfo.Type.PHYSICAL)
	if a:
		info.can_be_parried = a.can_be_parried
		info.can_be_blocked = a.can_be_blocked
		if a.status_effect:
			info.status_effects = [a.status_effect]
	return info


func _on_damaged(info: DamageInfo, amount: float) -> void:
	DamageNumber.spawn(get_parent(), global_position + Vector2(0, -get_height() - 8), amount, info.is_crit)
	# a channelled spell breaks when hit (Frost Shaman's storm)
	if current_attack and current_attack.interruptible and attack_phase == AttackPhase.WINDUP and not health.is_dead:
		var stun := StatusEffectData.new()
		stun.id = &"interrupted"
		stun.duration = 0.6
		stun.stuns = true
		status_effects.apply(stun)
	if flinch_on_hit and not health.is_dead and info.type != DamageInfo.Type.POISON and not state_machine.is_in(&"stunned"):
		velocity.x = info.knockback.x * 0.6
		state_machine.transition_to(&"hurt")


func get_height() -> float:
	return body_height


func _on_died() -> void:
	for e in get_summons():  # the brood dies with its master
		e.health.take_damage(DamageInfo.create(e.health.value + 1.0, self, DamageInfo.Type.TRUE))
	hitbox.deactivate()
	hurtbox.enabled = false
	attack_phase = AttackPhase.NONE
	EventBus.entity_killed.emit(self, null)
	state_machine.transition_to(&"dead")
	_give_gold()
	_give_exp()


## EXP for the kill (summons give theirs too). Levels are announced on EventBus.
func _give_exp() -> void:
	var c := GameState.character
	if c == null or stats == null or stats.exp <= 0:
		return
	var gained := c.add_exp(stats.exp)
	DamageNumber.spawn(get_parent(), global_position + Vector2(10, -get_height() - 30), roundi(stats.exp * (c.get_difficulty().exp_mult if c.get_difficulty() else 1.0)), false, Color("8fd0ff"))
	if gained > 0:
		EventBus.level_up.emit(c.level)


func _give_gold() -> void:
	var c := GameState.character
	if _gold_given or c == null or stats == null or stats.gold <= 0:
		return
	_gold_given = true
	var p := get_target()
	var mult := p.stats.get_stat(Stat.GOLD_MULT, 1.0) if p else 1.0
	var amount := int(round(stats.gold * mult))
	c.gold += amount
	AudioManager.play_sfx(&"coin", -4.0)
	DamageNumber.spawn(get_parent(), global_position + Vector2(0, -get_height() - 20), amount, false, Color("ffd36b"))
