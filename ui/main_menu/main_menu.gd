extends Control
## Main menu. New Game / Continue are wired up in phase 3 (character creation).

const TRAINING_ROOM := "res://floors/test_room/test_room.tscn"


func _ready() -> void:
	%Version.text = "v" + str(ProjectSettings.get_setting("application/config/version"))
	%NewGameButton.pressed.connect(_on_new_game)
	%TrainingButton.pressed.connect(func() -> void: get_tree().change_scene_to_file(TRAINING_ROOM))
	%SettingsButton.pressed.connect(_show_settings.bind(true))
	%BackButton.pressed.connect(_show_settings.bind(false))
	%QuitButton.pressed.connect(get_tree().quit)
	_setup_language_option()
	%NewGameButton.grab_focus()


func _setup_language_option() -> void:
	var option: OptionButton = %LanguageOption
	option.clear()
	for locale in Settings.SUPPORTED_LOCALES:
		option.add_item("LANG_" + locale.to_upper())
		option.set_item_metadata(option.item_count - 1, locale)
	option.select(Settings.SUPPORTED_LOCALES.find(Settings.locale))
	option.item_selected.connect(func(index: int) -> void:
		Settings.set_locale(option.get_item_metadata(index)))


func _show_settings(show: bool) -> void:
	%MainButtons.visible = not show
	%SettingsPanel.visible = show
	%StatusLabel.text = ""
	if show:
		%LanguageOption.grab_focus()
	else:
		%SettingsButton.grab_focus()


func _on_new_game() -> void:
	%StatusLabel.text = tr("MENU_COMING_SOON")
