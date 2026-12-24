class_name StoryScene
extends Node2D

## Plays a story scene from data/story.json: a small room, actors that walk and talk, and dialogue
## boxes. Jump goes on, Escape or Start skips the lot. GameState.play_story() starts one.
##
## A scene is a list of shots. Each has a room ("map": space = open sky, . grass, = path, w water,
## d dry river bed, digits = ground that many blocks high), "actors", and "steps" that run one after the other:
##   say + text | move + to, z, time | face + to | show + look, at, z | hide | cheer | punch + to
##   burst | sfx | shake | flash | music | flood (the river bed fills up) | wait.     "with": true lets the next step start at once.

const FILE := "res://data/story.json"
const NAMES := {"anigi": "Anigi", "lien": "Lien", "gaunt": "Gaunt", "grapple": "Grapple", "ribbit": "King Ribbit", "tempura": "Lord Tempura", "happyday": "Happyday"}
const TEXT_SPEED := 45.0           ## letters per second

class Actor extends Entity:
	var look := ""
	var pose: HeroPose = null
	var frog: KingRibbit = null        ## borrowed for its pose, never added to the scene
	var face := Vector2(1, 1)
	var anim := "idle"
	var dragon: LienDragon = null
	var t := 0.0

	func dress(what: String) -> void:
		look = what
		pose = null
		anim = "idle"
		if what == "hero" or what == "anigi":
			pose = HeroPose.new()
			pose.who = GameState.hero if what == "hero" else what
		if what == "dragon":
			dragon = LienDragon.new()
		if what.begins_with("ribbit") and frog == null:
			frog = ObjectDB.create("boss") as KingRibbit
			frog.setup({})
		if frog:
			frog.s = {"ribbit_dizzy": KingRibbit.S.STUN, "ribbit_leap": KingRibbit.S.LEAP}.get(what, KingRibbit.S.THINK)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and is_instance_valid(frog):
			frog.free()

	func _process(delta: float) -> void:
		t += delta
		if pose:
			pose.time = t
			pose.stride += delta * 20.0
			pose.punch[1] = move_toward(pose.punch[1], 0.0, delta * 4.0)
		if dragon:
			dragon.follow(Vector2(world_pos.x, world_pos.y), -face.normalized() * 11.0, delta)
		sync()

	func _draw() -> void:
		var bob := roundf(sin(t * 2.6) * 2.5)
		match look:
			"lien":
				spr("lien_%d" % (int(t * 8.0) % 4), Vector2(0, bob - 8))
			"cage", "cage_open":
				spr(look)
			"cage_full":
				spr("lien_%d" % (int(t * 8.0) % 4), Vector2(0, -13 + roundf(sin(t * 9.0))))
				spr("cage")
			"happyday", "happyday_loot":
				var side := "e" if face.x > 0.0 else "s"
				var crew := "_1" if face.x > 0.0 else "_7"
				var at := Vector2(0, bob)
				spr("happyday_" + side, at)
				for i in 2:
					var blink := fmod(t + i * 1.3, 3.0) > 2.85
					Sprites.draw(self, ("gaunt" if i == 0 else "grapple") + ("_blink" if blink else "_head") + crew, at + Vector2(-7 if i == 0 else 8, -24 if i == 0 else -21), ctx())
				if look == "happyday_loot":
					spr("lien_%d" % (int(t * 8.0) % 4), at + Vector2(0, 21))
					spr("cage", at + Vector2(0, 34))
			"dragon":
				draw_set_transform(Vector2(0, bob - 8))
				dragon.draw(self, world_pos, Puppet.facing(face))
				draw_set_transform(Vector2.ZERO)
			"blimp", "blimp_empty":                 # Happyday from any side, with her crew or with the two of them in hiding
				var d := Puppet.facing(face)
				spr("happyday_%d" % d, Vector2(0, bob))
				if look == "blimp":
					for i in 2:
						var s := Puppet.to_screen(Vector3(-6 if i == 0 else 6, 3, 23), d)
						Sprites.draw(self, "%s_%s_%d" % ["gaunt" if i == 0 else "grapple", "blink" if fmod(t + i * 1.3, 3.0) > 2.85 else "head", d], Vector2(s.x, s.y + bob).round(), ctx())
			"portal":
				var k := minf(t * 2.0, 1.0)
				Sprites.draw(self, "portal_%d" % (int(t * 9.0) % 3), Vector2.ZERO, ctx(), Vector2(k, k))
			"ribbit", "ribbit_dizzy", "ribbit_leap":
				Sprites.draw(self, "shadow_xl", Vector2.ZERO, Sprites.ctx(world_pos.z, depth(), Sprites.Fx.SHADOW))
				frog.clock = t
				frog.puppet.clear()
				frog.pose()
				frog.puppet.draw(self, Puppet.facing(face), ctx())
				if look == "ribbit_dizzy":
					for i in 4:
						var a := t * 5.0 + TAU * i / 4.0
						spr("dizzy", Vector2(cos(a) * 18.0, -54.0 + sin(a) * 5.0))
			"tempura":
				Sprites.draw(self, "shadow_l", Vector2.ZERO, Sprites.ctx(world_pos.z, depth(), Sprites.Fx.SHADOW))
				var sway := sin(t * 1.8)
				var p := Puppet.new()
				p.add("tempura_body", Vector3(0, 0, 15))
				p.add("tempura_blink" if fmod(t, 3.6) > 3.45 else "tempura_head", Vector3(sway * 0.6, 3.5, 33.0 + sway), true, 1.0)
				p.add("tempura_claw", Vector3(-12, 5, 13.0 - sway * 1.5))
				p.add("tempura_claw", Vector3(12, 5, 13.0 + sway * 1.5))
				p.draw(self, Puppet.facing(face), ctx())
			_:
				Sprites.draw(self, "shadow_m", Vector2.ZERO, Sprites.ctx(world_pos.z, depth(), Sprites.Fx.SHADOW))
				pose.draw(self, anim, Puppet.facing(face), ctx(), 1.0)

