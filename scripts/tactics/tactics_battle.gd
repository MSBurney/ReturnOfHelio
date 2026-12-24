class_name TacticsBattle
extends Node2D

## A turn-based battle, started by touching an enemy on the world map. The rules are in TacticsBoard,
## the battles in data/battles.json. Run scenes/battle.tscn by itself to try the first one.
##
## The field is larger than the screen, so the camera follows the cursor. The map view shows all of it
## from straight above, and everything can be done there as well.

enum S { BUSY, BROWSE, MOVE, MENU, TARGET, RALLY, OVER }

const GROUND := 2                 ## height of the battlefield in blocks
const FIRST_REPEAT := 0.28
const REPEAT := 0.09
const EDGE := 12.0                ## the mouse this close to the edge of the screen moves the camera ...
const PAN := 260.0                ## ... this fast
const FRIEND := Color("3cbcfc")
const ENEMY := Color("fc2850")
const FLAT_COLORS := {".": Color("4c8c3c"), "f": Color("1c5c2c"), "h": Color("9c9c9c"), "b": Color("a8783c"), "w": Color("2454b8"), "r": Color("443838")}
const FLAT_GROUND := {"mine": Color("7c6450"), "ice": Color("8cb8d8")}
const ELEMENT_COLORS := {"fire": Color("f87858"), "ice": Color("3cbcfc"), "wind": Color("58d854")}
const SKILLS := {                 ## shown while pointing at a unit
	"FLIES": "FLIES: CROSSES ANYTHING, GETS NO COVER", "RALLY": "RALLY: LETS A FRIEND ACT AGAIN", "FREEZE": "FREEZE: THE TARGET MISSES A TURN",
	"SPIKES": "SPIKES: HITS BACK HARD. STRIKE FROM AFAR", "HEAL": "HEAL: MENDS ITS FRIENDS. STOP IT FIRST",
	"RAGE": "RAGE: HITS HARDER WHEN BADLY HURT", "SLEEP": "SLEEP: WHOEVER IT HITS MISSES A TURN",
}
const PRIZES := {"serpent": "Serpent", "bush": "Burning Bush", "phocid": "Phocid", "metal": "Metalsaur"}
const HELP := [
	["GOAL", 1], ["DO NOT LOSE YOUR LEADER ★, ANIGI.", 1], ["", 0],
	["MOVE EACH UNIT ONCE PER TURN, THEN ATTACK.", 0], ["{prev}  {next}: SWAP TO ANOTHER UNIT.  {view}: MAP VIEW.", 1], ["SURVIVORS IN REACH HIT BACK AT HALF STRENGTH.", 0], ["", 0],
	["NOT SURE? {back} OPENS A MENU WITH HINT AND UNDO.", 1], ["RED LINES SHOW WHO CAN ATTACK WHOM.", 1], ["", 0],
	["FIRE BEATS ICE, ICE BEATS WIND,", 2], ["WIND BEATS FIRE.", 2],
	["FORESTS AND FORTS PROTECT. FORTS HEAL.", 0], ["FLIES: CROSSES ANYTHING, GETS NO COVER.", 0], ["POINT AT A UNIT TO SEE WHAT ITS SKILL DOES.", 0],
]

var board: TacticsBoard
var info: Dictionary
var state := S.BUSY
var cursor := Vector2i.ZERO
var picked: TacticsBoard.Unit = null

var _terrain: Terrain
var _grid: Node2D
var _marks: Node2D
var _bars: Node2D
var _front: Overlay
var _effects: Effects
var _pops: TextPops
var _camera: Camera2D
var _views: Dictionary = {}              ## TacticsBoard.Unit -> TacticsUnit
var _menu: MenuList
var _help := false
var _after_help := S.BROWSE
var _from := Vector2i.ZERO               ## where the picked unit stood, for taking a move back
var _moves: Dictionary = {}              ## highlighted cells
var _strikes: Dictionary = {}
var _targets: Array[TacticsBoard.Unit] = []
var _aim := 0
var _dangers: Dictionary = {}            ## cell -> enemies that could strike the picked unit there
var _hint: Dictionary = {}               ## the move being suggested, see TacticsBoard.advise()
var _history: Array[Dictionary] = []     ## the field before each move, for undo
var _before: Dictionary = {}
var _report: Array = []                  ## after a win: [name, level before, level now, experience, share of the next level]
var _earned: Dictionary = {}
var _banner := ""
var _banner_note := ""
var _repeat := 0.0
var _stick := StickSteps.new()
var _shake := 0.0
var _goal := Vector2.ZERO                ## where the camera is heading
var _walker: TacticsUnit = null          ## the camera stays with whoever is walking
var _mouse_led := false                  ## pointing with the mouse: the camera only moves at the edges
var _mouse_at := Vector2.ZERO
var _mouse_in := false
var _flat := false                       ## map view
var _trail: Array[Vector2i] = []         ## the way the picked unit would take
var _links: Array = []                   ## [attacker, square it could strike]
var _prey: Array[TacticsBoard.Unit] = [] ## who could be attacked from the square under the cursor
var _t := 0.0

func _ready() -> void:
	info = GameState.battle_info(GameState.battle)
	board = TacticsBoard.new(info, GameState.settings["battles"], GameState.army)
	_build_field()
	for u in board.units:
		var v := TacticsUnit.new()
		var look: Variant = TacticsBoard.CLASSES[u.kind]["look"]
		if u.kind == "hero":
			u.name = GameState.HEROES[GameState.hero]
			look = [GameState.hero, "default"]
		add_child(v)
		v.show_unit(u, look)
		v.place(u.cell, GROUND * Tiles.BLOCK)
		_views[u] = v
	_bars = _layer(4055, _draw_bars)
	_effects = Effects.new()
	add_child(_effects)
	_pops = TextPops.new()
	add_child(_pops)
	_camera = Camera2D.new()
	add_child(_camera)
	_camera.make_current()
	var ui := CanvasLayer.new()
	add_child(ui)
	_front = Overlay.new()
	_front.draw.connect(_draw_front)
	ui.add_child(_front)
	GameState.camera_shake_requested.connect(func(amount: float, _time: float) -> void: _shake = maxf(_shake, amount))
	cursor = board.leader(TacticsBoard.HERO).cell
	_look(cursor)
	_move_camera(100.0)
	AudioManager.play_music(str(info.get("music", "boss")))
	_begin()

func _layer(z: int, painter: Callable) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	n.draw.connect(painter)
	add_child(n)
	return n

## Turns the battle's letters into an ordinary room, so it looks like the rest of the game.
func _build_field() -> void:
	var n := TacticsUnit.SPREAD
	var r := RoomData.create("field", board.w * n, board.h * n)
	for y in board.h * n:
		for x in board.w * n:
			var k := str(board.rows[y / n])[x / n]
			r.put(x, y, GROUND, {"w": Tiles.WATER, "b": Tiles.PATH, "h": Tiles.PATH}.get(k, Tiles.GROUND))
	_terrain = Terrain.new()
	add_child(_terrain)
	_terrain.show_room(r, str(info.get("theme", "grass")))
	_grid = _layer(-1, _draw_grid)
	_marks = _layer(0, _draw_marks)
	for y in board.h:
		for x in board.w:
			var deco: String = {"f": {"mine": "mushroom", "ice": "snowman"}.get(info.get("theme", "grass"), "bush"), "r": "rock"}.get(str(board.rows[y])[x], "")
			if deco == "":
				continue
			# Trees keep to the sides, so that they hide neither who stands here nor who stands behind.
			for o: Vector2 in [Vector2(-1.2, 1.2), Vector2(1.2, -1.2)] if deco != "rock" else [Vector2(-0.7, -0.7), Vector2(-0.6, 1.0), Vector2(1.0, -0.6)]:
				var e := ObjectDB.create(deco)
				add_child(e)
				e.setup({"t": deco})
				e.world_pos = TacticsUnit.spot(Vector2i(x, y), GROUND * Tiles.BLOCK) + Vector3(o.x, o.y, 0)
				e.sync()

