extends BuffEffect
## Chaos god: each floor, two of STR/AGI/INT trade places (decided by the
## floor number so it stays the same if you reload).

const ATTRS: Array[StringName] = [&"str", &"agi", &"int"]


func modify_attributes(points: Dictionary) -> void:
	var c := GameState.character
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([c.current_floor if c else 0, c.created_at if c else 0.0])
	var a := rng.randi_range(0, 2)
	var b := (a + rng.randi_range(1, 2)) % 3
	var tmp: int = points.get(ATTRS[a], 0)
	points[ATTRS[a]] = points.get(ATTRS[b], 0)
	points[ATTRS[b]] = tmp
