class_name PauseMenu
extends Overlay

var level: Level
var hud: HudLayer
var _menu: MenuList

func build() -> void:
	_menu = menu([
		{"label": "Resume", "act": hud.close},
		{"label": "Map", "act": func() -> void:
			hud.close()
			hud.open_map()},
		{"label": "How to Play", "act": _help},
		{"label": "Player 2 Joins" if level.players.size() == 1 else "Player 2 Leaves", "act": func() -> void:
			hud.close()
			level.toggle_co_op()},
		{"label": "Options", "act": _options},
		{"label": "Restart Level", "act": func() -> void: _ask("Restart from the beginning?", level.restart), "off": level.playtest},
		{"label": "Back to Editor" if level.playtest else "Leave Level", "act": func() -> void:
			if level.playtest:
				hud.close()
				level.playtest_ended.emit("stopped")
			else:
				_ask("Leave? Progress in this level is lost.", GameState.leave_level)},
	], 150, Vector2(213, 70), "PAUSE")
	_menu.cancelled.connect(hud.close)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _menu.visible:
		get_viewport().set_input_as_handled()
		hud.close()

func _help() -> void:
	_menu.visible = false
	var h := HowToPlay.make(HowToPlay.Page.LEVELS)
	h.closed.connect(func() -> void:
		h.queue_free()
		_menu.visible = true)
	add_child(h)

func _options() -> void:
	_menu.visible = false
	var o := OptionsPanel.new()
	o.closed.connect(func() -> void:
		o.queue_free()
		_menu.visible = true)
	add_child(o)

func _ask(question: String, yes: Callable) -> void:
	_menu.visible = false
	var m := menu([{"label": "No", "act": _back}, {"label": "Yes", "act": yes}], maxf(UI.width(question) + 30, 120), Vector2(213, 92), question)
	m.cancelled.connect(_back)
	_ask_menu = m

var _ask_menu: MenuList
func _back() -> void:
	_ask_menu.queue_free()
	_menu.visible = true

func _draw() -> void:
	shade()
	UI.center(self, level.data.title, Vector2(213, 34), UI.GOLD)
	if level.room.title != "" and level.room.title != level.data.title:
		UI.center(self, level.room.title, Vector2(213, 47), UI.SKY)
	UI.center(self, "%s   COINS %d/%d   SCORE %d" % [UI.time_text(level.time), level.coins, level.coins_total, level.score], Vector2(213, 202))
	UI.center(self, InputManager.expand("{ok}: CHOOSE     {back}: BACK"), Vector2(213, 222), UI.DIM)
