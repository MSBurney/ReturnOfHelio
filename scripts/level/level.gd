class_name Level
extends Node2D

## Runs a level: loads rooms, updates everything in order, handles doors, keys, checkpoints,
## the camera, co-op, pausing and finishing. Works for campaign levels, custom levels and editor playtests.

signal playtest_ended(result: String)

const VIEW := Vector2(426, 240)
const RESPAWN_DELAY := 1.0
const TETHER_REST := 8.0
const TETHER_MAX := 13.0
const SLING_STRETCH := 10.0           ## both pulling this far apart winds the band up
const SLING_CHARGE := 0.5             ## seconds

var data: LevelData
var room: RoomData
var terrain: Terrain
var effects: Effects
var pops: TextPops
var players: Array[Player] = []
var entities: Array[Entity] = []
var floor_box: Entity = null          ## box found by the last floor_at() call, or null

var camera: Camera2D
var hud: HudLayer
var world: Node2D
var playtest := false                 ## started from the editor

# Level progress
var memory: Dictionary = {}           ## "room|key" -> remembered state (collected, opened, broken)
var explored: Dictionary = {}         ## room id -> PackedByteArray of seen cells
var coins := 0
var coins_total := 0
var keys := 0
var relics: Array[bool] = [false, false, false]
var time := 0.0
var deaths := 0
var score := 0
var chain := 0
var chain_time := 0.0
var finished := false
var boss: Entity = null
var channels: Dictionary = {}         ## switch channel -> bool

var _check_room := ""
var _check_pos := Vector3.ZERO
var _check_form := "default"
var _targets: Array[Entity] = []
var draw_area := Rect2()                ## things outside are not redrawn
var _boxes: Dictionary = {}             ## area of the room -> solid objects in it, see _boxes_near()
const BOX_AREA := 4.0                   ## size of such an area, world units
const BOX_MARGIN := 1.25                ## slack of floor_at() plus how far a box may move within a frame
const NO_BOXES: Array[Entity] = []
var _active: Array[Entity] = []
var _crumbles: Array[Dictionary] = []
var _shake_time := 0.0
var _shake := 0.0
var _cam := Vector2.ZERO
var _look := Vector2.ZERO
var _busy := false
var _dead_time := 0.0
var lien: Companion = null             ## follows player one once she has joined
var _band: CoopBand
var _floor_marks: HiddenFloor
var _charge := 0.0                     ## 0..1, how far the band is wound up

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	world = Node2D.new()
	add_child(world)
	terrain = Terrain.new()
	terrain.ledges = true
	world.add_child(terrain)
	effects = Effects.new()
	world.add_child(effects)
	pops = TextPops.new()
	world.add_child(pops)
	_band = CoopBand.new()
	world.add_child(_band)
	_floor_marks = HiddenFloor.new()
	world.add_child(_floor_marks)
	camera = Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	world.add_child(camera)
	camera.make_current()
	hud = HudLayer.new()
	hud.level = self
	add_child(hud)
	GameState.camera_shake_requested.connect(_on_shake)
	if data == null:
		data = GameState.take_pending_level()
	if data:
		begin(data)

func begin(level: LevelData, at_room: String = "", at_cell: Vector2i = Vector2i(-1, -1)) -> void:
	data = level
	coins_total = data.count("coin")
	for i in clampi(GameState.player_count, 1, 2):
		_add_player(i + 1)
	var r := data.room(at_room) if at_room != "" else data.first_room()
	if r == null:
		r = data.first_room()
	var spot := at_cell
	if spot.x < 0:
		spot = Vector2i(r.w / 2, r.h / 2)
		for o in r.objects:
			if o["t"] == "start":
				spot = Vector2i(o["x"], o["y"])
	_load_room(r)
	var p := Tiles.cell_center(spot.x, spot.y)
	p.z = maxf(terrain.height_at(p.x, p.y), 0.0)
	_place_players(p)
	set_checkpoint(p)
	hud.show_banner(data.title, r.title)
	if not GameState.custom and not playtest:
		if GameState.has_lien():
			lien = Companion.new()
			lien.level = self
			world.add_child(lien)
			lien.jump_to(p)
		var prize := GameState.take_stash()          # won in a battle on the world map
		if Player.FORM_DATA.has(prize):
			for q in players:
				q.set_form(prize)
			AudioManager.play_sfx("powerup")
			hud.hint(FormOrb.FORM_HINTS[prize])

