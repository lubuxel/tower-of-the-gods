class_name HUD
extends CanvasLayer
## Player HUD (art from tools/gen_ingame_art.py): portrait + level, framed
## HP / stamina / mana / EXP bars, weapon, gold, potions, status effects,
## skill slots; floor title + objective plates (top right); boss bar; the
## interact prompt; a key-cap controls bar at the bottom.
## Binds itself to whichever player emits EventBus.player_spawned.

const ART := "res://ui/hud/art/"
const GOLD := Color("f0c27a")
const CONTROLS := [
	["A/D", "HUD_K_MOVE"], ["W", "HUD_K_JUMP"], ["S", "HUD_K_CROUCH"], ["Space", "HUD_K_DASH"],
	["J", "HUD_K_ATTACK"], ["K", "HUD_K_PARRY"], ["L", "HUD_K_BLOCK"], ["U/I/O/P", "HUD_K_SKILLS"],
	["Q", "HUD_K_SWAP"], ["E", "HUD_K_USE"], ["R/F", "HUD_K_POTIONS"], ["Tab", "HUD_K_BAG"], ["Esc", "HUD_K_MENU"],
]

@export var show_debug_state: bool = false
@export var show_controls_hint: bool = true

var _player: Player
var _hp_bar: HudBar
var _st_bar: HudBar
var _mp_bar: HudBar
var _xp_bar: HudBar
var _level_label: Label
var _weapon_label: Label
var _weapon_icon: TextureRect
var _state_label: Label
var _prompt: Label
var _floor_label: Label
var _floor_plate: PanelContainer
var _objective_label: Label
var _objective_plate: PanelContainer
var _gold_label: Label
var _hp_potions: Label
var _mp_potions: Label
var _money_row: HBoxContainer
var _skill_bar: SkillBar
var _status_label: Label
var _boss_box: VBoxContainer
var _boss_name: Label
var _boss_bar: HudBar
var _portrait_box: Control


func _ready() -> void:
	_build()
	EventBus.player_spawned.connect(bind_player)
	var existing := get_tree().get_first_node_in_group(&"player")
	if existing:
		bind_player(existing)


func bind_player(player: Node) -> void:
	# Only the player of this HUD's own scene.
	if not (player is Player) or not get_parent().is_ancestor_of(player):
		return
	_player = player as Player
	_bind_bar(_hp_bar, _player.health)
	_bind_bar(_st_bar, _player.stamina)
	_bind_bar(_mp_bar, _player.mana)
	if not _player.weapon_changed.is_connected(_on_weapon_changed):
		_player.weapon_changed.connect(_on_weapon_changed)
	_on_weapon_changed(_player.current_weapon())
	_skill_bar.skills = _player.skills


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		return
	if show_debug_state:
		_state_label.text = String(_player.state_machine.get_current_name())
	var floor := get_tree().get_first_node_in_group(&"floor") as BaseFloor
	_floor_plate.visible = floor != null
	_objective_plate.visible = floor != null
	if floor:
		_floor_label.text = floor.get_floor_title()
		var text := floor.get_objective_text()
		if floor.phase == BaseFloor.Phase.CHALLENGE:
			var t := floor.get_elapsed()
			text = "%d:%02d   " % [int(t) / 60, int(t) % 60] + text
		_objective_label.text = text
	var c := GameState.character
	_money_row.visible = c != null
	_xp_bar.visible = c != null
	_level_label.get_parent().visible = c != null
	if c:
		var need := CharacterData.exp_to_next(c.level)
		_xp_bar.max_value = need
		_xp_bar.value = c.exp
		_xp_bar.get_node("Text").text = "%d / %d EXP" % [c.exp, need]
		_level_label.text = tr("HUD_LEVEL") % c.level
		_gold_label.text = tr("HUD_GOLD") % c.gold
		_hp_potions.text = "%s %d [%s]" % [tr("ITEM_HP_POTION_SHORT"), c.consumable_count(&"hp_potion"), InputManager.key_label(&"potion_hp")]
		_mp_potions.text = "%s %d [%s]" % [tr("ITEM_MANA_POTION_SHORT"), c.consumable_count(&"mana_potion"), InputManager.key_label(&"potion_mana")]
	_update_boss_bar()
	var effects := PackedStringArray()
	for e in _player.status_effects.get_active():
		var d: StatusEffectData = e.data
		if d.display_name_key.begins_with("EFFECT_"):
			effects.append("%s%s %ds" % [tr(d.display_name_key), (" x%d" % e.stacks) if e.stacks > 1 else "", ceili(e.remaining)])
	_status_label.text = "  ".join(effects)
	var it := _player.get_nearest_interactable()
	_prompt.visible = it != null
	if it:
		_prompt.text = "[E] " + it.get_prompt()


