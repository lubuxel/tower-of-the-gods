extends Control
## Character creation: name + difficulty -> primary attribute -> stat roll
## (saved immediately, no re-roll) -> starting junk weapon -> start.
## Look: MenuTheme (night tower background, gold headings, framed panels).

const SLOT_SCREEN := "res://ui/slot_select/slot_select.tscn"
const SPENDABLE: Array[StringName] = [&"str", &"agi", &"int"]
const ATTR_ICONS := {&"str": "attr_str.png", &"agi": "attr_agi.png", &"int": "attr_int.png", &"luck": "attr_luck.png"}

enum Step { IDENTITY, PRIMARY, ROLL, WEAPON }

var _step: Step = Step.IDENTITY
var _char: CharacterData
var _rolling := false

var _header: Control
var _content: VBoxContainer
var _panel: PanelContainer
var _back: Button
var _next: Button
var _info: Label
var _name_edit: TextInput
var _weapon_detail: Dictionary = {}


func _ready() -> void:
	if GameState.character and not GameState.character.is_complete():
		_char = GameState.character  # resume an unfinished creation
	else:
		_char = CharacterData.new()
		_char.slot = GameState.pending_slot if GameState.pending_slot >= 0 else SaveManager.first_empty_slot()
		_char.name = tr("CC_DEFAULT_NAME")
	MenuTheme.add_background(self)
	_header = Control.new()
	_header.position = Vector2(104, 6)
	_header.size = Vector2(440, 56)
	add_child(_header)
	_panel = MenuTheme.panel(self, "panel", 10)
	_panel.position = Vector2(110, 66)
	_panel.custom_minimum_size = Vector2(420, 0)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override(&"separation", 5)
	_panel.add_child(_content)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override(&"separation", 18)
	nav.position = Vector2(0, 322)
	nav.size = Vector2(640, 28)
	add_child(nav)
	_back = MenuTheme.button("MENU_BACK", MenuTheme.UI_ART + "icon_prev.png", _on_back, 120)
	_next = MenuTheme.button("CC_NEXT", MenuTheme.UI_ART + "icon_next.png", _on_next, 120)
	nav.add_child(_back)
	nav.add_child(_next)
	_show_step(Step.WEAPON if _char.is_rolled() else Step.IDENTITY)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and _back.visible and not _rolling:
		_on_back()


func _show_step(step: Step) -> void:
	_name_edit = null
	InputManager.disable_text_input()
	_step = step
	UIKit.clear(_content)
	UIKit.clear(_header)
	_weapon_detail = {}
	var titles := ["CC_IDENTITY_TITLE", "CC_PRIMARY_TITLE", "CC_ROLL_TITLE", "CC_WEAPON_TITLE"]
	MenuTheme.heading(_header, tr(titles[step]), tr("CC_STEP") % [int(step) + 1, Step.size()])
	# After the roll there is no way back to change primary (no re-roll).
	_back.visible = step != Step.ROLL or not _char.is_rolled()
	_next.text = "CC_START" if step == Step.WEAPON else "CC_NEXT"
	_next.icon = MenuTheme.tex(MenuTheme.UI_ART + ("icon_start.png" if step == Step.WEAPON else "icon_next.png"))
	# The weapon step has its own layout (cards + detail panel, no big frame).
	_panel.self_modulate = Color(1, 1, 1, 0) if step == Step.WEAPON else Color.WHITE
	_panel.position = Vector2(110, 58 if step == Step.WEAPON else 66)
	match step:
		Step.IDENTITY: _build_identity()
		Step.PRIMARY: _build_primary()
		Step.ROLL: _build_roll()
		Step.WEAPON: _build_weapon()
	_update_next()
	# The frame keeps its old size when the content shrinks: shrink it to fit.
	_panel.size = Vector2.ZERO
	_panel.reset_size.call_deferred()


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


func _section(text: String) -> Label:
	var l := MenuTheme.label(text, 11, MenuTheme.GOLD, _content)
	l.add_theme_font_override(&"font", MenuTheme.FONT)
	return l


