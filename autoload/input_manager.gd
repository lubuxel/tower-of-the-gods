extends Node
## Registers every gameplay action with keyboard/mouse and gamepad defaults.
## To add an action: add one entry to DEFAULT_BINDINGS. Rebinding UI comes later
## and will store overrides in Settings.
##
## Gamepad layout (Xbox naming):
##   Left stick / D-pad: move & aim dash   A: jump    B: dash    X: attack
##   Y: interact   LB: parry   LT: block   RB: skill 1   RT: ultimate
##   D-pad left/right: skill 2/3   Back: inventory   Start: pause   R3: swap weapon
##   L3: HP potion   Share/Misc: mana potion

const JOY_DEADZONE := 0.35

## action -> list of [type, code, (axis value)]
##   ["key", Key]  ["mouse", MouseButton]  ["joy_btn", JoyButton]  ["joy_axis", JoyAxis, -1|1]
const DEFAULT_BINDINGS := {
	&"move_left":   [["key", KEY_A], ["key", KEY_LEFT], ["joy_axis", JOY_AXIS_LEFT_X, -1], ["joy_btn", JOY_BUTTON_DPAD_LEFT]],
	&"move_right":  [["key", KEY_D], ["key", KEY_RIGHT], ["joy_axis", JOY_AXIS_LEFT_X, 1], ["joy_btn", JOY_BUTTON_DPAD_RIGHT]],
	&"move_up":     [["key", KEY_W], ["key", KEY_UP], ["joy_axis", JOY_AXIS_LEFT_Y, -1], ["joy_btn", JOY_BUTTON_DPAD_UP]],
	&"move_down":   [["key", KEY_S], ["key", KEY_DOWN], ["joy_axis", JOY_AXIS_LEFT_Y, 1], ["joy_btn", JOY_BUTTON_DPAD_DOWN]],
	&"jump":        [["key", KEY_W], ["key", KEY_UP], ["joy_btn", JOY_BUTTON_A]],
	&"crouch":      [["key", KEY_S], ["key", KEY_DOWN], ["joy_axis", JOY_AXIS_LEFT_Y, 1]],
	&"dash":        [["key", KEY_SPACE], ["joy_btn", JOY_BUTTON_B]],
	&"attack":      [["key", KEY_J], ["mouse", MOUSE_BUTTON_LEFT], ["joy_btn", JOY_BUTTON_X]],
	&"parry":       [["key", KEY_K], ["joy_btn", JOY_BUTTON_LEFT_SHOULDER]],
	&"block":       [["key", KEY_L], ["mouse", MOUSE_BUTTON_RIGHT], ["joy_axis", JOY_AXIS_TRIGGER_LEFT, 1]],
	&"skill_1":     [["key", KEY_U], ["key", KEY_1], ["joy_btn", JOY_BUTTON_RIGHT_SHOULDER]],
	&"skill_2":     [["key", KEY_I], ["key", KEY_2]],
	&"skill_3":     [["key", KEY_O], ["key", KEY_3]],
	&"ultimate":    [["key", KEY_P], ["key", KEY_4], ["joy_axis", JOY_AXIS_TRIGGER_RIGHT, 1]],
	&"swap_weapon": [["key", KEY_Q], ["joy_btn", JOY_BUTTON_RIGHT_STICK]],
	&"interact":    [["key", KEY_E], ["joy_btn", JOY_BUTTON_Y]],
	&"inventory":   [["key", KEY_TAB], ["joy_btn", JOY_BUTTON_BACK]],
	&"pause":       [["key", KEY_ESCAPE], ["joy_btn", JOY_BUTTON_START]],
	&"potion_hp":   [["key", KEY_R], ["joy_btn", JOY_BUTTON_LEFT_STICK]],
	&"potion_mana": [["key", KEY_F], ["joy_btn", JOY_BUTTON_MISC1]],
}


func _ready() -> void:
	register_defaults()


func register_defaults() -> void:
	for action: StringName in DEFAULT_BINDINGS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, JOY_DEADZONE)
		for binding: Array in DEFAULT_BINDINGS[action]:
			InputMap.action_add_event(action, _make_event(binding))


## Turns off the OS input method (IME, e.g. ibus/Unikey for Vietnamese) and
## drops UI focus. A text field turns the IME on; if it stays on, the IME
## swallows gameplay keys. Call when leaving any screen with a text field.
func disable_text_input() -> void:
	DisplayServer.window_set_ime_active(false)
	var vp := get_viewport()
	if vp:
		vp.gui_release_focus()


## Name of the first keyboard key bound to an action ("R", "Tab"...).
func key_label(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "?"
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			return OS.get_keycode_string((e as InputEventKey).physical_keycode)
	return "?"


## 8-direction vector from the movement actions (used for dash aiming).
func get_aim_direction() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func _make_event(binding: Array) -> InputEvent:
	match binding[0]:
		"key":
			var e := InputEventKey.new()
			e.physical_keycode = binding[1]
			return e
		"mouse":
			var e := InputEventMouseButton.new()
			e.button_index = binding[1]
			return e
		"joy_btn":
			var e := InputEventJoypadButton.new()
			e.button_index = binding[1]
			return e
		"joy_axis":
			var e := InputEventJoypadMotion.new()
			e.axis = binding[1]
			e.axis_value = binding[2]
			return e
	push_error("InputManager: unknown binding type %s" % binding[0])
	return null
