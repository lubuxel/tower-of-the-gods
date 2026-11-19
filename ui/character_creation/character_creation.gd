extends Control
## Character creation: name + difficulty -> primary attribute -> stat roll
## (saved immediately, no re-roll) -> starting junk weapon -> start.

const SLOT_SCREEN := "res://ui/slot_select/slot_select.tscn"
const SPENDABLE: Array[StringName] = [&"str", &"agi", &"int"]

enum Step { IDENTITY, PRIMARY, ROLL, WEAPON }

var _step: Step = Step.IDENTITY
var _char: CharacterData
var _rolling := false

var _title: Label
var _step_label: Label
var _content: VBoxContainer
var _back: Button
var _next: Button
var _info: Label
var _name_edit: TextInput


func _ready() -> void:
	if GameState.character and not GameState.character.is_complete():
		_char = GameState.character  # resume an unfinished creation
	else:
		_char = CharacterData.new()
		_char.slot = GameState.pending_slot if GameState.pending_slot >= 0 else SaveManager.first_empty_slot()
		_char.name = tr("CC_DEFAULT_NAME")
	var col := UIKit.screen(self, 440)
	_step_label = UIKit.label("", 8, UIKit.TEXT_DIM, col)
	_title = UIKit.label("", 16, UIKit.ACCENT, col)
	var body := UIKit.panel(col, UIKit.PANEL, 8)
	body.custom_minimum_size.y = 210
	_content = UIKit.vbox(body, 6)
	var nav := UIKit.hbox(col, 8)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	_back = UIKit.button("MENU_BACK", _on_back, nav, 100)
	_next = UIKit.button("CC_NEXT", _on_next, nav, 100)
	_show_step(Step.WEAPON if _char.is_rolled() else Step.IDENTITY)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and _back.visible and not _rolling:
		_on_back()


func _show_step(step: Step) -> void:
	_name_edit = null
	InputManager.disable_text_input()
	_step = step
	UIKit.clear(_content)
	_step_label.text = tr("CC_STEP") % [int(step) + 1, Step.size()]
	# After the roll there is no way back to change primary (no re-roll).
	_back.visible = step != Step.ROLL or not _char.is_rolled()
	_next.text = "CC_START" if step == Step.WEAPON else "CC_NEXT"
	match step:
		Step.IDENTITY: _build_identity()
		Step.PRIMARY: _build_primary()
		Step.ROLL: _build_roll()
		Step.WEAPON: _build_weapon()
	_update_next()


func _update_next() -> void:
	match _step:
		Step.ROLL: _next.disabled = not _char.is_rolled() or _rolling
		Step.WEAPON: _next.disabled = _char.weapon_ids.is_empty()
		_: _next.disabled = false


func _on_back() -> void:
	if _step == Step.IDENTITY or (_step == Step.WEAPON):
		GameState.character = null
		get_tree().change_scene_to_file(SLOT_SCREEN)
	else:
		_show_step((_step - 1) as Step)


func _on_next() -> void:
	if _step == Step.IDENTITY:
		_commit_name()
	if _step == Step.WEAPON:
		GameState.start_run(_char)
	else:
		_show_step((_step + 1) as Step)


# --- Step 1: name + difficulty ---------------------------------------------

func _build_identity() -> void:
	_title.text = "CC_IDENTITY_TITLE"
	UIKit.label("CC_NAME", 9, UIKit.TEXT_DIM, _content)
	# Own text field + built-in Telex: a LineEdit would switch on the OS input
	# method (ibus/Unikey), which on Linux keeps eating game keys afterwards.
	_name_edit = TextInput.new()
	# Start empty (placeholder shows the default) so typing doesn't need erasing.
	_name_edit.text = "" if _char.name == tr("CC_DEFAULT_NAME") else _char.name
	_name_edit.max_length = 16
	_name_edit.placeholder = tr("CC_DEFAULT_NAME")
	_name_edit.telex = TranslationServer.get_locale().begins_with("vi")
	_name_edit.submitted.connect(func(_t: String) -> void: _on_next())
	_content.add_child(_name_edit)
	var name_row := UIKit.hbox(_content, 6)
	var telex_toggle := CheckBox.new()
	telex_toggle.text = "CC_TELEX"
	telex_toggle.add_theme_font_size_override(&"font_size", 8)
	telex_toggle.button_pressed = _name_edit.telex
	telex_toggle.focus_mode = Control.FOCUS_NONE
	telex_toggle.toggled.connect(func(on: bool) -> void:
		_name_edit.telex = on
		_name_edit.grab_focus())
	name_row.add_child(telex_toggle)
	var telex_hint := UIKit.label("CC_TELEX_HINT", 7, UIKit.TEXT_DIM, name_row)
	telex_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	telex_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	UIKit.label("CC_DIFFICULTY", 9, UIKit.TEXT_DIM, _content)
	var row := UIKit.hbox(_content, 4)
	var group := ButtonGroup.new()
	for d: DifficultyData in DataRegistry.difficulties():
		var b := UIKit.button(d.display_name_key, _select_difficulty.bind(d), row)
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = d.id == _char.difficulty_id
	_info = UIKit.label("", 8, UIKit.TEXT, _content)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var warn := UIKit.label("CC_DIFFICULTY_LOCKED", 8, UIKit.DANGER, _content)
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_select_difficulty(_char.get_difficulty())
	UIKit.focus_later(_name_edit)


## Takes the typed name; an empty name falls back to the default one.
func _commit_name() -> void:
	if _name_edit == null:
		return
	var typed := _name_edit.text.strip_edges()
	_char.name = typed if not typed.is_empty() else tr("CC_DEFAULT_NAME")


