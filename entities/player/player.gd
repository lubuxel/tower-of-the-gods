class_name Player
extends CharacterBody2D
## The main character. Movement/combat logic lives in states (./states/);
## this script owns shared data, timers and helpers the states call.

signal weapon_changed(weapon: WeaponData)
signal parried(result: CombatFormulas.ParryResult)
signal blocked(amount: float)
## Short message for the HUD (e.g. a Hero weapon that can't be used now).
signal notice(text: String)

const POTION_COOLDOWN := 0.6

const STAND_SIZE := Vector2(10, 22)
## Damage bonus when the weapon's affinity matches the primary attribute.
const AFFINITY_BONUS := 1.1
const CROUCH_SIZE := Vector2(12, 13)

## Two weapon slots, swapped with `swap_weapon`. Overwritten by the
## character's weapons when a run is active.
@export var weapons: Array[WeaponData] = []
## STR / AGI / INT. Only the primary attribute raises base damage.
@export var primary_attribute: StringName = &"str"

@export_group("Movement")
@export var gravity: float = 980.0
@export var max_fall_speed: float = 420.0
@export var ground_accel: float = 1500.0
@export var ground_friction: float = 1800.0
@export var air_accel: float = 1000.0
@export var crouch_speed_mult: float = 0.4
## On icy ground: acceleration / friction kept (low = slides).
@export var ice_accel_mult: float = 0.3
@export var ice_friction_mult: float = 0.1

@export_group("Jump")
@export var jump_velocity: float = -330.0
@export var double_jump_velocity: float = -290.0
@export var max_jumps: int = 2
## Velocity kept when jump is released early (variable jump height).
@export var jump_cut_mult: float = 0.45
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.12

@export_group("Dash")
@export var dash_speed: float = 360.0
@export var dash_duration: float = 0.16
@export var dash_cooldown: float = 0.3
@export var air_dashes: int = 1

@export_group("Combat")
@export var hurt_invuln_time: float = 0.6
@export var parry_window: float = 0.2
@export var parry_whiff_time: float = 0.3
@export var combo_reset_time: float = 0.5
@export var guard_break_stun: float = 0.6

## Standing on icy ground (slides).
var on_ice := false
var _wind := 0.0
var _wind_frame := -10
var _slide := 0.0
var _slide_frame := -10

@onready var stats: StatsComponent = $StatsComponent
@onready var health: HealthComponent = $HealthComponent
@onready var stamina: StaminaComponent = $StaminaComponent
@onready var mana: ManaComponent = $ManaComponent
@onready var status_effects: StatusEffectComponent = $StatusEffectComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var attack_pivot: Node2D = $AttackPivot
@onready var hitbox: HitboxComponent = $AttackPivot/HitboxComponent
@onready var state_machine: StateMachine = $StateMachine
@onready var _body_shape: CollisionShape2D = $BodyShape
@onready var _hurt_shape: CollisionShape2D = $HurtboxComponent/Shape
@onready var _hit_shape: CollisionShape2D = $AttackPivot/HitboxComponent/Shape
@onready var _interact_area: Area2D = $InteractArea
@onready var skills: SkillComponent = $SkillComponent

