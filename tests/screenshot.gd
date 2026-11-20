extends Node
## Dev tool: opens a scene, waits, saves a PNG, quits.
## flatpak run org.godotengine.Godot --path . res://tests/screenshot.tscn -- <scene> <out.png> [frames] [locale] [player_x] [step]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0] if args.size() > 0 else "res://floors/test_room/test_room.tscn"
	var out: String = args[1] if args.size() > 1 else "user://screenshot.png"
	var frames: int = int(args[2]) if args.size() > 2 else 60
	if args.size() > 3 and args[3] != "-":
		TranslationServer.set_locale(args[3])
	var demo: String = args[5] if args.size() > 5 else ""
	if scene_path.contains("floor"):
		_demo_character()
		var m := RegEx.create_from_string("floor_(\\d+)").search(scene_path)
		if m:
			GameState.character.current_floor = int(m.get_string(1))
	var scene: Node = load(scene_path).instantiate()
	add_child(scene)
	await get_tree().process_frame
	if args.size() > 4 and args[4] != "-":
		var player := get_tree().get_first_node_in_group(&"player") as Node2D
		if player:
			player.global_position.x = float(args[4])
	if scene is BaseFloor and demo != "":
		_demo_floor(scene, demo)
	elif demo == "admin_menu" and scene.has_method("_toggle_admin"):
		scene.call("_toggle_admin")
	elif demo == "settings" and scene.has_method("_show_settings"):
		scene.call("_show_settings", true)
	elif args.size() > 5 and scene.has_method("_show_step"):
		# Character creation preview: fake a rolled character and jump to a step.
		var c: CharacterData = scene.get("_char")
		c.roll_tier = 1
		c.base_attributes = {&"str": 7, &"agi": 5, &"int": 3, &"luck": 4}
		scene.call("_show_step", int(args[5]))
		if int(args[5]) == 3:
			scene.call("_select_weapon", DataRegistry.weapon(&"longsword"))
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()


func _demo_character() -> void:
	GameState.scene_changes_enabled = false
	var c := CharacterData.new()
	c.slot = 2
	c.name = "Demo"
	c.roll_tier = 3
	c.base_attributes = {&"str": 6, &"agi": 3, &"int": 1, &"luck": 2}
	c.weapon_ids = [&"longsword"]
	c.unspent_points = 3
	c.gold = 120
	c.level = 4
	c.exp = 87
	c.add_buff(DataRegistry.buff(&"earth_quake_gift"))
	c.add_buff(DataRegistry.buff(&"war_judgment_gift"))
	c.add_buff(DataRegistry.buff(&"blood_pact"))
	GameState.character = c
	SaveManager.save_dir = "user://screenshot_saves/"


func _demo_floor(f: BaseFloor, demo: String) -> void:
	match demo:
		"inventory", "shop", "chest", "skills", "camp_skills":
			var c := GameState.character
			var rng := RandomNumberGenerator.new()
			rng.seed = 11
			c.ensure_equipment()
			c.base_attributes[&"str"] = 12
			for id in [&"leather_cap", &"ranger_vest", &"worn_boots", &"copper_ring"]:
				var it := Loot.make(DataRegistry.item(id), rng.randi_range(1, 3), 3, rng)
				c.add_item(it)
				c.equip(it)
			for i in 6:
				c.add_item(Loot.roll_item(c, 3, rng))
			c.add_consumable(&"hp_potion", 3)
			c.add_consumable(&"mana_potion", 1)
			c.add_buff(DataRegistry.buff(&"war_hero_gift"))
			f.player.setup_from_character(c)
			c.current_floor = 3
			if demo == "skills":
				c.base_attributes[&"str"] = 12
				c.add_skill(DataRegistry.training_track(&"str").skill_pool[0])
				f.player.setup_from_character(c)
				var cp = f.get_node("CharacterPanel")
				cp.toggle()
				cp._set_page(1)
			elif demo == "camp_skills":
				f.open_campfire()
				await get_tree().process_frame
				f.ui._campfire_page(f.player, "skills")
			elif demo == "inventory":
				f.get_node("CharacterPanel").toggle()
				await get_tree().process_frame
				f.get_node("CharacterPanel")._equip(f.player, c, c.inventory[1])
			elif demo == "shop":
				f.open_campfire()
				await get_tree().process_frame
				f.ui._campfire_page(f.player, "shop")
			else:
				var chest: Chest = f.get_node("Chest0")
				f.player.global_position = chest.global_position + Vector2(-20, -2)
				await get_tree().create_timer(0.3).timeout
				chest.interact(f.player)
		"pause":
			f.ui.open_pause_menu()
		"admin":
			GameState.character = Admin.make_test_character(f.get_floor_number())
			f.player.setup_from_character(GameState.character)
			Admin.toggle_panel()
		"campfire":
			f.open_campfire()
		"stats":
			f.open_campfire()
			await get_tree().process_frame
			f.ui._campfire_page(f.player, "stats")
		"stats_plan":
			f.open_campfire()
			await get_tree().process_frame
			f.ui._campfire_page(f.player, "stats")
			await get_tree().process_frame
			var plus: Array = f.ui.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "+")
			plus[0].pressed.emit()
			plus[0].pressed.emit()
			plus[1].pressed.emit()
		"skills":
			f.open_campfire()
			await get_tree().process_frame
			f.ui._campfire_page(f.player, "skills")
		"results":
			f.ui.show_results({"hp": 0.8, "time": 0.9, "skill": 0.6, "total": 0.77, "grade": "A", "seconds": 52.0, "damage": 20.0, "hits": 3, "parries": 1, "passed": true})
		"buffs":
			var rng := RandomNumberGenerator.new()
			rng.seed = 3
			f.ui.choose_buff(BuffOffer.roll(GameState.character, [], rng), GameState.character)
		"challenge":
			var x := f.player.global_position.x
			f.player.global_position.x = 232
			await get_tree().create_timer(0.3).timeout
			f.player.global_position.x = x if x > 300 else 500
		"goblins":
			# One of each goblin next to the player; the mage casts its heal.
			var root := f.get_node("Enemies")
			var kinds := ["warrior", "archer", "mage"]
			for i in kinds.size():
				var g: Enemy = load("res://entities/enemies/goblin/goblin_%s.tscn" % kinds[i]).instantiate()
				g.position = Vector2(f.player.global_position.x + 70 + i * 50, 318)
				root.add_child(g)
				g.set_facing(-1)
				if kinds[i] == "mage":
					g.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/goblin/gob_mend.tres")})
				elif kinds[i] == "archer":
					g.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/goblin/gob_shot.tres")})
		"lizard", "lizard_rage":
			# Boss fight: player in front of the king; rage = phase 2 + venom rain.
			f.player.global_position.x = 232
			await get_tree().create_timer(0.2).timeout
			var boss: Enemy = f.get_node("Enemies/Lizard0")
			boss.global_position.x = f.player.global_position.x + 260
			if demo == "lizard_rage":
				boss.health.take_damage(DamageInfo.create(boss.health.value * 0.6, null, DamageInfo.Type.TRUE))
				await get_tree().create_timer(1.6).timeout
				boss.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/lizard/venom_rain.tres")})
			else:
				boss.state_machine.transition_to(&"attack", {"attack": load("res://data/enemies/lizard/acid_spit.tres")})
		"training":
			f.ui.choose_training(DataRegistry.attribute(&"str"), GameState.character.get_training_choices(&"str"))
