class_name IronGate
extends Entity

var _open := 0.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	always_tick = true
	is_box = true
	box_height = 64.0      # taller than it looks, so it cannot be jumped
	box_half = Vector2(1.0, 0.4) if int(prop("face", 2)) % 2 == 0 else Vector2(0.4, 1.0)

func spawned() -> void:
	_open = 1.0 if level.channel_on(int(prop("ch", 1))) else 0.0
	is_box = _open < 0.6

func tick(delta: float) -> void:
	var goal := 1.0 if level.channel_on(int(prop("ch", 1))) else 0.0
	if goal != _open:
		if _open == 0.0 or _open == 1.0:
			AudioManager.play_sfx("gate")
		_open = move_toward(_open, goal, delta * 1.6)
		is_box = _open < 0.6
	sync()

func _draw() -> void:
	var side := "s" if int(prop("face", 2)) % 2 == 0 else "e"
	spr("gate_frame_" + side)
	if _open < 1.0:
		var r := Sprites.region("gate_" + side)       # sink the bars into the floor by trimming the sprite
		var keep := roundf(r.size.y * (1.0 - _open))
		draw_texture_rect_region(Sprites.texture(), Rect2(Vector2(-r.size.x * 0.5, 9.0 - keep).round(), Vector2(r.size.x, keep)), Rect2(r.position, Vector2(r.size.x, keep)), ctx())
