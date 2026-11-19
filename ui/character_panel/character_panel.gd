class_name CharacterPanel
extends CanvasLayer
## Character sheet toggled with the inventory key (Tab): attributes and the
## resulting stats. Becomes the inventory/equipment screen in phase 9.

const SHOWN_STATS: Array[Array] = [
	[Stat.MAX_HP, "STAT_HP", "%d"],
	[Stat.HP_REGEN, "STAT_HP_REGEN", "%.1f/s"],
	[Stat.MAX_STAMINA, "STAT_STAMINA", "%d"],
	[Stat.STAMINA_REGEN, "STAT_STAMINA_REGEN", "%.1f/s"],
	[Stat.MAX_MANA, "STAT_MANA", "%d"],
	[Stat.MANA_REGEN, "STAT_MANA_REGEN", "%.2f/s"],
	[Stat.BASE_DAMAGE, "STAT_BASE_DAMAGE", "%.1f"],
	[Stat.ATTACK_SPEED, "STAT_ATTACK_SPEED", "x%.2f"],
	[Stat.MOVE_SPEED, "STAT_MOVE_SPEED", "%d"],
	[Stat.CRIT_CHANCE, "STAT_CRIT", "pct"],
	[Stat.COOLDOWN_REDUCTION, "STAT_CDR", "pct"],
	[Stat.ARMOR, "STAT_ARMOR", "%d"],
]

var _root: PanelContainer
var _body: VBoxContainer


func _ready() -> void:
	layer = 10
	_root = UIKit.panel(null, Color(UIKit.PANEL, 0.95), 8)
	_root.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_root.position = Vector2(640 - 200, 40)
	_root.custom_minimum_size = Vector2(190, 0)
	add_child(_root)
	_body = UIKit.vbox(_root, 2)
	_root.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inventory"):
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	_root.visible = not _root.visible
	if _root.visible:
		refresh()


func refresh() -> void:
	UIKit.clear(_body)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var c := GameState.character
	UIKit.label(c.name if c else tr("CP_NO_CHARACTER"), 12, UIKit.ACCENT, _body)
	if c:
		var diff := c.get_difficulty()
		UIKit.label("%s · %s %s" % [tr(diff.display_name_key), tr("CP_FLOOR"), c.current_floor], 8, UIKit.TEXT_DIM, _body)
	if player == null:
		return
	UIKit.label("CP_ATTRIBUTES", 9, UIKit.TEXT_DIM, _body)
	for attr: AttributeData in DataRegistry.attributes():
		var row := UIKit.hbox(_body, 4)
		var name := tr(attr.name_key)
		if attr.id == player.primary_attribute:
			name += " ★"
		var l := UIKit.label(name, 9, attr.color, row)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIKit.label(str(int(player.stats.get_stat(attr.id))), 9, UIKit.TEXT, row)
	UIKit.label("CP_STATS", 9, UIKit.TEXT_DIM, _body)
	for entry in SHOWN_STATS:
		var row := UIKit.hbox(_body, 4)
		var l := UIKit.label(entry[1], 8, UIKit.TEXT, row)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := player.stats.get_stat(entry[0])
		var text: String = UIKit.format_percent(v) if entry[2] == "pct" else entry[2] % v
		UIKit.label(text, 8, UIKit.TEXT, row)
	var hint := UIKit.label("CP_PRIMARY_NOTE", 7, UIKit.TEXT_DIM, _body)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
