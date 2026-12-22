class_name KingRibbit
extends Enemy

## Boss. Three phases, three hits each: belly flops with shockwaves, a tongue lash,
## spit volleys and (from phase two) summoned hoppers.

enum S { SLEEP, ROAR, THINK, CROUCH, LEAP, STUN, GAPE, LASH, SPIT, SUMMON, DYING }
const MAX_HP := 9
var s := S.SLEEP
var _aim := Vector2.ZERO
var _waves: Array[Dictionary] = []
var _tongue := 0.0
var _leaps := 0
var _last := -1
var _shots := 0
var _guard := 0.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	hp = MAX_HP
	points = 5000
	radius = 1.7
	aim_height = 24.0
	body_height = 30.0
	shadow = "shadow_xl"
	always_tick = true
	face = Vector2(1, 1).normalized()

func spawned() -> void:
	if level.recall(key):
		queue_free()
		return
	level.boss = self

func phase() -> int:
	return clampi((MAX_HP - hp) / 3, 0, 2)

func _go(n: S) -> void:
	s = n
	t = 0.0

func think(delta: float) -> void:
	_guard = maxf(_guard - delta, 0.0)
	contact = s != S.SLEEP and s != S.DYING
	if world_pos.z < home.z - 40.0:      # never lose the boss to a pit
		world_pos = home + Vector3(0, 0, 80)
		vel = Vector3.ZERO
	homing_target = s != S.DYING and s != S.SLEEP and _guard <= 0.0
	_move_waves(delta)
	var p := nearest_player(80.0)
	if p and s in [S.THINK, S.CROUCH, S.SPIT]:
		turn_to(to_player(p), 4.0 + phase(), delta)
	match s:
		S.SLEEP:
			var q := nearest_player(15.0)
			if q:
				_go(S.ROAR)
				AudioManager.play_music("boss")
				AudioManager.play_sfx("boss_roar")
				GameState.request_camera_shake(3.0, 0.8)
				level.hud.show_boss(self, "KING RIBBIT")
		S.ROAR:
			if t > 1.1:
				_go(S.THINK)
		S.THINK:
			if t > [0.75, 0.55, 0.38][phase()] and p:
				_choose(p)
		S.CROUCH:
			squash = Vector2(1.2, 0.8)
			if t > [0.45, 0.38, 0.28][phase()] and p:
				var up := 190.0
				var air := 2.0 * up / 350.0
				_aim = _landing((to_player(p) + p.hvel * air * 0.35).limit_length(14.0)) / air
				vel.z = up
				_grounded = false
				squash = Vector2(0.8, 1.25)
				AudioManager.play_sfx("spring")
				_go(S.LEAP)
		S.LEAP:
			slide(_aim.x * delta, _aim.y * delta, false)
		S.STUN:
			if t > [1.3, 1.1, 0.9][phase()]:
				_go(S.THINK)
		S.GAPE:
			if t > [0.55, 0.45, 0.35][phase()]:
				_aim = face
				AudioManager.play_sfx("tongue")
				_go(S.LASH)
		S.LASH:
			_tongue = sin(clampf(t / 0.7, 0.0, 1.0) * PI) * 11.0
			for q in level.players:
				var to := to_player(q)
				var along := to.dot(_aim)
				if along > 0.0 and along < _tongue + 1.8 and absf(to.cross(_aim)) < 1.0 and q.world_pos.z < world_pos.z + 13.0:
					q.hurt_by(1, _aim)
			if t > 0.7:
				_tongue = 0.0
				_go(S.STUN)
		S.SPIT:
			var every: float = [0.3, 0.24, 0.17][phase()]
			if t > 0.35 + every * _shots and p:
				_shots += 1
				var spread := (_shots % 3 - 1) * 0.35
				var to := to_player(p).rotated(spread)
				var air := clampf(to.length() / 12.0, 0.5, 1.3)
				level.shoot("spit", world_pos + Vector3(face.x, face.y, 0) * 2.0 + Vector3(0, 0, 16), to / air, self, (p.world_pos.z - world_pos.z - 12.0 + 110.0 * air * air) / air)
				sfx("shoot")
				squash = Vector2(1.1, 0.9)
				if _shots >= [3, 6, 9][phase()]:
					_go(S.THINK)
		S.SUMMON:
			if t > 0.6:
				var n := 0
				for e in level.active_entities():
					n += 1 if e is Hopper else 0
				for i in 2 - n:
					var h := level.spawn({"t": "hopper", "x": props["x"], "y": props["y"]}) as Hopper
					var a := face.angle() + (1.4 if i == 0 else -1.4)
					h.world_pos = world_pos + Vector3(cos(a), sin(a), 0) * 3.0
					h.home = h.world_pos
					h.vel.z = 120.0
					h._grounded = false
				_go(S.THINK)
		S.DYING:
			if fmod(t, 0.16) < delta:
				level.effects.burst(world_pos + Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(4, 26)), "chip_3", 8)
				AudioManager.play_sfx("boss_hit")
				GameState.request_camera_shake(2.0, 0.2)
			squash = Vector2(1.0 + sin(t * 40.0) * 0.1, 1.0)
			if t > 2.2:
				level.effects.puff(world_pos, 18, 9.0)
				AudioManager.play_sfx("blast")
				level.award(points, world_pos)
				remember()
				level.boss = null
				level.hud.show_boss(null, "")
				AudioManager.play_music(level._room_music(level.data.room(level.room.id)))
				queue_free()

