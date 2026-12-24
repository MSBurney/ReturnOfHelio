class_name TitleScreen
extends Control

## Title, main menu and the player's own levels.

## Entered on the "press start" screen with the arrow keys and letters, or with a gamepad.
const SECRET_CODE := "UUDDLRLRBA"

var _t := 0.0
var _world: Node2D
var _terrain: Terrain
var _front: Control
var _menu: MenuList
var _panel: Overlay
var _choosing: MenuList             ## the menu that asks for a difficulty
var _helio := HeroPose.new()
var _anigi := HeroPose.new()
var _logo: Texture2D = load("res://assets/gfx/logo.png")
var _started := false
var _note := ""
var _note_t := 0.0
var _path := Vector2.ZERO
var _typed := ""
var _stick := ""
var _cheer_t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE     # or clicks would never get to _unhandled_input
	_helio.who = GameState.hero
	_anigi.who = "anigi"
	_anigi.time = 1.3
	_world = Node2D.new()
	add_child(_world)
	_terrain = Terrain.new()
	_terrain.ledges = true
	_world.add_child(_terrain)
	if not GameState.campaign.is_empty():
		var l := LevelData.load_file(GameState.campaign[0]["file"])
		if l:
			_terrain.show_room(l.first_room(), l.theme)
	_front = Control.new()
	_front.size = UI.SCREEN
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)
	AudioManager.play_music("title")
	if not OS.is_userfs_persistent():
		_say("THIS BROWSER WINDOW WILL NOT KEEP YOUR SAVE")
		_note_t = 12.0
	if OS.has_feature("web"):
		_warm_up()

## Browsers prepare a shader when it is first seen, and the game stands still meanwhile. So the ones the title does
## not need are shown once behind the loading screen, which waits for helioReady() (tools/web/shell.html).
func _warm_up() -> void:
	var n := Node2D.new()
	n.material = Sprites.material()
	n.draw.connect(func() -> void: Sprites.draw(n, "coin_0", UI.SCREEN * 0.5))
	add_child(n)
	TransitionManager.warm_up()
	for i in 4:
		await get_tree().process_frame
	n.queue_free()
	JavaScriptBridge.eval("window.helioReady && window.helioReady()")

