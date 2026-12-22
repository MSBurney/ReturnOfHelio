class_name Boulder
extends Entity

var roll := Vector2(1, 0)
var _t := 0.0

func _init() -> void:
	super._init()
	shadow = "shadow_l"
	radius = 0.8
	body_height = 18.0

func tick(delta: float) -> void:
	_t += delta
	vel.z -= 350.0 * delta
	world_pos.z += vel.z * delta
	var hit_wall := slide(roll.x * 9.0 * delta, roll.y * 9.0 * delta)
	var f := level.floor_at(world_pos.x, world_pos.y, world_pos.z, self)
	if world_pos.z <= f + (4.0 if vel.z <= 0.0 else 0.0):
		if vel.z < -90.0:
			sfx("thud")
			vel.z = 55.0
		else:
			vel.z = 0.0
		world_pos.z = f
		if Tiles.is_liquid(level.tile_under(self)):
			hit_wall = true
	if fmod(_t, 0.4) < delta:
		sfx("roll")
	for p in level.players:
		if touching(p, 1.5, -10.0, 17.0):
			p.hurt_by(1, roll)
	if hit_wall or world_pos.z < -60.0 or _t > 9.0:
		level.effects.burst(world_pos + Vector3(0, 0, 8), "chip_0", 10)
		sfx("break")
		queue_free()
	sync()

func hit(_amount: int, _dir: Vector2, kind: String, source: Entity = null) -> bool:
	if source is Player and (source as Player).form == "metal" or kind == "blast":
		level.effects.burst(world_pos + Vector3(0, 0, 8), "chip_0", 10)
		sfx("break")
		queue_free()
		return true
	return false

func _draw() -> void:
	draw_shadow()
	spr("boulder_%d" % (int(_t * 11.0) % 4), Vector2(0, -10))
