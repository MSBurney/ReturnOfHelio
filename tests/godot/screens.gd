extends Node

## Drives menus, stories, the map, battles and levels in a real window, checks them and saves screenshots.
## arguments: path-prefix-for-pictures name-of-a-test-below

var pre := ""
func act(a: String) -> void:
	var e := InputEventAction.new(); e.action = a; e.pressed = true
	Input.parse_input_event(e)
	await wait(0.05)
	var f := InputEventAction.new(); f.action = a; f.pressed = false
	Input.parse_input_event(f)
	await wait(0.12)
func key(k: int, ctrl := false) -> void:
	for on in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; e.ctrl_pressed = ctrl
		Input.parse_input_event(e)
		await wait(0.06)
func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [pre, n])
func mouse(p: Vector2, b := 0, on := true) -> void:
	var w := get_window().get_screen_transform()
	if b == 0:
		var m := InputEventMouseMotion.new(); m.position = w * p; m.global_position = m.position; m.relative = Vector2(3,2)
		Input.parse_input_event(m)
	else:
		var m := InputEventMouseButton.new(); m.button_index = b as MouseButton; m.pressed = on; m.position = w * p; m.global_position = m.position
		Input.parse_input_event(m)
	await wait(0.04)
func click(p: Vector2, b := 1) -> void:
	await mouse(p); await mouse(p, b, true); await mouse(p, b, false)
func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/name")).ends_with("TEST"):
		print("Start the tests with  python tests/run.py  - it works on a copy, so your save stays safe."); get_tree().quit(1); return
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	pre = a[0]
	get_parent().remove_child.call_deferred(self)
	await get_tree().process_frame
	(Engine.get_main_loop() as SceneTree).root.add_child(self)
	await call(a[1])
	get_tree().quit()
func title() -> void:
	GameState._reset()
	get_tree().change_scene_to_file(GameState.TITLE)
	await until(func() -> bool: return get_tree().current_scene is TitleScreen and (get_tree().current_scene as TitleScreen)._t > 0.8); await shot("title1")
	await act("ui_accept"); await wait(0.3); ck("menu opens", (get_tree().current_scene as TitleScreen)._menu != null); await shot("menu")
	for i in 4: await act("ui_down")
	await act("ui_accept"); await wait(0.2); await shot("options")
	for i in 9: await act("ui_down")
	await act("ui_accept"); await wait(0.2); await shot("controls")
	await act("ui_cancel"); await act("ui_cancel"); await wait(0.2)
	await act("ui_up"); await act("ui_accept"); await wait(0.2); await shot("mylevels"); await act("ui_cancel"); await shot("menu2")
func world() -> void:
	GameState._reset()
	get_tree().change_scene_to_file(GameState.WORLD_MAP)
	await wait(1.0); await shot("wm1")
	GameState.record_clear({"level": "higuera_hills", "exit": "normal", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000})
	get_tree().change_scene_to_file(GameState.WORLD_MAP)
	await wait(3.0); await shot("wm2")
	await act("ui_right"); 
	Input.action_press("ui_right"); Input.action_press("ui_down"); await wait(0.2); Input.action_release("ui_right"); Input.action_release("ui_down")
	await wait(0.6); await shot("wm3")
	await wait(2.5); await shot("wm4")
	GameState.record_clear({"level": "higuera_hills", "exit": "secret", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000})
	GameState.record_clear({"level": "copperline_mine", "exit": "normal", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000})
	GameState.record_clear({"level": "copperline_mine", "exit": "secret", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000})
	GameState.record_clear({"level": "frostbell_peaks", "exit": "normal", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000})
	GameState.map_at = "frostbell_peaks"
	get_tree().change_scene_to_file(GameState.WORLD_MAP)
	await wait(2.5); await shot("wm5")
	await act("pause"); await wait(0.3); await shot("wm6")
	GameState.map_at = "tempura_keep"
	get_tree().change_scene_to_file(GameState.WORLD_MAP)
	await wait(1.5); await shot("wm7")
func level() -> void:
	GameState._reset()
	GameState.play_campaign("higuera_hills")
	await wait(1.6); await shot("lv1")
	await act("pause"); await wait(0.3); await shot("pause")
	await act("ui_down"); await act("ui_accept"); await wait(0.4); await shot("map")
	await act("map"); await wait(0.3)
	var lv: Level = get_tree().current_scene
	lv.players[0].respawn_at(Tiles.cell_center(8, 16, 16)); await wait(1.5); await shot("sign")
	await act("coop_toggle"); await wait(0.8); await shot("coop")
	lv.finish("secret", lv.players[0].world_pos); await wait(1.0); await shot("cheer")
	await wait(5.0); await shot("results")
func over() -> void:
	GameState._reset()
	GameState.play_campaign("tempura_keep")
	await until(func() -> bool: return get_tree().current_scene is Level and (get_tree().current_scene as Level).room != null and not TransitionManager.busy())
	var lv: Level = get_tree().current_scene
	lv._load_room(lv.data.room("throne")); lv._place_players(Tiles.cell_center(14, 18, 16)); await wait(1.4); await shot("boss1")
	for i in 5:
		lv.players[0].hp = 3; await wait(0.9); await shot("boss%d" % (i + 2))
	GameState.lives = 1
	lv.players[0].die(); await wait(1.9); await shot("over")
	GameState.go(GameState.DEMO_COMPLETE); await wait(4.4); await shot("demo1")
	await act("ui_accept"); await wait(6.0); await shot("demo2")
func editor() -> void:
	GameState.edit_path = ""
	get_tree().change_scene_to_file(GameState.EDITOR)
	await wait(1.0); await shot("ed1")
	var ed: LevelEditor = get_tree().current_scene
	# draw water by dragging
	await click(Vector2(18 + 7 * 34, 222)); print("brush ", ed.brush)
	await mouse(Vector2(200, 100)); await mouse(Vector2(200, 100), 1, true)
	for i in 6: await mouse(Vector2(200 + i * 12, 100 + i * 6))
	await mouse(Vector2(260, 130), 1, false)
	await shot("ed2")
	# enemies tab, place
	await click(Vector2(180, 200)); print("cat ", ed.category)
	await click(Vector2(20, 222)); await click(Vector2(180, 120)); print("objects ", ed.room.objects.size())
	await wait(0.2)
	await click(Vector2(180, 118)); await wait(0.2); await shot("ed3"); print("menu ", ed.ui.menu != null)
	await key(KEY_ESCAPE)
	await key(KEY_F1); await wait(0.1); await shot("ed4"); await key(KEY_F1)
	await key(KEY_Z, true); print("after undo ", ed.room.objects.size())
	await key(KEY_F5); await wait(1.5); await shot("ed5"); print("testing ", ed.testing != null)
	await key(KEY_ESCAPE); await wait(0.5); print("testing ", ed.testing != null)
	await key(KEY_ESCAPE); await wait(0.2); await shot("ed6")
	await key(KEY_ESCAPE)
	ed.open(LevelData.load_file("res://data/levels/copperline_mine.json")); await wait(0.4); await shot("ed7")
	ed.ui.room_menu(); await wait(0.2); await shot("ed8"); ed.ui.close_menu()
	ed.ui.open_menu(); await wait(0.2); await shot("ed9"); ed.ui.close_menu()
	ed.ui.level_menu(); await wait(0.1); await act("ui_accept"); await wait(0.2); await shot("ed10")
func ck(n: String, c: bool, info: Variant = "") -> void: print("ok   " if c else "FAIL ", n, "" if c else "  " + str(info))
func pad(b: int) -> void:
	for on in [true, false]:
		var e := InputEventJoypadButton.new(); e.button_index = b as JoyButton; e.pressed = on; e.device = 0
		Input.parse_input_event(e); await wait(0.05)
func stick(ax: int, v: float) -> void:
	for x: float in [v * 0.5, v * 0.8, v, v * 0.9, 0.0]:      # noisy like a real stick
		var e := InputEventJoypadMotion.new(); e.axis = ax as JoyAxis; e.axis_value = x; e.device = 0
		Input.parse_input_event(e); await wait(0.02)
func title_fresh() -> TitleScreen:
	get_tree().change_scene_to_file(GameState.TITLE); await wait(0.1)
	while not (get_tree().current_scene is TitleScreen) or (get_tree().current_scene as TitleScreen)._t < 0.6: await wait(0.05)
	return get_tree().current_scene as TitleScreen
