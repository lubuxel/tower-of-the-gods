class_name SettingsControls
## Volume sliders + screen shake toggle, shared by the main menu settings
## and the pause menu. Changes are saved immediately.

const VOLUMES := [[&"master", "SET_MASTER", "icon_volume.png"], [&"music", "SET_MUSIC", "icon_music.png"], [&"sfx", "SET_SFX", "icon_sfx.png"]]


## Adds the rows to `parent`; returns the first slider (for focus).
static func build(parent: Node) -> Control:
	var first: Control
	for entry in VOLUMES:
		var row := UIKit.hbox(parent, 6)
		var ic := MenuTheme.icon_rect(MenuTheme.tex(MenuTheme.UI_ART + entry[2]))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		var l := MenuTheme.label(entry[1], 10, MenuTheme.TEXT, row)
		l.add_theme_font_override(&"font", MenuTheme.FONT)
		l.custom_minimum_size.x = 82
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.custom_minimum_size = Vector2(130, 16)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		MenuTheme.style_slider(s)
		s.value = _volume(entry[0])
		var pct := MenuTheme.label(UIKit.format_percent(s.value), 9, MenuTheme.TEXT, row)
		row.add_child(s)
		row.move_child(pct, 2)
		pct.custom_minimum_size.x = 34
		var kind: StringName = entry[0]
		s.value_changed.connect(func(v: float) -> void:
			Settings.set_volume(kind, v)
			pct.text = UIKit.format_percent(v)
			if kind != &"music":
				AudioManager.play_sfx(&"ui_click", 0.0, 0.0))
		if first == null:
			first = s
	var shake := CheckBox.new()
	shake.text = "SET_SHAKE"
	shake.add_theme_font_size_override(&"font_size", 10)
	MenuTheme.style_check(shake)
	shake.button_pressed = Settings.screen_shake
	shake.toggled.connect(func(on: bool) -> void:
		Settings.screen_shake = on
		Settings.save_settings())
	parent.add_child(shake)
	return first


static func _volume(kind: StringName) -> float:
	match kind:
		&"music": return Settings.music_volume
		&"sfx": return Settings.sfx_volume
	return Settings.master_volume
