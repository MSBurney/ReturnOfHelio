class_name Flight
extends Node2D

## A flying level: the view glides over the land by itself while the heroes move, shoot and dodge in it.
## These are the levels between the worlds, see documents/LIEN_LEVELS_ANALYSIS.md. GameState.play_flight() starts one.
##
## data/flights/<id>.json holds the sections. Places are given as u (right of the way, -12 to 12 can be
## reached) and "at" (how far along the way), both in world units, two per cell. A section has
##   theme, music, length, scatter (random islands), towers [[u, at, width, length, blocks high], ...],
##   boss (true: Buzzlebub waits at its end) and events:
##   foe + n, path, u, spread, gap, hold, drop   a group of demons, see FlightFoe
##   cannons / mines [u, ...] | coins (how many) + u, sway | item + u | talk [[who, text], ...] | note
##   "if": "solo" or "duo" keeps an event for one or two players.

const DATA := "res://data/flights/%s.json"
const FLY := 56.0               ## everybody's height in pixels, three and a half blocks
const WALL := 60.0              ## land above this is in the way
const MID := 32.0               ## world x of the middle of the way
const WIDTH := 32               ## cells across
const VIEW := 36.0              ## things appear this far ahead
const SHOT_SPEED := {"Easy": 9.5, "Normal": 12.0, "Hard": 17.0}

class Prop extends Flyer:
	var look := ""
	func tick(delta: float) -> void:
		spot.y -= flight.pace * delta
		if spot.y < -40.0:
			leave()
		sync()
	func _draw() -> void:
		spr(look)

var info: Dictionary = {}
var section := 0
var dist := 0.0
var pace := 0.0                 ## units per second the view moves
var terrain: Terrain
var effects: Effects
var shots: FlightShots
var hud: FlightHud
var heroes: Array[FlightHero] = []
var foes: Array[FlightFoe] = []
var things: Array[Flyer] = []   ## pickups and scenery
var boss: Buzzlebub = null
var time := 0.0
var coins := 0
var score := 0
var downed := 0
var hits_taken := 0
var failed := false
var finished := false
var cloud := 0.0                ## 1 = the view is full of cloud

var _camera: Camera2D
var _world: Node2D
var _start_y := 0.0
var _events: Array = []         ## of this section, sorted; each has "when"
var _next := 0
var _pending: Array = []        ## members of a group still to come: [seconds, foe]
var _groups: Array = []         ## [members, downed, what it drops]
var _boss_done := -1.0
var _from_boss := false
var _switching := 0             ## 1 into the cloud, -1 out of it
var _shake := 0.0
var _fail_t := 0.0

# ------------------------------------------------------------------ places
static func to_screen(spot: Vector2) -> Vector2:
	return Vector2((spot.x + spot.y) * 8.0, (spot.x - spot.y) * 4.0)

static func from_screen(s: Vector2) -> Vector2:
	return Vector2(s.x / 8.0 + s.y / 4.0, s.x / 8.0 - s.y / 4.0) * 0.5

func to_world(spot: Vector2, up: float) -> Vector3:
	return Vector3(MID + spot.x, _start_y - dist - spot.y, FLY + up)

## Things that ride along are placed against the camera, or rounding would make them tremble.
func on_canvas(spot: Vector2, up: float, grounded: bool = false) -> Vector2:
	if grounded:
		return IsoUtils.world_to_screen(to_world(spot, up)).round()
	return _camera.position + (to_screen(spot) - Vector2(0, up)).round()

func is_wall(spot: Vector2) -> bool:
	var w := to_world(spot, 0.0)
	return terrain.height_at(w.x, w.y) > WALL

func wall_ahead(spot: Vector2, reach: float) -> float:
	var d := 0.0
	while d < reach:
		if is_wall(spot + Vector2(0, d)):
			return d
		d += 1.0
	return reach

func nearest_hero(spot: Vector2) -> FlightHero:
	var best: FlightHero = null
	for h in heroes:
		if not h.is_down() and (best == null or h.spot.distance_squared_to(spot) < best.spot.distance_squared_to(spot)):
			best = h
	return best

