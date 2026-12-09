extends EnemyState
## The Frost Giant's fight, one move at a time (wind-up -> active -> recover).
## Phase 1, on the throne (it never moves): hand slam (hit the hand), ice
## breath (hide behind a pillar base), conjured boulders (parry them back),
## icefall, frost wave from the armrest (jump it), wolves.
## Phase 2, on the floor (it walks at you): club sweep (parry!), stomp (jump
## the wave; icicles fall), charge (jump / dash through), breath, boulders.
## Phase 3, the night: breath at a lit brazier (stand in front and block),
## club, charge, icefall; below 15% the ultimate storm - only safe by a lit
## brazier. Hell: Ice Prison (frozen in place, then a hand / club comes down).

const CLUB := preload("res://data/enemies/frost_giant/giant_club.tres")
const STOMP := preload("res://data/enemies/frost_giant/giant_stomp.tres")
const CHARGE := preload("res://data/enemies/frost_giant/giant_charge.tres")
const WOLF := preload("res://entities/enemies/snow_wolf/snow_wolf.tscn")
## How far it walks on the floor (feet x).
const WALK_MIN := 330.0
const WALK_MAX := 745.0
const CHARGE_SPEED := 330.0

## Wolves called from the throne: [packs, size] per difficulty.
const WOLF_PACKS := [[0, 0], [1, 2], [2, 2], [2, 3]]
## Seconds of warning before the ultimate lands (0 = no ultimate).
const ULT_WARN := [0.0, 5.0, 4.0, 3.0]

var giant: FrostGiant:
	get: return enemy as FrostGiant

var act: StringName = &""
var step := 0  # 0 wind-up, 1 active, 2 recover
var _timer := 0.0
var _gap := 1.5
var _target := Vector2.ZERO
var _tick := 0.0
var _wolves: Array[Enemy] = []
var _packs_called := 0
var _last := &""


func enter(_msg: Dictionary = {}) -> void:
	_gap = 1.2


func _ground_y(x: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, -50), Vector2(x, 420), 1)
	var hit := giant.get_world_2d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else 320.0


func _speed() -> float:
	return maxf(giant.speed_mult, 0.3)


func physics_update(delta: float) -> void:
	enemy.velocity = Vector2.ZERO
	var p := giant.get_target()
	if p == null:
		return
	if giant.is_rising():
		_cancel()
		return
	if giant.is_kneeling():
		_cancel()
		giant.set_anim(&"kneel")
		return
	if act == &"":
		if giant.phase == 1:
			giant.set_anim(&"idle")
		else:
			_walk(p, delta)
		_gap -= delta * _speed()
		if _gap <= 0.0:
			_choose(p)
		return
	_timer -= delta * _speed()
	_run(p, delta)
	if _timer <= 0.0:
		step += 1
		if step > 2:
			_finish()
		else:
			_begin_step(p)


## On the floor between moves: turn to the player, walk closer.
func _walk(p: Player, delta: float) -> void:
	var dx := p.global_position.x - giant.global_position.x
	if absf(dx) > 24.0:
		giant.set_facing(int(signf(dx)))
	if absf(dx) > 150.0:
		giant.set_anim(&"walk")
		_move(signf(dx) * giant.walk_speed * _speed(), delta)
	else:
		giant.set_anim(&"idle")


func _move(vx: float, delta: float) -> void:
	var x := clampf(giant.global_position.x + vx * delta, WALK_MIN, WALK_MAX)
	giant.global_position.x = x


func _cancel() -> void:
	if act != &"":
		giant.hitbox.deactivate()
		giant.attack_phase = Enemy.AttackPhase.NONE
		act = &""
		_gap = 1.0


func _finish() -> void:
	giant.attack_phase = Enemy.AttackPhase.NONE
	giant.hitbox.deactivate()
	_last = act
	act = &""
	_gap = [1.6, 1.3, 1.1, 0.9][clampi(giant.difficulty_order, 0, 3)]


