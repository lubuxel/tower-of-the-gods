class_name CharacterPanel
extends CanvasLayer
## Tab: pauses the game and shows two pages (switch with the tab buttons
## or Q / E):
##   0 Character & gear: stats, equipment, bag. Click a bag item to equip,
##     an equipped item to take it off.
##   1 Skills & blessings: U/I/O/P slots, every owned skill, active buffs,
##     training progress.
## The box at the bottom shows details of the focused entry.

const SHOWN_STATS: Array[Array] = [
	[Stat.MAX_HP, "STAT_HP", "%d"],
	[Stat.HP_REGEN, "STAT_HP_REGEN", "%.1f/s"],
	[Stat.MAX_STAMINA, "STAT_STAMINA", "%d"],
	[Stat.STAMINA_REGEN, "STAT_STAMINA_REGEN", "%.1f/s"],
	[Stat.MAX_MANA, "STAT_MANA", "%d"],
	[Stat.MANA_REGEN, "STAT_MANA_REGEN", "%.2f/s"],
	[Stat.BASE_DAMAGE, "STAT_BASE_DAMAGE", "%.1f"],
	[Stat.ATTACK_SPEED, "STAT_ATTACK_SPEED", "x%.2f"],
	[Stat.MOVE_SPEED, "STAT_MOVE_SPEED", "%d"],
	[Stat.CRIT_CHANCE, "STAT_CRIT", "pct"],
	[Stat.COOLDOWN_REDUCTION, "STAT_CDR", "pct"],
	[Stat.ARMOR, "STAT_ARMOR", "%d"],
]

var _root: Control
var _body: HBoxContainer
var _details: Label
var _message: Label
var _paused_by_me := false
var _page := 0
var _tabs: Array[Button] = []
const SLOT_KEYS := ["U", "I", "O", "P"]


func _ready() -> void:
	add_to_group(&"character_panel")
	layer = 25  # above the floor banner
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := UIKit.panel(center, Color(UIKit.PANEL, 0.97), 8)
	panel.custom_minimum_size = Vector2(612, 0)
	var col := UIKit.vbox(panel, 4)
	var header := UIKit.hbox(col, 6)
	for i in 2:
		var b := UIKit.button(["CP_TAB_CHARACTER", "CP_TAB_SKILLS"][i], _set_page.bind(i), header, 150)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		_tabs.append(b)
	var hint := UIKit.label("CP_TAB_HINT", 8, UIKit.TEXT_DIM, header)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_body = UIKit.hbox(col, 8)
	var bottom := UIKit.hbox(col, 6)
	_details = ItemUI.details_label(bottom, 62)
	_details.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message = UIKit.label("", 8, UIKit.ACCENT, bottom)
	_message.custom_minimum_size.x = 150
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func is_open() -> bool:
	return _root.visible


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and (event.is_action_pressed(&"swap_weapon") or event.is_action_pressed(&"interact")):
		_set_page(1 - _page)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"inventory") or (is_open() and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"))):
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if not is_open() and get_tree().paused:
		return  # another menu (campfire, results...) owns the screen
	_root.visible = not _root.visible
	if _root.visible:
		_paused_by_me = true
		get_tree().paused = true
		_message.text = ""
		refresh()
	elif _paused_by_me:
		_paused_by_me = false
		get_tree().paused = false


func _set_page(i: int) -> void:
	_page = i
	_message.text = ""
	refresh()


func refresh() -> void:
	UIKit.clear(_body)
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == _page)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var c := GameState.character
	if _page == 1:
		_details.text = tr("SK_HINT")
		_build_skills_page(player, c)
		return
	_details.text = tr("INV_HINT")
	_build_stats(player, c)
	if c == null:
		return
	var first := _build_equipment(player, c)
	_build_bag(player, c)
	if first:
		UIKit.focus_later(first)


func _build_stats(player: Player, c: CharacterData) -> void:
	var box := UIKit.vbox(_body, 1)
	box.custom_minimum_size.x = 150
	UIKit.label(c.name if c else tr("CP_NO_CHARACTER"), 12, UIKit.ACCENT, box)
	if c:
		var diff := c.get_difficulty()
		UIKit.label("%s · %s %s" % [tr(diff.display_name_key), tr("CP_FLOOR"), c.current_floor], 8, UIKit.TEXT_DIM, box)
		UIKit.label(tr("CP_LEVEL") % [c.level, c.exp, CharacterData.exp_to_next(c.level)], 8, Color("8fd0ff"), box)
		UIKit.label(tr("HUD_GOLD") % c.gold, 8, UIKit.ACCENT, box)
	if player == null:
		return
	var attrs := UIKit.hbox(box, 6)
	for attr: AttributeData in DataRegistry.attributes():
		var name := tr(attr.name_key) + (" ★" if attr.id == player.primary_attribute else "")
		UIKit.label("%s %d" % [name, int(player.stats.get_stat(attr.id))], 8, attr.color, attrs)
	for entry in SHOWN_STATS:
		var row := UIKit.hbox(box, 4)
		var l := UIKit.label(entry[1], 8, UIKit.TEXT, row)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := player.stats.get_stat(entry[0])
		UIKit.label(UIKit.format_percent(v) if entry[2] == "pct" else entry[2] % v, 8, UIKit.TEXT, row)


