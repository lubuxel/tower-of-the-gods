extends Node
## Sound effects and music. Sounds are files named by id:
##   audio/sfx/<id>.wav, audio/music/<id>.wav (made by tools/gen_audio.py).
## AudioManager.play_sfx(&"jump")    AudioManager.play_music(&"battle")
## Most sounds are triggered from EventBus signals here, so gameplay code
## stays free of audio calls; a few states call play_sfx directly.

const SFX_DIR := "res://audio/sfx/"
const MUSIC_DIR := "res://audio/music/"
const VOICES := 12
## Same sound again within this many seconds is skipped (no stacking).
const MIN_REPEAT := 0.04
const FADE_TIME := 0.8

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _cache: Dictionary = {}
var _last_played: Dictionary = {}
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_id: StringName = &""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_players.append(p)
	_music_a = _make_music_player()
	_music_b = _make_music_player()
	apply_volumes()
	_connect_events()


func _make_music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = &"Music"
	p.finished.connect(func() -> void:
		if p.stream and p.volume_db > -40.0:
			p.play())  # loop
	add_child(p)
	return p


## Applies Settings volumes (0..1) to the buses.
func apply_volumes() -> void:
	_set_bus(&"Master", Settings.master_volume)
	_set_bus(&"Music", Settings.music_volume)
	_set_bus(&"SFX", Settings.sfx_volume)


func _set_bus(bus: StringName, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.001)


func _load(dir: String, id: StringName) -> AudioStream:
	var key := dir + String(id)
	if not _cache.has(key):
		var path := dir + String(id) + ".wav"
		_cache[key] = load(path) if ResourceLoader.exists(path) else null
	return _cache[key]


func play_sfx(id: StringName, volume_db: float = 0.0, pitch_jitter: float = 0.06) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_played.get(id, -1.0)) < MIN_REPEAT:
		return
	var stream := _load(SFX_DIR, id)
	if stream == null:
		return
	_last_played[id] = now
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


## Cross-fades to a looping track ("" stops the music).
func play_music(id: StringName) -> void:
	if id == _music_id:
		return
	_music_id = id
	var old := _music_a
	_music_a = _music_b
	_music_b = old
	if old.playing:
		var t := create_tween()
		t.tween_property(old, "volume_db", -60.0, FADE_TIME)
		t.tween_callback(old.stop)
	if id == &"":
		return
	var stream := _load(MUSIC_DIR, id)
	if stream == null:
		return
	_music_a.stream = stream
	_music_a.volume_db = -40.0
	_music_a.play()
	create_tween().tween_property(_music_a, "volume_db", 0.0, FADE_TIME)


func current_music() -> StringName:
	return _music_id


func _connect_events() -> void:
	EventBus.player_damaged.connect(func(_i: DamageInfo) -> void: play_sfx(&"hurt"))
	EventBus.player_parried.connect(func(_i: DamageInfo) -> void: play_sfx(&"parry", 2.0, 0.03))
	EventBus.player_died.connect(func() -> void:
		play_music(&"")
		play_sfx(&"player_die"))
	EventBus.floor_started.connect(func(_n: int) -> void:
		play_music(&"boss" if not get_tree().get_nodes_in_group(&"boss").is_empty() else &"battle"))
	EventBus.floor_completed.connect(func(_n: int, _r: float) -> void:
		play_music(&"campfire")
		play_sfx(&"floor_clear"))
	EventBus.buff_chosen.connect(func(_b: Resource) -> void: play_sfx(&"buff"))
	EventBus.item_looted.connect(func(_i: Resource) -> void: play_sfx(&"chest"))
	EventBus.entity_killed.connect(func(_e: Node, _k: Node) -> void: play_sfx(&"enemy_die"))
