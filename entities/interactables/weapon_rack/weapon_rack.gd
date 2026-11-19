@tool
class_name WeaponRack
extends Interactable
## Training-room stand: interact to equip its weapon in the current slot.

@export var weapon: WeaponData:
	set(v):
		weapon = v
		queue_redraw()

var _label: Label


func _ready() -> void:
	super._ready()
	prompt_key = "PROMPT_TAKE_WEAPON"
	if get_child_count() == 0:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(20, 28)
		shape.shape = rect
		shape.position = Vector2(0, -14)
		add_child(shape)
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 7)
	_label.add_theme_color_override(&"font_color", Color("ffd36b"))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(-30, -44)
	_label.size = Vector2(60, 10)
	add_child(_label)
	_update_label()
	if not Engine.is_editor_hint():
		EventBus.locale_changed.connect(func(_l: String) -> void: _update_label())


func _update_label() -> void:
	if _label and weapon:
		_label.text = tr(weapon.display_name_key)


func _on_interact(player: Node) -> void:
	if weapon and player is Player:
		(player as Player).equip_weapon(weapon)


func _draw() -> void:
	draw_rect(Rect2(-10, -2, 20, 2), Color("6b5a8e"))
	draw_rect(Rect2(-1, -30, 2, 28), Color("6b5a8e"))
	if weapon:
		WeaponIcon.draw(self, weapon.weapon_type, Vector2(0, -20), 1.0)