# ------------------------------------------------------------------ turns
func _begin() -> void:
	await _wait(0.5)
	if not GameState.battle_help_seen:
		GameState.battle_help_seen = true
		_help = true
		_after_help = S.BUSY
		while _help:
			await _frame()
	_phase(TacticsBoard.HERO)

func _phase(side: int) -> void:
	state = S.BUSY
	picked = null
	_refresh()
	var healed := board.begin_phase(side)
	if side == TacticsBoard.HERO:
		AudioManager.play_sfx("alert")
		var who := "PLAYER %d COMMANDS" % (2 - board.turn % 2) if GameState.player_count > 1 else ""
		await _say(_turn_text(), who if who != "" else "YOUR MOVE", 0.8)
	else:
		await _say("ENEMY TURN", "", 0.6)
	for x: Array in healed:
		var v: TacticsUnit = _views[x[0]]
		_effects.sparkle(v.world_pos + Vector3(0, 0, 10), 8)
		_pops.pop(v.world_pos + Vector3(0, 0, 18), "+%d" % x[1], UI.GREEN)
		AudioManager.play_sfx("heart")
		await _wait(0.5)
	if side == TacticsBoard.HERO:
		if board.all_done(side):
			_end_turn()
		else:
			_browse()
		return
	for u in board.side_units(side):
		if u.acted or not u.alive():
			continue
		var p := board.plan(u)
		if p["to"] == u.cell and p["target"] == null:
			u.acted = true
			continue
		cursor = u.cell
		await _arrive(0.25)
		await _walk(u, p["to"])
		if p["target"]:
			cursor = (p["target"] as TacticsBoard.Unit).cell
			await _arrive(0.25)
			if (p["target"] as TacticsBoard.Unit).side == side:
				await _mend(u, p["target"])
			else:
				await _fight(u, p["target"])
			if board.winner() >= 0:
				_finish()
				return
		u.acted = true
		await _wait(0.15)
	board.end_phase(side)
	if board.winner() >= 0:
		_finish()
		return
	_phase(TacticsBoard.HERO)

func _end_turn() -> void:
	state = S.BUSY
	board.end_phase(TacticsBoard.HERO)
	_phase(TacticsBoard.FOE)

func _browse() -> void:
	state = S.BROWSE
	picked = null
	_refresh()

## After a unit has done something.
func _acted() -> void:
	picked = null
	_hint = {}
	if board.winner() >= 0:
		_finish()
	elif board.all_done(TacticsBoard.HERO):
		await _wait(0.3)
		_end_turn()
	else:
		_browse()

# ------------------------------------------------------------------ actions on the field
func _walk(u: TacticsBoard.Unit, to: Vector2i) -> void:
	var v: TacticsUnit = _views[u]
	var cells := board.path(u, to)
	_walker = v
	for c in cells:
		v.face = Vector2(c - u.cell)
		var leap: bool = v.hero and (board.terrain(c)["cost"] == 0 or board.terrain(u.cell)["cost"] == 0)
		v.anim = "jump" if leap else "walk"
		if leap:
			AudioManager.play_sfx("jump", -6.0)
		var from := v.world_pos
		var goal := TacticsUnit.spot(c, from.z)
		var time := 0.24 if leap else 0.17
		var k := 0.0
		while k < 1.0:
			k = minf(k + get_process_delta_time() * _speed() / time, 1.0)
			v.world_pos = from.lerp(goal, k)
			v.lift = sin(k * PI) * 13.0 if leap else 0.0
			await _frame()
		u.cell = c
	v.anim = "idle"
	v.lift = 0.0
	v.place(u.cell, v.world_pos.z)
	_walker = null

func _fight(a: TacticsBoard.Unit, d: TacticsBoard.Unit) -> void:
	var va: TacticsUnit = _views[a]
	var vd: TacticsUnit = _views[d]
	va.look_at_cell(d.cell)
	vd.look_at_cell(a.cell)
	var f := board.forecast(a, a.cell, d)
	var raging := [a, d].filter(func(u: TacticsBoard.Unit) -> bool: return u.raging())
	await _strike(va, vd, f["hit"], f["edge"])
	if f["back"] > 0:
		await _wait(0.2)
		await _strike(vd, va, f["back"], 1.0)
	board.settle(a, d, f)
	if f["freezes"]:
		var ice: bool = d.trouble == "FROZEN"
		AudioManager.play_sfx("freeze" if ice else "powerdown")
		_effects.chips(vd.world_pos + Vector3(0, 0, 10), "chip_4" if ice else "zzz", 10 if ice else 4)
		_pops.pop(vd.world_pos + Vector3(0, 0, 18), d.trouble + "!", ELEMENT_COLORS["ice"])
		await _wait(0.4)
	for u: TacticsBoard.Unit in [d, a]:
		if u.alive() and u.raging() and not raging.has(u):
			AudioManager.play_sfx("alert")
			_pops.pop((_views[u] as TacticsUnit).world_pos + Vector3(0, 0, 18), "RAGE!", UI.PINK)
			await _wait(0.4)
	for v: TacticsUnit in [vd, va]:
		if not v.unit.alive():
			await _fall(v)
	await _wait(0.15)

func _mend(a: TacticsBoard.Unit, d: TacticsBoard.Unit) -> void:
	var va: TacticsUnit = _views[a]
	var vd: TacticsUnit = _views[d]
	va.look_at_cell(d.cell)
	va.strike_pose(true)
	AudioManager.play_sfx("heart")
	_effects.sparkle(vd.world_pos + Vector3(0, 0, 10), 10)
	_pops.pop(vd.world_pos + Vector3(0, 0, 18), "+%d" % board.heal(a, d), UI.GREEN)
	await _wait(0.45)
	va.strike_pose(false)
	await _wait(0.15)

func _strike(a: TacticsUnit, d: TacticsUnit, amount: int, edge: float) -> void:
	var to := Vector2(d.world_pos.x - a.world_pos.x, d.world_pos.y - a.world_pos.y)
	a.squash = Vector2(1.25, 0.75)
	await _wait(0.12)
	a.strike_pose(true)
	if TacticsBoard.distance(a.unit.cell, d.unit.cell) > 1:
		AudioManager.play_sfx("fire" if a.unit.element == "fire" and a.hero else ("shoot" if a.unit.side == TacticsBoard.FOE else "fire"))
		var shot: Array = ["spit"] if a.model else (["spark_0", "spark_1"] if a.unit.side == TacticsBoard.FOE else ["fireball_0", "fireball_1", "fireball_0", "fireball_1"])
		_effects.spawn(a.world_pos + Vector3(0, 0, 9), Vector3(to.x, to.y, 0) / 0.26, shot, 0.26)
		await _wait(0.26)
	else:
		AudioManager.play_sfx("attack")
		var home := a.world_pos
		for k: float in [0.25, 0.5]:
			a.world_pos = home + Vector3(to.x, to.y, 0) * k
			await _wait(0.04)
		a.home = home
	d.unit.hp -= amount
	d.flash = 0.14
	d.squash = Vector2(1.35, 0.65)
	AudioManager.play_sfx("hit" if edge <= 1.0 else "boss_hit")
	_effects.burst(d.world_pos + Vector3(0, 0, 9), "chip_1", 6)
	_pops.pop(d.world_pos + Vector3(0, 0, 18), str(amount) + ("!" if edge > 1.0 else ""), UI.GOLD if edge > 1.0 else UI.WHITE)
	GameState.request_camera_shake(3.0 if edge > 1.0 else 1.5, 0.12)
	await _wait(0.16)
	a.world_pos = a.home
	a.strike_pose(false)
	await _wait(0.2)