func best_target(from: Vector2, side: float, reach: float) -> Flyer:
	var best: Flyer = null
	var best_d := INF
	for f in foes:
		var to := f.spot - from
		if f.gone or not f.can_be_hit() or to.y < 1.0 or to.y > reach or absf(to.x) > side + f.radius:
			continue
		var d := to.y + absf(to.x) * 3.0
		if d < best_d:
			best_d = d
			best = f
	return best

# ------------------------------------------------------------------ start
func _ready() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string(DATA % GameState.flight))
	_camera = Camera2D.new()
	add_child(_camera)
	_camera.make_current()
	_world = Node2D.new()
	add_child(_world)
	terrain = Terrain.new()
	terrain.band = int(FLY / Tiles.BLOCK)          # purple weed around everything that is in the way
	_world.add_child(terrain)
	effects = Effects.new()
	_world.add_child(effects)
	shots = FlightShots.new()
	shots.flight = self
	_world.add_child(shots)
	hud = FlightHud.new()
	hud.flight = self
	add_child(hud)
	GameState.camera_shake_requested.connect(func(much: float, _long: float) -> void: _shake = maxf(_shake, much))
	Sprites.material().set_shader_parameter("hero_a", Vector2(-9999, -9999))
	Sprites.material().set_shader_parameter("hero_b", Vector2(-9999, -9999))
	for i in GameState.player_count:
		_join(i + 1)
	begin(0)

func _join(id: int) -> void:
	var h := FlightHero.new()
	h.flight = self
	_world.add_child(h)
	h.join(id)
	heroes.append(h)
	h.go_to(Vector2((-4.0 if id == 1 else 4.0) if GameState.player_count == 2 else 0.0, -14.0))

func toggle_co_op() -> void:
	if finished or failed:
		return
	if heroes.size() == 1:
		GameState.set_player_count(2)
		_join(2)
		heroes[1].safe = 2.5
	else:
		GameState.set_player_count(1)
		heroes.pop_back().queue_free()
		if heroes[0].is_down():
			heroes[0].revive(1)

## Builds a section and starts it from its beginning, or from its boss.
func begin(n: int, at_boss: bool = false) -> void:
	section = n
	var s: Dictionary = info["sections"][n]
	for f: Flyer in foes:
		f.queue_free()
	for t in things:
		t.queue_free()
	foes.clear()
	things.clear()
	shots.list.clear()
	effects.clear()
	_pending.clear()
	_groups.clear()
	boss = null
	_boss_done = -1.0
	_from_boss = at_boss
	_next = 0
	_events = []
	var cells := int((float(s["length"]) + VIEW * 2.0) / 2.0)
	_start_y = cells * 2.0 - VIEW
	dist = float(s["length"]) if at_boss else 0.0
	pace = float(info["speed"])
	terrain.show_room(_land(s, cells), str(s["theme"]))
	terrain.set_eye_level(FLY / Tiles.BLOCK, 0.8)      # land to fly over lies in the shade
	for e: Dictionary in s["events"]:
		if (e.get("if", "") == "solo" and heroes.size() > 1) or (e.get("if", "") == "duo" and heroes.size() < 2):
			continue
		var fixed := e.has("cannons") or e.has("mines") or e.has("coins") or e.has("item")
		_at(float(e["at"]) - (VIEW if fixed else 0.0), e)
	_events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["when"] < b["when"])
	while at_boss and _next < _events.size():
		_next += 1
	AudioManager.play_music(str(s["music"]))
	if not at_boss:
		hud.banner(str(s["title"]), str(s.get("sub", "")))
	_place_camera()

func _at(when: float, e: Dictionary) -> void:
	var c := e.duplicate()
	c["when"] = when
	_events.append(c)