func _add_player(id: int) -> void:
	var p := Player.new()
	p.configure(id)
	p.level = self
	world.add_child(p)
	players.append(p)
	p.died.connect(_on_player_died.bind(p))

func _place_players(p: Vector3) -> void:
	for i in players.size():
		var q := p
		if i == 1:
			for d in Tiles.DIRS:
				var c := p + Vector3(d.x, d.y, 0) * 1.2
				if absf(terrain.height_at(c.x, c.y) - p.z) < 4.0:
					q = c
					break
		players[i].respawn_at(q)
	if lien:
		lien.jump_to(p)
	_cam = _camera_goal()
	_look = Vector2.ZERO
	_move_camera(0.0, true)

# ------------------------------------------------------------------ rooms
func _load_room(r: RoomData) -> void:
	for e in entities:
		if is_instance_valid(e) and not (e is Player):
			e.queue_free()
	entities.clear()
	_boxes.clear()
	_eye = NAN
	_stood.clear()
	_crumbles.clear()
	effects.clear()
	pops.clear()
	boss = null
	# Play on a copy so crumbling floors and broken walls never alter the level itself.
	room = RoomData.from_dict(r.to_dict())
	terrain.show_room(room, r.theme if r.theme != "" else data.theme)
	for o in room.objects:
		spawn(o)
	for p in players:
		entities.append(p)
	if not explored.has(r.id):
		var seen := PackedByteArray()
		seen.resize(r.w * r.h)
		explored[r.id] = seen
	_refresh_lists()
	AudioManager.play_music(_room_music(r))

func _room_music(r: RoomData) -> String:
	if r.music != "":
		return r.music
	if r.theme != "" and r.theme != data.theme:
		return Themes.info(r.theme)["music"]
	return data.music if data.music != "" else str(Themes.info(data.theme)["music"])

func spawn(o: Dictionary) -> Entity:
	var e := ObjectDB.create(str(o["t"]))
	if e == null:
		return null
	e.level = self
	e.key = "%s@%d,%d" % [o["t"], o["x"], o["y"]]
	var p := Tiles.cell_center(o["x"], o["y"])
	p.z = maxf(terrain.height_at(p.x, p.y), 0.0) + float(o.get("z", 0)) * Tiles.BLOCK
	e.world_pos = p
	e.home = p
	e.setup(o)
	add_entity(e)
	return e

func add_entity(e: Entity) -> void:
	e.level = self
	world.add_child(e)
	entities.append(e)
	e.spawned()
	e.sync()

func remember(k: String, value: Variant = true) -> void:
	memory[room.id + "|" + k] = value

func recall(k: String, fallback: Variant = false) -> Variant:
	return memory.get(room.id + "|" + k, fallback)

func go_through(door: Entity) -> void:
	if _busy or finished:
		return
	var link := data.door_partner(room.id, door.props)
	if link.is_empty():
		return
	_busy = true
	for p in players:
		p.control_locked = true
	AudioManager.play_sfx("door")
	await TransitionManager.cover()
	if not is_inside_tree():
		return
	var changed: bool = link["room"] != room.id
	if changed:
		_load_room(data.room(link["room"]))
	var d: Dictionary = link["door"]
	var out := Vector2(Tiles.DIRS[int(d.get("face", 2))])
	var c := Tiles.cell_center(d["x"], d["y"]) + Vector3(out.x, out.y, 0) * 2.0
	c.z = terrain.height_at(c.x, c.y)
	_place_players(c)
	for p in players:
		p.facing = out
		p.control_locked = false
	if changed and room.title != "":
		hud.show_banner("", room.title)
	_busy = false
	TransitionManager.uncover()

# ------------------------------------------------------------------ frame
func _physics_process(delta: float) -> void:
	if data == null or room == null:
		return
	if not finished:
		time += delta
	if chain_time > 0.0:
		chain_time -= delta
		if chain_time <= 0.0:
			chain = 0
	_refresh_lists()
	for e in _active:
		if is_instance_valid(e) and not e.is_queued_for_deletion() and not (e is Player):
			e.last_move = Vector3.ZERO
			e.tick(delta)
	for p in players:
		p.tick(delta)
	_co_op(delta)
	if lien:
		lien.follow(players[0].world_pos, players[0].facing, delta, _nearest_orb())
	_update_crumbles(delta)
	effects.tick(delta)
	pops.tick(delta)
	_explore()
	_floor_marks.update(self)
	_move_camera(delta)
	_shade_ground(delta)
	if _dead_time > 0.0:
		_dead_time -= delta
		if _dead_time <= 0.0:
			_after_death()
	hud.refresh()

