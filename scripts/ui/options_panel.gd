class_name OptionsPanel
extends Overlay

## Options, shared by the title screen, world map and pause menu.

signal closed

var _menu: MenuList
var _waiting := {}          ## {"player", "action"} while listening for a new key

func build() -> void:
	dim = 0.0
	_main()

func _swap(m: MenuList, back: Callable) -> void:
	if _menu:
		m.index = 0
		_menu.queue_free()
	_menu = m
	m.cancelled.connect(back)

func _setting(k: String) -> Dictionary:
	return {"get": func() -> Variant: return GameState.settings[k], "set": func(v: Variant) -> void: GameState.set_setting(k, v)}

func _row(label: String, k: String, extra: Dictionary = {}) -> Dictionary:
	var d := {"label": label}
	d.merge(_setting(k))
	d.merge(extra)
	return d

func _main() -> void:
	var bar := {"min": 0, "max": 10}
	_swap(menu([
		{"heading": "SOUND"},
		_row("Master", "master", bar), _row("Music", "music", bar), _row("Effects", "sfx", bar),
		{"heading": "SCREEN"},
		_row("Fullscreen", "fullscreen"), _row("Sharp Pixels", "pixel_perfect"), _row("Level Timer", "show_timer"),
		{"heading": "COMFORT"},
		_row("Screen Shake", "shake"), _row("Hit Pause", "hit_stop"), _row("Fewer Flashes", "reduced_flashes"), _row("See Through Walls", "see_through"), _row("Shade by Height", "height_shading"),
		{"heading": "DIFFICULTY"},
		_row("Levels", "levels", {"options": GameState.DIFFICULTY.keys()}),
		_row("No Damage in Levels", "no_damage"),
		_row("Battles", "battles", {"options": TacticsBoard.LEVELS.keys()}),
		{"label": "Controls...", "act": _controls},
		{"label": "Done", "act": _done},
	], 230, Vector2(213, 16), "OPTIONS", 14), _done)
	_menu.index = 1

func _controls() -> void:
	var items: Array = []
	for p in [1, 2]:
		items.append({"heading": "LEFT-HAND SET (PLAYER 1)" if p == 1 else "RIGHT-HAND SET (PLAYER 2)"})
		for a: String in InputManager.GAME_ACTIONS:
			items.append({"label": InputManager.LABELS[a], "value": func() -> String:
				return "PRESS A KEY" if _waiting.get("player") == p and _waiting.get("action") == a else InputManager.key_name(p, a),
				"act": func() -> void: _listen(p, a)})
	items.append({"label": "Reset to Default", "act": InputManager.reset_bindings})
	items.append({"label": "Back", "act": _main})
	_swap(menu(items, 260, Vector2(213, 12), "CONTROLS", 14), _main)
	_menu.index = 1

func _listen(p: int, a: String) -> void:
	_waiting = {"player": p, "action": a}
	_menu.active = false

func _input(event: InputEvent) -> void:
	if _waiting.is_empty() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var code: int = (event as InputEventKey).physical_keycode
	if code != KEY_ESCAPE:
		InputManager.rebind(_waiting["player"], _waiting["action"], code)
		AudioManager.play_sfx("ui_accept")
	_waiting = {}
	_menu.active = true

func _done() -> void:
	GameState.save_progress()
	closed.emit()

func _draw() -> void:
	if _menu and _menu.title == "CONTROLS":
		UI.center(self, InputManager.expand("GAMEPAD: {pad:jump} JUMP  {pad:attack} {pad:back} ATTACK  {pad:dash} {pad:dash2} DASH"), Vector2(213, 226), UI.SKY)
