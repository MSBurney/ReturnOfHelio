class_name WorldMap
extends Node2D

## Level select: a small island you walk around. The island is an ordinary room (data/world_map.json),
## the stops and the paths between them come from data/campaign.json.

const MAP_FILE := "res://data/world_map.json"
const SPEED := 9.0
const HOP_TIME := 0.65
const HOP_HEIGHT := 24.0
const PATROL_SPEED := 2.6

var _room: RoomData
var _terrain: Terrain
var _camera: Camera2D
var _hero: Walker
var _lien: Companion = null
var _front: Overlay
var _menu: Control
var _edges: Array[Dictionary] = []     ## {"a", "b", "cells"}
var _walk: Array = []
var _arrive := ""
var _origin := ""
var _behind: Array = []                ## cells already walked, for turning back
var _hop := 0.0                         ## seconds left in the air
var _patrols: Array[Patrol] = []
var _t := 0.0
var _busy := false

class Walker extends Entity:
	var pose := HeroPose.new()
	var face := Vector2(1, 1)
	var moving := false
	func _draw() -> void:
		Sprites.draw(self, "shadow_m", Vector2.ZERO, Sprites.ctx(world_pos.z, depth(), Sprites.Fx.SHADOW))
		var up := hop_height()
		pose.draw(self, "jump" if up > 0.0 else ("walk" if moving else "idle"), Puppet.facing(face), ctx(Sprites.HERO), 1.0, Vector2(0, -up).round())
	var hop := 0.0
	func hop_height() -> float:
		return sin(clampf(hop / HOP_TIME, 0.0, 1.0) * PI) * HOP_HEIGHT

## An enemy pacing up and down an open path. Touching it starts a battle.
class Patrol extends Entity:
	var info: Dictionary
	var view: Enemy = null              ## one of these two, see show_as()
	var person: HeroPose = null
	var face := Vector2(1, 0)
	var cells: Array = []
	var at := 0.0                       ## position along the path, in cells
	var way := 1.0
	var angry := false
	func _draw() -> void:
		Sprites.draw(self, "shadow_m", Vector2.ZERO, Sprites.ctx(world_pos.z, depth(), Sprites.Fx.SHADOW))
		if person:
			person.draw(self, "idle" if angry else "walk", Puppet.facing(face), ctx(), 0.7)
		else:
			view.puppet.clear()
			view.pose()
			view.puppet.draw(self, Puppet.facing(face), ctx(), Vector2.ZERO)
		if angry:
			spr("alert", Vector2(0, -34))
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and is_instance_valid(view):
			view.free()
	## look: an enemy of the platform levels, or [HeroPose name, form]
	func show_as(look: Variant) -> void:
		reveal = Sprites.Reveal.FOE
		if look is Array:
			person = DragonPose.create(look)
		else:
			view = ObjectDB.create(str(look)) as Enemy
			view.setup({})
	func march(delta: float) -> void:
		at += way * delta * PATROL_SPEED / Tiles.CELL
		if at <= 0.0 or at >= cells.size() - 1:
			at = clampf(at, 0.0, cells.size() - 1.0)
			way = -way
		if person:
			person.time += delta
			person.stride += delta * 11.0
		else:
			view.clock += delta
			view.stride += delta * 8.0
		var i := mini(int(at), cells.size() - 2)
		var a := Tiles.cell_center(cells[i][0], cells[i][1])
		var b := Tiles.cell_center(cells[i + 1][0], cells[i + 1][1])
		var p := a.lerp(b, at - i)
		world_pos.x = p.x
		world_pos.y = p.y
		face = Vector2(b.x - a.x, b.y - a.y) * way

class Stop extends Entity:
	var id := ""
	var t := 0.0
	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
	func _draw() -> void:
		if not GameState.is_unlocked(id):
			return
		if not GameState.record(id).is_empty():
			spr("checkpoint_on", Vector2(0, -2))
		else:
			spr("button_up" if int(t * 3.0) % 2 == 0 else "button_down")