func _refresh_lists() -> void:
	_active.clear()
	_targets.clear()
	var view := view_rect().grow(150.0)
	draw_area = view_rect().grow(70.0)
	var lost := false
	for i in range(entities.size() - 1, -1, -1):
		var e := entities[i]
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			entities.remove_at(i)
			lost = true
			continue
		if e.is_box != (e.boxed_at.x < INF) or (e.is_box and e.boxed_at != Vector4(e.world_pos.x, e.world_pos.y, e.box_half.x, e.box_half.y)):
			_file_box(e)
		if e.always_tick or view.has_point(e.position):
			_active.append(e)
			if e.homing_target:
				_targets.append(e)
	if lost:                                # whatever is gone also has to leave the lists
		_boxes.clear()
		for e in entities:
			e.boxed_in.clear()
			e.boxed_at.x = INF
			if e.is_box:
				_file_box(e)

## Notes in which areas a solid object lies, whenever it moved, appeared or stopped being solid.
func _file_box(e: Entity) -> void:
	for k in e.boxed_in:
		(_boxes[k] as Array[Entity]).erase(e)
	e.boxed_in.clear()
	e.boxed_at.x = INF
	if not e.is_box:
		return
	var at := e.world_pos
	e.boxed_at = Vector4(at.x, at.y, e.box_half.x, e.box_half.y)
	var reach := e.box_half + Vector2(BOX_MARGIN, BOX_MARGIN)
	for ay in range(floori((at.y - reach.y) / BOX_AREA), floori((at.y + reach.y) / BOX_AREA) + 1):
		for ax in range(floori((at.x - reach.x) / BOX_AREA), floori((at.x + reach.x) / BOX_AREA) + 1):
			var k := ay * 4096 + ax
			if not _boxes.has(k):
				var list: Array[Entity] = []
				_boxes[k] = list
			(_boxes[k] as Array[Entity]).append(e)
			e.boxed_in.append(k)

func active_entities() -> Array[Entity]:
	return _active.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.is_queued_for_deletion())

func homing_targets() -> Array[Entity]:
	return _targets.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.is_queued_for_deletion() and e.homing_target)

func _unhandled_input(event: InputEvent) -> void:
	if finished or _busy or data == null:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if playtest and event is InputEventKey:
			playtest_ended.emit("stopped")
			return
		hud.open_pause()
	elif event.is_action_pressed("map"):
		get_viewport().set_input_as_handled()
		hud.open_map()
	elif event.is_action_pressed("coop_toggle"):
		toggle_co_op()

## In a browser a click beside the game takes the keyboard away from it, so it pauses.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and OS.has_feature("web"):
		if not (finished or _busy or data == null):
			hud.open_pause()

# ------------------------------------------------------------------ collision queries
## The solid objects around a point. floor_at() and blocked_at() are asked a hundred times per frame, so they must not
## look at every crate in the room.
func _boxes_near(x: float, y: float) -> Array[Entity]:
	return _boxes.get(floori(y / BOX_AREA) * 4096 + floori(x / BOX_AREA), NO_BOXES)

## Highest surface that something with its feet at z can stand on. Sets floor_box.
## step: how far above the feet a surface may be and still be stepped onto.
func floor_at(x: float, y: float, z: float, ignore: Entity = null, step: float = 7.0) -> float:
	floor_box = null
	var best := terrain.height_at(x, y)
	for b in _boxes_near(x, y):
		if not is_instance_valid(b) or absf(x - b.world_pos.x) > b.box_half.x + 0.25 or absf(y - b.world_pos.y) > b.box_half.y + 0.25 or b == ignore or not b.is_box:
			continue
		var top := b.box_top()
		if top > best and top <= z + step:
			best = top
			floor_box = b
	return best

## Would a body with its feet at z bump into something at (x, y)?
func blocked_at(x: float, y: float, z: float, tall: float, ignore: Entity = null, step: float = 7.0) -> bool:
	if terrain.height_at(x, y) > z + step:
		return true
	for b in _boxes_near(x, y):
		if not is_instance_valid(b) or absf(x - b.world_pos.x) > b.box_half.x or absf(y - b.world_pos.y) > b.box_half.y or b == ignore or b.one_way or not b.is_box:
			continue
		if b.box_top() > z + step and b.world_pos.z < z + tall:
			return true
	return false

