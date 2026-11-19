extends Node2D
## Training room to try movement and combat. Esc returns to the main menu.

const MAIN_MENU := "res://ui/main_menu/main_menu.tscn"

@export var room_size: Vector2 = Vector2(1280, 360)
@export var respawn_delay: float = 1.5

@onready var player: Player = $Player
@onready var spawn: Marker2D = $PlayerSpawn


func _ready() -> void:
	AudioManager.play_music(&"campfire")
	var cam: Camera2D = player.get_node("Camera2D")
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(room_size.x)
	cam.limit_bottom = int(room_size.y)
	cam.reset_smoothing()
	EventBus.player_died.connect(_on_player_died)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_tree().change_scene_to_file(MAIN_MENU)


func _on_player_died() -> void:
	await get_tree().create_timer(respawn_delay).timeout
	if is_instance_valid(player):
		player.respawn(spawn.global_position)
