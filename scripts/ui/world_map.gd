class_name WorldMap
extends Node2D

## Level select: a small island you walk around. The island is an ordinary room (data/world_map.json),
## the stops and the paths between them come from data/campaign.json.

const MAP_FILE := "res://data/world_map.json"
const SPEED := 9.0

var _room: RoomData
var _terrain: Terrain
var _camera: Camera2D
var _hero: Walker
var _front: Overlay
var _menu: Control
var _edges: Array[Dictionary] = []     ## {"a", "b", "cells"}
var _walk: Array = []
var _arrive := ""
var _t := 0.0
var _busy := false

class Walker extends Entity:
	var pose := HeroPose.new()
	var face := Vector2(1, 1)
	var moving := false
	func _draw() -> void:
		Sprites.draw(self, "shadow_m", Vector2.ZERO, Sprites.ctx(world_pos.z, depth(), Sprites.Fx.SHADOW))
		pose.draw(self, "walk" if moving else "idle", Puppet.facing(face), ctx(Sprites.HERO), 1.0)

class Stop extends Entity:
	var id := ""
	var t := 0.0
	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
	func _draw() -> void:
		if not GameState.is_unlocked(id):
			return
		var r := GameState.record(id)
		var done: bool = r.get("normal", false) or r.get("secret", false)
		if done:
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
	for lv: Dictionary in GameState.campaign:
		var s := Stop.new()
		s.id = lv["id"]
		_put(s, Tiles.cell_center(lv["node"][0], lv["node"][1]))
		s.draw_depth_bias = -1.0
		s.sync()
		for k: Array in [["next", "path", "normal"], ["secret_next", "secret_path", "secret"]]:
			if str(lv.get(k[0], "")) != "" and GameState.record(lv["id"]).get(k[2], false):
				_edges.append({"a": lv["id"], "b": lv[k[0]], "cells": lv[k[1]]})
	_hero = Walker.new()
	_hero.pose.who = GameState.hero
	var at: Array = GameState.entry(GameState.map_at).get("node", [0, 0])
	_put(_hero, Tiles.cell_center(at[0], at[1]))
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

func _process(delta: float) -> void:
	_t += delta
	_hero.pose.time += delta
	_hero.pose.stride += delta * 16.0
	_hero.moving = not _walk.is_empty()
	if not _walk.is_empty():
		var goal := Tiles.cell_center(_walk[0][0], _walk[0][1])
		var to := Vector2(goal.x - _hero.world_pos.x, goal.y - _hero.world_pos.y)
		var step := SPEED * delta
		if to.length() <= step:
			_hero.world_pos.x = goal.x
			_hero.world_pos.y = goal.y
			_walk.pop_front()
			if _walk.is_empty():
				GameState.map_at = _arrive
				AudioManager.play_sfx("ui_move")
		else:
			_hero.face = to.normalized()
			_hero.world_pos.x += to.normalized().x * step
			_hero.world_pos.y += to.normalized().y * step
		_hero.world_pos.z = move_toward(_hero.world_pos.z, _terrain.height_at(_hero.world_pos.x, _hero.world_pos.y), 120.0 * delta)
	elif not _busy and _menu == null and not TransitionManager.busy():
		var d := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
		if d.length() > 0.5:
			_go(d.normalized())
	_hero.sync()
	_camera.position = _camera.position.lerp(_hero.position + Vector2(0, 6), clampf(delta * 6.0, 0.0, 1.0)).round()
	_terrain.set_camera(_camera.position)
	_front.queue_redraw()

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
				_arrive = e["a" if flip else "b"]

func _unhandled_input(event: InputEvent) -> void:
	if _menu or _busy or TransitionManager.busy():
		return
	if (event.is_action_pressed("ui_accept") or event.is_action_pressed("p1_jump")) and _walk.is_empty():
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
			UI.center(f, "JUMP TO ENTER", Vector2(213, 166), UI.WHITE)
	f.draw_rect(Rect2(0, 0, 426, 18), Color.BLACK)
	Sprites.draw_icon(f, GameState.hero + "_default_head_1", Rect2(6, 0, 18, 17))
	UI.text(f, "×%d" % GameState.lives, Vector2(27, 5))
	Sprites.draw_icon(f, "relic_0", Rect2(62, 3, 12, 12))
	UI.text(f, "%d/%d" % [GameState.total_relics(), GameState.campaign.size() * 3], Vector2(78, 5))
	UI.right(f, "ESC: MENU", Vector2(420, 5), UI.DIM)