## Can something fly straight from one point to another without passing through walls or crates?
func clear_path(from: Vector3, to: Vector3, ignore: Entity = null) -> bool:
	var n := maxi(ceili(Vector2(to.x - from.x, to.y - from.y).length() / 0.4), 1)
	for i in range(1, n):
		var p := from.lerp(to, float(i) / n)
		if blocked_at(p.x, p.y, p.z, 8.0, ignore):
			return false
	return true

func tile_under(e: Entity) -> int:
	return terrain.tile_at(e.world_pos.x, e.world_pos.y)

# ------------------------------------------------------------------ gameplay services
func shoot(kind: String, from: Vector3, velocity: Vector2, owner_entity: Entity, up: float = 0.0) -> void:
	var s := Shot.new()
	s.kind = kind
	s.world_pos = from
	s.vel = Vector3(velocity.x, velocity.y, up)
	s.shooter = owner_entity
	s.by_player = owner_entity is Player
	s.reveal = Sprites.Reveal.NONE if s.by_player else Sprites.Reveal.HAZARD
	add_entity(s)

func crumble(c: Vector2i) -> void:
	for k in _crumbles:
		if k["c"] == c:
			return
	_crumbles.append({"c": c, "t": 0.0, "h": room.height(c.x, c.y), "gone": false})
	AudioManager.play_sfx("crumble", -6.0)

func _update_crumbles(delta: float) -> void:
	for i in range(_crumbles.size() - 1, -1, -1):
		var k := _crumbles[i]
		k["t"] += delta
		var c: Vector2i = k["c"]
		var p := Tiles.cell_center(c.x, c.y, int(k["h"]) * Tiles.BLOCK)
		if not k["gone"]:
			if int(k["t"] * 60.0) % 8 == 0:
				effects.spawn(p + Vector3(randf_range(-0.8, 0.8), randf_range(-0.8, 0.8), 0), Vector3(0, 0, -20), ["chip_0"], 0.3)
			if k["t"] > 0.55:
				k["gone"] = true
				terrain.set_cell(c.x, c.y, 0, Tiles.VOID)
				effects.chips(p, "chip_0", 8)
				AudioManager.play_sfx("break", -6.0)
		elif k["t"] > 4.0:
			var clear := true
			for pl in players:
				clear = clear and Tiles.to_cell(pl.world_pos) != c
			if clear:
				terrain.set_cell(c.x, c.y, k["h"], Tiles.CRUMBLE)
				effects.puff(p, 5)
				_crumbles.remove_at(i)

func add_coin(n: int = 1) -> void:
	coins += n
	add_score(10 * n)
	if not playtest and not GameState.custom and GameState.add_to_purse(n):
		AudioManager.play_sfx("oneup")
		pops.pop(players[0].world_pos + Vector3(0, 0, 26), "100 COINS: 1UP", Color("58d854"))

func add_key() -> void:
	keys += 1

func add_relic(i: int) -> void:
	relics[clampi(i, 0, 2)] = true
	add_score(1000)

func add_score(n: int) -> void:
	score += n

## A form orb that Lien would fly ahead to.
func _nearest_orb() -> Entity:
	var best: Entity = null
	var best_d := Companion.CURIOUS
	for e in _active:
		if is_instance_valid(e) and e is FormOrb and not (e as FormOrb).used_up() and str(e.prop("form", "")) != players[0].form:
			var d := e.world_pos.distance_to(players[0].world_pos)
			if d < best_d:
				best_d = d
				best = e
	return best

## Enemy defeats chain into bigger scores while you keep bouncing.
func award(n: int, at: Vector3) -> void:
	chain += 1
	chain_time = 2.0
	var total := int(n * (1.0 + (chain - 1) * 0.5))
	add_score(total)
	pops.pop(at + Vector3(0, 0, 12), str(total) if chain < 2 else "%d  ×%d" % [total, chain], Color("f8d878") if chain >= 2 else Color.WHITE)

func set_channel(ch: int, on: bool) -> void:
	if channels.get(ch, false) == on:
		return
	channels[ch] = on

func channel_on(ch: int) -> bool:
	return bool(channels.get(ch, false))

func set_checkpoint(p: Vector3) -> void:
	_check_room = room.id
	_check_pos = p
	_check_form = "default"

