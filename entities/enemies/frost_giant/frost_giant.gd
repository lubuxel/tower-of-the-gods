class_name FrostGiant
extends Enemy
## Floor 10 boss. Stands at the right of the throne hall facing left; its
## body barely takes damage - the weak spot is the Ice Heart on its chest,
## open while it kneels (2 parried club sweeps, a broken hand, or 2 boulders
## parried back) and, in phase 3, all the time.
## Phases by HP: 1 great hall (club, stomp + icicles, breath, hand slam),
## 2 broken lake (boulders, hand slams on the floes, wolves), 3 eternal night
## (dark + blizzard, breath at the braziers, icefall, the ultimate storm).
## The brain is entities/enemies/frost_giant/giant_brain.gd; the stage
## (backgrounds, ground, braziers) is ThroneStage (group "throne_stage").

signal phase_changed(phase: int)

const SCALE := 0.85
## Ice Heart position (from the feet), standing / kneeling.
const HEART_STAND := Vector2(-2, -48)
const HEART_KNEEL := Vector2(-18, -40)
## Death: it sinks to the ground (DEATH_FALL s), the heart bursts, the body
## breaks into ice (DEATH_END s in all); the floor's results wait for it.
const DEATH_FALL := 1.3
const DEATH_END := 2.9
const HEART_DOWN := Vector2(-10, -28)

## Damage taken on the body / the open heart / the heart in phase 3.
@export var body_mult: float = 0.12
@export var heart_mult: float = 2.0
@export var heart_phase3_mult: float = 1.0
@export var kneel_time: float = 4.0
## Parried club sweeps needed to make it kneel (per difficulty).
@export var parries_needed: Array[int] = [1, 2, 2, 3]
## HP of each hand (per difficulty), before the HP multiplier.
@export var hand_hp: float = 70.0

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
var _burst_done := false


func _ready() -> void:
	super._ready()
	flying = true  # never falls or walks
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
	status_effects.effect_applied.connect(func(e: StatusEffectData, _s: int) -> void:
		if e.stuns and e.id != &"giant_kneel":
			status_effects.remove(e.id))  # too big to be stunned


func apply_difficulty(d: DifficultyData) -> void:
	super.apply_difficulty(d)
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
	heart.position = HEART_STAND
	heart.guard = _heart_guard
	# the heart glows in the dark (phase 3 night)
	var glow := LightSources.make_light(70.0, Color("8ff0ff"), 1.4)
	glow.name = &"HeartLight"
	glow.enabled = false
	heart.add_child(glow)


func needed_parries() -> int:
	return parries_needed[clampi(difficulty_order, 0, 3)]


func is_kneeling() -> bool:
	return kneel_left > 0.0


func heart_open() -> bool:
	return is_kneeling() or phase == 3


## Body hits: only a scratch.
func _guard_all(info: DamageInfo) -> DamageInfo:
	if info.type == DamageInfo.Type.TRUE:
		return info
	var out := info.duplicate_info()
	out.amount *= body_mult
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
	if is_kneeling() or health.is_dead:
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
	if phase == 2:
		if hands.all(func(h: GiantHand) -> bool: return h.broken):
			kneel()
	else:
		kneel()


func on_boulder_reflected() -> void:
	reflect_count += 1
	if reflect_count >= 2:
		kneel()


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
	heart.position = HEART_KNEEL if is_kneeling() else HEART_STAND
	if glow:
		glow.enabled = phase == 3  # only the night needs it
	var r := health.get_ratio()
	var want := 1 if r > 0.66 else (2 if r > 0.33 else 3)
	if want > phase:
		phase = want
		kneel_left = 0.0
		for h in hands:
			h.restore()
		phase_changed.emit(phase)
		var stage := get_tree().get_first_node_in_group(&"throne_stage")
		if stage:
			stage.set_phase(phase)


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
	heart.position = HEART_STAND.lerp(HEART_DOWN, k)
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


func get_height() -> float:
	return 150.0
