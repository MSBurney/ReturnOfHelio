class_name Effects
extends Node2D

## All short-lived particles, drawn by a single node.

class P:
	var pos: Vector3
	var vel: Vector3
	var age := 0.0
	var life := 0.4
	var frames: Array
	var gravity := 0.0

var _list: Array[P] = []

func _init() -> void:
	material = Sprites.material()
	z_index = 4050

func clear() -> void:
	_list.clear()
	queue_redraw()

func spawn(pos: Vector3, vel: Vector3, frames: Array, life: float, gravity: float = 0.0) -> void:
	if _list.size() > 260:
		_list.pop_front()
	var p := P.new()
	p.pos = pos
	p.vel = vel
	p.frames = frames
	p.life = life
	p.gravity = gravity
	_list.append(p)

func puff(pos: Vector3, count: int = 5, speed: float = 3.0) -> void:
	for i in count:
		var a := TAU * i / count + randf() * 0.6
		spawn(pos + Vector3(0, 0, 2), Vector3(cos(a) * speed, sin(a) * speed, 14.0 + randf() * 12.0), ["puff_0", "puff_1", "puff_2", "puff_3"], 0.3 + randf() * 0.15)

func burst(pos: Vector3, chip: String = "chip_0", count: int = 8) -> void:
	spawn(pos, Vector3.ZERO, ["burst_0", "burst_1", "burst_2", "burst_3"], 0.24)
	chips(pos, chip, count)

func chips(pos: Vector3, chip: String, count: int = 8, speed: float = 6.0) -> void:
	for i in count:
		var a := TAU * i / count + randf() * 0.5
		spawn(pos, Vector3(cos(a) * speed, sin(a) * speed, 60.0 + randf() * 70.0), [chip], 0.55, 330.0)

func sparkle(pos: Vector3, count: int = 6, spread: float = 1.0) -> void:
	for i in count:
		spawn(pos + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-4, 8)), Vector3(0, 0, randf_range(8, 26)), ["spark_2", "spark_0", "spark_1", "spark_2"], 0.3 + randf() * 0.3)

func splash(pos: Vector3) -> void:
	spawn(pos, Vector3.ZERO, ["ring"], 0.3)
	chips(pos, "chip_4", 9, 3.5)

func tick(delta: float) -> void:
	if _list.is_empty():
		return
	for i in range(_list.size() - 1, -1, -1):
		var p := _list[i]
		p.age += delta
		p.vel.z -= p.gravity * delta
		p.pos += p.vel * delta
		if p.age >= p.life:
			_list.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for p in _list:
		var f := mini(int(p.age / p.life * p.frames.size()), p.frames.size() - 1)
		Sprites.draw(self, p.frames[f], IsoUtils.world_to_screen(p.pos).round(), Sprites.ctx(p.pos.z + 4.0, p.pos.x + p.pos.y + 1.0))
