class_name InfoBox
extends PanelContainer
## Framed details box: big icon + coloured title, then wrapped text lines.
## Used by the shop and the campfire skill screen.

var _icon: TextureRect
var _icon_frame: PanelContainer
var _title: Label
var _body: Label


func _init(width: float = 170.0, height: float = 150.0) -> void:
	var sb := MenuTheme.box_style(false, 6)
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	add_theme_stylebox_override(&"panel", sb)
	custom_minimum_size = Vector2(width, height)
	var v := UIKit.vbox(self, 4)
	var head := UIKit.hbox(v, 6)
	_icon_frame = PanelContainer.new()
	_icon_frame.add_theme_stylebox_override(&"panel", ItemUI.cell_style(ItemUI.CELL_BORDER))
	_icon_frame.custom_minimum_size = Vector2(36, 36)
	_icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_icon_frame)
	_icon = TextureRect.new()
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_frame.add_child(_icon)
	_title = MenuTheme.label("", 9, MenuTheme.TEXT, head)
	_title.add_theme_font_override(&"font", MenuTheme.FONT)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var line := ColorRect.new()
	line.color = Color(MenuTheme.GOLD, 0.35)
	line.custom_minimum_size.y = 1
	v.add_child(line)
	_body = MenuTheme.label("", 8, MenuTheme.TEXT, v)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size.x = width - 16


func show_info(title: String, body: String, icon: Texture2D = null, color: Color = MenuTheme.TEXT, body_color: Color = MenuTheme.TEXT) -> void:
	_title.text = title
	_title.add_theme_color_override(&"font_color", color)
	_body.text = body
	_body.add_theme_color_override(&"font_color", body_color)
	_icon.texture = icon
	_icon_frame.visible = icon != null
	_icon_frame.add_theme_stylebox_override(&"panel", ItemUI.cell_style(color.darkened(0.2) if icon else ItemUI.CELL_BORDER))


## Item name in its rarity colour, then its stats; red text if the character
## cannot use it yet.
func show_item(it: ItemInstance, extra: PackedStringArray = PackedStringArray()) -> void:
	var c := GameState.character
	var lines := it.describe(c)
	if it.item.description_key != "":
		lines.append(TranslationServer.translate(it.item.description_key))
	lines.append_array(extra)
	show_info(ItemUI.item_label(it), "\n".join(lines), ItemUI.item_icon(it), it.get_color(),
		UIKit.DANGER if c and not it.meets_requirement(c) else MenuTheme.TEXT)
