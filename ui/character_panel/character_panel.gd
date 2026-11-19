class_name CharacterPanel
extends CanvasLayer
## Tab: pauses the game and shows two pages (switch with the tab buttons
## or Q / E):
##   0 Character & gear: stats, equipment, bag. Click a bag item to equip,
##     an equipped item to take it off.
##   1 Skills & blessings: U/I/O/P slots, every owned skill, active buffs,
##     training progress.
## The box at the bottom shows details of the focused entry.

const UI := "res://ui/common/art/"
const SHOWN_STATS: Array[Array] = [
	[Stat.MAX_HP, "STAT_HP", "%d", "hp"],
	[Stat.HP_REGEN, "STAT_HP_REGEN", "%.1f/s", "hp_regen"],
	[Stat.MAX_STAMINA, "STAT_STAMINA", "%d", "stamina"],
	[Stat.STAMINA_REGEN, "STAT_STAMINA_REGEN", "%.1f/s", "stamina_regen"],
	[Stat.MAX_MANA, "STAT_MANA", "%d", "mana"],
	[Stat.MANA_REGEN, "STAT_MANA_REGEN", "%.2f/s", "mana_regen"],
	[Stat.BASE_DAMAGE, "STAT_BASE_DAMAGE", "%.1f", "damage"],
	[Stat.ATTACK_SPEED, "STAT_ATTACK_SPEED", "x%.2f", "attack_speed"],
	[Stat.MOVE_SPEED, "STAT_MOVE_SPEED", "%d", "move_speed"],
	[Stat.CRIT_CHANCE, "STAT_CRIT", "pct", "crit"],
	[Stat.COOLDOWN_REDUCTION, "STAT_CDR", "pct", "cdr"],
	[Stat.ARMOR, "STAT_ARMOR", "%d", "armor"],
]
const SLOT_ICONS := {&"weapon_1": "weapon", &"weapon_2": "weapon", &"helmet": "helmet", &"armor": "armor",
	&"pants": "pants", &"shoes": "shoes", &"acc_1": "accessory", &"acc_2": "accessory", &"acc_3": "accessory", &"acc_4": "accessory"}
const ATTR_ICONS := {&"str": "attr_str.png", &"agi": "attr_agi.png", &"int": "attr_int.png", &"luck": "attr_luck.png"}

