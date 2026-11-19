class_name FloorUI
extends CanvasLayer
## All modal screens of a floor. Each `show_*` / `choose_*` is awaitable:
##   var buff: BuffData = await ui.choose_buff(offers, character)
## The game is paused while a modal is open.

signal _closed(value: Variant)

const MAIN_MENU := "res://ui/main_menu/main_menu.tscn"
const SLOT_KEYS := ["U", "I", "O", "P"]

var _modal: Control
var _busy := false
## What Esc does on the current modal (empty = Esc ignored, e.g. reward choices).
var _cancel: Callable
var _banner: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_busy() -> bool:
	return _busy


# --- Generic modal --------------------------------------------------------------

func _open(width: float = 360.0) -> VBoxContainer:
	_close_modal()
	_cancel = Callable()
	_busy = true
	get_tree().paused = true
	_modal = Control.new()
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_modal)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.add_child(center)
	var panel := UIKit.panel(center, UIKit.PANEL, 10)
	panel.custom_minimum_size.x = width
	return UIKit.vbox(panel, 6)


func _close(value: Variant = null) -> void:
	_close_modal()
	_busy = false
	get_tree().paused = false
	_closed.emit(value)


func _close_modal() -> void:
	if _modal:
		_modal.queue_free()
		_modal = null


func _title(box: Control, text: String, color: Color = UIKit.ACCENT) -> Label:
	var l := UIKit.label(text, 14, color, box)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _text(box: Control, text: String, size: int = 9, color: Color = UIKit.TEXT) -> Label:
	var l := UIKit.label(text, size, color, box)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _center_button(box: Control, text: String, cb: Callable) -> Button:
	var b := UIKit.button(text, cb, box, 140)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UIKit.focus_later(b)
	return b


# --- Banner ---------------------------------------------------------------------

func banner(title: String, subtitle: String = "") -> void:
	if _banner:
		_banner.queue_free()
	_banner = UIKit.label(title + ("\n" + subtitle if subtitle != "" else ""), 14, UIKit.ACCENT, self)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.position = Vector2(80, 70)
	_banner.custom_minimum_size = Vector2(480, 0)
	_banner.size = Vector2(480, 40)
	_banner.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override(&"outline_size", 4)
	var tween := _banner.create_tween()
	tween.tween_interval(2.2)
	tween.tween_property(_banner, "modulate:a", 0.0, 0.8)


# --- Results --------------------------------------------------------------------

func show_results(r: Dictionary) -> void:
	var box := _open(300)
	_title(box, "RESULT_TITLE")
	var grade := UIKit.label("%s  %d%%" % [r.grade, roundi(r.total * 100.0)], 28, Color("ffd36b") if r.passed else UIKit.TEXT_DIM, box)
	grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for row in [["RESULT_HP", r.hp, tr("RESULT_HP_DETAIL") % roundi(r.damage)],
			["RESULT_TIME", r.time, tr("RESULT_TIME_DETAIL") % roundi(r.seconds)],
			["RESULT_SKILL", r.skill, tr("RESULT_SKILL_DETAIL") % [r.parries, r.hits]]]:
		var h := UIKit.hbox(box, 6)
		var l := UIKit.label(row[0], 9, UIKit.TEXT, h)
		l.custom_minimum_size.x = 80
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(90, 8)
		bar.show_percentage = false
		bar.value = row[1] * 100.0
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bar)
		UIKit.label(row[2], 8, UIKit.TEXT_DIM, h)
	_text(box, "RESULT_PASSED" if r.passed else "RESULT_FAILED", 9, Color("5ccf6a") if r.passed else Color("ff9f40"))
	_center_button(box, "CC_NEXT", _close)
	await _closed


# --- Buff choice ----------------------------------------------------------------

func choose_buff(offers: Array[BuffData], c: CharacterData) -> BuffData:
	var box := _open(600)
	_title(box, "BUFF_TITLE")
	var row := UIKit.hbox(box, 6)
	for b in offers:
		var level := c.get_buff_level(b.id) + 1 if c else 1
		_buff_card(row, b, level)
	return await _closed


func _buff_card(row: Control, b: BuffData, level: int) -> void:
	var card := UIKit.panel(row, UIKit.PANEL_LIGHT, 6)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 190
	var v := UIKit.vbox(card, 3)
	var god_color: Color = b.god.color if b.god else UIKit.TEXT
	UIKit.label(tr(b.god.name_key) if b.god else "", 9, god_color, v)
	if b.is_dark():
		UIKit.label("BUFF_DARK_GOD", 7, UIKit.DANGER, v)
	var name := UIKit.label(tr(b.name_key) + ("  Lv%d" % level if b.max_level > 1 else ""), 11, UIKit.TEXT, v)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIKit.label(BuffData.RARITY_KEYS[b.rarity], 8, BuffData.RARITY_COLORS[b.rarity], v)
	for line in BuffOffer.describe_modifiers(b.costs, level):
		_text(v, line, 8, Color("ff8a8a"))  # the price, in red
	for line in buff_lines(b, level, false):
		_text(v, line, 8, UIKit.TEXT)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	var pick := UIKit.button("BUFF_PICK", _close.bind(b), v)
	if row.get_child_count() == 1:
		UIKit.focus_later(pick)


