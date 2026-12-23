extends Node

## Measures how high and far every form gets, and looks for heroes climbing where they should not.
## arguments: walls KIND SEED | gaps | levels NAME SEED FRAMES

var lv: Level
const ACTS := ["move_left","move_right","move_up","move_down","jump","attack","dash"]
func rel() -> void:
	for a: String in ACTS: Input.action_release("p1_" + a)
func pr(a: String, on: bool) -> void:
	if on: Input.action_press("p1_" + a)
	else: Input.action_release("p1_" + a)
func fr(n := 1) -> void:
	for i in n: await get_tree().physics_frame
func make(paint: Callable, objs: Array = []) -> Player:
	if lv: lv.queue_free(); await fr(2)
	var l := LevelData.blank("T"); var r := l.rooms[0]; r.resize(60, 24); r.objects.clear()
	for y in 24:
		for x in 60: r.put(x, y, 0, Tiles.VOID)
	paint.call(r); r.objects.append({"t": "start", "x": 4, "y": 12})
	for o: Dictionary in objs:
		var d := ObjectDB.defaults(o["t"]); d.merge(o, true); r.objects.append(d)
	lv = Level.new(); lv.playtest = true; add_child(lv)
	lv.begin(LevelData.from_dict(JSON.parse_string(JSON.stringify(l.to_dict())))); await fr(2)
	return lv.players[0]
func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/name")).ends_with("TEST"):
		print("Start the tests with  python tests/run.py  - it works on a copy, so your save stays safe."); get_tree().quit(1); return
	GameState.settings["hit_stop"] = false; GameState.player_count = 1; InputManager.apply()
	var a := OS.get_cmdline_user_args(); seed(int(a[2]) if a.size() > 2 else 3)
	await call(a[0], a[1] if a.size() > 1 else "")
	get_tree().quit()
func steer_x(s: int) -> void:      # +x is down-right on screen
	pr("move_right", s > 0); pr("move_down", s > 0); pr("move_left", s < 0); pr("move_up", s < 0)
## random play against a wall n blocks high
func walls(kind: String) -> void:
	for f: String in ["default", "serpent", "phocid", "metal", "bush"]:
		var best := 0
		for n in range(1, 10):
			var objs: Array = {"plain": [], "enemy": [{"t": "nibbler", "x": 10, "y": 12}], "above": [{"t": "nibbler", "x": 13, "y": 12}, {"t": "nibbler", "x": 14, "y": 11}], "barrel": [{"t": "barrel", "x": 10, "y": 12}, {"t": "barrel", "x": 10, "y": 10}]}[kind]
			var ok := false
			for tries in 2:
				var p := await make(func(r: RoomData) -> void:
					for y in range(6, 18):
						for x in range(3, 20): r.put(x, y, 1 if x < 12 else 1 + n, Tiles.GROUND), objs)
				var t := 0
				while t < 1500 and not ok:
					if p.form != f: p.set_form(f)
					p.hp = 3
					if p.world_pos.x < 16.0 or p.world_pos.y < 14.0 or p.world_pos.y > 34.0 or p.world_pos.z < 10.0:
						if p.on_ground or p.world_pos.z < 10.0: p.respawn_at(Tiles.cell_center(9, 12, 16))
					steer_x(1 if randf() < 0.9 else -1)
					var wait_j := randi_range(12, 26)
					# jump, second jump at a random moment, punch and dash mixed in
					for k in 60:
						pr("jump", k == 0 or k == wait_j or (k > wait_j + 4 and randf() < 0.08))
						pr("attack", randf() < 0.12); pr("dash", randf() < 0.03)
						if k == 30 and randf() < 0.3: steer_x(-1)
						if k == 34: steer_x(1)
						await fr(); t += 1
						if p.world_pos.x > 24.2 and p.on_ground and p.world_pos.z > n * 16 + 10: ok = true; break
					rel(); await fr(2)
				if ok: break
			if ok: best = n
			elif n > best + 1: break
		print("walls %s %s: climbs %d blocks" % [kind, f, best])
