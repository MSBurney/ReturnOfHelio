extends Node

## Movement, combat, objects, the level editor, new moves, level spots, difficulty, the magnet, aimed punches, ledges and the flying level, checked in small test rooms.
## argument: name of a group below (moves, combat, things, edit, flow, fresh, spots, modes, magnet, fists, ledges, flight, boxes, controls)

var lv: Level
var ok := 0
var bad := 0
func check(n: String, c: bool, info: Variant = "") -> void:
	if c: ok += 1
	else:
		bad += 1
		print("FAIL ", n, " ", info)
func fr(n: int) -> void:
	for i in n: await get_tree().physics_frame
func room(objs: Array, paint := Callable()) -> LevelData:
	var l := LevelData.blank("T")
	var r := l.rooms[0]
	r.objects.clear()
	for y in 24:
		for x in 24: r.put(x, y, 1, Tiles.GROUND)
	r.objects.append({"t": "start", "x": 4, "y": 12})
	for o: Dictionary in objs:
		var d := ObjectDB.defaults(o["t"]); d.merge(o, true); r.objects.append(d)
	if paint.is_valid(): paint.call(l, r)
	return LevelData.from_dict(JSON.parse_string(JSON.stringify(l.to_dict())))
func start(l: LevelData) -> Player:
	if lv: lv.queue_free(); await fr(2)
	GameState.player_count = 1
	lv = Level.new(); lv.playtest = true
	add_child(lv)
	lv.begin(l)
	await fr(3)
	return lv.players[0]
func ent(t: String) -> Entity:
	for e in lv.entities:
		if is_instance_valid(e) and not e.is_queued_for_deletion() and not (e is Player) and str(e.props.get("t", "")) == t: return e
	return null
func press(a: String, frames := 3) -> void:
	Input.action_press("p1_" + a); await fr(frames); Input.action_release("p1_" + a); await fr(1)
func at(p: Player, x: float, y: float, z := -1.0) -> void:
	p.respawn_at(Vector3((x + 0.5) * 2, (y + 0.5) * 2, z if z >= 0 else lv.terrain.height_at((x + 0.5) * 2, (y + 0.5) * 2)))
func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/name")).ends_with("TEST"):
		print("Start the tests with  python tests/run.py  - it works on a copy, so your save stays safe."); get_tree().quit(1); return
	GameState.settings["hit_stop"] = false
	await call(OS.get_cmdline_user_args()[0])
	print("%s: ok %d, failed %d" % [OS.get_cmdline_user_args()[0], ok, bad])
	get_tree().quit()

func moves() -> void:
	var p := await start(room([]))
	var z0 := p.world_pos.z
	await press("jump", 2)
	var top := 0.0
	for i in 60:
		top = maxf(top, p.world_pos.z - z0); await fr(1)
	check("single jump clears 1 block", top > 18 and top < 32, top)
	await press("jump", 2); await fr(18); await press("jump", 2)
	top = 0.0
	for i in 70:
		top = maxf(top, p.world_pos.z - z0); await fr(1)
	check("double jump clears 2 blocks", top > 34 and top < 48, top)
	p.set_form("serpent")
	await press("jump", 2); await fr(20); await press("jump", 2); top = 0.0
	for i in 90:
		top = maxf(top, p.world_pos.z - z0); await fr(1)
	check("serpent clears 4 blocks", top > 64 and top < 80, top)
	p.set_form("default")
	for v in [[1, 48, 60], [2, 72, 90], [3, 104, 125]]:
		p = await start(room([{"t": "spring", "x": 8, "y": 12, "power": v[0]}]))
		at(p, 8, 12, 60); top = 0.0
		p.on_ground = false; p.vel.z = -10
		for i in 130:
			await fr(1)
			if p.vel.z > 0 or top > 0: top = maxf(top, p.world_pos.z - 16)
		check("spring %d height" % v[0], top > v[1] and top < v[2] + 12, top)
	# running speed and free direction
	p = await start(room([]))
	var a := p.world_pos
	Input.action_press("p1_move_right"); Input.action_press("p1_move_down"); await fr(60)
	Input.action_release("p1_move_right"); Input.action_release("p1_move_down")
	var d := p.world_pos - a
	check("diagonal input runs along one axis", d.x > 9 and absf(d.y) < 1.5, d)
	# platform carries
	p = await start(room([{"t": "platform", "x": 8, "y": 12, "size": 2, "dx": 6, "z": 1}]))
	at(p, 8.5, 12.5, 32.0); var x0 := p.world_pos.x; await fr(150)
	check("platform carries the player", p.world_pos.x - x0 > 3 and p.ride is MovingPlatform, [p.world_pos.x - x0, p.ride])
	# co-op
	p = await start(room([]))
	lv.toggle_co_op(); await fr(5)
	check("player 2 joins", lv.players.size() == 2)
	lv.players[1].respawn_at(p.world_pos + Vector3(30, 0, 0)); await fr(120)
	check("tether pulls together", lv.players[1].world_pos.distance_to(p.world_pos) < 15, lv.players[1].world_pos.distance_to(p.world_pos))
	Input.action_press("p2_move_down"); await fr(20); Input.action_release("p2_move_down")
	lv.players[0].die(); await fr(130)
	check("partner revives", not lv.players[0].is_dead)
	var pad := InputEventJoypadButton.new(); pad.button_index = JOY_BUTTON_A; pad.device = 1; pad.pressed = true; Input.parse_input_event(pad); await fr(2)
	check("second gamepad is player 2", Input.is_action_pressed("p2_jump") and not Input.is_action_pressed("p1_jump"))
	pad = pad.duplicate(); pad.pressed = false; Input.parse_input_event(pad); await fr(2)
	lv.toggle_co_op(); await fr(3); check("player 2 leaves", lv.players.size() == 1)

func flow() -> void:
	GameState._reset(); var ids: Array = GameState.campaign.map(func(e: Dictionary) -> String: return e["id"])
	var res := func(id: String, x: String) -> void: GameState.record_clear({"level": id, "exit": x, "time": 50.0, "relics": [false, true, false], "coins": 3, "coins_total": 9, "score": 100})
	check("only level 1 and the flight open", GameState.unlocked == [ids[0], "omoa_skies"])
	res.call(ids[0], "secret"); check("secret opens level 3", GameState.unlocked == [ids[0], "omoa_skies", ids[2]] and GameState.fresh_path != "")
	res.call(ids[0], "normal"); check("normal opens level 2", ids[1] in GameState.unlocked)
	res.call(ids[2], "normal"); check("level 4", ids[3] in GameState.unlocked); check("no finale yet", not GameState._finale)
	res.call(ids[3], "normal"); check("finale", GameState._finale)
	GameState.set_setting("music", 3); InputManager.rebind(1, "jump", KEY_Q); GameState.save_progress(); GameState._reset(); GameState.settings = GameState.DEFAULT_SETTINGS.duplicate(true); GameState.load_progress()
	check("save and load", GameState.unlocked.size() == 5 and GameState.settings["music"] == 3)
	GameState.apply_settings(); check("rebinding survives", InputManager.key_for(1, "jump") == KEY_Q, InputManager.custom)
	InputManager.rebind(1, "jump", KEY_K); check("swap keys", InputManager.key_for(1, "attack") == KEY_Q)
	GameState._reset(); GameState.flight = "omoa_skies"; check("nothing to continue yet", not GameState.has_progress() and GameState.in_prologue())
	GameState.purse = 60; check("coins of a flight count", GameState.record_flight({"time": 90.0, "coins": 50, "score": 900, "hits": 4}) and GameState.purse == 10 and GameState.lives == GameState.START_LIVES + 1)
	GameState.record_flight({"time": 120.0, "coins": 5, "score": 1000, "hits": 0}); check("best of each", GameState.record("omoa_skies") == {"time": 90.0, "coins": 50, "score": 1000, "hits": 0}, GameState.record("omoa_skies"))
	GameState.save_progress(); GameState._reset(); GameState.load_progress(); check("flight is saved", int(GameState.record("omoa_skies").get("score", 0)) == 1000 and GameState.is_unlocked("omoa_skies") and GameState.has_progress())
	check("no relics in the sky", GameState.total_relics() == 0)
	InputManager.reset_bindings(); GameState._reset(); GameState.settings = GameState.DEFAULT_SETTINGS.duplicate(true); GameState.save_progress()

