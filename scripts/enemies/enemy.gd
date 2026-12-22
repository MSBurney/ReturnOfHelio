class_name Enemy
extends Entity

## Shared enemy behaviour: health, knockback, freezing, sight and contact damage.
## Subclasses implement think() and pose().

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
var _grounded := true

func setup(o: Dictionary) -> void:
	super.setup(o)
	homing_target = true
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
		_frozen -= delta
		fx = Sprites.Fx.FROZEN if _flash <= 0.0 else fx
		_fall(delta)
		if _frozen <= 0.0:
			level.effects.chips(world_pos + Vector3(0, 0, 8), "chip_4", 8)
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
		_frozen = 4.0
		AudioManager.play_sfx("freeze")
	elif _frozen > 0.0:
		amount += 2                 # frozen enemies shatter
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

func feet(n: String, spread: float, height: float = 2.0, stride_len: float = 3.5) -> void:
	for i in 2:
		var ph := stride + PI * i
		puppet.add(n, Vector3((i * 2 - 1) * spread, sin(ph) * stride_len, height + maxf(cos(ph), 0.0) * 2.5))
