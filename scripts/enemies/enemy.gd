class_name Enemy
extends Entity

## Shared enemy behaviour: health, knockback, freezing, sight and contact damage.
## Subclasses implement think() and pose().
##
## A frozen enemy is a block of ice: heroes can push it, stand on it, float it across water and leave
## it on a switch. Punches, dashes and fire shatter it.

const FREEZE_TIME := 7.0
const PUSH_SPEED := 7.0

var hp := 1
var points := 100
var contact := true              ## hurts on touch
var face := Vector2(0, 1)
var t := 0.0                     ## time in the current state
var clock := 0.0
var stride := 0.0
var puppet := Puppet.new()
var flying := 0.0                ## hover height; 0 walks on the ground
var _flash := 0.0
var _frozen := 0.0
var _knock := Vector2.ZERO
var _glide := Vector2.ZERO        ## as ice: sliding on after a push
var _wide := 0.0                  ## collision radius before freezing
var _grounded := true

func setup(o: Dictionary) -> void:
	super.setup(o)
	homing_target = true
	reveal = Sprites.Reveal.FOE
	shadow = "shadow_m"
	set_meta("punchable", true)
	face = Vector2(Tiles.DIRS[int(prop("face", 2))])
	clock = randf() * 3.0

func is_spiky() -> bool:
	return false

func think(_delta: float) -> void:
	pass

func pose() -> void:
	pass

func tick(delta: float) -> void:
	clock += delta
	_flash = maxf(_flash - delta, 0.0)
	fx = Sprites.Fx.FLASH if _flash > 0.0 else Sprites.Fx.NONE
	if _knock.length() > 0.2:
		slide(_knock.x * delta, _knock.y * delta, flying == 0.0)
		_knock = _knock.move_toward(Vector2.ZERO, 40.0 * delta)
	if _frozen > 0.0:
		_be_ice(delta)
		sync()
		return
	t += delta
	think(delta)
	if flying == 0.0:
		_fall(delta)
	squash = squash.lerp(Vector2.ONE, clampf(delta * 10.0, 0.0, 1.0))
	if contact:
		for p in level.players:
			if touching(p, radius + 0.55, -p.body_height, body_height - 3.0) and p.vulnerable():
				if p.vel.z < -5.0 and p.world_pos.z > world_pos.z + 3.0 and not is_spiky():
					continue        # that is a stomp, let the player land it
				p.hurt_by(1, Vector2(p.world_pos.x - world_pos.x, p.world_pos.y - world_pos.y))
	if world_pos.z < -80.0:
		queue_free()
	sync()

# ------------------------------------------------------------------ frozen
func is_frozen() -> bool:
	return _frozen > 0.0

func _freeze() -> void:
	AudioManager.play_sfx("freeze")
	level.effects.chips(world_pos + Vector3(0, 0, 8), "chip_4", 8)
	if _frozen <= 0.0:
		_wide = radius
		radius = 0.6
		is_box = true
		box_half = Vector2(0.75, 0.75)
		box_height = clampf(body_height, 14.0, 22.0)
		homing_target = false             # so that a jump from the top is not pulled back to it
		_glide = Vector2.ZERO
		_knock = Vector2.ZERO
		vel = Vector3.ZERO
	_frozen = FREEZE_TIME

func _thaw() -> void:
	_frozen = 0.0
	is_box = false
	reveal = Sprites.Reveal.FOE
	radius = _wide
	homing_target = true
	level.effects.chips(world_pos + Vector3(0, 0, 8), "chip_4", 8)
	if Tiles.is_liquid(level.tile_under(self)) and level.floor_at(world_pos.x, world_pos.y, world_pos.z, self) > world_pos.z - 2.0:
		level.effects.splash(world_pos)
		defeat()

## How far its top is above the ground below, water surface included.
func raised() -> float:
	var ground := level.terrain.height_at(world_pos.x, world_pos.y)
	return clampf(box_top() - ground, 0.0, 40.0) if ground > -100.0 else box_height

func _be_ice(delta: float) -> void:
	_frozen -= delta
	fx = Sprites.Fx.FROZEN if _flash <= 0.0 else fx
	squash = squash.lerp(Vector2.ONE, clampf(delta * 10.0, 0.0, 1.0))
	var before := world_pos
	var pushed := false
	for p in level.players:
		if p.is_dead or p.cart or p.world_pos.z > box_top() - 2.0 or p.world_pos.z < world_pos.z - 12.0:
			continue
		var to := Vector2(world_pos.x - p.world_pos.x, world_pos.y - p.world_pos.y)
		var near := maxf(absf(to.x), absf(to.y)) < box_half.x + p.radius + 0.25
		var dir := IsoUtils.input_to_world_direction(p.input_vector()).normalized()
		if near and dir != Vector2.ZERO and to.normalized().dot(dir) > 0.6:
			if _glide.length() < 1.0:
				AudioManager.play_sfx("thud", -10.0)
			_glide = dir * PUSH_SPEED
			pushed = true
	if not pushed:
		_glide = _glide.move_toward(Vector2.ZERO, (3.0 if level.tile_under(self) == Tiles.ICE else 12.0) * delta)
	if _glide.length() > 0.05:
		slide(_glide.x * delta, _glide.y * delta)
	# Fall, or float with the top level with the shore.
	var f := level.floor_at(world_pos.x, world_pos.y, world_pos.z, self)
	var tile := level.tile_under(self)
	if level.floor_box == null and tile == Tiles.WATER:
		f -= box_height - Tiles.LIQUID_DROP - 1.0
	if world_pos.z > f + 1.0:
		vel.z -= 350.0 * delta
		world_pos.z = maxf(world_pos.z + vel.z * delta, f)
		if world_pos.z <= f:
			vel.z = 0.0
			if tile == Tiles.WATER:
				level.effects.splash(world_pos)
				sfx("splash")
			else:
				sfx("thud")
	else:
		world_pos.z = f
		vel.z = 0.0
	last_move = world_pos - before
	reveal = Sprites.Reveal.NONE if level.floor_box == null and Tiles.is_liquid(tile) else Sprites.Reveal.FOE     # the part under water stays there
	if tile == Tiles.LAVA and level.floor_box == null and world_pos.z <= f:
		sfx("burn")
		level.effects.puff(world_pos, 10, 4.0)
		defeat()
	elif world_pos.z < -80.0:
		queue_free()
	elif _frozen <= 0.0:
		_thaw()

