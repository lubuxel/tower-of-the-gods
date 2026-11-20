class_name SkillBoard
extends VBoxContainer
## The four skill slots (U / I / O / P) as big icon boxes, then every owned
## skill as an icon grid. With `editable`, pick a skill then a slot (or a slot
## then a skill) to put it there — nothing changes on a single click.
## `info` is called with (title, body, icon, color) whenever an entry is
## focused / hovered.

signal changed

const KEYS := ["U", "I", "O", "P"]
const SLOT_SIZE := 34.0
const CELL_SIZE := 26.0

var c: CharacterData
var player: Player
var editable := false
var columns := 8
var info: Callable
var _sel_skill: StringName = &""
var _sel_slot := -1
var _focus_key := ""
var _hint: Label
var first_focus: Button


func setup(p_c: CharacterData, p_player: Player, p_editable: bool, p_info: Callable, p_columns: int = 8) -> SkillBoard:
	c = p_c
	player = p_player
	editable = p_editable
	info = p_info
	columns = p_columns
	add_theme_constant_override(&"separation", 3)
	build()
	return self


func build() -> void:
	UIKit.clear(self)
	first_focus = null
	var to_focus: Button
	MenuTheme.section(self, "SK_SLOTS", MenuTheme.UI_ART + "icon_tab_skills.png", 9)
	var slots := UIKit.hbox(self, 6)
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	var picked := DataRegistry.skill(_sel_skill) if _sel_skill != &"" else null
	for i in CharacterData.SKILL_SLOTS:
		var col := UIKit.vbox(slots, 1)
		var sid: StringName = c.skill_slots[i]
		var s := DataRegistry.skill(sid) if sid != &"" else null
		var sealed := player != null and player.skills.is_sealed(i)
		var border := UIKit.DANGER if sealed else (s.color if s else ItemUI.CELL_BORDER)
		var b := ItemUI.icon_cell(col, ItemUI.art_icon("skills", sid) if s else null, SLOT_SIZE, border)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if s and ItemUI.art_icon("skills", sid) == null:
			b.text = tr(s.name_key).left(2)
			b.add_theme_font_size_override(&"font_size", 9)
		if sealed:
			ItemUI.cell_tag(b, "✕", UIKit.DANGER, 1, 9)
		ItemUI.cell_tag(b, KEYS[i], MenuTheme.GOLD, 0, 8)
		if i == SkillComponent.ULTIMATE_SLOT:
			ItemUI.cell_tag(b, "★", Color("ff9a5a"), 3, 8)
		ItemUI.set_cell_selected(b, _sel_slot == i)
		if picked and not SkillComponent.fits_slot(picked, i):
			b.modulate = Color(1, 1, 1, 0.35)
		var name := tr(s.name_key) if s else tr("SKILL_EMPTY")
		var under := MenuTheme.label(name, 7, s.color.lightened(0.25) if s else MenuTheme.TEXT_DIM, col)
		under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		under.custom_minimum_size.x = 64
		under.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var show := _show_slot.bind(i)
		b.focus_entered.connect(show)
		b.mouse_entered.connect(show)
		b.pressed.connect(_press_slot.bind(i))
		if first_focus == null:
			first_focus = b
		if _focus_key == "slot:%d" % i:
			to_focus = b
	if editable:
		_hint = MenuTheme.label(_hint_text(), 8, MenuTheme.TEXT_DIM, self)
		_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MenuTheme.section(self, tr("SK_ALL") % c.skill_ids.size(), "", 9)
	var frame := MenuTheme.box(self, 4)
	if c.skill_ids.is_empty():
		var none := MenuTheme.label("SK_NONE", 8, MenuTheme.TEXT_DIM, frame)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size.x = columns * (CELL_SIZE + 2)
	var grid := ItemUI.grid(frame, columns, 2)
	var shown := 0
	for sid in c.skill_ids:
		var s := DataRegistry.skill(sid)
		if s == null:
			continue
		shown += 1
		var icon := ItemUI.art_icon("skills", sid)
		var b := ItemUI.icon_cell(grid, icon, CELL_SIZE, s.color)
		if icon == null:
			b.text = tr(s.name_key).left(2)
			b.add_theme_font_size_override(&"font_size", 8)
		var slot := c.skill_slots.find(sid)
		if slot >= 0:
			ItemUI.cell_tag(b, KEYS[slot], MenuTheme.GOLD, 3)
		if s.is_ultimate:
			ItemUI.cell_tag(b, "★", Color("ff9a5a"), 1)
		ItemUI.set_cell_selected(b, _sel_skill == sid)
		var show := _show_skill.bind(s)
		b.focus_entered.connect(show)
		b.mouse_entered.connect(show)
		b.pressed.connect(_press_skill.bind(s))
		if first_focus == null:
			first_focus = b
		if _focus_key == "skill:" + String(sid):
			to_focus = b
	# Keep the grid a steady size: pad with empty cells to full rows (min 2 rows).
	var total := maxi(columns * 2, ceili(shown / float(columns)) * columns) if shown > 0 else 0
	for k in total - shown:
		var e := ItemUI.icon_cell(grid, null, CELL_SIZE)
		e.focus_mode = Control.FOCUS_NONE
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if editable:
		var row := UIKit.hbox(self, 6)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var clear := MenuTheme.button("SB_CLEAR", MenuTheme.UI_ART + "icon_trash.png", _clear_slot, 120, 9)
		clear.disabled = _sel_slot < 0 or c.skill_slots[_sel_slot] == &""
		row.add_child(clear)
	if to_focus:
		UIKit.focus_later(to_focus)


