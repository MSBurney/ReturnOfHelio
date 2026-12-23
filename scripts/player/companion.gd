class_name Companion
extends Entity

## Lien, once she has been freed: a small ball of light that keeps near player one in the levels and
## on the world map. She cannot be hurt and never gets in the way. Form orbs are her doing, so she
## flies ahead to the ones nearby.

const SPEED := 6.0
const CURIOUS := 9.0               ## how close a form orb has to be, world units

var _t := 0.0
var _joy := 0.0                    ## seconds left of whirling around

func _init() -> void:
	super._init()
	reveal = Sprites.Reveal.GIMMICK

func jump_to(p: Vector3) -> void:
	world_pos = p + Vector3(0, 0, 24)
	sync()

func cheer() -> void:
	_joy = 1.2

## goal: the feet of whoever she follows. orb: something interesting nearby, or null.
func follow(goal: Vector3, face: Vector2, delta: float, orb: Entity = null) -> void:
	_t += delta
	_joy = maxf(_joy - delta, 0.0)
	var back := face.normalized().rotated(PI * 0.75) * 1.7
	var to := goal + Vector3(back.x, back.y, 24.0 + sin(_t * 2.4) * 3.0)
	if orb:
		var a := Vector2.from_angle(_t * 4.0) * 1.1
		to = orb.world_pos + Vector3(a.x, a.y, 26.0 + sin(_t * 5.0) * 3.0)
	if _joy > 0.0:
		var a := Vector2.from_angle(_t * 11.0) * 1.6
		to = goal + Vector3(a.x, a.y, 14.0 + (1.2 - _joy) * 18.0)
	if world_pos.distance_to(to) > 260.0:
		jump_to(goal)
	world_pos = world_pos.lerp(to, clampf(delta * (SPEED if _joy <= 0.0 else 14.0), 0.0, 1.0))
	sync()

func _draw() -> void:
	spr("lien_%d" % (int(_t * 8.0) % 4))
