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

func _open(width: float = 360.0, castle: bool = true) -> VBoxContainer:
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
	var panel: PanelContainer = MenuTheme.castle_panel(center, 18) if castle else UIKit.panel(center, UIKit.PANEL, 10)
	panel.custom_minimum_size.x = width
	var box := UIKit.vbox(panel, 6)
	panel.move_child(box, 0)  # under the castle decorations
	return box


func _close(value: Variant = null) -> void:
	_close_modal()
	_busy = false
	get_tree().paused = false
	_closed.emit(value)


func _close_modal() -> void:
	if _modal:
		_modal.queue_free()
		_modal = null


func _title(box: Control, text: String, color: Color = MenuTheme.GOLD) -> Label:
	var l := MenuTheme.label(text, 16, color, box)
	l.add_theme_font_override(&"font", MenuTheme.TITLE_FONT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Emblem + gold title (the header of every castle modal).
func _header(box: Control, emblem: String, text: String, color: Color = MenuTheme.GOLD) -> void:
	var row := UIKit.hbox(box, 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if emblem != "":
		var e := MenuTheme.icon_rect(MenuTheme.tex(MenuTheme.UI_ART + emblem))
		e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(e)
	var l := MenuTheme.label(text, 16, color, row)
	l.add_theme_font_override(&"font", MenuTheme.TITLE_FONT)
	l.add_theme_color_override(&"font_shadow_color", Color(color, 0.35))
	l.add_theme_constant_override(&"shadow_outline_size", 6)
	l.add_theme_constant_override(&"shadow_offset_x", 0)
	l.add_theme_constant_override(&"shadow_offset_y", 0)
	var line := TextureRect.new()
	line.texture = MenuTheme.tex(MenuTheme.UI_ART + "heading_line.png")
	line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	line.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line)


func _text(box: Control, text: String, size: int = 9, color: Color = MenuTheme.TEXT) -> Label:
	var l := MenuTheme.label(text, size, color, box)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _center_button(box: Control, text: String, cb: Callable, icon: String = "") -> Button:
	var b := MenuTheme.button(text, icon, cb, 150, 12)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(b)
	UIKit.focus_later(b)
	return b


func _icon_line(parent: Node, icon: String, text: String, color: Color, size: int = 9) -> HBoxContainer:
	var h := UIKit.hbox(parent, 4)
	var i := MenuTheme.icon_rect(MenuTheme.tex(icon))
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(i)
	MenuTheme.label(text, size, color, h)
	return h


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


# --- Toasts (non-blocking) -----------------------------------------------------

var _toasts: VBoxContainer


## Small message at the bottom left that fades out. `color` per line.
func toast(text: String, color: Color = UIKit.TEXT) -> void:
	if _toasts == null:
		_toasts = UIKit.vbox(self, 1)
		_toasts.position = Vector2(8, 250)
		_toasts.custom_minimum_size.x = 260
	var l := UIKit.label(text, 9, color, _toasts)
	l.add_theme_color_override(&"font_outline_color", Color.BLACK)
	l.add_theme_constant_override(&"outline_size", 3)
	var tween := l.create_tween()
	tween.tween_interval(3.0)
	tween.tween_property(l, "modulate:a", 0.0, 0.6)
	tween.tween_callback(l.queue_free)


## Chest contents as toasts, item names in their rarity colour.
func show_loot(loot: Dictionary) -> void:
	toast(tr("LOOT_GOLD") % loot.gold, UIKit.ACCENT)
	for it: ItemInstance in loot.items:
		var r := it.get_rarity()
		toast("%s [%s Lv%d]" % [it.display_name(), tr(r.name_key) if r else "", it.level], it.get_color())
	if loot.potion != &"":
		var p := DataRegistry.consumable(loot.potion)
		if p:
			toast("+1 " + tr(p.display_name_key), p.icon_color)


# --- Results --------------------------------------------------------------------

func show_results(r: Dictionary) -> void:
	var box := _open(330)
	_header(box, "emblem_tower.png", tr("RESULT_TITLE"))
	var grade_row := UIKit.hbox(box, 8)
	grade_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var gc := Color("ffd36b") if r.passed else MenuTheme.TEXT_DIM
	grade_row.add_child(MenuTheme.icon_rect(MenuTheme.tex(MenuTheme.UI_ART + "laurel.png")))
	var g := MenuTheme.label(str(r.grade), 30, gc, grade_row)
	g.add_theme_font_override(&"font", MenuTheme.TITLE_FONT)
	var pct := MenuTheme.label("%d%%" % roundi(r.total * 100.0), 26, gc, grade_row)
	pct.add_theme_font_override(&"font", MenuTheme.TITLE_FONT)
	var laurel_r := MenuTheme.icon_rect(MenuTheme.tex(MenuTheme.UI_ART + "laurel.png"))
	laurel_r.flip_h = true
	grade_row.add_child(laurel_r)
	for row in [["RESULT_HP", r.hp, tr("RESULT_HP_DETAIL") % roundi(r.damage), "stat_hp.png"],
			["RESULT_TIME", r.time, tr("RESULT_TIME_DETAIL") % roundi(r.seconds), "stat_cdr.png"],
			["RESULT_SKILL", r.skill, tr("RESULT_SKILL_DETAIL") % [r.parries, r.hits], "stat_damage.png"]]:
		var h := UIKit.hbox(box, 6)
		var ic := MenuTheme.icon_rect(MenuTheme.tex(MenuTheme.UI_ART + row[3]))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var l := MenuTheme.label(row[0], 9, MenuTheme.TEXT, h)
		l.custom_minimum_size.x = 64
		var bar := HSlider.new()  # read-only gold bar
		MenuTheme.style_slider(bar)
		bar.add_theme_icon_override(&"grabber", ImageTexture.new())
		bar.add_theme_icon_override(&"grabber_highlight", ImageTexture.new())
		bar.editable = false
		bar.focus_mode = Control.FOCUS_NONE
		bar.min_value = 0
		bar.max_value = 100
		bar.value = row[1] * 100.0
		bar.custom_minimum_size = Vector2(96, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bar)
		MenuTheme.label(row[2], 8, MenuTheme.TEXT_DIM, h)
	if r.has("gold") or r.has("exp"):
		var reward := MenuTheme.box(box, 5)
		var rv := UIKit.vbox(reward, 3)
		var rr := UIKit.hbox(rv, 14)
		rr.alignment = BoxContainer.ALIGNMENT_CENTER
		if r.has("gold"):
			_icon_line(rr, MenuTheme.UI_ART + "icon_coin.png", tr("RESULT_GOLD") % r.gold, MenuTheme.GOLD)
		if r.has("exp"):
			_icon_line(rr, MenuTheme.UI_ART + "icon_gem.png", tr("RESULT_EXP") % r.exp, Color("8fd0ff"))
		if int(r.get("levels_gained", 0)) > 0:
			var lv := _icon_line(rv, MenuTheme.UI_ART + "icon_arrow_up.png", tr("LEVEL_UP") % r.level, MenuTheme.GOLD, 11)
			lv.alignment = BoxContainer.ALIGNMENT_CENTER
	var verdict := _icon_line(box, MenuTheme.UI_ART + "icon_diamond.png" if false else "res://ui/hud/art/icon_diamond.png",
		tr("RESULT_PASSED" if r.passed else "RESULT_FAILED"), Color("7ad86a") if r.passed else Color("ff9f40"), 8)
	verdict.alignment = BoxContainer.ALIGNMENT_CENTER
	_center_button(box, "CC_NEXT", _close, MenuTheme.UI_ART + "icon_next.png")
	await _closed


# --- Buff choice ----------------------------------------------------------------

func choose_buff(offers: Array[BuffData], c: CharacterData) -> BuffData:
	var box := _open(600)
	_header(box, "emblem_sun.png", tr("BUFF_TITLE"))
	var row := UIKit.hbox(box, 8)
	for b in offers:
		var level := c.get_buff_level(b.id) + 1 if c else 1
		_buff_card(row, b, level)
	return await _closed


## Card frame that glows while its button is focused / hovered.
func _card(row: Control) -> Array:
	var card := PanelContainer.new()
	var normal := StyleBoxTexture.new()
	normal.texture = MenuTheme.tex(MenuTheme.UI_ART + "panel_plain.png")
	normal.set_texture_margin_all(12)
	normal.set_content_margin_all(8)
	var glow := StyleBoxTexture.new()
	glow.texture = MenuTheme.tex(MenuTheme.UI_ART + "card_focus.png")
	glow.set_texture_margin_all(16)
	glow.set_expand_margin_all(4)
	glow.set_content_margin_all(8)
	card.add_theme_stylebox_override(&"panel", normal)
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(card)
	var v := UIKit.vbox(card, 3)
	return [card, v, normal, glow]


func _card_button(parts: Array, text: String, cb: Callable) -> Button:
	var v: VBoxContainer = parts[1]
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	var pick := MenuTheme.button(text, "", cb, 110, 11)
	pick.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pick)
	var card: PanelContainer = parts[0]
	pick.focus_entered.connect(func() -> void: card.add_theme_stylebox_override(&"panel", parts[3]))
	pick.focus_exited.connect(func() -> void: card.add_theme_stylebox_override(&"panel", parts[2]))
	return pick


