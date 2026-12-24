class_name Pickup
extends Entity

## Coins, keys, hearts, extra lives, relics and dust power-ups.

var type := "coin"
var _t := 0.0
var _pop := Vector3.ZERO      ## thrown out of a box or barrel
var _loose := false
var _hunter: Player = null    ## who is pulling it in
var _pull := 0.0              ## how fast it flies

## Everything collectible flies to a hero who comes near: judging the exact spot is hard in this view.
const MAGNET := 6.0           ## world units, so 3 cells
const MAGNET_UP := 40.0       ## pixels: how far above ...
const MAGNET_DOWN := 48.0     ## ... and below the hero
const RARE_UP := 20.0         ## keys and relics above still have to be climbed to
const LET_GO := 16.0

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
	_magnet(delta)
	if _hunter:
		pass
	elif _loose:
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
	sync_as(int(_t * 9.0) % 6 * 1000 + int(_t * 8.0) % 6 * 100 - int(roundf(_bob())))

func _magnet(delta: float) -> void:
	if _hunter and (not is_instance_valid(_hunter) or _hunter.is_dead or _flat_distance(_hunter) > LET_GO):
		_hunter = null
		_pull = 0.0
	if _hunter == null:
		if not _loose and world_pos != home:          # let go on the way: back to its place
			world_pos = world_pos.move_toward(home, 60.0 * delta)
		if _t < 0.35 or (_loose and _pop.z > 0.0):    # show what came out of the box first
			return
		var best := MAGNET
		for p in level.players:
			if _flat_distance(p) < best and _wants(p):
				best = _flat_distance(p)
				_hunter = p
	if _hunter:
		_pull = minf(_pull + 90.0 * delta, 44.0)
		var goal := _hunter.world_pos + Vector3(0, 0, 2)
		var flat := Vector2(goal.x - world_pos.x, goal.y - world_pos.y)
		var share := minf(_pull * delta / maxf(flat.length(), 0.01), 1.0)
		world_pos = world_pos.lerp(goal, share)

func _flat_distance(p: Player) -> float:
	return Vector2(p.world_pos.x - world_pos.x, p.world_pos.y - world_pos.y).length()

## Within reach and not behind a wall, a gate or a cliff. Hearts wait until they are needed.
func _wants(p: Player) -> bool:
	if p.is_dead or p.control_locked or (type == "heart" and p.hp >= p.max_hp):
		return false
	var up := world_pos.z - p.world_pos.z
	if up > (RARE_UP if type in ["key", "relic"] else MAGNET_UP) or up < -MAGNET_DOWN:
		return false
	return level.clear_path(p.world_pos + Vector3(0, 0, 4), world_pos + Vector3(0, 0, 4), self)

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

func _bob() -> float:
	return -8.0 if _loose else -8.0 + sin(_t * 3.0) * 1.6

func _draw() -> void:
	draw_shadow()
	var bob := Vector2(0, _bob()).round()
	match type:
		"coin": spr("coin_%d" % (int(_t * 9.0) % 6), bob)
		"key": spr("key_%d" % (int(_t * 8.0) % 6), bob)
		"relic": spr("relic_%d" % (int(_t * 8.0) % 6), bob)
		"rockdust": spr("orb_rock", bob)
		"dashdust": spr("orb_dashdust", bob)
		_: spr(type, bob)