func _fall(v: TacticsUnit) -> void:
	AudioManager.play_sfx("enemy_die")
	_effects.burst(v.world_pos + Vector3(0, 0, 8), "chip_1" if v.unit.side == TacticsBoard.FOE else "chip_2", 10)
	_effects.puff(v.world_pos, 6, 4.0)
	v.visible = false
	await _wait(0.35)

# ------------------------------------------------------------------ the end
func _finish() -> void:
	state = S.OVER
	picked = null
	_refresh()
	var won := board.winner() == TacticsBoard.HERO
	AudioManager.play_jingle("clear" if won else "die", true)
	if won:
		for u in board.side_units(TacticsBoard.FOE):
			_fall(_views[u])
			u.hp = 0
		for u in board.side_units(TacticsBoard.HERO):
			u.acted = false
			(_views[u] as TacticsUnit).anim = "cheer"
	var held := won and board.survive > 0 and board.turn > board.survive
	await _say("VICTORY!" if won else "DEFEAT", ("THEY GIVE UP!" if held else "") if won else "ANIGI HAS FALLEN", 2.2, false)
	if won:
		_make_report()
		AudioManager.play_sfx("powerup" if _report.any(func(r: Array) -> bool: return r[2] > r[1]) else "tally")
		while not _report.is_empty():
			await _frame()
		var items: Array = []
		for f: String in PRIZES:
			items.append({"label": PRIZES[f], "left": true, "act": _take.bind(f)})
		_open(items, 170, Vector2(213, 92), "TAKE A POWER-UP")
	else:
		var again: Array = []
		if not _history.is_empty():
			again.append({"label": "Redo This Turn", "act": _redo_turn})
		if board.difficulty != TacticsBoard.LEVELS.keys()[0]:
			again.append({"label": "Restart, Easier", "act": _try_easier})
		again.append_array([
			{"label": "Restart", "act": GameState.start_battle.bind(GameState.battle, GameState.battle_to)},
			{"label": "Back to Map", "act": GameState.leave_battle},
		])
		_open(again, 170, Vector2(213, 92), "TRY AGAIN?")

## Everyone's experience, for the screen after a win. It only counts once the prize is taken.
func _make_report() -> void:
	for u in board.units:
		if u.side != TacticsBoard.HERO:
			continue
		var before := int(GameState.army.get(u.kind, board.usual))
		var gained := u.xp + (TacticsBoard.XP_WIN if u.alive() else 0)
		var now := mini(before + gained, TacticsBoard.XP_LEVEL * (TacticsBoard.MAX_LEVEL - 1))
		_earned[u.kind] = now
		var level := TacticsBoard.level_for(now)
		var share := 1.0 if level == TacticsBoard.MAX_LEVEL else float(now % TacticsBoard.XP_LEVEL) / TacticsBoard.XP_LEVEL
		_report.append([u.name, TacticsBoard.level_for(before), level, now - before, share])

func _take(form: String) -> void:
	AudioManager.play_sfx("powerup")
	GameState.army.merge(_earned, true)
	GameState.win_battle(form)

# ------------------------------------------------------------------ input
func _process(delta: float) -> void:
	_t += delta
	_effects.tick(delta * _speed())
	_pops.tick(delta)
	_shake = move_toward(_shake, 0.0, delta * 20.0)
	_camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)).round()
	_marks.queue_redraw()
	_bars.queue_redraw()
	if not TransitionManager.busy() and not _help:
		_steer(delta)
	_move_camera(delta)

func _steer(delta: float) -> void:
	if state not in [S.BROWSE, S.MOVE, S.TARGET, S.RALLY]:
		return
	var stick_used := StickSteps.pad().length() > 0.2       # steps one square per push, see StickSteps
	if not stick_used:
		_stick.hold(Vector2.ZERO)
	var fresh := Vector2i.ZERO
	var held := Vector2i.ZERO
	var keys := ["ui_up", "ui_right", "ui_down", "ui_left"]       # same order as Tiles.DIRS
	for i in 4:
		if stick_used:
			continue
		if Input.is_action_just_pressed(keys[i]):
			fresh += Tiles.DIRS[i]
		if Input.is_action_pressed(keys[i]):
			held += Tiles.DIRS[i]
	var step := fresh
	if stick_used:
		var s := _stick.step(StickSteps.pad(), delta)
		if s != Vector2i.ZERO:
			step = Tiles.DIRS[[Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT].find(s)]
	_repeat -= delta
	if fresh != Vector2i.ZERO:
		_repeat = FIRST_REPEAT
	elif held != Vector2i.ZERO and _repeat <= 0.0:
		_repeat = REPEAT
		step = held
	if step == Vector2i.ZERO:
		return
	_mouse_led = false
	if state == S.TARGET or state == S.RALLY:
		_choose_target(_aim + (1 if step.x + step.y > 0 or step == Vector2i(1, -1) else -1))
		return
	var c := (cursor + step).clamp(Vector2i.ZERO, Vector2i(board.w - 1, board.h - 1))
	if c != cursor:
		cursor = c
		AudioManager.play_sfx("ui_move", -6.0)
		_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if TransitionManager.busy():
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var back: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT
	var swap := int(event.is_action_pressed("unit_next")) - int(event.is_action_pressed("unit_prev"))
	if swap != 0 and not _help and _report.is_empty():
		get_viewport().set_input_as_handled()
		_swap(swap)
		return
	if _help:
		if click or back or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			AudioManager.play_sfx("ui_accept")
			_help = false
			state = _after_help
		return
	if not _report.is_empty():
		if click or back or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			AudioManager.play_sfx("ui_accept")
			_report = []
		return
	if state not in [S.BROWSE, S.MOVE, S.TARGET, S.RALLY]:
		return
	if event.is_action_pressed("battle_view"):
		get_viewport().set_input_as_handled()
		_switch_view()
		return
	if event is InputEventMouseMotion or click:
		_mouse_at = (event as InputEventMouse).position
		_mouse_led = true
		_mouse_in = true
		var on_field := _point(_mouse_at)
		if click and not on_field:
			return
	if click or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_accept()
	elif back or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_cancel()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mouse_in = false

## The square at a point of the screen.
func _square(p: Vector2) -> Vector2i:
	if _flat:
		var r := _flat_rect()
		return Vector2i(((p - r.position) / (r.size.x / board.w)).floor())
	var at := p - UI.SCREEN * 0.5 + _camera.position
	if state != S.MOVE:                     # people click on a character, not on the ground under its feet
		var best: TacticsUnit = null
		for v: TacticsUnit in _views.values():
			if v.visible and Rect2(-11, -30, 22, 32).has_point(at - v.position) and (best == null or v.depth() > best.depth()):
				best = v
		if best:
			return best.unit.cell
	var w := IsoUtils.screen_to_world(at, GROUND * Tiles.BLOCK) / (Tiles.CELL * TacticsUnit.SPREAD)
	return Vector2i(floori(w.x), floori(w.y))

