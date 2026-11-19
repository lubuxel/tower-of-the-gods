class_name TextInput
extends PanelContainer
## One-line text field that reads keys itself and NEVER turns on the OS
## input method (on Linux, ibus/Unikey through XIM keeps eating game keys
## once a LineEdit has activated it). Vietnamese comes from built-in Telex.

signal submitted(text: String)

@export var max_length: int = 16
@export var placeholder: String = ""
## Built-in Telex typing (aa=â, dd=đ, s/f/r/x/j tones...).
@export var telex: bool = true

## Final text: committed part + current word converted.
var text: String:
	get: return _committed + (Telex.convert_word(_keys) if telex else _keys)
	set(v):
		_committed = v
		_keys = ""
		_refresh()

var _committed := ""
var _keys := ""  # keystrokes of the word being typed
var _label: Label
var _blink := 0.0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("14121f")
	sb.set_border_width_all(1)
	sb.border_color = UIKit.PANEL_LIGHT
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(4)
	add_theme_stylebox_override(&"panel", sb)
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 10)
	add_child(_label)
	focus_entered.connect(_on_focus_changed)
	focus_exited.connect(_on_focus_changed)


func _ready() -> void:
	_refresh()


func _process(delta: float) -> void:
	if has_focus():
		_blink += delta
		_refresh()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		accept_event()
		return
	var k := event as InputEventKey
	if k == null or not k.pressed:
		return
	match k.keycode:
		KEY_BACKSPACE:
			if not _keys.is_empty():
				_keys = _keys.left(-1)
			else:
				_committed = _committed.left(-1)
			accept_event()
		KEY_ENTER, KEY_KP_ENTER:
			accept_event()
			submitted.emit(text)
		KEY_ESCAPE, KEY_TAB, KEY_UP, KEY_DOWN:
			return  # let menus / focus navigation handle these
		_:
			if k.unicode >= 32 and not k.ctrl_pressed and not k.alt_pressed and not k.meta_pressed:
				var c := char(k.unicode)
				accept_event()
				if text.length() >= max_length and c != " ":
					# still allow keys that only change the last word (tones, aa...)
					var trial := _committed + (Telex.convert_word(_keys + c) if telex else _keys + c)
					if trial.length() > max_length:
						return
				if c == " ":
					if text.length() >= max_length:
						return
					_committed = text + " "
					_keys = ""
				else:
					_keys += c
	_refresh()


func _on_focus_changed() -> void:
	_blink = 0.0
	var sb := get_theme_stylebox(&"panel") as StyleBoxFlat
	sb.border_color = UIKit.ACCENT if has_focus() else UIKit.PANEL_LIGHT
	_refresh()


func _refresh() -> void:
	if _label == null:
		return
	var t := text
	if t.is_empty() and not has_focus():
		_label.text = placeholder
		_label.add_theme_color_override(&"font_color", UIKit.TEXT_DIM)
		return
	_label.add_theme_color_override(&"font_color", UIKit.TEXT)
	var caret := "|" if has_focus() and fmod(_blink, 1.0) < 0.55 else " "
	_label.text = t + caret