## Description lines of a buff at a given level (stats, attributes, skill, special).
static func buff_lines(b: BuffData, level: int, include_costs: bool = true) -> PackedStringArray:
	var lines := BuffOffer.describe_modifiers(b.benefits, level)
	if include_costs:
		lines.append_array(BuffOffer.describe_modifiers(b.costs, level))
	for attr in b.attribute_bonus:
		var a := DataRegistry.attribute(attr)
		lines.append("%+d %s" % [b.attribute_bonus[attr] * level, TranslationServer.translate(a.name_key) if a else String(attr)])
	if b.grants_skill:
		lines.append(TranslationServer.translate("BUFF_GRANTS_SKILL") % TranslationServer.translate(b.grants_skill.name_key))
		lines.append(TranslationServer.translate(b.grants_skill.description_key))
	if b.description_key != "":
		lines.append(TranslationServer.translate(b.description_key))
	return lines


# --- Training choice ------------------------------------------------------------

func choose_training(attr: AttributeData, choices: Array[SkillData]) -> SkillData:
	var box := _open(560)
	_title(box, tr("TRAINING_TITLE") % tr(attr.name_key), attr.color)
	_text(box, "TRAINING_HINT", 8, UIKit.TEXT_DIM)
	var row := UIKit.hbox(box, 6)
	for s in choices:
		var card := UIKit.panel(row, UIKit.PANEL_LIGHT, 6)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := UIKit.vbox(card, 3)
		UIKit.label(s.name_key, 11, s.color, v)
		_text(v, s.description_key, 8)
		_text(v, skill_cost_line(s), 7, UIKit.TEXT_DIM)
		var pick := UIKit.button("BUFF_PICK", _close.bind(s), v)
		if row.get_child_count() == 1:
			UIKit.focus_later(pick)
	return await _closed


static func skill_cost_line(s: SkillData) -> String:
	var parts := PackedStringArray()
	if s.mana_cost > 0.0:
		parts.append("%d %s" % [s.mana_cost, TranslationServer.translate("STAT_MANA")])
	if s.stamina_cost > 0.0:
		parts.append("%d %s" % [s.stamina_cost, TranslationServer.translate("STAT_STAMINA")])
	if s.hp_cost_ratio > 0.0:
		parts.append("%d%% %s" % [roundi(s.hp_cost_ratio * 100.0), TranslationServer.translate("STAT_HP")])
	parts.append(TranslationServer.translate("SKILL_COOLDOWN") % s.cooldown)
	if s.is_ultimate:
		parts.append(TranslationServer.translate("SKILL_ULTIMATE"))
	return " · ".join(parts)


# --- Campfire -------------------------------------------------------------------

func open_campfire(player: Player) -> void:
	var c := GameState.character
	# Training rewards first.
	while c and c.get_pending_training() != &"":
		var attr_id := c.get_pending_training()
		var skill := await choose_training(DataRegistry.attribute(attr_id), c.get_training_choices(attr_id))
		c.claim_training(attr_id, skill)
		player.setup_from_character(c)
	_campfire_page(player, "main")
	await _closed


func _campfire_page(player: Player, page: String) -> void:
	var c := GameState.character
	var box := _open(380)
	_title(box, "CAMPFIRE_TITLE")
	_cancel = _close if page == "main" else _campfire_page.bind(player, "main")
	match page:
		"main":
			if c:
				_text(box, tr("CAMPFIRE_INFO") % [c.name, c.unspent_points, c.gold], 9, UIKit.TEXT_DIM)
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override(&"h_separation", 6)
			grid.add_theme_constant_override(&"v_separation", 6)
			box.add_child(grid)
			var rest := UIKit.button("CAMPFIRE_REST", func() -> void:
				player.health.refill()
				player.mana.refill()
				player.stamina.refill()
				_campfire_page(player, "rested"), grid, 170)
			UIKit.focus_later(rest)
			var stats_b := UIKit.button(tr("CAMPFIRE_STATS") + (" (%d)" % c.unspent_points if c and c.unspent_points > 0 else ""), _campfire_page.bind(player, "stats"), grid, 170)
			stats_b.disabled = c == null
			var skills_b := UIKit.button("CAMPFIRE_SKILLS", _campfire_page.bind(player, "skills"), grid, 170)
			skills_b.disabled = c == null
			var save_b := UIKit.button("CAMPFIRE_SAVE", func() -> void:
				GameState.save()
				_campfire_page(player, "saved"), grid, 170)
			save_b.disabled = c == null
			var shop := UIKit.button("CAMPFIRE_SHOP", Callable(), grid, 170)
			shop.disabled = true
			shop.tooltip_text = tr("MENU_COMING_SOON")
			UIKit.button("CAMPFIRE_DEPART", _close, grid, 170)
		"rested", "saved":
			_text(box, "CAMPFIRE_RESTED" if page == "rested" else "CAMPFIRE_SAVED", 10, Color("5ccf6a"))
			_center_button(box, "MENU_BACK", _campfire_page.bind(player, "main"))
		"stats":
			_stats_page(box, player, c)
		"skills":
			_skills_page(box, player, c)


