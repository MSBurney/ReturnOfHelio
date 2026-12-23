class_name Spitter
extends Enemy

## Potted plant that lobs shots, solving for where you will be when they land.

var _shots := 0
var _puff := 0.0
var _next := 1.2

func setup(o: Dictionary) -> void:
	super.setup(o)
	points = 180
	hp = 2
	radius = 0.7
	aim_height = 12.0
	body_height = 20.0

func think(delta: float) -> void:
	_puff = maxf(_puff - delta, 0.0)
	var p := nearest_player(20.0, 90.0)
	if not sees(p, 19.0, 90.0):
		t = minf(t, _next * 0.5)
		face = face.rotated(delta * 0.7)
		return
	turn_to(to_player(p), 5.0, delta)
	if t < _next:
		return
	if _puff <= 0.0 and _shots == 0:
		_puff = 0.35
		_shots = 3 if to_player(p).length() < 8.0 else 1
		t = _next - 0.35
		return
	_fire(p)
	_shots -= 1
	t = _next - 0.22 if _shots > 0 else 0.0
	_next = 1.6

func _fire(p: Player) -> void:
	var mouth := world_pos + Vector3(face.x * 1.0, face.y * 1.0, 14.0)
	var to := Vector2(p.world_pos.x - mouth.x, p.world_pos.y - mouth.y)
	var air := clampf(to.length() / 11.0, 0.45, 1.5)
	to += p.hvel * air * randf_range(0.5, 0.9)
	var up := (p.world_pos.z + 4.0 - mouth.z + 110.0 * air * air) / air
	level.shoot("spit", mouth, to / air, self, up)
	squash = Vector2(0.8, 1.25)
	sfx("shoot")

func walk(_speed: float, _delta: float, _careful: bool = true) -> bool:
	return false

func hit(amount: int, dir: Vector2, kind: String, source: Entity = null) -> bool:
	var ok := super.hit(amount, dir, kind, source)
	_knock = Vector2.ZERO
	return ok

func pose() -> void:
	var sway := sin(clock * 2.0) * 1.2
	puppet.add("spitter_stem", Vector3(0, 0, 8), false, -4.0)
	puppet.add("spitter_puff" if _puff > 0.0 else "spitter", Vector3(sway, 0, 15), true, 6.0)

func _draw() -> void:
	draw_shadow()
	spr("spitter_base")
	puppet.clear()
	pose()
	puppet.draw(self, Puppet.facing(face), ctx(), Vector2.ZERO, squash)
	draw_ice()
