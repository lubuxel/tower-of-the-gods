extends Node
## Player preferences (language, volume...). Persisted to user://settings.cfg.

const SETTINGS_PATH := "user://settings.cfg"
const SUPPORTED_LOCALES: Array[String] = ["vi", "en"]
const DEFAULT_LOCALE := "vi"

var locale: String = DEFAULT_LOCALE
var master_volume: float = 1.0
var music_volume: float = 0.6
var sfx_volume: float = 0.8
## Camera shake on big hits (some players get motion sick).
var screen_shake: bool = true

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


## Sets a volume (0..1): &"master", &"music" or &"sfx". Saved right away.
func set_volume(kind: StringName, v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	match kind:
		&"master": master_volume = v
		&"music": music_volume = v
		&"sfx": sfx_volume = v
	save_settings()
	var am := get_node_or_null(^"/root/AudioManager")
	if am:
		am.apply_volumes()


func load_settings() -> void:
	if _config.load(SETTINGS_PATH) != OK:
		return
	locale = _config.get_value("general", "locale", DEFAULT_LOCALE)
	if locale not in SUPPORTED_LOCALES:
		locale = DEFAULT_LOCALE
	master_volume = _config.get_value("audio", "master_volume", 1.0)
	music_volume = _config.get_value("audio", "music_volume", 0.6)
	sfx_volume = _config.get_value("audio", "sfx_volume", 0.8)
	screen_shake = _config.get_value("video", "screen_shake", true)


func save_settings() -> void:
	_config.set_value("general", "locale", locale)
	_config.set_value("audio", "master_volume", master_volume)
	_config.set_value("audio", "music_volume", music_volume)
	_config.set_value("audio", "sfx_volume", sfx_volume)
	_config.set_value("video", "screen_shake", screen_shake)
	_config.save(SETTINGS_PATH)


func _apply_locale() -> void:
	TranslationServer.set_locale(locale)
