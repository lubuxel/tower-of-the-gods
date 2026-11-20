class_name ItemUI
## Shared pieces for item screens (inventory, shop): rarity-coloured item
## buttons and a details box that follows focus / mouse hover.

const SLOT_KEYS := {
	&"weapon_1": "SLOT_WEAPON_1", &"weapon_2": "SLOT_WEAPON_2", &"helmet": "SLOT_HELMET",
	&"armor": "SLOT_ARMOR", &"pants": "SLOT_PANTS", &"shoes": "SLOT_SHOES",
	&"acc_1": "SLOT_ACC", &"acc_2": "SLOT_ACC", &"acc_3": "SLOT_ACC", &"acc_4": "SLOT_ACC",
}


## Artist icon res://art/icons/<kind>/<id>.png, or null.
static func art_icon(kind: String, id: StringName) -> Texture2D:
	return SpriteAnimator.load_texture("res://art/icons/%s/%s.png" % [kind, id])


static func item_label(it: ItemInstance) -> String:
	return "%s Lv%d" % [it.display_name(), it.level] + (" ★" if it.is_hero() else "")


## Button in the item's rarity colour; shows its details in `details` on
## focus / hover. `extra` is appended to the text (price...).
static func item_button(parent: Node, it: ItemInstance, on_press: Callable, details: Label, extra: String = "", min_width: float = 0.0) -> Button:
	var b := UIKit.button(item_label(it) + extra, on_press, parent, min_width)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override(&"font_size", 8)
	b.add_theme_color_override(&"font_color", it.get_color())
	b.add_theme_color_override(&"font_focus_color", it.get_color().lightened(0.3))
	b.add_theme_color_override(&"font_hover_color", it.get_color().lightened(0.3))
	b.clip_text = true
	var icon := art_icon("items", it.item.id)
	if icon == null and it.item is WeaponData:
		icon = MenuTheme.weapon_icon(it.item)
	if icon:
		b.icon = icon
		b.expand_icon = true
		b.add_theme_constant_override(&"icon_max_width", 14)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var show := func() -> void: show_details(details, it)
	b.focus_entered.connect(show)
	b.mouse_entered.connect(show)
	return b


static func show_details(details: Label, it: ItemInstance, footer: String = "") -> void:
	if details == null or not is_instance_valid(details):
		return
	var c := GameState.character
	var lines := PackedStringArray([item_label(it)])
	lines.append_array(it.describe(c))
	if it.item.description_key != "":
		lines.append(TranslationServer.translate(it.item.description_key))
	if footer != "":
		lines.append(footer)
	details.text = "\n".join(lines)
	details.add_theme_color_override(&"font_color", UIKit.DANGER if c and not it.meets_requirement(c) else UIKit.TEXT)


## Scrollable list area of a fixed height.
static func scroll_list(parent: Node, height: float, sep: int = 2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = height
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(sc)
	var v := UIKit.vbox(sc, sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


static func details_label(parent: Node, height: float = 70.0) -> Label:
	var p := UIKit.panel(parent, Color("14121f"), 4)
	p.custom_minimum_size.y = height
	var l := UIKit.label("", 8, UIKit.TEXT, p)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 160
	return l


# --- Icon cells (bag, equipment, shop, skill grids) ------------------------------

const CELL_BG := Color("120d1e")
const CELL_BORDER := Color("4a3f66")
const CELL_GOLD := Color("f0c27a")


static func cell_style(border: Color, width: int = 1, bg: Color = CELL_BG) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(1)
	sb.set_content_margin_all(2)
	return sb


## Square icon button. `border` tints the frame (item rarity); `ghost` is a faint
## picture shown when the cell is empty (slot silhouette). Gold frame on
## focus / hover; `set_cell_selected` keeps it lit.
static func icon_cell(parent: Node, icon: Texture2D, size: float = 26.0, border: Color = CELL_BORDER, ghost: Texture2D = null) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size, size)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var bg := CELL_BG if icon == null else CELL_BG.lerp(border, 0.12)
	var normal := cell_style(border if icon else CELL_BORDER, 1, bg)
	var lit := cell_style(CELL_GOLD, 2, bg.lightened(0.06))
	b.set_meta(&"normal", normal)
	b.set_meta(&"lit", lit)
	b.add_theme_stylebox_override(&"normal", normal)
	b.add_theme_stylebox_override(&"disabled", normal)
	b.add_theme_stylebox_override(&"hover", lit)
	b.add_theme_stylebox_override(&"pressed", lit)
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	b.focus_entered.connect(func() -> void: b.add_theme_stylebox_override(&"normal", lit))
	b.focus_exited.connect(func() -> void:
		if not b.get_meta(&"selected", false):
			b.add_theme_stylebox_override(&"normal", b.get_meta(&"normal")))
	var pic := icon if icon else ghost
	if pic:
		var r := TextureRect.new()
		r.texture = pic
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		var m := 3.0 if icon else size * 0.28
		r.offset_left = m
		r.offset_top = m
		r.offset_right = -m
		r.offset_bottom = -m
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if icon == null:
			r.modulate = Color(1, 1, 1, 0.22)
		b.add_child(r)
	if parent:
		parent.add_child(b)
	return b


static func set_cell_selected(b: Button, on: bool) -> void:
	b.set_meta(&"selected", on)
	b.add_theme_stylebox_override(&"normal", b.get_meta(&"lit") if on or b.has_focus() else b.get_meta(&"normal"))


## Small text in a corner of a cell (count, key, level...).
## corner: 0 top-left, 1 top-right, 2 bottom-left, 3 bottom-right.
static func cell_tag(b: Control, text: String, color: Color = UIKit.TEXT, corner: int = 3, font_size: int = 7) -> Label:
	var l := UIKit.label(text, font_size, color, b)
	l.add_theme_color_override(&"font_outline_color", Color.BLACK)
	l.add_theme_constant_override(&"outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN if corner % 2 == 1 else Control.GROW_DIRECTION_END
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN if corner >= 2 else Control.GROW_DIRECTION_END
	l.set_anchors_and_offsets_preset([Control.PRESET_TOP_LEFT, Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT][corner], Control.PRESET_MODE_MINSIZE, 1)
	return l


## Icon of an owned item (artist icon, weapon-type icon for weapons).
static func item_icon(it: ItemInstance) -> Texture2D:
	var t := art_icon("items", it.item.id)
	if t == null and it.item is WeaponData:
		t = MenuTheme.weapon_icon(it.item)
	return t


## Cell for an owned item: icon, rarity frame, level tag, letter if no picture.
static func item_cell(parent: Node, it: ItemInstance, size: float = 26.0) -> Button:
	var b := icon_cell(parent, item_icon(it), size, it.get_color())
	if it.icon_fallback_letter() != "":
		b.text = it.icon_fallback_letter()
		b.add_theme_font_size_override(&"font_size", 9)
		b.add_theme_color_override(&"font_color", it.get_color())
	if it.is_hero():
		cell_tag(b, "★", CELL_GOLD, 1)
	return b


static func consumable_icon(p: ConsumableData) -> Texture2D:
	var t := art_icon("items", p.id)
	return t if t else MenuTheme.tex("res://ui/hud/art/icon_potion_%s.png" % ("hp" if p.heal_ratio > 0.0 else "mp"))


## Fixed-size grid of `count` cells; the caller fills cells with `make(i)`.
static func grid(parent: Node, columns: int, sep: int = 2) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override(&"h_separation", sep)
	g.add_theme_constant_override(&"v_separation", sep)
	if parent:
		parent.add_child(g)
	return g
