class_name DemoComplete
extends Control

## Shown once every level has been finished: totals, a curtain call, then credits.

const CREDITS := [
	["RETURN OF HELIO", 1], ["DEMO", 2], ["", 0],
	["CAST", 1], ["HELIO", 0], ["ANIGI", 0], ["NIBBLER   HOPPER   BUZZFLY", 0], ["SPITTER   SPIKEBACK", 0], ["SHIELD KNIGHT", 0], ["BUZZLEBUB", 0], ["KING RIBBIT", 0], ["LORD TEMPURA", 0], ["LIEN", 0], ["GAUNT, GRAPPLE AND HAPPYDAY", 0], ["DRAGONS, ANGELS AND DEMONS", 0], ["", 0],
	["LEVELS", 1], ["OMOA SKIES", 0], ["HIGUERA HILLS", 0], ["COPPERLINE MINE", 0], ["FROSTBELL PEAKS", 0], ["TEMPURA KEEP", 0], ["", 0],
	["MADE WITH GODOT ENGINE", 2], ["", 0], ["", 0],
	["THE LEVEL EDITOR IS ON THE TITLE SCREEN.", 0], ["BUILD SOMETHING!", 0], ["", 0], ["", 0], ["THANK YOU FOR PLAYING!", 1],
]
## Extra lines: how to find the secret character, or her place in the cast once found.
const HINT := [["SOMEONE ELSE WANTS TO PLAY...", 2], ["ON THE TITLE SCREEN, WITH KEYS OR A GAMEPAD, PRESS", 0], ["↑ ↑ ↓ ↓ ← → ← → B A", 1], ["", 0], ["", 0]]
const PARADE := ["helio", "anigi", "nibbler", "hopper", "buzzfly", "spikeback"]

var _t := 0.0
var _credits: Array = CREDITS.duplicate()
var _parade: Array = PARADE.duplicate()
var _poses: Array[HeroPose] = []
var _bg: Texture2D = load("res://assets/gfx/bg_stars.png")
var _best := 0.0
var _coins := 0
var _coins_all := 0
var _secrets := 0
var _secrets_all := 0

func _ready() -> void:
	var heroes := ["helio", "anigi"]
	if GameState.secret_hero:
		heroes.append("vixen")
		_parade.insert(2, "vixen")
		_credits.insert(6, [GameState.SECRET_HERO_NAME.to_upper(), 0])
	else:
		for i in HINT.size():
			_credits.insert(_credits.size() - 1, HINT[i])
	for w: String in heroes:
		var p := HeroPose.new()
		p.who = w
		_poses.append(p)
	for e: Dictionary in GameState.campaign:
		var r := GameState.record(e["id"])
		_best += r.get("time", 0.0)
		_coins += r.get("coins", 0)
		_coins_all += r.get("coins_total", 0)
		_secrets += 1 if r.get("secret", false) else 0
		_secrets_all += 1 if str(e.get("secret_next", "")) != "" else 0
	AudioManager.play_music("credits")

func _process(delta: float) -> void:
	_t += delta * (4.0 if Input.is_action_pressed("ui_down") else 1.0)
	for p in _poses:
		p.time += delta
		p.stride += delta * 16.0
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if _t > 1.5 and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")):
		if _t < 9.0:
			_t = 9.0
		else:
			GameState.go(GameState.TITLE)

func _draw() -> void:
	var o := fmod(_t * 12.0, 64.0)
	for y in range(-1, 5):
		for x in range(-1, 8):
			draw_texture_rect_region(_bg, Rect2(x * 64 + o, y * 64 + o * 0.5, 64, 64), Rect2(0, 0, 64, 64))
	if _t < 9.0:
		UI.window(self, Rect2(73, 28, 280, 150), 2)
		UI.center(self, "DEMO COMPLETE!", Vector2(213, 40), UI.GOLD)
		UI.center(self, "THE WATER FLOWS THROUGH THE ISLES AGAIN", Vector2(213, 56), UI.SKY)
		var rows := [["BEST TIMES TOTAL", UI.time_text(_best)], ["SUN COINS", "%d/%d" % [_coins, _coins_all]], ["RELICS", "%d/%d" % [GameState.total_relics(), GameState.campaign.size() * 3]], ["SECRET EXITS", "%d/%d" % [_secrets, _secrets_all]]]
		for i in rows.size():
			if _t > 0.8 + i * 0.4:
				UI.text(self, rows[i][0], Vector2(98, 80 + i * 17))
				UI.right(self, rows[i][1], Vector2(328, 80 + i * 17), UI.GOLD)
		if _t > 3.0:
			var all: bool = GameState.total_relics() == GameState.campaign.size() * 3 and _secrets == _secrets_all
			UI.center(self, "EVERYTHING FOUND. YOU ARE A STAR!" if all else "THERE ARE STILL SECRETS OUT THERE...", Vector2(213, 156), UI.GREEN if all else UI.PINK)
	else:
		var y := 250.0 - (_t - 9.0) * 22.0
		y = maxf(y, 110.0 - (_credits.size() - 1) * 16.0)
		for i in _credits.size():
			var ly := y + i * 16.0
			if ly > -10 and ly < 168:
				UI.center(self, _credits[i][0], Vector2(213, ly), [UI.WHITE, UI.GOLD, UI.SKY][_credits[i][1]])
	draw_rect(Rect2(0, 196, 426, 44), Color.BLACK)
	draw_rect(Rect2(0, 196, 426, 1), UI.GOLD)
	for i in _parade.size():
		var x := fmod(_t * 34.0 + i * minf(74.0, 480.0 / _parade.size()), 480.0) - 26.0
		draw_set_transform(Vector2(x, 232).round(), 0.0, Vector2(1, 1))
		if i < _poses.size():
			_poses[i].draw(self, "walk", 2, Color.WHITE, 1.0)
		else:
			var hop := absf(sin(_t * 6.0 + i)) * (9.0 if _parade[i] == "hopper" else 3.0)
			Sprites.draw(self, "%s_2" % _parade[i], Vector2(0, -9.0 - hop - (10.0 if _parade[i] == "buzzfly" else 0.0)))
		draw_set_transform(Vector2.ZERO)
	if _t > 9.0 and int(_t * 2.0) % 2 == 0:
		UI.center(self, InputManager.expand("{ok}: TITLE"), Vector2(213, 184), UI.DIM)