func _on_shake(amount: float, duration: float) -> void:
	_shake = maxf(_shake, amount)
	_shake_time = maxf(_shake_time, duration)

# ------------------------------------------------------------------ dying
func _on_player_died(p: Player) -> void:
	if finished:
		return
	deaths += 1
	AudioManager.play_jingle("die", false)
	for q in players:
		if q != p and not q.is_dead:
			_revive_later(p)      # co-op: the partner keeps the level going
			return
	_dead_time = RESPAWN_DELAY

func _revive_later(p: Player) -> void:
	await get_tree().create_timer(1.6, false).timeout
	if not is_instance_valid(p) or finished or not p.is_dead or _dead_time > 0.0:
		return
	for q in players:
		if q != p and not q.is_dead and GameState.lose_life():
			p.revive(q._safe if q._safe != Vector3.ZERO else q.world_pos)
			return

func _after_death() -> void:
	if not playtest and not GameState.lose_life():
		hud.open_game_over()
		return
	await TransitionManager.cover()
	if not is_inside_tree():
		return
	var r := data.room(_check_room)
	_load_room(r)
	for p in players:
		p.revive(_check_pos)
	_place_players(_check_pos)
	AudioManager.resume_music()
	TransitionManager.uncover()
	if deaths % 3 == 0 and GameState.settings["levels"] != "Easy":
		hud.hint("TOUGH SPOT? OPTIONS > LEVELS > EASY GIVES YOU MORE HEARTS.")

func restart() -> void:
	get_tree().paused = false
	GameState.replay_level()

# ------------------------------------------------------------------ finishing
func finish(exit: String, at: Vector3) -> void:
	if finished:
		return
	finished = true
	_dead_time = 0.0
	for p in players:
		p.control_locked = true
		p.hvel = Vector2.ZERO
		p.cheer = not p.is_dead
	effects.sparkle(at + Vector3(0, 0, 20), 24, 2.0)
	if lien:
		lien.cheer()
	AudioManager.play_jingle("secret" if exit == "secret" else "clear", true)
	await get_tree().create_timer(2.2, false).timeout
	if not is_inside_tree():
		return
	if playtest:
		playtest_ended.emit("cleared")
		return
	var result := {"exit": exit, "time": time, "deaths": deaths, "coins": coins, "coins_total": coins_total,
		"relics": relics.duplicate(), "score": score, "level": data.id, "title": data.title}
	GameState.record_clear(result)
	hud.open_results(result)

# ------------------------------------------------------------------ co-op (the elastic tether from the prototype)
func toggle_co_op() -> void:
	if players.size() == 1:
		GameState.set_player_count(2)
		_add_player(2)
		players[1].respawn_at(players[0].world_pos)
		players[1]._safe = players[0]._safe
		entities.append(players[1])
	else:
		GameState.set_player_count(1)
		var p: Player = players.pop_back()
		entities.erase(p)
		p.queue_free()
		if players[0].is_dead and _dead_time <= 0.0:
			_dead_time = RESPAWN_DELAY      # nobody left to keep the level going
	hud.queue_redraw_all()

func _co_op(delta: float) -> void:
	if players.size() < 2 or players[0].is_dead or players[1].is_dead or _busy or finished:
		_charge = 0.0
		_band.slack()
		return
	var a := players[0]
	var b := players[1]
	var to := Vector2(b.world_pos.x - a.world_pos.x, b.world_pos.y - a.world_pos.y)
	var d := to.length()
	var dir := to / maxf(d, 0.01)
	_wind_up(a, b, dir, d, delta)
	_band.stretch(self, a, b, d, _charge)
	if d > TETHER_REST and not a.cart and not b.cart:
		var pull := dir * (d - TETHER_REST) * 5.0 * delta
		a.slide(pull.x, pull.y)
		b.slide(-pull.x, -pull.y)
	if d > TETHER_MAX * 2.2:      # left far behind: rejoin the leader
		var lead := a if a.position.distance_to(_cam) < b.position.distance_to(_cam) else b
		var tail := b if lead == a else a
		tail.respawn_at(lead._safe if lead._safe != Vector3.ZERO else lead.world_pos)
		effects.puff(tail.world_pos, 8)