func _select_difficulty(d: DifficultyData) -> void:
	_char.difficulty_id = d.id
	var loss_key: String = ["CC_LOSS_NONE", "CC_LOSS_BAG", "CC_LOSS_ALL"][d.death_item_loss]
	_info.text = tr("CC_DIFF_INFO") % [
		d.enemy_hp_mult, d.enemy_damage_mult, d.enemy_speed_mult, d.enemy_armor_mult, d.spawn_count_mult,
		UIKit.format_percent(d.death_gold_loss), tr(loss_key),
	]


# --- Step 2: primary attribute ---------------------------------------------

func _build_primary() -> void:
	_title.text = "CC_PRIMARY_TITLE"
	var hint := UIKit.label("CC_PRIMARY_HINT", 8, UIKit.TEXT_DIM, _content)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := UIKit.hbox(_content, 4)
	var group := ButtonGroup.new()
	var first: Button
	for attr: AttributeData in DataRegistry.attributes():
		if not attr.can_be_primary:
			continue
		var b := UIKit.button(attr.name_key, _select_primary.bind(attr), row)
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_color_override(&"font_pressed_color", attr.color)
		b.button_pressed = attr.id == _char.primary
		if b.button_pressed:
			first = b
	_info = UIKit.label("", 9, UIKit.TEXT, _content)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_select_primary(DataRegistry.attribute(_char.primary))
	if first:
		UIKit.focus_later(first)


func _select_primary(attr: AttributeData) -> void:
	_char.primary = attr.id
	_info.text = tr(attr.description_key)


# --- Step 3: stat roll -----------------------------------------------------

func _build_roll() -> void:
	_title.text = "CC_ROLL_TITLE"
	var hint := UIKit.label("CC_ROLL_HINT", 8, UIKit.TEXT_DIM, _content)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var tier_label := UIKit.label("", 14, UIKit.TEXT, _content)
	tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var values := UIKit.hbox(_content, 10)
	values.alignment = BoxContainer.ALIGNMENT_CENTER
	var value_labels := {}
	for attr: AttributeData in DataRegistry.attributes():
		var box := UIKit.vbox(values, 0)
		var name_label := UIKit.label(attr.name_key, 8, attr.color, box)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var v := UIKit.label("?", 16, UIKit.TEXT, box)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_labels[attr.id] = v
	var preview := UIKit.label("", 8, UIKit.TEXT_DIM, _content)
	preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var roll_button := UIKit.button("CC_ROLL", Callable(), _content, 140)
	roll_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var show_result := func() -> void:
		var table: StatRollTable = load(StatRoller.DEFAULT_TABLE_PATH)
		var tier := table.tiers[_char.roll_tier]
		tier_label.text = tr(tier.name_key)
		tier_label.add_theme_color_override(&"font_color", tier.color)
		for id in value_labels:
			value_labels[id].text = str(_char.base_attributes[id])
		var s := AttributeCalculator.compute(_char.get_attribute_points(), _char.primary)
		preview.text = tr("CC_ROLL_PREVIEW") % [s[Stat.MAX_HP], s[Stat.MAX_STAMINA], s[Stat.MAX_MANA], s[Stat.BASE_DAMAGE]]
		roll_button.visible = false

	roll_button.pressed.connect(func() -> void:
		_rolling = true
		roll_button.disabled = true
		_back.visible = false
		var result := StatRoller.roll(_char.primary)
		_char.roll_tier = result.tier
		_char.base_attributes = result.points
		SaveManager.save_character(_char)  # locked in: no re-roll
		for i in 18:
			for id in value_labels:
				value_labels[id].text = str(randi_range(1, 9))
			await get_tree().create_timer(0.05 + i * 0.006).timeout
		show_result.call()
		_rolling = false
		_update_next()
		_next.grab_focus())

	if _char.is_rolled():
		show_result.call()
	else:
		UIKit.focus_later(roll_button)


# --- Step 4: weapon --------------------------------------------------------

func _build_weapon() -> void:
	_title.text = "CC_WEAPON_TITLE"
	var hint := UIKit.label("CC_WEAPON_HINT", 8, UIKit.TEXT_DIM, _content)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 4)
	grid.add_theme_constant_override(&"v_separation", 4)
	_content.add_child(grid)
	var group := ButtonGroup.new()
	var first: Button
	for w: WeaponData in DataRegistry.weapons():
		var b := UIKit.button(w.display_name_key, _select_weapon.bind(w), grid)
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = not _char.weapon_ids.is_empty() and _char.weapon_ids[0] == w.id
		if first == null:
			first = b
	_info = UIKit.label("", 8, UIKit.TEXT, _content)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not _char.weapon_ids.is_empty():
		_select_weapon(DataRegistry.weapon(_char.weapon_ids[0]))
	UIKit.focus_later(first)


func _select_weapon(w: WeaponData) -> void:
	_char.weapon_ids = [w.id]
	var attr := DataRegistry.attribute(w.affinity)
	var lines := PackedStringArray()
	lines.append(tr(w.description_key))
	lines.append(tr("CC_WEAPON_STATS") % [w.damage_mult, w.combo_damage.size(), 1.0 / w.attack_duration, w.stamina_weight])
	if w.can_block:
		lines.append(tr("CC_WEAPON_CAN_BLOCK"))
	if w.mana_cost > 0.0:
		lines.append(tr("CC_WEAPON_MANA") % w.mana_cost)
	var aff := tr("CC_WEAPON_AFFINITY") % tr(attr.name_key)
	if w.affinity == _char.primary:
		aff += " — " + tr("CC_WEAPON_AFFINITY_MATCH")
	lines.append(aff)
	_info.text = "\n".join(lines)
	_update_next()
