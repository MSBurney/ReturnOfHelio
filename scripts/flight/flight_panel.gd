class_name FlightPanel
extends Overlay

## Pause, "try again" and results of a flying level.

enum Kind { PAUSE, FAILED, RESULTS }

var flight: Flight
var kind := Kind.PAUSE
var result: Dictionary = {}
var _menu: MenuList
var _shown := 0
var _dragon := LienDragon.new()

static func make(f: Flight, what: Kind, numbers: Dictionary = {}) -> FlightPanel:
	var p := FlightPanel.new()
	p.flight = f
	p.kind = what
	p.result = numbers
	return p

func build() -> void:
	match kind:
		Kind.PAUSE:
			_menu = menu([
				{"label": "Resume", "act": flight.hud.close},
				{"label": "Options", "act": _options},
				{"label": "Restart Section", "act": flight.retry},
				{"label": "Leave", "act": GameState.go.bind(GameState.TITLE)},
			], 150, Vector2(213, 90), "PAUSE")
			_menu.cancelled.connect(flight.hud.close)
		Kind.FAILED:
			dim = 0.8
			var items: Array = [{"label": "Try Again", "act": flight.retry}]
			if GameState.settings["levels"] != "Easy":
				items.append({"label": "Try Again on Easy", "act": _easier})
			items.append({"label": "Leave", "act": GameState.go.bind(GameState.TITLE)})
			_menu = menu(items, 160, Vector2(213, 150))
		Kind.RESULTS:
			dim = 0.75

func _easier() -> void:
	GameState.set_setting("levels", "Easy")
	GameState.save_progress()
	for h in flight.heroes:
		h.max_hp = int(GameState.rule("hearts"))
	flight.retry()

func _process(delta: float) -> void:
	super._process(delta)
	_dragon.follow(Vector2(sin(clock * 1.3) * 1.2, cos(clock * 0.9) * 0.6), Vector2(-9, 9), delta)
	if kind != Kind.RESULTS:
		return
	var n := clampi(int((clock - 0.3) / 0.35), 0, 5)
	if n > _shown:
		_shown = n
		AudioManager.play_sfx("tally")
	if _shown >= 5 and _menu == null:
		_menu = menu([
			{"label": "Continue", "act": func() -> void: GameState.play_story(flight.end_scene(), GameState.TITLE)},
			{"label": "Fly Again", "act": GameState.play_flight.bind(GameState.flight)},
		], 120, Vector2(213, 184))

func _unhandled_input(event: InputEvent) -> void:
	if kind == Kind.PAUSE and event.is_action_pressed("pause") and _menu.visible:
		get_viewport().set_input_as_handled()
		flight.hud.close()
	elif kind == Kind.RESULTS and event.is_action_pressed("ui_accept"):
		clock = 10.0

func _options() -> void:
	_menu.visible = false
	var o := OptionsPanel.new()
	o.closed.connect(func() -> void:
		o.queue_free()
		_menu.visible = true)
	add_child(o)

func _draw() -> void:
	shade()
	match kind:
		Kind.PAUSE:
			UI.center(self, str(flight.info["title"]).to_upper(), Vector2(213, 52), UI.GOLD)
			UI.center(self, "COINS %d   SCORE %d" % [flight.coins, flight.score], Vector2(213, 186))
		Kind.FAILED:
			UI.center(self, "SPLASHDOWN!", Vector2(213, 60), UI.PINK)
			UI.center(self, "YOU START AGAIN FROM %s" % ("THE BOSS" if flight.boss else "THIS SECTION"), Vector2(213, 76), UI.SKY)
			draw_set_transform(Vector2(213, 120), 0.0, Vector2(2, 2))
			_dragon.draw(self, Vector3.ZERO, 7, 0, 1.0, true, true)
			draw_set_transform(Vector2.ZERO)
		Kind.RESULTS:
			UI.window(self, Rect2(93, 22, 240, 156), 3)
			UI.center(self, "FLIGHT COMPLETE!", Vector2(213, 32), UI.GOLD)
			UI.center(self, str(result["title"]).to_upper(), Vector2(213, 46), UI.SKY)
			draw_set_transform(Vector2(162, 116))
			_dragon.draw(self, Vector3.ZERO, 2, 0, 1.0, false, true)
			draw_set_transform(Vector2.ZERO)
			var rows := [["TIME", UI.time_text(result["time"])], ["COINS", str(result["coins"])], ["DEMONS BEATEN", str(result["downed"])], ["HITS TAKEN", str(result["hits"])], ["SCORE", str(result["score"])]]
			for i in rows.size():
				if _shown > i:
					UI.text(self, rows[i][0], Vector2(184, 70 + i * 18), UI.WHITE)
					UI.right(self, rows[i][1], Vector2(320, 70 + i * 18), UI.GOLD)