func _ready() -> void:
	var l := LevelData.load_file(MAP_FILE)
	_room = l.rooms[0]
	_terrain = Terrain.new()
	add_child(_terrain)
	_terrain.show_room(_room, l.theme)
	for o in _room.objects:
		var e := ObjectDB.create(o["t"])
		if e:
			_put(e, Tiles.cell_center(o["x"], o["y"]))
			e.setup(o)
			e.sync()
	for lv: Dictionary in GameState.campaign + GameState.flights:
		var s := Stop.new()
		s.id = lv["id"]
		_put(s, Tiles.cell_center(lv["node"][0], lv["node"][1]))
		s.draw_depth_bias = -1.0
		s.sync()
		for k: Array in [["next", "path", "normal"], ["secret_next", "secret_path", "secret"]]:
			if str(lv.get(k[0], "")) != "" and GameState.record(lv["id"]).get(k[2], false):
				_edges.append({"a": lv["id"], "b": lv[k[0]], "cells": lv[k[1]]})
	for fl: Dictionary in GameState.flights:                 # always open
		_edges.append({"a": fl["id"], "b": fl["next"], "cells": fl["path"]})
	_hero = Walker.new()
	_hero.pose.who = GameState.hero
	var at: Array = GameState.entry(GameState.map_at).get("node", [0, 0])
	_put(_hero, Tiles.cell_center(at[0], at[1]))
	if GameState.has_lien():
		_lien = Companion.new()
		add_child(_lien)
		_lien.jump_to(_hero.world_pos)
	_camera = Camera2D.new()
	add_child(_camera)
	_camera.make_current()
	_camera.position = _hero.position
	var ui := CanvasLayer.new()
	add_child(ui)
	_front = Overlay.new()
	_front.draw.connect(_draw_front)
	ui.add_child(_front)
	AudioManager.play_music("map")
	_show_paths()

func _put(e: Entity, p: Vector3) -> void:
	p.z = maxf(_terrain.height_at(p.x, p.y), 0.0)
	e.world_pos = p
	add_child(e)
	e.sync()

## Paths are laid cell by cell the first time an exit has been found.
func _show_paths() -> void:
	for e in _edges:
		var fresh := ("%s>%s" % [e["a"], e["b"]]) == GameState.fresh_path
		if fresh:
			_busy = true
			await get_tree().create_timer(0.6).timeout
		for c: Array in e["cells"]:
			if _room.tile(c[0], c[1]) == Tiles.PATH:
				continue
			_terrain.set_cell(c[0], c[1], maxi(_room.height(c[0], c[1]), 1), Tiles.PATH)
			if fresh:
				AudioManager.play_sfx("place")
				await get_tree().create_timer(0.09).timeout
		if fresh:
			GameState.fresh_path = ""
			AudioManager.play_sfx("relic")
			_busy = false
	for b: Dictionary in GameState.battles:
		if b["id"] not in GameState.beaten:
			_add_patrol(b)

## Enemies walk the first of their paths that is open, and keep away from the stops at both ends.
func _add_patrol(b: Dictionary) -> void:
	for want: Array in b["paths"]:
		for e in _edges:
			if e["a"] == want[0] and e["b"] == want[1]:
				var p := Patrol.new()
				p.info = b
				p.cells = (e["cells"] as Array).slice(2, -2)
				if GameState.map_at == e["a"]:        # begin at the far end
					p.at = p.cells.size() - 1.0
					p.way = -1.0
				p.show_as(b["look"])
				p.march(0.0)
				_put(p, Vector3(p.world_pos.x, p.world_pos.y, 0))
				_patrols.append(p)
				return

func _patrol(delta: float) -> void:
	for p in _patrols:
		p.march(delta)
		p.world_pos.z = move_toward(p.world_pos.z, _terrain.height_at(p.world_pos.x, p.world_pos.y), 120.0 * delta)
		p.sync()
		if _walk.is_empty() or _hero.hop_height() > 6.0:
			continue
		if Vector2(p.world_pos.x - _hero.world_pos.x, p.world_pos.y - _hero.world_pos.y).length() < 1.4:
			_meet(p)
			return

func _meet(p: Patrol) -> void:
	_busy = true
	p.angry = true
	p.face = Vector2(_hero.world_pos.x - p.world_pos.x, _hero.world_pos.y - p.world_pos.y)
	p.queue_redraw()
	AudioManager.stop_music()
	AudioManager.play_sfx("alert")
	await get_tree().create_timer(0.7).timeout
	GameState.start_battle(p.info["id"], _arrive)

