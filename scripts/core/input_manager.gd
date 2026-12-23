extends Node

## Keyboard and gamepad mapping, with rebinding.
## Solo play lets player one use either hand position; co-op splits them between two people.

const LEFT_KEYS := {"move_up": KEY_W, "move_down": KEY_S, "move_left": KEY_A, "move_right": KEY_D, "jump": KEY_J, "attack": KEY_K, "dash": KEY_L}
const RIGHT_KEYS := {"move_up": KEY_UP, "move_down": KEY_DOWN, "move_left": KEY_LEFT, "move_right": KEY_RIGHT, "jump": KEY_Z, "attack": KEY_X, "dash": KEY_C}
const PAD_BUTTONS := {"jump": [JOY_BUTTON_A], "attack": [JOY_BUTTON_X, JOY_BUTTON_B], "dash": [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_Y],
	"move_up": [JOY_BUTTON_DPAD_UP], "move_down": [JOY_BUTTON_DPAD_DOWN], "move_left": [JOY_BUTTON_DPAD_LEFT], "move_right": [JOY_BUTTON_DPAD_RIGHT]}
const PAD_AXES := {"move_up": [JOY_AXIS_LEFT_Y, -1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0], "move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0]}
const MENU := {
	"ui_up": [[KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP], [JOY_AXIS_LEFT_Y, -1.0]],
	"ui_down": [[KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN], [JOY_AXIS_LEFT_Y, 1.0]],
	"ui_left": [[KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], [JOY_AXIS_LEFT_X, -1.0]],
	"ui_right": [[KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], [JOY_AXIS_LEFT_X, 1.0]],
	"ui_accept": [[KEY_ENTER, KEY_SPACE, KEY_Z, KEY_J], [JOY_BUTTON_A], []],
	"ui_cancel": [[KEY_ESCAPE, KEY_X, KEY_K, KEY_BACKSPACE], [JOY_BUTTON_B], []],
	"pause": [[KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], []],
	"map": [[KEY_TAB, KEY_M], [JOY_BUTTON_BACK], []],
	"unit_prev": [[KEY_Q, KEY_PAGEUP], [JOY_BUTTON_LEFT_SHOULDER], []],         # battles: previous and next party member
	"unit_next": [[KEY_E, KEY_PAGEDOWN, KEY_TAB], [JOY_BUTTON_RIGHT_SHOULDER], []],
	"coop_toggle": [[KEY_F2], [], []],
}
const GAME_ACTIONS: Array[String] = ["move_up", "move_down", "move_left", "move_right", "jump", "attack", "dash"]
const LABELS := {"move_up": "Up", "move_down": "Down", "move_left": "Left", "move_right": "Right", "jump": "Jump / Homing", "attack": "Attack", "dash": "Dash"}

var custom: Dictionary = {}          ## "p1_jump" -> keycode

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	apply()

func key_for(player: int, action: String) -> int:
	var fallback: int = (LEFT_KEYS if player == 1 else RIGHT_KEYS)[action]
	return int(custom.get("p%d_%s" % [player, action], fallback))

func apply() -> void:
	var solo := GameState.player_count == 1 if is_instance_valid(GameState) else true
	for a in GAME_ACTIONS:
		_clear("p1_" + a)
		_clear("p2_" + a)
		_key("p1_" + a, key_for(1, a))
		_key("p1_" + a if solo else "p2_" + a, key_for(2, a))
		_pad("p1_" + a, a, 0)
		if not solo:
			_pad("p2_" + a, a, 1)
	if solo:
		_key("p1_jump", KEY_SPACE)
		_key("p1_dash", KEY_SHIFT)
	for a: String in MENU:
		_clear(a)
		for k: int in MENU[a][0]:
			_key(a, k)
		for b: int in MENU[a][1]:
			_button(a, b, -1)
		if not (MENU[a][2] as Array).is_empty():
			_axis(a, MENU[a][2][0], MENU[a][2][1], -1)

func rebind(player: int, action: String, keycode: int) -> void:
	# Swap with whatever already uses that key so no action is ever left without one.
	for p in [1, 2]:
		for a in GAME_ACTIONS:
			if key_for(p, a) == keycode:
				custom["p%d_%s" % [p, a]] = key_for(player, action)
	custom["p%d_%s" % [player, action]] = keycode
	GameState.set_setting("bindings", custom)

func reset_bindings() -> void:
	custom = {}
	GameState.set_setting("bindings", custom)

func key_name(player: int, action: String) -> String:
	return OS.get_keycode_string(key_for(player, action))

func _clear(a: String) -> void:
	if not InputMap.has_action(a):
		InputMap.add_action(a, 0.35)
	InputMap.action_erase_events(a)
	InputMap.action_set_deadzone(a, 0.35)

func _key(a: String, code: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	InputMap.action_add_event(a, e)

func _pad(a: String, base: String, device: int) -> void:
	for b: int in PAD_BUTTONS[base]:
		_button(a, b, device)
	if PAD_AXES.has(base):
		_axis(a, PAD_AXES[base][0], PAD_AXES[base][1], device)

func _button(a: String, b: int, device: int) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b as JoyButton
	e.device = device
	InputMap.action_add_event(a, e)

func _axis(a: String, axis: int, value: float, device: int) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis as JoyAxis
	e.axis_value = value
	e.device = device
	InputMap.action_add_event(a, e)
