extends Control
## Lists the 3 character slots: play / delete a character, or create one.

const MAIN_MENU := "res://ui/main_menu/main_menu.tscn"

var _list: VBoxContainer
var _confirm: ConfirmationDialog
var _pending_delete: int = -1


func _ready() -> void:
	MenuTheme.add_background(self)
	var top := CenterContainer.new()
	top.position = Vector2(0, 10)
	top.size = Vector2(640, 50)
	add_child(top)
	MenuTheme.heading(top, "SLOT_TITLE")
	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 8)
	_list.position = Vector2(170, 66)
	_list.size = Vector2(300, 0)
	add_child(_list)
	var bottom := CenterContainer.new()
	bottom.position = Vector2(0, 318)
	bottom.size = Vector2(640, 30)
	add_child(bottom)
	bottom.add_child(MenuTheme.button("MENU_BACK", MenuTheme.UI_ART + "icon_prev.png", _go_back, 120))

	_confirm = ConfirmationDialog.new()
	_confirm.title = tr("SLOT_DELETE_TITLE")
	_confirm.ok_button_text = tr("SLOT_DELETE")
	_confirm.cancel_button_text = tr("MENU_BACK")
	_confirm.confirmed.connect(_on_delete_confirmed)
	add_child(_confirm)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		_go_back()


func _refresh() -> void:
	UIKit.clear(_list)
	var first_button: Button = null
	for i in SaveManager.SLOT_COUNT:
		var b := _build_slot(i)
		if first_button == null:
			first_button = b
	if first_button:
		UIKit.focus_later(first_button)


func _build_slot(i: int) -> Button:
	var c := SaveManager.load_character(i)
	var p := MenuTheme.panel(_list, "panel" if c else "panel_plain", 8)
	p.custom_minimum_size.y = 62
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	p.add_child(row)
	var portrait := MenuTheme.icon_rect(MenuTheme.tex(MenuTheme.UI_ART + ("portrait_hero.png" if c else "portrait_empty.png")))
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(portrait)
	var info := VBoxContainer.new()
	info.add_theme_constant_override(&"separation", 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	MenuTheme.label(tr("SLOT_N") % (i + 1), 8, MenuTheme.TEXT_DIM, info)
	var main_button: Button
	if c == null:
		var e := MenuTheme.label("SLOT_EMPTY", 12, MenuTheme.TEXT, info)
		e.add_theme_font_override(&"font", MenuTheme.FONT)
		main_button = MenuTheme.button("SLOT_CREATE", MenuTheme.UI_ART + "icon_plus.png", GameState.create_in_slot.bind(i), 96, 11)
		row.add_child(main_button)
	else:
		var n := MenuTheme.label(c.name, 12, MenuTheme.TEXT, info)
		n.add_theme_font_override(&"font", MenuTheme.FONT)
		var diff := c.get_difficulty()
		var attr := DataRegistry.attribute(c.primary)
		var line := "Lv%d · %s · %s · %s" % [c.level,
			tr(diff.display_name_key) if diff else "?",
			tr(attr.name_key) if attr else "?",
			(tr("SLOT_FLOOR") % c.current_floor) if c.is_complete() else tr("SLOT_INCOMPLETE"),
		]
		MenuTheme.label(line, 8, MenuTheme.TEXT_DIM, info)
		main_button = MenuTheme.button("SLOT_PLAY", MenuTheme.MENU_ART + "icon_play.png", GameState.continue_slot.bind(i), 86, 11)
		row.add_child(main_button)
		var del := MenuTheme.button("", MenuTheme.UI_ART + "icon_trash.png", _ask_delete.bind(i, c.name), 44, 11)
		del.tooltip_text = tr("SLOT_DELETE")
		del.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(del)
	main_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return main_button


func _ask_delete(slot: int, char_name: String) -> void:
	_pending_delete = slot
	_confirm.dialog_text = tr("SLOT_DELETE_CONFIRM") % char_name
	_confirm.popup_centered()


func _on_delete_confirmed() -> void:
	if _pending_delete >= 0:
		SaveManager.delete_slot(_pending_delete)
		_pending_delete = -1
		_refresh()


func _go_back() -> void:
	get_tree().change_scene_to_file(MAIN_MENU)