var facing: int = 1
var weapon_index: int = 0
## Owned item behind each entry of `weapons` (null for rack/test weapons).
var weapon_items: Array[ItemInstance] = []
var _potion_cooldown: float = 0.0
var _shake_time: float = 0.0
var _shake_total: float = 0.0
var _shake_amount: float = 0.0
var jumps_left: int = 0
var air_dashes_left: int = 0
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var invuln_timer: float = 0.0
var combo_step: int = 0
var combo_timer: float = 0.0
var is_crouching: bool = false
var dash_invulnerable: bool = false
var _guard_broken: bool = false
var _buff_effects: Array[BuffEffect] = []
var _buff_sources: Array[StringName] = []
var _exploding: bool = false
## Last solid ground stood on (pits send the player back here).
var last_safe_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group(&"player")
	InputManager.disable_text_input()  # make sure no IME is eating keys
	# Unique shapes so crouching / weapon swaps don't affect other instances.
	_body_shape.shape = RectangleShape2D.new()
	_hurt_shape.shape = RectangleShape2D.new()
	_hit_shape.shape = RectangleShape2D.new()
	_set_body_size(STAND_SIZE)

	stats.stat_changed.connect(_on_stat_changed)
	hitbox.hit.connect(func(h: HurtboxComponent, info: DamageInfo) -> void: on_damage_dealt(info, h))
	if GameState.character:
		setup_from_character(GameState.character)
	_sync_pools()
	health.refill()
	stamina.refill()
	mana.refill()

	blocked.connect(func(_a: float) -> void:
		AudioManager.play_sfx(&"block")
		shake(2.0, 0.1))
	hurtbox.guard = _guard
	hurtbox.hit_received.connect(_on_hit_received)
	health.died.connect(_on_died)
	hitbox.damage_provider = _build_attack_damage
	_apply_weapon()
	EventBus.level_up.connect(_on_level_up)
	EventBus.player_spawned.emit(self)


func _physics_process(delta: float) -> void:
	# Runs before the StateMachine child, so states see fresh timers/input.
	on_ice = _floor_is_icy()
	if is_on_floor():
		_record_safe_ground()
		coyote_timer = coyote_time
		jumps_left = max_jumps
		air_dashes_left = air_dashes
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)
		# Walked off a ledge: the ground jump is lost once coyote time ends.
		if coyote_timer <= 0.0 and jumps_left == max_jumps:
			jumps_left = max_jumps - 1
	jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)
	if Input.is_action_just_pressed(&"jump"):
		jump_buffer_timer = jump_buffer_time
	dash_cooldown_timer = maxf(dash_cooldown_timer - delta, 0.0)
	invuln_timer = maxf(invuln_timer - delta, 0.0)
	combo_timer = maxf(combo_timer - delta, 0.0)
	_potion_cooldown = maxf(_potion_cooldown - delta, 0.0)
	if not health.is_dead:
		for p: ConsumableData in DataRegistry.consumables():
			if p.action != &"" and Input.is_action_just_pressed(p.action):
				use_potion(p.id)
	# A Hero weapon whose condition ended goes back to a normal one.
	if not weapons.is_empty() and not can_use_weapon(weapon_index) and not state_machine.is_in(&"attack"):
		var other := _first_usable_weapon()
		if other != weapon_index and can_use_weapon(other):
			weapon_index = other
			combo_step = 0
			_apply_weapon()
			notice.emit(tr("HERO_FADED"))
	if combo_timer <= 0.0 and not state_machine.is_in(&"attack"):
		combo_step = 0

	if status_effects.is_stunned() and not state_machine.is_in(&"stunned") and not health.is_dead:
		state_machine.transition_to(&"stunned", {"until_effect_ends": true})


# --- Character -------------------------------------------------------------