## Moves the cursor to the mouse. Returns false if there is nothing to click there.
func _point(p: Vector2) -> bool:
	var c := _square(p)
	if not board.inside(c):
		return false
	if state == S.TARGET or state == S.RALLY:
		for i in _targets.size():
			if _targets[i].cell == c:
				if i != _aim:
					_choose_target(i)
				return true
		return false
	if c != cursor:
		cursor = c
		_refresh()
	return true

func _accept() -> void:
	match state:
		S.BROWSE:
			var u := board.unit_at(cursor)
			if u and u.side == TacticsBoard.HERO and not u.acted:
				AudioManager.play_sfx("ui_accept")
				_pick(u)
			elif u and u.side == TacticsBoard.HERO:
				AudioManager.play_sfx("ui_error")
			else:
				_field_menu()
		S.MOVE:
			if not _moves.has(cursor):
				AudioManager.play_sfx("ui_error")
				return
			AudioManager.play_sfx("ui_accept")
			state = S.BUSY
			_refresh()
			await _walk(picked, cursor)
			_action_menu()
		S.TARGET:
			AudioManager.play_sfx("ui_accept")
			state = S.BUSY
			_history.append(_before)
			var d := _targets[_aim]
			_refresh()
			await _fight(picked, d)
			_acted()
		S.RALLY:
			var friend := _targets[_aim]
			state = S.BUSY
			_history.append(_before)
			_refresh()
			board.rally(picked, friend)
			var v: TacticsUnit = _views[friend]
			AudioManager.play_sfx("respawn")
			_effects.sparkle(v.world_pos + Vector3(0, 0, 8), 12)
			_pops.pop(v.world_pos + Vector3(0, 0, 18), "GO AGAIN!", UI.GOLD)
			await _wait(0.4)
			_acted()

func _cancel() -> void:
	match state:
		S.BROWSE:
			_field_menu()
		S.MOVE:
			AudioManager.play_sfx("ui_cancel")
			_hint = {}
			cursor = picked.cell
			_browse()
		S.TARGET, S.RALLY:
			AudioManager.play_sfx("ui_cancel")
			_action_menu()

func _pick(u: TacticsBoard.Unit) -> void:
	picked = u
	_from = u.cell
	_before = board.snapshot()
	_dangers = board.danger(u)
	state = S.MOVE
	if not _mouse_led:
		_look(u.cell)
	_refresh()

## Shoulder buttons: on to the next party member who can still act, whatever was being planned.
## While aiming they go through the targets instead.
func _swap(way: int) -> void:
	if state == S.TARGET or state == S.RALLY:
		_choose_target(_aim + way)
		return
	if state != S.BROWSE and state != S.MOVE and not (state == S.MENU and picked):
		return
	var ready := board.side_units(TacticsBoard.HERO).filter(func(u: TacticsBoard.Unit) -> bool: return not u.acted)
	var now := picked if picked else board.unit_at(cursor)
	var i := ready.find(now)
	if ready.is_empty() or (ready.size() == 1 and i == 0 and picked):
		AudioManager.play_sfx("ui_error")
		return
	if state == S.MENU:                    # moved but not decided yet: step back first
		_take_back()
	_hint = {}
	var next: TacticsBoard.Unit = ready[posmod(i + way, ready.size()) if i >= 0 else (0 if way > 0 else ready.size() - 1)]
	cursor = next.cell
	_mouse_led = false
	AudioManager.play_sfx("ui_move")
	_pick(next)

func _choose_target(i: int) -> void:
	_aim = posmod(i, _targets.size())
	cursor = _targets[_aim].cell
	(_views[picked] as TacticsUnit).look_at_cell(cursor)
	AudioManager.play_sfx("ui_move", -6.0)

# ------------------------------------------------------------------ menus
func _open(items: Array, width: float, at: Vector2, title: String = "") -> MenuList:
	_close()
	_menu = MenuList.new()
	_menu.setup(items, width, at, title)
	_front.add_child(_menu)
	return _menu

func _close() -> void:
	if _menu:
		_menu.queue_free()
		_menu = null

func _action_menu() -> void:
	state = S.MENU
	cursor = picked.cell
	_refresh()
	var items: Array = []
	if not board.targets(picked, picked.cell).is_empty():
		items.append({"label": "Attack", "act": _pick_target.bind(S.TARGET)})
	if not board.rally_targets(picked, picked.cell).is_empty():
		items.append({"label": "Rally", "act": _pick_target.bind(S.RALLY)})
	items.append({"label": "Wait", "act": func() -> void:
		_close()
		_history.append(_before)
		picked.acted = true
		_acted()})
	var at := _on_screen(picked.cell)
	_open(items, 92, Vector2(at.x + (76.0 if at.x < 250.0 else -76.0), clampf(at.y - 40.0, 34.0, 120.0))).cancelled.connect(_take_back)

func _pick_target(next: S) -> void:
	_close()
	_targets = board.targets(picked, picked.cell) if next == S.TARGET else board.rally_targets(picked, picked.cell)
	state = next
	_choose_target(maxi(_targets.find(_hint.get("target")), 0))

## Changed your mind: the unit returns to where it started.
func _take_back() -> void:
	_close()
	picked.cell = _from
	(_views[picked] as TacticsUnit).place(_from, GROUND * Tiles.BLOCK)
	cursor = _from
	state = S.MOVE
	_refresh()

func _field_menu() -> void:
	state = S.MENU
	AudioManager.play_sfx("ui_accept")
	_open([
		{"label": "Hint", "act": _give_hint},
		{"label": "Undo", "off": _history.is_empty(), "act": _undo},
		{"label": "End Turn", "act": func() -> void:
			_close()
			_history.append(board.snapshot())
			_end_turn()},
		{"label": "Map View", "act": func() -> void:
			_resume()
			_switch_view()},
		{"label": "How to Play", "act": func() -> void:
			_close()
			_after_help = S.BROWSE
			_help = true},
		{"label": "Retreat", "act": _ask_retreat},
		{"label": "Resume", "act": _resume},
	], 130, Vector2(213, 64), str(info["title"]).to_upper()).cancelled.connect(_resume)

## Picks a unit and points at a good move. The player still decides.
func _give_hint() -> void:
	_close()
	var h := board.advise(TacticsBoard.HERO)
	if h.is_empty():
		_browse()
		return
	_mouse_led = false
	_pick(h["unit"])
	_hint = h
	cursor = h["to"]
	_refresh()

func _undo() -> void:
	_close()
	_rewind(_history.pop_back())

## After a defeat: back to the start of the turn that went wrong.
func _redo_turn() -> void:
	_close()
	var s: Dictionary = _history.pop_back()
	while not _history.is_empty() and _history.back()["turn"] == s["turn"]:
		s = _history.pop_back()
	_rewind(s)

func _rewind(s: Dictionary) -> void:
	board.restore(s)
	for u: TacticsBoard.Unit in _views:
		var v: TacticsUnit = _views[u]
		v.visible = u.alive()
		v.anim = "idle"
		v.strike_pose(false)
		v.place(u.cell, GROUND * Tiles.BLOCK)
	_hint = {}
	AudioManager.play_music(str(info.get("music", "boss")))
	AudioManager.play_sfx("respawn")
	cursor = board.leader(TacticsBoard.HERO).cell
	_mouse_led = false
	_look(cursor)
	_browse()

