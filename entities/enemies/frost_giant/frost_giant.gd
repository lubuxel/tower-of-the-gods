class_name FrostGiant
extends Enemy
## Floor 10 boss, two health bars:
##  bar 1 - THE THRONE (phase 1): seated on its ice throne at the right of the
##    hall, it never moves; it fights from the throne (hand slams, breath,
##    conjured boulders, icefall, frost waves from the armrest, wolves).
##  bar 1 empty -> it slumps, then rises: the throne bursts, it steps down
##    onto the floor and bar 2 fills (RISE_* s, untouchable).
##  bar 2 - THE FLOOR (phase 2): it walks the hall with its club (sweep,
##    stomp, charge, breath, boulders); below `night_at` of bar 2 the eternal
##    night falls (phase 3): dark, blizzard, braziers, the heart stays open,
##    the ultimate storm.
## Its body barely takes damage - the weak spot is the Ice Heart on its chest,
## open while it is staggered (bowed on the throne / kneeling on the floor)
## and, in the night, all the time.
## The brain is giant_brain.gd; the stage is ThroneStage (group "throne_stage").

signal phase_changed(phase: int)

## Standing on the floor (body strips) / seated on the throne (t_* strips).
const SCALE := 0.85
const THRONE_SCALE := 0.75
const THRONE_AT := Vector2(808, 320)
const FLOOR_AT := Vector2(712, 320)
## Ice Heart position (from the feet, facing left): seated / seated and bowed
## / standing / kneeling. Mirrored when it faces right.
const HEART_THRONE := Vector2(-3, -70)
const HEART_BOW := Vector2(-2, -62)
const HEART_STAND := Vector2(-2, -48)
const HEART_KNEEL := Vector2(-18, -40)
## The rise between the bars: slumped into the throne by RISE_SLUMP, the
## throne bursts at RISE_BURST (it is on the floor), bar 2 full at RISE_END.
const RISE_SLUMP := 1.5
const RISE_BURST := 2.1
const RISE_END := 3.4
## Death: it sinks to the ground (DEATH_FALL s), the heart bursts, the body
## breaks into ice (DEATH_END s in all); the floor's results wait for it.
const DEATH_FALL := 1.3
const DEATH_END := 2.9
const HEART_DOWN := Vector2(-10, -28)

## Bar 2's HP (bar 1 is stats.max_hp), before the difficulty multiplier.
@export var floor_hp: float = 1600.0
## Bar 2 ratio below which the eternal night falls.
@export var night_at: float = 0.5
## Damage taken on the body (throne / floor), the open heart, the night heart.
@export var body_mult: float = 0.12
@export var body_mult_floor: float = 0.15
@export var heart_mult: float = 2.0
@export var heart_phase3_mult: float = 1.0
@export var kneel_time: float = 4.0
## Parried club sweeps needed to make it kneel (per difficulty).
@export var parries_needed: Array[int] = [1, 2, 2, 3]
## HP of each hand (per difficulty), before the HP multiplier.
@export var hand_hp: float = 70.0
## Walking speed on the floor (px/s, x the difficulty speed).
@export var walk_speed: float = 34.0

var phase := 1
var kneel_left := 0.0
var parry_count := 0
var reflect_count := 0
var heart: HurtboxComponent
var hands: Array[GiantHand] = []
var anim: StringName = &"idle"  # what the visual shows
var anim_t := 0.0
var ultimates_done := 0
var dead_time := 0.0
## > 0 while it rises from the throne (seconds since bar 1 ran out).
var rise_t := 0.0
var _burst_done := false
var _rise_burst_done := false
var _hp_mult := 1.0


func _ready() -> void:
	super._ready()
	flying = true  # never falls; walks along the floor in phase 2
	set_facing(-1)
	_build_heart()
	for i in 2:
		var h := GiantHand.new()
		h.giant = self
		h.side = i
		add_child(h)
		hands.append(h)
	EventBus.player_parried.connect(_on_player_parried)
	health.died.connect(_on_giant_died)
	health.floor_reached.connect(_on_throne_bar_empty)
	health.floor_value = 1.0  # bar 1 never kills it
	status_effects.effect_applied.connect(func(e: StatusEffectData, _s: int) -> void:
		if e.stuns and e.id != &"giant_kneel":
			status_effects.remove(e.id))  # too big to be stunned


