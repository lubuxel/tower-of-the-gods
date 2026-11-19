class_name TrainingDummy
extends CharacterBody2D
## Practice target. Attacks on a timer with a visible wind-up so the player
## can practise parry and block. Every Nth attack is unparryable (red).
## Respawns after dying.

enum Phase { IDLE, WINDUP, STRIKE, RECOVER, DEAD }

@export var attacks_enabled: bool = true
@export var attack_interval: float = 2.0
@export var windup_time: float = 0.6
@export var strike_time: float = 0.15
@export var recover_time: float = 0.4
@export var attack_damage: float = 15.0
## Every Nth attack can't be parried (only blocked / dodged). 0 = never.
@export var unparryable_every: int = 3
@export var respawn_time: float = 2.0
## False on real floors: stays dead (counts for kill objectives).
@export var respawns: bool = true
@export var gravity: float = 980.0

@onready var health: HealthComponent = $HealthComponent
@onready var status_effects: StatusEffectComponent = $StatusEffectComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var hitbox: HitboxComponent = $AttackPivot/HitboxComponent
@onready var attack_pivot: Node2D = $AttackPivot

var phase: Phase = Phase.IDLE
var facing: int = -1
var current_unparryable: bool = false
var _timer: float = 0.0
var _attack_count: int = 0


func _ready() -> void:
	add_to_group(&"enemy")
	hitbox.damage_provider = _make_damage
	health.died.connect(_on_died)
	health.damaged.connect(_on_damaged)
	_timer = attack_interval


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, 500.0)
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	move_and_slide()

	_timer -= delta
	if phase == Phase.DEAD:
		if respawns and _timer <= 0.0:
			_respawn()
		return
	if status_effects.is_stunned():
		_cancel_attack()
		return
	if not attacks_enabled:
		return

	match phase:
		Phase.IDLE:
			_face_player()
			if _timer <= 0.0:
				_attack_count += 1
				current_unparryable = unparryable_every > 0 and _attack_count % unparryable_every == 0
				_set_phase(Phase.WINDUP, windup_time)
		Phase.WINDUP:
			if _timer <= 0.0:
				hitbox.activate()
				_set_phase(Phase.STRIKE, strike_time)
		Phase.STRIKE:
			if _timer <= 0.0:
				hitbox.deactivate()
				_set_phase(Phase.RECOVER, recover_time)
		Phase.RECOVER:
			if _timer <= 0.0:
				_set_phase(Phase.IDLE, attack_interval)


## Called by the floor with the run's difficulty.
func apply_difficulty(d: DifficultyData) -> void:
	health.max_value *= d.enemy_hp_mult
	health.refill()
	health.armor *= d.enemy_armor_mult
	attack_damage *= d.enemy_damage_mult
	attack_interval /= d.enemy_speed_mult
	windup_time /= d.enemy_speed_mult


func _make_damage(_target: HurtboxComponent) -> DamageInfo:
	var info := DamageInfo.create(attack_damage, self)
	info.can_be_parried = not current_unparryable
	return info


func _face_player() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player:
		var dir := int(signf(player.global_position.x - global_position.x))
		if dir != 0:
			facing = dir
			attack_pivot.scale.x = facing


func _set_phase(p: Phase, time: float) -> void:
	phase = p
	_timer = time


func _cancel_attack() -> void:
	hitbox.deactivate()
	if phase != Phase.IDLE:
		_set_phase(Phase.IDLE, attack_interval * 0.5)


func _on_damaged(info: DamageInfo, amount: float) -> void:
	DamageNumber.spawn(get_parent(), global_position + Vector2(0, -34), amount, info.is_crit)
	velocity.x = info.knockback.x * 0.5


func _on_died() -> void:
	_cancel_attack()
	status_effects.clear()
	hurtbox.enabled = false
	_set_phase(Phase.DEAD, respawn_time)


func _respawn() -> void:
	health.revive()
	hurtbox.enabled = true
	_set_phase(Phase.IDLE, attack_interval)