func combat() -> void:
	for e: String in ["nibbler", "hopper", "buzzfly", "spitter", "spikeback", "knight"]:
		var p := await start(room([{"t": e, "x": 9, "y": 12}]))
		var en := ent(e) as Enemy
		check(e + " exists", en != null)
		await fr(240)       # let it run and attack a standing player
		check(e + " behaves", is_instance_valid(en) and en.world_pos.z > 0, "")
	for e: String in ["nibbler", "hopper", "spitter"]:
		var p := await start(room([{"t": e, "x": 9, "y": 12}]))
		var en := ent(e) as Enemy
		at(p, 9, 12, 60); p.world_pos = en.world_pos + Vector3(0, 0, 30); p.on_ground = false; p.vel.z = -50
		var hp := en.hp; await fr(20)
		check(e + " stomped", not is_instance_valid(en) or en.is_queued_for_deletion() or en.hp < hp)
		check(e + " bounce", p.vel.z > 0 or p.world_pos.z > 24, p.vel.z)
	# homing
	var p := await start(room([{"t": "spitter", "x": 7, "y": 12}]))
	p.facing = Vector2(1, 0); p._invuln = 99
	await press("jump", 2); await fr(10)
	check("homing target found", p.target != null)
	await press("jump", 2); await fr(25)
	var s := ent("spitter")
	check("homing hits", s == null or (s as Enemy).hp < 2)
	# punch, dash, blast
	p = await start(room([{"t": "spitter", "x": 5, "y": 12}])); p.facing = Vector2(1, 0); p._invuln = 99
	await press("attack", 2); await fr(5); s = ent("spitter"); check("punch hits", s == null or (s as Enemy).hp < 2)
	p = await start(room([{"t": "spitter", "x": 6, "y": 12}])); p.facing = Vector2(1, 0); p._invuln = 99
	await press("dash", 2); await fr(15); s = ent("spitter"); check("dash hits", s == null or (s as Enemy).hp < 2)
	p = await start(room([{"t": "spitter", "x": 5, "y": 12}])); p._invuln = 99
	await press("attack", 66); s = ent("spitter"); check("charged blast hits", s == null or (s as Enemy).hp < 1)
	# knight blocks front, not back
	p = await start(room([{"t": "knight", "x": 9, "y": 12, "face": 3}]))
	var k := ent("knight") as Enemy
	check("knight blocks front", not k.hit(1, Vector2(1, 0), "punch", p) and k.hp == 2)
	check("knight hurt from behind", k.hit(1, Vector2(-1, 0), "punch", p) and k.hp == 1)
	# spikeback spikes hurt
	p = await start(room([{"t": "spikeback", "x": 9, "y": 12}]))
	var sb := ent("spikeback") as Spikeback; sb.s = Spikeback.S.GUARD; sb.t = 0.5
	at(p, 9, 12, 60); p.world_pos = sb.world_pos + Vector3(0, 0, 22); p.on_ground = false; p.vel.z = -50; await fr(12)
	check("spikes hurt a stomp", p.hp == 2, p.hp)
	# freeze and shatter
	p = await start(room([{"t": "nibbler", "x": 9, "y": 12}])); var nb := ent("nibbler") as Enemy; nb.hp = 3
	nb.hit(1, Vector2(1, 0), "ice"); var w := nb.world_pos; await fr(60)
	check("frozen enemy stays put", Vector2(nb.world_pos.x, nb.world_pos.y).distance_to(Vector2(w.x, w.y)) < 2.5)
	# enemy hurts, then death and respawn
	p = await start(room([{"t": "nibbler", "x": 6, "y": 12}, {"t": "checkpoint", "x": 4, "y": 14}])); await fr(500)
	check("nibbler hurts an idle player", p.hp < 3 or lv.deaths > 0, p.hp)
	p = await start(room([{"t": "checkpoint", "x": 10, "y": 12}])); at(p, 10, 12); await fr(5); at(p, 4, 4); p.die(); await fr(140)
	check("respawn at checkpoint", not p.is_dead and Tiles.to_cell(p.world_pos) == Vector2i(10, 12), Tiles.to_cell(p.world_pos))