## Turn around on the path.
func _turn_back() -> void:
	var back := _behind.duplicate()
	back.reverse()
	_behind = _walk.duplicate()
	_behind.reverse()
	_walk = back
	var from := _arrive
	_arrive = _origin
	_origin = from
	AudioManager.play_sfx("ui_move")

func _process(delta: float) -> void:
	_t += delta
	_hero.pose.time += delta
	_hero.pose.stride += delta * 16.0
	_hero.moving = not _walk.is_empty() and not _busy
	if not _busy and _menu == null and not TransitionManager.busy():
		_hero.hop = maxf(_hero.hop - delta, 0.0)
		_patrol(delta)
	if _busy or _menu:
		pass
	elif not _walk.is_empty():
		_steer()
		var goal := Tiles.cell_center(_walk[0][0], _walk[0][1])
		var to := Vector2(goal.x - _hero.world_pos.x, goal.y - _hero.world_pos.y)
		var step := SPEED * delta
		if to.length() <= step:
			_hero.world_pos.x = goal.x
			_hero.world_pos.y = goal.y
			_behind.append(_walk.pop_front())
			if _walk.is_empty():
				GameState.map_at = _arrive
				AudioManager.play_sfx("ui_move")
		else:
			_hero.face = to.normalized()
			_hero.world_pos.x += to.normalized().x * step
			_hero.world_pos.y += to.normalized().y * step
		_hero.world_pos.z = move_toward(_hero.world_pos.z, _terrain.height_at(_hero.world_pos.x, _hero.world_pos.y), 120.0 * delta)
	elif not TransitionManager.busy():
		var d := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
		if d.length() > 0.5:
			_go(d.normalized())
	_hero.sync()
	if _lien:
		_lien.follow(_hero.world_pos, _hero.face, delta)
	_camera.position = _camera.position.lerp(_hero.position + Vector2(0, 6), clampf(delta * 6.0, 0.0, 1.0)).round()
	_terrain.set_camera(_camera.position)
	_front.queue_redraw()

## While walking: a fresh push the other way turns around.
func _steer() -> void:
	var d := Vector2.ZERO
	for k: Array in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if Input.is_action_just_pressed(k[0]):
			d += k[1]
	if d == Vector2.ZERO or _behind.is_empty():
		return
	var heading := IsoUtils.world_to_screen(Vector3(_hero.face.x, _hero.face.y, 0)).normalized()
	if heading.dot(d.normalized()) < -0.4:
		_turn_back()

func _go(d: Vector2) -> void:
	var best := 0.3
	for e in _edges:
		for flip: bool in [false, true]:
			if e["b" if flip else "a"] != GameState.map_at:
				continue
			var cells: Array = e["cells"].duplicate()
			if flip:
				cells.reverse()
			var look: Array = cells[mini(3, cells.size() - 1)]
			var a := IsoUtils.world_to_screen(Tiles.cell_center(cells[0][0], cells[0][1]))
			var b := IsoUtils.world_to_screen(Tiles.cell_center(look[0], look[1]))
			var fit := (b - a).normalized().dot(d)
			if fit > best:
				best = fit
				_walk = cells.slice(1)
				_behind = [cells[0]]
				_origin = GameState.map_at
				_arrive = e["a" if flip else "b"]

func _unhandled_input(event: InputEvent) -> void:
	if _menu or _busy or TransitionManager.busy():
		return
	if not _walk.is_empty() and (event.is_action_pressed("ui_accept") or event.is_action_pressed("p1_jump")):
		if _hero.hop <= 0.0:
			_hero.hop = HOP_TIME
			AudioManager.play_sfx("jump")
	elif (event.is_action_pressed("ui_accept") or event.is_action_pressed("p1_jump")) and _walk.is_empty():
		AudioManager.play_sfx("ui_accept")
		GameState.play_campaign(GameState.map_at)
	elif event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("pause")
		_open_menu()

