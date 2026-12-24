class_name Hud
extends Control

var level: Level
var banner := ""
var banner_sub := ""
var banner_t := 99.0
var hint := ""
var hint_t := 0.0
var speech := ""
var speaker: Entity = null
var speech_t := 0.0
var boss: Entity = null
var boss_name := ""
var boss_t := 0.0
var _t := 0.0
var _coin_pop := 0.0
var _last_coins := 0

func _ready() -> void:
	size = UI.SCREEN
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_t += delta
	banner_t += delta
	speech_t += delta
	boss_t += delta
	hint_t = maxf(hint_t - delta, 0.0)
	_coin_pop = maxf(_coin_pop - delta, 0.0)
	if level.coins != _last_coins:
		_last_coins = level.coins
		_coin_pop = 0.1

func _draw() -> void:
	if level == null or level.data == null:
		return
	_reticles()
	for i in level.players.size():
		_hero(level.players[i], 6 + i * 16)
	_counters()
	if boss and is_instance_valid(boss):
		_boss()
	if level.finished or get_tree().paused:      # the menu has its own text down there
		pass
	elif speaker and is_instance_valid(speaker):
		_speech()
	elif hint_t > 0.0:
		var lines := UI.wrap(hint, 330)
		for i in lines.size():
			UI.center(self, lines[i], Vector2(213, 214 - (lines.size() - 1) * 5 + i * 11), UI.SKY)
	if banner_t < 3.0:
		_banner()
	if level.chain >= 2:
		UI.right(self, "CHAIN ×%d" % level.chain, Vector2(420, 44), UI.GOLD if int(_t * 10.0) % 2 == 0 else UI.WHITE)

func _hero(p: Player, y: float) -> void:
	Sprites.draw_icon(self, "%s_%s_head_1" % [p.pose.who, p.form], Rect2(3, y - 5, 20, 18))
	for i in p.max_hp:
		if i < p.hp:
			var beat := p.hp == 1 and int(_t * 6.0) % 2 == 0
			Sprites.draw_icon(self, "heart", Rect2(25 + i * 12, y - (1 if beat else 0), 11, 10))
		else:
			UI.text(self, "♥", Vector2(26 + i * 12, y + 1), Color("3c3c3c"))
	var x := 25.0 + p.max_hp * 12 + 4
	if p.player_id == 1:
		if level.playtest:
			UI.text(self, "TEST", Vector2(x, y + 1), UI.GREEN)
		elif GameState.rule("lives"):
			UI.text(self, "×%d" % GameState.lives, Vector2(x, y + 1))
		x += 28
	for boost: Array in [[p.star_time, 9.0, UI.GOLD], [p.speed_time, 12.0, UI.PINK]]:
		if boost[0] > 0.0:
			draw_rect(Rect2(x - 1, y + 2, 32, 5), Color.BLACK)
			draw_rect(Rect2(x, y + 3, 30.0 * boost[0] / boost[1], 3), boost[2])
			x += 36
	if p.in_water and p.sink > 0.0 and p.form != "phocid":
		var s := IsoUtils.world_to_screen(p.world_pos) - level.camera.position + UI.SCREEN * 0.5
		var left := 1.0 - p.sink / float(GameState.rule("breath"))
		draw_rect(Rect2(s.x - 11, s.y + 5, 22, 4), Color.BLACK)
		draw_rect(Rect2(s.x - 10, s.y + 6, 20 * left, 2), UI.SKY if left > 0.35 else UI.PINK)

func _counters() -> void:
	Sprites.draw_icon(self, "coin_%d" % (int(_t * 9.0) % 6), Rect2(408, 4, 12, 13))
	UI.right(self, str(level.coins), Vector2(404, 7 - (2 if _coin_pop > 0.0 else 0)))
	var x := 418
	for i in range(2, -1, -1):
		if _relics_in(level.data) > 0:
			if level.relics[i]:
				Sprites.draw_icon(self, "relic_0", Rect2(x - 10, 18, 11, 12))
			else:
				draw_rect(Rect2(x - 7, 22, 5, 5), Color.BLACK)
				draw_rect(Rect2(x - 6, 23, 3, 3), Color("7c7c7c"))
			x -= 13
	for i in mini(level.keys, 5):
		Sprites.draw_icon(self, "key_0", Rect2(x - 12, 18, 12, 12))
		x -= 13
	if GameState.settings["show_timer"]:
		UI.right(self, UI.time_text(level.time), Vector2(420, 33), UI.WHITE)

var _counted: LevelData = null
var _relic_count := 0

func _relics_in(data: LevelData) -> int:
	if data != _counted:
		_counted = data
		_relic_count = data.count("relic")
	return _relic_count

func _reticles() -> void:
	for p in level.players:
		if p.target and is_instance_valid(p.target) and not p.is_dead:
			var at := IsoUtils.world_to_screen(p.target.aim_point()) - level.camera.position + UI.SCREEN * 0.5
			draw_set_transform(at.round(), 0.0, Vector2.ONE)
			var k := 1.0 + 0.25 * absf(sin(_t * 9.0))
			Sprites.draw(self, "reticle", Vector2.ZERO, Color.WHITE, Vector2(k, k))
			draw_set_transform(Vector2.ZERO)

func _speech() -> void:
	var lines := UI.wrap(speech, 300)
	var w := 0.0
	for l in lines:
		w = maxf(w, UI.width(l))
	var r := Rect2(213 - w * 0.5 - 12, 228 - lines.size() * 11 - 14, w + 24, lines.size() * 11 + 14)
	UI.window(self, r, 1)
	var left := int(speech_t * 50.0)
	for i in lines.size():
		UI.text(self, lines[i].left(maxi(left, 0)), r.position + Vector2(12, 8 + i * 11), UI.WHITE, false)
		left -= lines[i].length()

func _boss() -> void:
	var full: float = KingRibbit.MAX_HP
	var hp := float((boss as Enemy).hp)
	var shown := minf(hp, boss_t * full)
	UI.center(self, boss_name, Vector2(213, 206), UI.PINK)
	draw_rect(Rect2(131, 217, 164, 10), Color.BLACK)
	draw_rect(Rect2(132, 218, 162, 8), UI.WHITE)
	draw_rect(Rect2(133, 219, 160, 6), Color.BLACK)
	for i in int(full):
		if i < shown:
			draw_rect(Rect2(134 + i * 17.7, 220, 16, 4), Color("f83800") if hp <= 3 else (UI.GOLD if hp <= 6 else UI.GREEN))

func _banner() -> void:
	var k := clampf(banner_t / 0.25, 0.0, 1.0) * clampf((3.0 - banner_t) / 0.25, 0.0, 1.0)
	var big := banner != ""
	var hgt := 34.0 if big and banner_sub != "" else 20.0
	var y := 62.0
	draw_rect(Rect2(0, y - 1, 426 * k, hgt + 2), Color.BLACK)
	draw_rect(Rect2(426 * (1 - k), y, 426 * k, 1), UI.GOLD)
	draw_rect(Rect2(0, y + hgt - 1, 426 * k, 1), UI.GOLD)
	if k < 1.0:
		return
	if big:
		UI.center(self, banner, Vector2(213, y + 6), UI.GOLD)
		if banner_sub != "":
			UI.center(self, banner_sub, Vector2(213, y + 19), UI.SKY)
	else:
		UI.center(self, banner_sub, Vector2(213, y + 6), UI.SKY)
