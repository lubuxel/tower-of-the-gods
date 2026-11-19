class_name MenuTheme
## Shared look of the menu screens (art from tools/gen_menu_art.py and
## tools/gen_ui_art.py): night tower background, gold headings with
## ornaments, framed panels, glowing buttons, choice buttons and cards.

const MENU_ART := "res://ui/main_menu/art/"
const UI_ART := "res://ui/common/art/"
const FONT := preload("res://assets/fonts/NotoSerif-Bold.ttf")
const TITLE_FONT := preload("res://assets/fonts/NotoSerifDisplay-Bold.ttf")
const TEXT := Color("f2e6cf")
const TEXT_FOCUS := Color("fff3d6")
const TEXT_DIM := Color("b8aed0")
const GOLD := Color("f0c27a")


static func tex(path: String) -> Texture2D:
	return load(path) as Texture2D


## Night scene behind the screen. `layers`: menu art ids, back to front.
static func add_background(root: Control, with_hero: bool = false) -> void:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("0d091a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	for id in ["sky", "far", "tower", "clouds_small", "clouds_right", "clouds_left", "front" if with_hero else "front_nohero"]:
		var r := TextureRect.new()
		r.texture = tex(MENU_ART + id + ".png")
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.size = Vector2(640, 360)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.name = "Art_" + id
		root.add_child(r)


## "Step 1/4" (optional) + gold title between diamond ornaments + line.
static func heading(parent: Node, title: String, step: String = "", size: int = 20) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", -2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	if step != "":
		var s := label(step, 9, GOLD, box)
		s.add_theme_font_override(&"font", FONT)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override(&"margin_left", 26)
		s.reparent(pad)
		box.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	row.alignment = BoxContainer.ALIGNMENT_CENTER if step == "" else BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	row.add_child(_ornament(false))
	var t := label(title, size, GOLD, row)
	t.add_theme_font_override(&"font", TITLE_FONT)
	t.add_theme_color_override(&"font_outline_color", Color("2a1018"))
	t.add_theme_constant_override(&"outline_size", 5)
	t.add_theme_color_override(&"font_shadow_color", Color(1.0, 0.6, 0.25, 0.35))
	t.add_theme_constant_override(&"shadow_outline_size", 8)
	t.add_theme_constant_override(&"shadow_offset_x", 0)
	t.add_theme_constant_override(&"shadow_offset_y", 0)
	row.add_child(_ornament(true))
	var line := TextureRect.new()
	line.texture = tex(UI_ART + "heading_line.png")
	line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	line.stretch_mode = TextureRect.STRETCH_KEEP
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if step == "" else Control.SIZE_SHRINK_BEGIN
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line)
	return box


static func _ornament(flip: bool) -> TextureRect:
	var o := TextureRect.new()
	o.texture = tex(UI_ART + "ornament.png")
	o.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	o.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	o.flip_h = flip
	o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return o


static func label(text: String, size: int, color: Color, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", Color(0.04, 0.03, 0.08))
	l.add_theme_constant_override(&"outline_size", 3)
	if parent:
		parent.add_child(l)
	return l


## Framed dark panel (9-slice). `kind`: "panel" (gold) or "panel_plain".
static func panel(parent: Node, kind: String = "panel", padding: int = 10) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = tex(UI_ART + kind + ".png")
	sb.set_texture_margin_all(12)
	sb.set_content_margin_all(padding)
	p.add_theme_stylebox_override(&"panel", sb)
	if parent:
		parent.add_child(p)
	return p


static func _frame(file: String, base: String = MENU_ART) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex(base + file)
	sb.texture_margin_left = 21
	sb.texture_margin_right = 21
	sb.texture_margin_top = 12
	sb.texture_margin_bottom = 12
	sb.set_expand_margin_all(7)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


static func _style_text(b: Button, size: int) -> void:
	b.add_theme_font_override(&"font", FONT)
	b.add_theme_font_size_override(&"font_size", size)
	for c in [&"font_color", &"font_pressed_color"]:
		b.add_theme_color_override(c, TEXT)
	for c in [&"font_hover_color", &"font_focus_color", &"font_hover_pressed_color"]:
		b.add_theme_color_override(c, TEXT_FOCUS)
	b.add_theme_color_override(&"font_disabled_color", Color(TEXT, 0.35))
	b.add_theme_color_override(&"icon_disabled_color", Color(1, 1, 1, 0.3))
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Swaps the "normal" style while focused so keyboard / gamepad focus looks
## like hover; hovering grabs focus.
static func _focus_like_hover(b: Button, normal: StyleBox, focus: StyleBox) -> void:
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	b.focus_entered.connect(func() -> void: b.add_theme_stylebox_override(&"normal", focus))
	b.focus_exited.connect(func() -> void: b.add_theme_stylebox_override(&"normal", normal))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled and b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus())


