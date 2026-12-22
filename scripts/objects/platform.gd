class_name MovingPlatform
extends Entity

var _t := 0.0
var _phase := 0.0        ## 0..1 along the path
var _way := 1.0
var _wait := 0.6
var _ridden := 0.0
var _path := Vector3.ZERO
var _time := 1.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	is_box = true
	one_way = true
	always_tick = true
	box_height = 0.0
	var n := clampi(int(prop("size", 2)), 1, 2)
	box_half = Vector2(n, n)
	if n == 2:
		home += Vector3(1, 1, 0)       # two cells wide: covers this cell and the next in both directions
	world_pos = home
	_path = Vector3(int(prop("dx", 0)) * 2.0, int(prop("dy", 0)) * 2.0, int(prop("dz", 0)) * Tiles.BLOCK)
	_time = maxf(Vector3(_path.x, _path.y, _path.z / 8.0).length() / maxf(float(prop("speed", 4)), 1.0), 0.2)

func stepped_on(_p: Player) -> void:
	_ridden = 1.2

func tick(delta: float) -> void:
	_t += delta
	_ridden = maxf(_ridden - delta, 0.0)
	var go := true
	match str(prop("mode", "loop")):
		"ride": _way = 1.0 if _ridden > 0.0 else -1.0
		"switch": _way = 1.0 if level.channel_on(int(prop("ch", 1))) else -1.0
		_:
			if _wait > 0.0:
				_wait -= delta
				go = false
	if go and _path != Vector3.ZERO:
		_phase = clampf(_phase + _way * delta / _time, 0.0, 1.0)
		if str(prop("mode", "loop")) == "loop" and (_phase <= 0.0 or _phase >= 1.0):
			_way = -_way
			_wait = 0.6
	var goal := home + _path * smoothstep(0.0, 1.0, _phase)
	last_move = goal - world_pos
	world_pos = goal
	sync()

func _draw() -> void:
	Sprites.draw(self, "shadow_xl" if box_half.x > 1.0 else "shadow_l", Vector2(0, world_pos.z - maxf(level.terrain.height_at(world_pos.x, world_pos.y), -400.0)), Sprites.ctx(maxf(level.terrain.height_at(world_pos.x, world_pos.y), -200.0), depth(), Sprites.Fx.SHADOW, 0.0 if level.terrain.height_at(world_pos.x, world_pos.y) < -100.0 else 1.0))
	var skin: String = {"grass": "wood", "mine": "wood", "ice": "ice"}.get(level.terrain.theme, "stone")
	Sprites.draw(self, "plat_%s_%d" % [skin, int(box_half.x)], Vector2.ZERO, Sprites.ctx(world_pos.z - 7.0, depth()))
