class_name UpdraftFan
extends Entity

var _t := 0.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	always_tick = true

func tick(delta: float) -> void:
	_t += delta
	var top := world_pos.z + int(prop("power", 4)) * Tiles.BLOCK
	for p in level.players:
		if p.is_dead or p.cart or absf(p.world_pos.x - world_pos.x) > 1.3 or absf(p.world_pos.y - world_pos.y) > 1.3:
			continue
		if p.world_pos.z >= world_pos.z - 2.0 and p.world_pos.z < top:
			if p.on_ground:
				p.launch(40.0)
			p.lift = 900.0
	if on_screen(60.0) and fmod(_t, 0.12) < delta:
		var a := randf() * TAU
		level.effects.spawn(world_pos + Vector3(cos(a), sin(a), 4) , Vector3(0, 0, 130), ["puff_3", "spark_2"], int(prop("power", 4)) * 0.12)
	sync()

func _draw() -> void:
	spr("fan", Vector2(int(_t * 20.0) % 2, 0))