func gaps(_k: String) -> void:
	for how: String in ["double+air"] if _k == "air" else ["jump", "double", "dash", "dashjump", "dashdouble", "attack+jump double", "double+air"]:
		var best := 0
		for g in range(1, 24):
			var ok := false
			for off: int in [2, 5, 8]:
				var p := await make(func(r: RoomData) -> void:
					for y in range(6, 18):
						for x in range(1, 58):
							if x < 14 or x >= 14 + g: r.put(x, y, 1, Tiles.GROUND))
				p.respawn_at(Tiles.cell_center(4, 12, 16)); steer_x(1)
				var stage := 0; var t0 := 0; var edge := 28.0
				for t in 240:
					rel(); steer_x(1)
					var x := p.world_pos.x
					var dashy: bool = how.begins_with("dash")
					var start: float = edge - (float(off) * 0.12 if not dashy else 1.0 + off * 0.8)
					if stage == 0 and x > start:
						stage = 1; t0 = t
						if how == "attack+jump double": pr("attack", true)
						pr("dash" if dashy else "jump", true)
					elif stage == 1 and dashy and how != "dash" and (x > edge - 0.5 or not p.is_dashing and t > t0 + 2): stage = 2; t0 = t; pr("jump", true)
					elif stage == (2 if dashy else 1) and "double" in how and not p.on_ground and t > t0 + 5 and p.vel.z < (-110.0 if off != 5 else -40.0): stage = 9; pr("jump", true)
					if stage == 9 and p.vel.z > 60.0: stage = 10
					if how == "double+air" and stage == 10 and p.vel.z < (10.0 if off == 2 else (-40.0 if off == 5 else -100.0)): stage = 11; pr("dash", true)
					await fr()
					if p.on_ground and p.world_pos.x > (14 + g) * 2 - 0.3 and p.world_pos.z > 10: ok = true; break
					if p.world_pos.z < -30: break
				if ok: break
			if ok: best = g
			elif g > best + 1: break
		print("gaps %s: clears %d cells" % [how, best])
## random play in a real level, watching for dishonest movement
func levels(name: String) -> void:
	var l := LevelData.load_file("res://data/levels/%s.json" % name); var n := {"snap": 0, "worst": 0.0, "inside": 0, "ghost_homing": 0, "far_homing": 0, "homings": 0, "shadowless": 0, "air": 0}
	lv = Level.new(); lv.playtest = true; add_child(lv); lv.begin(l); var p := lv.players[0]
	var homing := false; var sample := ""
	for f in int(OS.get_cmdline_user_args()[3]):
		for a: String in ACTS:
			if randf() < (0.1 if a in ["jump", "attack", "dash"] else 0.03): pr(a, not Input.is_action_pressed("p1_" + a))
		if randf() < 0.004 and not p.cart and not lv._busy and not p.is_dead:
			var r: RoomData = l.rooms.pick_random()
			if randf() < 0.4 and r.id != lv.room.id: lv._load_room(r)
			for k in 200:
				var c := Vector2i(randi() % lv.room.w, randi() % lv.room.h)
				if Tiles.is_safe(lv.room.tile(c.x, c.y)): p.respawn_at(Tiles.cell_center(c.x, c.y, lv.room.height(c.x, c.y) * 16.0)); break
		if randf() < 0.003: p.set_form(HeroPose.FORMS.pick_random())
		p.hp = 3; GameState.lives = 9
		var z := p.world_pos.z; var was := p.on_ground; var at := p.world_pos; var safe := p._safe; var car := p.cart; var vz := p.vel.z; var hom := p.is_homing
		await fr()
		if lv.finished: break
		if p.is_dead or p.cart or car or lv._busy: homing = p.is_homing; continue
		if at.distance_to(p.world_pos) > 60 or Vector2(at.x - p.world_pos.x, at.y - p.world_pos.y).length() > 4.0 or p.world_pos.is_equal_approx(safe): continue
		var up := p.world_pos.z - z - maxf(vz, 0.0) / 60.0
		if not was and p.on_ground and not hom and up > 3.0:
			n["snap"] += 1; n["worst"] = maxf(n["worst"], up); if up > 9.0: print("SNAP ", lv.room.id, " ", at, " -> ", p.world_pos, " vz ", vz, " ", p.anim_name(), " box ", p.ride)
		var h := lv.terrain.height_at(p.world_pos.x, p.world_pos.y)
		if h > p.world_pos.z + 8.0:
			if p.is_homing: n["ghost_homing"] += 1
			else: n["inside"] += 1
		if p.is_homing and not homing and p.target:
			n["homings"] += 1
			var d := Vector2(p.target.world_pos.x - p.world_pos.x, p.target.world_pos.y - p.world_pos.y).length()
			if d > 8.5 + p.target.radius and p.target != lv.boss: n["far_homing"] += 1        # his arena is open, he may be far
		homing = p.is_homing
		if not p.on_ground:
			n["air"] += 1
			if lv.floor_at(p.world_pos.x, p.world_pos.y, p.world_pos.z, p) < -100: n["shadowless"] += 1
	print("levels ", name, " ", n)
