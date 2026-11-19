extends Control
## Main menu: play (slot screen), continue latest save, training room, settings.

const TRAINING_ROOM := "res://floors/test_room/test_room.tscn"
const SLOT_SCREEN := "res://ui/slot_select/slot_select.tscn"


func _ready() -> void:
	AudioManager.play_music(&"menu")
	%Version.text = "v" + str(ProjectSettings.get_setting("application/config/version"))
	%NewGameButton.pressed.connect(func() -> void: get_tree().change_scene_to_file(SLOT_SCREEN))
	var latest := SaveManager.latest_slot()
	%ContinueButton.disabled = latest < 0
	%ContinueButton.pressed.connect(GameState.continue_slot.bind(latest))
	%TrainingButton.pressed.connect(func() -> void:
		GameState.character = null  # free practice with default stats
		get_tree().change_scene_to_file(TRAINING_ROOM))
	%SettingsButton.pressed.connect(_show_settings.bind(true))
	%BackButton.pressed.connect(_show_settings.bind(false))
	%QuitButton.pressed.connect(get_tree().quit)
	_setup_language_option()
	var panel: VBoxContainer = %SettingsPanel
	var holder := UIKit.vbox(null, 4)
	panel.add_child(holder)
	panel.move_child(holder, %BackButton.get_index())
	SettingsControls.build(holder)
	(%NewGameButton if %ContinueButton.disabled else %ContinueButton).grab_focus()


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