## Pointed glowing button (main menu style).
static func button(text: String, icon_path: String = "", on_press: Callable = Callable(), width: float = 150.0, font_size: int = 12) -> Button:
	var b := Button.new()
	b.text = text
	if icon_path != "":
		b.icon = tex(icon_path)
	b.custom_minimum_size = Vector2(width, 28)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style_text(b, font_size)
	var normal := _frame("button.png")
	var focus := _frame("button_focus.png")
	b.add_theme_stylebox_override(&"normal", normal)
	b.add_theme_stylebox_override(&"disabled", normal)
	b.add_theme_stylebox_override(&"hover", focus)
	b.add_theme_stylebox_override(&"pressed", focus)
	b.add_theme_stylebox_override(&"hover_pressed", focus)
	_focus_like_hover(b, normal, focus)
	b.pressed.connect(func() -> void: AudioManager.play_sfx(&"ui_confirm", -4.0, 0.0))
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


## Toggle button for picking one of several options (glows when chosen).
static func choice(text: String, icon_path: String = "", on_press: Callable = Callable(), width: float = 90.0) -> Button:
	var b := button(text, icon_path, on_press, width, 11)
	b.toggle_mode = true
	var focus := _frame("button_focus.png")
	b.add_theme_stylebox_override(&"pressed", focus)
	b.add_theme_stylebox_override(&"hover_pressed", focus)
	return b


## Card with a big icon above the text (weapons...).
static func card(text: String, icon_tex: Texture2D, on_press: Callable = Callable(), size: Vector2 = Vector2(96, 58)) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = icon_tex
	b.toggle_mode = true
	b.custom_minimum_size = size
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	_style_text(b, 9)
	var normal := StyleBoxTexture.new()
	normal.texture = tex(UI_ART + "card.png")
	normal.set_texture_margin_all(10)
	normal.set_content_margin_all(5)
	var focus := StyleBoxTexture.new()
	focus.texture = tex(UI_ART + "card_focus.png")
	focus.set_texture_margin_all(16)
	focus.set_expand_margin_all(6)
	focus.set_content_margin_all(5)
	for s in [&"normal", &"disabled"]:
		b.add_theme_stylebox_override(s, normal)
	for s in [&"hover", &"pressed", &"hover_pressed"]:
		b.add_theme_stylebox_override(s, focus)
	_focus_like_hover(b, normal, focus)
	b.pressed.connect(func() -> void: AudioManager.play_sfx(&"ui_click", -4.0, 0.0))
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