func _hint_text() -> String:
	if _sel_skill != &"":
		var s := DataRegistry.skill(_sel_skill)
		return tr("SB_PICKED") % tr(s.name_key)
	if _sel_slot >= 0:
		return tr("SB_SLOT_PICKED") % KEYS[_sel_slot]
	return tr("CAMPFIRE_SKILLS_HINT")


func _set_hint(text: String, color: Color = MenuTheme.TEXT_DIM) -> void:
	if _hint:
		_hint.text = text
		_hint.add_theme_color_override(&"font_color", color)


func _press_slot(i: int) -> void:
	_focus_key = "slot:%d" % i
	if not editable:
		return
	if player and player.skills.is_sealed(i):
		_set_hint(tr("SKILL_SEALED"), UIKit.DANGER)
		return
	if _sel_skill != &"":
		var s := DataRegistry.skill(_sel_skill)
		if not SkillComponent.fits_slot(s, i):
			_set_hint(tr("SB_WRONG_SLOT"), UIKit.DANGER)
			return
		_assign(i, s)
		return
	_sel_slot = -1 if _sel_slot == i else i
	build()


func _press_skill(s: SkillData) -> void:
	_focus_key = "skill:" + String(s.id)
	if not editable:
		return
	if _sel_slot >= 0:
		if not SkillComponent.fits_slot(s, _sel_slot) or (player and player.skills.is_sealed(_sel_slot)):
			_set_hint(tr("SB_WRONG_SLOT"), UIKit.DANGER)
			return
		_assign(_sel_slot, s)
		return
	_sel_skill = &"" if _sel_skill == s.id else s.id
	build()


func _assign(i: int, s: SkillData) -> void:
	c.set_skill_slot(i, s.id)
	_sel_skill = &""
	_sel_slot = -1
	_focus_key = "slot:%d" % i
	if player:
		player.setup_from_character(c)
	changed.emit()
	build()
	_set_hint(tr("SB_ASSIGNED") % [tr(s.name_key), KEYS[i]], Color("7ad86a"))


func _clear_slot() -> void:
	if _sel_slot < 0:
		return
	c.skill_slots[_sel_slot] = &""
	_focus_key = "slot:%d" % _sel_slot
	_sel_slot = -1
	if player:
		player.setup_from_character(c)
	changed.emit()
	build()


func _show_slot(i: int) -> void:
	if not info.is_valid():
		return
	if player and player.skills.is_sealed(i):
		info.call(tr("SKILL_SEALED"), "", MenuTheme.tex(MenuTheme.UI_ART + "icon_warn.png"), UIKit.DANGER)
		return
	var sid: StringName = c.skill_slots[i]
	var s := DataRegistry.skill(sid) if sid != &"" else null
	if s:
		_show_skill(s)
	else:
		var body := tr("SB_ULT") if i == SkillComponent.ULTIMATE_SLOT else ""
		info.call("[%s] %s" % [KEYS[i], tr("SKILL_EMPTY")], body if not editable else tr("CAMPFIRE_SKILLS_HINT"), MenuTheme.tex(MenuTheme.UI_ART + "icon_info.png"), MenuTheme.TEXT_DIM)


func _show_skill(s: SkillData) -> void:
	if info.is_valid():
		info.call(tr(s.name_key), "\n".join(describe(s, c)), ItemUI.art_icon("skills", s.id), s.color.lightened(0.2))


## Source, cost, description and slot of a skill.
static func describe(s: SkillData, ch: CharacterData) -> PackedStringArray:
	var lines := PackedStringArray([skill_source(s, ch)])
	lines.append(FloorUI.skill_cost_line(s))
	if s.description_key != "":
		lines.append(TranslationServer.translate(s.description_key))
	var slot := ch.skill_slots.find(s.id)
	lines.append(TranslationServer.translate("SK_IN_SLOT") % KEYS[slot] if slot >= 0 else TranslationServer.translate("SK_NOT_SLOTTED"))
	return lines


## "War god" / "STR training".
static func skill_source(s: SkillData, ch: CharacterData) -> String:
	if s.source == SkillData.Source.TRAINING:
		for t: TrainingTrack in DataRegistry.training_tracks():
			if s in t.skill_pool:
				var a := DataRegistry.attribute(t.attribute)
				return TranslationServer.translate("SK_FROM_TRAINING") % (TranslationServer.translate(a.name_key) if a else String(t.attribute))
		return TranslationServer.translate("SK_FROM_TRAINING") % "?"
	for bid in ch.buffs:
		var b := DataRegistry.buff(bid)
		if b and b.grants_skill == s and b.god:
			return TranslationServer.translate(b.god.name_key)
	return TranslationServer.translate("SK_FROM_GOD")
