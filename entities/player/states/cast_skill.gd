extends PlayerState
## Short lock while a skill comes out. msg: { "duration": float, "keep_velocity": bool }

var _timer := 0.0
var _keep := false
## The skill being cast (for its animation).
var skill: SkillData


func enter(msg: Dictionary = {}) -> void:
	AudioManager.play_sfx(&"magic", -2.0)
	_timer = msg.get("duration", 0.25)
	_keep = msg.get("keep_velocity", false)
	skill = msg.get("skill")


func physics_update(delta: float) -> void:
	_timer -= delta
	if not _keep:
		player.apply_gravity(delta)
		player.brake(delta)
		player.move_and_slide()
	if _timer <= 0.0:
		to_free_state()