func apply_difficulty(d: DifficultyData) -> void:
	super.apply_difficulty(d)
	_hp_mult = d.enemy_hp_mult
	for h in hands:
		h.setup_hp(hand_hp * d.enemy_hp_mult)


func _build_heart() -> void:
	heart = HurtboxComponent.new()
	heart.collision_layer = 16
	heart.collision_mask = 0
	heart.health = health
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(34, 34)
	shape.shape = r
	heart.add_child(shape)
	add_child(heart)
	heart.position = HEART_THRONE
	heart.guard = _heart_guard
	# the heart glows in the dark (the night)
	var glow := LightSources.make_light(70.0, Color("8ff0ff"), 1.4)
	glow.name = &"HeartLight"
	glow.enabled = false
	heart.add_child(glow)


## Which health bar it is on: 1 (throne) or 2 (floor, day and night).
func bar() -> int:
	return 1 if phase == 1 and rise_t <= 0.0 else 2


func on_throne() -> bool:
	return phase == 1 and rise_t < RISE_BURST


func is_rising() -> bool:
	return rise_t > 0.0


func needed_parries() -> int:
	return parries_needed[clampi(difficulty_order, 0, 3)]


func is_kneeling() -> bool:
	return kneel_left > 0.0


func heart_open() -> bool:
	return not is_rising() and (is_kneeling() or phase == 3)


## Mirrors a "facing left" offset for the way it faces now.
func faced(v: Vector2) -> Vector2:
	return Vector2(v.x * -facing, v.y)


## Body hits: only a scratch.
func _guard_all(info: DamageInfo) -> DamageInfo:
	if info.type == DamageInfo.Type.TRUE:
		return info
	var out := info.duplicate_info()
	out.amount *= body_mult if phase == 1 else body_mult_floor
	return out


func _heart_guard(info: DamageInfo) -> DamageInfo:
	if not heart_open():
		AudioManager.play_sfx(&"block", -8.0)
		return null
	var out := info.duplicate_info()
	out.amount *= heart_mult if is_kneeling() else heart_phase3_mult
	out.is_crit = true
	return out


func kneel() -> void:
	if is_kneeling() or health.is_dead or is_rising():
		return
	kneel_left = kneel_time
	parry_count = 0
	reflect_count = 0
	hitbox.deactivate()
	attack_phase = AttackPhase.NONE
	AudioManager.play_sfx(&"slam", 0.0)
	var p := get_target()
	if p:
		p.shake(5.0, 0.4)


func _on_player_parried(info: DamageInfo) -> void:
	if info.source != self or health.is_dead:
		return
	parry_count += 1
	if parry_count >= needed_parries():
		kneel()


func on_hand_broken() -> void:
	kneel()


func on_boulder_reflected() -> void:
	reflect_count += 1
	if reflect_count >= 2:
		kneel()


## Where its hands reach out from (the armrest on the throne).
func hand_origin() -> Vector2:
	return global_position + Vector2(-48, -70)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	anim_t += delta
	if kneel_left > 0.0:
		kneel_left -= delta
		if kneel_left <= 0.0:
			for h in hands:
				h.restore()
	var glow := heart.get_node_or_null(^"HeartLight") as PointLight2D
	if health.is_dead:
		_dying(delta, glow)
		return
	if is_rising():
		_rise(delta)
		return
	if phase == 1:
		heart.position = HEART_BOW if is_kneeling() else HEART_THRONE
	else:
		heart.position = faced(HEART_KNEEL if is_kneeling() else HEART_STAND)
	if glow:
		glow.enabled = phase == 3  # only the night needs it
	if phase == 2 and health.get_ratio() < night_at:
		_set_phase(3)


