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
	var path := "res://art/icons/%s/%s.png" % [kind, id]
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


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
