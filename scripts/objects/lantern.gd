class_name HomingLantern
extends Entity

## Floating paper lantern: something to home in on, for crossing wide gaps.

var _t := 0.0
var _gone := 0.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	shadow = "shadow_s"
	homing_target = true
	aim_height = 0.0
	_t = o["x"] * 0.7

func tick(delta: float) -> void:
	_t += delta
	if _gone > 0.0:
		_gone -= delta
		homing_target = _gone <= 0.0
	world_pos.z = home.z + sin(_t * 2.0) * 2.0
	sync()

func hit(_amount: int, _dir: Vector2, _kind: String, _source: Entity = null) -> bool:
	if _gone > 0.0:
		return false
	_gone = 2.2
	homing_target = false
	AudioManager.play_sfx("lantern")
	level.effects.burst(world_pos, "chip_1", 6)
	return true

func _draw() -> void:
	draw_shadow()
	if _gone <= 0.0 or (_gone < 0.5 and int(_gone * 20.0) % 2 == 0):
		spr("lantern_0")