func _stats_page(box: VBoxContainer, player: Player, c: CharacterData) -> void:
	_text(box, tr("CAMPFIRE_POINTS") % c.unspent_points, 10, UIKit.ACCENT)
	var first: Button
	for attr: AttributeData in DataRegistry.attributes():
		var h := UIKit.hbox(box, 6)
		var name := tr(attr.name_key) + (" ★" if attr.id == c.primary else "")
		var l := UIKit.label(name, 10, attr.color, h)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIKit.label(str(c.get_attribute(attr.id)), 10, UIKit.TEXT, h)
		if attr.can_spend_points:
			var plus := UIKit.button("+", func() -> void:
				if c.spend_point(attr.id):
					player.setup_from_character(c)
					GameState.save()
					if c.get_pending_training() != &"":
						var attr_id := c.get_pending_training()
						var skill := await choose_training(DataRegistry.attribute(attr_id), c.get_training_choices(attr_id))
						c.claim_training(attr_id, skill)
						player.setup_from_character(c)
						GameState.save()
				_campfire_page(player, "stats"), h, 28)
			plus.disabled = c.unspent_points <= 0
			if first == null and not plus.disabled:
				first = plus
	_text(box, "CAMPFIRE_STATS_HINT", 8, UIKit.TEXT_DIM)
	var back := _center_button(box, "MENU_BACK", _campfire_page.bind(player, "main"))
	if first:
		UIKit.focus_later(first)
	else:
		UIKit.focus_later(back)


func _skills_page(box: VBoxContainer, player: Player, c: CharacterData) -> void:
	_text(box, "CAMPFIRE_SKILLS_HINT", 8, UIKit.TEXT_DIM)
	for i in SkillComponent.SLOT_COUNT:
		var h := UIKit.hbox(box, 6)
		var key := UIKit.label("[%s]" % SLOT_KEYS[i], 10, UIKit.ACCENT, h)
		key.custom_minimum_size.x = 26
		var opt := OptionButton.new()
		opt.add_theme_font_size_override(&"font_size", 9)
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt.add_item(tr("SKILL_EMPTY"))
		opt.set_item_metadata(0, &"")
		for sid in c.skill_ids:
			var s := DataRegistry.skill(sid)
			if s and SkillComponent.fits_slot(s, i):
				opt.add_item(tr(s.name_key))
				opt.set_item_metadata(opt.item_count - 1, s.id)
				if c.skill_slots[i] == s.id:
					opt.select(opt.item_count - 1)
		if player.skills.is_sealed(i):
			opt.disabled = true
			opt.tooltip_text = tr("SKILL_SEALED")
		opt.item_selected.connect(func(idx: int) -> void:
			c.set_skill_slot(i, opt.get_item_metadata(idx))
			player.setup_from_character(c)
			_campfire_page(player, "skills"))
		h.add_child(opt)
	if not c.buffs.is_empty():
		UIKit.label("CAMPFIRE_BUFFS", 9, UIKit.TEXT_DIM, box)
		var buffs_text := PackedStringArray()
		for id in c.buffs:
			var b := DataRegistry.buff(id)
			if b:
				buffs_text.append("%s (%s) Lv%d" % [tr(b.name_key), tr(b.god.name_key), c.buffs[id]])
		_text(box, ", ".join(buffs_text), 8)
	_center_button(box, "MENU_BACK", _campfire_page.bind(player, "main"))


# --- Death / pause / messages ------------------------------------------------

func show_death(where: String) -> void:
	var box := _open(300)
	_title(box, "DEATH_TITLE", UIKit.DANGER)
	if where != "":
		_text(box, where, 9)
	_center_button(box, "DEATH_CONTINUE", _close)
	await _closed


func open_pause_menu() -> void:
	var box := _open(220)
	_cancel = _close
	_title(box, "PAUSE_TITLE")
	_center_button(box, "PAUSE_RESUME", _close)
	var quit := UIKit.button("PAUSE_SAVE_QUIT", func() -> void:
		GameState.save()
		_close()
		get_tree().change_scene_to_file(MAIN_MENU), box, 140)
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _unhandled_input(event: InputEvent) -> void:
	if _busy and _cancel.is_valid() and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		_cancel.call()
