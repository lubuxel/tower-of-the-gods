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
	set_facing(facing)


## Called by the floor with the run's difficulty.
func apply_difficulty(d: DifficultyData) -> void:
	difficulty_order = d.order
	health.max_value = stats.max_hp * d.enemy_hp_mult
	health.refill()
	health.armor = stats.armor * d.enemy_armor_mult
	damage_mult = d.enemy_damage_mult
	speed_mult = d.enemy_speed_mult


func _physics_process(delta: float) -> void:
	for id in _cooldowns.keys():
		_cooldowns[id] = maxf(_cooldowns[id] - delta, 0.0)
	if health.is_dead:
		return
	if not enraged and stats and stats.rage_threshold > 0.0 and health.get_ratio() < stats.rage_threshold:
		enraged = true
		speed_mult *= stats.rage_speed_mult
	if status_effects.is_stunned() and not state_machine.is_in(&"stunned"):
		state_machine.transition_to(&"stunned")


# --- Helpers for states -------------------------------------------------------

func get_target() -> Player:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	return p if p and not p.health.is_dead else null


func distance_to_target() -> float:
	var t := get_target()
	return absf(t.global_position.x - global_position.x) if t else INF


func is_target_in_aggro() -> bool:
	# On a floor, enemies wake up only once the challenge has started.
	var floor := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	if floor and floor.is_ancestor_of(self) and floor.phase != BaseFloor.Phase.CHALLENGE:
		return false
	var t := get_target()
	return t != null and global_position.distance_to(t.global_position) <= (stats.aggro_range if stats else 400.0)


func face_target() -> void:
	var t := get_target()
	if t:
		var d := int(signf(t.global_position.x - global_position.x))
		if d != 0:
			set_facing(d)


func set_facing(d: int) -> void:
	facing = d
	attack_pivot.scale.x = d


func get_move_speed() -> float:
	return (stats.move_speed if stats else 80.0) * speed_mult


func apply_gravity(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, 600.0)


func brake(delta: float, rate: float = 900.0) -> void:
	velocity.x = move_toward(velocity.x, 0.0, rate * delta)


## Picks a usable attack for the current distance (weighted), or null.
func choose_attack() -> EnemyAttackData:
	var dist := distance_to_target()
	var options: Array[EnemyAttackData] = []
	var total := 0.0
	for a in attacks:
		if _cooldowns.get(a.id, 0.0) > 0.0 or a.min_difficulty > difficulty_order:
			continue
		if a.rage_only and not enraged:
			continue
		if dist < a.min_range or dist > a.max_range:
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


func start_cooldown(a: EnemyAttackData) -> void:
	_cooldowns[a.id] = a.cooldown * (stats.rage_cooldown_mult if enraged and stats else 1.0)


## Shortest range among attacks that are off cooldown (where to walk to).
func preferred_range() -> float:
	var best := INF
	for a in attacks:
		if _cooldowns.get(a.id, 0.0) <= 0.0 and a.min_difficulty <= difficulty_order and (not a.rage_only or enraged):
			best = minf(best, a.max_range)
	return 30.0 if best == INF else best * 0.8


func configure_hitbox(a: EnemyAttackData) -> void:
	(hit_shape.shape as RectangleShape2D).size = a.hitbox_size
	hit_shape.position = a.hitbox_offset
	hitbox.knockback_force = a.knockback


func spawn_projectiles(a: EnemyAttackData) -> void:
	if a.spawn_scene == null:
		return
	var dirs: Array[int] = [facing]
	if a.spawn_both_sides:
		dirs = [facing, -facing]
	var t := get_target()
	for d in dirs:
		for i in a.spawn_count:
			var proj := a.spawn_scene.instantiate() as Projectile
			var info := DamageInfo.create((stats.damage if stats else 10.0) * a.spawn_damage_mult * damage_mult, self)
			info.can_be_parried = a.can_be_parried
			info.can_be_blocked = a.can_be_blocked
			if a.status_effect:
				info.status_effects = [a.status_effect]
			var pos := global_position + Vector2(a.spawn_offset.x * d, a.spawn_offset.y)
			var dir := Vector2(d, 0)
			if a.spawn_aimed and t:
				dir = (t.global_position + Vector2(0, -11) - pos).normalized()
			if a.spawn_count > 1:
				dir = dir.rotated(deg_to_rad(lerpf(-a.spawn_spread_deg / 2.0, a.spawn_spread_deg / 2.0, float(i) / (a.spawn_count - 1))))
			proj.setup(self, info, dir * a.spawn_speed, a.spawn_gravity, a.spawn_pierce, 8)
			proj.position = pos
			get_parent().add_child(proj)


func _make_damage(_target: HurtboxComponent) -> DamageInfo:
	var a := current_attack
	var info := DamageInfo.create((stats.damage if stats else 10.0) * (a.damage_mult if a else 1.0) * damage_mult, self)
	if a:
		info.can_be_parried = a.can_be_parried
		info.can_be_blocked = a.can_be_blocked
		if a.status_effect:
			info.status_effects = [a.status_effect]
	return info


func _on_damaged(info: DamageInfo, amount: float) -> void:
	DamageNumber.spawn(get_parent(), global_position + Vector2(0, -get_height() - 8), amount, info.is_crit)
	if flinch_on_hit and not health.is_dead and info.type != DamageInfo.Type.POISON and not state_machine.is_in(&"stunned"):
		velocity.x = info.knockback.x * 0.6
		state_machine.transition_to(&"hurt")


func get_height() -> float:
	return body_height


func _on_died() -> void:
	hitbox.deactivate()
	hurtbox.enabled = false
	attack_phase = AttackPhase.NONE
	state_machine.transition_to(&"dead")
	_give_gold()


func _give_gold() -> void:
	var c := GameState.character
	if _gold_given or c == null or stats == null or stats.gold <= 0:
		return
	_gold_given = true
	var p := get_target()
	var mult := p.stats.get_stat(Stat.GOLD_MULT, 1.0) if p else 1.0
	var amount := int(round(stats.gold * mult))
	c.gold += amount
	DamageNumber.spawn(get_parent(), global_position + Vector2(0, -get_height() - 20), amount, false, Color("ffd36b"))
