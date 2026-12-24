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
	"ui_accept": [[KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Z, KEY_J], [JOY_BUTTON_A], []],
	"ui_cancel": [[KEY_ESCAPE, KEY_X, KEY_K, KEY_BACKSPACE], [JOY_BUTTON_B, JOY_BUTTON_X], []],
	"pause": [[KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], []],
	"map": [[KEY_TAB, KEY_M], [JOY_BUTTON_BACK], []],
	"unit_prev": [[KEY_Q, KEY_PAGEUP], [JOY_BUTTON_LEFT_SHOULDER], []],         # battles: previous and next party member
	"unit_next": [[KEY_E, KEY_PAGEDOWN, KEY_TAB], [JOY_BUTTON_RIGHT_SHOULDER], []],
	"battle_view": [[KEY_M, KEY_V], [JOY_BUTTON_Y, JOY_BUTTON_BACK], []],       # battles: the whole field from above
	"coop_toggle": [[KEY_F2], [], []],
}
const GAME_ACTIONS: Array[String] = ["move_up", "move_down", "move_left", "move_right", "jump", "attack", "dash"]
const LABELS := {"move_up": "Up", "move_down": "Down", "move_left": "Left", "move_right": "Right", "jump": "Jump / Homing", "attack": "Attack", "dash": "Dash"}

## What is printed on the buttons, as characters of the font (BUTTONS in tools/art/gen_ui.py).
const PADS := {
	"xbox": {"jump": 0, "ok": 0, "back": 1, "attack": 2, "dash2": 3, "view": 3, "prev": 8, "dash": 9, "next": 9, "map": 14, "pause": 15},
	"sony": {"jump": 4, "ok": 4, "back": 5, "attack": 6, "dash2": 7, "view": 7, "prev": 10, "dash": 11, "next": 11, "map": 16, "pause": 17},
	"nintendo": {"jump": 1, "ok": 1, "back": 0, "attack": 3, "dash2": 2, "view": 2, "prev": 12, "dash": 13, "next": 13, "map": 18, "pause": 19},
}
const PAD_COLORS := {
	"xbox": {0: Color("58d854"), 1: Color("f87858"), 2: Color("3cbcfc"), 3: Color("f8b800")},
	"sony": {4: Color("6888fc"), 5: Color("f87858"), 6: Color("f878f8"), 7: Color("58d854")},
	"nintendo": {},
}
const PAD_NAMES := {"sony": ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony", "054c"], "nintendo": ["nintendo", "switch", "joy-con", "pro controller", "057e"]}

var pad_kind := ""                   ## which of PADS the prompts show: the gamepad used last
var custom: Dictionary = {}          ## "p1_jump" -> keycode

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	apply()
	show_pad("")
	Input.joy_connection_changed.connect(func(device: int, on: bool) -> void:
		if on:
			show_pad(_pad_name(device)))

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		show_pad(_pad_name(event.device))

func _pad_name(device: int) -> String:
	if OS.has_feature("web"):        # Godot calls them all the same there
		return str(JavaScriptBridge.eval("(navigator.getGamepads()[%d] || {}).id || ''" % device))
	return Input.get_joy_name(device)

## Picks the button names that fit a gamepad. Browsers put the maker's number into the name.
func show_pad(device_name: String) -> void:
	var kind := "xbox"
	for k: String in PAD_NAMES:
		for part: String in PAD_NAMES[k]:
			if device_name.to_lower().contains(part):
				kind = k
	if kind == pad_kind:
		return
	pad_kind = kind
	UI.pad_colors = {}
	for i: int in PAD_COLORS[kind]:
		UI.pad_colors[_sign(i)[1]] = PAD_COLORS[kind][i]

func _sign(i: int) -> String:
	return UI.PAD_MARK + String.chr(0xE000 + i)

## The gamepad's button for something, as it is printed on it.
func pad_sign(what: String) -> String:
	return _sign({"dpad": 20, "stick": 21}.get(what, PADS[pad_kind].get(what, 0)))

## The keys for something. In a browser Esc also ends full screen, so another key is named there.
func key_sign(what: String, player: int = 1) -> String:
	var web := OS.has_feature("web")
	match what:
		"ok": return "ENTER"
		"back": return "K" if web else "ESC"
		"pause": return "P" if web else "ESC"
		"map": return "TAB"
		"view": return "M"
		"prev": return "Q"
		"next": return "E"
		"move":
			var names: Array = ["move_up", "move_left", "move_down", "move_right"].map(func(a: String) -> String: return key_name(player, a).to_upper())
			if names == ["UP", "LEFT", "DOWN", "RIGHT"]:
				return "ARROW KEYS"
			return ("" if names.all(func(n: String) -> bool: return n.length() == 1) else " ").join(names)
	return key_name(player, what).to_upper()

## Fills in controls, so that no text has to name a key or button itself:
##   {jump} {attack} {dash} {move} {ok} {back} {pause} {map} {view} {prev} {next}    keyboard and gamepad, "J/(A)"
##   {keys:jump:2}  only the key, of player 2     {pad:jump}  only the button     {solo:text}  only for one player
## Signs in levels can use them too, in capitals or not.
func expand(text: String, player: int = 1) -> String:
	if not text.contains("{"):
		return text
	var out := ""
	for part in text.split("{"):
		var end := part.find("}")
		if end < 0:
			out += part if out == "" else "{" + part
			continue
		var word := part.left(end)
		var bits := word.to_lower().split(":")
		var known: bool = bits[-1] in ["move", "dpad", "stick"] or PADS["xbox"].has(bits[0 if bits.size() == 1 else 1])
		if bits[0] == "solo" and bits.size() == 2:
			out += word.substr(5) if GameState.player_count == 1 else ""
		elif bits[0] == "pad" and known:
			out += pad_sign(bits[1])
		elif bits[0] == "keys" and bits.size() == 3:
			out += key_sign(bits[1], int(bits[2]))
		elif bits.size() == 1 and known:
			out += "%s/%s" % [key_sign(word.to_lower(), player), pad_sign("dpad" if word.to_lower() == "move" else word.to_lower())]
		else:
			out += "{" + word + "}"
		out += part.substr(end + 1)
	return out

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
		_pad("p1_" + a, a, -1 if solo else 0)      # alone, any gamepad will do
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
