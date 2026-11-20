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
	return ItemUI.item_icon(it)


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


## Paper-doll layout: helmet on top, weapons beside the armour, then legs,
## feet, and the four accessories in a row.
const DOLL := [
	[&"", &"helmet", &""],
	[&"weapon_1", &"armor", &"weapon_2"],
	[&"", &"pants", &""],
	[&"", &"shoes", &""],
]
const DOLL_CELL := 30.0


func _build_equipment(player: Player, c: CharacterData) -> Button:
	var box := UIKit.vbox(_body, 3)
	box.custom_minimum_size.x = 150
	MenuTheme.section(box, "INV_EQUIPPED", "", 9)
	var frame := MenuTheme.box(box, 6)
	var v := UIKit.vbox(frame, 4)
	var grid := ItemUI.grid(null, 3, 6)
	var holder := CenterContainer.new()
	holder.add_child(grid)
	v.add_child(holder)
	var first: Button
	for row in DOLL:
		for slot: StringName in row:
			if slot == &"":
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(DOLL_CELL, DOLL_CELL)
				grid.add_child(gap)
				continue
			var b := _slot_cell(grid, player, c, slot)
			if first == null or slot == &"weapon_1":
				first = b
	var accs := UIKit.hbox(v, 4)
	accs.alignment = BoxContainer.ALIGNMENT_CENTER
	for slot: StringName in [&"acc_1", &"acc_2", &"acc_3", &"acc_4"]:
		_slot_cell(accs, player, c, slot, 26.0)
	return first


func _slot_cell(parent: Node, player: Player, c: CharacterData, slot: StringName, size: float = DOLL_CELL) -> Button:
	var it := c.get_equipped(slot)
	var ghost := MenuTheme.tex(UI + "slot_%s.png" % SLOT_ICONS[slot])
	var b: Button
	if it:
		b = ItemUI.item_cell(parent, it, size)
		b.pressed.connect(_unequip.bind(player, c, slot))
		var show := func() -> void:
			ItemUI.show_details(_details, it, tr(ItemUI.SLOT_KEYS[slot]))
			_show_item_icon(it)
		b.focus_entered.connect(show)
		b.mouse_entered.connect(show)
	else:
		b = ItemUI.icon_cell(parent, null, size, ItemUI.CELL_BORDER, ghost)
		var show := func() -> void: _set_details("%s — %s" % [tr(ItemUI.SLOT_KEYS[slot]), tr("INV_EMPTY")], ghost, MenuTheme.TEXT_DIM)
		b.focus_entered.connect(show)
		b.mouse_entered.connect(show)
	if slot == &"weapon_1" or slot == &"weapon_2":
		ItemUI.cell_tag(b, "1" if slot == &"weapon_1" else "2", MenuTheme.TEXT_DIM, 0, 7)
	return b


