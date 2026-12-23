extends Node

## Plays each battle many times without graphics and prints how often each kind of player wins.
## arguments: difficulty battle_number starting_experience

func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/name")).ends_with("TEST"):
		print("Start the tests with  python tests/run.py  - it works on a copy, so your save stays safe."); get_tree().quit(1); return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/battles.json"))["battles"]
	var lvl: String = OS.get_cmdline_user_args()[0]; seed(5)
	var a := OS.get_cmdline_user_args(); data = data[int(a[1])]; var xp := int(a[2]); var army := {}
	for d: Dictionary in data["party"]: army[d["unit"]] = xp
	for mode: String in ["hints", "greedy", "careful", "sloppy", "random"]:
		var won := 0; var gain := 0; var turns: Array = []; var left := 0; var N := 60 if mode != "hints" else 50; var worst := 0
		for g in N:
			var b := TacticsBoard.new(data, lvl, army)
			while b.winner() < 0 and b.turn < 40:
				for side in 2:
					b.begin_phase(side)
					if side == 0 and mode == "hints":
						while b.winner() < 0:
							var t0 := Time.get_ticks_usec(); var h := b.advise(0); worst = maxi(worst, Time.get_ticks_usec() - t0)
							if h.is_empty(): break
							if randf() < 0.15: h["unit"].acted = true; continue   # does not always listen
							h["unit"].cell = h["to"]; h["unit"].acted = true
							if h["target"]: b.attack(h["unit"], h["target"])
					var list := b.side_units(side); list.shuffle()
					for u in list:
						if b.winner() >= 0: break
						if u.acted or not u.alive(): continue
						var p := b.plan(u)
						var rnd: bool = mode == "random" or (mode == "sloppy" and randf() < 0.4)
						if side == 0 and rnd:
							p["to"] = b.destinations(u).keys().pick_random(); var tt := b.targets(u, p["to"]); p["target"] = tt.pick_random() if not tt.is_empty() else null
						elif side == 0 and mode == "careful" and p["target"] == null and b.side_units(1).size() > 1:
							var dg := b.danger(u); var spots := b.destinations(u).keys().filter(func(c: Vector2i) -> bool: return not dg.has(c))
							p["to"] = u.cell if spots.is_empty() else spots.pick_random()
						u.cell = p["to"]; u.acted = true
						if p["target"]:
							if p["target"].side == side: b.heal(u, p["target"])
							else: b.attack(u, p["target"])
					b.end_phase(side)
					if b.winner() >= 0: break
			if b.winner() == 0: won += 1; left += b.side_units(0).size(); for q in b.units: gain += (q.xp + (30 if q.alive() else 0)) if q.side == 0 else 0
			turns.append(b.turn)
		turns.sort()
		print("b%s xp%d " % [a[1], xp], "gain each %d  " % (gain / maxi(won, 1) / data["party"].size()), "%s %s: won %d%%  turns med %d max %d  survivors %.1f%s" % [lvl, mode, won * 100 / N, turns[N/2], turns[-1], float(left) / maxi(won, 1), "  slowest hint %d ms" % (worst / 1000) if mode == "hints" else ""])
	get_tree().quit()