func _set_phase(p: int) -> void:
	phase = p
	kneel_left = 0.0
	for h in hands:
		h.restore()
	phase_changed.emit(phase)
	var stage := get_tree().get_first_node_in_group(&"throne_stage")
	if stage:
		stage.set_phase(phase)


## Bar 1 is empty: it slumps into the throne, then rises (see _rise).
func _on_throne_bar_empty() -> void:
	if phase != 1 or is_rising():
		return
	rise_t = 0.001
	health.invulnerable = true
	kneel_left = 0.0
	attack_phase = AttackPhase.NONE
	hitbox.deactivate()
	for h in hands:
		h.restore()
	AudioManager.play_sfx(&"roar", -2.0)
	var p := get_target()
	if p:
		p.notice.emit(tr("GIANT_RISES"))


func _rise(delta: float) -> void:
	rise_t += delta
	heart.position = HEART_BOW if rise_t < RISE_BURST else faced(HEART_STAND)
	if rise_t >= RISE_BURST and not _rise_burst_done:
		_rise_burst_done = true
		# the throne bursts; it steps down onto the floor
		var at := global_position
		for i in 2:
			FxSprite.play(get_parent(), "res://art/boss/frost_giant/s_rocks.png", 15, at + Vector2(-30 + i * 60, 4), 0.85, 16.0, i == 0, Vector2(0.5, 0.95))
		FxSprite.play(get_parent(), "res://art/boss/frost_giant/fx_stomp.png", 4, at + Vector2(-20, 6), 0.8, 10.0)
		AudioManager.play_sfx(&"slam", 4.0)
		AudioManager.play_sfx(&"roar", 0.0)
		var p := get_target()
		if p:
			p.shake(8.0, 0.6)
		global_position = FLOOR_AT
		reset_physics_interpolation()
		health.floor_value = 0.0
		health.max_value = floor_hp * _hp_mult
		health._set_value(1.0)
		set_anim(&"roar")
	if rise_t >= RISE_BURST:
		# bar 2 fills up while it roars
		var k := clampf((rise_t - RISE_BURST) / (RISE_END - RISE_BURST - 0.2), 0.0, 1.0)
		health._set_value(maxf(health.max_value * k, 1.0))
	if rise_t >= RISE_END:
		rise_t = 0.0
		health.refill()
		health.invulnerable = false
		set_anim(&"idle")
		_set_phase(2)


func _on_giant_died() -> void:
	kneel_left = 0.0
	for h in hands:
		h.restore()  # the hands are pulled back
	AudioManager.play_sfx(&"roar", 0.0)  # a last roar as it sinks
	# the storm dies with it
	for b in get_tree().get_nodes_in_group(&"arena_blizzard"):
		b.enabled = false


## The death sequence: the heart sinks with the body, bursts once it is down
## (shake, sound), then the night lifts.
func _dying(delta: float, glow: PointLight2D) -> void:
	dead_time += delta
	var k := clampf(dead_time / DEATH_FALL, 0.0, 1.0)
	heart.position = faced(HEART_STAND.lerp(HEART_DOWN, k))
	if glow:
		glow.enabled = phase == 3 and dead_time < DEATH_END
		glow.energy = 1.4 + 0.5 * k  # it flares a little before it breaks
	if dead_time >= DEATH_FALL and not _burst_done:
		_burst_done = true
		AudioManager.play_sfx(&"slam", 4.0)
		AudioManager.play_sfx(&"hit", 2.0)
		var p := get_target()
		if p:
			p.shake(8.0, 0.6)
	if dead_time >= DEATH_END - 0.4:
		var dark := get_tree().get_first_node_in_group(&"cold_darkness") as ColdDarkness
		if dark and dark.active:
			dark.active = false  # dawn: the eternal night is over


func set_anim(a: StringName) -> void:
	if a != anim:
		anim = a
		anim_t = 0.0


## The HUD's boss bar: which of the two bars this is.
func boss_bar_suffix() -> String:
	return tr("GIANT_BAR_THRONE" if bar() == 1 and not is_rising() else "GIANT_BAR_FLOOR")


func get_height() -> float:
	return 150.0
