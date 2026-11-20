extends CanvasLayer
## Admin / test tools. Off for players; on when any of these holds:
##   - running from the editor or a debug export (OS.is_debug_build())
##   - the game is started with `--admin` (e.g. TowerOfTheGods.exe --admin)
##   - a file named admin.txt sits next to the .exe (or in user://)
## Main menu: "Admin" button -> ready-made test character on any floor.
## In game: F1 opens the cheat panel (god mode, gold, levels, skills, items,
## kill enemies, finish / skip floors...).

const ADMIN_SLOT := SaveManager.ADMIN_SLOT
const ADMIN_SAVE_DIR := "user://admin_saves/"
const PANEL_KEY := KEY_F1

var enabled := false
## Difficulty for the next test character (chosen on the main menu).
var difficulty_id: StringName = &"normal"
## True while playing the admin test character (saves go to ADMIN_SAVE_DIR).
var in_admin_run := false
var _real_save_dir := ""
var god_mode := false
var no_cooldown := false
var one_hit := false

var _panel: PanelContainer
var _status: Label
var _toggles: Dictionary = {}


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = OS.is_debug_build() or "--admin" in OS.get_cmdline_args() or "--admin" in OS.get_cmdline_user_args() \
		or FileAccess.file_exists(OS.get_executable_path().get_base_dir().path_join("admin.txt")) \
		or FileAccess.file_exists("user://admin.txt")


func _process(_delta: float) -> void:
	if not enabled:
		return
	var p := _player()
	if p == null:
		return
	if god_mode:
		p.health.invulnerable = true
		p.health.refill()
		p.mana.refill()
		p.stamina.refill()
	if no_cooldown:
		for i in p.skills._cooldowns.size():
			p.skills._cooldowns[i] = 0.0
	if one_hit:  # any enemy that took damage dies
		for e in get_tree().get_nodes_in_group(&"enemy"):
			var h: HealthComponent = e.get_node_or_null("HealthComponent")
			if h and not h.is_dead and h.value < h.max_value:
				_kill(h)


func _input(event: InputEvent) -> void:
	if not enabled or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == PANEL_KEY:
		get_viewport().set_input_as_handled()
		toggle_panel()


# --- Test character --------------------------------------------------------------

## A strong, fully stocked character for testing: level 20, lots of gold and
## points, every weapon / item / skill, potions. Saved apart from the 3 slots.
func make_test_character(floor_number: int = 1) -> CharacterData:
	var c := CharacterData.new()
	c.slot = ADMIN_SLOT
	c.name = "Admin"
	c.difficulty_id = difficulty_id
	c.primary = &"str"
	c.roll_tier = 3
	c.base_attributes = {&"str": 15, &"agi": 15, &"int": 15, &"luck": 10}
	c.weapon_ids = [&"longsword", &"bow"]
	c.starting_weapon_ids = c.weapon_ids.duplicate()
	c.level = 20
	c.gold = 99999
	c.unspent_points = 30
	c.current_floor = floor_number
	c.highest_floor = maxi(floor_number, DataRegistry.floors().size())
	c.created_at = Time.get_unix_time_from_system()
	c.ensure_equipment()
	give_all_items(c)
	c.add_consumable(&"hp_potion", 99)
	c.add_consumable(&"mana_potion", 99)
	unlock_all_skills(c)
	return c


## `scene` = open this scene instead of the floor (e.g. the training room).
func start_test_run(floor_number: int, scene: String = "") -> void:
	if not in_admin_run:
		_real_save_dir = SaveManager.save_dir
	in_admin_run = true
	god_mode = true  # admin starts immortal (F1 to turn it off)
	SaveManager.save_dir = ADMIN_SAVE_DIR  # keep the real slots untouched
	var c := make_test_character(floor_number)
	if scene == "":
		GameState.start_run(c)
		return
	GameState.character = c
	GameState.save()
	InputManager.disable_text_input()
	get_tree().change_scene_to_file(scene)


## Every weapon, hero weapon and equipment piece (Epic, level = character's),
## as many as fit in the bag.
func give_all_items(c: CharacterData) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var templates: Array = []
	templates.append_array(DataRegistry.hero_weapons())
	templates.append_array(DataRegistry.weapons())
	templates.append_array(DataRegistry.equipment_templates())
	for t in templates:
		if c.is_bag_full():
			break
		var it: ItemInstance
		if t is WeaponData and (t as WeaponData).is_hero:
			it = ItemInstance.create(t, (t as WeaponData).hero_rarity, c.level)
		else:
			it = Loot.make(t, 3, mini(c.level, 10), rng)
		c.add_item(it)


func unlock_all_skills(c: CharacterData) -> void:
	for s: SkillData in DataRegistry.skills():
		c.add_skill(s)


## Back on the main menu: real saves again.
func leave_admin_run() -> void:
	if in_admin_run:
		SaveManager.save_dir = _real_save_dir
		in_admin_run = false
		god_mode = false
		no_cooldown = false
		one_hit = false
	if _panel and is_instance_valid(_panel):
		toggle_panel()


# --- In-game panel ----------------------------------------------------------------

func toggle_panel() -> void:
	if _panel and is_instance_valid(_panel):
		_panel.queue_free()
		_panel = null
		return
	_build_panel()


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _floor() -> BaseFloor:
	return get_tree().current_scene as BaseFloor