## The land under a section. Random islands come from a fixed seed, so a level always looks the same.
func _land(s: Dictionary, cells: int) -> RoomData:
	var r := RoomData.create("flight", WIDTH, cells)
	var rng := RandomNumberGenerator.new()
	var sc: Dictionary = s.get("scatter", {})
	rng.seed = int(sc.get("seed", 1))
	var d := float(sc.get("from", 0))
	while d < float(sc.get("to", 0)):
		var u := rng.randf_range(-30.0, 30.0)
		var side := absf(u) > 17.0
		_island(r, u, d, rng.randf_range(3.0, 7.0 if side else 5.0), rng.randi_range(1, 4) if side else 1, str(sc.get("deco", "")).split(" ", false), rng)
		d += float(sc["every"]) * rng.randf_range(0.6, 1.4)
	for t: Array in s.get("towers", []):
		_block(r, t[0], t[1], t[2], t[3], int(t[4]), Tiles.PATH if t.size() > 5 else Tiles.GROUND)
	for e: Dictionary in s["events"]:
		for u: float in e.get("cannons", []):
			var c := _cell(u, e["at"])
			for i in 9:
				r.put(c.x + i % 3 - 1, c.y + i / 3 - 1, 3 if i == 4 else 2, Tiles.PATH if i == 4 else Tiles.GROUND)
	return r

func _cell(u: float, at: float) -> Vector2i:
	return Vector2i(floori((MID + u) / 2.0), floori((_start_y - at) / 2.0))

func _block(r: RoomData, u: float, at: float, w: float, l: float, high: int, tile: int) -> void:
	var a := _cell(u - w * 0.5 + 0.01, at + l - 0.01)
	for y in int(l / 2.0):
		for x in int(w / 2.0):
			if r.inside(a.x + x, a.y + y) and (r.tile(a.x + x, a.y + y) == Tiles.VOID or r.height(a.x + x, a.y + y) <= high):
				r.put(a.x + x, a.y + y, high, tile)

func _island(r: RoomData, u: float, at: float, size: float, high: int, deco: PackedStringArray, rng: RandomNumberGenerator) -> void:
	var c := _cell(u, at)
	var n := ceili(size / 2.0) + 1
	var bend := rng.randf() * TAU
	for y in range(-n, n + 1):
		for x in range(-n, n + 1):
			var edge := size * 0.5 * (1.0 + 0.28 * sin(atan2(y, x) * 3.0 + bend))
			var away := Vector2(x, y).length()
			var p := c + Vector2i(x, y)
			if away <= edge and r.inside(p.x, p.y) and r.tile(p.x, p.y) == Tiles.VOID:
				var h := maxi(high - (1 if away > edge * 0.6 else 0), 1)
				r.put(p.x, p.y, h, Tiles.GROUND)
				if not deco.is_empty() and rng.randf() < 0.16:
					_at(_start_y - (p.y * 2.0 + 1.0) - VIEW, {"prop": "deco_" + deco[rng.randi() % deco.size()], "u": p.x * 2.0 + 1.0 - MID, "up": h * Tiles.BLOCK - FLY})

# ------------------------------------------------------------------ what comes along
func _happen(e: Dictionary) -> void:
	var late: float = dist - float(e["when"])          # keeps fixed things exactly on their cell
	if e.has("foe"):
		spawn_wave(e)
	elif e.has("cannons"):
		for u: float in e["cannons"]:
			var c := _cell(u, e["at"])
			var f := _foe("cannon", Vector2(c.x * 2.0 + 1.0 - MID, _start_y - dist - (c.y * 2.0 + 1.0)))
			f.up = 3 * Tiles.BLOCK - FLY
	elif e.has("mines"):
		for u: float in e["mines"]:
			_foe("mine", Vector2(u, VIEW - late))
	elif e.has("coins"):
		for i in int(e["coins"]):
			_thing("coin", Vector2(float(e.get("u", 0)) + sin(i * 0.7) * float(e.get("sway", 0)), VIEW - late + i * 2.0))
	elif e.has("item"):
		_thing(str(e["item"]), Vector2(float(e.get("u", 0)), VIEW - late))
	elif e.has("prop"):
		var p := Prop.new()
		p.look = e["prop"]
		p.grounded = true
		p.up = e["up"]
		_add(p, Vector2(e["u"], VIEW - late))
		things.append(p)
	elif e.has("talk"):
		talk(e["talk"])
	elif e.has("note"):
		hud.note(InputManager.expand(str(e["note"])), 4.0)

