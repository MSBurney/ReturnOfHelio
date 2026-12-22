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
		{"label": "Options", "act": _options},
		{"label": "Restart Level", "act": func() -> void: _ask("Restart from the beginning?", level.restart), "off": level.playtest},
		{"label": "Back to Editor" if level.playtest else "Leave Level", "act": func() -> void:
			if level.playtest:
				hud.close()
				level.playtest_ended.emit("stopped")
			else:
				_ask("Leave? Progress in this level is lost.", GameState.leave_level)},
	], 150, Vector2(213, 78), "PAUSE")
	_menu.cancelled.connect(hud.close)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _menu.visible:
		get_viewport().set_input_as_handled()
		hud.close()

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
	UI.center(self, level.data.title, Vector2(213, 40), UI.GOLD)
	if level.room.title != "" and level.room.title != level.data.title:
		UI.center(self, level.room.title, Vector2(213, 53), UI.SKY)
	UI.center(self, "%s   COINS %d/%d   SCORE %d" % [UI.time_text(level.time), level.coins, level.coins_total, level.score], Vector2(213, 196))