func things() -> void:
	var tests := [["cracked", "metal"], ["bramble", "bush"], ["iceblock", "bush"]]
	for t: Array in tests:
		var p := await start(room([{"t": t[0], "x": 6, "y": 12, "tall": 3}])); p.facing = Vector2(1, 0)
		await press("dash", 2); await fr(20); check(t[0] + " resists default", ent(t[0]) != null)
		at(p, 4, 12); p._invuln = 0; p.set_form(t[1]); p.facing = Vector2(1, 0); await fr(20)
		if t[1] == "metal": await press("dash", 2)
		else: await press("attack", 2)
		await fr(40); check(t[0] + " yields to " + t[1], ent(t[0]) == null)
	var water := func(_l: LevelData, r: RoomData) -> void:
		for y in range(6, 18):
			for x in range(8, 20): r.put(x, y, 1, Tiles.WATER)
	var p := await start(room([], water)); var dry := p.world_pos; at(p, 12, 12); p._safe = dry; await fr(60); check("swims", p.in_water); await fr(100); check("default sinks", p.hp == 2 and not p.in_water, [p.hp, p.in_water])
	p.set_form("phocid"); at(p, 12, 12); await fr(300); check("phocid never sinks", p.in_water and p.hp == 2)
	p.set_form("metal"); at(p, 12, 12); p._safe = dry; await fr(10); check("metal sinks", not p.in_water)
	var spikes := func(_l: LevelData, r: RoomData) -> void: r.put(8, 12, 1, Tiles.SPIKES); r.put(8, 8, 1, Tiles.LAVA); r.put(8, 4, 1, Tiles.CRUMBLE); r.put(8, 16, 1, Tiles.DASH_E); r.put(8, 20, 1, Tiles.BELT_E)
	p = await start(room([], spikes)); at(p, 8, 12); await fr(5); check("spikes hurt", p.hp == 2)
	p._invuln = 0; p.set_form("metal"); at(p, 8, 12); await fr(5); check("metal walks on spikes", p.hp == 2 and p.form == "metal")
	p.set_form("default"); p._invuln = 0; at(p, 8, 8); await fr(4); check("lava hurts and bounces", p.hp == 1 and p.vel.z > 0, [p.hp, p.vel])
	at(p, 8, 4); await fr(60); check("floor crumbles", lv.room.tile(8, 4) == Tiles.VOID); at(p, 4, 4); await fr(280); check("floor grows back", lv.room.tile(8, 4) == Tiles.CRUMBLE)
	at(p, 8, 16); await fr(10); check("dash pad", p.hvel.x > 15, p.hvel)
	at(p, 8, 20); var x0 := p.world_pos.x; await fr(15); check("belt moves", p.world_pos.x > x0 + 0.8)
	# door, key
	p = await start(room([{"t": "door", "x": 8, "y": 12, "pair": 1, "face": 3, "locked": true}, {"t": "door", "x": 18, "y": 18, "pair": 1, "face": 2}, {"t": "key", "x": 6, "y": 6}]))
	at(p, 8, 12); await fr(90); check("locked door stays shut", Tiles.to_cell(p.world_pos) == Vector2i(8, 12))
	at(p, 6, 6); await fr(30); check("key", lv.keys == 1); at(p, 8, 12); await fr(120); check("door unlocks and leads to partner", Tiles.to_cell(p.world_pos) == Vector2i(18, 19) and lv.keys == 0, Tiles.to_cell(p.world_pos))
	# switch + gate
	p = await start(room([{"t": "switch", "x": 6, "y": 6, "ch": 2, "timer": 2}, {"t": "gate", "x": 10, "y": 12, "ch": 2}]))
	check("gate solid", ent("gate").is_box); at(p, 6, 6); await fr(60); check("gate opens", not ent("gate").is_box); at(p, 3, 3); await fr(220); check("timer closes gate", ent("gate").is_box)
	# items
	for o in [["heart", func() -> bool: return lv.players[0].hp == 3], ["rockdust", func() -> bool: return lv.players[0].star_time > 5], ["dashdust", func() -> bool: return lv.players[0].speed_time > 5], ["coin", func() -> bool: return lv.coins == 1], ["relic", func() -> bool: return lv.relics[0]]]:
		p = await start(room([{"t": o[0], "x": 8, "y": 12}])); p.hp = 2; await fr(20); at(p, 8, 12); await fr(5); check("pickup " + o[0], (o[1] as Callable).call())
	p = await start(room([{"t": "itembox", "x": 8, "y": 12, "holds": "key"}])); ent("itembox").hit(1, Vector2(1, 0), "punch", p); await fr(80)
	check("box drops its item", ent("key") != null and Tiles.to_cell(ent("key").world_pos).distance_to(Vector2i(8, 12)) < 5)
	for f in ["serpent", "bush", "phocid", "metal"]:
		p = await start(room([{"t": "form", "x": 8, "y": 12, "form": f}])); at(p, 8, 12); await fr(4); check("form " + f, p.form == f); p.hurt_by(1, Vector2(1, 0)); check("form absorbs a hit" if f != "metal" else "metal armour", p.hp == 3 and (p.form == "default") == (f != "metal"))
	# hazards
	for h in ["spiketrap", "flame", "crusher"]:
		p = await start(room([{"t": h, "x": 8, "y": 12}])); at(p, 8, 12); await fr(260); check(h + " hurts", p.hp < 3 or lv.deaths > 0, p.hp)
	p = await start(room([{"t": "boulder", "x": 6, "y": 12, "face": 1, "every": 1}])); at(p, 10, 12); await fr(200); check("boulder hurts", p.hp < 3 or lv.deaths > 0)
	# every catalogue entry runs
	var all: Array = []; var i := 0
	for t: String in ObjectDB.ALL:
		if t in ["start", "goal"]: continue
		all.append({"t": t, "x": 2 + (i % 7) * 3, "y": 2 + (i / 7) * 3, "pair": 1 if i % 2 else 2}); i += 1
	p = await start(room(all)); await fr(300); check("everything together", is_instance_valid(p))
	p = await start(room([{"t": "goal", "x": 8, "y": 12}])); var res := []; lv.playtest_ended.connect(func(r: String) -> void: res.append(r)); at(p, 8, 12); await fr(160); check("goal", res == ["cleared"], res)

func edit() -> void:
	var ed: LevelEditor = load("res://scenes/level_editor.tscn").instantiate()
	add_child(ed); await fr(3)
	var at_cell := func(c: Vector2i, h: int) -> void:
		ed._cam = IsoUtils.world_to_screen(Tiles.cell_center(c.x, c.y, h * 16)); ed.camera.position = ed._cam; ed.ui.pointer = UI.SCREEN * 0.5
	var click := func(b: int) -> void:
		for on in [true, false]:
			var e := InputEventMouseButton.new(); e.button_index = b as MouseButton; e.pressed = on; ed._button(e)
	at_cell.call(Vector2i(10, 10), 1); ed.brush = "Water"; click.call(1); check("draw", ed.room.tile(10, 10) == Tiles.WATER)
	ed.undo(); check("undo", ed.room.tile(10, 10) == Tiles.GROUND); ed.redo(); check("redo", ed.room.tile(10, 10) == Tiles.WATER)
	at_cell.call(Vector2i(8, 9), 1); ed.tool = LevelEditor.Tool.RAISE; click.call(1); check("raise", ed.room.height(8, 9) == 2); 
	at_cell.call(Vector2i(8, 9), 2); ed.tool = LevelEditor.Tool.LOWER; click.call(1); check("lower", ed.room.height(8, 9) == 1)
	at_cell.call(Vector2i(8, 9), 1); ed.tool = LevelEditor.Tool.FILL; ed.brush = "Ice"; click.call(1); check("fill", ed.room.tile(15, 14) == Tiles.ICE and ed.room.tile(10, 10) == Tiles.WATER)
	ed.tool = LevelEditor.Tool.DRAW; ed.brush = "Ramp"; ed.turn = 1; at_cell.call(Vector2i(6, 13), 1); click.call(1); check("ramp is two cells", ed.room.tile(6, 13) == Tiles.RAMP_E_LO and ed.room.tile(7, 13) == Tiles.RAMP_E_HI)
	ed.category = "Basics"; ed.brush = "door"; at_cell.call(Vector2i(12, 9), 1); click.call(1); at_cell.call(Vector2i(14, 9), 1); click.call(1); at_cell.call(Vector2i(16, 9), 1); click.call(1)
	var pairs := ed.room.objects.filter(func(o: Dictionary) -> bool: return o["t"] == "door").map(func(o: Dictionary) -> int: return o["pair"]); check("doors pair up", pairs == [1, 1, 2], pairs)
	check("problem found", ed.data.problems().size() == 1, ed.data.problems())
	at_cell.call(Vector2i(16, 9), 1); click.call(1); check("click selects", not ed.selected.is_empty() and ed.ui.menu != null); ed.delete_selected(); check("delete", ed.data.problems().is_empty(), ed.data.problems()); ed.ui.close_menu()
	click.call(2); check("right click erases", ed.room.tile(16, 9) == Tiles.VOID)
	ed.brush = "start"; at_cell.call(Vector2i(9, 14), 1); click.call(1); check("only one start", ed.data.count("start") == 1)
	ed.add_room(); check("add room", ed.data.rooms.size() == 2 and ed.room.id == "room2"); ed.brush = "door"; at_cell.call(Vector2i(10, 10), 1); click.call(1); ed.step_room(1); at_cell.call(Vector2i(13, 13), 1); click.call(1)
	var d2 := ed.room.objects.filter(func(o: Dictionary) -> bool: return o["t"] == "door" and o["pair"] == 2)[0] as Dictionary; check("door to other room", ed.data.door_partner("main", d2).get("room") == "room2")
	ed.resize_room(30, 28, 4, 0); check("resize keeps content", ed.room.w == 30 and ed.room.tile(14, 10) == Tiles.WATER)
	var a := JSON.stringify(ed.data.to_dict()); var code := ed.data.to_code(); check("share code", JSON.stringify(LevelData.from_code(code).to_dict()) == a, code.length()); check("bad code refused", LevelData.from_code("HELIO12:zzz") == null and LevelData.from_code("hi") == null)
	ed.data.title = "Test Level XYZ"; check("save", ed.save()); var back := LevelData.load_file(ed.data.path); check("load equals save", back != null and JSON.stringify(back.to_dict()) == JSON.stringify(ed.data.to_dict())); print("saved ", ed.data.path)
	ed.play(); await fr(30); check("playtest runs", ed.testing != null and ed.testing.players.size() == 1)
	ed.testing.playtest_ended.emit("stopped"); await fr(3); check("back to editor", ed.testing == null and ed.data.rooms.size() == 2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ed.data.path))
	for f in ["higuera_hills", "copperline_mine", "frostbell_peaks", "tempura_keep"]:
		var l := LevelData.load_file("res://data/levels/%s.json" % f); check("campaign clean " + f, l.problems().is_empty(), l.problems()); ed.open(l); await fr(2)
	ed.queue_free(); await fr(2)

