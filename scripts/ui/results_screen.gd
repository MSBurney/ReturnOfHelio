class_name ResultsScreen
extends Overlay

var result: Dictionary
var _pose := HeroPose.new()
var _menu: MenuList
var _shown := 0

func build() -> void:
	dim = 0.75

func _process(delta: float) -> void:
	super._process(delta)
	_pose.time += delta
	var n := clampi(int((clock - 0.3) / 0.35), 0, 5)
	if n > _shown:
		_shown = n
		AudioManager.play_sfx("tally")
	if _shown >= 5 and _menu == null:
		_menu = menu([
			{"label": "Continue", "act": GameState.leave_level},
			{"label": "Play Again", "act": GameState.replay_level},
		], 120, Vector2(213, 184))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		clock = 10.0

func _draw() -> void:
	shade()
	var secret: bool = result["exit"] == "secret"
	UI.window(self, Rect2(93, 22, 240, 156), 2 if not secret else 3)
	UI.center(self, "SECRET EXIT FOUND!" if secret else "LEVEL CLEAR!", Vector2(213, 32), UI.GOLD)
	UI.center(self, result["title"], Vector2(213, 46), UI.SKY)
	draw_set_transform(Vector2(135, 128), 0.0, Vector2(2, 2))
	_pose.draw(self, "cheer", 1 if int(clock * 1.5) % 4 != 3 else 0, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	var rows := [["TIME", UI.time_text(result["time"])], ["COINS", "%d/%d" % [result["coins"], result["coins_total"]]], ["LIVES LOST", str(result["deaths"])], ["SCORE", str(result["score"])]]
	for i in rows.size():
		if _shown > i:
			UI.text(self, rows[i][0], Vector2(180, 66 + i * 15), UI.WHITE)
			UI.right(self, rows[i][1], Vector2(318, 66 + i * 15), UI.GOLD)
	if _shown >= 5:
		UI.text(self, "RELICS", Vector2(180, 130), UI.WHITE)
		for i in 3:
			if result["relics"][i]:
				Sprites.draw_icon(self, "relic_%d" % (int(clock * 8.0 + i) % 6), Rect2(262 + i * 19, 126, 16, 16))
			else:
				UI.text(self, "-", Vector2(266 + i * 19, 130), UI.DIM)
	if secret and _shown >= 5 and int(clock * 3.0) % 2 == 0:
		UI.center(self, "A NEW PATH OPENS ON THE MAP", Vector2(213, 156), UI.GREEN)
