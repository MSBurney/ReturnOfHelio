class_name FlightHud
extends CanvasLayer

## Hearts, gauge, radio chatter and the panels of a flying level.

const NAMES := {"lien": "Lien", "happyday": "Happyday", "bub": "Buzzlebub"}
const PORTRAITS := {"lien": ["lien_head_1", "lien_blink_1"], "happyday": ["happyday_fly_1", "happyday_fly_1"], "bub": ["bub_1", "bub_open_1"]}

const TALK := Rect2(206, 181, 216, 55)       ## the corner the way never leads through

class Screen extends Control:
	var hud: FlightHud
	func _draw() -> void:
		hud.paint(self)

var flight: Flight
var boss: Buzzlebub = null
var wave := 99.0                ## seconds since a big wave
var _boss_name := ""
var _screen := Screen.new()
var _panel: Overlay = null
var _t := 0.0
var _banner: Array = ["", ""]
var _banner_t := 99.0
var _note := ""
var _note_t := 0.0
var _lines: Array = []
var _line_t := 0.0
var _boss_t := 0.0

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_screen.hud = self
	_screen.size = UI.SCREEN
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)

func _process(delta: float) -> void:
	if not get_tree().paused:
		_t += delta
		wave += delta
		_banner_t += delta
		_boss_t += delta
		_note_t = maxf(_note_t - delta, 0.0)
		if not _lines.is_empty():
			var was := int(_line_t * 45.0)
			_line_t += delta
			var text: String = _lines[0][1]
			if int(_line_t * 45.0) / 3 != was / 3 and was < text.length():
				AudioManager.play_sfx("text", -14.0)
			if _line_t > 1.9 + text.length() / 22.0:       # time to read it while flying
				_lines.pop_front()
				_line_t = 0.0
	_screen.queue_redraw()

func banner(title: String, sub: String) -> void:
	_banner = [title.to_upper(), sub.to_upper()]
	_banner_t = 0.0

func note(text: String, seconds: float = 2.5) -> void:
	_note = text.to_upper()
	_note_t = seconds

func talk(lines: Array) -> void:
	_lines = []
	for l: Array in lines:                   # long lines go on in the next box
		var rows := UI.wrap(str(l[1]).to_upper(), TALK.size.x - 46.0)
		for i in range(0, rows.size(), 3):
			_lines.append([l[0], "\n".join(rows.slice(i, i + 3))])
	_line_t = 0.0

func show_boss(b: Buzzlebub, title: String) -> void:
	boss = b
	_boss_name = title
	_boss_t = 0.0

# ------------------------------------------------------------------ panels
func _open(p: Overlay) -> void:
	close()
	_panel = p
	add_child(p)
	get_tree().paused = true
	AudioManager.duck(true)

func close() -> void:
	if _panel:
		_panel.queue_free()
		_panel = null
	get_tree().paused = false
	AudioManager.duck(false)

func open_pause() -> void:
	if _panel == null:
		AudioManager.play_sfx("pause")
		_open(FlightPanel.make(flight, FlightPanel.Kind.PAUSE))

func open_failed() -> void:
	_open(FlightPanel.make(flight, FlightPanel.Kind.FAILED))

func open_results(result: Dictionary) -> void:
	_open(FlightPanel.make(flight, FlightPanel.Kind.RESULTS, result))
	AudioManager.duck(false)
	AudioManager.play_jingle("clear", true)

# ------------------------------------------------------------------ drawing
func paint(c: Control) -> void:
	if wave < 0.35 and not GameState.reduced_flashes():
		c.draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), Color(0.64, 0.9, 1.0, 0.5 * (1.0 - wave / 0.35)))
	_clouds(c)
	for h in flight.heroes:
		_hero(c, h, 6 + (h.player_id - 1) * 22)
	Sprites.draw_icon(c, "coin_%d" % (int(_t * 9.0) % 6), Rect2(408, 4, 12, 13))
	UI.right(c, str(flight.coins), Vector2(404, 7))
	UI.right(c, str(flight.score), Vector2(420, 20))
	for h in flight.heroes:
		if h.aim and is_instance_valid(h.aim) and not h.aim.gone and not h.is_down():
			var k := 1.0 + 0.2 * absf(sin(_t * 9.0))
			Sprites.draw(c, "reticle", (UI.SCREEN * 0.5 + Flight.to_screen(h.aim.spot) - Vector2(0, h.aim.up + (12.0 if h.aim.grounded else 0.0))).round(), Color.WHITE, Vector2(k, k))
	if boss and is_instance_valid(boss):
		_boss(c)
	elif not flight.finished:
		_way(c)
	if _panel:
		return
	if not _lines.is_empty():
		_talk(c)
	if _note_t > 0.0:
		UI.center(c, _note, Vector2(213, 48), UI.GOLD if int(_t * 6.0) % 3 > 0 else UI.WHITE)
	if _banner_t < 3.0:
		var y := 62.0
		var k := clampf(_banner_t / 0.25, 0.0, 1.0) * clampf((3.0 - _banner_t) / 0.25, 0.0, 1.0)
		c.draw_rect(Rect2(0, y - 1, 426 * k, 36), Color.BLACK)
		c.draw_rect(Rect2(426 * (1 - k), y, 426 * k, 1), UI.GOLD)
		c.draw_rect(Rect2(0, y + 33, 426 * k, 1), UI.GOLD)
		if k >= 1.0:
			UI.center(c, _banner[0], Vector2(213, y + (6 if _banner[1] != "" else 13)), UI.GOLD)
			UI.center(c, _banner[1], Vector2(213, y + 19), UI.SKY)