func _choose(p: Player) -> void:
	var options := []  # [name, weight]
	var dist := absf(p.global_position.x - giant.global_position.x)
	var hand_free := giant.hands.any(func(h: GiantHand) -> bool: return not h.broken and not h.is_busy())
	var order := giant.difficulty_order
	match giant.phase:
		1:
			if hand_free:
				options.append([&"slam", 2.5])
			options.append([&"breath", 1.2])
			options.append([&"boulder", 2.0])
			options.append([&"icefall", 1.3])
			options.append([&"wave", 1.5])
			var packs: int = WOLF_PACKS[clampi(order, 0, 3)][0]
			_wolves = _wolves.filter(func(w: Enemy) -> bool: return is_instance_valid(w) and not w.health.is_dead)
			if _packs_called < packs and _wolves.is_empty() and giant.health.get_ratio() < 0.75:
				options.append([&"howl", 4.0])
			if order >= 3 and hand_free and _last != &"prison":
				options.append([&"prison", 0.6])
		2:
			if dist < 330.0:
				options.append([&"club", 3.0])
			options.append([&"stomp", 1.5])
			options.append([&"breath", 1.0])
			options.append([&"boulder", 1.2])
			if dist > 140.0:
				options.append([&"charge", 1.5])
		3:
			var ult_warn: float = ULT_WARN[clampi(order, 0, 3)]
			var ult_max := 2 if order >= 3 else 1
			if ult_warn > 0.0 and giant.ultimates_done < ult_max and giant.health.get_ratio() < (0.15 if giant.ultimates_done == 0 else 0.07):
				options = [[&"ultimate", 1.0]]
			else:
				if dist < 330.0:
					options.append([&"club", 2.5])
				options.append([&"breath", 2.0])
				options.append([&"icefall", 1.5])
				options.append([&"stomp", 1.0])
				if dist > 140.0:
					options.append([&"charge", 1.2])
				if order >= 3 and _last != &"prison":
					options.append([&"prison", 0.8])
	var total := 0.0
	for o in options:
		if o[0] == _last and options.size() > 1:
			o[1] *= 0.35  # rarely the same move twice
		total += o[1]
	var r := randf() * total
	for o in options:
		r -= o[1]
		if r <= 0.0:
			start(o[0], p)
			return


## Starts a move right away (also used by tests).
func start(a: StringName, p: Player = null) -> void:
	if p == null:
		p = giant.get_target()
	act = a
	step = 0
	_begin_step(p)


