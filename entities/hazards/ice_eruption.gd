class_name IceEruption
extends Node2D
## Ice spike bursting out of the ground (Frost Shaman): a frosty circle warns
## for `warn_time` s, then a spike shoots up - hurts and chills whoever stands
## there (block works, parry doesn't), then crumbles.

var damage := 10.0
var source: Node
var warn_time := 0.75
var chill: StatusEffectData = preload("res://data/status_effects/chill.tres")
var _t := 0.0
var _hit := false


func snap_to_ground() -> void:
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), global_position + Vector2(0, 300), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit:
		global_position.y = hit.position.y


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= warn_time and not _hit:
		_hit = true
		AudioManager.play_sfx(&"slam", -10.0)
		var p := get_tree().get_first_node_in_group(&"player") as Player
		if p and absf(p.global_position.x - global_position.x) < 14.0 and p.global_position.y > global_position.y - 40.0 and p.global_position.y <= global_position.y + 4.0:
			var info := DamageInfo.create(damage, source if is_instance_valid(source) else self, DamageInfo.Type.PHYSICAL)
			info.can_be_parried = false
			info.knockback = Vector2(0, -180)
			info.status_effects = [chill]
			p.hurtbox.receive_hit(info)
	if _t >= warn_time + 0.6:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _t < warn_time:
		var k := _t / warn_time
		draw_rect(Rect2(-12, -2, 24, 3), Color(0.75, 0.92, 1.0, 0.3 + 0.5 * k))
		for i in 3:
			draw_rect(Rect2(-9 + i * 8, -3 - k * 3.0, 2, 2), Color(1, 1, 1, 0.8))
		return
	var up := clampf((_t - warn_time) / 0.08, 0.0, 1.0)
	var fade := clampf(1.0 - (_t - warn_time - 0.35) / 0.25, 0.0, 1.0)
	var h := 34.0 * up
	draw_colored_polygon(PackedVector2Array([Vector2(-7, 0), Vector2(7, 0), Vector2(0, -h)]), Color(0.8, 0.94, 1.0, fade))
	draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(-5, 0), Vector2(-9, -h * 0.55)]), Color(0.7, 0.88, 1.0, fade))
	draw_colored_polygon(PackedVector2Array([Vector2(5, 0), Vector2(12, 0), Vector2(9, -h * 0.5)]), Color(0.7, 0.88, 1.0, fade))
