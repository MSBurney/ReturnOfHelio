extends Node

## Plays a whole level through real button presses, following a route file written by tests/routes.py.
## arguments: route.json [enemies] [verbose] [dbg] [seed=N]

var lv: Level
var pol: Dictionary
var stage := 0
var t := 0.0
var limit := 200.0
var falls := 0
var hits := 0
var last := ""
var held := {}
var enemies := false
var verbose := false
var stuck := 0.0
var done := false
var plan: Array = []      # active airborne plan [target Vector2 cell | entity, kind]
var DIRV: Array = []
var last_hp := 3
var jumped := 0.0
var lantern := -1
var fan: Entity = null
var ended := ""

func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/name")).ends_with("TEST"):
		print("Start the tests with  python tests/run.py  - it works on a copy, so your save stays safe."); get_tree().quit(1); return
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	var q: Variant = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	pol = q if q else {}
	if not pol:
		done = true
		get_tree().quit()
		return
	enemies = "enemies" in a
	verbose = "verbose" in a
	GameState.settings["hit_stop"] = false
	seed(7)
	for s in a:
		if s.begins_with("seed="): seed(int(s.substr(5)))
	for i in 72:
		var ang := TAU * i / 72.0
		var inp := Vector2.from_angle(ang)
		DIRV.append([inp, IsoUtils.input_to_world_direction(inp).normalized()])
	lv = Level.new()
	add_child(lv)
	var l := LevelData.load_file(pol["file"])
	if not enemies:
		for r in l.rooms:
			r.objects = r.objects.filter(func(o: Dictionary) -> bool: return ObjectDB.info(o["t"]).get("cat") != "Enemies" or o["t"] == "boss")
	lv.playtest = true
	lv.playtest_ended.connect(func(r: String) -> void: ended = r)
	lv.begin(l)

func press(a: String, on: bool, s := 1.0) -> void:
	if on: Input.action_press("p1_" + a, s)
	else: Input.action_release("p1_" + a)

func steer(d: Vector2) -> void:
	var best: Vector2 = Vector2.ZERO
	if d.length() > 0.05:
		var bf := -2.0
		for v in DIRV:
			var f: float = (v[1] as Vector2).dot(d.normalized())
			if f > bf:
				bf = f
				best = v[0]
	press("move_right", best.x > 0.01, best.x)
	press("move_left", best.x < -0.01, -best.x)
	press("move_down", best.y > 0.01, best.y)
	press("move_up", best.y < -0.01, -best.y)

func tap(a: String) -> void:
	press(a, false)
	held[a] = 2
	jumped = t

func finish(msg: String) -> void:
	done = true
	print("%s %s: %s  time %.1fs falls/hits %d deaths %d coins %d stage %d at %s" % [pol["name"], "with enemies" if enemies else "no enemies", msg, t, hits, lv.deaths, lv.coins, stage, last])
	get_tree().quit()

func _physics_process(delta: float) -> void:
	if done: return
	t += delta
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			var every := 150
			if int(round(t * 60)) % every == 0: get_viewport().get_texture().get_image().save_png("%s_%03d.png" % [a.substr(6), int(round(t * 60)) / every])
	if ended == "cleared": finish("FINISHED"); return
	if t > limit: finish("TIMEOUT"); return
	for a: String in held.keys():
		held[a] -= 1
		press(a, held[a] > 0 or held[a] == 1)
		if held[a] <= -14: held.erase(a); press(a, false)
	if lv.finished or lv._busy or lv.players.is_empty(): return
	var p := lv.players[0]
	if p.is_dead or p.control_locked:
		steer(Vector2.ZERO); return
	if not enemies and not lv.boss: p._invuln = 0.5
	if p.hp < last_hp:
		hits += 1
		if verbose: print("  -hp at %s t=%.1f state=%s" % [last, t, p.anim_name()])
	last_hp = p.hp
	if p.hp == 1: p.hp = 3; last_hp = 3
	if boss(p, delta): return
	var st: Dictionary = pol["stages"][stage]
	var c := Tiles.to_cell(p.world_pos)
	if lv.room.id == st["room"]:
		var got := false
		match st["target"]:
			"key": got = lv.keys > 0
			"switch": got = lv.channel_on(1)
			"boss": got = lv.boss == null and lv.time > 1.0 and t > 5 and _boss_dead()
			"cracked": got = not lv.active_entities().any(func(e: Entity) -> bool: return e is Breakable and e.type == "cracked" and Tiles.to_cell(e.world_pos).x == 26)
		if got and stage < pol["stages"].size() - 1:
			stage += 1
			if verbose: print("  stage ", stage, " t=%.1f" % t)
			plan = []
			return
	if p.cart:
		var ct := p.cart
		var n: Vector2i = ct.get("_cell")
		var ah: Vector2i = n + Tiles.DIRS[ct.get("dir")]
		var rem := Vector2(p.world_pos.x, p.world_pos.y).distance_to(Vector2((n.x + 0.5) * 2, (n.y + 0.5) * 2))
		if lv.room.tile(ah.x, ah.y) == Tiles.VOID and rem < 0.8 and not ct.call("_rail", n + Tiles.DIRS[(int(ct.get("dir")) + 1) % 4]) and not ct.call("_rail", n + Tiles.DIRS[(int(ct.get("dir")) + 3) % 4]): tap("jump")
		plan = []
		return
	if p.on_ground:
		_ground(p, st, c)
	else:
		_air(p, st)

