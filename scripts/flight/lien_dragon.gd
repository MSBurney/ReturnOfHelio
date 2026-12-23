class_name LienDragon
extends RefCounted

## Lien in her dragon form: a head, and a long body that follows wherever the head went.
## Used by the flying levels and by the story scenes. Ground units are world x and y.

const COILS: Array[int] = [0, 1, 1, 2, 2, 3, 3, 4, 5]     ## body sprites from the neck to the tail
const GAP := 0.62                                          ## between two of them
const LEGS := {1: 0.0, 6: 2.2}                             ## coil -> where in the paddling it starts

var _body: Array[Vector2] = []
var _was := Vector2.INF
var time := 0.0

## Call every frame with the head's place. stream: which way the wind carries the body, units per second.
func follow(head: Vector2, stream: Vector2, delta: float) -> void:
	time += delta
	if _body.is_empty() or head.distance_to(_was) > 6.0:
		straighten(head, stream)
	_was = head
	var before := head
	for i in _body.size():
		var p := _body[i] + stream * delta
		var gap := GAP * (1.35 if i == 0 else 1.0)
		var off := p - before
		_body[i] = before + (off.normalized() if off.length_squared() > 0.0001 else stream.normalized()) * gap
		before = _body[i]

func straighten(head: Vector2, stream: Vector2) -> void:
	_body.clear()
	for i in COILS.size() + 1:
		_body.append(head + stream.normalized() * GAP * (i + 1.35))
	_was = head

## at: the head in world space, drawn at the canvas item's origin. plain: for menus, without the world's shader.
func draw(ci: CanvasItem, at: Vector3, dir: int, fx: int = 0, opacity: float = 1.0, blink: bool = false, plain: bool = false) -> void:
	var out: Array = [[0.4, "lien_%s_%d" % ["blink" if blink or fmod(time, 3.1) > 2.95 else "head", dir], Vector2(0, -2), 0.0]]
	var before := _was
	for i in _body.size():
		var off := _body[i] - _was
		var wave := sin(time * 7.0 - i * 0.75) * 1.6
		var to := Puppet.facing(before - _body[i])
		var p := IsoUtils.world_to_screen(Vector3(off.x, off.y, wave))
		var d := off.x + off.y
		out.append([d, ("lien_coil%d_%d" % [COILS[i], to]) if i < COILS.size() else "lien_tip_%d" % to, p, d])
		if LEGS.has(i):
			for side in [-1.0, 1.0]:
				var s := Puppet.to_screen(Vector3(side * 4.0, sin(time * 9.0 + LEGS[i] + side) * 1.8, -2.0), to)
				out.append([d + s.z * 0.06, "lien_leg_%d" % to, p + Vector2(s.x, s.y), d])
		before = _body[i]
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for o: Array in out:
		Sprites.draw(ci, o[1], (o[2] as Vector2).round(), Color.WHITE if plain else Sprites.ctx(at.z, at.x + at.y + o[3], fx, opacity))
