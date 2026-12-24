class_name HudLayer
extends CanvasLayer

## In-level interface: counters, banner, speech, homing reticle, boss bar, and the overlay screens
## (pause, map, results, game over).

var level: Level
var _hud: Hud
var _overlay: Control = null
var _odd := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_hud = Hud.new()
	_hud.level = level
	add_child(_hud)

## Called every step of the game. Text is slow to draw, so every second step will do; only the homing mark has to keep up.
func refresh() -> void:
	_odd = not _odd
	if _odd or level.players.any(func(p: Player) -> bool: return p.target != null):
		_hud.queue_redraw()

func queue_redraw_all() -> void:
	_hud.queue_redraw()

func show_banner(title: String, sub: String) -> void:
	_hud.banner = title
	_hud.banner_sub = sub if sub != title else ""
	_hud.banner_t = 0.0

func hint(text: String) -> void:
	_hud.hint = InputManager.expand(text)
	_hud.hint_t = 4.5

func say(text: String, entity: Entity) -> void:
	_hud.speech = text
	_hud.speaker = entity
	_hud.speech_t = 0.0

func hush(entity: Entity) -> void:
	if _hud.speaker == entity:
		_hud.speaker = null

func show_boss(b: Entity, n: String) -> void:
	_hud.boss = b
	_hud.boss_name = n
	_hud.boss_t = 0.0

# ------------------------------------------------------------------ overlays
func _open(c: Control) -> void:
	if _overlay:
		_overlay.queue_free()
	_overlay = c
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(c)
	get_tree().paused = true
	_hud.queue_redraw()
	AudioManager.duck(true)

func close() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null
	get_tree().paused = false
	AudioManager.duck(false)

func open_pause() -> void:
	if _overlay == null:
		AudioManager.play_sfx("pause")
		var p := PauseMenu.new()
		p.level = level
		p.hud = self
		_open(p)

func open_map() -> void:
	if _overlay == null:
		AudioManager.play_sfx("pause")
		var m := MapScreen.new()
		m.level = level
		m.closed.connect(close)
		_open(m)

func open_results(result: Dictionary) -> void:
	var r := ResultsScreen.new()
	r.result = result
	_open(r)
	AudioManager.duck(false)

func open_game_over() -> void:
	var g := GameOverScreen.new()
	_open(g)
	AudioManager.duck(false)
	AudioManager.play_jingle("gameover", true)
