extends Control
## Main menu: pixel-art scene (made by tools/gen_menu_art.py) with slow
## moving clouds, the title for the current language, and framed buttons:
## Play (slot screen), Continue, Training room, Settings, Quit.

const TRAINING_ROOM := "res://floors/test_room/test_room.tscn"
const SLOT_SCREEN := "res://ui/slot_select/slot_select.tscn"
const ART := "res://ui/main_menu/art/"
const FONT := preload("res://assets/fonts/NotoSerif-Bold.ttf")
const TEXT := Color("f2e6cf")
const TEXT_FOCUS := Color("fff3d6")

var _layers := {}
var _title: TextureRect
var _buttons: VBoxContainer
var _settings: PanelContainer
var _status: Label
var _t := 0.0
var _continue_button: Button
var _play_button: Button
var _settings_button: Button
var _language_option: OptionButton


func _ready() -> void:
	AudioManager.play_music(&"menu")
	Admin.leave_admin_run()  # back to the real save slots
	_build_art()
	_build_title()
	_build_buttons()
	_build_settings()
	var version := _label("v" + str(ProjectSettings.get_setting("application/config/version")), 9, Color("a99cc8"))
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	version.position = Vector2(640 - 44, 360 - 18)
	_status = _label("", 9, Color("c9b8f0"))
	_status.position = Vector2(0, 330)
	_status.size = Vector2(640, 16)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if Admin.enabled:
		_build_admin()
	EventBus.locale_changed.connect(func(_l: String) -> void: _update_title())
	(_play_button if _continue_button.disabled else _continue_button).grab_focus()


func _process(delta: float) -> void:
	_t += delta
	# Clouds drift a few pixels (multiples of 2 = whole art pixels).
	_drift(&"clouds_left", sin(_t * 0.25) * 4.0)
	_drift(&"clouds_right", sin(_t * 0.2 + 1.5) * 5.0)
	_drift(&"clouds_small", sin(_t * 0.35 + 3.0) * 6.0)


func _drift(id: StringName, dx: float) -> void:
	var l: TextureRect = _layers.get(id)
	if l:
		l.position.x = roundf(dx / 2.0) * 2.0


# --- Art ---------------------------------------------------------------------------