## Applies a saved character: attributes -> stats, buffs, skills, weapons.
## Call again after anything changes (points spent, buff taken...).
func setup_from_character(c: CharacterData) -> void:
	primary_attribute = c.primary
	for e in _buff_effects:
		e.detach()
	_buff_effects.clear()
	for source in _buff_sources:
		stats.remove_modifiers(source)
	_buff_sources.clear()

	var effects: Array[BuffEffect] = []
	for id in c.buffs:
		var b := DataRegistry.buff(id)
		if b and b.effect_script:
			var e: BuffEffect = b.effect_script.new()
			e.buff = b
			e.level = c.get_buff_level(id)
			effects.append(e)
	var points := c.get_attribute_points()
	for e in effects:
		e.modify_attributes(points)
	stats.set_all_base(AttributeCalculator.compute(points, c.primary))
	for id in c.buffs:
		var b := DataRegistry.buff(id)
		if b:
			var source := StringName("buff:" + String(id))
			stats.set_modifiers(source, b.get_modifiers(c.get_buff_level(id)))
			_buff_sources.append(source)
	for e in effects:
		e.attach(self, e.buff, e.level)
		_buff_effects.append(e)

	for i in SkillComponent.SLOT_COUNT:
		var sid: StringName = c.skill_slots[i] if i < c.skill_slots.size() else &""
		skills.set_slot(i, DataRegistry.skill(sid) if sid != &"" else null)

	# Equipment: armour/accessories always, weapon bonuses only while held.
	c.ensure_equipment()
	var gear_mods: Array[StatModifier] = []
	for slot: StringName in c.equipment:
		if CharacterData.EQUIP_SLOTS[slot] != ItemData.Slot.WEAPON:
			gear_mods.append_array((c.equipment[slot] as ItemInstance).get_modifiers())
	stats.set_modifiers(&"equipment", gear_mods)
	stats.set_modifiers(&"level", c.get_level_modifiers())
	var list: Array[WeaponData] = []
	var items: Array[ItemInstance] = []
	for it in c.get_equipped_weapons():
		list.append(it.get_weapon())
		items.append(it)
	if not list.is_empty():
		var held := weapon_items[weapon_index] if weapon_index < weapon_items.size() else null
		weapons = list
		weapon_items = items
		weapon_index = maxi(items.find(held), 0)
		if not can_use_weapon(weapon_index):
			weapon_index = _first_usable_weapon()
		if is_node_ready():
			_apply_weapon()


# --- Level -----------------------------------------------------------------

func _on_level_up(lv: int) -> void:
	var c := GameState.character
	if c == null or health.is_dead:
		return
	setup_from_character(c)
	health.refill()
	stamina.refill()
	mana.refill()
	AudioManager.play_sfx(&"buff")
	HitSpark.spawn(get_parent(), global_position + Vector2(0, -14), true)
	notice.emit(tr("LEVEL_UP") % lv)


# --- Feel ------------------------------------------------------------------

## Camera shake (off when Settings.screen_shake is false).
func shake(amount: float, time: float) -> void:
	if not Settings.screen_shake:
		return
	if amount >= _shake_amount or _shake_time <= 0.0:
		_shake_amount = amount
		_shake_time = time
		_shake_total = time


func _process(delta: float) -> void:
	var cam := get_node_or_null(^"Camera2D") as Camera2D
	if cam == null:
		return
	if _shake_time > 0.0:
		_shake_time = maxf(_shake_time - delta, 0.0)
		var a := _shake_amount * (_shake_time / maxf(_shake_total, 0.001))
		cam.offset = Vector2(randf_range(-a, a), randf_range(-a, a))
	elif cam.offset != Vector2.ZERO:
		cam.offset = Vector2.ZERO


# --- Weapons ---------------------------------------------------------------

func current_weapon() -> WeaponData:
	return weapons[weapon_index] if not weapons.is_empty() else null


func swap_weapon() -> void:
	if weapons.size() < 2:
		return
	var next := (weapon_index + 1) % weapons.size()
	if not can_use_weapon(next):
		notice.emit(tr("HERO_LOCKED") % _hero_condition_text(next))
		return
	weapon_index = next
	combo_step = 0
	_apply_weapon()


func current_weapon_item() -> ItemInstance:
	return weapon_items[weapon_index] if weapon_index < weapon_items.size() else null


## Hero weapons only work while their conditions hold.
func can_use_weapon(i: int) -> bool:
	if i >= weapons.size():
		return false
	var w := weapons[i]
	return w == null or w.hero_usable(self, GameState.character)


func _first_usable_weapon() -> int:
	for i in weapons.size():
		if can_use_weapon(i):
			return i
	return 0


func _hero_condition_text(i: int) -> String:
	var parts := PackedStringArray()
	for cond in weapons[i].hero_conditions:
		parts.append(cond.describe())
	return ", ".join(parts)