static func icon_rect(t: Texture2D, scale: float = 1.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = t.get_size() * scale
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Weapon template -> its icon (ui/common/art/weapon_<type>.png).
static func weapon_icon(w: WeaponData) -> Texture2D:
	var custom := ItemUI.art_icon("items", w.id)  # artist icon wins
	if custom:
		return custom
	var names := ["longsword", "sword_shield", "spear", "hammer", "bow", "staff", "great_shield", "gauntlet"]
	return tex(UI_ART + "weapon_%s.png" % names[clampi(w.weapon_type, 0, names.size() - 1)])


# --- Castle panels (Tab screen, pause menu) ------------------------------------------

## Stone frame panel; `decor` hangs torches + banners on both sides.
static func castle_panel(parent: Node, padding: int = 14, decor: bool = true) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = tex(UI_ART + "castle_frame.png")
	sb.set_texture_margin_all(16)
	sb.set_content_margin_all(padding)
	p.add_theme_stylebox_override(&"panel", sb)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if parent:
		parent.add_child(p)
	if decor:
		var deco := Control.new()
		deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(deco)
		deco.resized.connect(func() -> void: _place_decor(deco, padding))
	return p


static func _place_decor(deco: Control, padding: int) -> void:
	for c in deco.get_children():
		c.queue_free()
	for side in [0, 1]:
		var x := -padding - 1.0 if side == 0 else deco.size.x + padding - 15.0
		var torch := icon_rect(tex(UI_ART + "torch.png"))
		torch.position = Vector2(x, 12)
		deco.add_child(torch)
		var banner := icon_rect(tex(UI_ART + "banner.png"))
		banner.position = Vector2(x - 1, 42)
		deco.add_child(banner)


## Gold heading with an optional icon.
static func section(parent: Node, text: String, icon_path: String = "", size: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	if icon_path != "":
		var i := icon_rect(tex(icon_path))
		i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(i)
	var l := label(text, size, GOLD, h)
	l.add_theme_font_override(&"font", FONT)
	return h


static func box_style(focus: bool = false, padding: int = 4) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex(UI_ART + ("slot_box_focus.png" if focus else "slot_box.png"))
	sb.set_texture_margin_all(4)
	sb.content_margin_left = padding
	sb.content_margin_right = padding
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	return sb


## Dark framed box (lists, details...).
static func box(parent: Node, padding: int = 5) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box_style(false, padding)
	sb.content_margin_top = padding
	sb.content_margin_bottom = padding
	p.add_theme_stylebox_override(&"panel", sb)
	if parent:
		parent.add_child(p)
	return p


## Framed slot look for a list/slot button (gold frame when focused).
static func style_entry(b: Button) -> void:
	var n := box_style()
	var f := box_style(true)
	b.add_theme_stylebox_override(&"normal", n)
	b.add_theme_stylebox_override(&"disabled", n)
	b.add_theme_stylebox_override(&"hover", f)
	b.add_theme_stylebox_override(&"pressed", f)
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	b.focus_entered.connect(func() -> void: b.add_theme_stylebox_override(&"normal", f))
	b.focus_exited.connect(func() -> void: b.add_theme_stylebox_override(&"normal", n))
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func style_slider(s: HSlider) -> void:
	s.add_theme_icon_override(&"grabber", tex(UI_ART + "slider_grabber.png"))
	s.add_theme_icon_override(&"grabber_highlight", tex(UI_ART + "slider_grabber.png"))
	var track := StyleBoxTexture.new()
	track.texture = tex(UI_ART + "slider_track.png")
	track.set_texture_margin_all(2)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var fill := StyleBoxTexture.new()
	fill.texture = tex(UI_ART + "slider_fill.png")
	fill.set_texture_margin_all(2)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	s.add_theme_stylebox_override(&"slider", track)
	s.add_theme_stylebox_override(&"grabber_area", fill)
	s.add_theme_stylebox_override(&"grabber_area_highlight", fill)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func style_check(cb: CheckBox) -> void:
	cb.add_theme_icon_override(&"checked", tex(UI_ART + "check_on.png"))
	cb.add_theme_icon_override(&"unchecked", tex(UI_ART + "check_off.png"))
	cb.add_theme_font_override(&"font", FONT)
	cb.add_theme_color_override(&"font_color", TEXT)
	cb.add_theme_color_override(&"font_hover_color", TEXT_FOCUS)
	cb.add_theme_color_override(&"font_focus_color", TEXT_FOCUS)
	cb.add_theme_color_override(&"font_pressed_color", TEXT)
	cb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Gold title plate ("Paused").
static func title_plate(parent: Node, text: String) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = tex(UI_ART + "title_plate.png")
	sb.texture_margin_left = 12
	sb.texture_margin_right = 12
	sb.texture_margin_top = 8
	sb.texture_margin_bottom = 8
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override(&"panel", sb)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := label(text, 15, GOLD, p)
	l.add_theme_font_override(&"font", TITLE_FONT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if parent:
		parent.add_child(p)
	return p
