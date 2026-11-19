extends Node
## Global signal hub. Systems emit and listen here instead of referencing each other.
## Add new signals freely; never put game logic in this file.

@warning_ignore_start("unused_signal")

# --- Settings / app ---
signal locale_changed(locale: String)

# --- Player ---
signal player_spawned(player: Node)
signal player_damaged(info: DamageInfo)
signal player_died
signal player_parried(info: DamageInfo)
signal stat_changed(stat: StringName, value: float)

# --- Combat ---
signal entity_killed(entity: Node, killer: Node)

# --- Floors ---
signal floor_started(floor_number: int)
signal floor_completed(floor_number: int, rating: float)
signal floor_failed(floor_number: int)

# --- Rewards ---
signal buff_offered(buffs: Array)
signal buff_chosen(buff: Resource)
signal stat_point_gained(amount: int)
## The character reached a new level (after EXP from a kill / floor clear).
signal level_up(level: int)
signal item_looted(item: Resource)

@warning_ignore_restore("unused_signal")
