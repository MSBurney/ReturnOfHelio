extends Node

## Mashes buttons on the world map and in battles.
## arguments: seed frames players

var held := ""
func press(a: String, on: bool) -> void:
	var e := InputEventAction.new(); e.action = a; e.pressed = on; Input.parse_input_event(e)
func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/name")).ends_with("TEST"):
		print("Start the tests with  python tests/run.py  - it works on a copy, so your save stays safe."); get_tree().quit(1); return
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args(); seed(int(a[0])); var left := int(a[1])
	get_parent().remove_child.call_deferred(self); await get_tree().process_frame
	(Engine.get_main_loop() as SceneTree).root.add_child(self)
	GameState._reset(); GameState.set_player_count(int(a[2])); GameState.battle_help_seen = int(a[0]) % 2 == 0
	if int(a[0]) % 3 == 0: GameState.unlock_secret_hero()
	GameState.record_clear({"level": "higuera_hills", "exit": ["normal", "secret"][int(a[0]) % 2], "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000})
	for l: String in ["copperline_mine", "frostbell_peaks"]: GameState.record_clear({"level": l, "exit": "normal", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000})
	GameState.fresh_path = ""; GameState.map_at = ["higuera_hills", "copperline_mine", "frostbell_peaks"][int(a[0]) % 3]
	GameState.go(GameState.WORLD_MAP)
	var stuck := 0; var n := {"battles": 0, "won": 0, "lost": 0, "levels": 0, "stuck": 0, "hero_over": 0}; var last: Node = null; var over := false; var lv_t := 0; var turns := 0; var seen_turn := 0
	while left > 0:
		left -= 1; await get_tree().process_frame
		var s := get_tree().current_scene
		if s == null: continue
		if s != last:
			last = s; over = false; lv_t = 0; stuck = 0
			if s is TacticsBattle:
				n["battles"] += 1
				if int(a[0]) % 3 == 0: GameState.settings["battles"] = ["Hard", "Normal"].pick_random(); (s as TacticsBattle).board.units[1].hp = 3
				else:
					for u in (s as TacticsBattle).board.side_units(1): u.hp = 3
			if s is Level: n["levels"] += 1
		if s is Level or s is TitleScreen:
			lv_t += 1
			if lv_t == 40:
				if s is Level: GameState.record_clear({"level": "higuera_hills", "exit": "normal", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000}); GameState.fresh_path = ""; GameState.map_at = ["higuera_hills", "copperline_mine", "frostbell_peaks"].pick_random()
				GameState.go(GameState.WORLD_MAP)
			continue
		if s is TacticsBattle:
			var b := s as TacticsBattle
			if b.board.turn != seen_turn: seen_turn = b.board.turn; turns += 1
			stuck = stuck + 1 if b.state == b.S.BUSY and not b._help else 0
			if stuck == 2400: n["stuck"] += 1; print("SOFTLOCK busy")
			var cells := {}
			for u in b.board.units:
				if u.alive():
					if cells.has(u.cell) and b.state != b.S.BUSY: print("SOFTLOCK two units on ", u.cell)
					cells[u.cell] = true
					if not b.board.inside(u.cell) or u.hp > u.max_hp: print("SOFTLOCK bad unit")
			if b.state != b.S.OVER: over = false
			if b.state == b.S.OVER and not over: over = true; n["won" if b.board.winner() == 0 else "lost"] += 1
			# often do something sensible, or battles would never end
			if b.state == b.S.BROWSE and randf() < 0.1:
				var mine := b.board.side_units(0).filter(func(u: TacticsBoard.Unit) -> bool: return not u.acted)
				if not mine.is_empty(): b.cursor = mine.pick_random().cell; b._refresh()
			elif b.state == b.S.MOVE and randf() < 0.1: b.cursor = b.board.plan(b.picked)["to"] if randf() < 0.8 else b._moves.keys().pick_random()
		if held != "": press(held, false); held = ""
		elif randf() < 0.35:
			held = ["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_up", "ui_down", "ui_left", "ui_right", "ui_right", "ui_cancel", "p1_jump"].pick_random()
			if held == "ui_cancel" and randf() < 0.6: held = "ui_left"
			press(held, true)
			if randf() < 0.05:
				var m := InputEventMouseButton.new(); m.button_index = [1, 1, 2].pick_random(); m.pressed = true; m.position = Vector2(randf() * 426, randf() * 240); Input.parse_input_event(m)
	print("BFUZZ done ", n, " turns ", turns); get_tree().quit()