func _boss_dead() -> bool:
	return lv.memory.keys().any(func(k: String) -> bool: return "boss" in k)

func key_of(p: Player) -> String:
	if p.ride is MovingPlatform:
		return "%s|P|%d|%s" % [lv.room.id, index_of(p.ride), p.form]
	var c := Tiles.to_cell(p.world_pos)
	return "%s|%d|%d|%s" % [lv.room.id, c.x, c.y, p.form]

func index_of(e: Entity) -> int:
	# index in the original room list
	var objs: Array = JSON.parse_string(FileAccess.get_file_as_string(pol["file"]))["rooms"].filter(func(r: Dictionary) -> bool: return r["id"] == lv.room.id)[0]["objects"]
	for i in objs.size():
		if objs[i]["t"] == e.props["t"] and objs[i]["x"] == e.props["x"] and objs[i]["y"] == e.props["y"]: return i
	return -1

var _idx := {}
func by_index(i: int) -> Entity:
	var k := "%s|%d" % [lv.room.id, i]
	for e in lv.entities:
		if is_instance_valid(e) and (e is MovingPlatform or e is HomingLantern) and index_of_cached(e) == i: return e
	return null
func index_of_cached(e: Entity) -> int:
	var k := lv.room.id + e.key
	if not _idx.has(k): _idx[k] = index_of(e)
	return _idx[k]

