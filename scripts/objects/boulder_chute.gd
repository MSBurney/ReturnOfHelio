class_name BoulderChute
extends Entity

var _t := 0.0

func setup(o: Dictionary) -> void:
	super.setup(o)

func tick(delta: float) -> void:
	_t += delta
	if _t >= float(prop("every", 3)):
		_t = 0.0
		var b := Boulder.new()
		b.reveal = reveal
		b.world_pos = world_pos + Vector3(0, 0, 4)
		b.roll = Vector2(Tiles.DIRS[int(prop("face", 1))])
		level.add_entity(b)
	sync()

func _draw() -> void:
	spr("jet")