## Drinks a potion (consumable id). False if none left / on cooldown.
func use_potion(id: StringName) -> bool:
	var c := GameState.character
	var p := DataRegistry.consumable(id)
	if c == null or p == null or _potion_cooldown > 0.0 or health.is_dead or not c.take_consumable(id):
		return false
	_potion_cooldown = POTION_COOLDOWN
	if p.heal_ratio > 0.0:
		health.heal(health.max_value * p.heal_ratio)
	if p.mana_ratio > 0.0:
		mana.restore(mana.max_value * p.mana_ratio)
	AudioManager.play_sfx(&"heal")
	notice.emit("%s (%d)" % [tr(p.display_name_key), c.consumable_count(id)])
	return true


## Puts `w` in a slot (current one by default), e.g. from a weapon rack.
func equip_weapon(w: WeaponData, slot: int = -1) -> void:
	if slot < 0:
		slot = weapon_index
	while weapons.size() <= slot:
		weapons.append(w)
	weapons[slot] = w
	while weapon_items.size() <= slot:
		weapon_items.append(null)
	weapon_items[slot] = null
	weapon_index = slot
	combo_step = 0
	_apply_weapon()


## Spawns the current weapon's projectile (bow, staff).
func fire_projectile(step: ComboStep = null) -> void:
	var w := current_weapon()
	if w == null or w.projectile_scene == null:
		return
	if step == null:
		step = w.combo_step(combo_step)
	var base_dir := Vector2(facing, 0)
	if Input.is_action_pressed(&"move_up"):
		base_dir = Vector2(facing, -0.6).normalized()
	var count := maxi(step.projectile_count, 1)
	for i in count:
		var proj := w.projectile_scene.instantiate() as Projectile
		# several shots fan out a little (8 degrees apart)
		var dir := base_dir.rotated(deg_to_rad((i - (count - 1) / 2.0) * 8.0) * facing)
		proj.setup(self, _build_attack_damage(null), dir * w.projectile_speed * step.projectile_speed_mult, w.projectile_gravity, w.projectile_pierce + step.projectile_pierce_bonus, 16)
		proj.hit.connect(func(h: HurtboxComponent, info: DamageInfo) -> void:
			if is_instance_valid(self):
				on_damage_dealt(info, h))
		proj.position = global_position + w.projectile_offset * Vector2(facing, 1)
		get_parent().add_child(proj)
	AudioManager.play_sfx(&"magic" if w.damage_type == DamageInfo.Type.MAGIC else &"shoot", -3.0)


## Hitbox of one combo hit (null = the weapon's base hitbox).
func apply_combo_hitbox(step: ComboStep) -> void:
	var w := current_weapon()
	if w == null:
		return
	var sc := step.hitbox_scale if step else Vector2.ONE
	var sh := step.hitbox_shift if step else Vector2.ZERO
	(_hit_shape.shape as RectangleShape2D).size = w.hitbox_size * sc
	_hit_shape.position = w.hitbox_offset + sh
	hitbox.knockback_force = w.knockback * (step.knockback_mult if step else 1.0)


func _apply_weapon() -> void:
	var w := current_weapon()
	if w == null:
		return
	var it := current_weapon_item()
	var wmods: Array[StatModifier] = []
	if it:
		wmods = it.get_modifiers()
	stats.set_modifiers(&"weapon", wmods)
	(_hit_shape.shape as RectangleShape2D).size = w.hitbox_size
	_hit_shape.position = w.hitbox_offset
	hitbox.knockback_force = w.knockback
	weapon_changed.emit(w)


# --- Movement helpers (used by states) -------------------------------------

func get_input_x() -> float:
	return Input.get_axis(&"move_left", &"move_right")


func update_facing(input_x: float) -> void:
	if input_x != 0.0:
		set_facing(int(signf(input_x)))


func set_facing(dir: int) -> void:
	if dir == 0 or dir == facing:
		return
	facing = dir
	attack_pivot.scale.x = facing


func get_move_speed() -> float:
	return stats.get_stat(Stat.MOVE_SPEED)


func apply_gravity(delta: float, mult: float = 1.0) -> void:
	velocity.y = minf(velocity.y + gravity * mult * delta, max_fall_speed)


