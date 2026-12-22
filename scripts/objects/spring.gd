class_name SpringPad
extends Entity

const AIMS := {"up": -1, "up-right": 0, "down-right": 1, "down-left": 2, "up-left": 3}
var _out := 0.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	shadow = "shadow_l"
	homing_target = true
	aim_height = 10.0

func tick(delta: float) -> void:
	_out = maxf(_out - delta, 0.0)
	if _out <= 0.0:
		for p in level.players:
			if not p.is_dead and not p.is_homing and p.vel.z <= 0.0 and touching(p, 1.25, -4.0, 13.0):
				_fire(p)
	sync()

func _fire(p: Player) -> void:
	_out = 0.3
	var power := int(prop("power", 1))
	var d := int(AIMS.get(str(prop("aim", "up")), -1))
	p.world_pos.z = world_pos.z + 11.0
	if d < 0:
		p.launch(145.0 + 45.0 * power)
	else:
		p.world_pos.x = world_pos.x
		p.world_pos.y = world_pos.y
		p.launch(130.0 + 25.0 * power, Vector2(Tiles.DIRS[d]) * (13.0 + 3.0 * power))
	AudioManager.play_sfx("spring")

func hit(_amount: int, _dir: Vector2, kind: String, source: Entity = null) -> bool:
	if kind == "homing" and source is Player:
		_fire(source)
		return false
	return false

func _draw() -> void:
	draw_shadow()
	var col: String = ["red", "yellow", "blue"][clampi(int(prop("power", 1)) - 1, 0, 2)]
	spr("spring_%s%s" % [col, "_out" if _out > 0.12 else ""])
