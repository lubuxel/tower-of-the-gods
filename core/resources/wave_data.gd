class_name WaveData
extends Resource
## One wave of a WaveObjective: all entries spawn together.

@export var entries: Array[WaveEntry] = []
## Pause before this wave appears (after the previous one is cleared).
@export var delay: float = 1.5
## Whole wave only on this difficulty or harder (0 Easy .. 3 Hell).
@export_range(0, 3) var min_difficulty: int = 0
@export_range(0, 3) var max_difficulty: int = 3