## Accelerates toward input * speed. Pass speed_mult 0 to brake.
func move_horizontal(delta: float, speed_mult: float = 1.0, allow_turn: bool = true) -> void:
	var slide := get_slide()
	if slide != 0.0:  # ice slope: carried along whatever you press
		update_facing(signf(slide))
		velocity.x = move_toward(velocity.x, slide, 900.0 * delta)
		return
	var input_x := get_input_x()
	if allow_turn:
		update_facing(input_x)
	var target := input_x * get_move_speed() * speed_mult + get_wind()
	var accel := ground_accel if is_on_floor() else air_accel
	if is_on_floor() and (input_x == 0.0 or speed_mult == 0.0):
		accel = ground_friction * (ice_friction_mult if on_ice else 1.0)
	elif on_ice and is_on_floor():
		accel *= ice_accel_mult
	velocity.x = move_toward(velocity.x, target, accel * delta)


func brake(delta: float) -> void:
	var friction := ground_friction * (ice_friction_mult if on_ice and is_on_floor() else 1.0)
	velocity.x = move_toward(velocity.x, get_wind() * 0.5, friction * delta)


## Wind zones call this every physics frame the player is inside a gust.
func push_wind(speed_x: float) -> void:
	_wind = speed_x
	_wind_frame = Engine.get_physics_frames()


## Current wind speed added to the movement target (0 outside gusts).
func get_wind() -> float:
	return _wind if Engine.get_physics_frames() - _wind_frame <= 1 else 0.0


## Slide zones call this every physics frame: the player is carried along
## at `speed_x` (jump and crouch still work).
func push_slide(speed_x: float) -> void:
	_slide = speed_x
	_slide_frame = Engine.get_physics_frames()
	floor_snap_length = 10.0  # stay glued to the slope


func get_slide() -> float:
	if Engine.get_physics_frames() - _slide_frame <= 1:
		return _slide
	if floor_snap_length != 1.0:
		floor_snap_length = 1.0
	return 0.0


func _floor_is_icy() -> bool:
	if not is_on_floor():
		return false
	for patch in get_tree().get_nodes_in_group(&"ice_patch"):
		if patch.covers(global_position):
			return true
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var block := col.get_collider() as TerrainBlock
		if block and block.icy and col.get_normal().y < -0.7:
			return true
	return false


## Consumes the jump buffer and jumps (ground/coyote first, then double jump).
func try_jump() -> bool:
	if jump_buffer_timer <= 0.0:
		return false
	if is_on_floor() or coyote_timer > 0.0:
		velocity.y = jump_velocity
		jumps_left = max_jumps - 1
		AudioManager.play_sfx(&"jump", -4.0)
	elif jumps_left > 0:
		velocity.y = double_jump_velocity
		jumps_left -= 1
		AudioManager.play_sfx(&"double_jump", -4.0)
	else:
		return false
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	return true


func can_dash() -> bool:
	return dash_cooldown_timer <= 0.0 \
		and (is_on_floor() or air_dashes_left > 0) \
		and stamina.can_consume(stats.get_stat(Stat.DASH_STAMINA_COST))


func get_attack_stamina_cost() -> float:
	var w := current_weapon()
	return CombatFormulas.attack_stamina_cost(stats, w) if w else 0.0


func can_attack() -> bool:
	var w := current_weapon()
	return w != null and stamina.can_consume(get_attack_stamina_cost()) and mana.can_consume(w.mana_cost)


func can_block() -> bool:
	var w := current_weapon()
	return w != null and w.can_block and stamina.value > 0.0


func set_crouching(on: bool) -> void:
	if on == is_crouching:
		return
	is_crouching = on
	_set_body_size(CROUCH_SIZE if on else STAND_SIZE)


## True if there is room to stand up from a crouch.
func can_stand() -> bool:
	var diff := STAND_SIZE.y - CROUCH_SIZE.y
	return not test_move(global_transform, Vector2(0, -diff))