func _ground(p: Player, st: Dictionary, c: Vector2i) -> void:
	if t - jumped < 0.12 and not plan.is_empty():
		_air(p, st)
		return
	lantern = -1
	var k := key_of(p)
	var pos := Vector2(p.world_pos.x, p.world_pos.y)
	if k != last:
		if verbose: print("    %.1f %s -> %s" % [t, k, st["policy"].get(k)])
		last = k
		stuck = 0.0
	stuck += 1.0 / 60
	var n: Variant = st["policy"].get(k)
	if n == null:
		# at the target or off the map of known states: go to target directly / nearest known neighbour
		var goal := Vector2(st["x"] * 2 + 1, st["y"] * 2 + 1)
		if stuck > 9.0: print(lv.memory, lv.boss, st["target"]); finish("LOST at target " + k); return
		if lv.room.id == st["room"] and goal.distance_to(pos) < 5:
			steer(goal - pos)
			if st["target"] == "cracked" : 
				p.facing = (goal - pos).normalized()
				tap("dash") if int(t * 60) % 40 == 0 else null
			return
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1)]:
			if st["policy"].has("%s|%d|%d|%s" % [lv.room.id, c.x + d.x, c.y + d.y, p.form]):
				steer(Vector2(d))
				if stuck > 1.0 and int(t * 60) % 50 == 0: tap("jump")
				return
		if stuck > 8.0: finish("LOST at " + k)
		return
	if stuck > 14.0: print(lv.memory, lv.boss)
	if stuck > 14.0: finish("STUCK at %s -> %s" % [k, n]); return
	var kind: String = n[4]
	var center := Vector2(c.x * 2 + 1, c.y * 2 + 1)
	if n[1] is String and n[1] == "P":
		var pl := by_index(int(n[2]))
		if pl == null: return
		var to := Vector2(pl.world_pos.x, pl.world_pos.y)
		var dz := pl.world_pos.z - p.world_pos.z
		var gap := maxf(maxf(absf(to.x - pos.x) - pl.box_half.x, absf(to.y - pos.y) - pl.box_half.y), 0.0)
		if gap < 9.0 and dz < 26.0 and dz > -40.0:
			steer(to - pos)
			if gap < 8.0 or stuck > 4: plan = [to, "P", pl]; tap("jump")
		elif center.distance_to(pos) > 0.4: steer(center - pos)
		else: steer(Vector2.ZERO)
		return
	if n[1] is String and n[1] == "L":
		var e := by_index(int(n[2]))
		var to := Vector2(e.world_pos.x, e.world_pos.y)
		steer(to - pos)
		if to.distance_to(pos) < 8.4: plan = [to, "L", e]; lantern = int(n[2]); tap("jump")
		return
	var to := Vector2(n[1] * 2 + 1, n[2] * 2 + 1)
	match kind:
		"walk":
			steer(to - pos)
			plan = [to, "J", null]
			if stuck > 1.2 and int(t * 60) % 45 == 0: tap("dash" if int(t) % 2 == 0 else "jump")
		"jump", "platform":
			if p.ride is MovingPlatform:
				var pz := p.world_pos.z
				var tz := lv.terrain.height_at(to.x, to.y)
				if to.distance_to(pos) < (8.0 if stuck < 7 else 11.5) and tz - pz < 30.0:
					steer(to - pos); plan = [to, "J", null]; tap("jump")
				else: steer((Vector2(p.ride.world_pos.x, p.ride.world_pos.y) - pos).limit_length(0.9) if Vector2(p.ride.world_pos.x, p.ride.world_pos.y).distance_to(pos) > 0.8 else Vector2.ZERO)
				return
			# run up inside the cell, then jump
			var d := (to - pos)
			var tz := lv.terrain.height_at(to.x, to.y)
			if tz < p.world_pos.z - 3 and d.length() < 2.9: steer(d); return
			if center.distance_to(pos) > 0.7 and stuck < 0.7: steer(center - pos); return
			steer(d); plan = [to, "J", null]
			tap("jump")
		"spring", "fan", "cart", "form", "door":
			if kind == "spring" or kind == "fan": plan = [to, "J", null]
			if kind == "door":
				var o: Vector2 = center
				steer(o - pos if o.distance_to(pos) > 0.3 else Vector2(0.1, 0).rotated(t * 9))
				return
			steer(center - pos)
			if center.distance_to(pos) < 0.3 and stuck > 1.0 and int(t * 60) % 60 == 0: tap("jump")
	# nothing

