class_name UIKit
## Small helpers to build consistent menus from code.

const BG := Color("1b1830")
const PANEL := Color("2a2440")
const PANEL_LIGHT := Color("3a3258")
const ACCENT := Color("ffd36b")
const TEXT := Color("e8e6f0")
const TEXT_DIM := Color("9a94b8")
const DANGER := Color("ff5a5a")


static func label(text: String, size: int = 10, color: Color = TEXT, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	if parent:
		parent.add_child(l)
	return l


static func button(text: String, on_press: Callable = Callable(), parent: Node = null, min_width: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override(&"font_size", 10)
	b.custom_minimum_size.x = min_width
	b.pressed.connect(func() -> void: AudioManager.play_sfx(&"ui_click", -6.0, 0.0))
	if on_press.is_valid():
		b.pressed.connect(on_press)
	if parent:
		parent.add_child(b)
	return b


static func panel(parent: Node = null, color: Color = PANEL, padding: int = 6) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(padding)
	p.add_theme_stylebox_override(&"panel", sb)
	if parent:
		parent.add_child(p)
	return p


static func vbox(parent: Node = null, sep: int = 4) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", sep)
	if parent:
		parent.add_child(v)
	return v


static func hbox(parent: Node = null, sep: int = 4) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", sep)
	if parent:
		parent.add_child(h)
	return h


## Full-screen background + centered column. Returns the column.
static func screen(root: Control, width: float = 0.0) -> VBoxContainer:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var col := vbox(center, 6)
	col.custom_minimum_size.x = width
	return col


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


static func format_percent(v: float) -> String:
	return "%d%%" % roundi(v * 100.0)


## grab_focus on the next frame, skipped if the control was freed meanwhile.
static func focus_later(c: Control) -> void:
	var id := c.get_instance_id()  # an id, not the node: it may be freed first
	(Engine.get_main_loop() as SceneTree).process_frame.connect(func() -> void:
		var node := instance_from_id(id) as Control
		if node and node.is_inside_tree() and node.is_visible_in_tree():
			node.grab_focus(), CONNECT_ONE_SHOT)