## Slingshot: both run apart until the band is wound up, then whoever stops pulling is shot across.
func _wind_up(a: Player, b: Player, dir: Vector2, d: float, delta: float) -> void:
	if a.cart or b.cart:
		_charge = 0.0
		return
	var pulls: Array[bool] = [_pulls(a, -dir), _pulls(b, dir)]
	if d >= SLING_STRETCH and pulls[0] and pulls[1]:
		var was := _charge
		_charge = minf(_charge + delta / SLING_CHARGE, 1.0)
		if was < 1.0 and _charge >= 1.0:
			AudioManager.play_sfx("lock")
		return
	if _charge >= 1.0 and d > TETHER_REST and pulls[0] != pulls[1]:
		_charge = 0.0
		if pulls[1]:
			a.sling(dir)
		else:
			b.sling(-dir)
	_charge = maxf(_charge - delta * 4.0, 0.0)

func _pulls(p: Player, away: Vector2) -> bool:
	return IsoUtils.input_to_world_direction(p.input_vector()).normalized().dot(away) > 0.4 and p._hurt_time <= 0.0

# ------------------------------------------------------------------ camera and exploration
func view_rect() -> Rect2:
	return Rect2(_cam - VIEW * 0.5, VIEW)

func _camera_goal() -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for p in players:
		if not p.is_dead or players.size() == 1:
			var q := p.world_pos
			if p.is_dead:
				q.z = maxf(q.z, _check_pos.z)
			sum += IsoUtils.world_to_screen(Vector3(q.x, q.y, maxf(q.z, -20.0)))
			n += 1
	return sum / maxi(n, 1) + Vector2(0, -10) if n > 0 else _cam

func _move_camera(delta: float, snap: bool = false) -> void:
	if players.is_empty():
		return
	var lead := players[0]
	var ahead := IsoUtils.world_to_screen(Vector3(lead.hvel.x, lead.hvel.y, 0)) * 0.34
	if lead.cart:
		ahead = IsoUtils.world_to_screen(Vector3(lead.facing.x, lead.facing.y, 0)) * 5.0
	_look = _look.lerp(ahead.limit_length(64.0), clampf(delta * 2.4, 0.0, 1.0))
	if not (lead.is_dead and players.size() == 1):
		_cam = _camera_goal() + _look if snap else _cam.lerp(_camera_goal() + _look, clampf(delta * 8.0, 0.0, 1.0))
	var at := _cam
	if _shake_time > 0.0:
		_shake_time -= delta
		at += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
		_shake = maxf(_shake - delta * 8.0, 0.0)
	camera.position = at.round()
	camera.force_update_scroll()
	terrain.set_camera(camera.position)
	for i in 2:
		var on: bool = i < players.size() and not players[i].is_dead
		Sprites.material().set_shader_parameter("hero_a" if i == 0 else "hero_b", players[i].position if on else Vector2(-9999, -9999))

var _eye := NAN                         ## the height the ground is shaded around, in blocks

## Lower ground lies in the shade and higher ground in the light, compared with where the heroes stand.
## It follows landings, not jumps.
func _shade_ground(delta: float) -> void:
	var sum := 0.0
	var n := 0
	var climb := Terrain.REACH
	for p in players:
		if p.is_dead:
			continue
		if p.form == "serpent":
			climb = Terrain.REACH_SERPENT
		if p.on_ground or is_nan(_eye):
			_stood[p] = p.world_pos.z / Tiles.BLOCK
		sum += _stood.get(p, _eye)
		n += 1
	if n > 0:
		_eye = sum / n if is_nan(_eye) else lerpf(_eye, sum / n, clampf(delta * 5.0, 0.0, 1.0))
		terrain.set_climb(climb)
	terrain.set_eye_level(_eye, 1.0 if GameState.settings["height_shading"] else 0.0)

var _stood: Dictionary = {}             ## player -> height of the last ground, in blocks
var _explored_from: Dictionary = {}     ## player -> last cell, so nothing is redone while standing still

func _explore() -> void:
	var moved := false
	for p in players:
		var here := [room.id, Tiles.to_cell(p.world_pos)]
		if _explored_from.get(p) != here:
			_explored_from[p] = here
			moved = true
	if not moved:
		return
	var seen: PackedByteArray = explored[room.id]
	for p in players:
		var c := Tiles.to_cell(p.world_pos)
		for y in range(c.y - 6, c.y + 7):
			for x in range(c.x - 6, c.x + 7):
				if room.inside(x, y) and (x - c.x) * (x - c.x) + (y - c.y) * (y - c.y) <= 38:
					seen[y * room.w + x] = 1
	explored[room.id] = seen
