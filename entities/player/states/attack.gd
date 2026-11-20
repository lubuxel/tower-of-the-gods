extends PlayerState
## One swing of the current weapon. Pressing attack again late in the swing
## chains the next combo hit. Dash cancels the swing.

var _elapsed := 0.0
var _duration := 0.0
var _queued := false
var _hit_done := false
var _hit_on := false
var _weapon: WeaponData
var _step: ComboStep
var _active_start := 0.3
var _active_end := 0.6


func enter(_msg: Dictionary = {}) -> void:
	_weapon = player.current_weapon()
	if not _weapon.is_ranged():
		AudioManager.play_sfx(&"swing", -5.0)
	player.stamina.consume(player.get_attack_stamina_cost())
	player.mana.consume(_weapon.mana_cost)
	player.combo_step = player.combo_step % _weapon.combo_damage.size() + 1
	_step = _weapon.combo_step(player.combo_step)
	player.apply_combo_hitbox(_step)
	_active_start = _step.active_start if _step.active_start >= 0.0 else _weapon.active_start
	_active_end = _step.active_end if _step.active_end >= 0.0 else _weapon.active_end
	player.update_facing(player.get_input_x())
	_duration = _weapon.attack_duration * _step.duration_mult / maxf(player.stats.get_stat(Stat.ATTACK_SPEED, 1.0), 0.1)
	_elapsed = 0.0
	_queued = false
	_hit_done = false
	_hit_on = false
	if player.is_on_floor():
		player.velocity.x = player.facing * _weapon.lunge_speed * _step.lunge_mult


func exit() -> void:
	player.hitbox.deactivate()
	player.apply_combo_hitbox(null)
	player.combo_timer = player.combo_reset_time


func physics_update(delta: float) -> void:
	player.apply_gravity(delta, 0.6 if player.velocity.y > 0.0 else 1.0)
	if player.is_on_floor():
		player.brake(delta * 0.5)
	else:
		player.move_horizontal(delta, 0.5, false)
	player.move_and_slide()

	_elapsed += delta
	var t := _elapsed / _duration
	if _weapon.is_ranged():
		if not _hit_done and t >= _weapon.fire_at:
			player.fire_projectile(_step)
			_hit_done = true
	elif not _hit_done and not _hit_on and t >= _active_start:
		player.hitbox.activate()
		_hit_on = true
	if _hit_on and t >= _active_end:
		player.hitbox.deactivate()
		_hit_on = false
		_hit_done = true

	if Input.is_action_just_pressed(&"dash") and player.can_dash():
		transition_to(&"dash")
		return
	if Input.is_action_just_pressed(&"attack") and t >= 0.4:
		_queued = true
	if t >= 1.0:
		if _queued and player.can_attack():
			transition_to(&"attack")
		else:
			to_free_state()