func _fall(delta: float) -> void:
	var f := level.floor_at(world_pos.x, world_pos.y, world_pos.z, self)
	if world_pos.z > f + 3.0 or vel.z > 0.0:
		vel.z -= 350.0 * delta
		world_pos.z += vel.z * delta
		_grounded = false
		if world_pos.z <= f and vel.z <= 0.0:
			world_pos.z = f
			vel.z = 0.0
			_grounded = true
			landed()
	else:
		world_pos.z = f
		vel.z = 0.0
		if not _grounded:
			_grounded = true
			landed()

func landed() -> void:
	squash = Vector2(1.25, 0.75)

func hit(amount: int, dir: Vector2, kind: String, _source: Entity = null) -> bool:
	if _flash > 0.0 or hp <= 0:
		return false
	if kind == "ice":
		_freeze()                   # the first hit only freezes
		return true
	if _frozen > 0.0:
		amount += 2                 # frozen enemies shatter
		level.effects.burst(world_pos + Vector3(0, 0, 8), "chip_4", 10)
		AudioManager.play_sfx("break", -6.0)
	hp -= amount
	_flash = 0.12
	squash = Vector2(1.35, 0.65)
	_knock = dir.normalized() * (9.0 if kind != "stomp" else 0.0) if dir != Vector2.ZERO else Vector2.ZERO
	hurt_reaction(kind)
	if hp <= 0:
		defeat()
	return true

func hurt_reaction(_kind: String) -> void:
	pass

func defeat() -> void:
	homing_target = false
	is_box = false
	contact = false
	AudioManager.play_sfx("enemy_die")
	level.effects.burst(world_pos + Vector3(0, 0, 8), "chip_1", 8)
	level.effects.puff(world_pos, 6, 4.0)
	level.award(points, world_pos)
	queue_free()

func alert() -> void:
	vel.z = 60.0
	_grounded = false
	sfx("alert")

## Can this enemy see the player? Walls and tall steps block the view.
func sees(p: Player, reach: float, max_dz: float = 40.0) -> bool:
	if p == null or p.is_dead:
		return false
	var a := Vector2(world_pos.x, world_pos.y)
	var b := Vector2(p.world_pos.x, p.world_pos.y)
	var d := a.distance_to(b)
	if d > reach or absf(p.world_pos.z - world_pos.z) > max_dz:
		return false
	var eye := maxf(world_pos.z, p.world_pos.z) + 12.0
	var n := int(d / 1.0)
	for i in range(1, n):
		var q := a.lerp(b, float(i) / n)
		if level.terrain.height_at(q.x, q.y) > eye:
			return false
	return true

func to_player(p: Player) -> Vector2:
	return Vector2(p.world_pos.x - world_pos.x, p.world_pos.y - world_pos.y)

func turn_to(dir: Vector2, rate: float, delta: float) -> void:
	if dir.length_squared() > 0.001:
		face = Vector2.from_angle(rotate_toward(face.angle(), dir.angle(), rate * delta))

## Walk along the facing direction; steers around fellow enemies so groups spread out.
func walk(speed: float, delta: float, careful: bool = true) -> bool:
	var v := face * speed
	for e in level.active_entities():
		if e is Enemy and e != self:
			var away := Vector2(world_pos.x - e.world_pos.x, world_pos.y - e.world_pos.y)
			if away.length() < 1.8 and away.length() > 0.01:
				v += away.normalized() * 3.0
	stride += speed * delta * 2.4
	return slide(v.x * delta, v.y * delta, careful)

func _draw() -> void:
	draw_shadow()
	puppet.clear()
	pose()
	puppet.draw(self, Puppet.facing(face), ctx(), Vector2.ZERO, squash)
	draw_ice()

func draw_ice() -> void:
	if _frozen > 0.0:
		var shiver := Vector2(roundf(sin(_frozen * 60.0)), 0) if _frozen < 1.2 else Vector2.ZERO
		Sprites.draw(self, "ice_shell_tall" if box_height > 18.0 else "ice_shell", shiver, Sprites.ctx(world_pos.z, depth(), reveal * 16))

func feet(n: String, spread: float, height: float = 2.0, stride_len: float = 3.5) -> void:
	for i in 2:
		var ph := stride + PI * i
		puppet.add(n, Vector3((i * 2 - 1) * spread, sin(ph) * stride_len, height + maxf(cos(ph), 0.0) * 2.5))