func top_of(p: Player, frames := 70) -> float:
	var t := p.world_pos.z
	for i in frames: t = maxf(t, p.world_pos.z); await fr(1)
	return t
func fresh() -> void:
	# --- air dash
	var p := await start(room([])); at(p, 4, 12); p.facing = Vector2(1, 0)
	await press("jump", 2); await fr(8); var x0 := p.world_pos.x; await press("dash", 2); var z0 := p.world_pos.z
	check("air dash starts", p.is_dashing and not p.can_air_dash)
	var zmax := z0
	while p.is_dashing: await fr(1); zmax = maxf(zmax, p.world_pos.z)
	check("air dash moves", p.world_pos.x - x0 > 4.5 and p.world_pos.x - x0 < 6.5, p.world_pos.x - x0)
	check("air dash gains no height", zmax < z0 + 1.0, [z0, zmax])
	var x1 := p.world_pos.x; await press("dash", 2); check("one air dash per jump", not p.is_dashing)
	await fr(60); check("landing brings it back", p.on_ground and p.can_air_dash)
	at(p, 4, 12); await press("jump", 2); await fr(6); Input.action_press("p1_jump"); Input.action_press("p1_attack"); await fr(2); Input.action_release("p1_jump"); Input.action_release("p1_attack")
	check("jump + attack in the air dashes", p.is_dashing, p.anim_name()); await fr(60)
	at(p, 4, 12); await press("jump", 2); await fr(8); await press("attack", 2); await fr(2); check("a late punch stays a punch", not p.is_dashing); await fr(60)
	# --- ice
	for t: String in ["nibbler", "hopper", "buzzfly", "spitter", "spikeback", "knight"]:
		p = await start(room([{"t": t, "x": 9, "y": 12}])); at(p, 3, 3); await fr(4)
		var e := ent(t) as Enemy; var hp := e.hp
		var ok_hit := e.hit(1, Vector2(1, 0) if t != "knight" else e.face, "ice", p)
		check(t + " freezes unhurt", e.is_frozen() and e.hp == hp and e.is_box and ok_hit, [e._frozen, e.hp])
		await fr(40); check(t + " rests on the floor", absf(e.world_pos.z - 16) < 0.5, e.world_pos.z)
		at(p, e.world_pos.x / 2 - 0.5, e.world_pos.y / 2 - 0.5, 60); p.on_ground = false; p.vel.z = -20; await fr(40)
		check(t + " can be stood on", p.ride == e and p.hp == 3, [p.ride, p.world_pos.z, e.box_top()])
		await press("jump", 2); await fr(18); await press("jump", 2); var top := await top_of(p, 40)
		check(t + " is no ladder", top - 16 < 45, top - 16)
		at(p, 3, 3); e.hit(1, Vector2(1, 0), "punch", p); await fr(2); check(t + " shatters", not is_instance_valid(e) or e.is_queued_for_deletion())
	p = await start(room([{"t": "nibbler", "x": 9, "y": 12}])); at(p, 3, 3); await fr(3); var n := ent("nibbler") as Enemy
	n.hit(1, Vector2(1, 0), "ice", p); n._frozen = 0.5; await fr(40); check("thaws", not n.is_frozen() and not n.is_box and n.homing_target and n.hp == 1)
	# push it along, over water, onto a switch
	var canal := func(_l: LevelData, r: RoomData) -> void:
		for y in 24:
			for x in range(12, 14): r.put(x, y, 1, Tiles.WATER)
	p = await start(room([{"t": "nibbler", "x": 8, "y": 12}, {"t": "switch", "x": 10, "y": 12, "ch": 1, "timer": 1}], canal)); at(p, 3, 3); await fr(3)
	n = ent("nibbler") as Enemy; n.world_pos = Vector3(17, 25, 16); n.hit(1, Vector2(1, 0), "ice", p); at(p, 7, 12)
	Input.action_press("p1_move_right"); Input.action_press("p1_move_down"); var on_switch := false; var wet := false
	for i in 200:
		await fr(1); on_switch = on_switch or lv.channel_on(1)
		n._frozen = 5.0
		if n.world_pos.x > 24.8 and not wet: wet = true; Input.action_release("p1_move_right"); Input.action_release("p1_move_down")
	Input.action_release("p1_move_right"); Input.action_release("p1_move_down")
	check("pushed", n.world_pos.x > 24, n.world_pos); check("holds a switch", on_switch)
	check("floats level with the shore", absf(n.box_top() - 16) < 3.0 and absf(n.world_pos.y - 25) < 1.0, [n.box_top(), n.world_pos])
	at(p, 11, 12); p.world_pos.x = 23.5; n.world_pos.x = 24.9; n._glide = Vector2.ZERO; Input.action_press("p1_move_right"); Input.action_press("p1_move_down"); var rode := false
	for i in 12: await fr(1); rode = rode or p.ride == n
	Input.action_release("p1_move_right"); Input.action_release("p1_move_down"); check("walk onto the floe", rode and not p.in_water, [p.world_pos, n.world_pos])
	at(p, 3, 3); n._frozen = 0.05; await fr(8); check("thawing in water ends it", not is_instance_valid(n) or n.is_queued_for_deletion())
	# --- coins
	GameState.purse = 98; var had := GameState.lives; lv.add_coin(); check("no purse in tests", GameState.purse == 98); lv.playtest = false
	lv.add_coin(); lv.add_coin(); lv.add_coin(); check("100 coins, one life", GameState.lives == had + 1 and GameState.purse == 1, [GameState.lives, GameState.purse]); lv.playtest = true; GameState.lives = had; GameState.purse = 0
	# --- slingshot
	p = await start(room([])); lv.toggle_co_op(); await fr(2); var q := lv.players[1]; at(p, 9, 12); at(q, 14, 12); q._safe = q.world_pos; await fr(5)
	check("band is drawn", lv._band.visible)
	for a: String in ["p1_move_left", "p1_move_up", "p2_move_right", "p2_move_down"]: Input.action_press(a)
	await fr(120); check("winds up", lv._charge >= 1.0, [lv._charge, p.world_pos.distance_to(q.world_pos)])
	var px := p.world_pos.x; Input.action_release("p1_move_left"); Input.action_release("p1_move_up"); var far := 0.0; var high := 0.0
	for i in 60: await fr(1); far = maxf(far, p.world_pos.x - px); high = maxf(high, p.world_pos.z)
	for a: String in ["p2_move_right", "p2_move_down"]: Input.action_release(a)
	check("slingshot flies", far > 10.0 and high < 16 + 14, [far, high])
	at(p, 9, 12); at(q, 11, 12); lv._charge = 0.0; Input.action_press("p1_move_left"); Input.action_press("p1_move_up"); await fr(90); check("one alone never winds it up", lv._charge < 0.1, lv._charge)
	Input.action_release("p1_move_left"); Input.action_release("p1_move_up"); lv.toggle_co_op(); await fr(3); check("band gone", not lv._band.visible)
	# --- hidden behind walls
	var wall := func(_l: LevelData, r: RoomData) -> void:
		for y in range(12, 15):
			for x in range(8, 14): r.put(x, y, 4, Tiles.GROUND)
	p = await start(room([{"t": "coin", "x": 10, "y": 10}, {"t": "tree", "x": 5, "y": 5}], wall)); at(p, 10, 11); await fr(3)
	check("knows it is hidden", lv._floor_marks._was.size() == 2); check("coins shine through", ent("coin").reveal == Sprites.Reveal.TREASURE)
	at(p, 4, 4); await fr(40); check("tree makes way", ent("tree").opacity < 0.6 and lv._floor_marks._was.is_empty(), ent("tree").opacity)
	at(p, 15, 3); await fr(40); check("tree returns", ent("tree").opacity > 0.99)