## many attempts at one jump in a real level: which = bramble | gate
func leap(which: String) -> void:
	var S: Array = {"bramble": ["frostbell_peaks", "hearth", [[13, 10], [15, 10], [17, 10], [19, 8], [18, 9]], Vector2(-1, 0), 24.0], "gate": ["tempura_keep", "gate", [[22, 16], [23, 16], [21, 17], [22, 15]], Vector2(1, 0), 56.0]}[which]
	lv = Level.new(); lv.playtest = true; add_child(lv); lv.begin(LevelData.load_file("res://data/levels/%s.json" % S[0])); await fr(3)
	lv._load_room(lv.data.room(S[1])); await fr(3); var p := lv.players[0]; var won := 0; var n := 0; var how := {}
	for t in 700:
		var c: Array = S[2].pick_random(); n += 1
		var z := lv.terrain.height_at(c[0] * 2 + 1, c[1] * 2 + 1)
		p.respawn_at(Vector3(c[0] * 2 + 1, c[1] * 2 + 1, z)); p.hp = 3; p._invuln = 3.0
		steer_x(0); var d: Vector2 = S[3]; var inp := Vector2(d.x - d.y, d.x + d.y).normalized()
		Input.action_press("p1_move_right" if inp.x > 0 else "p1_move_left", absf(inp.x)); Input.action_press("p1_move_down" if inp.y > 0 else "p1_move_up", absf(inp.y))
		var j := randi_range(0, 14); var k := j + randi_range(12, 34); var dash := randi_range(0, 10) if randf() < 0.5 else -1
		for f in 75:
			pr("jump", f == j or f == k or f == k + 9); pr("attack", f == dash and randf() < 0.5); pr("dash", f == dash)
			await fr()
			if p.on_ground and f > j + 5 and ((p.world_pos.x > 56.2 and p.world_pos.z > 120.0) if which == "gate" else p.world_pos.x < 24.0 and absf(p.world_pos.y - 21.0) < 1.2):
				won += 1; how["dash" if dash >= 0 else "jump"] = how.get("dash" if dash >= 0 else "jump", 0) + 1; break
			if lv._busy: break
		rel(); await fr(2)
		while lv._busy or p.is_dead: await fr(5)
		if lv.room.id != S[1]: lv._load_room(lv.data.room(S[1])); await fr(2)
	print("leap %s: %d of %d attempts succeed %s" % [which, won, n, how])
func slings(f: String) -> void:
	for how: String in ["plain", "double", "double+air"]:
		var best := 0.0
		for wait: int in [6, 14, 22]:
			for wait2: int in ([8, 16] if how != "plain" else [1]):
				var p := await make(func(r: RoomData) -> void:
					for y in range(6, 18):
						for x in range(1, 58): r.put(x, y, 1, Tiles.GROUND))
				p.respawn_at(Tiles.cell_center(4, 12, 16)); p.set_form(f); await fr(2); var x0 := p.world_pos.x
				steer_x(1); p.sling(Vector2(1, 0)); await fr(wait)
				if how != "plain": pr("jump", true); await fr(2); pr("jump", false)
				await fr(wait2)
				if how == "double+air": pr("dash", true); await fr(2); pr("dash", false)
				for i in 90:
					if p.on_ground: break
					await fr()
				rel(); best = maxf(best, (p.world_pos.x - x0) / 2.0)
		print("sling ", f, " ", how, ": ", snappedf(best, 0.1), " cells")