func _build_bag(player: Player, c: CharacterData) -> void:
	var box := UIKit.vbox(_body, 3)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MenuTheme.section(box, tr("INV_BAG_TITLE") % [c.inventory.size(), CharacterData.BAG_SIZE], UI + "icon_bag.png", 9)
	var frame := MenuTheme.box(box, 5)
	var grid := ItemUI.grid(frame, 6, 3)
	for i in CharacterData.BAG_SIZE:
		if i < c.inventory.size():
			var it: ItemInstance = c.inventory[i]
			var b := ItemUI.item_cell(grid, it, 28)
			b.pressed.connect(_equip.bind(player, c, it))
			if c.equip_error(it) != "":
				b.modulate = Color(1, 0.75, 0.75, 0.8)  # can't wear it yet
			var show := func() -> void:
				ItemUI.show_details(_details, it)
				_show_item_icon(it)
			b.focus_entered.connect(show)
			b.mouse_entered.connect(show)
		else:
			var e := ItemUI.icon_cell(grid, null, 28)
			e.focus_mode = Control.FOCUS_NONE
			e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MenuTheme.section(box, "INV_POTIONS", "", 9)
	var prow := UIKit.hbox(box, 8)
	for p: ConsumableData in DataRegistry.consumables():
		var item := UIKit.hbox(prow, 4)
		var cell := ItemUI.icon_cell(item, ItemUI.consumable_icon(p), 26, p.icon_color)
		cell.focus_mode = Control.FOCUS_NONE
		ItemUI.cell_tag(cell, "x%d" % c.consumable_count(p.id), MenuTheme.TEXT, 3)
		var show := func() -> void: _set_details("%s\n%s" % [tr(p.display_name_key), tr(p.description_key)], ItemUI.consumable_icon(p))
		cell.mouse_entered.connect(show)
		var t := UIKit.vbox(item, 0)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		MenuTheme.label(tr(p.display_name_key), 7, MenuTheme.TEXT, t)
		MenuTheme.label("[%s]" % InputManager.key_label(p.action), 7, MenuTheme.GOLD, t)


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
	var board := SkillBoard.new()
	_body.add_child(board)
	board.setup(c, player, false, func(title: String, body: String, icon: Texture2D, color: Color) -> void:
		_set_details(title + "\n" + body.replace("\n", " · "), icon, color), 8)
	# Right: blessings as god badges + training progress
	var right := UIKit.vbox(_body, 3)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MenuTheme.section(right, tr("SK_BLESSINGS") % c.buffs.size(), UI + "emblem_sun.png", 9)
	var frame := MenuTheme.box(right, 4)
	var bv := UIKit.vbox(frame, 2)
	if c.buffs.is_empty():
		MenuTheme.label("SK_NO_BUFFS", 8, MenuTheme.TEXT_DIM, bv)
	var grid := ItemUI.grid(bv, 7, 3)
	var n := 0
	for bid in c.buffs:
		var b := DataRegistry.buff(bid)
		if b == null:
			continue
		n += 1
		var lv := c.get_buff_level(bid)
		var col: Color = b.god.color if b.god else MenuTheme.TEXT
		var icon := MenuTheme.tex(UI + "god_%s.png" % b.god.id) if b.god else null
		var skill_icon := ItemUI.art_icon("skills", b.grants_skill.id) if b.grants_skill else null
		var cell := ItemUI.icon_cell(grid, skill_icon if skill_icon else icon, 26, BuffData.RARITY_COLORS[b.rarity])
		if b.max_level > 1:
			ItemUI.cell_tag(cell, str(lv), MenuTheme.TEXT, 3)
		if b.is_dark():
			ItemUI.cell_tag(cell, "☠", UIKit.DANGER, 1)
		var show := _show_buff.bind(b, lv, icon, col)
		cell.focus_entered.connect(show)
		cell.mouse_entered.connect(show)
	for k in maxi(14, ceili(n / 7.0) * 7) - n:
		var e := ItemUI.icon_cell(grid, null, 26)
		e.focus_mode = Control.FOCUS_NONE
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MenuTheme.section(right, "SK_TRAINING", "", 9)
	for attr in CharacterData.SPENDABLE:
		var track := DataRegistry.training_track(attr)
		var a := DataRegistry.attribute(attr)
		if track == null or a == null:
			continue
		var done := int(c.training_claimed.get(attr, 0))
		var have := c.get_attribute(attr)
		var row := UIKit.hbox(right, 4)
		var ic := MenuTheme.icon_rect(MenuTheme.tex(UI + ATTR_ICONS.get(attr, "attr_str.png")))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		var name := MenuTheme.label(tr(a.name_key), 8, a.color.lerp(Color.WHITE, 0.2), row)
		name.custom_minimum_size.x = 62
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 7)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var bg := ItemUI.cell_style(ItemUI.CELL_BORDER)
		bg.set_content_margin_all(0)
		var fill := StyleBoxFlat.new()
		fill.bg_color = a.color
		fill.set_corner_radius_all(1)
		bar.add_theme_stylebox_override(&"background", bg)
		bar.add_theme_stylebox_override(&"fill", fill)
		row.add_child(bar)
		var text: String
		if done >= track.thresholds.size():
			bar.max_value = 1
			bar.value = 1
			text = "✓"
		else:
			var prev: int = track.thresholds[done - 1] if done > 0 else 0
			bar.min_value = prev
			bar.max_value = track.thresholds[done]
			bar.value = mini(have, track.thresholds[done])
			text = "%d/%d" % [have, track.thresholds[done]] + (" !" if have >= track.thresholds[done] else "")
		var vl := MenuTheme.label(text, 8, MenuTheme.GOLD if text.ends_with("!") else MenuTheme.TEXT, row)
		vl.custom_minimum_size.x = 34
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if board.first_focus:
		UIKit.focus_later(board.first_focus)


func _show_buff(b: BuffData, level: int, icon: Texture2D, color: Color) -> void:
	var rarity := tr(BuffData.RARITY_KEYS[b.rarity])
	var head := "%s Lv%d/%d — %s · %s" % [tr(b.name_key), level, b.max_level, tr(b.god.name_key) if b.god else "", rarity]
	_set_details(head + "\n" + " · ".join(FloorUI.buff_lines(b, level)), icon, color.lightened(0.3))