func _try_easier() -> void:
	var names := TacticsBoard.LEVELS.keys()
	GameState.set_setting("battles", names[maxi(names.find(board.difficulty) - 1, 0)])
	GameState.start_battle(GameState.battle, GameState.battle_to)

func _ask_retreat() -> void:
	_open([
		{"label": "Keep Fighting", "act": _resume},
		{"label": "Retreat", "act": GameState.leave_battle},
	], 150, Vector2(213, 92), "LEAVE THE BATTLE?").cancelled.connect(_resume)

func _resume() -> void:
	_close()
	_browse()

# ------------------------------------------------------------------ helpers
## Holding the accept button hurries things along while you wait.
func _speed() -> float:
	return 3.0 if state == S.BUSY and Input.is_action_pressed("ui_accept") else 1.0

func _frame() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		await tree_entered               # the battle was left meanwhile; go no further

func _wait(time: float) -> void:
	while time > 0.0:
		await _frame()
		time -= get_process_delta_time() * _speed()

func _say(text: String, note: String, time: float, clear: bool = true) -> void:
	_banner = text
	_banner_note = note
	await _wait(time)
	if clear:
		await _wait(0.1)
	_banner = ""

## Work out which cells to light up.
func _refresh() -> void:
	_moves = {}
	_strikes = {}
	_trail = []
	_links = []
	_prey = []
	var u: TacticsBoard.Unit = null
	if state == S.MOVE:
		u = picked
	elif state == S.BROWSE:
		u = board.unit_at(cursor)
		if u and u.side == TacticsBoard.HERO and u.acted:
			u = null
	if u and not u.frozen:
		_moves = board.destinations(u)
		_strikes = board.threat(u)
	if state == S.MOVE and _moves.has(cursor):
		_trail = board.path(picked, cursor)
		_prey = board.targets(picked, cursor)
		for e: TacticsBoard.Unit in _dangers.get(cursor, []):
			_links.append([e, cursor])
	elif state == S.BROWSE and u and u.side == TacticsBoard.FOE:
		for o in board.side_units(TacticsBoard.HERO):
			if _strikes.has(o.cell):
				_links.append([u, o.cell])
	elif state == S.BROWSE and u:
		for e: TacticsBoard.Unit in board.danger(u).get(cursor, []):
			_links.append([e, cursor])

## The middle of a square, where it lies on the field ...
func _mid(c: Vector2i) -> Vector2:
	return IsoUtils.world_to_screen(TacticsUnit.spot(c, GROUND * Tiles.BLOCK))

## ... and on the screen, once the camera is there.
func _on_screen(c: Vector2i) -> Vector2:
	if _flat:
		return _flat_mid(c)
	return _mid(c) - _goal + UI.SCREEN * 0.5

# ------------------------------------------------------------------ camera
## Puts a square in the middle of the screen, as far as the edge of the field allows.
func _look(c: Vector2i) -> void:
	_goal = _in_bounds(_mid(c) - Vector2(0, 6))

func _in_bounds(p: Vector2) -> Vector2:
	var s := Tiles.CELL * TacticsUnit.SPREAD
	var top := GROUND * Tiles.BLOCK
	var r := Rect2(-board.h * s * 8.0, -top, (board.w + board.h) * s * 8.0, (board.w + board.h) * s * 4.0).grow_individual(-172, -50, -172, -60)
	return p.clamp(r.position, r.end)

func _move_camera(delta: float) -> void:
	var steering := state in [S.BROWSE, S.MOVE, S.TARGET, S.RALLY]
	if steering and _mouse_led:
		if _mouse_in and not _flat and not _help and state != S.TARGET and state != S.RALLY:
			var way := Vector2(float(_mouse_at.x > UI.SCREEN.x - EDGE) - float(_mouse_at.x < EDGE), float(_mouse_at.y > UI.SCREEN.y - EDGE) - float(_mouse_at.y < EDGE))
			if way != Vector2.ZERO:
				_goal = _in_bounds(_goal + way * PAN * delta)
				_point(_mouse_at)
	elif state != S.MENU and state != S.OVER:
		var at := (_walker.position if _walker else _mid(cursor)) - Vector2(0, 6)
		var slack := Vector2(80, 34) if steering else Vector2(48, 20)
		_goal = _in_bounds(_goal.clamp(at - slack, at + slack))
	_camera.position = _camera.position.lerp(_goal, 1.0 - exp(-9.0 * delta * _speed()))
	if _camera.position.distance_to(_goal) < 0.6:
		_camera.position = _goal
	_camera.force_update_scroll()
	_terrain.set_camera(_camera.position)

## Waits until the camera shows what is going on, and at least a moment.
func _arrive(least: float) -> void:
	await _wait(least)
	for i in 60:
		if _camera.position.distance_to(_goal) < 12.0:
			return
		await _frame()

func _switch_view() -> void:
	_flat = not _flat
	AudioManager.play_sfx("ui_move")
	if not _flat:
		_mouse_led = false
		_look(cursor)

# ------------------------------------------------------------------ drawing
func _diamond(ci: CanvasItem, c: Vector2i, inset: float, color: Color) -> void:
	var m := _mid(c)
	var a := Vector2(32.0 - inset * 2.0, 0)
	var b := Vector2(0, 16.0 - inset)
	ci.draw_colored_polygon(PackedVector2Array([m - a, m - b, m + a, m + b]), color)

## Lights up a square: a tint with a brighter rim, so that neighbours stay apart.
func _light(ci: CanvasItem, c: Vector2i, color: Color) -> void:
	_diamond(ci, c, 1.0, color)
	var m := _mid(c)
	ci.draw_polyline(PackedVector2Array([m - Vector2(28, 0), m - Vector2(0, 14), m + Vector2(28, 0), m + Vector2(0, 14), m - Vector2(28, 0)]), Color(color.lightened(0.35), 0.8), 1.0)

## Outlines of the squares, and every other one a little darker: the ground's own pattern is smaller than a square.
func _draw_grid() -> void:
	var ci := _grid
	for y in board.h:
		for x in board.w:
			if (x + y) % 2 == 0:
				_diamond(ci, Vector2i(x, y), 0.0, Color(0, 0, 0.1, 0.13))
			if str(board.rows[y])[x] == "r":
				_diamond(ci, Vector2i(x, y), 1.0, Color(0, 0, 0.05, 0.6))
	var half := Vector2(32, 16)
	for i in board.w + 1:
		ci.draw_line(_mid(Vector2i(i, 0)) + half * Vector2(0, -1), _mid(Vector2i(i, board.h - 1)) + half * Vector2(-1, 0), Color(0, 0, 0.1, 0.45), 1.0)
	for i in board.h + 1:
		ci.draw_line(_mid(Vector2i(0, i)) + half * Vector2(0, -1), _mid(Vector2i(board.w - 1, i)) + half * Vector2(1, 0), Color(0, 0, 0.1, 0.45), 1.0)