func secret() -> void:
	const CODE := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]
	GameState._reset(); GameState.secret_hero = false; GameState.hero = "helio"
	GameState.set_hero("vixen"); ck("cannot pick her before the code", GameState.hero == "helio")
	var t := await title_fresh()
	await key(KEY_ENTER); await wait(0.2); ck("no Hero row before", not t._menu.items.any(func(i: Dictionary) -> bool: return i["label"] == "Hero"))
	t = await title_fresh()
	for k: int in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_B, KEY_A]: await key(k)
	ck("wrong code does nothing", not GameState.secret_hero and not t._started)
	await key(KEY_UP)                       # an extra UP in front must not spoil it
	for k: int in CODE: await key(k)
	ck("keyboard code", GameState.secret_hero and GameState.hero == "vixen" and not t._started)
	await wait(0.6); await shot("join")
	GameState.hero = "helio"; GameState.secret_hero = false; GameState.load_progress()
	ck("saved and loaded", GameState.secret_hero and GameState.hero == "vixen")
	await key(KEY_ENTER); await wait(0.3); await shot("smenu")
	for i in 9:
		if t._menu.items[t._menu.index]["label"] == "Hero": break
		await key(KEY_DOWN)
	await key(KEY_RIGHT); ck("menu switches to Helio", GameState.hero == "helio" and t._helio.who == "helio")
	await key(KEY_RIGHT); ck("menu switches back", GameState.hero == "vixen")
	GameState.new_game(); await wait(1.6); ck("survives New Game", GameState.secret_hero and GameState.hero == "vixen"); await shot("smap")
	GameState.secret_hero = false; GameState.hero = "helio"; t = await title_fresh()
	for b: int in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_B, JOY_BUTTON_A]: await pad(b)
	ck("gamepad code, A does not start the game", GameState.secret_hero and not t._started)
	GameState.secret_hero = false; t = await title_fresh()
	for v: Array in [[1, -1.0], [1, -1.0], [1, 1.0], [1, 1.0], [0, -1.0], [0, 1.0], [0, -1.0], [0, 1.0]]: await stick(v[0], v[1])
	await pad(JOY_BUTTON_B); await pad(JOY_BUTTON_A); ck("stick code", GameState.secret_hero and not t._started)
	await pad(JOY_BUTTON_A); ck("A starts afterwards", t._started)
func credits() -> void:
	for found: bool in [false, true]:
		GameState.secret_hero = found
		get_tree().change_scene_to_file(GameState.DEMO_COMPLETE); await wait(0.3)
		var d: DemoComplete = get_tree().current_scene
		d._t = 60.0; await wait(0.2); await shot("cred%s" % found)
		if found: d._t = 17.0; await wait(0.1); await shot("cast")
func fox() -> void:
	GameState._reset(); GameState.secret_hero = true; GameState.hero = "vixen"
	GameState.play_campaign("higuera_hills"); await until(func() -> bool: return get_tree().current_scene is Level); await wait(0.6)
	var lv: Level = get_tree().current_scene
	var p := lv.players[0]
	p.respawn_at(Tiles.cell_center(8, 16, 16)); await wait(3.2)
	Input.action_press("p1_move_right"); await wait(0.25); await shot("run"); Input.action_release("p1_move_right")
	await act("p1_jump"); await shot("jump"); await act("p1_jump"); await shot("djump"); await wait(0.8)
	await act("p1_attack"); await shot("punch"); await wait(0.4)
	Input.action_press("p1_move_down"); await act("p1_dash"); await shot("dash"); Input.action_release("p1_move_down")
func menu8() -> void:
	GameState._reset(); GameState.secret_hero = true; GameState.hero = "vixen"
	GameState.records = {"higuera_hills": {"normal": true, "secret": false, "time": 60.0, "relics": [true, false, false], "coins": 3, "coins_total": 89, "score": 5}}
	var t := await title_fresh()
	t._cheer_t = 3.0; t._helio.time = 0.2; await wait(0.15); await shot("cheer8")
	t._say("VIXEN JOINS THE GAME!"); await key(KEY_ENTER); await wait(0.3); await shot("menu8")
func until(c: Callable, limit := 12.0) -> bool:
	while limit > 0.0:
		if c.call(): return true
		await wait(0.05); limit -= 0.05
	return false
func bat() -> TacticsBattle: return get_tree().current_scene as TacticsBattle
func open_battle(help := true, bid := "bridge_ambush") -> TacticsBattle:
	GameState.battle_help_seen = help; GameState.battle = bid; GameState.battle_to = "copperline_mine"
	get_tree().change_scene_to_file(GameState.BATTLE); await wait(0.3)
	return bat()
func curs(b: TacticsBattle, c: Vector2i) -> void:
	while b.cursor.x < c.x: await act("ui_right")
	while b.cursor.x > c.x: await act("ui_left")
	while b.cursor.y < c.y: await act("ui_down")
	while b.cursor.y > c.y: await act("ui_up")
func seen(b: TacticsBattle, c: Vector2i) -> bool:       ## is a square clear of the edges of the screen, the top bar and the prompt?
	return Rect2(12, 50, 402, 184).has_point(b._mid(c) - b._camera.position + UI.SCREEN * 0.5)
func field() -> void:                                   ## large battlefields: camera, map view, lines, nobody covered
	GameState._reset(); GameState.hero = "helio"; GameState.settings["battles"] = "Normal"
	for bid: String in ["bridge_ambush", "tunnel_brawl", "frozen_stand"]:
		var b := await open_battle(true, bid); await until(func() -> bool: return b.state == b.S.BROWSE); await wait(0.5); await shot("fi_%s_0" % bid)
		for u in b.board.units:
			ck("%s: %s has ground under the feet" % [bid, u.name], b.board.terrain(u.cell)["cost"] > 0)
			for o in b.board.units:
				if u != o and TacticsBoard.distance(u.cell, o.cell) < 2: ck("%s: room between %s and %s at the start" % [bid, u.name, o.name], false)
		for corner: Vector2i in [Vector2i.ZERO, Vector2i(b.board.w - 1, 0), Vector2i(b.board.w - 1, b.board.h - 1), Vector2i(0, b.board.h - 1)]:
			b._mouse_led = false; b.cursor = corner; b._refresh(); await wait(0.9); ck("%s: corner %s can be seen" % [bid, corner], seen(b, corner), b._on_screen(corner)); await shot("fi_%s_c%d%d" % [bid, mini(corner.x, 1), mini(corner.y, 1)])
		var slow := 0
		for x in b.board.units: b.cursor = x.cell; var t0 := Time.get_ticks_usec(); b._refresh(); slow = maxi(slow, Time.get_ticks_usec() - t0)
		print(bid, ": slowest look at a unit ", slow / 1000.0, " ms"); ck(bid + ": moving the cursor is quick", slow < 25000, slow)
		var foe: TacticsBoard.Unit = b.board.side_units(1)[0]; b.cursor = foe.cell; b._refresh(); await wait(0.6); await shot("fi_%s_foe" % bid)
		await key(KEY_E); await wait(0.6); var u := b.picked; ck(bid + ": picked unit in view", seen(b, u.cell), b._on_screen(u.cell)); await shot("fi_%s_pick" % bid)
		var spots := b._moves.keys(); spots.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return b._dangers.get(x, []).size() * 100 + x.x > b._dangers.get(y, []).size() * 100 + y.x)
		ck(bid + ": the whole move fits on the screen", spots.all(func(c: Vector2i) -> bool: return Rect2(0, 18, 426, 222).has_point(b._on_screen(c))))
		await curs(b, spots[0]); await wait(0.5); await shot("fi_%s_go" % bid); ck(bid + ": a line for everyone in reach", b._links.size() == b._dangers.get(spots[0], []).size() and b._trail.size() > 0, b._links.size())
		await key(KEY_M); await wait(0.1); ck(bid + ": map view", b._flat); await shot("fi_%s_flat" % bid)
		await click(b._on_screen(spots[-1])); ck(bid + ": moving in the map view", await until(func() -> bool: return b.state == b.S.MENU and u.cell == spots[-1])); await shot("fi_%s_flatmenu" % bid)
		await act("ui_cancel"); await act("ui_cancel"); await pad(JOY_BUTTON_Y); ck(bid + ": Y leaves the map view", not b._flat)
	# the mouse at the edge of the screen moves the camera
	var b := bat(); await mouse(Vector2(213, 120)); await wait(0.3); var was := b._goal; await mouse(Vector2(422, 120)); await wait(0.4); ck("edge of the screen scrolls", b._goal.x > was.x + 40.0, [was, b._goal]); await shot("fi_edge")
	await mouse(Vector2(213, 120)); await wait(0.2); was = b._goal; await wait(0.3); ck("and stops again", b._goal == was)
	var v: TacticsUnit = b._views[b.board.units[0]]; b._look(v.unit.cell); await wait(0.8); await mouse(b._on_screen(v.unit.cell) - Vector2(0, 24)); ck("pointing at a head finds its unit", b.cursor == v.unit.cell, b.cursor)
