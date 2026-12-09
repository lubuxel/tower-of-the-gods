class_name WaveEntry
extends Resource
## One group of enemies inside a wave, e.g. "2 goblin archers from the left".

enum SpawnSide { LEFT, RIGHT, BOTH, TOP }

@export var scene: PackedScene
## Count on Normal; multiplied by DifficultyData.spawn_count_mult.
@export var count: int = 1
@export var side: SpawnSide = SpawnSide.RIGHT
## Only spawned on this difficulty or harder (0 Easy .. 3 Hell).
@export_range(0, 3) var min_difficulty: int = 0
## Not spawned above this difficulty.
@export_range(0, 3) var max_difficulty: int = 3
## Fixed count (ignores spawn_count_mult): bosses, minibosses.
@export var exact: bool = false


func count_for(d: DifficultyData) -> int:
	if d == null:
		return count
	if d.order < min_difficulty or d.order > max_difficulty:
		return 0
	if exact:
		return count
	return maxi(1, roundi(count * d.spawn_count_mult))
