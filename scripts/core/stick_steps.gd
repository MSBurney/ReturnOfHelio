class_name StickSteps
extends RefCounted

## Turns an analogue stick into single menu steps: one step per push, then slow repeats while held.
## A push only counts once the stick is well past the centre, and it has to come most of the way back
## before it counts again, so a resting or wobbling thumb never moves anything.

const PUSH := 0.6          ## how far the stick has to go to count as a push
const LET_GO := 0.3        ## how far back it has to come before the next push
const FIRST := 0.45        ## seconds held before it starts repeating
const AGAIN := 0.22        ## seconds between repeats

var _dir := Vector2i.ZERO
var _wait := 0.0

## Left stick of whichever pad is being used.
static func pad() -> Vector2:
	var best := Vector2.ZERO
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		pads = [0]
	for d in pads:
		var v := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if v.length() > best.length():
			best = v
	return best

## Call when a screen opens, so a stick that is already held does not move the new cursor.
func hold(raw: Vector2) -> void:
	_dir = _read(raw)
	_wait = FIRST

## Steps to take this frame, usually zero. Only ever moves along one axis at a time.
func step(raw: Vector2, delta: float) -> Vector2i:
	var d := _read(raw)
	if d != _dir:
		_dir = d
		_wait = FIRST
		return d
	if d == Vector2i.ZERO:
		return d
	_wait -= delta
	if _wait > 0.0:
		return Vector2i.ZERO
	_wait = AGAIN
	return d

func _read(raw: Vector2) -> Vector2i:
	# Stay with the current direction until the stick is let go, so diagonals do not flicker.
	if _dir != Vector2i.ZERO and raw.dot(Vector2(_dir)) > LET_GO:
		var across := absf(raw.dot(Vector2(_dir.y, _dir.x)))
		if across < PUSH or across < raw.dot(Vector2(_dir)) + 0.2:
			return _dir
	if maxf(absf(raw.x), absf(raw.y)) < PUSH:
		return Vector2i.ZERO
	return Vector2i(int(signf(raw.x)), 0) if absf(raw.x) > absf(raw.y) else Vector2i(0, int(signf(raw.y)))
