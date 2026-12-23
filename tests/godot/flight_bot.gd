extends Node

## Flies through the Lien level, with a simple pilot or with random buttons.
## arguments: players seed frames difficulty pilot|random

const ACTIONS := ["move_left", "move_right", "move_up", "move_down", "attack", "jump", "dash"]

var f: Flight
var _want := {}

func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/name")).ends_with("TEST"):
		print("Start the tests with  python tests/run.py  - it works on a copy, so your save stays safe."); get_tree().quit(1); return
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	seed(int(a[1]))
	GameState.settings["hit_stop"] = false
	GameState.settings["levels"] = a[3]
	GameState.set_player_count(int(a[0]))
	var wild := a[4] == "random"
	_begin()
	var falls := 0
	var flights := 0
	var n := 0
	while n < int(a[2]):
		await get_tree().physics_frame
		n += 1
		if f.finished:
			if not wild:
				break
			get_tree().paused = false
			flights += 1
			f.queue_free()
			_begin()
		elif get_tree().paused:
			falls += 1
			f.retry()
			if wild and randf() < 0.5:       # see all of it, also when flying badly
				f.begin(1, randf() < 0.5)
		if wild and randf() < 0.001:
			f.toggle_co_op()
		if wild and randf() < 0.002 and f.boss:
			f.boss.hit(30, f.heroes[0])
		for h in f.heroes:
			if not h.spot.is_finite() or not FlightHero.BOUNDS.grow(120.0).has_point(Flight.to_screen(h.spot)):
				print("FAIL lost a hero at ", h.spot)
			if wild:
				_mash(h.player_id)
			else:
				_pilot(h)
	print("FLIGHT done %s finished=%s flights=%d seconds=%.0f falls=%d hits=%d downed=%d coins=%d" % [" ".join(a), f.finished, flights, f.time, falls, f.hits_taken, f.downed, f.coins])
	if not wild and not f.finished:
		print("FAIL the pilot did not reach the end")
	if not wild and a[3] != "Hard" and falls > 3:
		print("FAIL too hard: the pilot fell %d times" % falls)
	get_tree().paused = false
	get_tree().quit()

func _begin() -> void:
	f = Flight.new()
	f.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(f)

func _mash(id: int) -> void:
	for n: String in ACTIONS:
		if randf() < 0.05:
			_press(id, n, randf() < 0.5)

func _press(id: int, n: String, on: bool) -> void:
	if on:
		Input.action_press("p%d_%s" % [id, n])
	else:
		Input.action_release("p%d_%s" % [id, n])

## Dodges what is close, otherwise lines up with a target or a pickup. Reacts late and not exactly, like a person.
func _pilot(h: FlightHero) -> void:
	var id := h.player_id
	if randf() < 0.1:
		_want[id] = _choose(h) + Vector2(randf_range(-1, 1), randf_range(-2, 2))
	var d: Vector2 = Flight.to_screen(_want.get(id, h.spot) - h.spot)
	_press(id, "move_left", d.x < -6.0)
	_press(id, "move_right", d.x > 6.0)
	_press(id, "move_up", d.y < -4.0)
	_press(id, "move_down", d.y > 4.0)
	_press(id, "attack", h.aim != null)
	_press(id, "jump", h.gauge >= FlightHero.GAUGE and Engine.get_physics_frames() % 120 == 0)

func _choose(h: FlightHero) -> Vector2:
	var goal := Vector2(h.spot.x, -13.0)
	var best := INF
	for t in f.things:
		if t is FlightPickup and t.spot.y > h.spot.y - 2.0 and t.spot.y < 12.0 and t.spot.distance_to(h.spot) < best:
			best = t.spot.distance_to(h.spot)
			goal.x = t.spot.x
	if h.aim:
		goal.x = h.aim.spot.x
	else:
		for e in f.foes:
			if e.spot.y > h.spot.y + 6.0 and absf(e.spot.x) < 12.0:
				goal.x = e.spot.x
				break
	if h.clear_ahead < 16.0:
		var free := 99.0
		for x in range(-11, 12):
			if f.wall_ahead(Vector2(x, h.spot.y), 22.0) > 20.0 and absf(x - h.spot.x) < absf(free - h.spot.x):
				free = x
		if free < 90.0:
			goal.x = free
	var away := 0.0
	for s in f.shots.list:
		if s.hero == null and s.at.distance_to(h.spot) < 6.0:
			away += signf(h.spot.x - s.at.x + 0.01) * 5.0
	for e in f.foes:
		if h.clear_ahead > 16.0 and e.spot.distance_to(h.spot) < 6.5:
			away += signf(h.spot.x - e.spot.x + 0.01) * 6.0
	return goal + Vector2(away, 0)