func _begin_step(p: Player) -> void:
	var g := giant
	match act:
		&"club":
			match step:
				0:
					_timer = 0.9
					_face(p)
					g.current_attack = CLUB
					g.configure_hitbox(CLUB)
					g.attack_phase = Enemy.AttackPhase.WINDUP
					g.set_anim(&"raise")
					AudioManager.play_sfx(&"warn", -6.0)
				1:
					_timer = 0.3
					g.attack_phase = Enemy.AttackPhase.ACTIVE
					g.hitbox.activate()
					g.set_anim(&"swing")
				2:
					_timer = 0.7
					g.attack_phase = Enemy.AttackPhase.RECOVERY
					g.hitbox.deactivate()
		&"stomp":
			match step:
				0:
					_timer = 0.8
					_face(p)
					g.current_attack = STOMP
					g.attack_phase = Enemy.AttackPhase.WINDUP
					g.set_anim(&"lift")
					AudioManager.play_sfx(&"warn", -6.0)
				1:
					_timer = 0.2
					g.attack_phase = Enemy.AttackPhase.ACTIVE
					g.set_anim(&"stomp")
					g.spawn_projectiles(STOMP)
					FxSprite.play(g.get_parent(), "res://art/boss/frost_giant/fx_stomp.png", 4, g.global_position + g.faced(Vector2(-30, 6)), 0.55, 12.0)
					p.shake(6.0, 0.35)
					_drop_icicles(p)
				2:
					_timer = 0.8
					g.attack_phase = Enemy.AttackPhase.RECOVERY
		&"breath":
			match step:
				0:
					_timer = 1.0
					_tick = 0.0
					g.current_attack = null
					g.attack_phase = Enemy.AttackPhase.WINDUP
					_face(p)
					g.set_anim(&"roar")
					_target = _breath_target()
					AudioManager.play_sfx(&"roar", -6.0)
				1:
					_timer = 1.2
					g.attack_phase = Enemy.AttackPhase.ACTIVE
					var mouth := Vector2(-6, -118) if g.phase == 1 else Vector2(-6, -104)
					var fx := FxSprite.play(g.get_parent(), "res://art/boss/frost_giant/fx_breath.png", 4, g.global_position + g.faced(mouth), 1.45, 3.4, g.facing < 0, Vector2(0.12, 0.6))
					fx.lifetime = 1.2
					fx.loop = false
				2:
					_timer = 0.6
					g.attack_phase = Enemy.AttackPhase.RECOVERY
		&"slam":
			match step:
				0:
					_timer = 0.3
					g.attack_phase = Enemy.AttackPhase.NONE
					g.set_anim(&"cast")
					var hand: GiantHand = null
					for h in g.hands:
						if not h.broken and not h.is_busy():
							hand = h
							break
					if hand:
						hand.damage = (g.stats.damage if g.stats else 14.0) * 1.3 * g.damage_mult
						hand.warn = 0.9 / _speed()
						var x := clampf(p.global_position.x, 255.0, g.global_position.x - 60.0)
						hand.slam_at(x, _ground_y(x))
				1:
					_timer = 1.0
				2:
					_timer = 0.3
		&"boulder":
			match step:
				0:
					_timer = 0.7
					g.attack_phase = Enemy.AttackPhase.WINDUP
					g.current_attack = null
					_face(p)
					g.set_anim(&"cast" if g.phase == 1 else &"lift")
				1:
					_timer = 0.2
					g.attack_phase = Enemy.AttackPhase.NONE
					if g.phase != 1:
						g.set_anim(&"throw")
					var b := BoulderShot.new()
					b.giant = g
					b.damage = (g.stats.damage if g.stats else 14.0) * 1.2 * g.damage_mult
					# from the throne it is conjured at the heart; on the floor, thrown
					b.from = g.global_position + g.faced(Vector2(-40, -95) if g.phase == 1 else Vector2(-50, -125))
					b.to = p.global_position + Vector2(0, -12)
					b.flight = 1.1 / _speed()
					g.get_parent().add_child(b)
				2:
					_timer = 0.6
		&"wave":
			# a fist on the armrest: a frost wave runs along the floor
			match step:
				0:
					_timer = 0.8
					g.current_attack = STOMP
					g.attack_phase = Enemy.AttackPhase.WINDUP
					g.set_anim(&"cast")
					AudioManager.play_sfx(&"warn", -6.0)
				1:
					_timer = 0.2
					g.attack_phase = Enemy.AttackPhase.ACTIVE
					_frost_wave(Vector2(minf(g.global_position.x - 70.0, 735.0), _ground_y(735.0)))
					p.shake(5.0, 0.3)
				2:
					_timer = 0.8
					g.attack_phase = Enemy.AttackPhase.RECOVERY
		&"charge":
			# shoulder first across the hall: jump over or dash through
			match step:
				0:
					_timer = 0.7
					_face(p)
					g.current_attack = CHARGE
					g.configure_hitbox(CHARGE)
					g.attack_phase = Enemy.AttackPhase.WINDUP
					g.set_anim(&"lift")
					AudioManager.play_sfx(&"warn", -6.0)
				1:
					_timer = 0.9
					g.attack_phase = Enemy.AttackPhase.ACTIVE
					g.hitbox.activate()
					g.set_anim(&"charge")
					AudioManager.play_sfx(&"roar", -4.0)
				2:
					_timer = 0.8
					g.attack_phase = Enemy.AttackPhase.RECOVERY
					g.hitbox.deactivate()
					g.set_anim(&"idle")
		&"howl":
			match step:
				0:
					_timer = 1.0
					g.set_anim(&"roar")
					AudioManager.play_sfx(&"roar", 0.0)
				1:
					_timer = 0.2
					_call_wolves()
				2:
					_timer = 0.5
		&"icefall":
			match step:
				0:
					_timer = 0.6
					g.set_anim(&"roar")
					for i in 3:
						var x := clampf(p.global_position.x + (i - 1) * 44.0, 255.0, 760.0)
						FxSprite.play(g.get_parent(), "res://art/boss/frost_giant/fx_icefall.png", 4, Vector2(x, _ground_y(x) + 4), 0.22, 4.0)
						_spawn_icicle(Vector2(x, 70), 0.75)
				1:
					_timer = 0.2
				2:
					_timer = 0.6
		&"ultimate":
			match step:
				0:
					var warn_s: float = ULT_WARN[clampi(giant.difficulty_order, 0, 3)]
					_timer = warn_s * _speed()  # real seconds
					g.set_anim(&"roar")
					g.attack_phase = Enemy.AttackPhase.WINDUP
					p.notice.emit(tr("GIANT_ULTIMATE"))
					AudioManager.play_sfx(&"roar", 2.0)
					var fx := FxSprite.play(g.get_parent(), "res://art/boss/frost_giant/fx_ultimate.png", 4, Vector2(g.global_position.x - 290, 330), 2.3, 4.0 / warn_s, false, Vector2(0.5, 1.0))
					fx.tint = Color(1, 1, 1, 0.75)
				1:
					_timer = 0.3
					g.attack_phase = Enemy.AttackPhase.ACTIVE
					g.ultimates_done += 1
					_ultimate_hit(p)
				2:
					_timer = 1.2
					g.attack_phase = Enemy.AttackPhase.RECOVERY
		&"prison":
			match step:
				0:
					_timer = 0.5
					g.set_anim(&"roar")
				1:
					_timer = 1.7
					var cage := StatusEffectData.new()
					cage.id = &"ice_prison"
					cage.display_name_key = "EFFECT_FROZEN"
					cage.duration = 2.6
					cage.stuns = true
					cage.mash_to_break = 0.15
					p.status_effects.apply(cage, g)
					p.status_effects.apply(preload("res://data/status_effects/frozen.tres"), g)
				2:
					_timer = 0.4
					if g.phase != 1:
						_spawn_icicle(Vector2(p.global_position.x, 70), 0.5)
					for h in g.hands:
						if g.phase == 1 and not h.broken and not h.is_busy():
							h.damage = (g.stats.damage if g.stats else 14.0) * 1.6 * g.damage_mult
							h.warn = 0.5
							h.slam_at(p.global_position.x, _ground_y(p.global_position.x))
							break


