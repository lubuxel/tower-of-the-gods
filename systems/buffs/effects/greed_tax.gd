extends BuffEffect
## Greed god: every hit taken drops 5% of your gold (per level).


func _on_attach() -> void:
	player.hurtbox.hit_received.connect(_on_hit)


func _on_detach() -> void:
	if player.hurtbox.hit_received.is_connected(_on_hit):
		player.hurtbox.hit_received.disconnect(_on_hit)


func _on_hit(_info: DamageInfo) -> void:
	var c := GameState.character
	if c and c.gold > 0:
		var lost := maxi(1, int(c.gold * 0.05 * level))
		c.gold = maxi(c.gold - lost, 0)
		DamageNumber.spawn(player.get_parent(), player.global_position + Vector2(0, -40), lost, false, Color("ffd36b"))