func _text(text: String, size: int = 8, color: Color = MenuTheme.TEXT) -> Label:
	var l := MenuTheme.label(text, size, color, _content)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# --- Step 1: name + difficulty ---------------------------------------------

func _build_identity() -> void:
	_section("CC_NAME")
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
	var telex_hint := MenuTheme.label("CC_TELEX_HINT", 7, MenuTheme.TEXT_DIM, name_row)
	telex_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	telex_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_section("CC_DIFFICULTY")
	var row := UIKit.hbox(_content, 6)
	var group := ButtonGroup.new()
	for d: DifficultyData in DataRegistry.difficulties():
		var col := UIKit.vbox(row, 2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := MenuTheme.choice(d.display_name_key, "", _select_difficulty.bind(d), 92)
		b.button_group = group
		b.button_pressed = d.id == _char.difficulty_id
		col.add_child(b)
		var stats := MenuTheme.label(tr("CC_DIFF_SHORT") % [d.enemy_hp_mult, d.enemy_damage_mult], 7, MenuTheme.TEXT_DIM, col)
		stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info = _text("", 8)
	var warn_row := UIKit.hbox(_content, 4)
	warn_row.add_child(MenuTheme.icon_rect(MenuTheme.tex(MenuTheme.UI_ART + "icon_warn.png")))
	var warn := MenuTheme.label("CC_DIFFICULTY_LOCKED", 8, Color("ff7a6a"), warn_row)
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	_info.text = tr("CC_DIFF_DEATH") % [UIKit.format_percent(d.death_gold_loss), tr(loss_key)]


# --- Step 2: primary attribute ---------------------------------------------

func _build_primary() -> void:
	_text("CC_PRIMARY_HINT", 8, MenuTheme.TEXT_DIM)
	var row := UIKit.hbox(_content, 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var group := ButtonGroup.new()
	var first: Button
	for attr: AttributeData in DataRegistry.attributes():
		if not attr.can_be_primary:
			continue
		var b := MenuTheme.choice(attr.name_key, MenuTheme.UI_ART + ATTR_ICONS.get(attr.id, "attr_str.png"), _select_primary.bind(attr), 128)
		b.button_group = group
		b.button_pressed = attr.id == _char.primary
		row.add_child(b)
		if b.button_pressed:
			first = b
	_info = _text("", 9)
	_info.custom_minimum_size.y = 44
	_select_primary(DataRegistry.attribute(_char.primary))
	if first:
		UIKit.focus_later(first)


func _select_primary(attr: AttributeData) -> void:
	_char.primary = attr.id
	_info.text = tr(attr.description_key)
	_info.add_theme_color_override(&"font_color", attr.color.lerp(Color.WHITE, 0.55))


# --- Step 3: stat roll -----------------------------------------------------

func _build_roll() -> void:
	_text("CC_ROLL_HINT", 8, MenuTheme.TEXT_DIM)
	var tier_label := MenuTheme.label("?", 16, MenuTheme.GOLD, _content)
	tier_label.add_theme_font_override(&"font", MenuTheme.TITLE_FONT)
	tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var values := UIKit.hbox(_content, 26)
	values.alignment = BoxContainer.ALIGNMENT_CENTER
	var value_labels := {}
	for attr: AttributeData in DataRegistry.attributes():
		var box := UIKit.vbox(values, 0)
		var head := UIKit.hbox(box, 2)
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		head.add_child(MenuTheme.icon_rect(MenuTheme.tex(MenuTheme.UI_ART + ATTR_ICONS.get(attr.id, "attr_str.png"))))
		MenuTheme.label(attr.name_key, 9, attr.color, head)
		var v := MenuTheme.label("?", 26, attr.color.lerp(Color.WHITE, 0.25), box)
		v.add_theme_font_override(&"font", MenuTheme.TITLE_FONT)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_labels[attr.id] = v
	var preview := _text("", 8, MenuTheme.TEXT_DIM)
	preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var holder := CenterContainer.new()
	_content.add_child(holder)
	var roll_button := MenuTheme.button("CC_ROLL", MenuTheme.UI_ART + "icon_dice.png", Callable(), 140)
	holder.add_child(roll_button)

	var show_result := func() -> void:
		var table: StatRollTable = load(StatRoller.DEFAULT_TABLE_PATH)
		var tier := table.tiers[_char.roll_tier]
		tier_label.text = tr(tier.name_key)
		tier_label.add_theme_color_override(&"font_color", tier.color.lerp(MenuTheme.GOLD, 0.3))
		for id in value_labels:
			value_labels[id].text = str(_char.base_attributes[id])
		var s := AttributeCalculator.compute(_char.get_attribute_points(), _char.primary)
		preview.text = tr("CC_ROLL_PREVIEW") % [s[Stat.MAX_HP], s[Stat.MAX_STAMINA], s[Stat.MAX_MANA], s[Stat.BASE_DAMAGE]]
		holder.visible = false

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
			AudioManager.play_sfx(&"ui_click", -10.0, 0.2)
			await get_tree().create_timer(0.05 + i * 0.006).timeout
		show_result.call()
		AudioManager.play_sfx(&"buff")
		_rolling = false
		_update_next()
		_next.grab_focus())

	if _char.is_rolled():
		show_result.call()
	else:
		UIKit.focus_later(roll_button)


# --- Step 4: weapon --------------------------------------------------------

func _build_weapon() -> void:
	_text("CC_WEAPON_HINT", 9, MenuTheme.TEXT)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 8)
	_content.add_child(grid)
	var group := ButtonGroup.new()
	var first: Button
	for w: WeaponData in DataRegistry.weapons():
		var b := MenuTheme.card(w.display_name_key, MenuTheme.weapon_icon(w), _select_weapon.bind(w), Vector2(98, 58))
		b.button_group = group
		b.button_pressed = not _char.weapon_ids.is_empty() and _char.weapon_ids[0] == w.id
		grid.add_child(b)
		if first == null or b.button_pressed:
			first = b
	# detail panel: big icon + name + description + numbers
	var detail := MenuTheme.panel(_content, "panel", 8)
	detail.custom_minimum_size.y = 86
	var row := UIKit.hbox(detail, 10)
	var big := TextureRect.new()
	big.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	big.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	big.custom_minimum_size = Vector2(64, 64)
	row.add_child(big)
	var col := UIKit.vbox(row, 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name := MenuTheme.label("", 13, MenuTheme.GOLD, col)
	name.add_theme_font_override(&"font", MenuTheme.FONT)
	_info = MenuTheme.label("", 8, MenuTheme.TEXT, col)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var stats := MenuTheme.label("", 8, MenuTheme.TEXT_DIM, col)
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_weapon_detail = {"icon": big, "name": name, "stats": stats}
	if _char.weapon_ids.is_empty():
		_info.text = tr("CC_WEAPON_PICK")
	else:
		_select_weapon(DataRegistry.weapon(_char.weapon_ids[0]))
	UIKit.focus_later(first)


func _select_weapon(w: WeaponData) -> void:
	_char.weapon_ids = [w.id]
	var attr := DataRegistry.attribute(w.affinity)
	if not _weapon_detail.is_empty():
		_weapon_detail.icon.texture = MenuTheme.weapon_icon(w)
		_weapon_detail.name.text = tr(w.display_name_key)
		var lines := PackedStringArray([tr("CC_WEAPON_STATS") % [w.damage_mult, w.combo_damage.size(), 1.0 / w.attack_duration, w.stamina_weight]])
		var extra := PackedStringArray()
		if w.can_block:
			extra.append(tr("CC_WEAPON_CAN_BLOCK"))
		if w.mana_cost > 0.0:
			extra.append(tr("CC_WEAPON_MANA") % w.mana_cost)
		var aff := tr("CC_WEAPON_AFFINITY") % tr(attr.name_key)
		if w.affinity == _char.primary:
			aff += " — " + tr("CC_WEAPON_AFFINITY_MATCH")
		extra.append(aff)
		lines.append(" · ".join(extra))
		_weapon_detail.stats.text = "\n".join(lines)
	if _info:
		_info.text = tr(w.description_key)
	_update_next()