func battle1() -> void:
	GameState._reset(); GameState.hero = "helio"
	var b := await open_battle(false)
	await wait(0.6); ck("help shows the first time", b._help); await shot("b_help"); await act("ui_accept")
	await wait(0.4); await shot("b_turn"); ck("player turn starts", await until(func() -> bool: return b.state == b.S.BROWSE))
	await wait(0.2); await shot("b_browse")
	await curs(b, Vector2i(8, 1)); await shot("b_foe")
	await act("ui_cancel"); await wait(0.1); ck("field menu", b._menu != null); await shot("b_menu"); await act("ui_cancel")
	ck("menu closes", b.state == b.S.BROWSE)
	await curs(b, Vector2i(2, 5)); await act("ui_accept"); ck("hero picked", b.picked != null and b.picked.kind == "hero"); await wait(0.1); await shot("b_move")
	await curs(b, Vector2i(5, 4)); await act("ui_accept"); await wait(0.25); await shot("b_leap"); await until(func() -> bool: return b.state == b.S.MENU)
	ck("hero flies onto water", b.picked.cell == Vector2i(5, 4)); await wait(0.1); await shot("b_action")
	await act("ui_cancel"); ck("move taken back", await until(func() -> bool: return b.picked != null and b.picked.cell == Vector2i(2, 5) and b.state == b.S.MOVE, 2.0), b.state)
	await curs(b, Vector2i(10, 10)); await act("ui_accept"); ck("too far is refused", b.state == b.S.MOVE)
	await act("ui_cancel"); ck("unit put down", b.state == b.S.BROWSE and b.picked == null, [b.state, b.picked, b.cursor])
	# set up a fight
	var u := b.board.units
	var put := func(i: int, c: Vector2i) -> void: u[i].cell = c; b._views[u[i]].place(c, 32.0)
	put.call(2, Vector2i(8, 6)); put.call(5, Vector2i(10, 2)); put.call(1, Vector2i(6, 7)); put.call(3, Vector2i(9, 2))
	u[7].cell = Vector2i(9, 3); b._views[u[7]].place(u[7].cell, 32.0)
	b._refresh()
	await curs(b, Vector2i(8, 6)); await act("ui_accept"); await curs(b, Vector2i(8, 4)); await act("ui_accept"); await until(func() -> bool: return b.state == b.S.MENU)
	ck("attack offered", b._menu.items[0]["label"] == "Attack"); await act("ui_accept"); await wait(0.1); ck("aiming", b.state == b.S.TARGET); await shot("b_aim")
	var f := b.board.forecast(b.picked, b.picked.cell, b._targets[b._aim]); var hp0: int = b._targets[b._aim].hp; var tgt := b._targets[b._aim]
	await act("ui_accept"); await wait(0.25); await shot("b_hit"); await until(func() -> bool: return b.state == b.S.BROWSE)
	ck("damage matches forecast", tgt.hp == hp0 - f["hit"] and u[2].hp == u[2].max_hp - f["back"]); await shot("b_after")
	# ice dragon freezes
	await curs(b, Vector2i(9, 2)); await act("ui_accept"); await act("ui_accept"); await until(func() -> bool: return b.state == b.S.MENU); await act("ui_accept")
	for i in 6:
		if b._targets[b._aim].kind == "buzzfly": break
		await act("ui_right")
	await wait(0.1); await shot("b_ice"); var ice_t := b._targets[b._aim]; await act("ui_accept"); await wait(0.9); await shot("b_frozen"); await until(func() -> bool: return b.state == b.S.BROWSE)
	ck("frozen or beaten", ice_t.frozen or not ice_t.alive(), [ice_t.name, ice_t.hp])
	# rally
	await curs(b, Vector2i(6, 7)); await act("ui_accept"); await curs(b, Vector2i(8, 5)); await act("ui_accept"); await until(func() -> bool: return b.state == b.S.MENU)
	u[2].acted = true
	ck("rally offered only next to a tired friend", b._menu.items.any(func(i: Dictionary) -> bool: return i["label"] == "Rally") == (TacticsBoard.distance(Vector2i(8, 5), u[2].cell) == 1))
	if b._menu.items[b._menu.index]["label"] != "Rally": await act("ui_down")
	await act("ui_accept"); await wait(0.1); await act("ui_accept"); await wait(0.2); await shot("b_rally"); await until(func() -> bool: return b.state == b.S.BROWSE)
	ck("friend can act again", not u[2].acted and u[1].acted); await shot("b_grey")
	await curs(b, Vector2i(0, 0)); await act("ui_accept"); await wait(0.1); await act("ui_down"); await act("ui_down"); await act("ui_accept"); await wait(0.4); await shot("b_enemy")
	for i in 5: await wait(0.5); await shot("b_enemy%d" % i)
	ck("enemy turn ends", await until(func() -> bool: return b.state == b.S.BROWSE or b.state == b.S.OVER, 25.0)); await shot("b_turn2")
func ends() -> void:
	GameState._reset(); GameState.record_clear({"level": "higuera_hills", "exit": "normal", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000})
	GameState.fresh_path = ""; GameState.hero = "vixen"; GameState.secret_hero = true; GameState.map_at = "higuera_hills"
	var b := await open_battle(); await until(func() -> bool: return b.state == b.S.BROWSE)
	ck("Tiera leads the way", b.board.units[0].name == "Tiera"); await shot("e_tiera")
	b.board.units[4].hp = 1; b.board.units[1].cell = Vector2i(7, 1); b._views[b.board.units[1]].place(Vector2i(7, 1), 32.0)
	await curs(b, Vector2i(7, 1)); for i in 3: await act("ui_accept"); await wait(0.1)
	await act("ui_accept"); ck("leader falls, battle over", await until(func() -> bool: return b.state == b.S.OVER)); await wait(1.0); await shot("e_win")
	ck("army report", await until(func() -> bool: return not b._report.is_empty())); await wait(0.2); await shot("e_army"); await act("ui_accept")
	await until(func() -> bool: return b._menu != null); await wait(0.1); await act("ui_down"); await wait(0.1); await shot("e_prize"); await act("ui_accept")
	ck("back on the map", await until(func() -> bool: return get_tree().current_scene is WorldMap)); await wait(0.8)
	ck("prize kept, walk finished, enemy gone", GameState.stash == "bush" and GameState.map_at == "copperline_mine" and (get_tree().current_scene as WorldMap)._patrols.is_empty(), [GameState.stash, GameState.map_at]); await shot("e_map")
	GameState.stash = ""; GameState.beaten = []; GameState.load_progress(); ck("saved and loaded", GameState.stash == "bush" and GameState.beaten == ["bridge_ambush"])
	await act("ui_accept"); await until(func() -> bool: return get_tree().current_scene is Level); await wait(1.0)
	var lv := get_tree().current_scene as Level
	ck("level starts with the power-up", lv.players[0].form == "bush" and GameState.stash == ""); await shot("e_level")
	GameState.record_clear({"level": "copperline_mine", "exit": "normal", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000}); ck("enemy returns after a level", GameState.beaten.is_empty())
	GameState.battle_to = "higuera_hills"
	b = await open_battle(); await until(func() -> bool: return b.state == b.S.BROWSE)
	b.board.units[1].hp = 1; b.board.units[1].cell = Vector2i(7, 1); b._views[b.board.units[1]].place(Vector2i(7, 1), 32.0)
	b._end_turn()
	ck("losing Anigi loses", await until(func() -> bool: return b.state == b.S.OVER and b._menu != null, 25.0)); await shot("e_lose")
	await act("ui_down"); await act("ui_accept"); await wait(1.0); ck("restart works", bat() != null and bat() != b and bat().board.units[1].hp == 14)
	b = bat(); await until(func() -> bool: return b.state == b.S.BROWSE)
	await act("ui_cancel"); b._menu.select("Retreat"); await act("ui_accept"); await act("ui_down"); await act("ui_accept"); ck("retreat", await until(func() -> bool: return get_tree().current_scene is WorldMap))
func pmap() -> void:
	GameState._reset(); GameState.hero = "helio"
	get_tree().change_scene_to_file(GameState.WORLD_MAP); await wait(0.6); ck("no enemy before a path opens", (get_tree().current_scene as WorldMap)._patrols.is_empty())
	GameState.record_clear({"level": "higuera_hills", "exit": "normal", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000})
	get_tree().change_scene_to_file(GameState.WORLD_MAP); await wait(0.5)
	var m := get_tree().current_scene as WorldMap
	ck("enemy appears once the path is laid", await until(func() -> bool: return m._patrols.size() == 1)); await wait(0.2); await shot("m_patrol")
	for i in 400:
		m._patrols[0].march(0.05)
		if m._patrols[0].world_pos.x < 25.0 or m._patrols[0].world_pos.x > 45.0: ck("keeps away from the stops", false); break
	ck("idle hero is safe", not m._busy)
	m._patrols[0].at = 10.0; m._patrols[0].way = -1.0
	await act("ui_right"); await wait(0.3); ck("walking", not m._walk.is_empty()); await act("ui_left"); ck("turned back", m._arrive == "higuera_hills"); await shot("m_back")
	await until(func() -> bool: return m._walk.is_empty()); ck("back at the start", GameState.map_at == "higuera_hills" and m._hero.world_pos.x == 21.0, m._hero.world_pos)
	m._patrols[0].at = 6.0; m._patrols[0].way = -1.0
	await act("ui_right"); await until(func() -> bool: return m._patrols[0].world_pos.x - m._hero.world_pos.x < 4.2); await act("p1_jump"); await shot("m_hop")
	await until(func() -> bool: return m._walk.is_empty() or m._busy); ck("hopped over", not m._busy and GameState.map_at == "copperline_mine")
	m._patrols[0].at = 6.0; await act("ui_left"); ck("touching starts a battle", await until(func() -> bool: return m._busy)); await wait(0.3); await shot("m_meet")
	ck("battle opens", await until(func() -> bool: return bat() != null)); ck("knows where he was going", GameState.battle_to == "higuera_hills")
	GameState._reset(); GameState.record_clear({"level": "higuera_hills", "exit": "secret", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000}); GameState.fresh_path = ""
	get_tree().change_scene_to_file(GameState.WORLD_MAP); await wait(0.8); m = get_tree().current_scene as WorldMap; ck("secret path is guarded too", m._patrols.size() == 1)
	await act("ui_accept"); ck("jump still enters levels", await until(func() -> bool: return get_tree().current_scene is Level))
func label(b: TacticsBattle, l: String) -> void:
	b._menu.select(l); ck("menu has " + l, b._menu.items[b._menu.index]["label"] == l); await act("ui_accept")
