class_name Minecart
extends Entity

## Rides rails on its own once boarded. Jump clears gaps; at the end of the line it tosses riders out.

var dir := 1
var riders: Array[Player] = []
var _run := false
var _cell := Vector2i.ZERO
var _air := false
var _t := 0.0
var _reset := 0.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	dir = int(prop("face", 1))
	_cell = Vector2i(o["x"], o["y"])
	homing_target = true
	always_tick = true
	shadow = "shadow_l"
	body_height = 16.0

func hop() -> bool:
	if _air or not _run:
		return false
	_air = true
	vel.z = 150.0
	return true

func hit(_amount: int, _dir: Vector2, kind: String, source: Entity = null) -> bool:
	if kind == "homing" and source is Player:
		_board(source)
	return false

func _board(p: Player) -> void:
	if _reset > 0.0 or p.cart:
		return
	if riders.is_empty():
		_run = true
		homing_target = false
		AudioManager.play_sfx("switch")
	riders.append(p)
	p.enter_cart(self)

func tick(delta: float) -> void:
	_t += delta
	if _reset > 0.0:
		_reset -= delta
		if _reset <= 0.0:
			world_pos = home
			_cell = Vector2i(props["x"], props["y"])
			dir = int(prop("face", 1))
			homing_target = true
			level.effects.puff(world_pos, 6)
		sync()
		return
	for p in level.players:
		if not p.is_dead and not p.cart and p.vel.z <= 0.0 and touching(p, 1.3, -4.0, 14.0) and (not _run or p.world_pos.z > world_pos.z + 4.0) and p.spring_time <= 0.0:
			_board(p)
	if _run:
		_travel(delta)
	sync()

func _rail(c: Vector2i) -> bool:
	return level.room.tile(c.x, c.y) == Tiles.RAIL

func _travel(delta: float) -> void:
	if fmod(_t, 0.16) < delta and not _air:
		sfx("cart")
	for e in level.active_entities():
		if e is Enemy and touching(e, 1.8, -14.0, 16.0):
			e.hit(3, Vector2(Tiles.DIRS[dir]), "cart", self)
	var step := float(prop("speed", 13)) * delta
	while step > 0.0 and _run:
		var goal := Tiles.cell_center(_cell.x, _cell.y)
		var to := Vector2(goal.x - world_pos.x, goal.y - world_pos.y)
		var d := to.length()
		if d > step:
			world_pos.x += to.x / d * step
			world_pos.y += to.y / d * step
			break
		world_pos.x = goal.x
		world_pos.y = goal.y
		step -= d
		if not _next_cell():
			return
	# vertical
	var ground := level.terrain.height_at(world_pos.x, world_pos.y)
	if _air or world_pos.z > ground + 5.0:
		_air = true
		vel.z -= 350.0 * delta
		world_pos.z += vel.z * delta
		if world_pos.z <= ground and vel.z <= 0.0:
			world_pos.z = ground
			vel.z = 0.0
			_air = false
			sfx("stomp")
			level.effects.sparkle(world_pos, 5)
			if not _rail(Tiles.to_cell(world_pos)):
				_crash(true)
		elif world_pos.z < -60.0:
			_crash(false)
	else:
		world_pos.z = ground

func _next_cell() -> bool:
	var ahead := _cell + Tiles.DIRS[dir]
	if not _air and not _rail(ahead):
		for turn: int in [1, 3]:
			if _rail(_cell + Tiles.DIRS[(dir + turn) % 4]):
				dir = (dir + turn) % 4
				ahead = _cell + Tiles.DIRS[dir]
				break
	var h := level.terrain.height_at((ahead.x + 0.5) * Tiles.CELL, (ahead.y + 0.5) * Tiles.CELL)
	if h > world_pos.z + 8.0 or level.blocked_at((ahead.x + 0.5) * Tiles.CELL, (ahead.y + 0.5) * Tiles.CELL, world_pos.z, 14.0, self):
		_crash(true)
		return false
	if not _air and not _rail(ahead) and h > world_pos.z - 5.0:
		_crash(true)          # rails ended on solid ground: a normal stop
		return false
	_cell = ahead
	return true

func _crash(alive: bool) -> void:
	_run = false
	_air = false
	vel = Vector3.ZERO
	_reset = 2.5
	level.effects.burst(world_pos + Vector3(0, 0, 8), "chip_0", 10)
	sfx("break")
	for p in riders:
		if is_instance_valid(p) and p.cart == self:
			if alive:
				p.leave_cart(Vector2(Tiles.DIRS[dir]) * 9.0, 135.0)
			else:
				p.cart = null
				p._fell()
	riders.clear()

func _draw() -> void:
	if _reset > 0.0:
		return
	draw_shadow()
	spr("cart_x" if dir % 2 == 1 else "cart_y", Vector2(0, int(_t * 18.0) % 2 if _run and not _air else 0))