## Shorten a leap until all four feet come down on the arena floor.
func _landing(to: Vector2) -> Vector2:
	for k: float in [1.0, 0.8, 0.6, 0.4, 0.2]:
		var ok := true
		for o: Vector2 in [Vector2(2, 2), Vector2(-2, 2), Vector2(2, -2), Vector2(-2, -2)]:
			var q := Vector2(world_pos.x, world_pos.y) + to * k + o
			ok = ok and absf(level.terrain.height_at(q.x, q.y) - home.z) < 8.0
		if ok:
			return to * k
	return Vector2(home.x - world_pos.x, home.y - world_pos.y)

func _choose(p: Player) -> void:
	var picks := [0, 0, 1, 2]
	if phase() >= 1:
		picks.append(3)
	picks = picks.filter(func(x: int) -> bool: return x != _last or x == 0)
	if to_player(p).length() > 12.0:
		picks = [0, 2]
	_last = picks.pick_random()
	match _last:
		0:
			_leaps = phase()
			_go(S.CROUCH)
		1: _go(S.GAPE)
		2:
			_shots = 0
			_go(S.SPIT)
		3:
			AudioManager.play_sfx("boss_roar")
			_go(S.SUMMON)

func landed() -> void:
	if s != S.LEAP:
		return
	squash = Vector2(1.35, 0.65)
	AudioManager.play_sfx("thud")
	GameState.request_camera_shake(3.5, 0.3)
	level.effects.puff(world_pos, 14, 8.0)
	_waves.append({"c": Vector2(world_pos.x, world_pos.y), "z": world_pos.z, "r": 1.5})
	if _leaps > 0:
		_leaps -= 1
		_go(S.CROUCH)
	else:
		_go(S.STUN)

func _move_waves(delta: float) -> void:
	for i in range(_waves.size() - 1, -1, -1):
		var w := _waves[i]
		w["r"] += 11.0 * delta
		if w["r"] > 11.0:
			_waves.remove_at(i)
			continue
		for p in level.players:
			var d := (Vector2(p.world_pos.x, p.world_pos.y) - (w["c"] as Vector2))
			if absf(d.length() - w["r"]) < 0.6 and p.world_pos.z < w["z"] + 7.0 and p.world_pos.z > w["z"] - 12.0:
				p.hurt_by(1, d)

func hit(amount: int, dir: Vector2, kind: String, source: Entity = null) -> bool:
	if s == S.SLEEP or s == S.DYING or _guard > 0.0:
		return false
	if kind == "ice":
		kind = "punch"               # too big to freeze
	var before := phase()
	var ok := super.hit(1 if kind != "blast" else 2, dir, kind, source)
	_knock = Vector2.ZERO
	if ok:
		_guard = 0.9
		AudioManager.play_sfx("boss_hit")
		if s != S.DYING and s != S.LEAP and phase() != before:
			AudioManager.play_sfx("boss_roar")
			_go(S.ROAR)
			t = 0.4
			var heart := level.spawn({"t": "heart", "x": props["x"], "y": props["y"]}) as Pickup
			heart.key = ""
			heart.world_pos = world_pos + Vector3(0, 0, 24)
			heart.toss()
	return ok

func defeat() -> void:
	homing_target = false
	contact = false
	hp = 0
	_waves.clear()
	_tongue = 0.0
	GameState.request_hit_stop(0.25, 0.05)
	AudioManager.play_sfx("boss_roar")
	_go(S.DYING)
	for e in level.active_entities():
		if e is Hopper:
			e.hit(9, Vector2.ZERO, "blast")

func pose() -> void:
	var up := 15.0
	var air := s == S.LEAP
	for i in 2:
		var side := i * 2 - 1
		puppet.add("ribbit_foot", Vector3(side * 14.0, -6.0 if air else 5.0, 2.0))
		var hand := Vector3(side * 19.0, 8.0, 5.0)
		if air:
			hand = Vector3(side * 20.0, 4.0, 24.0)
		elif s == S.STUN or s == S.DYING:
			hand = Vector3(side * 20.0, 10.0, 2.0)
		elif s == S.ROAR or s == S.SUMMON:
			hand = Vector3(side * 20.0, 6.0, 26.0 + sin(clock * 20.0) * 2.0)
		puppet.add("ribbit_hand", hand)
	var open := s in [S.GAPE, S.LASH, S.ROAR, S.SUMMON, S.DYING] or s == S.SPIT and int(clock * 10.0) % 2 == 0
	puppet.add("ribbit_open" if open else "ribbit", Vector3(0, 0, up + sin(clock * 3.0) * 1.0))
	if _tongue > 0.0:
		var n := int(_tongue * 1.6)
		for i in n:
			var k := float(i) / maxi(n - 1, 1)
			puppet.add("tongue_tip" if i == n - 1 else "tongue", Vector3(0, 14.0 + k * _tongue * 11.3, 11.0 - k * 5.0), false, 8.0)

func _draw() -> void:
	for w in _waves:
		var c := IsoUtils.world_to_screen(Vector3(w["c"].x, w["c"].y, w["z"])) - position
		for i in 40:
			var a := TAU * i / 40.0
			var o := Vector2(cos(a), sin(a)) * float(w["r"])
			var at := IsoUtils.world_to_screen(Vector3(o.x, o.y, 0)) + c
			Sprites.draw(self, "puff_%d" % (0 if w["r"] < 7.0 else 2), at + Vector2(0, -3), Sprites.ctx(w["z"], w["c"].x + w["c"].y + o.x + o.y))
	if s == S.SLEEP:
		draw_shadow()
		puppet.clear()
		pose()
		puppet.draw(self, Puppet.facing(face), ctx(), Vector2.ZERO, Vector2(1.05, 0.92 + sin(clock * 2.0) * 0.03))
		return
	super._draw()
	if s == S.STUN:
		for i in 4:
			var a := clock * 5.0 + TAU * i / 4.0
			spr("dizzy", Vector2(cos(a) * 18.0, -54.0 + sin(a) * 5.0))