func help() -> void:
	GameState._reset(); GameState.hero = "helio"; GameState.settings["battles"] = "Normal"
	var b := await open_battle(); await until(func() -> bool: return b.state == b.S.BROWSE); await shot("h_browse")
	ck("normal is gentler", b.board.units[4].atk == 6 and b.board.units[4].max_hp == 15, [b.board.units[4].atk, b.board.units[4].max_hp])
	await act("ui_cancel"); await wait(0.1); ck("nothing to undo yet", b._menu.items[1]["off"]); await shot("h_menu")
	await label(b, "Hint"); ck("hint picks a unit", b.state == b.S.MOVE and b.picked != null and b.cursor == b._hint["to"]); await wait(0.1); await shot("h_hint")
	var u := b.picked; var was := u.cell; var goal: Vector2i = b._hint["to"]; var start := b.board.snapshot()
	await act("ui_accept"); await until(func() -> bool: return b.state == b.S.MENU); await wait(0.1); await shot("h_risk"); await act("ui_accept")
	if b.state == b.S.TARGET: await act("ui_accept")
	await until(func() -> bool: return b.state == b.S.BROWSE); ck("hint followed", u.cell == goal and u.acted)
	await act("ui_cancel"); await label(b, "Undo"); ck("undo puts everything back", u.cell == was and not u.acted and b.board.snapshot().hash() == start.hash() and b._views[u].world_pos.x == TacticsUnit.spot(was, 0.0).x)
	# undo across an enemy turn
	await act("ui_cancel"); await label(b, "End Turn"); await until(func() -> bool: return b.board.turn == 2 and b.state == b.S.BROWSE, 25.0)
	await act("ui_cancel"); await label(b, "Undo"); ck("undo reaches back a turn", b.board.turn == 1 and b.board.snapshot().hash() == start.hash())
	# let the hints win the whole battle
	var tired := 0
	while b.state != b.S.OVER and tired < 40:
		tired += 1; Input.action_press("ui_accept"); await wait(0.02); Input.action_release("ui_accept")
		if b.state == b.S.MOVE or b.state == b.S.MENU: b._cancel() if b.state == b.S.MOVE else b._menu.cancelled.emit()
		if not await until(func() -> bool: return b.state == b.S.BROWSE or b.state == b.S.OVER, 25.0): break
		if b.state == b.S.OVER: break
		b._field_menu(); await label2(b, "Hint"); if b.state != b.S.MOVE: continue
		var t: Variant = b._hint["target"]
		b._accept(); await until(func() -> bool: return b.state == b.S.MENU)
		if t: await label2(b, "Attack"); ck("aims at the hinted enemy", b._targets[b._aim] == t); b._accept()
		else: await label2(b, "Wait")
		await wait(0.05); await until(func() -> bool: return b.state == b.S.BROWSE or b.state == b.S.OVER, 25.0)
	ck("hints alone win the battle", b.state == b.S.OVER and b.board.winner() == 0, [b.state, tired])
func label2(b: TacticsBattle, l: String) -> void:
	b._menu.select(l); b._menu.choose(); await wait(0.03)
func redo() -> void:
	GameState._reset(); GameState.hero = "helio"; GameState.settings["battles"] = "Normal"
	var b := await open_battle(); await until(func() -> bool: return b.state == b.S.BROWSE)
	var a := b.board.units[1]; a.hp = 1; a.cell = Vector2i(7, 1); b._views[a].place(a.cell, 32.0); await curs(b, Vector2i(0, 0)); await curs(b, Vector2i(2, 5)); await act("ui_accept"); await wait(0.1); await shot("r_move"); await act("ui_accept"); await until(func() -> bool: return b.state == b.S.MENU); await label(b, "Wait"); await until(func() -> bool: return b.state == b.S.BROWSE)
	await act("ui_cancel"); await label(b, "End Turn"); ck("defeat", await until(func() -> bool: return b.state == b.S.OVER and b._menu != null, 25.0)); await wait(0.1); await shot("r_menu")
	await label(b, "Redo This Turn"); await wait(0.2); ck("turn can be redone", b.state == b.S.BROWSE and a.alive() and b._views[a].visible and b.board.side_units(0).all(func(x: TacticsBoard.Unit) -> bool: return not x.acted) and b.board.winner() < 0); await shot("r_back")
	b._end_turn(); await until(func() -> bool: return b.state == b.S.OVER and b._menu != null, 25.0); var old := b.get_instance_id(); await label(b, "Restart, Easier"); await until(func() -> bool: return bat() != null and bat().get_instance_id() != old, 5.0)
	ck("easier is remembered", bat().board.difficulty == "Easy" and GameState.settings["battles"] == "Easy")
	GameState.save_progress(); GameState.settings["battles"] = "Hard"; GameState.load_progress(); ck("difficulty saved", GameState.settings["battles"] == "Easy")
	GameState.go(GameState.WORLD_MAP); await until(func() -> bool: return get_tree().current_scene is WorldMap); await wait(0.8); var m := get_tree().current_scene as WorldMap; m._open_options(); await wait(0.2); var o := m._menu as OptionsPanel; o._menu.select("Battles"); await wait(0.1); await shot("r_options"); await act("ui_right"); ck("options change it", GameState.settings["battles"] == "Normal")
func coop() -> void:
	GameState._reset(); GameState.hero = "helio"; GameState.set_player_count(2)
	var b := await open_battle(); await until(func() -> bool: return b._banner != ""); await wait(0.1); await shot("c_turn1"); ck("player 1 first", b._banner_note == "PLAYER 1 COMMANDS", b._banner_note)
	await until(func() -> bool: return b.state == b.S.BROWSE); b._end_turn(); await until(func() -> bool: return b.board.turn == 2 and b._banner_note.begins_with("PLAYER"), 25.0); ck("then player 2", b._banner_note == "PLAYER 2 COMMANDS", b._banner_note)
	for kc: int in [KEY_UP, KEY_W, KEY_LEFT, KEY_A]: pass
	await until(func() -> bool: return b.state == b.S.BROWSE); await curs(b, Vector2i(3, 5)); await key(KEY_UP); await key(KEY_W); ck("both key sets steer", b.cursor == Vector2i(3, 3), b.cursor)
	GameState.beaten = []; GameState.battle_to = ""; GameState.win_battle("phocid"); await until(func() -> bool: return get_tree().current_scene is WorldMap); await wait(0.6)
	await act("ui_accept"); await until(func() -> bool: return get_tree().current_scene is Level); await wait(0.8)
	var lv := get_tree().current_scene as Level; ck("both get the power-up", lv.players.size() == 2 and lv.players[0].form == "phocid" and lv.players[1].form == "phocid"); GameState.set_player_count(1)
	GameState.stash = "metal"; GameState.custom = true; GameState.play_custom(LevelData.blank()); await wait(1.5); lv = get_tree().current_scene as Level; ck("not spent on custom levels", lv.players[0].form == "default" and GameState.stash == "metal")
	GameState.new_game(); ck("New Game clears it", GameState.stash == "" and GameState.beaten.is_empty())
func pointer() -> void:
	GameState._reset(); GameState.hero = "helio"
	var b := await open_battle(); await until(func() -> bool: return b.state == b.S.BROWSE)
	await click(b._on_screen(Vector2i(2, 5))); ck("mouse picks a unit", b.state == b.S.MOVE, [b.state, b.cursor])
	await click(Vector2(4, 30)); ck("click outside ignored", b.state == b.S.MOVE)
	await click(b._on_screen(Vector2i(3, 2))); ck("mouse moves it", await until(func() -> bool: return b.state == b.S.MENU and b.picked.cell == Vector2i(3, 2)))
	await click(Vector2(400, 200), 2); ck("right click takes back", b.state == b.S.MOVE or b.state == b.S.MENU, b.state)
	while b.state != b.S.BROWSE: await act("ui_cancel")
	for c: Vector2i in [Vector2i(0, 0), Vector2i(10, 0), Vector2i(0, 10), Vector2i(10, 10), Vector2i(3, 5)]:
		await mouse(Vector2(213, 120)); b._look(c); await wait(0.8); await mouse(b._on_screen(c)); ck("hover %s" % c, b.cursor == c, b.cursor)
	await curs(b, Vector2i(3, 3)); await pad(JOY_BUTTON_DPAD_UP); ck("d-pad", b.cursor == Vector2i(3, 2), b.cursor); await stick(0, 1.0); ck("stick", b.cursor == Vector2i(4, 2), b.cursor)
	await curs(b, Vector2i(0, 4)); await pad(JOY_BUTTON_A); ck("pad picks", b.state == b.S.MOVE); await pad(JOY_BUTTON_B); ck("pad cancels", b.state == b.S.BROWSE)
	Input.action_press("ui_right"); await wait(1.5); Input.action_release("ui_right"); ck("holding repeats and stops at the edge", b.cursor == Vector2i(10, 4), b.cursor)
func ax(axis: int, v: float) -> void:
	var e := InputEventJoypadMotion.new(); e.axis = axis as JoyAxis; e.axis_value = v; e.device = 0
	Input.parse_input_event(e)
func wobble(axis: int, lo: float, hi: float, secs: float) -> void:
	var until_t := Time.get_ticks_msec() + int(secs * 1000)
	while Time.get_ticks_msec() < until_t:
		ax(axis, randf_range(lo, hi)); await get_tree().process_frame
