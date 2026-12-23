class_name Shot
extends Entity

## Fireballs, iceballs and enemy spit.

var kind := "spit"
var shooter: Entity            ## may be gone by the time the shot lands
var by_player := false         ## decided when fired, so it stays true or false whatever happens to the shooter
var _t := 0.0

func _init() -> void:
	super._init()
	shadow = "shadow_s"
	radius = 0.25
	always_tick = true

func tick(delta: float) -> void:
	_t += delta
	if kind == "spit":
		vel.z -= 220.0 * delta
	world_pos += vel * delta
	var ground := level.floor_at(world_pos.x, world_pos.y, world_pos.z + 6.0, self)
	if level.blocked_at(world_pos.x, world_pos.y, world_pos.z, 4.0, self):
		for b in level.active_entities():     # a wall that can be burned or frozen?
			if b.is_box and b.box_contains(world_pos.x, world_pos.y, 0.4) and absf(b.world_pos.z - world_pos.z) < 24.0:
				_strike(b)
				return
		_pop()
		return
	if kind != "spit" and ground > -100.0 and world_pos.z < ground + 5.0:
		world_pos.z = ground + 5.0           # hug the floor, hop down steps
	elif kind != "spit" and world_pos.z > ground + 6.0:
		world_pos.z = maxf(world_pos.z - 70.0 * delta, ground + 5.0)
	elif kind == "spit" and world_pos.z <= ground:
		_pop()
		return
	if _t > (1.0 if by_player else 3.0):
		_pop()
		return
	if by_player:
		for e in level.active_entities():
			if e == self or e is Player or not e.has_meta("punchable"):
				continue
			var reach := e.radius + 0.7 if not e.is_box else e.box_half.x + 0.4
			if Vector2(e.world_pos.x - world_pos.x, e.world_pos.y - world_pos.y).length() < reach and world_pos.z > e.world_pos.z - 10.0 and world_pos.z < e.world_pos.z + maxf(e.body_height, e.box_height if e.is_box else 0.0) + 6.0:
				_strike(e)
				return
		if fmod(_t, 0.06) < delta:
			level.effects.spawn(world_pos, Vector3(0, 0, 10), ["chip_1" if kind == "fireball" else "chip_4", "spark_2"], 0.2)
	else:
		for p in level.players:
			if touching(p, 0.9, -16.0, 5.0) and not p.is_dead:
				if p.is_dashing or p.is_homing:
					_pop()
				elif p.vulnerable():
					p.hurt_by(1, Vector2(vel.x, vel.y))
					_pop()
				return
	sync()

func _strike(e: Entity) -> void:
	e.hit(1 if kind == "iceball" else 2, Vector2(vel.x, vel.y).normalized(), "fire" if kind == "fireball" else "ice", shooter if is_instance_valid(shooter) else null)
	_pop()

func _pop() -> void:
	level.effects.burst(world_pos, {"fireball": "chip_1", "iceball": "chip_4"}.get(kind, "chip_1"), 4)
	queue_free()

func _draw() -> void:
	draw_shadow()
	match kind:
		"fireball": spr("fireball_%d" % (int(_t * 14.0) % 2))
		"iceball": spr("iceball_%d" % (int(_t * 14.0) % 2))
		_: spr("spit")
