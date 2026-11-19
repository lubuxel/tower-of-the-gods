extends Node
## Player preferences (language, volume...). Persisted to user://settings.cfg.

const SETTINGS_PATH := "user://settings.cfg"
const SUPPORTED_LOCALES: Array[String] = ["vi", "en"]
const DEFAULT_LOCALE := "vi"

var locale: String = DEFAULT_LOCALE
var master_volume: float = 1.0

var _config := ConfigFile.new()


func _ready() -> void:
	load_settings()
	_apply_locale()


func set_locale(new_locale: String) -> void:
	if new_locale not in SUPPORTED_LOCALES or new_locale == locale:
		return
	locale = new_locale
	_apply_locale()
	save_settings()
	EventBus.locale_changed.emit(locale)


func load_settings() -> void:
	if _config.load(SETTINGS_PATH) != OK:
		return
	locale = _config.get_value("general", "locale", DEFAULT_LOCALE)
	if locale not in SUPPORTED_LOCALES:
		locale = DEFAULT_LOCALE
	master_volume = _config.get_value("audio", "master_volume", 1.0)


func save_settings() -> void:
	_config.set_value("general", "locale", locale)
	_config.set_value("audio", "master_volume", master_volume)
	_config.save(SETTINGS_PATH)


func _apply_locale() -> void:
	TranslationServer.set_locale(locale)
