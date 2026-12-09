class_name WaveObjective
extends FloorObjective
## Spawns WaveData one after another; done when the last wave is cleared.
## Enemies drop in at the left / right spawn points, get the run's
## difficulty, and go into the floor's "Enemies" node.

signal wave_started(index: int)
## Before a wave (during its delay): which sides it comes from (SpawnSide values).
signal wave_incoming(index: int, sides: Array)

@export var waves: Array[WaveData] = []
@export var spawn_left: Vector2 = Vector2(300, 200)
@export var spawn_right: Vector2 = Vector2(1400, 200)
## Flyers' gate (SpawnSide.TOP).
@export var spawn_top: Vector2 = Vector2(850, 40)
## Horizontal gap between enemies spawned on the same side.
@export var spacing: float = 28.0

var current_wave: int = -1
var _active_waves: Array[WaveData] = []
var _alive: Array[Enemy] = []
var _delay_timer: Timer


func _ready() -> void:
	# A child Timer (not an awaited SceneTreeTimer) so nothing outlives the floor.
	_delay_timer = Timer.new()
	_delay_timer.one_shot = true
	_delay_timer.timeout.connect(_spawn_current)
	add_child(_delay_timer)


func _on_activate() -> void:
	var d := GameState.difficulty
	for w in waves:
		if d == null or (d.order >= w.min_difficulty and d.order <= w.max_difficulty):
			_active_waves.append(w)
	_next_wave()


func get_wave_count() -> int:
	return _active_waves.size()


func get_alive_count() -> int:
	return _alive.size()


func get_alive() -> Array[Enemy]:
	return _alive.duplicate()


func _next_wave() -> void:
	current_wave += 1
	if current_wave >= _active_waves.size():
		complete()
		return
	var w := _active_waves[current_wave]
	progress_changed.emit(self)
	var sides := []
	for e in w.entries:
		if e.count_for(GameState.difficulty) > 0:
			for s in ([WaveEntry.SpawnSide.LEFT, WaveEntry.SpawnSide.RIGHT] if e.side == WaveEntry.SpawnSide.BOTH else [e.side]):
				if not s in sides:
					sides.append(s)
	wave_incoming.emit(current_wave, sides)
	if w.delay > 0.0:
		_delay_timer.start(w.delay)
	else:
		_spawn_current()


func _spawn_current() -> void:
	_spawn_wave(_active_waves[current_wave])
	wave_started.emit(current_wave)
	progress_changed.emit(self)
	if _alive.is_empty():
		_next_wave()


func _spawn_wave(w: WaveData) -> void:
	var d := GameState.difficulty
	var parent: Node = floor_node.get_node_or_null("Enemies")
	if parent == null:
		parent = floor_node
	var per_side := {WaveEntry.SpawnSide.LEFT: 0, WaveEntry.SpawnSide.RIGHT: 0, WaveEntry.SpawnSide.TOP: 0}
	for e in w.entries:
		if e.scene == null:
			continue
		for i in e.count_for(d):
			var side := e.side
			if side == WaveEntry.SpawnSide.BOTH:
				side = WaveEntry.SpawnSide.LEFT if i % 2 == 0 else WaveEntry.SpawnSide.RIGHT
			var n: int = per_side[side]
			per_side[side] = n + 1
			var base := spawn_left if side == WaveEntry.SpawnSide.LEFT else spawn_right
			var dir := 1.0 if side == WaveEntry.SpawnSide.LEFT else -1.0
			if side == WaveEntry.SpawnSide.TOP:
				base = spawn_top + Vector2(-spacing * 1.5 * (n % 2) * 2.0 + spacing * 1.5, -10.0 * n)
				dir = -1.0 if n % 2 else 1.0
				n = 0
			var enemy := e.scene.instantiate() as Enemy
			enemy.position = base + Vector2(dir * spacing * n, 0)
			enemy.add_to_group(&"floor_target")
			enemy.always_aggro = true
			parent.add_child(enemy)
			enemy.set_facing(int(dir))
			if d:
				enemy.apply_difficulty(d)
			_alive.append(enemy)
			enemy.health.died.connect(_on_enemy_died.bind(enemy), CONNECT_ONE_SHOT)


func _on_enemy_died(enemy: Enemy) -> void:
	_alive.erase(enemy)
	progress_changed.emit(self)
	if _alive.is_empty() and not is_complete:
		_next_wave()


func get_text() -> String:
	if is_complete:
		return tr("OBJ_WAVES_DONE")
	var total := maxi(_active_waves.size(), 1)
	return tr("OBJ_WAVE") % [clampi(current_wave + 1, 1, total), total, _alive.size()]