func _add(f: Flyer, spot: Vector2) -> void:
	f.flight = self
	f.spot = spot
	_world.add_child(f)
	f.sync()

func _thing(kind: String, spot: Vector2) -> void:
	var p := FlightPickup.new()
	p.kind = kind
	_add(p, spot)
	things.append(p)

## Left behind by something beaten.
func drop(kind: String, spot: Vector2) -> void:
	_thing(kind, spot)

func _foe(kind: String, spot: Vector2) -> FlightFoe:
	var f := FlightFoe.new()
	f.dress(kind)
	_add(f, spot)
	f.start = spot
	foes.append(f)
	return f

func spawn_wave(e: Dictionary) -> void:
	var n := int(e.get("n", 1))
	_groups.append([n, 0, str(e.get("drop", ""))])
	for i in n:
		_pending.append([i * float(e.get("gap", 0.0)), e, float(e.get("u", 0)) + (i - (n - 1) * 0.5) * float(e.get("spread", 0)), _groups.size() - 1, i])

func _arrive(p: Array) -> void:
	var e: Dictionary = p[1]
	var f := _foe(e["foe"], Vector2(p[2], float(e.get("v", 14.0 if e["path"] == "cross" else 34.0))))
	f.path = e["path"]
	f.hold = float(e.get("hold", 12.0))
	f.shoots = bool(e.get("shoots", true)) and (p[4] % 2 == 0 or GameState.settings["levels"] == "Hard")
	f.wave = p[3]

func talk(lines: Array) -> void:
	hud.talk(lines)

func shoot(spot: Vector2, way: Vector2) -> void:
	shots.fire(spot, way * float(SHOT_SPEED.get(GameState.settings["levels"], 14.0)), "shot_foe")

## Most of a group is enough for what it carries.
func foe_down(f: FlightFoe, by: FlightHero) -> void:
	score += f.worth
	downed += 1
	if by:
		by.charge(6.0)
	if f.kind != "mine":
		drop("coin", f.spot)
	if f.wave >= 0:
		var g: Array = _groups[f.wave]
		g[1] += 1
		if g[1] == ceili(g[0] * 0.6) and g[2] != "":
			drop(g[2], f.spot + Vector2(0.5, 1.5))

func blast(spot: Vector2, reach: float, by: FlightHero) -> void:
	for f in foes.duplicate():
		if not f.gone and f.can_be_hit() and f.spot.distance_to(spot) < reach:
			f.hit(3, by)
	for i in 6:
		effects.puff(to_world(spot + Vector2.from_angle(i * TAU / 6.0) * reach * 0.5, 0.0), 3)

## A full gauge: washes every shot away and hits everything in sight.
func big_wave(by: FlightHero) -> void:
	AudioManager.play_sfx("splash")
	AudioManager.play_sfx("blast")
	GameState.request_camera_shake(4.0, 0.3)
	shots.clear_foes()
	by.safe = maxf(by.safe, 1.2)
	hud.wave = 0.0
	for i in 40:
		var a := TAU * i / 40.0
		effects.spawn(to_world(by.spot, 0.0), Vector3(cos(a) * 34.0, sin(a) * 34.0, 0), ["chip_4", "ring", "spark_0", "spark_2"], 0.8)
	for f in foes.duplicate():
		if not f.gone and f.can_be_hit():
			f.hit(10 if f is Buzzlebub else 6, by)

func hero_fell() -> void:
	if heroes.all(func(h: FlightHero) -> bool: return h.is_down()):
		failed = true
		_fail_t = 1.4
		AudioManager.play_jingle("die", true)

func retry() -> void:
	hud.close()
	failed = false
	for h in heroes:
		h.revive(h.max_hp)
		h.power = maxi(h.power, section + 1)
	begin(section, _from_boss or boss != null)