func _process(delta: float) -> void:
	_t += delta
	_note_t = maxf(_note_t - delta, 0.0)
	_cheer_t = maxf(_cheer_t - delta, 0.0)
	_helio.time += delta
	_anigi.time += delta
	if _terrain.room:
		var r := _terrain.room
		var c := Vector3(r.w * (1.0 + 0.55 * sin(_t * 0.09)), r.h * (1.0 + 0.4 * sin(_t * 0.063 + 1.0)), 24)
		var at := IsoUtils.world_to_screen(c)
		_world.position = (UI.SCREEN * 0.5 - at).round()
		_terrain.set_camera(at.round())
	_front.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if _started or _t < 0.4:
		return
	if _secret_code(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("pause") or (event is InputEventMouseButton and event.pressed):
		get_viewport().set_input_as_handled()
		_started = true
		_note_t = 0.0
		AudioManager.play_sfx("ui_accept")
		_main_menu()

## Watches for the secret code. Returns true for the press that completes it.
func _secret_code(event: InputEvent) -> bool:
	var c := ""
	if event is InputEventKey and event.pressed and not event.echo:
		c = {KEY_UP: "U", KEY_DOWN: "D", KEY_LEFT: "L", KEY_RIGHT: "R", KEY_B: "B", KEY_A: "A"}.get(event.keycode, "?")
	elif event is InputEventJoypadButton and event.pressed:
		c = {JOY_BUTTON_DPAD_UP: "U", JOY_BUTTON_DPAD_DOWN: "D", JOY_BUTTON_DPAD_LEFT: "L", JOY_BUTTON_DPAD_RIGHT: "R", JOY_BUTTON_B: "B", JOY_BUTTON_A: "A"}.get(event.button_index, "?")
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var way := ("LR" if event.axis == JOY_AXIS_LEFT_X else "UD")[0 if event.axis_value < 0.0 else 1]
		if absf(event.axis_value) > 0.6 and _stick == "":      # one letter per push of the stick
			_stick = way
			c = way
		elif absf(event.axis_value) < 0.3 and _stick in (["L", "R"] if event.axis == JOY_AXIS_LEFT_X else ["U", "D"]):
			_stick = ""
	if c == "":
		return false
	_typed = (_typed + c).right(SECRET_CODE.length())
	if _typed != SECRET_CODE:
		return false
	_typed = ""
	GameState.unlock_secret_hero()
	_helio.who = GameState.hero
	_cheer_t = 3.5
	_say("%s JOINS THE GAME!" % GameState.SECRET_HERO_NAME.to_upper())
	AudioManager.play_jingle("secret", false)
	return true

func _swap(items: Array, width: float, y: float, title: String = "", rows: int = 7) -> MenuList:
	if _menu:
		_menu.queue_free()
	_menu = MenuList.new()
	_menu.setup(items, width, Vector2(213, y), title, rows)
	add_child(_menu)
	return _menu

func _main_menu(at: String = "") -> void:
	var items: Array = []
	if GameState.has_progress():
		items.append({"label": "Continue", "act": GameState.to_map})
		items.append({"label": "New Game", "act": _confirm_new})
	else:
		items.append({"label": "Start Game", "act": _pick_difficulty})
	if GameState.secret_hero:
		items.append({"label": "Hero", "get": func() -> String: return GameState.HEROES[GameState.hero], "set": _pick_hero, "options": [GameState.HEROES["helio"], GameState.HEROES["vixen"]]})
	items.append({"label": "Players", "get": func() -> int: return GameState.player_count, "set": GameState.set_player_count, "options": [1, 2]})
	items.append({"label": "Level Editor", "act": func() -> void: GameState.open_editor("")})
	items.append({"label": "My Levels", "act": _my_levels})
	items.append({"label": "How to Play", "act": _help})
	items.append({"label": "Options", "act": _options})
	if not OS.has_feature("web"):
		items.append({"label": "Quit", "act": get_tree().quit})
	_swap(items, 150, 126 if items.size() < 8 else 117, "", 8).select(at)

func _pick_hero(shown: String) -> void:
	GameState.set_hero(GameState.HEROES.find_key(shown))
	_helio.who = GameState.hero

func _confirm_new() -> void:
	_swap([{"label": "No", "act": _main_menu}, {"label": "Yes, start over", "act": _pick_difficulty}], 220, 140, "Erase your saved progress?").cancelled.connect(_main_menu)

const DIFFICULTY_NOTES := {
	"Easy": "5 HEARTS, ENDLESS LIVES, SAFE FALLS",
	"Normal": "3 HEARTS AND 5 LIVES",
	"Hard": "2 HEARTS, AND BATTLES AT FULL STRENGTH",
}

func _pick_difficulty() -> void:
	var items: Array = []
	for d: String in GameState.DIFFICULTY:
		items.append({"label": d, "act": GameState.new_game.bind(d)})
	_choosing = _swap(items, 220, 134, "How do you want to play?")
	_choosing.select(GameState.settings["levels"])
	_choosing.cancelled.connect(_main_menu)

func _options() -> void:
	_open_panel(OptionsPanel.new(), "Options")

func _help() -> void:
	_open_panel(HowToPlay.make(HowToPlay.Page.LEVELS), "How to Play")

func _open_panel(p: Overlay, from: String) -> void:
	_menu.queue_free()
	_menu = null
	_panel = p
	p.connect("closed", func() -> void:
		_panel.queue_free()
		_panel = null
		_main_menu(from))
	add_child(p)

# ------------------------------------------------------------------ custom levels
static func user_levels() -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(LevelData.USER_DIR)
	if d:
		for f in d.get_files():
			if f.ends_with(".json"):
				out.append(LevelData.USER_DIR + "/" + f)
	return out

func _my_levels() -> void:
	var items: Array = []
	for p in user_levels():
		var l := LevelData.load_file(p)
		if l:
			items.append({"label": l.title, "left": true, "act": _level_menu.bind(l)})
	items.append({"label": "Paste Shared Code", "act": _paste})
	items.append({"label": "Back", "act": _main_menu.bind("My Levels")})
	_swap(items, 240, 120, "MY LEVELS", 6).cancelled.connect(_main_menu.bind("My Levels"))

func _level_menu(l: LevelData) -> void:
	_swap([
		{"label": "Play", "act": _play.bind(l)},
		{"label": "Edit", "act": GameState.open_editor.bind(l.path)},
		{"label": "Copy Share Code", "act": func() -> void:
			DisplayServer.clipboard_set(l.to_code())
			_say("Code copied. Paste it to a friend!")},
		{"label": "Delete", "act": _confirm_delete.bind(l)},
		{"label": "Back", "act": _my_levels},
	], 200, 126, l.title).cancelled.connect(_my_levels)

func _play(l: LevelData) -> void:
	var p := l.problems()
	if p.is_empty():
		GameState.play_custom(l)
	else:
		_say(p[0])
		AudioManager.play_sfx("ui_error")

func _confirm_delete(l: LevelData) -> void:
	_swap([
		{"label": "Keep It", "act": _level_menu.bind(l)},
		{"label": "Delete Forever", "act": func() -> void:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(l.path))
			_my_levels()},
	], 220, 140, "Delete \"%s\"?" % l.title).cancelled.connect(_level_menu.bind(l))

