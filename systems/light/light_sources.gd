class_name LightSources
extends RefCounted
## Light in dark floors. Any node in group "light_source" with
## get_light_radius() -> float (0 = off) counts: the player's lantern, lit
## braziers, fallen lanterns, torches. Wraiths fade outside the light,
## the Warmth meter refills near warm ones (is_warm() -> true).

static var _tex: Texture2D


## Soft round light texture (256 px = 128 px radius at scale 1).
static func texture() -> Texture2D:
	if _tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.55, Color(1, 1, 1, 0.75))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		_tex = t
	return _tex


## A PointLight2D of `radius` px.
static func make_light(radius: float, color: Color, energy: float = 1.0) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = texture()
	l.color = color
	l.energy = energy
	l.texture_scale = radius / 128.0
	return l


## 0 (dark) .. 1 (in full light) at `pos`.
static func light_at(tree: SceneTree, pos: Vector2) -> float:
	var best := 0.0
	for n in tree.get_nodes_in_group(&"light_source"):
		var s := n as Node2D
		if s == null or not s.is_inside_tree():
			continue
		var r: float = s.get_light_radius()
		if r <= 0.0:
			continue
		var d := s.global_position.distance_to(pos)
		best = maxf(best, clampf(1.0 - (d - r * 0.6) / (r * 0.4), 0.0, 1.0))
	return best


## True near a warm source (lit brazier...).
static func is_warm_at(tree: SceneTree, pos: Vector2) -> bool:
	for n in tree.get_nodes_in_group(&"light_source"):
		var s := n as Node2D
		if s and s.is_inside_tree() and s.has_method(&"is_warm") and s.is_warm() \
				and s.global_position.distance_to(pos) <= s.get_light_radius() * 0.55:
			return true
	return false