func _open_menu() -> void:
	var m := MenuList.new()
	m.setup([
		{"label": "Resume", "act": _close},
		{"label": "Players", "get": func() -> int: return GameState.player_count, "set": GameState.set_player_count, "options": [1, 2]},
		{"label": "How to Play", "act": _open_help},
		{"label": "Options", "act": _open_options},
		{"label": "Title Screen", "act": func() -> void:
			GameState.save_progress()
			GameState.go(GameState.TITLE)},
	], 150, Vector2(213, 80), "WORLD MAP")
	m.cancelled.connect(_close)
	_set_menu(m)

func _open_options() -> void:
	var o := OptionsPanel.new()
	o.closed.connect(_open_menu)
	_set_menu(o)

func _open_help() -> void:
	var h := HowToPlay.make(HowToPlay.Page.LEVELS)
	h.closed.connect(_open_menu)
	_set_menu(h)

func _set_menu(m: Control) -> void:
	if _menu:
		_menu.queue_free()
	_menu = m
	_front.add_child(m)

func _close() -> void:
	_menu.queue_free()
	_menu = null

func _draw_front() -> void:
	var f := _front
	var e := GameState.entry(GameState.map_at)
	if _menu:
		f.shade()
	elif _walk.is_empty() and not e.is_empty():
		var r := GameState.record(e["id"])
		UI.window(f, Rect2(63, 178, 300, 54), 0)
		UI.center(f, e["title"], Vector2(213, 186), UI.GOLD)
		if r.is_empty():
			UI.center(f, str(e.get("blurb", "")), Vector2(213, 200), UI.SKY)
		elif GameState.is_flight(e["id"]):
			UI.text(f, "BEST %s" % UI.time_text(r["time"]), Vector2(76, 200))
			UI.right(f, "SCORE %d" % r["score"], Vector2(350, 200))
			UI.text(f, "COINS %d" % r["coins"], Vector2(76, 215))
			UI.right(f, "FEWEST HITS %d" % r["hits"], Vector2(350, 215), UI.GREEN if int(r["hits"]) == 0 else UI.WHITE)
		else:
			UI.text(f, "BEST %s" % UI.time_text(r["time"]), Vector2(76, 200))
			UI.right(f, "COINS %d/%d" % [r["coins"], r.get("coins_total", 0)], Vector2(350, 200))
			for i in 3:
				if r["relics"][i]:
					Sprites.draw_icon(f, "relic_0", Rect2(76 + i * 15, 213, 12, 12))
				else:
					f.draw_rect(Rect2(80 + i * 15, 217, 4, 4), Color("004058"))
			if str(e.get("secret_next", "")) != "":
				UI.right(f, "SECRET EXIT %s" % ("✓" if r["secret"] else "?"), Vector2(350, 215), UI.PINK if r["secret"] else UI.DIM)
		if int(_t * 2.0) % 3 != 0:
			UI.center(f, InputManager.expand("{jump}: FLY" if GameState.is_flight(e["id"]) else "{jump}: ENTER"), Vector2(213, 166), UI.WHITE)
	elif not _patrols.is_empty() and not _busy:
		UI.center(f, InputManager.expand("{jump}: JUMP OVER THE ENEMY. TOUCH IT TO FIGHT"), Vector2(213, 222), UI.WHITE)
	f.draw_rect(Rect2(0, 0, 426, 18), Color.BLACK)
	Sprites.draw_icon(f, GameState.hero + "_default_head_1", Rect2(6, 0, 18, 17))
	if GameState.rule("lives"):
		UI.text(f, "×%d" % GameState.lives, Vector2(27, 5))
	Sprites.draw_icon(f, "relic_0", Rect2(62, 3, 12, 12))
	UI.text(f, "%d/%d" % [GameState.total_relics(), GameState.campaign.size() * 3], Vector2(78, 5))
	if GameState.stash != "":
		Sprites.draw_icon(f, "orb_" + GameState.stash, Rect2(140, 2, 14, 14))
		UI.text(f, "READY", Vector2(158, 5), UI.GREEN)
	Sprites.draw_icon(f, "coin_0", Rect2(210, 3, 11, 12))
	UI.text(f, "%d/%d FOR 1UP" % [GameState.purse, GameState.COINS_PER_LIFE], Vector2(224, 5))
	UI.right(f, InputManager.expand("{pause}: MENU"), Vector2(420, 5), UI.DIM)
