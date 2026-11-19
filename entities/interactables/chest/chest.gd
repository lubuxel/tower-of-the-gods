@tool
class_name Chest
extends Interactable
## Loot chest. Opening rolls gold, items (LUCK + difficulty raise rarity)
## and maybe a potion. Remembered per floor in CharacterData.opened_chests,
## so quitting and continuing doesn't refill it.

signal opened(loot: Dictionary)

enum Size { SMALL, LARGE }

@export var size: Size = Size.SMALL
@export var gold_base: int = 15
@export var item_count: int = 1
## Lowest / highest rarity order the items can roll.
@export_range(0, 4) var min_rarity: int = 0
@export_range(0, 4) var max_rarity: int = 4
@export_range(0.0, 1.0) var potion_chance: float = 0.5
## Fixed seed for tests (0 = random).
@export var seed_value: int = 0

var is_open: bool = false
var _t := 0.0


func _ready() -> void:
	super._ready()
	prompt_key = "PROMPT_CHEST"
	if get_child_count() == 0:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(30, 24)
		shape.shape = rect
		shape.position = Vector2(0, -12)
		add_child(shape)
	if Engine.is_editor_hint():
		return
	var c := GameState.character
	if c and _key() in c.opened_chests:
		is_open = true
		enabled = false


func get_prompt() -> String:
	return tr("PROMPT_CHEST_OPENED") if is_open else tr(prompt_key)


func _key() -> String:
	var c := GameState.character
	return "%d:%s" % [c.current_floor if c else 0, name]


func _on_interact(player: Node) -> void:
	if is_open:
		return
	var c := GameState.character
	var loot := roll_loot(c)
	if c:
		var stored: Array[ItemInstance] = []
		for it: ItemInstance in loot.items:
			if not c.add_item(it):
				# Bag full: leave the chest closed, give nothing.
				for s in stored:
					c.remove_item(s)
				if player.has_signal(&"notice"):
					player.notice.emit(tr("BAG_FULL"))
				return
			stored.append(it)
		c.gold += loot.gold
		if loot.potion != &"":
			c.add_consumable(loot.potion)
		c.opened_chests.append(_key())
		GameState.save()
	is_open = true
	enabled = false
	for it in loot.items:
		EventBus.item_looted.emit(it.item)
	opened.emit(loot)


## { "gold": int, "items": Array[ItemInstance], "potion": StringName }
func roll_loot(c: CharacterData) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var floor_n := c.current_floor if c else 1
	var luck := c.get_attribute(&"luck") if c else 0
	var count := item_count + (1 if size == Size.LARGE else 0)
	var items: Array[ItemInstance] = []
	for i in count:
		var it := Loot.roll_item(c, floor_n, rng, min_rarity + (1 if size == Size.LARGE else 0), max_rarity)
		if it:
			items.append(it)
	var potion := &""
	if rng.randf() < potion_chance:
		potion = &"hp_potion" if rng.randf() < 0.65 else &"mana_potion"
	var gold := Loot.roll_gold(gold_base * (3 if size == Size.LARGE else 1), floor_n, luck, rng)
	return {"gold": gold, "items": items, "potion": potion}


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var tex := SpriteAnimator.prop("chest") if not Engine.is_editor_hint() else null
	if tex:
		var k := 1.25 if size == Size.LARGE else 1.0
		var sz := tex.get_size() * k
		if not is_open:
			draw_circle(Vector2(0, -sz.y / 2.0), sz.x * 0.8, Color(1, 0.85, 0.4, 0.08 + 0.05 * sin(_t * 3.0)))
		var opened := SpriteAnimator.prop("chest_open")
		var t2 := opened if is_open and opened else tex
		draw_texture_rect(t2, Rect2(Vector2(-sz.x / 2.0, -sz.y), sz), false, Color(0.55, 0.5, 0.6) if is_open and opened == null else Color.WHITE)
		return
	var w := 24.0 if size == Size.SMALL else 32.0
	var h := 14.0 if size == Size.SMALL else 18.0
	var wood := Color("8a5a2c")
	var trim := Color("ffd36b") if size == Size.LARGE else Color("c0c0c8")
	draw_rect(Rect2(-w / 2.0, -h, w, h), wood)
	draw_rect(Rect2(-w / 2.0, -h, w, 2), trim)
	draw_rect(Rect2(-w / 2.0, -2, w, 2), trim)
	if is_open:
		# lid tipped back
		draw_rect(Rect2(-w / 2.0, -h - 8, w, 4), wood.darkened(0.2))
	else:
		draw_rect(Rect2(-w / 2.0, -h - 5, w, 5), wood.lightened(0.1))
		draw_rect(Rect2(-2, -h - 2, 4, 5), trim)
		var glow := 0.08 + 0.05 * sin(_t * 3.0)
		draw_circle(Vector2(0, -h / 2.0), w * 0.9, Color(1, 0.85, 0.4, glow))
