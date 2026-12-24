class_name HowToPlay
extends Overlay

## All controls side by side: keyboard, mouse and gamepad. One page each for levels, battles and flying.
## Key names follow the player's own settings, button names follow the gamepad (see InputManager.expand).

signal closed

enum Page { LEVELS, BATTLES, FLYING }

const TITLES := ["LEVELS AND MAP", "BATTLES AND MENUS", "FLYING"]
const COLUMNS := [["LEFT KEYS", "RIGHT KEYS", "GAMEPAD"], ["KEYBOARD", "MOUSE", "GAMEPAD"], ["LEFT KEYS", "RIGHT KEYS", "GAMEPAD"]]
const ROWS := [
	[
		["RUN", "{keys:move:1}", "{keys:move:2}", "{pad:stick} {pad:dpad}"],
		["JUMP", "{keys:jump:1}{solo: SPACE}", "{keys:jump:2}", "{pad:jump}", "AGAIN IN THE AIR: DOUBLE JUMP, OR HOME IN ON AN ENEMY"],
		["PUNCH", "{keys:attack:1}", "{keys:attack:2}", "{pad:attack} {pad:back}", "HOLD AND LET GO: CHARGED BLAST"],
		["DASH", "{keys:dash:1}{solo: SHIFT}", "{keys:dash:2}", "{pad:dash} {pad:dash2}", "ALSO ONCE IN THE AIR"],
		["ROOM MAP", "TAB  M", "", "{pad:map}"],
		["PAUSE", "ESC  P", "", "{pad:pause}"],
		["SECOND PLAYER", "F2", "", "", "JOINS OR LEAVES. WITH A GAMEPAD: IN THE PAUSE MENU"],
	],
	[
		["MOVE THE CURSOR", "WASD  ←↑↓→", "POINT", "{pad:stick} {pad:dpad}"],
		["CHOOSE", "ENTER  J  Z", "LEFT CLICK", "{pad:ok}"],
		["GO BACK", "ESC  K  X", "RIGHT CLICK", "{pad:back}"],
		["BATTLE MENU", "ESC  K  X", "RIGHT CLICK", "{pad:back}", "HINT, UNDO, END TURN. ONLY WHILE NO UNIT IS PICKED"],
		["OTHER UNIT", "Q  E", "", "{pad:prev} {pad:next}"],
		["MAP VIEW", "M", "", "{pad:view}", "THE WHOLE FIELD FROM ABOVE. PLAY THERE TOO"],
		["FASTER ENEMY TURN", "HOLD J", "", "HOLD {pad:ok}"],
	],
	[
		["FLY", "{keys:move:1}", "{keys:move:2}", "{pad:stick} {pad:dpad}"],
		["SHOOT", "{keys:attack:1}", "{keys:attack:2}", "{pad:attack} {pad:back}", "HOLD TO KEEP SHOOTING"],
		["DODGE", "{keys:dash:1}{solo: SHIFT}", "{keys:dash:2}", "{pad:dash} {pad:dash2}", "EVEN THROUGH SHOTS"],
		["BIG WAVE", "{keys:jump:1}{solo: SPACE}", "{keys:jump:2}", "{pad:jump}", "WHEN THE BLUE BAR IS FULL"],
		["PAUSE", "ESC  P", "", "{pad:pause}"],
		["SECOND PLAYER", "F2", "", "", "JOINS OR LEAVES. WITH A GAMEPAD: IN THE PAUSE MENU"],
	],
]
const X := [28.0, 156.0, 240.0, 330.0]

var page := Page.LEVELS
var _stick := StickSteps.new()

static func make(first: Page) -> HowToPlay:
	var h := HowToPlay.new()
	h.page = first
	return h

func build() -> void:
	dim = 0.8
	_stick.hold(StickSteps.pad())

func _process(delta: float) -> void:
	super._process(delta)
	_turn(_stick.step(StickSteps.pad(), delta).x)

func _turn(d: int) -> void:
	if d != 0:
		page = posmod(page + d, TITLES.size()) as Page
		AudioManager.play_sfx("ui_move")

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventJoypadMotion or TransitionManager.busy():
		return
	var click := event is InputEventMouseButton and event.is_pressed()
	if event.is_action_pressed("ui_left"):
		_turn(-1)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept") or (click and event.button_index == MOUSE_BUTTON_LEFT):
		_turn(1)
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") or (click and event.button_index == MOUSE_BUTTON_RIGHT):
		AudioManager.play_sfx("ui_cancel")
		closed.emit()
	else:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()

func _draw() -> void:
	shade()
	UI.window(self, Rect2(13, 8, 400, 206), 0)
	UI.center(self, "← %s →" % TITLES[page], Vector2(213, 16), UI.GOLD)
	for i in 3:
		UI.text(self, COLUMNS[page][i], Vector2(X[i + 1], 32), UI.SKY)
	draw_rect(Rect2(24, 43, 378, 1), UI.SKY)
	var y := 49.0
	for r: Array in ROWS[page]:
		UI.text(self, r[0], Vector2(X[0], y), UI.GOLD)
		for i in 3:
			UI.text(self, InputManager.expand(r[i + 1]), Vector2(X[i + 1], y))
		if r.size() > 4:
			UI.text(self, r[4], Vector2(X[0] + 10, y + 11), UI.GREEN)
			y += 10
		y += 14
	if page != Page.BATTLES:
		UI.center(self, "ALONE: ALL KEYS AND ANY GAMEPAD.", Vector2(213, 188), UI.SKY)
		UI.center(self, "TWO: LEFT KEYS OR GAMEPAD 1, RIGHT KEYS OR GAMEPAD 2.", Vector2(213, 199), UI.SKY)
	else:
		UI.center(self, "TWO PLAYERS TAKE TURNS. BOTH CAN USE EVERYTHING.", Vector2(213, 199), UI.SKY)
	UI.center(self, InputManager.expand("←→ / {pad:dpad}: OTHER PAGES     {back}: CLOSE"), Vector2(213, 224), UI.WHITE)
