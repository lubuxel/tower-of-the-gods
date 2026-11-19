@tool
class_name Spikes
extends Area2D
## Spike strip. Hurts the player (can't be parried/blocked) and bounces
## them up. Position = bottom-left corner; set `width`.

@export var width: float = 48.0:
	set(v):
		width = v
		_rebuild()
@export var damage: float = 12.0
@export var bounce: float = 260.0
@export var rehit_time: float = 0.7

var _shape: CollisionShape2D
var _cooldown: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8
	monitorable = false
	_rebuild()
	if not Engine.is_editor_hint():
		add_to_group(&"scales_with_difficulty")


func apply_difficulty(d: DifficultyData) -> void:
	damage *= d.enemy_damage_mult


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width - 4, 6)
	_shape.shape = rect
	_shape.position = Vector2(width / 2.0, -4)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_cooldown -= delta
	if _cooldown > 0.0:
		return
	for area in get_overlapping_areas():
		var hb := area as HurtboxComponent
		if hb and hb.owner is Player:
			var info := DamageInfo.create(damage, self, DamageInfo.Type.TRUE)
			info.can_be_parried = false
			info.can_be_blocked = false
			info.ignores_dodge = true
			info.knockback = Vector2(0, -bounce)
			hb.receive_hit(info)
			_cooldown = rehit_time


func _draw() -> void:
	var tex := SpriteAnimator.prop("spikes") if not Engine.is_editor_hint() else null
	if tex:
		# tile the image along the strip
		var x := 0.0
		while x < width:
			var w := minf(tex.get_width(), width - x)
			draw_texture_rect_region(tex, Rect2(x, -tex.get_height(), w, tex.get_height()), Rect2(0, 0, w, tex.get_height()))
			x += tex.get_width()
		return
	var n := maxi(int(width / 8.0), 1)
	var w := width / n
	for i in n:
		var x := i * w
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + w, 0), Vector2(x + w / 2.0, -9)]), Color("c8c8d8"))
		draw_line(Vector2(x + w / 2.0, -9), Vector2(x + w, 0), Color("6a6a80"), 1.0)