func go(n: String, room_id: String) -> Player:
	var p := await start(LevelData.load_file("res://data/levels/%s.json" % n))
	if lv.room.id != room_id: lv._load_room(lv.data.room(room_id)); await fr(2)
	return p
func hold(dirs: Array, on := true) -> void:
	for d: String in dirs:
		if on: Input.action_press("p1_move_" + d)
		else: Input.action_release("p1_move_" + d)
func leap(p: Player, dirs: Array, edge: Callable, dash: bool) -> void:       # run, jump at the edge, jump again, maybe dash
	hold(dirs)
	for i in 120:
		await fr(1)
		if edge.call(): break
	await press("jump", 12); await fr(12); await press("jump", 12); await fr(8)
	if dash: await press("dash", 2)
	for i in 90:
		await fr(1)
		if p.on_ground: break
	hold(dirs, false); await fr(10)
func spots() -> void:
	# --- the treasure isle
	for dash: bool in [true, false]:
		var p := await go("higuera_hills", "meadow"); at(p, 8, 18); await fr(3)
		await leap(p, ["down", "left"], func() -> bool: return p.world_pos.y > 46.6, dash)
		check("isle with%s air dash" % ("" if dash else "out"), (p.world_pos.y > 63.0) == dash, [p.world_pos, p.hp])
		if dash:
			at(p, 9, 32); hold(["right", "down"]); await fr(20); hold(["right", "down"], false); hold(["right", "up"]); await fr(75); hold(["right", "up"], false); await fr(30)
			check("spring leads back", p.world_pos.y < 48.0 and p.hp == 3, [p.world_pos, p.hp])
	# --- over the gap at the gate
	var g := await go("tempura_keep", "gate"); at(g, 24, 30); await fr(3)
	await leap(g, ["right", "down"], func() -> bool: return g.world_pos.x > 57.4, true)
	check("gap past the flames", g.world_pos.x > 73.5 and g.hp == 3, [g.world_pos, g.hp])
	# --- the ice house: freeze, push, walk through, latch
	var p := await go("frostbell_peaks", "icehouse"); check("gate shut", not lv.channel_on(2)); at(p, 5, 7); await fr(8); check("phocid orb", p.form == "phocid", p.form)
	var n := ent("nibbler") as Enemy; n.world_pos = Vector3(11, 23, 16); at(p, 3, 11); n._freeze(); await fr(3); hold(["right", "down"])
	for i in 90:
		await fr(1)
		if lv.channel_on(2): break
	hold(["right", "down"], false); check("ice presses the switch", lv.channel_on(2), [n.world_pos, p.world_pos]); await fr(20); check("ice stays on it", lv.channel_on(2), n.world_pos)
	at(p, 13, 13 - 3); await fr(5); at(p, 11, 10); hold(["right", "down"]); await fr(50); hold(["right", "down"], false); check("through the gate", p.world_pos.x > 27.0, p.world_pos)
	at(p, 15, 10); await fr(5); at(p, 18, 10); n._frozen = 0.01; n.queue_free(); await fr(20); check("second switch keeps it open", lv.channel_on(2))
	p = await go("frostbell_peaks", "icehouse"); at(p, 7, 11); await fr(6); check("a hero is heavy too", lv.channel_on(2)); at(p, 5, 13); await fr(6); check("springs back", not lv.channel_on(2))
	at(p, 7, 11); await fr(6); lv._load_room(lv.data.room("grotto")); await fr(3); check("lets go when left", not lv.channel_on(2))
	# --- bolted crates: every one can be smashed by the slingshot, by nothing else
	for c: Array in [["higuera_hills", "meadow", 43, 22, 1, 0], ["copperline_mine", "yard", 8, 23, 1, 0], ["frostbell_peaks", "slopes", 43, 33, 0, 1], ["tempura_keep", "gate", 42, 29, 0, 1]]:
		p = await go(c[0], c[1]); lv.toggle_co_op(); await fr(2); var q := lv.players[1]; var b := ent("bolted") as Breakable
		for e in lv.entities:
			if is_instance_valid(e) and e is Enemy: e.queue_free()
		b.hit(9, Vector2(1, 0), "punch", p); b.hit(9, Vector2(1, 0), "dash", p); await fr(3); check(c[0] + " crate holds", is_instance_valid(b) and b.is_box)
		var along := Vector2(c[4], c[5]); var best := false
		for s: int in [1, -1]:
			var pp := Vector2(c[2], c[3]) - along * 2 * s; var qq := Vector2(c[2], c[3]) + along * 3 * s
			at(p, pp.x, pp.y); at(q, qq.x, qq.y); await fr(3)
			if best or lv.terrain.height_at(p.world_pos.x, p.world_pos.y) < 0 or lv.terrain.height_at(q.world_pos.x, q.world_pos.y) < 0: continue
			p.sling(along * s); await fr(40); best = not is_instance_valid(b) or b.is_queued_for_deletion()
		check(c[0] + " crate smashed", best); check("coins spill", ent("coin") != null); lv.toggle_co_op(); await fr(2)
	# --- by hand, with the real band
	p = await go("higuera_hills", "meadow"); lv.toggle_co_op(); await fr(2); var q2 := lv.players[1]; var b2 := ent("bolted"); at(p, 40, 22); at(q2, 45, 22); await fr(3)
	for a: String in ["p1_move_left", "p1_move_up", "p2_move_right", "p2_move_down"]: Input.action_press(a)
	await fr(120); check("band winds up around a crate", lv._charge >= 1.0, [lv._charge, p.world_pos, q2.world_pos]); hold(["left", "up"], false); await fr(50)
	for a: String in ["p2_move_right", "p2_move_down"]: Input.action_release(a)
	check("smashed for real", not is_instance_valid(b2) or b2.is_queued_for_deletion(), [p.world_pos, q2.world_pos]); lv.toggle_co_op(); await fr(2)
	# --- time stone and dash dust
	p = await go("copperline_mine", "deep"); at(p, 35, 32); await fr(8); check("metalsaur first", p.form == "metal", p.form); at(p, 30, 28); await fr(8); check("time stone turns back", p.form == "default", p.form)
	p = await go("frostbell_peaks", "slopes"); at(p, 15, 30); await fr(8); check("dash dust", p.speed_time > 0.0, p.speed_time)
func modes() -> void:
	for d: String in ["Easy", "Normal", "Hard"]:
		GameState.settings["levels"] = d; var hearts: int = GameState.DIFFICULTY[d]["hearts"]; var p := await start(room([])); GameState.lives = 3
		check(d + " hearts", p.hp == hearts, p.hp); p._fell(); check(d + " falling", p.hp == (hearts if d == "Easy" else hearts - 1), p.hp)
		p.hp = hearts; p._invuln = 0.0; p.hurt(1, Vector2.ZERO); var n := 0
		while not p.vulnerable() and n < 300: await fr(1); n += 1
		check(d + " grace", absf(n / 60.0 - GameState.DIFFICULTY[d]["grace"]) < 0.1, n / 60.0)
		check(d + " lives", GameState.lose_life() and GameState.lives == (3 if d == "Easy" else 2), GameState.lives)
		GameState.lives = 1; check(d + " last life", GameState.lose_life() == (d == "Easy"))
	GameState.lives = 3; GameState.settings["levels"] = "Normal"; GameState.settings["no_damage"] = true
	var p := await start(room([])); p.hurt(1, Vector2.ZERO); p._fell(); check("no damage", p.hp == 3, p.hp); GameState.settings["no_damage"] = false