var _shots: Array = []
var _stage: Node2D
var _terrain: Terrain
var _effects: Effects
var _camera: Camera2D
var _front: Overlay
var _actors: Dictionary = {}
var _speaker := ""
var _line := ""
var _shown := 0.0
var _next := false                 ## the player asked for the next line
var _over := false
var _storm := false
var _bolt := 0.0
var _shake := 0.0
var _t := 0.0

func _ready() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if data is Dictionary:
		_shots = (data["scenes"] as Dictionary).get(GameState.story, [])
	_camera = Camera2D.new()
	add_child(_camera)
	_camera.make_current()
	var ui := CanvasLayer.new()
	add_child(ui)
	_front = Overlay.new()
	_front.draw.connect(_draw_front)
	ui.add_child(_front)
	_play()

func _play() -> void:
	for i in _shots.size():
		if i > 0:
			await TransitionManager.cover()
			if _over or not is_inside_tree():
				return
		_set_stage(_shots[i])
		if i > 0:
			TransitionManager.uncover()
		for step: Dictionary in _shots[i]["steps"]:
			if step.get("with", false):
				_do(step)
			else:
				await _do(step)
			if _over or not is_inside_tree():
				return
	_finish()

func _finish() -> void:
	if not _over:
		_over = true
		GameState.end_story()

func _set_stage(shot: Dictionary) -> void:
	if _stage:
		_stage.queue_free()
	_actors.clear()
	_stage = Node2D.new()
	add_child(_stage)
	var rows: Array = shot["map"]
	var r := RoomData.create("stage", str(rows[0]).length(), rows.size())
	for y in rows.size():
		for x in str(rows[y]).length():
			var c := str(rows[y])[x]
			if c.is_valid_int():
				r.put(x, y, int(c), Tiles.GROUND)
			elif c != " ":
				r.put(x, y, 1, {"=": Tiles.PATH, "w": Tiles.WATER, "d": Tiles.MUD}.get(c, Tiles.GROUND))
	_terrain = Terrain.new()
	_stage.add_child(_terrain)
	_terrain.show_room(r, str(shot.get("theme", "grass")))
	for p: Array in shot.get("props", []):
		var e := ObjectDB.create(str(p[0]))
		_stage.add_child(e)
		e.setup({"t": p[0]})
		e.world_pos = _spot([p[1], p[2]])
		e.sync()
	_effects = Effects.new()
	_stage.add_child(_effects)
	for id: String in shot["actors"]:
		_show(id, shot["actors"][id])
	var at: Array = shot.get("camera", [4, 4, 0])
	_camera.position = IsoUtils.world_to_screen(Vector3(at[0] * 2.0, at[1] * 2.0, at[2])) + Vector2(0, 26)     # room for the dialogue below
	_terrain.set_camera(_camera.position)
	_storm = shot.get("weather", "") == "storm"
	AudioManager.play_music(str(shot.get("music", "grass")))

