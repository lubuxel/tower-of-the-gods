class_name CharacterPanel
extends CanvasLayer
## Tab: character sheet + equipment + bag (pauses the game).
## Click / A on a bag item equips it, on an equipped slot puts it back in the
## bag. The box at the bottom shows details of the focused item.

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


func refresh() -> void:
	UIKit.clear(_body)
	_details.text = tr("INV_HINT")
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var c := GameState.character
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