# --- Skills & on-hit effects ------------------------------------------------

## Tries the skill bound to `slot`; locks the player for its cast time.
func try_cast_skill(slot: int) -> bool:
	if not skills.can_cast(slot):
		return false
	var s := skills.slots[slot]
	if not skills.cast(slot):
		return false
	var dash := s.effect_script and s.effect_script.resource_path.ends_with("dash_strike_effect.gd")
	state_machine.transition_to(&"castskill", {"duration": s.cast_time, "keep_velocity": dash, "skill": s})
	return true


func make_skill_damage(mult: float, type: int = DamageInfo.Type.PHYSICAL, effect: StatusEffectData = null) -> DamageInfo:
	var amount := stats.get_stat(Stat.BASE_DAMAGE) * mult * stats.get_stat(Stat.DAMAGE_MULT, 1.0)
	var info := DamageInfo.create(amount, self, type)
	if randf() < stats.get_stat(Stat.CRIT_CHANCE):
		info.is_crit = true
		info.amount *= stats.get_stat(Stat.CRIT_DAMAGE, 1.5)
	if effect:
		info.status_effects = [effect]
	return info


## Called for every hit the player lands (weapon, projectile, skill).
func on_damage_dealt(info: DamageInfo, target: HurtboxComponent) -> void:
	AudioManager.play_sfx(&"crit" if info.is_crit else &"hit", -2.0)
	if is_instance_valid(target):
		HitSpark.spawn(get_parent(), target.global_position + Vector2(0, -12), info.is_crit)
	var steal := stats.get_stat(Stat.LIFESTEAL)
	if steal > 0.0:
		health.heal(info.amount * steal)
	var explode := stats.get_stat(Stat.EXPLODE_CHANCE)
	if explode > 0.0 and not _exploding and is_instance_valid(target) and randf() < explode:
		_exploding = true
		_explode_at(target.global_position, info.amount * 0.5)
		_exploding = false


func _explode_at(center: Vector2, amount: float) -> void:
	var shape := CircleShape2D.new()
	shape.radius = 32.0
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, center)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.collision_mask = 16
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 16):
		var hb := hit.collider as HurtboxComponent
		if hb:
			hb.receive_hit(DamageInfo.create(amount, self, DamageInfo.Type.MAGIC))
	DamageNumber.spawn(get_parent(), center + Vector2(0, -20), amount, false, Color("b35cff"))


# --- Interaction -----------------------------------------------------------

func get_nearest_interactable() -> Interactable:
	var best: Interactable = null
	var best_d := INF
	for area in _interact_area.get_overlapping_areas():
		var it := area as Interactable
		if it and it.enabled:
			var d := global_position.distance_squared_to(it.global_position)
			if d < best_d:
				best = it
				best_d = d
	return best


func try_interact() -> bool:
	var it := get_nearest_interactable()
	if it == null:
		return false
	it.interact(self)
	return true


func _record_safe_ground() -> void:
	# Check the ground under the CURRENT position (not the last slide), so a
	# teleport or knockback can never record a spot above a pit.
	var col := KinematicCollision2D.new()
	if test_move(global_transform, Vector2(0, 2), col) and col.get_collider() is TerrainBlock and col.get_normal().y < -0.7:
		last_safe_position = global_position


## Used by pits: back to the last safe ground, briefly invulnerable.
func return_to_safe_ground() -> void:
	if last_safe_position == Vector2.ZERO:
		return
	global_position = last_safe_position + Vector2(0, -2)
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	invuln_timer = maxf(invuln_timer, 1.0)


func is_invulnerable() -> bool:
	return dash_invulnerable or invuln_timer > 0.0 or health.is_dead


func _set_body_size(size: Vector2) -> void:
	(_body_shape.shape as RectangleShape2D).size = size
	_body_shape.position = Vector2(0, -size.y / 2.0)
	(_hurt_shape.shape as RectangleShape2D).size = size
	_hurt_shape.position = _body_shape.position


