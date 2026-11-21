class_name SkillEffect
extends Node2D
## Base for skill behaviours. Spawned in the world by SkillComponent, which
## calls activate(). Free yourself when done. Subclasses read skill.params.

var caster: Player
var skill: SkillData
## Hurtbox layer this skill hits (16 = enemies).
var target_mask: int = 16
## Artist effect (res://art/sprites/skills/<skill id>/effect.png), if any.
var effect_sprite: SpriteAnimator


func activate(p_caster: Player, p_skill: SkillData) -> void:
	caster = p_caster
	skill = p_skill
	global_position = caster.global_position
	reset_physics_interpolation()  # appear on the caster, not slide in
	effect_sprite = SpriteAnimator.create("skills/" + String(skill.id))
	if effect_sprite and effect_sprite.has_anim(&"effect"):
		effect_sprite.flip_h = caster.facing < 0
		effect_sprite.centered = true  # effects are drawn around their centre
		effect_sprite.offset = Vector2.ZERO
		var tex := effect_sprite.sprite_frames.get_frame_texture(&"effect", 0)
		effect_sprite.position.y = _effect_anchor_y(tex.get_height() * effect_sprite.scale.y if tex else 0.0)
		add_child(effect_sprite)
		effect_sprite.play_first(["effect"], _effect_length())
	else:
		effect_sprite = null
	_run()


## How long the effect animation should take (it is stretched to fit).
func _effect_length() -> float:
	return 0.4


## Vertical place of the effect image (node origin = caster's feet unless
## the effect moves itself). Default: centred on the body.
func _effect_anchor_y(_height: float) -> float:
	return -13.0


## True when the artist's effect replaces the drawn placeholder.
func has_effect_sprite() -> bool:
	return effect_sprite != null and effect_sprite.visible


func _run() -> void:
	queue_free()


func p(key: String, default: Variant) -> Variant:
	return skill.param(key, default)


func make_damage(mult: float) -> DamageInfo:
	var type: int = p("damage_type", DamageInfo.Type.PHYSICAL)
	return caster.make_skill_damage(mult, type, p("status_effect", null))


## Hits every enemy hurtbox inside a circle. Returns how many were hit.
func hit_circle(center: Vector2, radius: float, mult: float, knockback: float = 0.0) -> int:
	var shape := CircleShape2D.new()
	shape.radius = radius
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, center)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.collision_mask = target_mask
	var count := 0
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 32):
		var hurtbox := hit.collider as HurtboxComponent
		if hurtbox == null:
			continue
		var info := make_damage(mult)
		var dir := signf(hurtbox.global_position.x - center.x)
		info.knockback = Vector2(dir if dir != 0.0 else 1.0, -0.4).normalized() * knockback
		hurtbox.receive_hit(info)
		caster.on_damage_dealt(info, hurtbox)
		count += 1
	return count