func _update_boss_bar() -> void:
	var boss: Enemy = null
	for b in get_tree().get_nodes_in_group(&"boss"):
		if b is Enemy and get_parent().is_ancestor_of(b) and not b.health.is_dead and b.state_machine.get_current_name() != &"idle":
			boss = b
			break
	_boss_box.visible = boss != null
	if boss:
		_boss_name.text = tr(boss.display_name_key) + (" — " + tr("BOSS_ENRAGED") if boss.enraged else "")
		if boss.has_method(&"boss_bar_suffix"):  # bosses with several bars
			_boss_name.text += " — " + boss.boss_bar_suffix()
		_boss_bar.max_value = boss.health.max_value
		_boss_bar.value = boss.health.value
		_boss_bar.get_node("Text").text = "%d / %d" % [ceili(boss.health.value), ceili(boss.health.max_value)]


func _bind_bar(bar: HudBar, pool: PoolComponent) -> void:
	# Bound method (not a lambda) so it disconnects when the HUD is freed.
	var update := _on_pool_changed.bind(bar)
	if not pool.changed.is_connected(update):
		pool.changed.connect(update)
	update.call(pool.value, pool.max_value)


func _on_pool_changed(value: float, max_value: float, bar: HudBar) -> void:
	bar.max_value = max_value
	bar.value = value
	bar.get_node("Text").text = "%d / %d" % [mini(ceili(value), ceili(max_value)), ceili(max_value)]


func _on_weapon_changed(weapon: WeaponData) -> void:
	_weapon_label.text = tr(weapon.display_name_key) if weapon else ""
	_weapon_icon.texture = MenuTheme.weapon_icon(weapon) if weapon else null