func _build_equipment(player: Player, c: CharacterData) -> Button:
	var box := UIKit.vbox(_body, 2)
	box.custom_minimum_size.x = 210
	UIKit.label("INV_EQUIPPED", 9, UIKit.TEXT_DIM, box)
	var first: Button
	for slot: StringName in CharacterData.EQUIP_SLOTS:
		var row := UIKit.hbox(box, 4)
		var key := UIKit.label(ItemUI.SLOT_KEYS[slot], 8, UIKit.TEXT_DIM, row)
		key.custom_minimum_size.x = 52
		var it := c.get_equipped(slot)
		var b: Button
		if it:
			b = ItemUI.item_button(row, it, _unequip.bind(player, c, slot), _details)
		else:
			b = UIKit.button("INV_EMPTY", Callable(), row)
			b.add_theme_font_size_override(&"font_size", 8)
			b.add_theme_color_override(&"font_color", UIKit.TEXT_DIM)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if first == null:
			first = b
	return first


func _build_bag(player: Player, c: CharacterData) -> void:
	var box := UIKit.vbox(_body, 2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIKit.label(tr("INV_BAG") % [c.inventory.size(), CharacterData.BAG_SIZE], 9, UIKit.TEXT_DIM, box)
	var list := ItemUI.scroll_list(box, 170)
	if c.inventory.is_empty():
		UIKit.label("INV_BAG_EMPTY", 8, UIKit.TEXT_DIM, list)
	for it in c.inventory:
		var b := ItemUI.item_button(list, it, _equip.bind(player, c, it), _details)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var potions := PackedStringArray()
	for p: ConsumableData in DataRegistry.consumables():
		var key := InputManager.key_label(p.action)
		potions.append("%s x%d [%s]" % [tr(p.display_name_key), c.consumable_count(p.id), key])
	_text_small(box, "  ".join(potions))


func _text_small(box: Node, text: String) -> void:
	var l := UIKit.label(text, 8, UIKit.TEXT, box)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _equip(player: Player, c: CharacterData, it: ItemInstance) -> void:
	var err := c.equip_error(it)
	if err != "" or not c.equip(it):
		_message.text = tr(err if err != "" else "ITEM_NOT_EQUIPPABLE")
		_message.add_theme_color_override(&"font_color", UIKit.DANGER)
		return
	_after_change(player, c, tr("INV_EQUIPPED_MSG") % it.display_name())


func _unequip(player: Player, c: CharacterData, slot: StringName) -> void:
	var it := c.get_equipped(slot)
	if not c.unequip(slot):
		var last_weapon: bool = CharacterData.EQUIP_SLOTS[slot] == ItemData.Slot.WEAPON
		_message.text = tr("INV_LAST_WEAPON" if last_weapon and not c.is_bag_full() else "BAG_FULL")
		_message.add_theme_color_override(&"font_color", UIKit.DANGER)
		return
	_after_change(player, c, tr("INV_UNEQUIPPED_MSG") % it.display_name())


func _after_change(player: Player, c: CharacterData, msg: String) -> void:
	if player:
		player.setup_from_character(c)
	_message.text = msg
	_message.add_theme_color_override(&"font_color", Color("5ccf6a"))
	refresh()


# --- Page 2: skills & blessings -------------------------------------------------

func _build_skills_page(player: Player, c: CharacterData) -> void:
	if c == null:
		UIKit.label("CP_NO_CHARACTER", 9, UIKit.TEXT_DIM, _body)
		return
	var first: Button
	# Left: slots + all skills
	var left := UIKit.vbox(_body, 2)
	left.custom_minimum_size.x = 300
	UIKit.label("SK_SLOTS", 9, UIKit.TEXT_DIM, left)
	for i in CharacterData.SKILL_SLOTS:
		var row := UIKit.hbox(left, 4)
		var key := UIKit.label("[%s]" % SLOT_KEYS[i], 9, UIKit.ACCENT, row)
		key.custom_minimum_size.x = 26
		var sid: StringName = c.skill_slots[i]
		var s := DataRegistry.skill(sid) if sid != &"" else null
		var b: Button
		if player and player.skills.is_sealed(i):
			b = _entry(row, tr("SKILL_SEALED"), UIKit.DANGER, func() -> void: _details.text = tr("SKILL_SEALED"))
		elif s:
			b = _entry(row, tr(s.name_key), s.color.lightened(0.2), _show_skill.bind(s, c))
		else:
			b = _entry(row, tr("SKILL_EMPTY"), UIKit.TEXT_DIM, func() -> void: _details.text = tr("SK_EMPTY_SLOT"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if first == null:
			first = b
	UIKit.label(tr("SK_ALL") % c.skill_ids.size(), 9, UIKit.TEXT_DIM, left)
	var list := ItemUI.scroll_list(left, 92)
	if c.skill_ids.is_empty():
		var none := UIKit.label("SK_NONE", 8, UIKit.TEXT_DIM, list)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for sid in c.skill_ids:
		var s := DataRegistry.skill(sid)
		if s:
			var slot := c.skill_slots.find(sid)
			var text := tr(s.name_key) + ("  [%s]" % SLOT_KEYS[slot] if slot >= 0 else "") + "  · " + _skill_source(s, c)
			_entry(list, text, s.color.lightened(0.2), _show_skill.bind(s, c)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Right: blessings + training progress
	var right := UIKit.vbox(_body, 2)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIKit.label(tr("SK_BUFFS") % c.buffs.size(), 9, UIKit.TEXT_DIM, right)
	var blist := ItemUI.scroll_list(right, 128)
	if c.buffs.is_empty():
		UIKit.label("SK_NO_BUFFS", 8, UIKit.TEXT_DIM, blist)
	for bid in c.buffs:
		var b := DataRegistry.buff(bid)
		if b:
			var lv := c.get_buff_level(bid)
			var col := b.god.color.lightened(0.15) if b.god else UIKit.TEXT
			var text := "%s Lv%d/%d · %s" % [tr(b.name_key), lv, b.max_level, tr(b.god.name_key) if b.god else ""]
			_entry(blist, text, col, _show_buff.bind(b, lv)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIKit.label("SK_TRAINING", 9, UIKit.TEXT_DIM, right)
	for attr in CharacterData.SPENDABLE:
		var track := DataRegistry.training_track(attr)
		var a := DataRegistry.attribute(attr)
		if track == null or a == null:
			continue
		var done := int(c.training_claimed.get(attr, 0))
		var text: String
		if done >= track.thresholds.size():
			text = tr("SK_TRAINING_DONE") % tr(a.name_key)
		elif c.get_attribute(attr) >= track.thresholds[done]:
			text = tr("SK_TRAINING_READY") % tr(a.name_key)
		else:
			text = tr("SK_TRAINING_NEXT") % [tr(a.name_key), c.get_attribute(attr), track.thresholds[done]]
		UIKit.label(text, 8, a.color, right)
	if first:
		UIKit.focus_later(first)


func _entry(parent: Node, text: String, color: Color, on_focus: Callable) -> Button:
	var b := UIKit.button(text, on_focus, parent)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.add_theme_font_size_override(&"font_size", 8)
	b.add_theme_color_override(&"font_color", color)
	b.add_theme_color_override(&"font_focus_color", color.lightened(0.3))
	b.add_theme_color_override(&"font_hover_color", color.lightened(0.3))
	b.focus_entered.connect(on_focus)
	b.mouse_entered.connect(on_focus)
	return b


## "War god" / "STR training".
func _skill_source(s: SkillData, c: CharacterData) -> String:
	if s.source == SkillData.Source.TRAINING:
		for t: TrainingTrack in DataRegistry.training_tracks():
			if s in t.skill_pool:
				var a := DataRegistry.attribute(t.attribute)
				return tr("SK_FROM_TRAINING") % (tr(a.name_key) if a else String(t.attribute))
		return tr("SK_FROM_TRAINING") % "?"
	for bid in c.buffs:
		var b := DataRegistry.buff(bid)
		if b and b.grants_skill == s and b.god:
			return tr(b.god.name_key)
	return tr("SK_FROM_GOD")


func _show_skill(s: SkillData, c: CharacterData) -> void:
	var lines := PackedStringArray([tr(s.name_key) + "  —  " + _skill_source(s, c)])
	lines.append(FloorUI.skill_cost_line(s))
	if s.description_key != "":
		lines.append(tr(s.description_key))
	var slot := c.skill_slots.find(s.id)
	lines.append(tr("SK_IN_SLOT") % SLOT_KEYS[slot] if slot >= 0 else tr("SK_NOT_SLOTTED"))
	_details.text = "\n".join(lines)
	_details.add_theme_color_override(&"font_color", UIKit.TEXT)


func _show_buff(b: BuffData, level: int) -> void:
	var lines := PackedStringArray()
	var rarity := tr(BuffData.RARITY_KEYS[b.rarity])
	lines.append("%s Lv%d/%d — %s · %s" % [tr(b.name_key), level, b.max_level, tr(b.god.name_key) if b.god else "", rarity])
	lines.append_array(FloorUI.buff_lines(b, level))
	_details.text = "\n".join(lines)
	_details.add_theme_color_override(&"font_color", UIKit.TEXT)