## A flat ring on the ground that tells the sides apart.
func _ring(ci: CanvasItem, at: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		pts.append(at + Vector2(cos(i * TAU / 24.0) * 17.0, sin(i * TAU / 24.0) * 8.5))
	ci.draw_colored_polygon(pts, Color(color.darkened(0.55), 0.75))
	pts.append(pts[0])
	ci.draw_polyline(pts, Color.BLACK, 4.0)
	ci.draw_polyline(pts, color, 2.0)

## A curved line from an attacker to a square, with a light running along it.
func _link(ci: CanvasItem, from: Vector2, to: Vector2, up: float) -> void:
	var pts := PackedVector2Array()
	for i in 25:
		var k := i / 24.0
		pts.append(from.lerp(to, k) - Vector2(0, sin(k * PI) * up))
	ci.draw_polyline(pts, Color.BLACK, 4.0)
	ci.draw_polyline(pts, ENEMY, 2.0)
	var at := int(_t * 26.0) % 30
	if at < 23:
		ci.draw_polyline(pts.slice(at, at + 3), Color("fcc4b0"), 2.0)

func _path_line(ci: CanvasItem, pts: PackedVector2Array) -> void:
	if pts.size() < 2:
		return
	var tip := pts[-1]
	var d := (tip - pts[-2]).normalized()
	var side := Vector2(-d.y, d.x * (1.0 if _flat else 0.5))
	pts[-1] = tip - d * 4.0
	ci.draw_polyline(pts, Color.BLACK, 5.0)
	ci.draw_colored_polygon(PackedVector2Array([tip + d * 5.0, tip - d * 6.0 + side * 9.0, tip - d * 6.0 - side * 9.0]), Color.BLACK)
	ci.draw_polyline(pts, UI.WHITE, 2.0)
	ci.draw_colored_polygon(PackedVector2Array([tip + d * 3.0, tip - d * 4.0 + side * 6.0, tip - d * 4.0 - side * 6.0]), UI.WHITE)

## What a square is lit up in, or nothing.
func _mark_color(c: Vector2i) -> Color:
	if state == S.MOVE and not _hint.is_empty() and c == _hint["to"] and int(_t * 4.0) % 2 == 0:
		return Color(0.97, 0.85, 0.2, 0.9)
	if state == S.TARGET or state == S.RALLY:
		for u in _targets:
			if u.cell == c:
				return Color(0.97, 0.22, 0.0, 0.6) if state == S.TARGET else Color(0.35, 0.85, 0.33, 0.6)
	if _moves.has(c):
		if state == S.MOVE and _dangers.has(c):
			return Color(0.72, 0.15, 0.85, 0.65)
		var u := board.unit_at(cursor) if state == S.BROWSE else null
		return Color(1.0, 0.88, 0.1, 0.62) if u and u.side == TacticsBoard.FOE else Color(0.1, 0.4, 1.0, 0.68)
	return Color(0.95, 0.05, 0.15, 0.72) if _strikes.has(c) else Color.TRANSPARENT

func _draw_marks() -> void:
	for y in board.h:                       # forts: low stone posts, so nobody is hidden behind them
		for x in board.w:
			var c := Vector2i(x, y)
			var lit := _mark_color(c)
			if lit.a > 0.0:
				_light(_marks, c, lit)
			if str(board.rows[y])[x] == "h":
				for o: Vector2 in [Vector2(0, -13), Vector2(-26, 0), Vector2(26, 0), Vector2(-13, -7), Vector2(13, -7), Vector2(-13, 7), Vector2(13, 7)]:
					var p := (_mid(c) + o - Vector2(4, 7)).round()
					_marks.draw_rect(Rect2(p, Vector2(8, 10)), Color.BLACK)
					_marks.draw_rect(Rect2(p + Vector2(1, 1), Vector2(6, 8)), Color("7c7c7c"))
					_marks.draw_rect(Rect2(p + Vector2(1, 1), Vector2(6, 2)), Color("fcfcfc"))
	for v: TacticsUnit in _views.values():
		if v.visible:
			_ring(_marks, v.position, _team_color(v.unit))
	if _trail.size() > 0:
		var pts := PackedVector2Array([_mid(picked.cell)])
		for c in _trail:
			pts.append(_mid(c))
		_path_line(_marks, pts)
	if state != S.OVER:
		var m := _mid(cursor)
		var g := 1.0 if int(_t * 4.0) % 2 == 0 else 0.0
		var pts := PackedVector2Array([m + Vector2(-32 - g, 0), m + Vector2(0, -16 - g), m + Vector2(32 + g, 0), m + Vector2(0, 16 + g), m + Vector2(-32 - g, 0)])
		_marks.draw_polyline(pts, Color.BLACK, 4.0)
		_marks.draw_polyline(pts, UI.WHITE if state != S.BUSY else UI.DIM, 2.0)

func _team_color(u: TacticsBoard.Unit) -> Color:
	if u == picked:
		return UI.GOLD
	return ENEMY if u.side == TacticsBoard.FOE else (Color("9c9c9c") if u.acted else FRIEND)

func _draw_bars() -> void:
	if not _flat:
		for l: Array in _links:
			_link(_bars, (_views[l[0]] as TacticsUnit).position - Vector2(0, 14), _mid(l[1]) - Vector2(0, 2), 34.0)
	var named := board.unit_at(cursor) if state != S.OVER and _walker == null and not _pops.busy() else null
	for u: TacticsBoard.Unit in _views:
		var v: TacticsUnit = _views[u]
		if not v.visible:
			continue
		var p := v.position + Vector2(-11, 7)
		_bars.draw_rect(Rect2(p, Vector2(22, 4)), Color.BLACK)
		var k := float(u.hp) / u.max_hp
		_bars.draw_rect(Rect2(p + Vector2(1, 1), Vector2(maxf(roundf(20.0 * k), 1.0 if u.hp > 0 else 0.0), 2)), UI.GREEN if u.side == TacticsBoard.HERO else Color("f83800"))
		if u.element != "":
			_bars.draw_rect(Rect2(p + Vector2(-6, -1), Vector2(6, 6)), Color.BLACK)
			_bars.draw_rect(Rect2(p + Vector2(-5, 0), Vector2(4, 4)), ELEMENT_COLORS[u.element])
		if u.frozen and u.trouble == "ASLEEP":
			Sprites.draw(_bars, "zzz", v.position + Vector2(9, -26 - roundi(sin(_t * 3.0) * 2.0)))
		if u.leader and u != named:
			UI.text(_bars, "★", v.position + Vector2(-4, -43 - (1 if int(_t * 2.0) % 2 == 0 else 0)), UI.GOLD)
		if u in _prey and u != named and int(_t * 3.0) % 3 != 0:
			UI.center(_bars, "!", v.position + Vector2(0, -40), UI.GOLD)
	if named:
		var v: TacticsUnit = _views[named]
		var tip := v.position + Vector2(0, -34 - (6 if named.flies else 0) - (1 if int(_t * 3.0) % 2 == 0 else 0))
		_bars.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 2), tip + Vector2(-7, -5), tip + Vector2(7, -5)]), Color.BLACK)
		_bars.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-4, -4), tip + Vector2(4, -4)]), _team_color(named))
		UI.center(_bars, ("★ " if named.leader else "") + named.name.to_upper(), tip + Vector2(0, -15), UI.WHITE)

# ------------------------------------------------------------------ map view and small map
func _flat_rect() -> Rect2:
	var s := floorf(minf(204.0 / board.w, 198.0 / board.h))
	var size := Vector2(board.w, board.h) * s
	return Rect2((Vector2(312, 138) - size * 0.5).round(), size)

func _flat_mid(c: Vector2i) -> Vector2:
	var r := _flat_rect()
	return r.position + (Vector2(c) + Vector2(0.5, 0.5)) * (r.size.x / board.w)

func _flat_color(k: String) -> Color:
	return FLAT_GROUND.get(info.get("theme", "grass"), FLAT_COLORS["."]) if k == "." else FLAT_COLORS.get(k, FLAT_COLORS["."])