# --- Build ------------------------------------------------------------------------

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Portrait + level plate
	_portrait_box = Control.new()
	_portrait_box.position = Vector2(4, 3)
	root.add_child(_portrait_box)
	var portrait := _tex_rect(ART + "portrait.png", _portrait_box)
	var lv_plate := PanelContainer.new()
	lv_plate.add_theme_stylebox_override(&"panel", _slice(ART + "plate_small.png", 5, 3, 5, 3, 6, 0))
	lv_plate.position = Vector2(6, 40)
	lv_plate.custom_minimum_size = Vector2(32, 11)
	_portrait_box.add_child(lv_plate)
	_level_label = _make_label(lv_plate, 7, GOLD)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait.position = Vector2.ZERO

	# Bars with icons
	var bars := VBoxContainer.new()
	bars.add_theme_constant_override(&"separation", 2)
	bars.position = Vector2(52, 5)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bars)
	_hp_bar = _icon_bar(bars, "icon_heart.png", "hp")
	_st_bar = _icon_bar(bars, "icon_bolt.png", "st")
	_mp_bar = _icon_bar(bars, "icon_gem.png", "mp")
	_xp_bar = HudBar.new().setup("xp", Vector2(132, 11))
	_xp_bar.position = Vector2(4, 54)
	root.add_child(_xp_bar)

	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	col.position = Vector2(6, 68)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(col)
	var weapon_row := _hbox(col, 3)
	_weapon_icon = TextureRect.new()
	_weapon_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_icon.custom_minimum_size = Vector2(16, 16)
	weapon_row.add_child(_weapon_icon)
	_weapon_label = _make_label(weapon_row, 9, Color("f2e6cf"))
	_money_row = _hbox(col, 3)
	_tex_rect(ART + "icon_coin.png", _money_row).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gold_label = _make_label(_money_row, 8, GOLD)
	_spacer(_money_row, 4)
	_tex_rect(ART + "icon_potion_hp.png", _money_row).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_potions = _make_label(_money_row, 8, Color("ff9a9a"))
	_spacer(_money_row, 4)
	_tex_rect(ART + "icon_potion_mp.png", _money_row).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_mp_potions = _make_label(_money_row, 8, Color("9ab8ff"))
	_status_label = _make_label(col, 8, Color("7aff6a"))
	_state_label = _make_label(col, 8, Color(1, 1, 1, 0.5))
	_state_label.visible = show_debug_state
	_skill_bar = SkillBar.new()
	col.add_child(_skill_bar)

	# Floor title + objective plates (top right)
	var right := VBoxContainer.new()
	right.add_theme_constant_override(&"separation", 3)
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -6
	right.offset_left = -6
	right.offset_top = 4
	right.alignment = BoxContainer.ALIGNMENT_BEGIN
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right)
	_floor_plate = _plate(right)
	_floor_label = _make_label(_floor_plate, 11, GOLD)
	_floor_label.add_theme_font_override(&"font", MenuTheme.FONT)
	_floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_plate = _plate(right)
	var obj_row := _hbox(_objective_plate, 4)
	_tex_rect(ART + "icon_diamond.png", obj_row).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_objective_label = _make_label(obj_row, 8, Color("f2e6cf"))
	_floor_plate.size_flags_horizontal = Control.SIZE_SHRINK_END
	_objective_plate.size_flags_horizontal = Control.SIZE_SHRINK_END

	# Boss bar (top centre)
	_boss_box = VBoxContainer.new()
	_boss_box.add_theme_constant_override(&"separation", 0)
	_boss_box.position = Vector2(200, 64)
	_boss_box.size = Vector2(240, 24)
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	root.add_child(_boss_box)
	_boss_name = _make_label(_boss_box, 10, Color("ffb08a"))
	_boss_name.add_theme_font_override(&"font", MenuTheme.FONT)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_bar = HudBar.new().setup("boss", Vector2(240, 12))
	_boss_box.add_child(_boss_bar)

	# Interact prompt
	_prompt = _make_label(root, 10, GOLD)
	_prompt.position = Vector2(0, 228)
	_prompt.size = Vector2(640, 16)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.visible = false

	if show_controls_hint:
		_build_controls(root)


func _build_controls(root: Control) -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override(&"panel", _slice(ART + "bar_long.png", 10, 6, 10, 6, 12, 2))
	bar.position = Vector2(4, 342)
	bar.custom_minimum_size = Vector2(632, 16)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)
	var row := _hbox(bar, 7)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var cap := _slice(ART + "keycap.png", 3, 3, 3, 3, 3, 0)
	for entry in CONTROLS:
		var item := _hbox(row, 2)
		var key := PanelContainer.new()
		key.add_theme_stylebox_override(&"panel", cap)
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(key)
		var k := _make_label(key, 7, GOLD)
		k.text = entry[0]
		var l := _make_label(item, 7, Color("e8dcc6"))
		l.text = entry[1]


func _icon_bar(parent: Control, icon_file: String, kind: String) -> HudBar:
	var row := _hbox(parent, 2)
	_tex_rect(ART + icon_file, row).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bar := HudBar.new().setup(kind, Vector2(118, 12))
	row.add_child(bar)
	return bar


func _plate(parent: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", _slice("res://ui/main_menu/art/button.png", 21, 12, 21, 12, 16, 2, 7))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


func _slice(path: String, ml: int, mt: int, mr: int, mb: int, content_h: int, content_v: int, expand: int = 0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.texture_margin_left = ml
	sb.texture_margin_top = mt
	sb.texture_margin_right = mr
	sb.texture_margin_bottom = mb
	sb.content_margin_left = content_h
	sb.content_margin_right = content_h
	sb.content_margin_top = content_v
	sb.content_margin_bottom = content_v
	sb.set_expand_margin_all(expand)
	return sb


func _tex_rect(path: String, parent: Node) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(path)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _hbox(parent: Node, sep: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	return h


func _spacer(parent: Node, w: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.x = w
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)


func _make_label(parent: Node, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0.04, 0.02, 0.08))
	label.add_theme_constant_override(&"outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