func magnet() -> void:
	var types := ["coin", "heart", "oneup", "key", "relic", "rockdust", "dashdust"]
	for t: String in types:
		var p := await start(room([{"t": t, "x": 9, "y": 12}])); at(p, 4, 12); await fr(40); check(t + " waits far away", ent(t) != null and ent(t).world_pos == ent(t).home)
		at(p, 6.6, 12); p.hp = p.max_hp; await fr(60)
		if t == "heart": check("heart waits for the hurt", ent(t) != null); p.hp = 1; await fr(60)
		check(t + " flies to the hero", ent(t) == null, ent(t).world_pos if ent(t) else "")
	var walls := {"wall": func(_l: LevelData, r: RoomData) -> void: r.put(8, 12, 4, Tiles.GROUND); r.put(8, 11, 4, Tiles.GROUND); r.put(8, 13, 4, Tiles.GROUND), "ledge": func(_l: LevelData, r: RoomData) -> void:
		for y in 24:
			for x in range(8, 24): r.put(x, y, 4, Tiles.GROUND)}
	for w: String in walls:
		for t: String in ["coin", "key", "relic"]:
			var p := await start(room([{"t": t, "x": 9, "y": 12}], walls[w])); at(p, 6.9, 12); await fr(60); check("%s stays behind a %s" % [t, w], ent(t) != null)
	var p := await start(room([{"t": "key", "x": 9, "y": 12}, {"t": "gate", "x": 8, "y": 12, "ch": 1, "face": 1}])); at(p, 7, 12); await fr(60); check("key stays behind a gate", ent("key") != null)
	p = await start(room([{"t": "coin", "x": 9, "y": 12}])); at(p, 7, 12); await fr(24); var c := ent("coin")
	if c: at(p, 20, 20); await fr(60); check("goes home when left", ent("coin") != null and c.world_pos == c.home, c.world_pos)
	# boxes: everything they throw out ends up with the hero
	p = await start(room([{"t": "itembox", "x": 8, "y": 12, "holds": "coin"}])); at(p, 6, 12); var had := lv.coins; ent("itembox").hit(1, Vector2(1, 0), "punch", p); await fr(150); check("box coins come along", lv.coins == had + 5, lv.coins - had)
## White salt has to mean "you get up there" and purple weed "you do not", for every form, from ground and from water.
func ledges() -> void:
	for c: Array in [["default", 1], ["default", 2], ["default", 3], ["metal", 2], ["metal", 3], ["phocid", 2], ["phocid", 3], ["serpent", 3], ["serpent", 4], ["serpent", 5], ["default", 1, "w"], ["default", 2, "w"], ["default", 3, "w"], ["phocid", 2, "w"], ["phocid", 3, "w"], ["serpent", 3, "w"], ["serpent", 4, "w"], ["default", 2, "g"], ["default", 3, "g"], ["metal", 2, "g"], ["metal", 1, "g"], ["phocid", 2, "g"], ["serpent", 4, "g"], ["serpent", 5, "g"]]:
		var wet: bool = c.back() is String and c.back() == "w"; var gap: bool = c.back() is String and c.back() == "g"; var n: int = c[1]; var up := false; var says := Terrain.Growth.NONE
		for late: int in [6, 12, 18, 24]:
			if up: break
			var p := await start(room([], func(_l: LevelData, r: RoomData) -> void:
				for y in 24:
					for x in range(12, 24): r.put(x, y, 1 + n, Tiles.GROUND)
					if wet:
						for x in range(8, 12): r.put(x, y, 1, Tiles.WATER)
					if gap:
						for x in range(12 - Terrain.GAP, 12): r.put(x, y, 0, Tiles.VOID)))
			p.set_form(c[0]); at(p, 5 if gap else 10, 12, 10.0 if wet else -1.0); await fr(8)
			says = lv.terrain._growth(12, 12, 11, 12)
			Input.action_press("p1_move_right"); Input.action_press("p1_move_down")
			while gap and p.world_pos.x < (12 - Terrain.GAP) * 2.0 - 0.5: await fr(1)
			Input.action_press("p1_jump"); await fr(late); Input.action_release("p1_jump"); await fr(2); Input.action_press("p1_jump")
			for i in 70:
				await fr(1); up = up or (p.on_ground and p.world_pos.z > n * 16.0 + 14.0)
			for a: String in ["move_right", "move_down", "jump"]: Input.action_release("p1_" + a)
		check("%s, %d blocks%s: the ledge tells the truth" % [c[0], n, " from water" if wet else " over a gap" if gap else ""], says == (Terrain.Growth.SALT if up else Terrain.Growth.WEED), [up, says])
	# only next to ground somebody can stand on
	await start(room([], func(_l: LevelData, r: RoomData) -> void:
		r.put(12, 12, 3, Tiles.GROUND)
		for x in range(13, 24): r.put(x, 12, 0, Tiles.VOID)
		for x in 12: r.put(x, 12, 1, Tiles.LAVA)
		r.put(12, 11, 1, Tiles.SPIKES)))
	var t := lv.terrain; check("nothing grows over a pit", [t._growth(12, 12, 13, 12), t._growth(12, 12, 11, 12), t._growth(12, 12, 13, 12)] == [0, 0, 0]); check("spikes are looked across", t._growth(12, 12, 12, 11) == Terrain.Growth.SALT); check("but beside it", t._growth(12, 12, 12, 13) == Terrain.Growth.SALT)
	# the shade follows landings, not jumps
	var p := lv.players[0]; at(p, 4, 4); await fr(120); var eye := lv._eye; check("eye on the ground", absf(eye - 1.0) < 0.05, eye); await press("jump", 2); await fr(8); check("not in the air", absf(lv._eye - eye) < 0.05); at(p, 12, 12); await fr(120); check("follows upstairs", absf(lv._eye - 3.0) < 0.1, lv._eye)
	# in the sky: weed around exactly what is in the way
	var f := await sky(); check("weed at flying height", f.terrain.band == 3 and Flight.WALL > 3 * 16 and Flight.WALL <= 4 * 16)
	f.queue_free(); fl = null; await fr(2)
