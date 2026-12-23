class_name DragonPose
extends HeroPose

## Poses the four dragons of Anigi's army. "who" is one of KINDS. They stand on their own legs, wings
## or coils rather than like the heroes, so each kind places its parts itself.

const KINDS: Array[String] = ["fire", "ice", "stone", "wind"]

## The right pose for a look written as [name, form] in TacticsBoard.CLASSES.
static func create(look: Array) -> HeroPose:
	var p: HeroPose = DragonPose.new() if look[0] in KINDS else HeroPose.new()
	p.who = look[0]
	p.form = look[1]
	return p

func draw(ci: CanvasItem, anim: String, dir: int, color: Color, speed: float = 0.0, origin: Vector2 = Vector2.ZERO, squash: Vector2 = Vector2.ONE) -> void:
	var walk := clampf(speed, 0.0, 1.0) if anim == "walk" else 0.0
	var air := anim in ["jump", "fall", "double_jump"]
	var up := sin(time * 3.0) * 0.6
	if anim == "cheer":
		up = absf(sin(time * 7.0)) * 5.0
	var lunge := maxf(punch[0], punch[1])
	puppet.clear()
	match who:
		"fire": _biped(9.5, 21.0, walk, air, up, lunge, 8.0)
		"ice": _biped(9.0, 21.5, walk, air, up, lunge, 7.0)
		"stone": _boulder(walk, air, up, lunge)
		"wind": _serpent(walk, up, lunge)
	puppet.draw(ci, dir, color, origin, squash)

func _part(n: String) -> String:
	return "drake_%s_%s" % [who, n]

func _face() -> String:
	return _part("blink" if fmod(time + 0.7, 3.4) > 3.25 else "head")

func _flap(fast: bool) -> int:
	return int(time * (9.0 if fast else 2.6)) % 2

## Fire and ice: upright on two legs, a curved neck, wings on the back or in place of arms.
func _biped(belly: float, brow: float, walk: float, air: bool, up: float, lunge: float, reach: float) -> void:
	for i in 2:
		var ph := stride + PI * i
		var foot := Vector3(-3.6 if i == 0 else 3.6, sin(ph) * 4.6 * walk, 2.0 + maxf(cos(ph), 0.0) * 3.6 * walk)
		if air:
			foot = Vector3(foot.x, -3.0, 4.0)
		puppet.add(_part("foot"), foot + Vector3(0, 0, maxf(up - 1.0, 0.0)))
	var body := Vector3(0, lunge * 3.0, belly + up * 0.6)
	var head := Vector3(0, 6.0 + lunge * reach, brow + up - lunge * 4.0)
	puppet.add(_part("body"), body)
	for i in 3:
		var k := (i + 1) / 4.0
		var at := (body + Vector3(0, 1.0, 4.5)).lerp(head + Vector3(0, -2.5, -3.0), k)
		puppet.add(_part("neck"), at + Vector3(0, -sin(k * PI) * 1.8, 0), false, 0.3)
	puppet.add(_face(), head, true, 1.0)
	var beat := _flap(air or walk > 0.0 or lunge > 0.2)
	puppet.add(_part("wingl%d" % beat), body + Vector3(-3.4, -2.6, 4.6))
	puppet.add(_part("wingr%d" % beat), body + Vector3(3.4, -2.6, 4.6))
	_tail(body + Vector3(0, -4.4, -3.4), 3, 3.3, 1.2)

## Stone: low and wide, the head just looks out from under the shell.
func _boulder(walk: float, air: bool, up: float, lunge: float) -> void:
	for i in 4:
		var ph := stride * 0.7 + PI * (i % 3 % 2)
		var foot := Vector3(-6.6 if i % 2 == 0 else 6.6, (5.6 if i < 2 else -6.0) + sin(ph) * 2.6 * walk, 2.6 + maxf(cos(ph), 0.0) * 2.2 * walk)
		if air:
			foot.z = 3.6
		puppet.add(_part("foot"), foot + Vector3(0, 0, maxf(up - 1.0, 0.0) * 0.6), true, -0.5)
	puppet.add(_part("body"), Vector3(0, -0.5, 8.0 + up * 0.5))
	puppet.add(_face(), Vector3(0, 11.0 + lunge * 6.0, 8.6 + up * 0.8 + lunge * 2.0), true, 1.0)
	_tail(Vector3(0, -10.5, 5.0 + up * 0.5), 2, 2.8, -0.8)

## Wind: hangs in the air in an S, small wings behind the head.
func _serpent(walk: float, up: float, lunge: float) -> void:
	var lift := 4.0 + up * 1.4
	var head := Vector3(0, 5.0 + lunge * 9.0 + walk * 3.0, 22.0 + lift - lunge * 5.0)
	var spine: Array[Vector3] = [Vector3(0, 1.6, 16.5), Vector3(0, -1.2, 12.0), Vector3(0, -1.6, 7.4), Vector3(0, 1.2, 3.6), Vector3(0, -3.0, 1.2), Vector3(0, -7.0, 1.6)]
	for i in 6:
		var wave := Vector3(sin(time * 4.0 - i * 0.9) * (0.5 + i * 0.45), 0, 0)
		var at := spine[i] + wave + Vector3(0, -walk * i * 1.1, lift)
		if i == 0:
			at.y += lunge * 3.0
			var beat := _flap(true)
			puppet.add(_part("wingl%d" % beat), at + Vector3(-2.4, -2.2, 1.0))
			puppet.add(_part("wingr%d" % beat), at + Vector3(2.4, -2.2, 1.0))
		puppet.add(_part("coil%d" % i), at, true, 0.2)
		if i == 5:
			puppet.add(_part("tip0"), at + Vector3(wave.x * 0.4, -3.4, 0.4))
	puppet.add(_face(), head, true, 1.0)

func _tail(root: Vector3, beads: int, step: float, curl: float) -> void:
	var at := root
	for i in beads:
		var sway := sin(time * 3.6 - i * 0.7) * (0.5 + i * 0.7)
		at = root + Vector3(sway, -step * i, curl * i * i * 0.7)
		puppet.add(_part("tail%d" % i), at, false)
	if who == "fire":
		puppet.add(_part("tip%d" % (int(time * 8.0) % 2)), at + Vector3(0, -1.6, 2.6), false, 0.4)
	elif who == "ice":
		puppet.add(_part("tip0"), at + Vector3(0, -1.8, 2.6), false, 0.4)