func _hero(c: Control, h: FlightHero, y: float) -> void:
	Sprites.draw_icon(c, "lien_head_1" if h.dragon else "happyday_fly_1", Rect2(3, y - 4, 20, 20))
	if h.is_down():
		UI.text(c, "BACK IN %d" % ceili(h.down), Vector2(26, y + 1), UI.PINK)
		return
	for i in h.max_hp:
		if i < h.hp:
			Sprites.draw_icon(c, "heart", Rect2(25 + i * 12, y - (1 if h.hp == 1 and int(_t * 6.0) % 2 == 0 else 0), 11, 10))
		else:
			UI.text(c, "♥", Vector2(26 + i * 12, y + 1), Color("3c3c3c"))
	var full := h.gauge >= FlightHero.GAUGE
	c.draw_rect(Rect2(25, y + 11, 62, 5), Color.BLACK)
	c.draw_rect(Rect2(26, y + 12, 60.0 * h.gauge / FlightHero.GAUGE, 3), (UI.WHITE if int(_t * 8.0) % 2 == 0 else UI.SKY) if full else Color("3cbcfc"))
	for i in h.power:
		Sprites.draw_icon(c, "orb_power", Rect2(90 + i * 9, y + 8, 10, 10))

## How much of the section is left.
func _way(c: Control) -> void:
	var s: Dictionary = flight.info["sections"][flight.section]
	var k := clampf(flight.dist / float(s["length"]), 0.0, 1.0)
	c.draw_rect(Rect2(162, 8, 102, 5), Color.BLACK)
	c.draw_rect(Rect2(163, 9, 100, 3), Color("3c3c3c"))
	c.draw_rect(Rect2(163, 9, 100 * k, 3), UI.SKY)
	Sprites.draw_icon(c, "lien_head_2", Rect2(155 + 100 * k, 2, 16, 16))

func _boss(c: Control) -> void:
	var full := float(Buzzlebub.FULL)
	UI.center(c, _boss_name, Vector2(213, 4), UI.PINK)
	c.draw_rect(Rect2(131, 15, 164, 8), Color.BLACK)
	c.draw_rect(Rect2(132, 16, 162, 6), UI.WHITE)
	c.draw_rect(Rect2(133, 17, 160, 4), Color.BLACK)
	c.draw_rect(Rect2(133, 17, 160.0 * minf(boss.hp / full, _boss_t / 1.5), 4), UI.GREEN if boss.hp > full * 0.5 else Color("f83800"))

func _talk(c: Control) -> void:
	var who: String = _lines[0][0]
	var text: String = _lines[0][1]
	UI.window(c, TALK, 1)
	var frame := Rect2(TALK.position + Vector2(6, 11), Vector2(32, 34))
	c.draw_rect(frame, Color("0000bc"))
	var talking := _line_t * 45.0 < text.length()
	var n: String = PORTRAITS[who][1 if talking and int(_t * 7.0) % 2 == 0 else 0]
	var from := Sprites.region(n)
	var art := Rect2(frame.get_center() - (from.size * 0.5).round(), from.size)
	if who == "happyday":
		art.position.y = frame.position.y - 1.0            # her face, not her basket
	if from.size.x < 20.0:
		art = Rect2(frame.get_center() - from.size * 0.75, from.size * 1.5)
	var seen := art.intersection(frame)
	var zoom := art.size.x / from.size.x
	c.draw_texture_rect_region(Sprites.texture(), seen, Rect2(from.position + (seen.position - art.position) / zoom, seen.size / zoom))
	UI.text(c, NAMES[who].to_upper(), TALK.position + Vector2(43, 6), UI.GOLD)
	var left := int(_line_t * 45.0)
	var lines := text.split("\n")
	for i in lines.size():
		UI.text(c, lines[i].left(maxi(left, 0)), TALK.position + Vector2(43, 17 + i * 11), UI.WHITE, false)
		left -= lines[i].length() + 1

## Between two sections the way leads through a cloud.
func _clouds(c: Control) -> void:
	if flight.cloud <= 0.0:
		return
	var white := Color("fcfcfc")
	for i in 12:
		var k := flight.cloud * 1.5 - (i % 4) * 0.13
		if k > 0.0:
			var at := Vector2(20 + (i * 97) % 400, 10 + (i * 61) % 230)
			Sprites.draw(c, "cloud_%d" % (i % 2), at + Vector2(-60, 30) * (1.0 - k), Color.WHITE, Vector2.ONE * (1.0 + k * 3.0))
	if flight.cloud > 0.72:
		c.draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), Color(white, (flight.cloud - 0.72) / 0.28))