## The whole field from straight above, a head for every unit.
func _draw_flat(f: CanvasItem) -> void:
	f.draw_rect(Rect2(0, 18, 426, 222), Color("001830"))
	var r := _flat_rect()
	var s := r.size.x / board.w
	f.draw_rect(r.grow(2), Color.BLACK)
	for y in board.h:
		for x in board.w:
			var c := Vector2i(x, y)
			var k := str(board.rows[y])[x]
			var q := Rect2(r.position + Vector2(c) * s, Vector2(s - 1, s - 1))
			f.draw_rect(q, _flat_color(k))
			if k == "w":
				f.draw_rect(Rect2(q.position + Vector2(3, 5), Vector2(5, 1)), Color("6c98f0"))
				f.draw_rect(Rect2(q.position + Vector2(8, 10), Vector2(5, 1)), Color("6c98f0"))
			elif k == "h":
				f.draw_rect(q.grow(-2), Color("5c5c5c"))
			elif k == "f":
				for o: Vector2 in [Vector2(3, 4), Vector2(9, 3), Vector2(6, 9)]:
					f.draw_rect(Rect2(q.position + o, Vector2(4, 4)), Color("3ca848"))
			var lit := _mark_color(c)
			if lit.a > 0.0:
				f.draw_rect(q, lit)
	for u in board.units:
		if u.alive():
			var m := _flat_mid(u.cell).round()
			f.draw_rect(Rect2(m - Vector2(s, s) * 0.5, Vector2(s - 1, s - 1)), Color.BLACK)
			f.draw_rect(Rect2(m - Vector2(s, s) * 0.5 + Vector2(1, 1), Vector2(s - 3, s - 3)), _team_color(u).darkened(0.25))
	if _trail.size() > 0:
		var pts := PackedVector2Array([_flat_mid(picked.cell)])
		for c in _trail:
			pts.append(_flat_mid(c))
		_path_line(f, pts)
	for u in board.units:
		if u.alive():
			var m := _flat_mid(u.cell).round()
			Sprites.draw_icon(f, (_views[u] as TacticsUnit).head(), Rect2(m - Vector2(9, 10), Vector2(17, 17)), Color(0.5, 0.5, 0.5) if u.acted else Color.WHITE)
			f.draw_rect(Rect2(m + Vector2(-s * 0.5, s * 0.5 - 3), Vector2(s - 1, 3)), Color.BLACK)
			f.draw_rect(Rect2(m + Vector2(-s * 0.5 + 1, s * 0.5 - 2), Vector2(maxf(roundf((s - 3) * u.hp / u.max_hp), 1.0), 1)), UI.GREEN if u.side == TacticsBoard.HERO else Color("fca044"))
			if u.leader:
				UI.text(f, "★", m + Vector2(1, -12), UI.GOLD)
	for l: Array in _links:
		_link(f, _flat_mid((l[0] as TacticsBoard.Unit).cell), _flat_mid(l[1]), 0.0)
	var q := Rect2(r.position + Vector2(cursor) * s, Vector2(s - 1, s - 1)).grow(1.0 if int(_t * 4.0) % 2 == 0 else 0.0)
	f.draw_rect(q, Color.BLACK, false, 4.0)
	f.draw_rect(q, UI.WHITE, false, 2.0)

## Bottom middle: where everybody is, and which part is on the screen.
func _draw_small_map(f: CanvasItem) -> void:
	var k := 4.0 / 64.0 * 1.5
	var size := Vector2(board.w + board.h, (board.w + board.h) * 0.5) * 32.0 * k
	var box := Rect2(Vector2(422 - size.x - 6, 38), size + Vector2(6, 6))
	f.draw_rect(box, Color(0, 0, 0, 0.55))
	var zero := box.position + Vector2(3 + board.h * 32.0 * k, 3 + GROUND * Tiles.BLOCK * k)
	for y in board.h:
		for x in board.w:
			var letter := str(board.rows[y])[x]
			var m := zero + _mid(Vector2i(x, y)) * k
			f.draw_colored_polygon(PackedVector2Array([m - Vector2(3, 0), m - Vector2(0, 1.5), m + Vector2(3, 0), m + Vector2(0, 1.5)]), _flat_color(letter if letter in ["w", "r"] else ".").darkened(0.35))
	for u in board.units:
		if u.alive():
			var m := (zero + (_views[u] as TacticsUnit).position * k).round()
			f.draw_rect(Rect2(m - Vector2(2, 2), Vector2(4, 4)), Color.BLACK)
			f.draw_rect(Rect2(m - Vector2(1, 1), Vector2(2, 2)) if u.cell != cursor or int(_t * 4.0) % 2 == 0 else Rect2(m - Vector2(2, 2), Vector2(4, 4)), _team_color(u))
	var view := Rect2(zero + (_camera.position - UI.SCREEN * 0.5) * k, UI.SCREEN * k).intersection(box)
	f.draw_rect(view, UI.WHITE, false, 1.0)

func _draw_front() -> void:
	var f := _front
	var flat := _flat and state != S.BUSY and state != S.OVER
	if flat:
		_draw_flat(f)
	elif state != S.OVER:
		_draw_small_map(f)
	f.draw_rect(Rect2(0, 0, 426, 18), Color.BLACK)
	UI.text(f, _turn_text(), Vector2(6, 5), UI.GOLD)
	UI.right(f, "★ " + str(info.get("goal", "")).to_upper(), Vector2(420, 5), UI.SKY)
	if state != S.OVER:
		var u := picked if state == S.TARGET else board.unit_at(cursor)
		if u == null and state == S.MOVE:
			u = picked
		if u:
			_draw_unit(f, u, Rect2(4, 178, 188, 58))
		if state == S.TARGET:
			_draw_forecast(f, Rect2(4, 116, 188, 58) if flat else Rect2(270, 178, 152, 58))
		elif not (state == S.BUSY):
			_draw_ground(f, flat)
		var tip := _prompt()
		if tip != "" and _menu == null and not _help:
			f.draw_rect(Rect2(0, 18, 426, 18), Color(0, 0, 0, 0.5))
			UI.center(f, tip, Vector2(213, 24), UI.GOLD if not _hint.is_empty() and state != S.BROWSE else UI.WHITE)
	if not _report.is_empty():
		_draw_report(f)
	elif _banner != "":
		UI.window(f, Rect2(113, 23, 200, 40 if _banner_note != "" else 28), 2)
		UI.center(f, _banner, Vector2(213, 33), UI.GOLD)
		if _banner_note != "":
			UI.center(f, _banner_note, Vector2(213, 46), UI.WHITE)
	if _menu and state == S.OVER and board.winner() == TacticsBoard.HERO:
		Sprites.draw_icon(f, "orb_" + str(PRIZES.keys()[_menu.index]), Rect2(302, 104, 32, 32))
		UI.center(f, "FOR THE NEXT LEVEL YOU PLAY", Vector2(213, 182), UI.SKY)
	if _help:
		f.draw_rect(Rect2(0, 18, 426, 222), Color(0, 0, 0, 0.6))
		UI.window(f, Rect2(33, 24, 360, 206), 0)
		UI.center(f, "HOW TO PLAY", Vector2(213, 34), UI.GOLD)
		for i in HELP.size():
			UI.center(f, _goal_text() if i == 0 else InputManager.expand(HELP[i][0]), Vector2(213, 50 + i * 10.6), [UI.WHITE, UI.SKY, UI.GREEN][HELP[i][1]])
		if int(_t * 2.0) % 3 != 0:
			UI.center(f, InputManager.expand("PRESS {ok}, OR CLICK"), Vector2(213, 212), UI.GOLD)