## A cell of the stage, on its ground (or at block height one where there is only sky).
func _spot(at: Array, up: float = 0.0) -> Vector3:
	var p := Vector3(at[0] * 2.0 + 1.0, at[1] * 2.0 + 1.0, 0)
	var ground := _terrain.height_at(p.x, p.y)
	p.z = (ground if ground > -100.0 else Tiles.BLOCK) + up
	return p

func _show(id: String, d: Dictionary) -> void:
	var a: Actor = _actors.get(id)
	if a == null:
		a = Actor.new()
		_stage.add_child(a)
		_actors[id] = a
	a.visible = not d.get("hidden", false)
	a.dress(str(d["look"]))
	a.world_pos = _spot(d["at"], float(d.get("z", 0)))
	if d.has("face"):
		a.face = Vector2(d["face"][0], d["face"][1])
	elif a.look.begins_with("happyday"):
		a.face = Vector2(-1, 1)
	a.sync()

# ------------------------------------------------------------------ steps
func _do(s: Dictionary) -> void:
	if s.has("say"):
		await _say(s["say"], s["text"])
	elif s.has("move"):
		await _move(_actors[s["move"]], s)
	elif s.has("face") and s.has("to"):
		(_actors[s["face"]] as Actor).face = Vector2(s["to"][0], s["to"][1])
	elif s.has("show"):
		_show(s["show"], s)
	elif s.has("hide"):
		(_actors[s["hide"]] as Actor).visible = false
	elif s.has("cheer"):
		(_actors[s["cheer"]] as Actor).anim = "cheer"
	elif s.has("punch"):
		var a: Actor = _actors[s["punch"]]
		a.face = Vector2(s["to"][0], s["to"][1])
		a.pose.punch[1] = 1.0
		AudioManager.play_sfx("attack")
		await _wait(0.12)
	elif s.has("burst"):
		var p := (_actors[s["burst"]] as Actor).world_pos + Vector3(0, 0, 10)
		_effects.burst(p, "chip_4", 12)
		_effects.sparkle(p, 14, 1.6)
	elif s.has("sfx"):
		AudioManager.play_sfx(s["sfx"])
	elif s.has("shake"):
		_shake = float(s["shake"]) if GameState.settings["shake"] else 0.0
	elif s.has("flash"):
		_bolt = 0.3
	elif s.has("music"):
		AudioManager.play_music(s["music"])
	elif s.has("flood"):
		await _flood()
	elif s.has("wait"):
		await _wait(float(s["wait"]))

## Water runs down the dry river bed, cell by cell from the top of the stage.
func _flood() -> void:
	var r := _terrain.room
	for d in r.w + r.h:
		var any := false
		for x in r.w:
			if r.tile(x, d - x) == Tiles.MUD:
				_terrain.set_cell(x, d - x, r.height(x, d - x), Tiles.WATER)
				_effects.splash(_spot([x, d - x]))
				any = true
		if any:
			AudioManager.play_sfx("splash", -6.0)
			await _wait(0.13)
			if _over or not is_inside_tree():
				return

func _move(a: Actor, s: Dictionary) -> void:
	var from := a.world_pos
	var to := Vector3(s["to"][0] * 2.0 + 1.0, s["to"][1] * 2.0 + 1.0, 0)
	var time := maxf(float(s.get("time", 1.0)), 0.01)
	var walks := a.pose != null
	to.z = from.z if walks else _spot(s["to"], float(s.get("z", 0))).z
	if a.look != "portal" and not s.get("backwards", false):
		a.face = Vector2(to.x - from.x, to.y - from.y).normalized()
	if walks:
		a.anim = "walk"
	var k := 0.0
	while k < 1.0:
		await get_tree().process_frame
		if _over or not is_inside_tree() or not is_instance_valid(a):
			return
		k = minf(k + get_process_delta_time() / time, 1.0)
		a.world_pos = from.lerp(to, k if walks else smoothstep(0.0, 1.0, k))
		if walks:
			var ground := _terrain.height_at(a.world_pos.x, a.world_pos.y)
			a.world_pos.z = ground if ground > -100.0 else from.z
	if walks:
		a.anim = "idle"

func _say(who: String, text: String) -> void:
	_speaker = who
	_line = text.to_upper()
	_shown = 0.0
	_next = false
	while not _next and not _over:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_speaker = ""

func _wait(time: float) -> void:
	while time > 0.0 and not _over:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		time -= get_process_delta_time()

