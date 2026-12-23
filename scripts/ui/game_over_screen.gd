class_name GameOverScreen
extends Overlay

var _pose := HeroPose.new()

func build() -> void:
	dim = 0.85
	var items: Array = [{"label": "Try Again", "act": GameState.replay_level}]
	if GameState.settings["levels"] != "Easy":
		items.append({"label": "Try Again on Easy", "act": _easier})
	items.append({"label": "Leave Level", "act": GameState.leave_level})
	menu(items, 160, Vector2(213, 160))

func _easier() -> void:
	GameState.set_setting("levels", "Easy")
	GameState.save_progress()
	GameState.replay_level()

func _process(delta: float) -> void:
	super._process(delta)
	_pose.time += delta

func _draw() -> void:
	shade()
	for i in 8:
		UI.center(self, "GAME OVER"[i if i < 4 else i + 1], Vector2(165 + i * 13 + (10 if i > 3 else 0), 50 + sin(clock * 3.0 + i * 0.6) * 3.0), UI.PINK)
	draw_set_transform(Vector2(213, 130), 0.0, Vector2(2, 2))
	_pose.draw(self, "hurt", int(clock * 1.2) % 8, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