func _paste() -> void:
	var code := ""
	if OS.has_feature("web"):       # browsers only hand over the clipboard through their own prompt
		code = str(JavaScriptBridge.eval("window.prompt('Paste the level code here:') || ''"))
	else:
		code = DisplayServer.clipboard_get()
	var l := LevelData.from_code(code)
	if l == null:
		_say("No level code on the clipboard. Copy one first.")
		AudioManager.play_sfx("ui_error")
		return
	l.save_file("%s/shared_%d.json" % [LevelData.USER_DIR, int(Time.get_unix_time_from_system())])
	_my_levels()
	_say("Added \"%s\"" % l.title)

func _say(s: String) -> void:
	_note = s
	_note_t = 3.5

# ------------------------------------------------------------------ drawing
func _draw_front() -> void:
	var f := _front
	if _panel:
		f.draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), Color(0, 0, 0, 0.6))
		return
	var drop := 1.0 - pow(1.0 - clampf(_t / 0.7, 0.0, 1.0), 3.0)
	f.draw_texture(_logo, Vector2(88, lerpf(-110.0, 14.0 + sin(_t * 1.6) * 2.0, drop)).round())
	for h: Array in [[_helio, Vector2(66, 214), 1], [_anigi, Vector2(360, 214), 7]]:
		f.draw_set_transform(h[1], 0.0, Vector2(3, 3))
		Sprites.draw(f, "shadow_m", Vector2.ZERO, Color(0, 0, 0, 0.5))
		(h[0] as HeroPose).draw(f, "cheer" if (not _started and fmod(_t, 6.0) > 4.8) or (_cheer_t > 0.0 and h[0] == _helio) else "idle", h[2], Color.WHITE)
		f.draw_set_transform(Vector2.ZERO)
	if not _started and int(_t * 2.0) % 2 == 0:
		UI.center(f, "PRESS START", Vector2(213, 150), UI.WHITE)
		UI.center(f, InputManager.expand("CLICK, ENTER, SPACE OR {pad:ok}"), Vector2(213, 164), UI.SKY)
	if is_instance_valid(_choosing) and _choosing == _menu:
		UI.center(f, DIFFICULTY_NOTES[_choosing.items[_choosing.index]["label"]], Vector2(213, 205), UI.SKY)
		UI.center(f, "YOU CAN CHANGE THIS LATER UNDER OPTIONS", Vector2(213, 218), UI.DIM)
	elif _note_t > 0.0:
		UI.center(f, _note, Vector2(213, 226), UI.GOLD)
	elif not _started:
		UI.center(f, "DEMO %s" % ProjectSettings.get_setting("application/config/version"), Vector2(213, 226), UI.DIM)