# --- Combat ----------------------------------------------------------------

func _build_attack_damage(_target: HurtboxComponent) -> DamageInfo:
	var w := current_weapon()
	var combo_mult: float = w.combo_damage[clampi(combo_step - 1, 0, w.combo_damage.size() - 1)]
	var amount := stats.get_stat(Stat.BASE_DAMAGE) * w.damage_mult * combo_mult \
		* CombatFormulas.str_agi_damage_mult(stats) * stats.get_stat(Stat.DAMAGE_MULT, 1.0)
	if w.affinity == primary_attribute:
		amount *= AFFINITY_BONUS
	var info := DamageInfo.create(amount, self, w.damage_type)
	if combo_step >= w.combo_damage.size():
		info.status_effects = w.finisher_effects.duplicate()
	if randf() < stats.get_stat(Stat.CRIT_CHANCE):
		info.is_crit = true
		info.amount *= stats.get_stat(Stat.CRIT_DAMAGE, 1.5)
	return info


## Hurtbox guard: i-frames, parry and block are resolved here before damage.
func _guard(info: DamageInfo) -> DamageInfo:
	_guard_broken = false
	if health.is_dead or invuln_timer > 0.0:
		return null
	# Dashing dodges attacks, but not traps.
	if dash_invulnerable and not info.ignores_dodge:
		return null
	var state := state_machine.current_state
	if state is PlayerParryState and state.is_parrying() and info.can_be_parried:
		# Ranged hits are only deflected: no execute on a far-away shooter.
		var result := CombatFormulas.ParryResult.NONE if info.is_ranged else CombatFormulas.resolve_parry(self, info.source, stats.get_stat(Stat.BASE_DAMAGE))
		state.on_parry_success()
		parried.emit(result)
		EventBus.player_parried.emit(info)
		return null
	if state is PlayerBlockState and info.can_be_blocked and _is_facing_source(info.source):
		var w := current_weapon()
		var cost := info.amount * w.block_stamina_ratio
		var unpaid := stamina.drain(cost)
		blocked.emit(info.amount)
		if unpaid <= 0.0:
			return null
		_guard_broken = true
		var through := info.duplicate_info()
		through.amount = info.amount * unpaid / cost
		return through
	return info


func _is_facing_source(source: Node) -> bool:
	if not source is Node2D:
		return true
	var dx: float = (source as Node2D).global_position.x - global_position.x
	return dx == 0.0 or signf(dx) == facing


func _on_hit_received(info: DamageInfo) -> void:
	if health.is_dead:
		return
	invuln_timer = hurt_invuln_time
	shake(clampf(info.amount / maxf(health.max_value, 1.0) * 30.0, 2.0, 6.0), 0.2)
	EventBus.player_damaged.emit(info)
	if _guard_broken:
		state_machine.transition_to(&"stunned", {"duration": guard_break_stun})
	else:
		state_machine.transition_to(&"hurt", {"knockback": info.knockback})


func _on_died() -> void:
	state_machine.transition_to(&"dead")
	EventBus.player_died.emit()


func respawn(at: Vector2) -> void:
	global_position = at
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	status_effects.clear()
	health.revive()
	stamina.refill()
	mana.refill()
	invuln_timer = hurt_invuln_time
	state_machine.transition_to(&"idle")


# --- Stats -----------------------------------------------------------------

func _on_stat_changed(_stat: StringName, _value: float) -> void:
	_sync_pools()


func _sync_pools() -> void:
	health.max_value = stats.get_stat(Stat.MAX_HP)
	health.regen_per_sec = stats.get_stat(Stat.HP_REGEN)
	health.armor = stats.get_stat(Stat.ARMOR)
	stamina.max_value = stats.get_stat(Stat.MAX_STAMINA)
	stamina.regen_per_sec = stats.get_stat(Stat.STAMINA_REGEN)
	mana.max_value = stats.get_stat(Stat.MAX_MANA)
	mana.regen_per_sec = stats.get_stat(Stat.MANA_REGEN)
