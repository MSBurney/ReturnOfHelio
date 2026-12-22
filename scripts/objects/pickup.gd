class_name Pickup
extends Entity

## Coins, keys, hearts, extra lives, relics and dust power-ups.

var type := "coin"
var _t := 0.0
var _pop := Vector3.ZERO      ## thrown out of a box or barrel
var _loose := false

func setup(o: Dictionary) -> void:
	super.setup(o)
	type = o["t"]
	shadow = "shadow_s"
	_t = (o["x"] + o["y"]) * 0.13

func spawned() -> void:
	if level.recall(key):
		queue_free()

func toss() -> void:
	_loose = true
	_pop = Vector3(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0), 120.0)

func tick(delta: float) -> void:
	_t += delta
	if _loose:
		_pop.z -= 350.0 * delta
		slide(_pop.x * delta, _pop.y * delta)
		world_pos.z += _pop.z * delta
		var f := level.floor_at(world_pos.x, world_pos.y, world_pos.z, self)
		if world_pos.z <= f and _pop.z < 0.0:
			world_pos.z = f
			_pop = Vector3.ZERO
			if f < -100.0:
				queue_free()
	if _t > 0.25:
		for p in level.players:
			if not p.is_dead and touching(p, 1.15, -18.0, 16.0):
				_collect(p)
				return
	sync()

func _collect(p: Player) -> void:
	var c := world_pos + Vector3(0, 0, 8)
	match type:
		"coin":
			level.add_coin()
			AudioManager.play_sfx("coin", -4.0)
			level.effects.sparkle(c, 3, 0.4)
		"key":
			level.add_key()
			AudioManager.play_sfx("key")
			level.pops.pop(c, "KEY!", Color("f8b800"))
			level.effects.sparkle(c, 10)
		"heart":
			p.heal(1)
			AudioManager.play_sfx("heart")
			level.effects.sparkle(c, 8)
		"oneup":
			GameState.add_lives(1)
			AudioManager.play_sfx("oneup")
			level.pops.pop(c, "1UP", Color("58d854"))
		"relic":
			level.add_relic(int(prop("index", 1)) - 1)
			AudioManager.play_sfx("relic")
			level.pops.pop(c, "RELIC!", Color("f8b800"))
			level.effects.sparkle(c, 16, 1.6)
		"rockdust":
			p.star_time = 9.0
			AudioManager.play_sfx("powerup")
			level.pops.pop(c, "INVINCIBLE!", Color("f8d878"))
		"dashdust":
			p.speed_time = 12.0
			AudioManager.play_sfx("powerup")
			level.pops.pop(c, "SPEED UP!", Color("f85898"))
	if key != "":
		remember()
	queue_free()

func _draw() -> void:
	draw_shadow()
	var bob := Vector2(0, -8.0 if _loose else -8.0 + sin(_t * 3.0) * 1.6).round()
	match type:
		"coin": spr("coin_%d" % (int(_t * 9.0) % 6), bob)
		"key": spr("key_%d" % (int(_t * 8.0) % 6), bob)
		"relic": spr("relic_%d" % (int(_t * 8.0) % 6), bob)
		"rockdust": spr("orb_rock", bob)
		"dashdust": spr("orb_dashdust", bob)
		_: spr(type, bob)