func _build_art() -> void:
	var bg := ColorRect.new()
	bg.color = Color("0d091a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	for id in [&"sky", &"far", &"tower", &"clouds_small", &"clouds_right", &"clouds_left", &"front"]:
		var r := TextureRect.new()
		r.texture = load(ART + String(id) + ".png")
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.size = Vector2(640, 360)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		_layers[id] = r
		if id == &"far":
			var fx := preload("res://ui/main_menu/menu_sky_fx.gd").new()
			fx.size = Vector2(640, 360)
			add_child(fx)


func _build_title() -> void:
	_title = TextureRect.new()
	_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_title.size = Vector2(340, 98)
	_title.position = Vector2(150, 2)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_update_title()


func _update_title() -> void:
	var file := "title_vi.png" if TranslationServer.get_locale().begins_with("vi") else "title_en.png"
	_title.texture = load(ART + file)


# --- Buttons -------------------------------------------------------------------------

func _frame_style(file: String) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(ART + file)
	# 7 px glow padding around a 170x30 frame; the pointed ends don't stretch.
	sb.texture_margin_left = 21
	sb.texture_margin_right = 21
	sb.texture_margin_top = 12
	sb.texture_margin_bottom = 12
	sb.expand_margin_left = 7
	sb.expand_margin_right = 7
	sb.expand_margin_top = 7
	sb.expand_margin_bottom = 7
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _fancy_button(text_key: String, icon_file: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text_key
	b.icon = load(ART + icon_file)
	b.custom_minimum_size = Vector2(170, 30)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.expand_icon = false
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_theme_font_override(&"font", FONT)
	b.add_theme_font_size_override(&"font_size", 13)
	for c in [&"font_color", &"font_pressed_color"]:
		b.add_theme_color_override(c, TEXT)
	for c in [&"font_hover_color", &"font_focus_color", &"font_hover_pressed_color"]:
		b.add_theme_color_override(c, TEXT_FOCUS)
	b.add_theme_color_override(&"font_disabled_color", Color(TEXT, 0.35))
	b.add_theme_color_override(&"icon_disabled_color", Color(1, 1, 1, 0.3))
	b.add_theme_constant_override(&"h_separation", 0)
	var normal := _frame_style("button.png")
	var focus := _frame_style("button_focus.png")
	b.add_theme_stylebox_override(&"normal", normal)
	b.add_theme_stylebox_override(&"disabled", normal)
	b.add_theme_stylebox_override(&"hover", focus)
	b.add_theme_stylebox_override(&"pressed", focus)
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override(&"hover_pressed", focus)
	# Keyboard / gamepad focus looks like hover.
	b.focus_entered.connect(func() -> void: b.add_theme_stylebox_override(&"normal", focus))
	b.focus_exited.connect(func() -> void: b.add_theme_stylebox_override(&"normal", normal))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.grab_focus())
	b.pressed.connect(func() -> void: AudioManager.play_sfx(&"ui_confirm", -4.0, 0.0))
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


func _build_buttons() -> void:
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override(&"separation", 11)
	_buttons.position = Vector2(235, 112)
	_buttons.size = Vector2(170, 0)
	add_child(_buttons)
	_play_button = _fancy_button("MENU_PLAY", "icon_play.png", func() -> void: get_tree().change_scene_to_file(SLOT_SCREEN))
	_buttons.add_child(_play_button)
	var latest := SaveManager.latest_slot()
	_continue_button = _fancy_button("MENU_CONTINUE", "icon_continue.png", GameState.continue_slot.bind(latest))
	_continue_button.disabled = latest < 0
	_buttons.add_child(_continue_button)
	_buttons.add_child(_fancy_button("MENU_TRAINING", "icon_training.png", func() -> void:
		GameState.character = null  # free practice with default stats
		get_tree().change_scene_to_file(TRAINING_ROOM)))
	_settings_button = _fancy_button("MENU_SETTINGS", "icon_settings.png", _show_settings.bind(true))
	_buttons.add_child(_settings_button)
	_buttons.add_child(_fancy_button("MENU_QUIT", "icon_quit.png", get_tree().quit))


# --- Admin (debug builds / --admin / admin.txt) ------------------------------------

var _admin_panel: PanelContainer


func _build_admin() -> void:
	var b := UIKit.button("ADMIN_MENU", _toggle_admin, self, 70)
	b.position = Vector2(8, 8)
	b.add_theme_font_size_override(&"font_size", 9)
	b.add_theme_color_override(&"font_color", Color("ff7a7a"))
	_admin_panel = UIKit.panel(self, Color(0.06, 0.04, 0.1, 0.95), 8)
	_admin_panel.position = Vector2(8, 32)
	_admin_panel.visible = false
	var v := UIKit.vbox(_admin_panel, 4)
	var drow := UIKit.hbox(v, 6)
	UIKit.label("ADMIN_DIFFICULTY", 9, UIKit.TEXT, drow)
	var diff := OptionButton.new()
	diff.add_theme_font_size_override(&"font_size", 9)
	diff.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var diffs: Array = DataRegistry.difficulties()
	diffs.sort_custom(func(x: DifficultyData, y: DifficultyData) -> bool: return x.order < y.order)
	for d: DifficultyData in diffs:
		diff.add_item(tr(d.display_name_key))
		diff.set_item_metadata(diff.item_count - 1, d.id)
		if d.id == Admin.difficulty_id:
			diff.select(diff.item_count - 1)
	diff.item_selected.connect(func(i: int) -> void: Admin.difficulty_id = diff.get_item_metadata(i))
	drow.add_child(diff)
	UIKit.label("ADMIN_PICK_FLOOR", 10, Color("ff7a7a"), v)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 4)
	grid.add_theme_constant_override(&"v_separation", 4)
	v.add_child(grid)
	for fd: FloorData in DataRegistry.floors():
		var n := fd.floor_number
		UIKit.button(tr("CP_FLOOR") + " %d" % n, Admin.start_test_run.bind(n), grid, 60)
	UIKit.button("MENU_TRAINING", Admin.start_test_run.bind(1, TRAINING_ROOM), v)
	var hint := UIKit.label("ADMIN_MENU_HINT", 8, UIKit.TEXT_DIM, v)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = 200


func _toggle_admin() -> void:
	_admin_panel.visible = not _admin_panel.visible


# --- Settings ------------------------------------------------------------------------

func _build_settings() -> void:
	_settings = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.075, 0.16, 0.94)
	sb.border_color = Color("6c5c94")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 6
	_settings.add_theme_stylebox_override(&"panel", sb)
	_settings.position = Vector2(170, 112)
	_settings.custom_minimum_size = Vector2(300, 0)
	_settings.visible = false
	add_child(_settings)
	var col := UIKit.vbox(_settings, 8)
	var row := UIKit.hbox(col, 8)
	var lang := UIKit.label("SETTINGS_LANGUAGE", 10, UIKit.TEXT, row)
	lang.custom_minimum_size.x = 90
	_language_option = OptionButton.new()
	_language_option.custom_minimum_size.x = 130
	_language_option.add_theme_font_size_override(&"font_size", 10)
	for locale in Settings.SUPPORTED_LOCALES:
		_language_option.add_item("LANG_" + locale.to_upper())
		_language_option.set_item_metadata(_language_option.item_count - 1, locale)
	_language_option.select(Settings.SUPPORTED_LOCALES.find(Settings.locale))
	_language_option.item_selected.connect(func(index: int) -> void:
		Settings.set_locale(_language_option.get_item_metadata(index)))
	row.add_child(_language_option)
	SettingsControls.build(col)
	var back := _fancy_button("MENU_BACK", "icon_back.png", _show_settings.bind(false))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(back)


func _show_settings(show: bool) -> void:
	_buttons.visible = not show
	_settings.visible = show
	_status.text = ""
	if show:
		_language_option.grab_focus()
	else:
		_settings_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _settings.visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		_show_settings(false)


func _label(text: String, size: int, color: Color) -> Label:
	var l := UIKit.label(text, size, color, self)
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.1))
	l.add_theme_constant_override(&"outline_size", 3)
	return l