func fists() -> void:
	# distance: hits at 3.5 cells, not at 5
	for q: Array in [[7.4, true], [9.6, false]]:
		var p := await start(room([{"t": "barrel", "x": 10, "y": 12}])); at(p, 10 - q[0] / 2.0, 12); await fr(3); p.facing = Vector2(1, 0); await press("attack", 2); await fr(4); check("reach %.1f" % q[0], (ent("barrel") == null) == q[1])
	# only what the hero looks at pulls the fist, and the hero never turns for it
	for q: Array in [[0, true], [25, true], [-40, true], [65, false], [120, false], [180, false]]:
		var p := await start(room([{"t": "spitter", "x": 10, "y": 12}])); var e := ent("spitter") as Enemy; e.hp = 9; var d := Vector2(1, 0).rotated(deg_to_rad(q[0])); p.respawn_at(e.world_pos - Vector3(d.x, d.y, 0) * 5.0); await fr(3); p.facing = Vector2(1, 0); await press("attack", 2); await fr(4)
		check("aim %d" % q[0], (e.hp < 9) == q[1], e.hp); check("does not turn %d" % q[0], p.facing.is_equal_approx(Vector2(1, 0)), p.facing)
		var way := Vector2(p.pose.punch_at.x, p.pose.punch_at.y); var off := absf(rad_to_deg(way.angle_to(Vector2(way.length(), 0).rotated(PI / 2)))); check("bends a little %d" % q[0], absf(off - (minf(absf(q[0]), 30.0) if q[1] else 0.0)) < 2.0, off)
	# the big fist: something beside its straight way is hit too, also without being the target
	var p := await start(room([{"t": "spitter", "x": 10, "y": 12}, {"t": "spitter", "x": 9, "y": 13}, {"t": "barrel", "x": 12, "y": 15}])); at(p, 8, 12); await fr(3); p.facing = Vector2(1, 0)
	var two := lv.entities.filter(func(e: Entity) -> bool: return e is Enemy); two[0].hp = 9; two[1].hp = 9; two[1].world_pos = p.world_pos + Vector3(2.6, 1.6, 0); await press("attack", 2); await fr(3); check("hits all it touches", two[0].hp < 9 and two[1].hp < 9, [two[0].hp, two[1].hp]); check("and nothing else", ent("barrel") != null)
	# choice: the enemy, not the nearer crate at the side
	p = await start(room([{"t": "spitter", "x": 12, "y": 12}, {"t": "barrel", "x": 11, "y": 14}])); at(p, 9, 12); await fr(3); p.facing = Vector2(1, 0.2).normalized(); await press("attack", 2); await fr(4); check("enemy before crate", ent("barrel") != null and (ent("spitter") as Enemy).hp < 2)
	# not through walls
	p = await start(room([{"t": "spitter", "x": 10, "y": 12}], func(_l: LevelData, r: RoomData) -> void: r.put(9, 12, 4, Tiles.GROUND))); at(p, 8, 12); await fr(3); p.facing = Vector2(1, 0); var hp := (ent("spitter") as Enemy).hp; await press("attack", 2); await fr(4); check("not through a wall", (ent("spitter") as Enemy).hp == hp)
	# fire and ice fly at a target without turning the hero either
	p = await start(room([{"t": "spitter", "x": 12, "y": 13}])); at(p, 8, 12); await fr(3); p.set_form("bush"); p.facing = Vector2(1, 0); await press("attack", 2); await fr(40); check("fire finds it", ent("spitter") == null); check("no turn with fire", p.facing.is_equal_approx(Vector2(1, 0)))
	for w: String in HeroPose.FISTED:
		for f: String in HeroPose.FORMS: check("fist of %s %s" % [w, f], Sprites.has("%s_%s_fist%s" % [w, f, "_0" if w == "vixen" else ""]))
var fl: Flight
func sky(players := 1, level := "Normal") -> Flight:
	if fl: fl.queue_free(); await fr(2)
	GameState.settings["levels"] = level; GameState.set_player_count(players); GameState.flight = "omoa_skies"
	fl = Flight.new(); fl.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(fl); fl._events.clear(); fl._next = 0
	for y in fl.terrain.room.h:
		for x in fl.terrain.room.w: fl.terrain.room.put(x, y, 0, Tiles.VOID)
	fl.terrain.rebuild()
	await fr(2); return fl
func flight() -> void:
	var f := await sky(); var h := f.heroes[0]
	# steering stays on the screen and on the way, equally fast in all directions
	for a: String in ["move_left", "move_right", "move_up", "move_down"]:
		h.go_to(Vector2(0, -8)); var from := Flight.to_screen(h.spot); Input.action_press("p1_" + a); await fr(12); var moved := Flight.to_screen(h.spot).distance_to(from); check("speed " + a, absf(moved - 30.0) < 4.0, moved)
		await fr(200); Input.action_release("p1_" + a); var s := Flight.to_screen(h.spot); check("stays in view " + a, FlightHero.BOUNDS.grow(1).has_point(s) and absf(h.spot.x) <= FlightHero.LANE + 0.01, [s, h.spot])
	check("places convert back", Flight.from_screen(Flight.to_screen(Vector2(3.5, -7))).is_equal_approx(Vector2(3.5, -7)))
	# shots: a target a little off the line is still hit, one far to the side is not
	for q: Array in [[0.0, true], [3.0, true], [9.0, false]]:
		h.go_to(Vector2(-2, -12)); f.shots.list.clear(); var e := f._foe("mine", Vector2(-2 + q[0], 6)); e.hp = 50; e.grounded = false; f.pace = 0.0
		Input.action_press("p1_attack"); await fr(50); Input.action_release("p1_attack"); check("aim %.0f" % q[0], (e.hp < 50) == q[1], e.hp); e.leave(); await fr(2)
	# everything worth having comes along from a distance
	for k: String in ["coin", "heart", "orb_water", "orb_power"]:
		h.go_to(Vector2(0, -8)); h.hp = 1; h.power = 1; h.gauge = 0.0; var c := f.coins; f.drop(k, Vector2(6, -5)); await fr(40)
		check(k + " comes along", {"coin": f.coins == c + 1, "heart": h.hp == 2, "orb_water": h.gauge == 25.0, "orb_power": h.power == 2}[k])
	# a hit costs a heart and a shot, then there is a moment of safety; dodging avoids it
	h.hp = 3; h.power = 3; h.safe = 0.0; f.shoot(h.spot + Vector2(0, 2), Vector2(0, -1)); await fr(20); check("a hit", h.hp == 2 and h.power == 3 and h.safe > 0.5, [h.hp, h.power]); f.shoot(h.spot + Vector2(0, 2), Vector2(0, -1)); await fr(20); check("safe after it", h.hp == 2)
	h.safe = 0.0; f.shots.list.clear(); f.shoot(h.spot + Vector2(0, 2.5), Vector2(0, -1)); await press("dash", 2); await fr(30); check("dodged", h.hp == 2 and h.dodge <= 0.0, [h.hp, h.dodge])
	GameState.settings["levels"] = "Hard"; h.safe = 0.0; h.hurt(); check("Hard takes a shot away too", h.power == 2); h.hp = 2; GameState.settings["levels"] = "Normal"
	GameState.settings["no_damage"] = true; h.safe = 0.0; h.hurt(); check("no damage option", h.hp == 2); GameState.settings["no_damage"] = false
	# steering sideways into a wall only stops there
	var cw := Tiles.to_cell(f.to_world(Vector2(5, -8), 0)); f.pace = 0.0; h.go_to(Vector2(0, -8)); f.terrain.set_cell(cw.x, cw.y, 6, Tiles.GROUND); h.safe = 0.0; h.hp = 3; Input.action_press("p1_move_right"); Input.action_press("p1_move_down"); await fr(30); Input.action_release("p1_move_right"); Input.action_release("p1_move_down"); check("walls stop, without harm", h.hp == 3 and not f.is_wall(h.spot), [h.hp, h.spot]); f.terrain.set_cell(cw.x, cw.y, 0, Tiles.VOID); h.hp = 2
	# the big wave needs a full gauge
	f.shots.list.clear(); f.shoot(Vector2(9, 5), Vector2(0, -0.1)); var imp := f._foe("imp", Vector2(5, 5)); imp.path = "hover"; imp.hold = 5.0; h.gauge = 50.0; await press("jump"); check("not yet", is_instance_valid(imp) and not imp.gone); h.gauge = 100.0; await press("jump"); await fr(2); check("big wave", not is_instance_valid(imp) and f.shots.list.is_empty() and h.gauge < 20.0, h.gauge)
	# walls: bumping into one hurts and sets the hero down beside it, shots stop at it
	f = await sky(); h = f.heroes[0]; f.pace = 11.0; h.go_to(Vector2(0, -8)); h.safe = 0.0
	var c0 := Tiles.to_cell(f.to_world(Vector2(0, 2), 0)); for y in 3:
		for x in 3: f.terrain.set_cell(c0.x - 1 + x, c0.y - y, 6, Tiles.GROUND)
	await fr(2); check("sees the wall coming", h.clear_ahead < 12.0, h.clear_ahead); f.shots.fire(h.spot, Vector2(0, 44), "shot_water", h); await fr(20); check("wall stops shots", f.shots.list.is_empty()); await fr(70); check("bumped once", h.hp == h.max_hp - 1 and not f.is_wall(h.spot), [h.hp, h.spot])
	# groups and what they carry
	f = await sky(); f.spawn_wave({"foe": "imp", "n": 5, "path": "line", "u": 0, "gap": 0.1, "drop": "heart"}); await fr(45); check("five came", f.foes.size() == 5, f.foes.size()); for i in 3: f.foes[i].spot.y = 20.0; f.foes[i].hit(9, f.heroes[0])
	check("most of a group is enough", f.things.any(func(t: Flyer) -> bool: return t is FlightPickup and (t as FlightPickup).kind == "heart"))
	# falling and trying again
	h = f.heroes[0]; h.hp = 1; h.safe = 0.0; h.hurt(); check("out of hearts", f.failed); await fr(100); check("asks to try again", get_tree().paused and f.hud._panel != null); var lives := GameState.lives; f.retry(); await fr(3); check("again from the section", not f.failed and h.hp == h.max_hp and f.dist < 2.0 and GameState.lives == lives and h.visible)
	# the boss: retry goes back to it, beating it ends the flight
	f = await sky(); f.begin(1, true); await fr(200); check("boss arrives", f.boss != null and f.boss.can_be_hit()); h = f.heroes[0]; h.hp = 1; h.safe = 0.0; h.hurt(); await fr(100); f.retry(); await fr(200); check("back at the boss", f.boss != null and f.boss.hp == Buzzlebub.FULL and f.section == 1)
	h.safe = 99.0; f.boss.hit(40, h); check("angry", f.boss.angry()); f.boss.hit(99, h); check("flees", f.boss.s == Buzzlebub.S.FLEE); await fr(300); check("flight complete", f.finished and get_tree().paused); get_tree().paused = false
	# co-op: Happyday joins with F2's function, a fallen partner comes back, both down means try again
	f = await sky(); f.toggle_co_op(); check("Happyday joins", f.heroes.size() == 2 and f.heroes[1].dragon == null); var b := f.heroes[1]; b.hp = 1; b.safe = 0.0; b.hurt(); check("partner down", b.is_down() and not f.failed); await fr(260); check("partner back", not b.is_down() and b.hp == 2, b.hp); check("other ending", f.end_scene() == "omoa_duo")
	for q in f.heroes: q.hp = 1; q.safe = 0.0; q.hurt()
	check("both down", f.failed); await fr(100); f.retry(); f.toggle_co_op(); check("leaves again", f.heroes.size() == 1 and f.end_scene() == "omoa_solo")
	for d: String in GameState.DIFFICULTY: f = await sky(1, d); check("hearts " + d, f.heroes[0].max_hp == GameState.DIFFICULTY[d]["hearts"])
	# every section: sorted events, every tower leaves a way past, the first ground is free
	for i in f.info["sections"].size():
		f = await sky(); f.begin(i); var narrow := []
		for d in int(f.info["sections"][i]["length"]):
			f.dist = d; var free := 0; for x in range(-11, 12): free += 0 if f.is_wall(Vector2(x, 0)) else 1
			if free < 8: narrow.append([d, free])
		check("section %d has a way through" % i, narrow.is_empty(), narrow.slice(0, 4))
	GameState.settings["levels"] = "Normal"; GameState.set_player_count(1)