# ------------------------------------------------------------------ frame
func _process(delta: float) -> void:
	_t += delta
	if _effects:
		_effects.tick(delta)
	_shake = move_toward(_shake, 0.0, delta * 10.0)
	_camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)).round()
	_bolt = maxf(_bolt - delta, 0.0)
	if _storm and _bolt <= 0.0 and randf() < delta * 0.35:
		_bolt = 0.22
	if _speaker != "":
		var was := int(_shown)
		_shown += delta * TEXT_SPEED
		if int(_shown) / 3 != was / 3 and _shown < _line.length():
			AudioManager.play_sfx("text", -10.0)

func _unhandled_input(event: InputEvent) -> void:
	if _over or TransitionManager.busy():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_accept")
		_finish()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("p1_jump") or event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		if _speaker == "":
			return
		if _shown < _line.length():
			_shown = _line.length()
		else:
			AudioManager.play_sfx("ui_move", -6.0)
			_next = true

# ------------------------------------------------------------------ drawing
func _name_of(who: String) -> String:
	return GameState.HEROES[GameState.hero] if who == "hero" else NAMES.get(who, who)

func _portrait(who: String) -> String:
	var talking := _shown < _line.length()
	var part := "blink" if not talking and fmod(_t, 2.6) > 2.45 else "head"
	match who:
		"hero": return "%s_default_%s_1" % [GameState.hero, part]
		"anigi": return "anigi_default_%s_1" % part
		"happyday": return "happyday_fly_0"
		"ribbit": return "ribbit_open_1" if talking and int(_t * 7.0) % 2 == 0 else "ribbit_1"
		"tempura": return "tempura_wink_1" if part == "blink" else "tempura_face_1"
	return "%s_%s_1" % [who, part]

func _draw_front() -> void:
	var f := _front
	if _storm:
		f.draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), Color(0.0, 0.0, 0.12, 0.28))
		for i in 46:                      # rain, falling in steps like everything else
			var x := fposmod(i * 53.7 - _t * 190.0, 460.0) - 10.0
			var y := fposmod(i * 91.3 + _t * 420.0, 270.0) - 15.0
			f.draw_line(Vector2(x, y).round(), Vector2(x - 4, y + 9).round(), Color("6888fc"), 1.0)
	if _bolt > 0.0:
		f.draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), Color(0.9, 0.95, 1.0, (0.12 if GameState.reduced_flashes() else 0.5) * minf(_bolt / 0.2, 1.0)))
	f.draw_rect(Rect2(0, 0, 426, 14), Color.BLACK)
	f.draw_rect(Rect2(0, 226, 426, 14), Color.BLACK)
	UI.text(f, InputManager.expand("{ok}: NEXT"), Vector2(6, 3), UI.DIM)
	UI.right(f, InputManager.expand("{pause}: SKIP"), Vector2(420, 3), UI.DIM)
	if _speaker == "":
		return
	var box := Rect2(28, 160, 370, 62)
	UI.window(f, box, 1)
	f.draw_rect(Rect2(36, 168, 46, 46), Color("0000bc"))
	var n := _portrait(_speaker)
	var zoom := 1.0 if Sprites.region(n).size.y > 36.0 else 2.0        # the big ones are bosses, and Happyday
	var size := Sprites.region(n).size * zoom
	var bob := 1.0 if _shown < _line.length() and int(_t * 10.0) % 2 == 0 else 0.0
	var art := Rect2(Vector2(59, 192 + bob) - (size * 0.5).round(), size)
	f.draw_texture_rect_region(Sprites.texture(), art.intersection(Rect2(36, 168, 46, 46)), _cut(n, art, Rect2(36, 168, 46, 46), zoom))
	UI.text(f, _name_of(_speaker).to_upper(), Vector2(92, 168), UI.GOLD)
	var left := int(_shown)
	var lines := UI.wrap(_line, 290)
	for i in lines.size():
		UI.text(f, lines[i].left(maxi(left, 0)), Vector2(92, 181 + i * 11), UI.WHITE, false)
		left -= lines[i].length() + 1
	if _shown >= _line.length() and int(_t * 3.0) % 2 == 0:
		UI.text(f, "▼" if UI.font().has_char("▼".unicode_at(0)) else "...", Vector2(380, 209), UI.GOLD)

## The part of a portrait that falls inside its frame.
func _cut(n: String, art: Rect2, frame: Rect2, zoom: float) -> Rect2:
	var seen := art.intersection(frame)
	return Rect2(Sprites.region(n).position + (seen.position - art.position) / zoom, seen.size / zoom)