func boss_beaten(by: FlightHero) -> void:
	score += boss.worth
	downed += 1
	if by:
		by.charge(20.0)
	shots.clear_foes()
	for f in foes.duplicate():
		if f != boss and not f.gone:
			f.hit(99, by)
	_pending.clear()
	_boss_done = 4.0
	hud.boss = null
	AudioManager.stop_music()
	AudioManager.play_sfx("boss_roar")
	GameState.request_camera_shake(5.0, 0.5)
	talk(info["sections"][section]["boss_end"])

# ------------------------------------------------------------------ frame
func _physics_process(delta: float) -> void:
	if finished:
		return
	time += delta
	if failed:
		_fail_t -= delta
		if _fail_t <= 0.0:
			_fail_t = INF
			hud.open_failed()
	dist += pace * delta
	while _next < _events.size() and dist >= float(_events[_next]["when"]):
		_next += 1
		_happen(_events[_next - 1])
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i][0] -= delta
		if _pending[i][0] <= 0.0:
			_arrive(_pending.pop_at(i))
	_place_camera()
	for h in heroes:
		h.tick(delta)
	for f in foes.duplicate():
		if not f.gone:
			f.tick(delta)
	for t in things.duplicate():
		if not t.gone:
			t.tick(delta)
	shots.tick(delta)
	effects.tick(delta)
	_sweep()
	_onward(delta)

func _sweep() -> void:
	for f in foes:
		if f.gone:
			f.queue_free()
	foes = foes.filter(func(f: FlightFoe) -> bool: return not f.gone)
	for t in things:
		if t.gone:
			t.queue_free()
	things = things.filter(func(t: Flyer) -> bool: return not t.gone)

## The end of a section: its boss, then the cloud, then the next one.
func _onward(delta: float) -> void:
	var s: Dictionary = info["sections"][section]
	if _switching != 0:
		cloud = clampf(cloud + _switching * delta / 0.8, 0.0, 1.0)
		for h in heroes:
			h.safe = maxf(h.safe, 1.0)
		if cloud >= 1.0:
			_switching = -1
			begin(section + 1)
		elif cloud <= 0.0:
			_switching = 0
		return
	if failed or dist < float(s["length"]):
		return
	if s.get("boss", false) and _boss_done < 0.0:
		if boss == null and foes.is_empty():
			boss = Buzzlebub.new()
			_add(boss, boss.spot)
			foes.append(boss)
			hud.show_boss(boss, "BUZZLEBUB")
			AudioManager.play_music("boss")
			AudioManager.play_sfx("boss_roar")
			talk(s["boss_start"])
		return
	if _boss_done > 0.0:
		_boss_done -= delta
		for h in heroes:
			h.safe = 1.0
			if h.is_down():
				h.revive(1)
		if _boss_done > 0.0:
			return
	if section + 1 < info["sections"].size():
		if foes.is_empty() or dist > float(s["length"]) + 30.0:
			_switching = 1
			AudioManager.play_sfx("wind")
	else:
		_finish()

func _finish() -> void:
	finished = true
	var result := {"title": info["title"], "time": time, "coins": coins, "downed": downed, "hits": hits_taken, "score": score}
	result["extra"] = GameState.record_flight(result)
	hud.open_results(result)

## What follows the results: the scene at the fort.
func end_scene() -> String:
	return str(info["ending"]) + ("_duo" if heroes.size() > 1 else "_solo")

func _place_camera() -> void:
	_camera.position = IsoUtils.world_to_screen(to_world(Vector2.ZERO, 0.0)).round()
	terrain.set_camera(_camera.position)
	var c := to_world(Vector2.ZERO, 0.0)
	terrain.show_only_near(Vector2i(int(c.x / 2.0), int(c.y / 2.0)), 26)

func _process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 14.0)
	_camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)).round()

func _unhandled_input(event: InputEvent) -> void:
	if finished or failed or TransitionManager.busy():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		hud.open_pause()
	elif event.is_action_pressed("coop_toggle"):
		toggle_co_op()

## In a browser a click beside the game takes the keyboard away from it, so it pauses.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and OS.has_feature("web"):
		if hud and not (finished or failed or TransitionManager.busy()):
			hud.open_pause()
