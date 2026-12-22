class_name Buzzfly
extends Enemy

## Circles just out of reach, then dives through your position and climbs back out.

enum S { HOVER, CIRCLE, AIM, DIVE, CLIMB }
var s := S.HOVER
var _a := 0.0
var _spin := 1.0
var _dive := Vector2.ZERO
var _alt := 22.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	points = 150
	flying = 22.0
	radius = 0.6
	aim_height = 6.0
	body_height = 12.0
	world_pos.z += flying
	_a = randf() * TAU
	_spin = [-1.0, 1.0].pick_random()

func _go(n: S) -> void:
	s = n
	t = 0.0

func _fly(goal: Vector2, speed: float, delta: float) -> void:
	var to := goal - Vector2(world_pos.x, world_pos.y)
	var m := to.limit_length(speed * delta)
	world_pos.x += m.x
	world_pos.y += m.y

func think(delta: float) -> void:
	var p := nearest_player(17.0, 90.0)
	var ground := level.terrain.height_at(world_pos.x, world_pos.y)
	if ground < -100.0:
		ground = home.z - 22.0
	var goal_z := ground + _alt + sin(clock * 3.0) * 2.0
	match s:
		S.HOVER:
			_a += delta * 0.8 * _spin
			_fly(Vector2(home.x, home.y) + Vector2.from_angle(_a) * 2.0, 4.0, delta)
			face = Vector2.from_angle(_a + PI / 2 * _spin)
			if sees(p, 13.0, 90.0):
				_go(S.CIRCLE)
		S.CIRCLE:
			if p == null:
				_go(S.HOVER)
				return
			_a = (Vector2(world_pos.x, world_pos.y) - Vector2(p.world_pos.x, p.world_pos.y)).angle() + 0.5 * _spin
			_fly(Vector2(p.world_pos.x, p.world_pos.y) + Vector2.from_angle(_a) * 5.0, 9.0, delta)
			turn_to(to_player(p), 9.0, delta)
			goal_z = maxf(goal_z, p.world_pos.z + 20.0)
			if t > 1.5:
				_go(S.AIM)
				sfx("alert")
		S.AIM:
			if p:
				turn_to(to_player(p), 12.0, delta)
				_dive = (to_player(p) + p.hvel * 0.25).normalized()
			world_pos.x -= _dive.x * 2.0 * delta
			world_pos.y -= _dive.y * 2.0 * delta
			if t > 0.45:
				sfx("tongue")
				_go(S.DIVE)
		S.DIVE:
			world_pos.x += _dive.x * 15.0 * delta
			world_pos.y += _dive.y * 15.0 * delta
			goal_z = ground + 5.0
			face = _dive
			if t > 0.7:
				_go(S.CLIMB)
				_spin = -_spin
		S.CLIMB:
			world_pos.x += _dive.x * 5.0 * delta
			world_pos.y += _dive.y * 5.0 * delta
			if t > 0.7:
				_go(S.CIRCLE)
	world_pos.z = move_toward(world_pos.z, goal_z, (95.0 if s == S.DIVE else 45.0) * delta)

func pose() -> void:
	var f := int(clock * 30.0) % 2
	var wob := sin(clock * 40.0) if s == S.AIM else 0.0
	puppet.add("buzzfly", Vector3(wob, 0, 7))
	puppet.add("buzz_wingl%d" % f, Vector3(-2, -1, 12))
	puppet.add("buzz_wingr%d" % f, Vector3(2, -1, 12))
