class_name ItemBox
extends Entity

var _used := false
var _bump := 0.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	is_box = true
	box_half = Vector2(0.95, 0.95)
	box_height = 14.0
	homing_target = true
	set_meta("punchable", true)
	aim_height = 14.0

func spawned() -> void:
	if level.recall(key):
		_used = true
		homing_target = false

func tick(delta: float) -> void:
	_bump = maxf(_bump - delta, 0.0)
	sync_as(int(_bump * 1000.0) * 2 + int(_used))

func hit(_amount: int, _dir: Vector2, _kind: String, _source: Entity = null) -> bool:
	if _used:
		return false
	_used = true
	homing_target = false
	_bump = 0.2
	remember()
	AudioManager.play_sfx("stomp")
	var what := str(prop("holds", "coin"))
	for i in 5 if what == "coin" else 1:
		var c := level.spawn({"t": what, "x": props["x"], "y": props["y"]}) as Pickup
		c.world_pos = world_pos + Vector3(0, 0, 16)
		c.key = ""
		c.toss()
	return true

func _draw() -> void:
	spr("block_used" if _used else "block_item", Vector2(0, -sin(_bump / 0.2 * PI) * 5.0).round())