func _buff_card(row: Control, b: BuffData, level: int) -> void:
	var parts := _card(row)
	var card: PanelContainer = parts[0]
	var v: VBoxContainer = parts[1]
	card.custom_minimum_size.y = 200
	var god_color: Color = b.god.color if b.god else MenuTheme.TEXT
	if b.god:
		var badge := MenuTheme.icon_rect(MenuTheme.tex(MenuTheme.UI_ART + "god_%s.png" % b.god.id), 1.0)
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(badge)
	var gl := MenuTheme.label(tr(b.god.name_key) if b.god else "", 9, god_color.lightened(0.2), v)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if b.is_dark():
		var dk := MenuTheme.label("BUFF_DARK_GOD", 7, UIKit.DANGER, v)
		dk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var name := MenuTheme.label(tr(b.name_key) + ("  Lv%d" % level if b.max_level > 1 else ""), 11, MenuTheme.TEXT, v)
	name.add_theme_font_override(&"font", MenuTheme.FONT)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var pill := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(BuffData.RARITY_COLORS[b.rarity], 0.18)
	sb.border_color = BuffData.RARITY_COLORS[b.rarity]
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	pill.add_theme_stylebox_override(&"panel", sb)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pill)
	MenuTheme.label(BuffData.RARITY_KEYS[b.rarity], 8, BuffData.RARITY_COLORS[b.rarity], pill)
	for line in BuffOffer.describe_modifiers(b.costs, level):
		var cl := _text(v, line, 8, Color("ff7a7a"))  # the price, in red
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for line in buff_lines(b, level, false):
		var bl := _text(v, line, 8, MenuTheme.TEXT)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pick := _card_button(parts, "BUFF_PICK", _close.bind(b))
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
	_header(box, "emblem_bars.png", tr("TRAINING_TITLE") % tr(attr.name_key), attr.color.lerp(Color.WHITE, 0.3))
	var hint := _text(box, "TRAINING_HINT", 8, MenuTheme.TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := UIKit.hbox(box, 8)
	for s in choices:
		var parts := _card(row)
		var v: VBoxContainer = parts[1]
		parts[0].custom_minimum_size.y = 150
		var icon := ItemUI.art_icon("skills", s.id)
		if icon:
			var ic := MenuTheme.icon_rect(icon, 1.0)
			ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(ic)
		var n := MenuTheme.label(s.name_key, 11, s.color.lightened(0.2), v)
		n.add_theme_font_override(&"font", MenuTheme.FONT)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var d := _text(v, s.description_key, 8)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var cl := _text(v, skill_cost_line(s), 7, MenuTheme.TEXT_DIM)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var pick := _card_button(parts, "BUFF_PICK", _close.bind(s))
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


func _campfire_page(player: Player, page: String, msg: String = "") -> void:
	var c := GameState.character
	var box := _open(400)
	_cancel = _close if page == "main" else _campfire_page.bind(player, "main")
	match page:
		"main":
			_header(box, "emblem_fire.png", tr("CAMPFIRE_TITLE"))
			if c:
				var info := _text(box, tr("CAMPFIRE_INFO") % [c.name, c.unspent_points, c.gold], 8, MenuTheme.TEXT_DIM)
				info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override(&"h_separation", 12)
			grid.add_theme_constant_override(&"v_separation", 10)
			var holder := CenterContainer.new()
			holder.add_child(grid)
			box.add_child(holder)
			var ui := MenuTheme.UI_ART
			var entries := [
				["CAMPFIRE_REST", ui + "icon_rest.png", func() -> void:
					player.health.refill()
					player.mana.refill()
					player.stamina.refill()
					_campfire_page(player, "rested")],
				[tr("CAMPFIRE_STATS") + (" (%d)" % c.unspent_points if c and c.unspent_points > 0 else ""), ui + "emblem_bars.png", _campfire_page.bind(player, "stats")],
				["CAMPFIRE_SKILLS", ui + "icon_tab_skills.png", _campfire_page.bind(player, "skills")],
				["CAMPFIRE_SAVE", ui + "icon_save.png", func() -> void:
					GameState.save()
					_campfire_page(player, "saved")],
				["CAMPFIRE_SHOP", ui + "emblem_shop.png", _campfire_page.bind(player, "shop")],
				["CAMPFIRE_INVENTORY", ui + "icon_bag.png", func() -> void:
					_close()
					var panel := get_tree().get_first_node_in_group(&"character_panel") as CharacterPanel
					if panel and not panel.is_open():
						panel.toggle()],
				["CAMPFIRE_DEPART", "res://ui/main_menu/art/icon_quit.png", _close],
			]
			var first: Button
			for e in entries:
				var bt := MenuTheme.button(e[0], e[1], e[2], 160, 10)
				bt.disabled = c == null and e[0] != "CAMPFIRE_REST" and e[0] != "CAMPFIRE_DEPART"
				grid.add_child(bt)
				if first == null:
					first = bt
			UIKit.focus_later(first)
		"rested", "saved":
			_header(box, "emblem_fire.png", tr("CAMPFIRE_TITLE"))
			var t := _text(box, "CAMPFIRE_RESTED" if page == "rested" else "CAMPFIRE_SAVED", 10, Color("7ad86a"))
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_center_button(box, "MENU_BACK", _campfire_page.bind(player, "main"), MenuTheme.UI_ART + "icon_prev.png")
		"stats":
			box.get_parent().custom_minimum_size.x = 440
			_header(box, "emblem_bars.png", tr("CAMPFIRE_TITLE") + " — " + tr("CAMPFIRE_STATS"))
			_stats_page(box, player, c, msg)
		"skills":
			box.get_parent().custom_minimum_size.x = 460
			_header(box, "emblem_sun.png", tr("CAMPFIRE_TITLE") + " — " + tr("CAMPFIRE_SKILLS"))
			_skills_page(box, player, c)
		"shop":
			box.get_parent().custom_minimum_size.x = 600
			_shop_page(box, player, c, "")


# --- Merchant --------------------------------------------------------------------
## Pick a ware / potion / bag item, then press the Buy / Sell button.
## sel: {} or {"kind": "buy", "i": int} / {"kind": "potion", "id": StringName} / {"kind": "sell", "i": int}

const SHOP_CELL := 30.0


func _shop_page(box: VBoxContainer, player: Player, c: CharacterData, msg: String, msg_ok: bool = true, sel: Dictionary = {}) -> void:
	var top := UIKit.hbox(box, 6)
	var t := UIKit.hbox(top, 4)
	t.add_child(MenuTheme.icon_rect(MenuTheme.tex(MenuTheme.UI_ART + "emblem_shop.png")))
	var tl := MenuTheme.label("CAMPFIRE_SHOP", 15, MenuTheme.GOLD, t)
	tl.add_theme_font_override(&"font", MenuTheme.TITLE_FONT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_icon_line(top, MenuTheme.UI_ART + "icon_coin.png", tr("SHOP_GOLD") % c.gold, MenuTheme.GOLD, 9)
	var cols := UIKit.hbox(box, 10)
	var info := InfoBox.new(176, 150)
	var action := MenuTheme.button("SHOP_PICK", "", Callable(), 150, 10)
	action.disabled = true
	var cells := {}  # sel key -> Button
	var stock := Shop.gear_stock(c)
	var bag := c.inventory.duplicate()

	var select := func(s: Dictionary) -> void:
		for k in cells:
			ItemUI.set_cell_selected(cells[k], k == _sel_key(s))
		for con in action.pressed.get_connections():
			action.pressed.disconnect(con.callable)
		action.disabled = false
		match s.get("kind", ""):
			"buy":
				var it: ItemInstance = stock[s.i]
				action.text = tr("SHOP_DO_BUY") % Shop.buy_price(it)
				action.disabled = s.i in c.shop_bought or c.gold < Shop.buy_price(it)
				action.pressed.connect(func() -> void:
					var err := Shop.buy_gear(c, s.i)
					_reopen_shop(player, c, tr(err) if err != "" else tr("SHOP_BOUGHT") % it.display_name(), err == ""))
			"potion":
				var p := DataRegistry.consumable(s.id)
				action.text = tr("SHOP_DO_BUY") % Shop.potion_price(p)
				action.disabled = c.gold < Shop.potion_price(p)
				action.pressed.connect(func() -> void:
					var err := Shop.buy_potion(c, s.id)
					_reopen_shop(player, c, tr(err) if err != "" else tr("SHOP_BOUGHT") % tr(p.display_name_key), err == "", s))
			"sell":
				var it: ItemInstance = bag[s.i]
				action.text = tr("SHOP_DO_SELL") % it.sell_price()
				action.pressed.connect(func() -> void:
					var g := c.sell(it)
					var next := {"kind": "sell", "i": mini(s.i, c.inventory.size() - 1)} if c.inventory.size() > 0 else {}
					_reopen_shop(player, c, tr("SHOP_SOLD_MSG") % [it.display_name(), g], true, next))
			_:
				action.text = tr("SHOP_PICK")
				action.disabled = true
		if not action.disabled:
			UIKit.focus_later(action)

	var show_gear := func(it: ItemInstance, footer: String) -> void:
		var extra := PackedStringArray()
		var slot := c.pick_slot(it)
		var worn := c.get_equipped(slot) if slot != &"" else null
		if worn and worn != it:
			extra.append(tr("SHOP_EQUIPPED_NOW") % ItemUI.item_label(worn))
		extra.append(footer)
		info.show_item(it, extra)

	# Wares + potions
	var left := UIKit.vbox(cols, 3)
	MenuTheme.section(left, "SHOP_STOCK", "", 9)
	var wares := ItemUI.grid(left, 4, 4)
	var first: Button
	for i in stock.size():
		var it := stock[i]
		var sold := i in c.shop_bought
		var v := UIKit.vbox(wares, 0)
		var b := ItemUI.item_cell(v, it, SHOP_CELL)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var price := MenuTheme.label(tr("SHOP_SOLD") if sold else str(Shop.buy_price(it)), 7,
			MenuTheme.TEXT_DIM if sold else (MenuTheme.GOLD if c.gold >= Shop.buy_price(it) else UIKit.DANGER), v)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if sold:
			b.modulate = Color(1, 1, 1, 0.35)
		var key := {"kind": "buy", "i": i}
		cells[_sel_key(key)] = b
		var on_show := show_gear.bind(it, tr("SHOP_SOLD_OUT") if sold else tr("SHOP_BUY_FOR") % Shop.buy_price(it))
		b.focus_entered.connect(on_show)
		b.mouse_entered.connect(on_show)
		b.pressed.connect(select.bind(key))
		if first == null:
			first = b
	MenuTheme.section(left, "SHOP_POTIONS", "", 9)
	var prow := UIKit.hbox(left, 4)
	for pid in Shop.POTIONS:
		var p := DataRegistry.consumable(pid)
		var v := UIKit.vbox(prow, 0)
		var b := ItemUI.icon_cell(v, ItemUI.consumable_icon(p), SHOP_CELL, p.icon_color)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ItemUI.cell_tag(b, "x%d" % c.consumable_count(pid), MenuTheme.TEXT, 3)
		var price := MenuTheme.label(str(Shop.potion_price(p)), 7, MenuTheme.GOLD if c.gold >= Shop.potion_price(p) else UIKit.DANGER, v)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var key := {"kind": "potion", "id": pid}
		cells[_sel_key(key)] = b
		var body := "%s\n%s\n%s" % [tr(p.description_key), tr("SHOP_OWNED") % c.consumable_count(pid), tr("SHOP_BUY_FOR") % Shop.potion_price(p)]
		var on_show := func() -> void: info.show_info(tr(p.display_name_key), body, ItemUI.consumable_icon(p), p.icon_color.lightened(0.35))
		b.focus_entered.connect(on_show)
		b.mouse_entered.connect(on_show)
		b.pressed.connect(select.bind(key))
	# Details + action
	var mid := UIKit.vbox(cols, 4)
	mid.add_child(info)
	info.show_info(tr("CAMPFIRE_SHOP"), tr("SHOP_HINT"), MenuTheme.tex(MenuTheme.UI_ART + "emblem_shop.png"), MenuTheme.GOLD)
	action.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mid.add_child(action)
	if msg != "":
		var m := _text(mid, msg, 8, Color("7ad86a") if msg_ok else UIKit.DANGER)
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m.custom_minimum_size.x = 176
	# Bag (sell)
	var right := UIKit.vbox(cols, 3)
	MenuTheme.section(right, tr("SHOP_BAG") % [bag.size(), CharacterData.BAG_SIZE], MenuTheme.UI_ART + "icon_bag.png", 9)
	var grid := ItemUI.grid(right, 6, 2)
	for slot_i in CharacterData.BAG_SIZE:
		if slot_i < bag.size():
			var it: ItemInstance = bag[slot_i]
			var cell := ItemUI.item_cell(grid, it, 26)
			var key := {"kind": "sell", "i": slot_i}
			cells[_sel_key(key)] = cell
			var on_show := show_gear.bind(it, tr("SHOP_SELL_FOR") % it.sell_price())
			cell.focus_entered.connect(on_show)
			cell.mouse_entered.connect(on_show)
			cell.pressed.connect(select.bind(key))
		else:
			var cell := ItemUI.icon_cell(grid, null, 26)
			cell.focus_mode = Control.FOCUS_NONE
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := _center_button(box, "MENU_BACK", _campfire_page.bind(player, "main"), MenuTheme.UI_ART + "icon_prev.png")
	if not sel.is_empty() and cells.has(_sel_key(sel)):
		select.call(sel)
		var cell: Button = cells[_sel_key(sel)]
		cell.focus_entered.emit()  # show its details
		UIKit.focus_later(cell)
	else:
		UIKit.focus_later(first if first else back)


static func _sel_key(s: Dictionary) -> String:
	return "%s:%s" % [s.get("kind", ""), s.get("i", s.get("id", ""))]


func _item_icon(it: ItemInstance) -> Texture2D:
	return ItemUI.item_icon(it)


func _reopen_shop(player: Player, c: CharacterData, msg: String, ok: bool, sel: Dictionary = {}) -> void:
	player.setup_from_character(c)
	GameState.save()
	var box := _open(600)
	_cancel = _campfire_page.bind(player, "main")
	_shop_page(box, player, c, msg, ok, sel)


# --- Attributes -------------------------------------------------------------------
## Points are planned with + / − first and only spent on Confirm.

const ATTR_ICONS := {&"str": "attr_str.png", &"agi": "attr_agi.png", &"int": "attr_int.png", &"luck": "attr_luck.png"}


func _stats_page(box: VBoxContainer, player: Player, c: CharacterData, msg: String = "") -> void:
	var pending := {}
	var left_label := MenuTheme.label("", 11, MenuTheme.GOLD, box)
	left_label.add_theme_font_override(&"font", MenuTheme.FONT)
	left_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rows := {}  # attr id -> {value, minus, plus}
	var list := MenuTheme.box(box, 6)
	var lv := UIKit.vbox(list, 4)
	var first: Button
	var preview := _text(box, "", 8, Color("7ad86a"))
	preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var buttons := UIKit.hbox(box, 8)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	var reset := MenuTheme.button("ST_RESET", MenuTheme.UI_ART + "icon_prev.png", Callable(), 110, 10)
	var confirm := MenuTheme.button("ST_CONFIRM", MenuTheme.UI_ART + "icon_start.png", Callable(), 130, 11)
	var back := MenuTheme.button("MENU_BACK", MenuTheme.UI_ART + "icon_prev.png", _campfire_page.bind(player, "main"), 110, 10)
	buttons.add_child(back)
	buttons.add_child(reset)
	buttons.add_child(confirm)

	var spent := func() -> int:
		var n := 0
		for k in pending:
			n += pending[k]
		return n
	var refresh := func() -> void:
		var used: int = spent.call()
		left_label.text = tr("ST_PENDING") % (c.unspent_points - used)
		var totals := {}  # [stat, type] -> value, so one stat is listed once
		for id in rows:
			var r: Dictionary = rows[id]
			var p: int = pending.get(id, 0)
			r.value.text = str(c.get_attribute(id)) + ("  →  %d" % (c.get_attribute(id) + p) if p > 0 else "")
			r.value.add_theme_color_override(&"font_color", Color("7ad86a") if p > 0 else MenuTheme.TEXT)
			if r.has("plus"):
				r.plus.disabled = used >= c.unspent_points
				r.minus.disabled = p <= 0
			if p > 0:
				var attr := DataRegistry.attribute(id)
				var mods: Array = attr.per_point.duplicate()
				if id == c.primary:
					mods.append_array(attr.primary_per_point)
				for m: StatModifier in mods:
					var k := [m.stat, m.type]
					totals[k] = float(totals.get(k, 0.0)) + m.value * p
		var gains := PackedStringArray()
		for k in totals:
			gains.append(ItemInstance.describe_modifier(StatModifier.create(k[0], totals[k], k[1])))
		preview.text = tr("ST_PREVIEW") % ", ".join(gains) if not gains.is_empty() else tr("ST_PREVIEW_NONE")
		preview.add_theme_color_override(&"font_color", Color("7ad86a") if not gains.is_empty() else MenuTheme.TEXT_DIM)
		reset.disabled = used == 0
		confirm.disabled = used == 0

	for attr: AttributeData in DataRegistry.attributes():
		var h := UIKit.hbox(lv, 6)
		var ic := MenuTheme.icon_rect(MenuTheme.tex(MenuTheme.UI_ART + ATTR_ICONS.get(attr.id, "attr_str.png")))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var names := UIKit.vbox(h, 0)
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := MenuTheme.label(tr(attr.name_key) + (" ★" if attr.id == c.primary else ""), 10, attr.color.lerp(Color.WHITE, 0.2), names)
		l.add_theme_font_override(&"font", MenuTheme.FONT)
		var mods: Array = attr.per_point.duplicate()
		if attr.id == c.primary:
			mods.append_array(attr.primary_per_point)
		var per := ", ".join(_per_point_lines(mods, 1)) if attr.can_spend_points else tr("ST_LUCK_ONLY")
		MenuTheme.label(tr("ST_PER_POINT") % per if attr.can_spend_points else per, 7, MenuTheme.TEXT_DIM, names)
		var value := MenuTheme.label("", 10, MenuTheme.TEXT, h)
		value.custom_minimum_size.x = 60
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var r := {"value": value}
		if attr.can_spend_points:
			var minus := _step_button(h, "−")
			var plus := _step_button(h, "+")
			minus.pressed.connect(func() -> void:
				pending[attr.id] = maxi(int(pending.get(attr.id, 0)) - 1, 0)
				refresh.call())
			plus.pressed.connect(func() -> void:
				if spent.call() < c.unspent_points:
					pending[attr.id] = int(pending.get(attr.id, 0)) + 1
				refresh.call())
			r.minus = minus
			r.plus = plus
			if first == null:
				first = plus
		else:
			var gap := Control.new()
			gap.custom_minimum_size.x = 50
			h.add_child(gap)
		rows[attr.id] = r
	reset.pressed.connect(func() -> void:
		pending.clear()
		refresh.call())
	confirm.pressed.connect(func() -> void:
		for id in pending:
			for k in int(pending[id]):
				c.spend_point(id)
		pending.clear()
		player.setup_from_character(c)
		GameState.save()
		while c.get_pending_training() != &"":
			var attr_id := c.get_pending_training()
			var skill := await choose_training(DataRegistry.attribute(attr_id), c.get_training_choices(attr_id))
			c.claim_training(attr_id, skill)
			player.setup_from_character(c)
			GameState.save()
		_campfire_page(player, "stats", tr("ST_CONFIRMED")))
	var hint := _text(box, msg if msg != "" else tr("CAMPFIRE_STATS_HINT"), 8, Color("7ad86a") if msg != "" else MenuTheme.TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	refresh.call()
	UIKit.focus_later(first if first and not first.disabled else back)


## "+10 Max HP, +0.2 HP regen" for `count` attribute points (keeps decimals).
static func _per_point_lines(mods: Array, count: int) -> PackedStringArray:
	var out := PackedStringArray()
	for m: StatModifier in mods:
		out.append(ItemInstance.describe_modifier(StatModifier.create(m.stat, m.value * count, m.type)))
	return out


func _step_button(parent: Node, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(22, 20)
	b.add_theme_font_override(&"font", MenuTheme.FONT)
	b.add_theme_font_size_override(&"font_size", 12)
	b.add_theme_color_override(&"font_color", MenuTheme.GOLD)
	b.add_theme_color_override(&"font_disabled_color", Color(MenuTheme.TEXT_DIM, 0.35))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	MenuTheme.style_entry(b)
	parent.add_child(b)
	return b


# --- Skills -----------------------------------------------------------------------

func _skills_page(box: VBoxContainer, player: Player, c: CharacterData) -> void:
	var cols := UIKit.hbox(box, 10)
	var info := InfoBox.new(180, 190)
	var show := func(title: String, body: String, icon: Texture2D, color: Color) -> void:
		info.show_info(title, body, icon, color)
	var board := SkillBoard.new()
	cols.add_child(board)
	board.setup(c, player, true, show, 7)
	board.changed.connect(GameState.save)
	cols.add_child(info)
	info.show_info(tr("CAMPFIRE_SKILLS"), tr("CAMPFIRE_SKILLS_HINT"), MenuTheme.tex(MenuTheme.UI_ART + "icon_tab_skills.png"), MenuTheme.GOLD)
	var back := _center_button(box, "MENU_BACK", _campfire_page.bind(player, "main"), MenuTheme.UI_ART + "icon_prev.png")
	UIKit.focus_later(board.first_focus if board.first_focus else back)


# --- Death / pause / messages ------------------------------------------------

func show_death(where: String) -> void:
	var box := _open(330)
	var em := MenuTheme.icon_rect(MenuTheme.tex(MenuTheme.UI_ART + "emblem_skull.png"))
	em.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(em)
	var t := _title(box, "DEATH_TITLE", Color("ff5a5a"))
	t.add_theme_font_size_override(&"font_size", 20)
	t.add_theme_color_override(&"font_shadow_color", Color(1, 0.2, 0.2, 0.4))
	t.add_theme_constant_override(&"shadow_outline_size", 8)
	t.add_theme_constant_override(&"shadow_offset_x", 0)
	t.add_theme_constant_override(&"shadow_offset_y", 0)
	if where != "":
		var w := _text(box, where, 9)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_button(box, "DEATH_CONTINUE", _close)
	await _closed


func open_pause_menu() -> void:
	var box := _open(310, true)
	box.add_theme_constant_override(&"separation", 8)
	_cancel = _close
	MenuTheme.title_plate(box, tr("PAUSE_TITLE"))
	var resume := MenuTheme.button("PAUSE_RESUME", "", _close, 170, 12)
	resume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(resume)
	UIKit.focus_later(resume)
	SettingsControls.build(box)
	var quit := MenuTheme.button("PAUSE_SAVE_QUIT", "", func() -> void:
		GameState.save()
		_close()
		get_tree().change_scene_to_file(MAIN_MENU), 170, 12)
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(quit)


func _unhandled_input(event: InputEvent) -> void:
	if _busy and _cancel.is_valid() and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		_cancel.call()