## The lookup of solid objects by area must say the same as asking every object.
func boxes() -> void:
	seed(4); var seen := 0; var wrong := 0
	for f: String in ["higuera_hills", "copperline_mine", "frostbell_peaks", "tempura_keep"]:
		var l := LevelData.load_file("res://data/levels/%s.json" % f)
		for r in l.rooms:
			if lv: lv.queue_free(); await fr(2)
			lv = Level.new(); lv.playtest = true; add_child(lv); lv.begin(l, r.id); lv.players[0]._invuln = 999.0
			for round in 6:
				await fr(12)
				var solid := lv.entities.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.is_queued_for_deletion() and e.is_box); seen += solid.size()
				for i in 150:
					var c: Vector3 = solid.pick_random().world_pos if solid.size() and i % 2 else Vector3(randf() * r.w * 2, randf() * r.h * 2, 0)
					var x := c.x + randf_range(-2, 2); var y := c.y + randf_range(-2, 2); var z := c.z + randf_range(-20, 60)
					var floor_z := lv.terrain.height_at(x, y); var ground := floor_z; var hit := floor_z > z + 7.0
					for b: Entity in solid:
						if b.box_contains(x, y, 0.25) and b.box_top() > floor_z and b.box_top() <= z + 7.0: floor_z = b.box_top()
						if b.box_contains(x, y) and not b.one_way and b.box_top() > z + 7.0 and b.world_pos.z < z + 14.0: hit = true
					var cell := Vector2i(floori(x / 2), floori(y / 2))
					var plain := Tiles.surface(r.height(cell.x, cell.y), lv.room.tile(cell.x, cell.y), x / 2 - cell.x, y / 2 - cell.y) if lv.room.inside(cell.x, cell.y) else -1000.0
					if lv.floor_at(x, y, z) != floor_z or lv.blocked_at(x, y, z, 14.0) != hit or ground != plain: wrong += 1
	check("enough solid objects", seen > 300, seen); check("same answers", wrong == 0, wrong)

## Texts name the controls for keyboard and gamepad through InputManager.expand().
func controls() -> void:
	var a := UI.PAD_MARK + String.chr(0xE000)
	InputManager.show_pad(""); check("both controls", InputManager.expand("PRESS {jump}!") == "PRESS J/" + a + "!", InputManager.expand("PRESS {jump}!"))
	check("capitals, player 2", InputManager.expand("{JUMP}", 2) == "Z/" + a, InputManager.expand("{JUMP}", 2))
	check("other braces stay", InputManager.expand("A {WHAT} B { C") == "A {WHAT} B { C", InputManager.expand("A {WHAT} B { C"))
	InputManager.custom = {"p1_jump": KEY_H}; check("follows changed keys", InputManager.expand("{jump}").begins_with("H/")); InputManager.custom = {}
	for who: Array in [["DualSense Wireless Controller", "sony"], ["Wireless Controller (STANDARD GAMEPAD Vendor: 054c Product: 09cc)", "sony"], ["Nintendo Switch Pro Controller", "nintendo"], ["Xbox Series Controller", "xbox"], ["Generic USB Joystick", "xbox"]]:
		InputManager.show_pad(who[0]); check("%s is %s" % who, InputManager.pad_kind == who[1], InputManager.pad_kind)
	InputManager.show_pad(""); var missing := []
	for i in 22:
		if not UI.font().has_char(0xE000 + i): missing.append(i)
	check("font has every button", missing.is_empty(), missing)
	var texts: Array = FormOrb.FORM_HINTS.values()
	for h: Array in TacticsBattle.HELP: texts.append(h[0])
	for page: Array in HowToPlay.ROWS:
		for r: Array in page: texts.append_array(r)
	for f: String in ["higuera_hills", "copperline_mine", "frostbell_peaks", "tempura_keep"]:
		for r in LevelData.load_file("res://data/levels/%s.json" % f).rooms:
			for o: Dictionary in r.objects: texts.append(str(o.get("text", "")))
	var raw := texts.map(func(s: String) -> String: return InputManager.expand(s)).filter(func(s: String) -> bool: return s.contains("{"))
	check("every text resolves", texts.size() > 60 and raw.is_empty(), raw)
	GameState.player_count = 1; InputManager.apply()
	var e := InputEventJoypadButton.new(); e.button_index = JOY_BUTTON_A; e.device = 1; e.pressed = true; Input.parse_input_event(e); Input.flush_buffered_events()
	check("alone, any gamepad works", Input.is_action_pressed("p1_jump"))
	e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await fr(2)