func menustick() -> void:
	GameState._reset()
	var t := await title_fresh(); await key(KEY_ENTER); await wait(0.3)
	var m: MenuList = t._menu; var moves := [0]; var last := [m.index]
	var watch := func() -> void:
		if m.index != last[0]: moves[0] += 1; last[0] = m.index
	get_tree().process_frame.connect(watch)
	await wobble(1, 0.1, 0.5, 1.0); print("light wobble 1s: moves ", moves[0]); ck("light touch does nothing", moves[0] == 0, moves)
	ax(1, 0.0); await wait(0.1); moves[0] = 0
	await wobble(1, 0.65, 1.0, 0.3); ax(1, 0.0); await wait(0.15); print("one push: moves ", moves[0]); ck("one push, one step", moves[0] == 1, moves)
	print("pads ", Input.get_connected_joypads(), " fps ", Engine.get_frames_per_second(), " t ", Time.get_ticks_msec())
	moves[0] = 0; await wobble(1, 0.35, 0.75, 0.4); ax(1, 0.0); await wait(0.15); print("half push: moves ", moves[0]); ck("wobble around the edge, one step", moves[0] == 1, moves)
	moves[0] = 0; await wobble(1, 0.8, 1.0, 2.0); ax(1, 0.0); await wait(0.15); print("held 2s: moves ", moves[0]); ck("held goes slowly", moves[0] >= 6 and moves[0] <= 9, moves)
	moves[0] = 0; ax(0, 0.7); await wobble(1, 0.7, 1.0, 0.3); ax(0, 0.0); ax(1, 0.0); await wait(0.1); ck("diagonal is one step at most", moves[0] <= 1, moves)
	get_tree().process_frame.disconnect(watch)
	print("t ", Time.get_ticks_msec(), " ", m.items.map(func(x: Dictionary) -> String: return x.get("label", "?")), m.index)
	for i in 12:
		if m.items[m.index]["label"] == "Options": break
		await key(KEY_DOWN)
	ax(1, 1.0); await pad(JOY_BUTTON_A); await wait(0.1)
	var lists: Array[Node] = []
	for x in get_tree().root.find_children("*", "MenuList", true, false):
		if (not is_instance_valid(m) or x != m) and (x as MenuList).is_visible_in_tree(): lists.append(x)
	if not lists.is_empty():
		var o: MenuList = lists[-1]; var first := 0
		while not o._ok(first): first += 1
		ck("held stick does not move a menu that just opened", o.index == first, [o.index, first])
		while not (o.items[o.index].has("max")): o._step(1)
		first = o.index
		ax(1, 0.0); await wait(0.1); var v: Variant = (o.items[first]["get"] as Callable).call(); await stick(0, -1.0); await stick(0, -1.0); ck("two pushes, two slider steps", int((o.items[first]["get"] as Callable).call()) == maxi(int(v) - 2, 0), [v]); print("slider ", v, " -> ", (o.items[first]["get"] as Callable).call(), " ", o.items[first]["label"])
	else: ck("options opened", false)
	var b := await open_battle(); await wait(0.6)
	await curs(b, Vector2i(5, 5)); var c0 := b.cursor
	await wobble(1, 0.1, 0.5, 0.6); ck("battle: light touch does nothing", b.cursor == c0, [c0, b.cursor])
	ax(1, 0.0); await wait(0.1); await wobble(1, 0.65, 1.0, 0.2); ax(1, 0.0); await wait(0.1); ck("battle: one push, one square", (b.cursor - c0).length() == 1.0, [c0, b.cursor]); print("battle ", c0, " -> ", b.cursor)
func hopat(lv: Level, cell: Vector2i, z: float, v: Vector2, n: String, up := 20.0, from := -1.0) -> void:
	var p := lv.players[0]; p.respawn_at(Tiles.cell_center(cell.x, cell.y, z));
	await wait(0.9)
	p.world_pos = Tiles.cell_center(cell.x, cell.y, z + up); p.on_ground = false; p.hp = 3; p._invuln = 9.0; p.vel.z = 40.0; p.hvel = v; p._from_z = z if from < 0.0 else from; p.can_double_jump = true
	var inp := Vector2(v.x - v.y, v.x + v.y).normalized()
	for k: Array in [["move_right", inp.x], ["move_left", -inp.x], ["move_down", inp.y], ["move_up", -inp.y]]:
		if k[1] > 0.1: Input.action_press("p1_" + k[0], k[1])
	for i in 5: await get_tree().physics_frame
	await shot("mk_" + n)
	for k: String in ["move_right", "move_left", "move_down", "move_up"]: Input.action_release("p1_" + k)
func marker() -> void:
	GameState._reset(); GameState.play_campaign("higuera_hills"); await wait(1.6)
	var lv: Level = get_tree().current_scene; lv.players[0]._invuln = 0.0
	var g := func(x: int, y: int) -> float: return lv.terrain.height_at(x * 2 + 1, y * 2 + 1)
	await hopat(lv, Vector2i(25, 16), g.call(25, 16), Vector2.ZERO, "ground")
	await wait(1.0)
	await hopat(lv, Vector2i(24, 16), g.call(24, 16), Vector2(13, 0), "run")
	await hopat(lv, Vector2i(33, 18), 16.0, Vector2(13, 0), "gap")
	await hopat(lv, Vector2i(33, 22), 16.0, Vector2.ZERO, "pit")
	lv.players[0].respawn_at(Tiles.cell_center(22, 20, 16)); await wait(1.0); await hopat(lv, Vector2i(17, 15), 12.0, Vector2.ZERO, "water")
	lv.toggle_co_op(); await wait(0.5); await hopat(lv, Vector2i(26, 22), 16.0, Vector2(9, 0), "coop"); lv.toggle_co_op()
	await hopat(lv, Vector2i(49, 18), 16.0, Vector2.ZERO, "wall")
	lv._load_room(lv.data.room("rise")); await wait(0.5)
	var pl: Entity = lv.entities.filter(func(e: Entity) -> bool: return e is MovingPlatform)[0]
	var p := lv.players[0]; p.respawn_at(Tiles.cell_center(17, 25, 48)); await wait(2.6)
	for i in 3:
		p.world_pos = pl.world_pos + Vector3(-1.2, -1.2, 24); p.on_ground = false; p.vel.z = 30.0; p.hvel = Vector2.ZERO; p._from_z = 48.0
		for k in 5: await get_tree().physics_frame
		if i == 1: await shot("mk_platform")
	lv._load_room(lv.data.room("rise")); await wait(0.3)
	p = lv.players[0]; p.respawn_at(Tiles.cell_center(18, 25, 48)); await wait(0.5)
	Input.action_press("p1_move_right"); Input.action_press("p1_move_down", 0.5); await act("p1_jump"); await wait(0.08); await shot("mk_real"); Input.action_release("p1_move_right"); Input.action_release("p1_move_down")
	lv.finish("x", Vector3.ZERO) if false else null
	GameState.play_campaign("copperline_mine"); await wait(1.6); lv = get_tree().current_scene; lv._load_room(lv.data.room("deep")); await wait(0.5)
	await hopat(lv, Vector2i(39, 33), 16.0, Vector2(13, 0), "spikes")
