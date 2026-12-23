extends Node

## Mashes buttons in a level and watches for errors, dead ends and heroes in impossible places.
## arguments: level seed frames [hero]

var lv: Level
var acts := ["move_left","move_right","move_up","move_down","jump","attack","dash"]
var resets := 0
var stats := {}
func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/name")).ends_with("TEST"):
		print("Start the tests with  python tests/run.py  - it works on a copy, so your save stays safe."); get_tree().quit(1); return
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	seed(int(a[1]))
	if a.size() > 3: GameState.set("hero", a[3])
	GameState.settings["hit_stop"] = false
	var l := LevelData.load_file("res://data/levels/%s.json" % a[0])
	await _fresh(l)
	var stuck := 0
	for f in int(a[2]):
		await get_tree().physics_frame
		if lv.finished or get_tree().paused:
			get_tree().paused = false
			await _fresh(l)
			continue
		if TransitionManager.busy(): continue
		for i in lv.players.size():
			for n: String in acts:
				var act := "p%d_%s" % [i + 1, n]
				if randf() < (0.12 if n in ["jump","attack","dash"] else 0.04):
					if Input.is_action_pressed(act): Input.action_release(act)
					else: Input.action_press(act)
		var p: Player = lv.players.pick_random()
		if randf() < 0.012 and not p.is_dead and not p.control_locked:      # hop next to something interesting
			var es := lv.entities.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e is Player) and not (e is GoalRing and randf() < 0.9))
			if not es.is_empty():
				var e: Entity = es.pick_random()
				p.respawn_at(e.world_pos + Vector3(randf_range(-3,3), randf_range(-3,3), 22))
				p.on_ground = false
		if randf() < 0.006: p.set_form(HeroPose.FORMS.pick_random())
		if randf() < 0.01: p.hp = p.max_hp
		if randf() < 0.002: p.star_time = 5.0
		if randf() < 0.002: lv.keys += 1
		if randf() < 0.0012 and not lv._busy: lv.toggle_co_op()
		if randf() < 0.0008 and not p.is_dead: p.die(); stats["die"] = stats.get("die", 0) + 1
		if randf() < 0.05: GameState.lives = 9
		# soft-lock watch: nobody alive and nothing pending
		var alive := lv.players.any(func(q: Player) -> bool: return not q.is_dead)
		stuck = 0 if alive or lv._dead_time > 0.0 else stuck + 1
		if stuck == 400: print("SOFTLOCK everyone dead, players=", lv.players.size())
		for q in lv.players:
			if q.cart and q.target: stats["reticle_in_cart"] = stats.get("reticle_in_cart", 0) + 1
			if not q.world_pos.is_finite(): print("NAN position")
	print("FUZZ done ", a, " resets ", resets, " ", stats)
	get_tree().quit()
func _fresh(l: LevelData) -> void:
	resets += 1
	for n: String in acts:
		for i in 2: Input.action_release("p%d_%s" % [i + 1, n])
	if lv: lv.queue_free(); await get_tree().physics_frame; await get_tree().physics_frame
	lv = Level.new(); lv.playtest = true
	add_child(lv)
	lv.process_mode = Node.PROCESS_MODE_PAUSABLE
	var r: RoomData = l.rooms.pick_random()
	lv.begin(l, r.id, Vector2i(-1, -1))
