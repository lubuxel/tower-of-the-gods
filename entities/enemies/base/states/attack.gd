extends EnemyState
## Runs one EnemyAttackData: wind-up -> active -> recovery.
## msg: { "attack": EnemyAttackData }

var a: EnemyAttackData
var _timer := 0.0
var _left_ground := false
var _spawned := false
var _dive := Vector2.ZERO
var _trail_x := 0.0


func enter(msg: Dictionary = {}) -> void:
	a = msg.attack
	enemy.current_attack = a
	enemy.face_target()
	enemy.configure_hitbox(a)
	enemy.start_cooldown(a)
	enemy.attack_started.emit(a)
	if a.teleport_behind != Vector2.ZERO:
		var t := enemy.get_target()
		if t:
			enemy.global_position = t.global_position + Vector2(-t.facing * a.teleport_behind.x, -a.teleport_behind.y)
			if enemy.test_move(enemy.global_transform, Vector2.ZERO):  # inside a wall: the other side
				enemy.global_position = t.global_position + Vector2(t.facing * a.teleport_behind.x, -a.teleport_behind.y)
			enemy.reset_physics_interpolation()
			enemy.velocity = Vector2.ZERO
			enemy.face_target()
	AudioManager.play_sfx(&"warn", -10.0 if not enemy.is_boss else -6.0)
	_set_phase(Enemy.AttackPhase.WINDUP, a.windup)


func exit() -> void:
	enemy.hitbox.deactivate()
	enemy.attack_phase = Enemy.AttackPhase.NONE


func _set_phase(p: Enemy.AttackPhase, time: float) -> void:
	enemy.attack_phase = p
	_timer = time / maxf(enemy.speed_mult, 0.1)
	match p:
		Enemy.AttackPhase.ACTIVE:
			_spawned = false
			_left_ground = false
			if a.lunge_aimed:
				var t := enemy.get_target()
				_dive = (enemy.aim_point() - enemy.global_position).normalized() if t else Vector2(enemy.facing, 0)
			if a.hitbox_size != Vector2.ZERO:
				enemy.hitbox.activate()
			if a.heal_allies > 0.0:
				enemy.heal_allies(a)
			if a.buff_allies_speed > 0.0:
				enemy.buff_allies(a)
				AudioManager.play_sfx(&"roar", -8.0)
			if a.frost_patch_width > 0.0:
				_ice_patch(enemy.global_position, a.frost_patch_width, true, 6.0)
			if a.shield_allies > 0:
				_shield_allies(a)
			if a.ground_spikes > 0:
				_ground_spikes(a)
			if a.focus_damage > 0.0:
				var f := enemy.get_tree().get_first_node_in_group(&"sacred_flame")
				if f and f.has_method(&"weaken"):
					f.weaken(a.focus_damage)
			if a.call_blizzard:
				for b in enemy.get_tree().get_nodes_in_group(&"arena_blizzard"):
					b.start_now()
			_trail_x = enemy.global_position.x
			if a.summon_scene:
				enemy.summon(a)
			if a.leap:
				_start_leap()
			elif a.spawn_scene:
				enemy.spawn_projectiles(a)
				_spawned = true
		Enemy.AttackPhase.RECOVERY:
			enemy.hitbox.deactivate()


func _start_leap() -> void:
	var t := enemy.get_target()
	var g := enemy.gravity
	var vy := -sqrt(2.0 * g * a.leap_height)
	var air_time := 2.0 * -vy / g
	var dx := (enemy.aim_point().x - enemy.global_position.x) if t else enemy.facing * 100.0
	enemy.velocity = Vector2(dx / air_time, vy)


func physics_update(delta: float) -> void:
	enemy.apply_gravity(delta)
	_timer -= delta
	match enemy.attack_phase:
		Enemy.AttackPhase.WINDUP:
			enemy.brake(delta)
			if _timer <= 0.0:
				_set_phase(Enemy.AttackPhase.ACTIVE, a.active)
		Enemy.AttackPhase.ACTIVE:
			if a.leap:
				if not enemy.is_on_floor():
					_left_ground = true
				elif _left_ground or _timer <= -1.0:
					if not _spawned:
						enemy.spawn_projectiles(a)
						_spawned = true
					enemy.velocity.x = 0.0
					_set_phase(Enemy.AttackPhase.RECOVERY, a.recovery)
			else:
				if a.ice_trail and absf(enemy.global_position.x - _trail_x) >= 24.0 and enemy.is_on_floor():
					_trail_x = enemy.global_position.x
					_ice_patch(enemy.global_position, 30.0, false, 5.0)
				if a.lunge_speed > 0.0 and a.lunge_aimed:
					enemy.velocity = _dive * a.lunge_speed * enemy.speed_mult
				elif a.lunge_speed > 0.0:
					enemy.velocity.x = enemy.facing * a.lunge_speed * enemy.speed_mult
				else:
					enemy.brake(delta)
				if a.wall_stun > 0.0 and enemy.is_on_wall():
					enemy.velocity.x = -enemy.facing * 80.0
					var stun := StatusEffectData.new()
					stun.id = &"wall_stun"
					stun.duration = a.wall_stun
					stun.stuns = true
					enemy.status_effects.apply(stun)
					return
				if _timer <= 0.0:
					_set_phase(Enemy.AttackPhase.RECOVERY, a.recovery)
		Enemy.AttackPhase.RECOVERY:
			enemy.brake(delta)
			if _timer <= 0.0:
				if a.chain and enemy.get_target():
					transition_to(&"attack", {"attack": a.chain})
				else:
					transition_to(&"chase")
	enemy.move_and_slide()


func _ice_patch(at: Vector2, width: float, chilling: bool, life: float) -> void:
	var patch := IcePatch.new()
	patch.width = width
	patch.chilling = chilling
	patch.lifetime = life
	enemy.get_parent().add_child(patch)
	patch.global_position = at


func _shield_allies(a: EnemyAttackData) -> void:
	var allies := enemy.get_allies_in(400.0).filter(func(e: Enemy) -> bool: return e != enemy and e.ice_shield <= 0)
	allies.sort_custom(func(x: Enemy, y: Enemy) -> bool: return x.global_position.distance_to(enemy.global_position) < y.global_position.distance_to(enemy.global_position))
	for i in mini(a.shield_allies, allies.size()):
		allies[i].give_ice_shield(a.shield_hits)


func _ground_spikes(a: EnemyAttackData) -> void:
	var t := enemy.get_target()
	if t == null:
		return
	for i in a.ground_spikes:
		var e := IceEruption.new()
		e.damage = (enemy.stats.damage if enemy.stats else 10.0) * a.damage_mult * enemy.damage_mult
		e.source = enemy
		enemy.get_parent().add_child(e)
		e.global_position = Vector2(t.global_position.x + (i - (a.ground_spikes - 1) / 2.0) * 36.0, t.global_position.y)
		e.snap_to_ground()
