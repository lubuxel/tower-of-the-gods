class_name HUD
extends CanvasLayer
## Player HUD: HP / stamina / mana bars, current weapon, state (debug).
## Binds itself to whichever player emits EventBus.player_spawned.

@export var show_debug_state: bool = true
@export var show_controls_hint: bool = true

var _player: Player
var _hp_bar: ProgressBar
var _st_bar: ProgressBar
var _mp_bar: ProgressBar
var _xp_bar: ProgressBar
var _weapon_label: Label
var _state_label: Label
var _prompt: Label
var _floor_label: Label
var _objective_label: Label
var _gold_label: Label
var _skill_bar: SkillBar
var _status_label: Label
var _boss_box: VBoxContainer
var _boss_name: Label
var _boss_bar: ProgressBar


func _ready() -> void:
	_build()
	EventBus.player_spawned.connect(bind_player)
	var existing := get_tree().get_first_node_in_group(&"player")
	if existing:
		bind_player(existing)


func bind_player(player: Node) -> void:
	# Only the player of this HUD's own scene.
	if not (player is Player) or not get_parent().is_ancestor_of(player):
		return
	_player = player as Player
	_bind_bar(_hp_bar, _player.health)
	_bind_bar(_st_bar, _player.stamina)
	_bind_bar(_mp_bar, _player.mana)
	if not _player.weapon_changed.is_connected(_on_weapon_changed):
		_player.weapon_changed.connect(_on_weapon_changed)
	_on_weapon_changed(_player.current_weapon())
	_skill_bar.skills = _player.skills


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		return
	if show_debug_state:
		_state_label.text = String(_player.state_machine.get_current_name())
	var floor := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	_floor_label.visible = floor != null
	_objective_label.visible = floor != null
	if floor:
		_floor_label.text = floor.get_floor_title()
		var text := floor.get_objective_text()
		if floor.phase == BaseFloor.Phase.CHALLENGE:
			var t := floor.get_elapsed()
			text = "%d:%02d\n" % [int(t) / 60, int(t) % 60] + text
		_objective_label.text = text
	var c := GameState.character
	_gold_label.visible = c != null
	_xp_bar.get_parent().visible = c != null
	if c:
		var need := CharacterData.exp_to_next(c.level)
		_xp_bar.max_value = need
		_xp_bar.value = c.exp
		(_xp_bar.get_parent().get_child(0) as Label).text = tr("HUD_LEVEL") % c.level
		_xp_bar.get_node("Text").text = "%d / %d EXP" % [c.exp, need]
		var potions := ""
		for p: ConsumableData in DataRegistry.consumables():
			potions += "   %s %d [%s]" % [tr(p.display_name_key + "_SHORT"), c.consumable_count(p.id), InputManager.key_label(p.action)]
		_gold_label.text = tr("HUD_GOLD") % c.gold + potions
	_update_boss_bar()
	var effects := PackedStringArray()
	for e in _player.status_effects.get_active():
		var d: StatusEffectData = e.data
		if d.display_name_key.begins_with("EFFECT_"):
			effects.append("%s%s %ds" % [tr(d.display_name_key), (" x%d" % e.stacks) if e.stacks > 1 else "", ceili(e.remaining)])
	_status_label.text = "  ".join(effects)
	var it := _player.get_nearest_interactable()
	_prompt.visible = it != null
	if it:
		_prompt.text = "[E] " + it.get_prompt()


func _update_boss_bar() -> void:
	var boss: Enemy = null
	for b in get_tree().get_nodes_in_group(&"boss"):
		if b is Enemy and get_parent().is_ancestor_of(b) and not b.health.is_dead and b.state_machine.get_current_name() != &"idle":
			boss = b
			break
	_boss_box.visible = boss != null
	if boss:
		_boss_name.text = tr(boss.display_name_key) + (" — " + tr("BOSS_ENRAGED") if boss.enraged else "")
		_boss_bar.max_value = boss.health.max_value
		_boss_bar.value = boss.health.value


func _bind_bar(bar: ProgressBar, pool: PoolComponent) -> void:
	# Bound method (not a lambda) so it disconnects when the HUD is freed.
	var update := _on_pool_changed.bind(bar)
	if not pool.changed.is_connected(update):
		pool.changed.connect(update)
	update.call(pool.value, pool.max_value)


func _on_pool_changed(value: float, max_value: float, bar: ProgressBar) -> void:
	bar.max_value = max_value
	bar.value = value
	bar.get_node("Text").text = "%d / %d" % [mini(ceili(value), ceili(max_value)), ceili(max_value)]


func _on_weapon_changed(weapon: WeaponData) -> void:
	_weapon_label.text = tr(weapon.display_name_key) if weapon else ""


func _build() -> void:
	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top", "right", "bottom"]:
		root.add_theme_constant_override("margin_" + side, 8)
	add_child(root)

	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)
	_hp_bar = _make_bar(box, "STAT_HP", Color("e04848"))
	_st_bar = _make_bar(box, "STAT_STAMINA", Color("5ccf6a"))
	_mp_bar = _make_bar(box, "STAT_MANA", Color("4a8cff"))
	_xp_bar = _make_bar(box, "", Color("8fd0ff"))
	_xp_bar.custom_minimum_size.y = 5
	_weapon_label = _make_label(box, 9, Color("ffd36b"))
	_state_label = _make_label(box, 8, Color(1, 1, 1, 0.5))
	_state_label.visible = show_debug_state
	_status_label = _make_label(box, 8, Color("7aff6a"))
	_gold_label = _make_label(box, 8, Color("ffd36b"))
	_skill_bar = SkillBar.new()
	box.add_child(_skill_bar)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right)
	_floor_label = _make_label(right, 10, Color("ffd36b"))
	_floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_objective_label = _make_label(right, 8, Color.WHITE)
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_boss_box = VBoxContainer.new()
	_boss_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_boss_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	root.add_child(_boss_box)
	var top_gap := Control.new()
	top_gap.custom_minimum_size.y = 2
	_boss_box.add_child(top_gap)
	_boss_name = _make_label(_boss_box, 10, Color("ff9f7a"))
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(260, 7)
	_boss_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("c0303a")
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.6)
	_boss_bar.add_theme_stylebox_override(&"fill", fill)
	_boss_bar.add_theme_stylebox_override(&"background", bg)
	_boss_box.add_child(_boss_bar)

	_prompt = _make_label(root, 10, Color("ffd36b"))
	_prompt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_prompt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_prompt.position.y = 40
	_prompt.visible = false

	if show_controls_hint:
		var hint := _make_label(root, 8, Color(1, 1, 1, 0.55))
		hint.text = "HUD_CONTROLS_HINT"
		hint.size_flags_vertical = Control.SIZE_SHRINK_END
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _make_bar(parent: Control, label_key: String, color: Color) -> ProgressBar:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var label := _make_label(row, 8, Color.WHITE)
	label.text = label_key
	label.custom_minimum_size.x = 44
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(100, 9)
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bar.add_theme_stylebox_override(&"fill", fill)
	bar.add_theme_stylebox_override(&"background", bg)
	row.add_child(bar)
	var text := _make_label(bar, 7, Color.WHITE)
	text.name = "Text"
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return bar


func _make_label(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
