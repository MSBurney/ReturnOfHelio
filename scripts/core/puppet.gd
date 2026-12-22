class_name Puppet
extends RefCounted

## Rayman-style character: loose body parts posed in 3D around the character and drawn back to front.
## Part positions are (right, forward, up) in pixels, so one pose works for all eight facings.

const YAW: Array[Vector2] = [
	Vector2(0, 1), Vector2(0.7071, 0.7071), Vector2(1, 0), Vector2(0.7071, -0.7071),
	Vector2(0, -1), Vector2(-0.7071, -0.7071), Vector2(-1, 0), Vector2(-0.7071, 0.7071),
]

var _parts: Array = []

func clear() -> void:
	_parts.clear()

## turns: the sprite exists in eight directions as name_0 .. name_7. order nudges the layering.
func add(n: String, pos: Vector3, turns: bool = true, order: float = 0.0, scale: Vector2 = Vector2.ONE) -> void:
	_parts.append([n, pos, turns, order, scale])

## Facing index 0..7 (0 = toward the camera, 2 = screen right) for a direction in world units.
static func facing(world_dir: Vector2) -> int:
	if world_dir.length_squared() < 0.0001:
		return 0
	return posmod(roundi(atan2(world_dir.x - world_dir.y, world_dir.x + world_dir.y) / (PI / 4.0)), 8)

static func to_screen(p: Vector3, dir: int) -> Vector3:
	var f := YAW[dir]
	var gx := p.x * -f.y + p.y * f.x
	var gy := p.x * f.x + p.y * f.y
	return Vector3(gx, gy * 0.5 - p.z * 0.9, gy)

func draw(ci: CanvasItem, dir: int, color: Color, origin: Vector2 = Vector2.ZERO, squash: Vector2 = Vector2.ONE) -> void:
	var out: Array = []
	for p: Array in _parts:
		var s := to_screen(p[1], dir)
		out.append([s.z + (p[1] as Vector3).z * 0.3 + p[3], p[0] + ("_%d" % dir if p[2] else ""), Vector2(s.x, s.y) * squash, p[4]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for o: Array in out:
		Sprites.draw(ci, o[1], (origin + o[2]).round(), color, squash * (o[3] as Vector2))
