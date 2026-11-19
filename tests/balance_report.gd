extends Node
## Prints a balance table (no window needed):
##   godot --headless --path . res://tests/balance_report.tscn
## For each floor enemy x difficulty: hits / seconds the player needs to kill
## it, and how many of its hits the player survives. The player is a typical
## character for that floor (8-point roll, STR primary, longsword, +1 point
## per floor, Common gear from floor 3).

const ENEMIES := [
	["res://entities/enemies/ogre/ogre.tscn", 3],
	["res://entities/enemies/goblin/goblin_warrior.tscn", 4],
	["res://entities/enemies/goblin/goblin_archer.tscn", 4],
	["res://entities/enemies/goblin/goblin_mage.tscn", 4],
	["res://entities/enemies/lizard/lizard_king.tscn", 5],
]


func _ready() -> void:
	GameState.scene_changes_enabled = false
	var lines := PackedStringArray()
	lines.append("%-16s %-7s %8s %7s %7s %9s %9s" % ["enemy", "diff", "enemyHP", "hits", "sec", "dmg/hit", "survive"])
	for entry in ENEMIES:
		for d: DifficultyData in DataRegistry.difficulties():
			var row := await _measure(entry[0], entry[1], d)
			lines.append(row)
	print("\n".join(lines))
	get_tree().quit()


func _character(floor_n: int, diff: StringName) -> CharacterData:
	var c := CharacterData.new()
	c.name = "Bal"
	c.difficulty_id = diff
	c.primary = &"str"
	c.roll_tier = 4
	c.base_attributes = {&"str": 4, &"agi": 2, &"int": 2, &"luck": 1}
	c.allocated = {&"str": floor_n - 1, &"agi": 0, &"int": 0, &"luck": 0}
	c.weapon_ids = [&"longsword"]
	c.ensure_equipment()
	if floor_n >= 3:
		for id in [&"leather_cap", &"cloth_tunic", &"leather_pants"]:
			var it := ItemInstance.create(DataRegistry.item(id), 1, floor_n)
			c.add_item(it)
			c.equip(it)
	return c


func _measure(path: String, floor_n: int, d: DifficultyData) -> String:
	var c := _character(floor_n, d.id)
	GameState.character = c
	var world := Node2D.new()
	add_child(world)
	var p: Player = load("res://entities/player/player.tscn").instantiate()
	world.add_child(p)
	var e: Enemy = load(path).instantiate()
	e.position = Vector2(300, 0)
	world.add_child(e)
	await get_tree().process_frame
	e.apply_difficulty(d)
	var w := p.current_weapon()
	var combo := 0.0
	for m in w.combo_damage:
		combo += m
	combo /= w.combo_damage.size()
	var crit := p.stats.get_stat(Stat.CRIT_CHANCE)
	var hit := p.stats.get_stat(Stat.BASE_DAMAGE) * w.damage_mult * combo * CombatFormulas.str_agi_damage_mult(p.stats) \
		* p.stats.get_stat(Stat.DAMAGE_MULT, 1.0) * (1.0 + crit * (p.stats.get_stat(Stat.CRIT_DAMAGE) - 1.0))
	var after_armor := hit * (1.0 - e.health.armor / (e.health.armor + 100.0))
	var hits := ceili(e.health.max_value / after_armor)
	var swing := w.attack_duration / p.stats.get_stat(Stat.ATTACK_SPEED, 1.0)
	# ~45% of the fight is spent attacking (dodging, waiting for openings)
	var secs := hits * swing / 0.45
	var e_hit := e.stats.damage * e.damage_mult
	var taken := e_hit * (1.0 - p.health.armor / (p.health.armor + 100.0))
	var survive := p.health.max_value / taken
	var row := "%-16s %-7s %8d %7d %7.0f %9.1f %9.1f" % [String(e.stats.id), String(d.id), roundi(e.health.max_value), hits, secs, taken, survive]
	world.queue_free()
	await get_tree().process_frame
	GameState.character = null
	return row