func _build_panel() -> void:
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.04, 0.1, 0.94)
	sb.border_color = Color("ff5a5a")
	sb.set_border_width_all(1)
	sb.set_content_margin_all(6)
	_panel.add_theme_stylebox_override(&"panel", sb)
	_panel.position = Vector2(440, 40)
	_panel.custom_minimum_size.x = 192
	add_child(_panel)
	var v := UIKit.vbox(_panel, 2)
	var t := UIKit.label("ADMIN_TITLE", 10, Color("ff7a7a"), v)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toggle(v, "god_mode", "ADMIN_GOD")
	_toggle(v, "no_cooldown", "ADMIN_NO_CD")
	_toggle(v, "one_hit", "ADMIN_ONE_HIT")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 2)
	grid.add_theme_constant_override(&"v_separation", 2)
	v.add_child(grid)
	for e in [
		["ADMIN_HEAL", _heal],
		["ADMIN_GOLD", _add_gold],
		["ADMIN_LEVEL", _add_level],
		["ADMIN_POINTS", _add_points],
		["ADMIN_SKILLS", _skills],
		["ADMIN_ITEMS", _items],
		["ADMIN_KILL", _kill_enemies],
		["ADMIN_FINISH", _finish_floor],
		["ADMIN_PREV", _goto_floor.bind(-1)],
		["ADMIN_NEXT", _goto_floor.bind(1)],
		["ADMIN_CAMPFIRE", _campfire],
		["ADMIN_RESTART", _restart],
	]:
		var b := UIKit.button(e[0], e[1], grid, 92)
		b.add_theme_font_size_override(&"font_size", 8)
		b.focus_mode = Control.FOCUS_NONE
	_status = UIKit.label("", 8, Color("7ad86a"), v)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIKit.label("ADMIN_HINT", 7, UIKit.TEXT_DIM, v).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _toggle(parent: Node, prop: String, key: String) -> void:
	var cb := CheckBox.new()
	cb.text = key
	cb.button_pressed = get(prop)
	cb.focus_mode = Control.FOCUS_NONE
	cb.add_theme_font_size_override(&"font_size", 8)
	MenuTheme.style_check(cb)
	cb.toggled.connect(func(on: bool) -> void:
		set(prop, on)
		if prop == "god_mode" and not on and _player():
			_player().health.invulnerable = false
		_say(tr(key) + (": ON" if on else ": OFF")))
	parent.add_child(cb)
	_toggles[prop] = cb


func _say(text: String) -> void:
	if _status:
		_status.text = text


func _char_or_say() -> CharacterData:
	if GameState.character == null:
		_say(tr("ADMIN_NO_CHAR"))
	return GameState.character


func _refresh_player() -> void:
	var p := _player()
	if p and GameState.character:
		p.setup_from_character(GameState.character)
	GameState.save()


func _heal() -> void:
	var p := _player()
	if p:
		p.health.revive(1.0)
		p.mana.refill()
		p.stamina.refill()
	_say(tr("ADMIN_HEAL"))


func _add_gold() -> void:
	var c := _char_or_say()
	if c:
		c.gold += 1000
		_refresh_player()
		_say("Gold: %d" % c.gold)


func _add_level() -> void:
	var c := _char_or_say()
	if c:
		c.add_exp(CharacterData.exp_to_next(c.level) - c.exp, false)
		_refresh_player()
		EventBus.level_up.emit(c.level)
		_say("Lv %d" % c.level)


func _add_points() -> void:
	var c := _char_or_say()
	if c:
		c.unspent_points += 10
		_refresh_player()
		_say(tr("CAMPFIRE_POINTS") % c.unspent_points)


func _skills() -> void:
	var c := _char_or_say()
	if c:
		unlock_all_skills(c)
		_refresh_player()
		_say(tr("SK_ALL") % c.skill_ids.size())


func _items() -> void:
	var c := _char_or_say()
	if c:
		give_all_items(c)
		c.add_consumable(&"hp_potion", 10)
		c.add_consumable(&"mana_potion", 10)
		_refresh_player()
		_say(tr("INV_BAG_TITLE") % [c.inventory.size(), CharacterData.BAG_SIZE])


func _kill_enemies() -> void:
	var n := 0
	for e in get_tree().get_nodes_in_group(&"enemy"):
		var h: HealthComponent = e.get_node_or_null("HealthComponent")
		if h and not h.is_dead:
			_kill(h)
			n += 1
	_say(tr("ADMIN_KILLED") % n)


func _kill(h: HealthComponent) -> void:
	var info := DamageInfo.new()
	info.amount = h.value + 99999.0
	info.type = DamageInfo.Type.TRUE
	h.take_damage(info)


## Starts the challenge if needed, then ends the floor with a full rating.
func _finish_floor() -> void:
	var f := _floor()
	if f == null:
		_say(tr("ADMIN_NOT_FLOOR"))
		return
	if f.phase == BaseFloor.Phase.CAMPFIRE:
		f.start_challenge()
	if f.phase == BaseFloor.Phase.CHALLENGE:
		toggle_panel()
		f._finish()


func _goto_floor(step: int) -> void:
	var c := _char_or_say()
	if c == null:
		return
	var n := clampi(c.current_floor + step, 1, DataRegistry.floors().size())
	c.current_floor = n
	c.highest_floor = maxi(c.highest_floor, n)
	GameState.save()
	toggle_panel()
	GameState.enter_current_floor()


func _campfire() -> void:
	var f := _floor()
	if f and f.phase == BaseFloor.Phase.CAMPFIRE:
		toggle_panel()
		f.open_campfire()
	else:
		_say(tr("ADMIN_NOT_CAMPFIRE"))


func _restart() -> void:
	toggle_panel()
	get_tree().paused = false
	get_tree().reload_current_scene()
