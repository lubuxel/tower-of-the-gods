class_name SpriteAnimator
extends AnimatedSprite2D
## Plays the artist's sprite strips if they exist, so placeholder shapes
## can be replaced without code:
##   res://art/sprites/<set>/<anim>.png   one horizontal strip per animation
## Frames are square (cell = image height) unless <set>/sprite.cfg says:
##   [sheet] cell_w=48  cell_h=48  origin_x=24  origin_y=46   (origin = feet)
##           scale=0.5  filter="linear"   (hi-res art drawn smaller, smooth)
##   [fps]   attack_longsword_1=16
##   [loop]  idle=true
## Missing set / animation -> play_first() returns &"" and hides itself; the
## owner then draws its placeholder instead.

const ROOT := "res://art/sprites/"
## Default speed / looping by animation name prefix.
const FPS := {"idle": 6, "run": 10, "walk": 8, "jump": 8, "fall": 8, "crouch": 6, "dash": 14, "attack": 14,
	"parry": 16, "block": 6, "hurt": 10, "stunned": 6, "dead": 8, "cast": 12, "fly": 10}
const LOOP := ["idle", "run", "walk", "jump", "fall", "crouch", "block", "stunned", "fly"]

static var _cache: Dictionary = {}

var set_id: String
var _last: StringName = &""


## A SpriteAnimator for `p_set`, or null if the folder has no PNG.
static func create(p_set: String) -> SpriteAnimator:
	var frames := load_frames(p_set)
	if frames == null:
		return null
	var a := SpriteAnimator.new()
	a.set_id = p_set
	a.sprite_frames = frames
	a.centered = false
	var info: Dictionary = _cache[p_set + "#cfg"]
	a.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if info.filter == "linear" else CanvasItem.TEXTURE_FILTER_NEAREST
	a.scale = Vector2.ONE * float(info.scale)
	a.offset = -Vector2(info.origin_x, info.origin_y)
	return a


static func load_frames(p_set: String) -> SpriteFrames:
	if _cache.has(p_set):
		return _cache[p_set]
	var dir := ROOT + p_set + "/"
	var frames: SpriteFrames = null
	var cfg := ConfigFile.new()
	var has_cfg := cfg.load(dir + "sprite.cfg") == OK
	var info := {"origin_x": 0.0, "origin_y": 0.0, "scale": 1.0, "filter": "nearest"}
	if has_cfg:
		info.scale = float(cfg.get_value("sheet", "scale", 1.0))
		info.filter = String(cfg.get_value("sheet", "filter", "nearest"))
	var files: PackedStringArray = DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else ResourceLoader.list_directory(dir)
	for file in files:
		if not file.ends_with(".png"):
			continue
		var tex: Texture2D
		if ResourceLoader.exists(dir + file):
			tex = load(dir + file) as Texture2D
		else:  # new file Godot hasn't imported yet
			var img := Image.load_from_file(ProjectSettings.globalize_path(dir + file))
			tex = ImageTexture.create_from_image(img) if img else null
		if tex == null:
			continue
		var anim := StringName(file.get_basename())
		var ch := int(cfg.get_value("sheet", "cell_h", tex.get_height())) if has_cfg else tex.get_height()
		var cw := int(cfg.get_value("sheet", "cell_w", ch)) if has_cfg else ch
		info.origin_x = float(cfg.get_value("sheet", "origin_x", cw / 2.0)) if has_cfg else cw / 2.0
		info.origin_y = float(cfg.get_value("sheet", "origin_y", ch)) if has_cfg else float(ch)
		if frames == null:
			frames = SpriteFrames.new()
			frames.remove_animation(&"default")
		frames.add_animation(anim)
		var prefix := String(anim).get_slice("_", 0)
		var fps := float(cfg.get_value("fps", String(anim), FPS.get(prefix, 10))) if has_cfg else float(FPS.get(prefix, 10))
		var loop := bool(cfg.get_value("loop", String(anim), prefix in LOOP)) if has_cfg else prefix in LOOP
		frames.set_animation_speed(anim, fps)
		frames.set_animation_loop(anim, loop)
		for i in maxi(tex.get_width() / cw, 1):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * cw, 0, cw, ch)
			frames.add_frame(anim, at)
	_cache[p_set] = frames
	_cache[p_set + "#cfg"] = info
	return frames


## Any PNG under res://art (works before Godot has imported it). Cached.
static func load_texture(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		tex = ImageTexture.create_from_image(img) if img else null
	_cache[path] = tex
	return tex


## Prop image res://art/sprites/objects/<name>.png, or null.
static func prop(name: String) -> Texture2D:
	return load_texture("res://art/sprites/objects/%s.png" % name)


func has_anim(n: StringName) -> bool:
	return sprite_frames != null and sprite_frames.has_animation(n)


## Plays the first existing animation of `candidates`; returns its name or
## &"" (then hides itself). `length` (s) stretches one-shot animations.
func play_first(candidates: Array, length: float = 0.0) -> StringName:
	for c in candidates:
		var n := StringName(c)
		if not has_anim(n):
			continue
		if n != _last:
			play(n)
			_last = n
		if length > 0.0 and not sprite_frames.get_animation_loop(n):
			var natural := sprite_frames.get_frame_count(n) / maxf(sprite_frames.get_animation_speed(n), 0.1)
			speed_scale = natural / length
		else:
			speed_scale = 1.0
		visible = true
		return n
	visible = false
	_last = &""
	return &""


## Restart the current animation (new combo hit, new attack phase...).
func restart() -> void:
	if _last != &"":
		stop()
		play(_last)