func _turn_text() -> String:
	return "TURN %d OF %d" % [mini(board.turn, board.survive), board.survive] if board.survive > 0 else "TURN %d" % board.turn

func _goal_text() -> String:
	if board.survive > 0:
		return "HOLD OUT FOR %d TURNS, OR BEAT THEM ALL." % board.survive
	return "BEAT THE ENEMY LEADER, MARKED ★." if board.leader(TacticsBoard.FOE) else "BEAT EVERY ENEMY."

func _draw_report(f: CanvasItem) -> void:
	var tall := 50 + _report.size() * 19
	var top := roundf(124.0 - tall * 0.5)
	UI.window(f, Rect2(73, top, 280, tall), 0)
	UI.center(f, "YOUR ARMY GROWS", Vector2(213, top + 9), UI.GOLD)
	for i in _report.size():
		var r: Array = _report[i]
		var y := top + 26 + i * 19
		var up: bool = r[2] > r[1]
		UI.text(f, str(r[0]).to_upper(), Vector2(84, y), UI.WHITE)
		UI.text(f, "+%d XP" % r[3], Vector2(190, y), UI.SKY)
		UI.right(f, "LEVEL UP! %d" % r[2] if up else "LEVEL %d" % r[2], Vector2(343, y), UI.GREEN if up else UI.WHITE)
		f.draw_rect(Rect2(84, y + 10, 259, 3), Color.BLACK)
		f.draw_rect(Rect2(84, y + 10, roundf(259 * r[4]), 3), UI.GOLD)
	if int(_t * 2.0) % 3 != 0:
		UI.center(f, InputManager.expand("PRESS {ok}, OR CLICK"), Vector2(213, top + tall - 18), UI.GOLD)

func _draw_unit(f: CanvasItem, u: TacticsBoard.Unit, r: Rect2) -> void:
	UI.window(f, r, 0 if u.side == TacticsBoard.HERO else 2)
	f.draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(36, r.size.y - 12)), _team_color(u).darkened(0.6))
	(_views[u] as TacticsUnit).portrait(f, r.position + Vector2(24, 44))
	var p := r.position + Vector2(47, 8)
	UI.text(f, u.name.to_upper(), p, UI.GOLD)
	if u.element != "":
		UI.right(f, u.element.to_upper(), Vector2(r.end.x - 9, p.y), ELEMENT_COLORS[u.element])
	UI.text(f, "HP %d/%d" % [u.hp, u.max_hp], p + Vector2(0, 11), UI.WHITE)
	UI.right(f, u.trouble if u.frozen else ("RAGING" if u.raging() else u.skill), Vector2(r.end.x - 9, p.y + 11), UI.SKY)
	UI.text(f, "ATK %d" % u.power(), p + Vector2(0, 22), UI.PINK if u.raging() else UI.WHITE)
	UI.center(f, "LV %d" % u.level, Vector2((p.x + r.end.x - 9) * 0.5, p.y + 22), UI.GREEN)
	UI.right(f, "DEF %d" % u.def, Vector2(r.end.x - 9, p.y + 22), UI.WHITE)
	UI.text(f, "MOVE %d" % u.move, p + Vector2(0, 33), UI.WHITE)
	UI.right(f, "RANGE %s" % ("%d" % u.reach_max if u.reach_min == u.reach_max else "%d-%d" % [u.reach_min, u.reach_max]), Vector2(r.end.x - 9, p.y + 33), UI.WHITE)

## One line that says what the game is waiting for.
func _prompt() -> String:
	match state:
		S.BROWSE:
			var u := board.unit_at(cursor)
			if u and u.side == TacticsBoard.FOE:
				if u.frozen:
					return u.trouble + ": IT MISSES ITS NEXT TURN"
				if SKILLS.has(u.skill) and int(_t / 3.0) % 2 == 0:
					return SKILLS[u.skill]
				return "YELLOW: WHERE IT CAN GO. RED: WHAT IT CAN HIT"
			var left := board.side_units(TacticsBoard.HERO).filter(func(x: TacticsBoard.Unit) -> bool: return not x.acted).size()
			return InputManager.expand("%d LEFT.  {prev} {next}: SWAP.  {view}: MAP.  {back}: HINT" % left)
		S.MOVE:
			if not _hint.is_empty():
				var t: TacticsBoard.Unit = _hint["target"]
				if _hint["to"] == picked.cell:
					return "HINT: STAY HERE" + (", ATTACK THE " + t.name.to_upper() if t else " AND WAIT")
				return "HINT: GO TO YELLOW, " + ("ATTACK THE " + t.name.to_upper() if t else "THEN WAIT")
			return "BLUE IS SAFE. PURPLE CAN BE ATTACKED" if int(_t / 4.0) % 2 == 0 or not SKILLS.has(picked.skill) else SKILLS[picked.skill]
		S.TARGET:
			return "CHOOSE WHO TO ATTACK"
		S.RALLY:
			return "CHOOSE WHO GOES AGAIN"
	return ""

func _draw_ground(f: CanvasItem, flat: bool = false) -> void:
	var t := board.terrain(cursor)
	var r := Rect2(310, 200, 112, 36)
	if picked and (state == S.MENU or state == S.MOVE and _moves.has(cursor)):      # what standing here could cost
		r = Rect2(294, 189, 128, 47)
	if flat:
		r.position = Vector2(4, 174 - r.size.y)
	UI.window(f, r, 1)
	UI.text(f, t["name"], r.position + Vector2(9, 8), UI.WHITE)
	var note := "FLYERS ONLY" if t["cost"] == 0 else ("DEF +%d" % t["cover"] if t["cover"] > 0 else "NO COVER")
	UI.text(f, note, r.position + Vector2(9, 19), UI.SKY)
	if r.size.y > 40.0:
		var n := board.risk(picked, cursor, _dangers)
		var words := "SAFE HERE" if n == 0 else ("RISK: %d HP" % n if n < picked.hp else "COULD FALL!")
		UI.text(f, words, r.position + Vector2(9, 30), UI.GREEN if n == 0 else (UI.GOLD if n < picked.hp else UI.PINK))

func _draw_forecast(f: CanvasItem, r: Rect2) -> void:
	var d := _targets[_aim]
	var x := board.forecast(picked, picked.cell, d)
	UI.window(f, r, 2)
	var p := r.position + Vector2(9, 8)
	UI.text(f, d.name.to_upper(), p, UI.GOLD)
	if d.element != "":
		UI.right(f, d.element.to_upper(), Vector2(r.end.x - 9, p.y), ELEMENT_COLORS[d.element])
	UI.text(f, "DAMAGE %d" % x["hit"], p + Vector2(0, 11), UI.WHITE)
	if x["edge"] != 1.0:
		UI.right(f, "STRONG" if x["edge"] > 1.0 else "WEAK", Vector2(r.end.x - 9, p.y + 11), UI.GREEN if x["edge"] > 1.0 else UI.PINK)
	UI.text(f, "HP %d → %d" % [d.hp, d.hp - x["hit"]], p + Vector2(0, 22), UI.WHITE)
	if x["kills"]:
		UI.right(f, "DEFEAT!", Vector2(r.end.x - 9, p.y + 22), UI.GREEN)
	elif x["freezes"]:
		UI.right(f, picked.skill, Vector2(r.end.x - 9, p.y + 22), ELEMENT_COLORS["ice"])
	UI.text(f, "HITS BACK FOR %d" % x["back"] if x["back"] > 0 else "NO HIT BACK", p + Vector2(0, 33), UI.PINK if x["back"] > 0 else UI.GREEN)