var _root: Control
var _body: HBoxContainer
var _details: Label
var _details_icon: TextureRect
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
	dim.color = Color(0.02, 0.01, 0.05, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := MenuTheme.castle_panel(center, 14)
	panel.custom_minimum_size = Vector2(624, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 3)
	panel.add_child(col)
	panel.move_child(col, 0)
	var header := UIKit.hbox(col, 6)
	for i in 2:
		var b := MenuTheme.choice(["CP_TAB_CHARACTER", "CP_TAB_SKILLS"][i], UI + ["icon_tab_gear.png", "icon_tab_skills.png"][i], _set_page.bind(i), 150)
		b.focus_mode = Control.FOCUS_NONE
		header.add_child(b)
		_tabs.append(b)
	var hint := MenuTheme.label("CP_TAB_HINT", 8, MenuTheme.TEXT_DIM, header)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_body = UIKit.hbox(col, 10)
	var bottom := UIKit.hbox(col, 8)
	var details := MenuTheme.box(bottom, 5)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.custom_minimum_size.y = 44
	var drow := UIKit.hbox(details, 8)
	var icon_box := MenuTheme.box(drow, 3)
	icon_box.custom_minimum_size = Vector2(36, 36)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_details_icon = TextureRect.new()
	_details_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_details_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_details_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_details_icon.custom_minimum_size = Vector2(28, 28)
	icon_box.add_child(_details_icon)
	_details = MenuTheme.label("", 8, MenuTheme.TEXT, drow)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details.max_lines_visible = 3  # keep the panel inside the screen
	_message = MenuTheme.label("", 8, UIKit.ACCENT, bottom)
	_message.custom_minimum_size.x = 130
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _set_details(text: String, icon: Texture2D = null, color: Color = MenuTheme.TEXT) -> void:
	_details.text = text
	_details.add_theme_color_override(&"font_color", color)
	_details_icon.texture = icon
	_details_icon.get_parent().visible = icon != null


func _show_item_icon(it: ItemInstance) -> void:
	_details_icon.texture = _item_icon(it)
	_details_icon.get_parent().visible = true


func _item_icon(it: ItemInstance) -> Texture2D:
	var t := ItemUI.art_icon("items", it.item.id)
	if t == null and it.item is WeaponData:
		t = MenuTheme.weapon_icon(it.item)
	return t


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
		_set_details(tr("SK_HINT"), MenuTheme.tex(UI + "icon_info.png"))
		_build_skills_page(player, c)
		return
	_set_details(tr("INV_HINT"), MenuTheme.tex(UI + "icon_info.png"))
	_build_stats(player, c)
	if c == null:
		return
	var first := _build_equipment(player, c)
	_build_bag(player, c)
	if first:
		UIKit.focus_later(first)


func _build_stats(player: Player, c: CharacterData) -> void:
	var box := UIKit.vbox(_body, 0)
	box.custom_minimum_size.x = 168
	var n := MenuTheme.label(c.name if c else tr("CP_NO_CHARACTER"), 12, MenuTheme.GOLD, box)
	n.add_theme_font_override(&"font", MenuTheme.TITLE_FONT)
	if c:
		var diff := c.get_difficulty()
		MenuTheme.label("%s · %s %s" % [tr(diff.display_name_key), tr("CP_FLOOR"), c.current_floor], 8, MenuTheme.TEXT, box)
		MenuTheme.label(tr("CP_LEVEL") % [c.level, c.exp, CharacterData.exp_to_next(c.level)], 8, Color("8fd0ff"), box)
		var g := UIKit.hbox(box, 3)
		g.add_child(MenuTheme.icon_rect(MenuTheme.tex("res://ui/hud/art/icon_coin.png")))
		MenuTheme.label(tr("HUD_GOLD") % c.gold, 8, MenuTheme.GOLD, g)
	if player == null:
		return
	var attrs := UIKit.hbox(box, 5)
	for attr: AttributeData in DataRegistry.attributes():
		var name := tr(attr.name_key) + (" ★" if attr.id == player.primary_attribute else "")
		MenuTheme.label("%s %d" % [name, int(player.stats.get_stat(attr.id))], 7, attr.color, attrs)
	for entry in SHOWN_STATS:
		var row := UIKit.hbox(box, 4)
		var ic := MenuTheme.icon_rect(MenuTheme.tex(UI + "stat_%s.png" % entry[3]))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		var l := MenuTheme.label(entry[1], 8, MenuTheme.TEXT, row)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := player.stats.get_stat(entry[0])
		MenuTheme.label(UIKit.format_percent(v) if entry[2] == "pct" else entry[2] % v, 8, MenuTheme.TEXT, row)


func _build_equipment(player: Player, c: CharacterData) -> Button:
	var box := UIKit.vbox(_body, 2)
	box.custom_minimum_size.x = 212
	MenuTheme.section(box, "INV_EQUIPPED")
	var first: Button
	for slot: StringName in CharacterData.EQUIP_SLOTS:
		var row := UIKit.hbox(box, 4)
		var ic := MenuTheme.icon_rect(MenuTheme.tex(UI + "slot_%s.png" % SLOT_ICONS[slot]))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		var key := MenuTheme.label(ItemUI.SLOT_KEYS[slot], 8, MenuTheme.TEXT_DIM, row)
		key.custom_minimum_size.x = 50
		var it := c.get_equipped(slot)
		var b: Button
		if it:
			b = ItemUI.item_button(row, it, _unequip.bind(player, c, slot), _details)
			var show := _show_item_icon.bind(it)
			b.focus_entered.connect(show)
			b.mouse_entered.connect(show)
		else:
			b = UIKit.button("INV_EMPTY", Callable(), row)
			b.add_theme_font_size_override(&"font_size", 8)
			b.add_theme_color_override(&"font_color", MenuTheme.TEXT_DIM)
		MenuTheme.style_entry(b)
		b.custom_minimum_size.y = 16
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if first == null:
			first = b
	return first


func _build_bag(player: Player, c: CharacterData) -> void:
	var box := UIKit.vbox(_body, 3)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MenuTheme.section(box, tr("INV_BAG") % [c.inventory.size(), CharacterData.BAG_SIZE], UI + "icon_bag.png")
	var frame := MenuTheme.box(box, 4)
	var list := ItemUI.scroll_list(frame, 128)
	if c.inventory.is_empty():
		MenuTheme.label("INV_BAG_EMPTY", 8, MenuTheme.TEXT_DIM, list)
	for it in c.inventory:
		var b := ItemUI.item_button(list, it, _equip.bind(player, c, it), _details)
		MenuTheme.style_entry(b)
		var show := _show_item_icon.bind(it)
		b.focus_entered.connect(show)
		b.mouse_entered.connect(show)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var potions := MenuTheme.box(box, 4)
	var prow := UIKit.hbox(potions, 10)
	for p: ConsumableData in DataRegistry.consumables():
		var item := UIKit.hbox(prow, 3)
		var icon := MenuTheme.icon_rect(MenuTheme.tex("res://ui/hud/art/icon_potion_%s.png" % ("hp" if p.heal_ratio > 0.0 else "mp")), 2.0)
		item.add_child(icon)
		var t := UIKit.vbox(item, 0)
		MenuTheme.label(tr(p.display_name_key), 7, MenuTheme.TEXT, t)
		MenuTheme.label("x%d [%s]" % [c.consumable_count(p.id), InputManager.key_label(p.action)], 7, MenuTheme.TEXT_DIM, t)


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
	_details_icon.get_parent().visible = false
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
	MenuTheme.section(left, "SK_SLOTS")
	for i in CharacterData.SKILL_SLOTS:
		var row := UIKit.hbox(left, 4)
		var key := MenuTheme.label("[%s]" % SLOT_KEYS[i], 9, MenuTheme.GOLD, row)
		key.custom_minimum_size.x = 26
		var sid: StringName = c.skill_slots[i]
		var s := DataRegistry.skill(sid) if sid != &"" else null
		var b: Button
		if player and player.skills.is_sealed(i):
			b = _entry(row, tr("SKILL_SEALED"), UIKit.DANGER, func() -> void: _set_details(tr("SKILL_SEALED"), MenuTheme.tex(UI + "icon_info.png")))
		elif s:
			b = _entry(row, tr(s.name_key), s.color.lightened(0.2), _show_skill.bind(s, c))
		else:
			b = _entry(row, tr("SKILL_EMPTY"), UIKit.TEXT_DIM, func() -> void: _set_details(tr("SK_EMPTY_SLOT"), MenuTheme.tex(UI + "icon_info.png")))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if first == null:
			first = b
	MenuTheme.section(left, tr("SK_ALL") % c.skill_ids.size())
	var list := ItemUI.scroll_list(MenuTheme.box(left, 3), 84)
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
	MenuTheme.section(right, tr("SK_BUFFS") % c.buffs.size())
	var blist := ItemUI.scroll_list(MenuTheme.box(right, 4), 112)
	if c.buffs.is_empty():
		UIKit.label("SK_NO_BUFFS", 8, UIKit.TEXT_DIM, blist)
	for bid in c.buffs:
		var b := DataRegistry.buff(bid)
		if b:
			var lv := c.get_buff_level(bid)
			var col := b.god.color.lightened(0.15) if b.god else UIKit.TEXT
			var text := "%s Lv%d/%d · %s" % [tr(b.name_key), lv, b.max_level, tr(b.god.name_key) if b.god else ""]
			_entry(blist, text, col, _show_buff.bind(b, lv)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MenuTheme.section(right, "SK_TRAINING")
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
		var trow := UIKit.hbox(right, 4)
		trow.add_child(MenuTheme.icon_rect(MenuTheme.tex(UI + ATTR_ICONS.get(attr, "attr_str.png"))))
		MenuTheme.label(text, 8, a.color, trow)
	if first:
		UIKit.focus_later(first)


func _entry(parent: Node, text: String, color: Color, on_focus: Callable) -> Button:
	var b := UIKit.button(text, on_focus, parent)
	MenuTheme.style_entry(b)
	b.custom_minimum_size.y = 16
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
	_set_details("\n".join(lines), ItemUI.art_icon("skills", s.id))


func _show_buff(b: BuffData, level: int) -> void:
	var lines := PackedStringArray()
	var rarity := tr(BuffData.RARITY_KEYS[b.rarity])
	lines.append("%s Lv%d/%d — %s · %s" % [tr(b.name_key), level, b.max_level, tr(b.god.name_key) if b.god else "", rarity])
	lines.append_array(FloorUI.buff_lines(b, level))
	_set_details("\n".join(lines), MenuTheme.tex(UI + "icon_tab_skills.png"))