## Per-frame part of the active moves.
func _run(p: Player, delta: float) -> void:
	if act == &"charge" and step == 1:
		var x0 := giant.global_position.x
		_move(giant.facing * CHARGE_SPEED * _speed(), delta)
		if is_equal_approx(giant.global_position.x, x0):
			_timer = minf(_timer, 0.0)  # hit the end of the hall
			p.shake(5.0, 0.3)
	if act == &"breath" and step == 1:
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.3
			_breath_hit(p)


## Phase 3: the lit brazier farthest from the player (make them run to it).
func _breath_target() -> Vector2:
	if giant.phase != 3:
		return Vector2.ZERO
	var p := giant.get_target()
	var best := Vector2.ZERO
	var best_d := -1.0
	for b in giant.get_tree().get_nodes_in_group(&"brazier"):
		var br := b as Brazier
		if br and br.lit and br.is_inside_tree():
			var d := br.global_position.distance_to(p.global_position) if p else 0.0
			if d > best_d:
				best_d = d
				best = br.global_position
	return best


## The cone: from the mouth the way it faces, `reach` px long. Behind a shelter
## (pillar base) = safe. In phase 3, it puts out its target brazier unless
## the player stands in front of it, blocking.
func _breath_hit(p: Player) -> void:
	var g := giant
	var reach := 480.0
	var dx := (p.global_position.x - g.global_position.x) * g.facing
	var in_cone := dx > 30.0 and dx < reach and p.global_position.y > g.global_position.y - 200.0 + dx * 0.12
	if in_cone and not Shelter.covers(p):
		var info := DamageInfo.create((g.stats.damage if g.stats else 14.0) * 0.35 * g.damage_mult, g, DamageInfo.Type.MAGIC)
		info.can_be_parried = false
		info.status_effects = [preload("res://data/status_effects/chill.tres")]
		p.hurtbox.receive_hit(info)
		p.invuln_timer = 0.0  # every tick counts
	if _target != Vector2.ZERO:
		for b in g.get_tree().get_nodes_in_group(&"brazier"):
			var br := b as Brazier
			if br == null or not br.lit or br.global_position.distance_to(_target) > 4.0:
				continue
			var guarded := p.state_machine.is_in(&"block") and p.global_position.x > br.global_position.x - 10.0 \
				and p.global_position.x < br.global_position.x + 70.0 and absf(p.global_position.y - br.global_position.y) < 60.0
			if not guarded:
				br.extinguish()


