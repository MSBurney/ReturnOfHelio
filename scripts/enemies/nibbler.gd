class_name Nibbler
extends Enemy

## All jaws. Wanders near its post, chases on sight, then lunges. Gives up and walks home if it loses you.

enum S { WANDER, NOTICE, CHASE, WINDUP, LUNGE, TIRED, RETURN }
var s := S.WANDER
var _lost := 0.0
var _turn := 1.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	points = 100
	radius = 0.6
	aim_height = 9.0

func _go(n: S) -> void:
	s = n
	t = 0.0

func think(delta: float) -> void:
	var p := nearest_player(15.0, 40.0)
	var seen := sees(p, 14.0)
	match s:
		S.WANDER:
			if walk(3.0, delta) or t > _turn:
				face = face.rotated([-PI / 2, PI / 2, PI].pick_random())
				if Vector2(home.x - world_pos.x, home.y - world_pos.y).length() > 6.0:
					face = Vector2(home.x - world_pos.x, home.y - world_pos.y).normalized()
				_turn = randf_range(1.0, 2.4)
				t = 0.0
			if seen and to_player(p).normalized().dot(face) > -0.3 or seen and to_player(p).length() < 5.0:
				alert()
				_go(S.NOTICE)
		S.NOTICE:
			turn_to(to_player(p) if p else face, 14.0, delta)
			if t > 0.4:
				_lost = 0.0
				_go(S.CHASE)
		S.CHASE:
			_lost = 0.0 if seen else _lost + delta
			if p == null or _lost > 1.8:
				_go(S.RETURN)
				return
			var to := to_player(p)
			turn_to(to + p.hvel * 0.25, 5.5, delta)        # leads the target a little
			walk(8.4, delta)
			if to.length() < 4.0 and absf(p.world_pos.z - world_pos.z) < 20.0:
				_go(S.WINDUP)
		S.WINDUP:
			if p:
				turn_to(to_player(p), 6.0, delta)
			if t > 0.28:
				sfx("attack")
				_go(S.LUNGE)
		S.LUNGE:
			if walk(17.0, delta) or t > 0.36:
				_go(S.TIRED)
		S.TIRED:
			if t > 0.8:
				_go(S.CHASE)
		S.RETURN:
			var back := Vector2(home.x - world_pos.x, home.y - world_pos.y)
			turn_to(back, 6.0, delta)
			if walk(4.0, delta) and t > 1.0 or back.length() < 1.0 or t > 5.0:
				home = Vector3(world_pos.x, world_pos.y, world_pos.z) if t > 5.0 else home
				_go(S.WANDER)
			if seen:
				_go(S.CHASE)

func hurt_reaction(_kind: String) -> void:
	_go(S.TIRED)

func pose() -> void:
	feet("nibbler_foot", 3.4)
	var open := s == S.WINDUP or s == S.LUNGE or (s == S.CHASE and int(clock * 9.0) % 2 == 0)
	var shake := sin(clock * 60.0) * 0.8 if s == S.WINDUP else 0.0
	puppet.add("nibbler_open" if open else "nibbler", Vector3(shake, -2.0 if s == S.WINDUP else 0.0, 9.0 + absf(sin(stride)) * 1.2))

func _draw() -> void:
	super._draw()
	if s == S.NOTICE:
		spr("alert", Vector2(0, -26))
	elif s == S.TIRED or s == S.RETURN and t < 1.0:
		spr("confused", Vector2(0, -24))
