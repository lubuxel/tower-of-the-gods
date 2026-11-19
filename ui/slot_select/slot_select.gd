extends Control
## Lists the 3 character slots: play / delete a character, or create one.

const MAIN_MENU := "res://ui/main_menu/main_menu.tscn"

var _list: VBoxContainer
var _confirm: ConfirmationDialog
var _pending_delete: int = -1


func _ready() -> void:
	var col := UIKit.screen(self, 300)
	var title := UIKit.label("SLOT_TITLE", 16, UIKit.ACCENT, col)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list = UIKit.vbox(col, 6)
	var back := UIKit.button("MENU_BACK", _go_back, col, 120)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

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
	var p := UIKit.panel(_list, UIKit.PANEL)
	var row := UIKit.hbox(p, 8)
	var info := UIKit.vbox(row, 1)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIKit.label(tr("SLOT_N") % (i + 1), 8, UIKit.TEXT_DIM, info)
	var main_button: Button
	if c == null:
		UIKit.label("SLOT_EMPTY", 11, UIKit.TEXT_DIM, info)
		main_button = UIKit.button("SLOT_CREATE", GameState.create_in_slot.bind(i), row, 70)
	else:
		UIKit.label(c.name, 12, UIKit.TEXT, info)
		var diff := c.get_difficulty()
		var attr := DataRegistry.attribute(c.primary)
		var line := "Lv%d · %s · %s · %s" % [c.level,
			tr(diff.display_name_key) if diff else "?",
			tr(attr.name_key) if attr else "?",
			(tr("SLOT_FLOOR") % c.current_floor) if c.is_complete() else tr("SLOT_INCOMPLETE"),
		]
		UIKit.label(line, 8, UIKit.TEXT_DIM, info)
		main_button = UIKit.button("SLOT_PLAY", GameState.continue_slot.bind(i), row, 60)
		var del := UIKit.button("SLOT_DELETE", _ask_delete.bind(i, c.name), row, 50)
		del.add_theme_color_override(&"font_color", UIKit.DANGER)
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