func _ultimate_hit(p: Player) -> void:
	var safe := false
	for b in giant.get_tree().get_nodes_in_group(&"brazier"):
		var br := b as Brazier
		if br and br.lit and br.global_position.distance_to(p.global_position) <= br.radius + 10.0:
			safe = true
	giant.get_tree().get_first_node_in_group(&"player").shake(8.0, 0.6)
	if safe:
		return
	var info := DamageInfo.create(p.health.max_value * 0.45, giant, DamageInfo.Type.TRUE)
	info.can_be_parried = false
	info.can_be_blocked = false
	info.ignores_dodge = true
	p.invuln_timer = 0.0
	p.hurtbox.receive_hit(info)
	p.status_effects.apply(preload("res://data/status_effects/frozen.tres"), giant)


func _drop_icicles(p: Player) -> void:
	var n: int = [2, 3, 4, 5][clampi(giant.difficulty_order, 0, 3)]
	for i in n:
		var x := clampf(randf_range(270.0, 740.0), 255.0, 2000.0)
		if i == 0:
			x = p.global_position.x
		_spawn_icicle(Vector2(x, 70), [0.9, 0.75, 0.65, 0.5][clampi(giant.difficulty_order, 0, 3)])


func _spawn_icicle(at: Vector2, warn: float) -> void:
	var ic := Icicle.new()
	ic.one_shot = true
	ic.trigger_width = 0.0
	ic.length = 20.0
	ic.damage = (giant.stats.damage if giant.stats else 14.0) * 0.6 * giant.damage_mult
	ic.warn_time = warn
	giant.get_parent().add_child(ic)
	ic.global_position = at
	ic._ground_y = ic._find_ground()
	ic.drop_now()


func _call_wolves() -> void:
	var size: int = WOLF_PACKS[clampi(giant.difficulty_order, 0, 3)][1]
	_packs_called += 1
	var stage := giant.get_tree().get_first_node_in_group(&"throne_stage")
	var spots: Array = stage.wolf_spots() if stage else [Vector2(500, 300)]
	for i in size:
		var w := WOLF.instantiate() as Enemy
		giant.get_parent().add_child(w)
		w.global_position = spots[i % spots.size()] + Vector2(i * 12, -4)
		w.always_aggro = true
		if giant._difficulty:
			w.apply_difficulty(giant._difficulty)
		_wolves.append(w)


## Turn to the player (on the floor only: the throne faces the hall).
func _face(p: Player) -> void:
	if giant.phase != 1:
		giant.set_facing(int(signf(p.global_position.x - giant.global_position.x)) if absf(p.global_position.x - giant.global_position.x) > 4.0 else giant.facing)


## The throne's frost wave: a shockwave from in front of the throne (outside
## the wall that keeps the player off the dais), running left.
func _frost_wave(at: Vector2) -> void:
	var proj := STOMP.spawn_scene.instantiate() as Projectile
	var g := giant
	var info := DamageInfo.create((g.stats.damage if g.stats else 14.0) * STOMP.spawn_damage_mult * g.damage_mult, g, STOMP.damage_type)
	info.is_ranged = true
	info.can_be_parried = false
	proj.setup(g, info, Vector2(-STOMP.spawn_speed, 0.0), 0.0, 1, 8)
	proj.position = at
	g.get_parent().add_child(proj)
	FxSprite.play(g.get_parent(), "res://art/boss/frost_giant/fx_stomp.png", 4, at + Vector2(0, 6), 0.55, 12.0)
