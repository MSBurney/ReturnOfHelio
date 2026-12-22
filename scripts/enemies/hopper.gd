class_name Hopper
extends Enemy

## Frog that reads your movement and leaps to where you are about to be.

var _wait := 1.0
var _aim := Vector2.ZERO
var _ready_up := false

func setup(o: Dictionary) -> void:
	super.setup(o)
	points = 150
	radius = 0.6
	aim_height = 7.0
	_wait = randf_range(0.5, 1.2)

func think(delta: float) -> void:
	if not _grounded:
		slide(_aim.x * delta, _aim.y * delta)
		return
	var p := nearest_player(17.0, 60.0)
	var seen := sees(p, 16.0, 60.0)
	if seen:
		turn_to(to_player(p), 8.0, delta)
	if t < _wait:
		return
	if not _ready_up:
		_ready_up = true
		squash = Vector2(1.3, 0.65)
		return
	if t < _wait + 0.28:
		squash = Vector2(1.25, 0.7)
		return
	_ready_up = false
	t = 0.0
	_wait = randf_range(0.45, 0.8) if seen else randf_range(1.2, 2.2)
	var up := 135.0
	var air := 2.0 * up / 350.0
	var to := Vector2.from_angle(randf() * TAU) * 2.5
	if seen:
		to = (to_player(p) + p.hvel * air * 0.6).limit_length(8.0)
	else:
		var back := Vector2(home.x - world_pos.x, home.y - world_pos.y)
		if back.length() > 5.0:
			to = back.limit_length(4.0)
	for k: float in [1.0, 0.7, 0.4]:       # only leap somewhere with a floor
		var q := to * k
		var gx := world_pos.x + q.x
		var gy := world_pos.y + q.y
		var z := level.terrain.height_at(gx, gy)
		var tile := level.terrain.tile_at(gx, gy)
		if z > -100.0 and z < world_pos.z + 20.0 and not Tiles.is_liquid(tile) and tile != Tiles.SPIKES:
			_aim = q / air
			face = q.normalized() if q.length() > 0.1 else face
			vel.z = up
			_grounded = false
			squash = Vector2(0.75, 1.3)
			sfx("jump")
			return
	_aim = Vector2.ZERO

func pose() -> void:
	var leap := not _grounded
	for i in 2:
		var side := i * 2 - 1
		puppet.add("hopper_leg", Vector3(side * 5.5, -4.0 if leap else -2.0, 4.0))
		puppet.add("hopper_foot", Vector3(side * 6.0, -7.5 if leap else 1.0, 1.5))
		puppet.add("hopper_foot", Vector3(side * 4.0, 6.0 if leap else 4.0, 3.0 if leap else 1.5))
	puppet.add("hopper_leap" if leap else "hopper", Vector3(0, 0, 7.5 + (0.0 if leap else sin(clock * 5.0) * 0.5)))