func _air(p: Player, st: Dictionary) -> void:
	var pos := Vector2(p.world_pos.x, p.world_pos.y)
	if lantern >= 0 and not p.is_homing:
		# after a bounce the next step comes from the lantern's own state
		var e: Entity = plan[2]
		if e is HomingLantern and e.get("_gone") > 2.05:
			var n: Variant = st["policy"].get("%s|L|%d|%s" % [lv.room.id, lantern, p.form])
			if verbose: print("    %.1f lantern %d -> %s" % [t, lantern, n])
			if n != null:
				if n[1] is String and n[1] == "L":
					lantern = int(n[2])
					var e2 := by_index(lantern)
					plan = [Vector2(e2.world_pos.x, e2.world_pos.y), "L", e2]
				else:
					lantern = -1
					plan = [Vector2(n[1] * 2 + 1, n[2] * 2 + 1), "J", null]
	if (plan.is_empty() or t - jumped > 0.3) and p.vel.z > 60.0:
		for e in lv.active_entities():
			if (e is SpringPad or e is UpdraftFan or (e is Scenery and e.type == "mushroom")) and Vector2(e.world_pos.x, e.world_pos.y).distance_to(pos) < 2.8:
				var n: Variant = st["policy"].get("%s|%d|%d|%s" % [lv.room.id, e.props["x"], e.props["y"], p.form])
				if n != null and not (n[1] is String): fan = e if e is UpdraftFan else null; plan = [Vector2(n[1] * 2 + 1, n[2] * 2 + 1), "J", null]
	if plan.is_empty():
		steer(Vector2.ZERO); return
	if "dbg" in OS.get_cmdline_user_args() and plan[1] != "L" and int(t * 60) % 6 == 0: print("      air t=%.2f p=%s vz=%.0f to=%s dj=%s lift=%.0f" % [t, p.world_pos, p.vel.z, plan[0], p.can_double_jump, p.lift])
	if plan[1] == "P": plan[0] = Vector2(plan[2].world_pos.x, plan[2].world_pos.y) + Vector2(plan[2].last_move.x, plan[2].last_move.y) * 12.0
	if fan and is_instance_valid(fan) and p.world_pos.z < lv.terrain.height_at(plan[0].x, plan[0].y) + 3.0 and Vector2(fan.world_pos.x, fan.world_pos.y).distance_to(pos) < 2.5:
		var q := Vector2(fan.world_pos.x, fan.world_pos.y) - pos
		steer(q if q.length() > 0.5 else Vector2.ZERO)
		return
	fan = null
	var d: Vector2 = plan[0] - pos - p.hvel * 0.18
	steer(d if d.length() > 0.35 else Vector2.ZERO)
	if p.is_homing: return
	if plan[1] == "L":
		if "dbg" in OS.get_cmdline_user_args() and int(t * 60) % 6 == 0: print("      air t=%.2f p=%s vz=%.0f tgt=%s want=%s dj=%s" % [t, p.world_pos, p.vel.z, p.target.key if p.target else "-", plan[2].key, p.can_double_jump])
		if p.target == plan[2] and t - jumped > 0.12: tap("jump")
		elif p.target == null and p.can_double_jump and p.vel.z < -10.0: tap("jump")
		return
	# second jump: still short of the goal and starting to drop
	var tz: float = plan[2].world_pos.z if plan[1] == "P" else lv.terrain.height_at(plan[0].x, plan[0].y)
	if p.can_double_jump and p.target == null and t - jumped > 0.15 and tz > -100.0:
		var fall := p.vel.z
		var h := p.world_pos.z - tz
		var disc := fall * fall + 700.0 * h
		var tl := (fall + sqrt(disc)) / 350.0 if disc > 0.0 else 0.0
		if (disc <= 0.0 or d.length() > tl * 11.0 + 0.5) and fall < 15.0: tap("jump")

func boss(p: Player, _d: float) -> bool:
	if lv.boss == null: return false
	var b := lv.boss as KingRibbit
	var pos := Vector2(p.world_pos.x, p.world_pos.y)
	var to := Vector2(b.world_pos.x, b.world_pos.y) - pos
	last = "boss hp %d" % b.hp
	if "dbg" in OS.get_cmdline_user_args() and int(t * 60) % 15 == 0: print("      boss %s t=%.2f d=%.1f pz=%.0f bz=%.0f tgt=%s hm=%s st=%s guard=%.1f" % [KingRibbit.S.keys()[b.s], t, to.length(), p.world_pos.z, b.world_pos.z, p.target, b.homing_target, p.anim_name(), b._guard])
	if b.s == KingRibbit.S.SLEEP and p.world_pos.x < 19: steer(Vector2(1, 0)); return true
	var away := b._guard > 0.2 or b.s in [KingRibbit.S.LEAP, KingRibbit.S.LASH, KingRibbit.S.GAPE, KingRibbit.S.ROAR]
	var mid := Vector2(36, 36) - pos
	if away:
		steer((-to.normalized() + mid * 0.12 + to.normalized().orthogonal() * 0.6) if to.length() < 14 else mid)
		for w in b._waves:
			if p.on_ground and absf(pos.distance_to(w["c"]) - w["r"]) < 2.5: tap("jump")
	else:
		steer(to)
		if p.on_ground and to.length() < 9: tap("jump")
		elif not p.on_ground and p.target == b and t - jumped > 0.12 and not p.is_homing: tap("jump")
	return true
