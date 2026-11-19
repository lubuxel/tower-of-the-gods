extends Control
## Shown when the character reaches a floor that isn't built yet.

const MAIN_MENU := "res://ui/main_menu/main_menu.tscn"


func _ready() -> void:
	AudioManager.play_music(&"menu")
	var col := UIKit.screen(self, 360)
	var c := GameState.character
	var t := UIKit.label("TOWER_END_TITLE", 16, UIKit.ACCENT, col)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var body := UIKit.label(tr("TOWER_END_BODY") % (c.current_floor - 1 if c else 0), 10, UIKit.TEXT, col)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if c:
		var info := UIKit.label(tr("TOWER_END_STATS") % [c.buffs.size(), c.skill_ids.size(), c.deaths, roundi(c.play_time / 60.0)], 9, UIKit.TEXT_DIM, col)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := UIKit.button("MENU_BACK", func() -> void: get_tree().change_scene_to_file(MAIN_MENU), col, 140)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UIKit.focus_later(b)