func army() -> void:
	GameState._reset(); GameState.hero = "helio"; GameState.settings["battles"] = "Normal"; GameState.army = {"hero": 150, "anigi": 90, "fire_dragon": 210, "ice_dragon": 30}
	var b := await open_battle(true, "tunnel_brawl"); await until(func() -> bool: return b.state == b.S.BROWSE); await wait(0.2); await shot("a_mine")
	var u := b.board.units; ck("levels applied", u[0].level == 2 and u[0].max_hp == 18 and u[0].atk == 8 and u[2].level == 3 and u[2].def == 2, [u[0].level, u[0].max_hp, u[2].level]); ck("newcomer joins at the average", u[4].level == 2, u[4].level)
	await curs(b, Vector2i(5, 1)); await wait(0.1); await shot("a_spike"); b._help = true; await wait(0.1); await shot("a_help"); b._help = false
	var sp: TacticsBoard.Unit = u.filter(func(q: TacticsBoard.Unit) -> bool: return q.kind == "spikeback")[0]; sp.cell = Vector2i(5, 1); var f := b.board.forecast(u[4], Vector2i(5, 2), sp); ck("spikes hit back in full", sp.kind == "spikeback" and f["back"] == b.board.damage(sp, u[4], Vector2i(5, 2)), f)
	ck("no strike back from afar", b.board.forecast(u[2], Vector2i(5, 3), sp)["back"] == 0)
	for q: TacticsBoard.Unit in u:
		if q.side == 1 and q != sp: q.hp = 0; b._views[q].visible = false
	ck("no win while one is left", b.board.winner() < 0); sp.hp = 1; u[2].cell = Vector2i(5, 3); b._views[u[2]].place(u[2].cell, 32.0); u[3].hp = 0; b._views[u[3]].visible = false
	await curs(b, Vector2i(5, 3)); for i in 3: await act("ui_accept"); await wait(0.1)
	await act("ui_accept"); ck("beating everyone wins", await until(func() -> bool: return not b._report.is_empty(), 15.0)); await wait(0.2); await shot("a_report")
	ck("experience: hit, defeat and standing", b._earned["fire_dragon"] == 210 + 12 + 25 + 30 and b._earned["ice_dragon"] == 30 and b._earned["anigi"] == 120, b._earned); ck("nothing counted before the prize", GameState.army["fire_dragon"] == 210)
	GameState.battle_to = ""; await act("ui_accept"); await until(func() -> bool: return b._menu != null); await act("ui_accept"); await until(func() -> bool: return get_tree().current_scene is WorldMap); ck("army kept", GameState.army["fire_dragon"] == 277 and GameState.army["stone_dragon"] == 120 + 30, GameState.army)
	GameState.army = {}; GameState.load_progress(); ck("army saved and loaded", GameState.army.get("fire_dragon", 0) == 277 and GameState.army["fire_dragon"] is int, GameState.army)
	b = await open_battle(true, "frozen_stand"); await until(func() -> bool: return b.state == b.S.BROWSE); await wait(0.2); await shot("a_ice")
	b.board.turn = 5; b.board.units[1].hp = 400; b._end_turn(); ck("holding out wins", await until(func() -> bool: return b.state == b.S.OVER, 30.0) and b.board.winner() == 0, b.board.winner()); await wait(0.6); await shot("a_held"); await until(func() -> bool: return not b._report.is_empty()); await wait(0.2); await shot("a_report2")
	var was := GameState.army.duplicate(); GameState.leave_battle(); ck("leaving keeps the army as it was", GameState.army == was)
	await until(func() -> bool: return get_tree().current_scene is WorldMap)
	for l: String in ["higuera_hills", "copperline_mine", "frostbell_peaks"]:
		for x: String in ["normal", "secret"]:
			if l != "frostbell_peaks" or x == "normal": GameState.record_clear({"level": l, "exit": x, "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000})
	GameState.fresh_path = ""; GameState.map_at = "frostbell_peaks"; get_tree().change_scene_to_file(GameState.WORLD_MAP); await wait(1.0); var m := get_tree().current_scene as WorldMap; ck("three enemies on the map", m._patrols.size() == 3, m._patrols.size()); await shot("a_map")
	var ok := true
	for i in 900:
		for p in m._patrols:
			p.march(0.05)
			for lv: Dictionary in GameState.campaign: ok = ok and Vector2(p.world_pos.x - lv["node"][0] * 2 - 1, p.world_pos.y - lv["node"][1] * 2 - 1).length() > 3.0
	ck("all keep away from the stops", ok)
	GameState.new_game(); ck("New Game clears the army", GameState.army.is_empty())
func lab(objs: Array, paint := Callable(), theme := "grass") -> Level:
	var l := LevelData.blank("T"); l.theme = theme; var r := l.rooms[0]; r.objects.clear()
	for y in 24:
		for x in 24: r.put(x, y, 1, Tiles.GROUND)
	r.objects.append({"t": "start", "x": 10, "y": 10})
	for o: Dictionary in objs:
		var d := ObjectDB.defaults(o["t"]); d.merge(o, true); r.objects.append(d)
	if paint.is_valid(): paint.call(l, r)
	GameState.player_count = 1; GameState._pending = LevelData.from_dict(JSON.parse_string(JSON.stringify(l.to_dict()))); GameState.custom = true
	get_tree().change_scene_to_file(GameState.LEVEL); await wait(0.6); return get_tree().current_scene as Level
func behind() -> void:
	var wall := func(_l: LevelData, r: RoomData) -> void:
		for y in range(12, 14):
			for x in range(6, 18): r.put(x, y, 5, Tiles.GROUND)
		for y in range(6, 12): r.put(14, y, 5, Tiles.GROUND)
		r.put(9, 11, 1, Tiles.SPIKES); r.put(8, 11, 1, Tiles.VOID)
	for th: String in ["grass", "mine", "ice", "keep"]:
		var lv := await lab([{"t": "coin", "x": 10, "y": 11}, {"t": "coin", "x": 11, "y": 11}, {"t": "door", "x": 7, "y": 11, "face": 2}, {"t": "knight", "x": 12, "y": 10}, {"t": "spring", "x": 12, "y": 11}, {"t": "form", "x": 13, "y": 11}, {"t": "spiketrap", "x": 6, "y": 11}, {"t": "tree", "x": 12, "y": 16}, {"t": "pillar", "x": 9, "y": 15}, {"t": "gate", "x": 13, "y": 9, "face": 1}], wall, th)
		lv.players[0].hp = 3; await shot("behind_%s_a" % th)
		lv.players[0].respawn_at(Tiles.cell_center(10, 11, 16)); await wait(0.5); await shot("behind_%s_b" % th)
	var lv2 := await lab([{"t": "nibbler", "x": 13, "y": 14}, {"t": "tree", "x": 12, "y": 16}, {"t": "pillar", "x": 9, "y": 15}]); lv2.players[0].respawn_at(Tiles.cell_center(8, 14, 16)); await wait(0.6); await shot("behind_tree")
func newplay() -> void:
	var canal := func(_l: LevelData, r: RoomData) -> void:
		for y in 24:
			for x in range(13, 15): r.put(x, y, 1, Tiles.WATER)
	var lv := await lab([{"t": "nibbler", "x": 11, "y": 11}, {"t": "knight", "x": 9, "y": 13}, {"t": "buzzfly", "x": 12, "y": 9}, {"t": "spitter", "x": 13, "y": 12}, {"t": "hopper", "x": 8, "y": 8}, {"t": "spikeback", "x": 11, "y": 14}], canal)
	for e in lv.active_entities():
		if e is Enemy: (e as Enemy).hit(1, (e as Enemy).face, "ice")
	await wait(0.7); await shot("ice"); var p := lv.players[0]
	for e in lv.active_entities():
		if e is Nibbler: p.respawn_at(e.world_pos + Vector3(0, 0, 30)); p.on_ground = false
	await wait(0.4); await shot("ice_stand")
	lv.toggle_co_op(); var q := lv.players[1]; p.respawn_at(Tiles.cell_center(8, 12, 16)); q.respawn_at(Tiles.cell_center(10, 12, 16)); await wait(0.1); await shot("band1")
	q.respawn_at(Tiles.cell_center(12, 12, 16)); await wait(0.03); await shot("band2")
	for a: String in ["p1_move_left", "p1_move_up", "p2_move_right", "p2_move_down"]: Input.action_press(a)
	p.respawn_at(Tiles.cell_center(5, 5, 16)); q.respawn_at(Tiles.cell_center(9, 5, 16)); await wait(0.9); await shot("band3")
	Input.action_release("p1_move_left"); Input.action_release("p1_move_up"); await wait(0.12); await shot("sling")
	for a: String in ["p2_move_right", "p2_move_down"]: Input.action_release(a)
func tour(name: String, spots: Array) -> void:
	GameState._reset(); GameState.player_count = 1
	GameState.play_campaign(name); await until(func() -> bool: return get_tree().current_scene is Level and (get_tree().current_scene as Level).room != null and not TransitionManager.busy()); await wait(0.4); var lv := get_tree().current_scene as Level; var i := 0
	for s: Array in spots:
		if lv.room.id != s[0]: lv._load_room(lv.data.room(s[0]))
		lv.hud._hud.banner_t = 9.0; lv.players[0].respawn_at(Tiles.cell_center(s[1], s[2], lv.terrain.height_at(s[1] * 2 + 1, s[2] * 2 + 1))); lv.players[0]._invuln = 0.0; lv.players[0].hp = 3
		lv._place_players(lv.players[0].world_pos); await wait(0.35); await shot("tour_%s_%d" % [name.left(4), i]); i += 1
func hidden_spots(name: String) -> Array:       # cells a hero can stand on that are out of sight, spread out
	var l := LevelData.load_file("res://data/levels/%s.json" % name); var out: Array = []; var t := Terrain.new(); add_child(t)
	for r in l.rooms:
		t.show_room(r, "grass"); var cells: Array = []
		for y in r.h:
			for x in r.w:
				if Tiles.is_safe(r.tile(x, y)) and t.hides(Tiles.cell_center(x, y, r.height(x, y) * 16.0 + 10)): cells.append([r.id, x, y])
		print("hidden cells ", name, " ", r.id, " ", cells.size()); seed(4); cells.shuffle(); out.append_array(cells.slice(0, 2))
	t.queue_free(); return out
func tour1() -> void: await tour("higuera_hills", hidden_spots("higuera_hills"))
func tour2() -> void: await tour("copperline_mine", hidden_spots("copperline_mine"))
func tour3() -> void: await tour("frostbell_peaks", hidden_spots("frostbell_peaks"))
func tour4() -> void: await tour("tempura_keep", hidden_spots("tempura_keep"))
func folks() -> void:
	var b := await open_battle(true, "tunnel_brawl"); await until(func() -> bool: return b.state == b.S.BROWSE); await curs(b, Vector2i(5, 1)); await wait(0.2); await shot("folk1"); await curs(b, Vector2i(6, 3)); await wait(0.1); await shot("folk2")
	b = await open_battle(true, "frozen_stand"); await until(func() -> bool: return b.state == b.S.BROWSE); await curs(b, Vector2i(11, 0)); await wait(3.2); await shot("folk3"); await curs(b, Vector2i(10, 3)); await wait(0.1); await shot("folk4")
func swap() -> void:
	var b := await open_battle(true); await until(func() -> bool: return b.state == b.S.BROWSE); b.cursor = Vector2i(4, 4); b._refresh()
	var party := b.board.side_units(0)
	await key(KEY_E); ck("E picks the first unit", b.state == b.S.MOVE and b.picked == party[0], [b.state, b.picked])
	await key(KEY_E); ck("E goes on", b.picked == party[1]); await key(KEY_Q); ck("Q goes back", b.picked == party[0]); await key(KEY_Q); ck("wraps around", b.picked == party[3]); ck("cursor follows", b.cursor == party[3].cell)
	await pad(JOY_BUTTON_RIGHT_SHOULDER); ck("RB", b.picked == party[0]); await pad(JOY_BUTTON_LEFT_SHOULDER); ck("LB", b.picked == party[3]); await key(KEY_TAB); ck("Tab", b.picked == party[0]); await shot("swap1")
	var from := party[0].cell; var spots := b._moves.keys().filter(func(c: Vector2i) -> bool: return c != from); await curs(b, spots[0]); await act("ui_accept"); ck("moved, menu open", await until(func() -> bool: return b.state == b.S.MENU))
	ck("really moved", party[0].cell == spots[0]); await key(KEY_E); ck("swap from the menu steps back", b.state == b.S.MOVE and b.picked == party[1] and party[0].cell == from and b._menu == null, [b.state, party[0].cell, from])
	await key(KEY_Q); party[1].acted = true; party[2].acted = true; await key(KEY_E); ck("leaves out who has acted", b.picked == party[3]); party[0].acted = true; await key(KEY_E); ck("nobody else left", b.picked == party[3])
	await act("ui_cancel"); ck("back to browsing", b.state == b.S.BROWSE); await key(KEY_ESCAPE); ck("field menu", b.state == b.S.MENU and b.picked == null); await key(KEY_E); ck("no swap in the field menu", b.state == b.S.MENU and b.picked == null)
func listen(name: String) -> int:           ## reads a story to its end and counts its lines
	var i := 0; var said := {}; var id := GameState.story
	while get_tree().current_scene is StoryScene and GameState.story == id and i < 900:
		var s := get_tree().current_scene as StoryScene
		if s._speaker != "":
			if s._shown < s._line.length(): await act("ui_accept")
			await wait(0.03); said[s._line] = true; await shot("%s_%02d" % [name, said.size()]); await act("ui_accept")
		await wait(0.1); i += 1
	return said.size()
func story() -> void:
	GameState._reset(); GameState.new_game(); await until(func() -> bool: return get_tree().current_scene is StoryScene); ck("new game opens the prologue", GameState.story == "prologue")
	ck("four lines", await listen("st_a") == 4); await until(func() -> bool: return sky() != null); ck("then the flight", sky() != null); await wait(1.0)
	await key(KEY_ESCAPE); await wait(0.2); await shot("st_pause"); sky().hud._panel._menu.select("Skip Flight"); await act("ui_accept"); await until(func() -> bool: return GameState.story == "omoa_solo"); await wait(1.0); ck("it can be skipped", get_tree().current_scene is StoryScene)
	await key(KEY_ESCAPE); await until(func() -> bool: return GameState.story == "opening"); await wait(1.0); ck("no record for that", GameState.records.is_empty())
	ck("four more", await listen("st_b") == 4); await wait(0.8); ck("on to the map", get_tree().current_scene is WorldMap and GameState.story_seen == ["prologue", "omoa_solo", "opening"], GameState.story_seen); ck("no Lien yet", (get_tree().current_scene as WorldMap)._lien == null)
	ck("can be continued", GameState.has_progress() and not GameState.in_prologue()); await wait(0.6); await shot("st_map")
	Input.action_press("ui_left"); Input.action_press("ui_down"); await wait(0.25); Input.action_release("ui_left"); Input.action_release("ui_down"); await wait(2.6); ck("walks to the fort", GameState.map_at == "omoa_skies", GameState.map_at); await shot("st_fort")
	await act("ui_accept"); await until(func() -> bool: return sky() != null); ck("flies from the map", sky() != null); await wait(1.0); await key(KEY_ESCAPE); await wait(0.2); ck("nothing to skip now", sky().hud._panel._menu.items.all(func(o: Dictionary) -> bool: return o.get("label") != "Skip Flight"))
	sky().hud._panel._menu.select("Leave"); await act("ui_accept"); await until(func() -> bool: return get_tree().current_scene is WorldMap); ck("back on the map", GameState.map_at == "omoa_skies")
func story2() -> void:
	GameState._reset(); GameState.story_seen = ["opening"]; GameState.record_clear({"level": "higuera_hills", "exit": "normal", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000})
	GameState._return_to = GameState.WORLD_MAP; GameState.leave_level(); await until(func() -> bool: return get_tree().current_scene is StoryScene); ck("rescue after the first clear", get_tree().current_scene is StoryScene and GameState.story == "rescue"); var lines := 0; var i := 0
	while get_tree().current_scene is StoryScene and i < 600:
		var s := get_tree().current_scene as StoryScene
		if s._speaker != "":
			if s._shown < s._line.length(): await act("ui_accept")
			await wait(0.03); await shot("sr_%02d" % lines); lines += 1; await act("ui_accept")
		await wait(0.1); i += 1
	ck("eleven lines", lines == 11, lines); await wait(0.6); ck("Lien on the map", get_tree().current_scene is WorldMap and (get_tree().current_scene as WorldMap)._lien != null); await wait(1.5); await shot("sr_map")
	GameState.play_campaign("higuera_hills"); await wait(1.5); var lv := get_tree().current_scene as Level; ck("Lien in the level", lv.lien != null); lv.hud._hud.banner_t = 9.0; await shot("sr_level")
	lv._load_room(lv.data.room("hollow")); lv._place_players(Tiles.cell_center(7, 10, 60)); await wait(0.8); ck("she survives doors", is_instance_valid(lv.lien) and lv.lien.visible); await shot("sr_orb")
	GameState.leave_level(); await wait(0.9); ck("only once", get_tree().current_scene is WorldMap)
	GameState.play_story("rescue"); await wait(1.0); await key(KEY_ESCAPE); await wait(0.9); ck("skipping works", get_tree().current_scene is WorldMap)
	GameState.save_progress(); GameState._reset(); ck("new game forgets her", not GameState.has_lien()); GameState.load_progress(); ck("she is saved", GameState.has_lien())
func storyquit() -> void:
	for i in 12:
		GameState._reset(); GameState.play_story("opening" if i % 2 == 0 else "rescue"); await wait(0.6 + 0.6 * i)
		if i % 3 == 0: Input.action_press("ui_accept"); await wait(0.05); Input.action_release("ui_accept")
		get_tree().change_scene_to_file("res://scenes/title.tscn"); await wait(0.3)
	ck("leaving a story at any moment", true)
func finale() -> void:
	GameState._reset(); GameState.story_seen = ["opening", "rescue"]
	GameState.record_clear({"level": "tempura_keep", "exit": "normal", "time": 61.2, "relics": [true, false, true], "coins": 40, "coins_total": 89, "score": 4000})
	GameState._return_to = GameState.WORLD_MAP; GameState.leave_level(); await until(func() -> bool: return get_tree().current_scene is StoryScene); ck("finale plays", get_tree().current_scene is StoryScene and GameState.story == "finale"); var said := {}; var i := 0
	while get_tree().current_scene is StoryScene and i < 900:
		var s := get_tree().current_scene as StoryScene
		if s._speaker != "":
			if s._shown < s._line.length(): await act("ui_accept")
			await wait(0.03); said[s._line] = true; await shot("sf_%02d" % said.size()); await act("ui_accept")
		await wait(0.1); i += 1
	ck("every line", said.size() == 17, said.size()); await wait(1.5); ck("then the credits", get_tree().current_scene is DemoComplete); await shot("sf_end")

func modesui() -> void:
	GameState._reset(); GameState.settings["levels"] = "Normal"; GameState.save_progress(); get_tree().change_scene_to_file("res://scenes/title.tscn"); await until(func() -> bool: return get_tree().current_scene is TitleScreen); await wait(0.8)
	var t := get_tree().current_scene as TitleScreen; t._pick_difficulty(); await wait(0.4); ck("starts on Normal", t._choosing.items[t._choosing.index]["label"] == "Normal"); await shot("md_pick")
	await act("ui_up"); await shot("md_easy"); await act("ui_accept"); await until(func() -> bool: return get_tree().current_scene is StoryScene)
	ck("easy for both", GameState.settings["levels"] == "Easy" and GameState.settings["battles"] == "Easy")
	GameState.play_campaign("higuera_hills"); await until(func() -> bool: return get_tree().current_scene is Level); await wait(1.0); var lv := get_tree().current_scene as Level; lv.hud._hud.banner_t = 9.0; ck("five hearts", lv.players[0].hp == 5); await shot("md_hud")
	GameState.settings["levels"] = "Normal"; lv.hud.open_game_over(); await wait(1.0); await shot("md_over"); get_tree().paused = false
	var t2 := await title_fresh(); await key(KEY_ENTER); await wait(0.3); t2._options(); await wait(0.3)
	for i in 14: await act("ui_down")
	await shot("md_options"); GameState.settings["battles"] = "Normal"
func newspots() -> void:
	await tour("higuera_hills", [["meadow", 9, 21], ["meadow", 9, 33], ["meadow", 41, 20]]); await tour("copperline_mine", [["deep", 30, 30], ["yard", 7, 22]]); await tour("frostbell_peaks", [["icehouse", 9, 8], ["icehouse", 16, 9], ["slopes", 13, 31], ["grotto", 7, 25]]); await tour("tempura_keep", [["gate", 27, 29], ["gate", 42, 27]])
func sky() -> Flight: return get_tree().current_scene as Flight
func flight() -> void:
	GameState._reset(); var t := await title_fresh(); await key(KEY_ENTER); await wait(0.3); ck("no test entries", t._menu.items.all(func(o: Dictionary) -> bool: return "Test" not in str(o.get("label")))); await shot("fl_menu"); GameState.play_flight("omoa_skies"); await until(func() -> bool: return sky() != null); await wait(0.6); await wait(1.5); await shot("fl_start")
	await key(KEY_ESCAPE); await wait(0.2); await shot("fl_pause"); ck("pause", get_tree().paused); var d := sky().dist; await wait(0.4); ck("nothing moves", sky().dist == d); await act("ui_down"); await act("ui_accept"); await wait(0.2); await shot("fl_options"); await act("ui_cancel"); await wait(0.2); await key(KEY_ESCAPE); await wait(0.2); ck("goes on", not get_tree().paused and sky().dist > d)
	await key(KEY_F2); await wait(0.5); await shot("fl_duo"); ck("F2 joins", sky().heroes.size() == 2); await key(KEY_F2); await wait(0.2); ck("F2 leaves", sky().heroes.size() == 1)
	sky().heroes[0].hp = 1; sky().heroes[0].safe = 0.0; sky().heroes[0].hurt(); await wait(2.4); await shot("fl_failed"); await act("ui_accept"); await wait(0.4); ck("try again", not get_tree().paused and sky().heroes[0].hp > 1)
	sky().heroes[0].safe = 999.0; sky().dist = 469.0; sky()._next = 9999; await wait(0.7); await shot("fl_cloud1"); await wait(0.35); await shot("fl_cloud2"); await wait(1.5); await shot("fl_fort"); ck("second section", sky().section == 1)
	sky().begin(1, true); await wait(3.5); sky().boss.hit(99, sky().heroes[0]); await wait(0.7); await shot("fl_flee"); await until(func() -> bool: return sky().finished, 8.0); await wait(3.0); await shot("fl_results"); sky().hud._panel._menu.select("Continue"); await act("ui_accept"); await until(func() -> bool: return get_tree().current_scene is StoryScene); ck("ending", GameState.story == "omoa_solo")
	await key(KEY_ESCAPE); await until(func() -> bool: return GameState.story == "opening"); await wait(0.8); await key(KEY_ESCAPE); await until(func() -> bool: return get_tree().current_scene is WorldMap); ck("then the map", get_tree().current_scene is WorldMap)
	GameState.map_at = "omoa_skies"; get_tree().change_scene_to_file(GameState.WORLD_MAP); await wait(1.6); await shot("fl_map"); GameState.after_flight("omoa_solo"); await wait(1.2); ck("the scene comes once", get_tree().current_scene is WorldMap); GameState.after_flight("omoa_duo"); await until(func() -> bool: return get_tree().current_scene is StoryScene); ck("another one for two", GameState.story == "omoa_duo")
func omoa(which: String) -> void:
	GameState._reset(); GameState.story_seen = ["opening"]; GameState.play_story(which); await until(func() -> bool: return get_tree().current_scene is StoryScene); var lines := await listen(which)
	ck("all lines", lines == (9 if which == "omoa_solo" else 11), lines); await wait(0.8); ck("map", get_tree().current_scene is WorldMap)
func omoa1() -> void: await omoa("omoa_solo")
func omoa2() -> void: await omoa("omoa_duo")
func music_db() -> float: return AudioManager._music._db
func restart() -> void:              # the music is quieter in the pause menu and has to come back, however that ends
	GameState._reset(); var t := await title_fresh(); await click(Vector2(213, 60)); ck("a click starts", t._started)
	for way: String in ["Restart Level", "Leave Level", "Resume"]:
		GameState.play_campaign("higuera_hills"); await until(func() -> bool: return get_tree().current_scene is Level and not TransitionManager.busy()); await wait(1.2)
		var lv: Level = get_tree().current_scene; var old := lv.get_instance_id(); ck("full volume before", music_db() == 0.0 and AudioManager._music.playing, music_db())
		await act("pause"); await wait(0.2); ck("quieter in the pause menu", music_db() < -5.0, music_db())
		var p: PauseMenu = lv.hud._overlay; p._menu.select(way); await act("ui_accept")
		if way != "Resume": await wait(0.2); p._ask_menu.select("Yes"); await act("ui_accept"); await until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.get_instance_id() != old); await wait(1.0)
		ck("full volume after " + way, music_db() == 0.0 and AudioManager._music.playing and not get_tree().paused, music_db())
	GameState.play_flight("omoa_skies"); await until(func() -> bool: return sky() != null); await wait(1.5); await act("pause"); await wait(0.2); ck("quieter in the sky", music_db() < -5.0)
	sky().hud._panel._menu.select("Leave"); await act("ui_accept"); await wait(1.5); ck("full volume after the sky", music_db() == 0.0, music_db())
func prompts() -> void:              # keyboard and gamepad are named everywhere, and a gamepad alone gets through the menus
	var ti := await title_fresh(); await wait(0.6); await shot("pr_title")
	await pad(JOY_BUTTON_A); await wait(0.3); ti._menu.select("How to Play"); await shot("pr_menu"); await pad(JOY_BUTTON_A); await wait(0.2)
	ck("help opens", ti._panel is HowToPlay)
	for i in 3: await shot("pr_help%d" % i); await pad(JOY_BUTTON_DPAD_RIGHT)
	ck("pages go round", (ti._panel as HowToPlay).page == HowToPlay.Page.LEVELS)
	await pad(JOY_BUTTON_B); await wait(0.2); ck("back in the menu", ti._panel == null and ti._menu != null and ti._menu.items[ti._menu.index]["label"] == "How to Play")
	ti._options(); await wait(0.1); (ti._panel as OptionsPanel)._controls(); await wait(0.1); await shot("pr_options")
	GameState._reset(); GameState.player_count = 1; GameState.story_seen = ["opening", "rescue"]
	GameState.go(GameState.WORLD_MAP); await until(func() -> bool: return get_tree().current_scene is WorldMap); await wait(1.0); await shot("pr_map")
	GameState.play_campaign("higuera_hills"); await until(func() -> bool: return get_tree().current_scene is Level and (get_tree().current_scene as Level).room != null and not TransitionManager.busy())
	var lv := get_tree().current_scene as Level; lv.hud._hud.banner_t = 9.0; lv.players[0]._invuln = 9999.0; var n := 0
	for o in lv.entities.duplicate():
		if is_instance_valid(o) and o is SignPost and n < 4:
			lv.players[0].respawn_at(o.world_pos + Vector3(2.4, 0, 2)); lv._place_players(lv.players[0].world_pos); await wait(3.4)
			ck("sign has no raw token", not lv.hud._hud.speech.contains("{"), lv.hud._hud.speech); await shot("pr_sign%d" % n); n += 1
	lv.hud.hint(FormOrb.FORM_HINTS["phocid"]); await wait(0.1); await shot("pr_hint")
	await pad(JOY_BUTTON_START); await wait(0.3); await shot("pr_pause"); var p: PauseMenu = lv.hud._overlay
	p._menu.select("How to Play"); await pad(JOY_BUTTON_A); await wait(0.2); await pad(JOY_BUTTON_X); await wait(0.2); ck("X goes back", p._menu.visible and lv.hud._overlay == p)
	p._menu.select("Player 2 Joins"); await pad(JOY_BUTTON_A); await wait(0.3); ck("player 2 joins without a keyboard", lv.players.size() == 2 and lv.hud._overlay == null)
	await pad(JOY_BUTTON_START); await wait(0.3); await shot("pr_pause2"); (lv.hud._overlay as PauseMenu)._menu.select("Player 2 Leaves"); await pad(JOY_BUTTON_A); await wait(0.3); ck("player 2 leaves", lv.players.size() == 1)
	lv.hud.open_map(); await wait(0.3); await shot("pr_room"); lv.hud.close()
	for who: String in ["DualSense Wireless Controller", "Nintendo Switch Pro Controller"]:
		InputManager.show_pad(who); var h := HowToPlay.make(HowToPlay.Page.LEVELS); lv.hud.add_child(h); await wait(0.1); await shot("pr_%s" % InputManager.pad_kind); h.queue_free()
	InputManager.show_pad(""); var hb := HowToPlay.make(HowToPlay.Page.BATTLES); lv.hud.add_child(hb); await wait(0.1); await shot("pr_battles"); hb.queue_free()
	var b := await open_battle(); await wait(0.4); await shot("pr_battle_help"); await pad(JOY_BUTTON_A); await wait(0.5); await shot("pr_battle"); await pad(JOY_BUTTON_X); await wait(0.3); ck("X opens the battle menu", b._menu != null); await shot("pr_battle_menu")
	GameState.play_flight("omoa_skies"); await until(func() -> bool: return get_tree().current_scene is Flight and not TransitionManager.busy()); await wait(2.0); sky().hud._banner_t = 9.0; sky().hud._lines = []; sky().hud.note(InputManager.expand("Hold {attack} to shoot")); await wait(0.15); await shot("pr_sky")
	await pad(JOY_BUTTON_START); await wait(0.3); await shot("pr_skypause"); sky().hud._panel._help(); await wait(0.2); await shot("pr_skyhelp"); sky().hud.close()
	GameState.play_story("opening"); await until(func() -> bool: return get_tree().current_scene is StoryScene and not TransitionManager.busy()); await wait(2.5); await shot("pr_story")
