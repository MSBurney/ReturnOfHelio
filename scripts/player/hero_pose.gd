class_name HeroPose
extends RefCounted

## Poses Helio, Anigi, the secret character, and the angels and demons of the tactical battles.
## Shared by gameplay, menus, the story scenes and the world map.

## Which optional parts each character has; everyone has a head, body, feet and hands.
## They come as "front" sprites only (tail beads) or in eight directions (the rest).
const WINGED: Array[String] = ["helio", "guardian", "archangel", "cherub"]
const TAILED: Array[String] = ["helio", "wrath", "sloth"]
const ARMED: Array[String] = ["guardian", "archangel", "cherub", "wrath", "sloth"]     ## something in the right hand
const FISTED: Array[String] = ["helio", "anigi", "vixen"]                                  ## has a big hand for punching
const FORMS: Array[String] = ["default", "serpent", "bush", "phocid", "metal"]

var puppet := Puppet.new()
var who := "helio"
var form := "default"
var time := 0.0
var stride := 0.0
var punch: Array[float] = [0.0, 0.0]      ## 0..1 extension of each fist
var punch_reach := 40.0
var punch_at := Vector3.ZERO               ## where the fist flies (right, forward, up), or zero for straight ahead

func draw(ci: CanvasItem, anim: String, dir: int, color: Color, speed: float = 0.0, origin: Vector2 = Vector2.ZERO, squash: Vector2 = Vector2.ONE) -> void:
	var p := "%s_%s_" % [who, form]
	var t := time
	var w := stride
	var k := clampf(speed, 0.0, 1.3)
	var foot := [Vector3(-3, 0, 2), Vector3(3, 0, 2)]
	var hand := [Vector3(-7.5, 1, 8), Vector3(7.5, 1, 8)]
	var body := Vector3(0, 0, 8)
	var head := Vector3(0, 1.2, 17)
	var flap := int(t * 4.0) % 2
	var blink := fmod(t, 3.1) > 2.95
	var feet := true
	match anim:
		"idle":
			var b := sin(t * 3.2) * 0.7
			head.z += b
			body.z += b * 0.5
			hand[0].z += b
			hand[1].z += b
		"walk":
			for i in 2:
				var ph := w + PI * i
				foot[i].y = sin(ph) * 5.0 * k
				foot[i].z = 2.0 + maxf(cos(ph), 0.0) * 4.0 * k
				hand[i].y = 1.0 - sin(ph) * 5.0 * k
				hand[i].z = 8.0 + absf(sin(ph)) * 1.5
			var bob := absf(sin(w)) * 1.8 * k
			body = Vector3(0, 0.8 * k, 7.6 + bob)
			head = Vector3(0, 1.2 + 2.2 * k, 16.4 + bob * 1.1)
			flap = int(t * 9.0) % 2
		"jump":
			foot = [Vector3(-3, 1.5, 4), Vector3(3, -2, 2.5)]
			hand = [Vector3(-7, 2, 14), Vector3(7, 1, 12)]
			head.z = 18.0
			flap = int(t * 14.0) % 2
		"fall":
			foot = [Vector3(-3.4, -1, 2), Vector3(3.4, 1, 1)]
			hand = [Vector3(-8.5, 0, 13), Vector3(8.5, 0, 13)]
			head.z = 16.0
			flap = int(t * 10.0) % 2
		"double_jump":
			foot = [Vector3(-3, 0, 4.5), Vector3(3, 0, 4.5)]
			hand = [Vector3(-9, 0, 9), Vector3(9, 0, 9)]
			dir = (dir + int(t * 26.0)) % 8
			flap = int(t * 22.0) % 2
		"homing", "roll":
			foot = [Vector3(-2, 3, 6), Vector3(2, 3, 6)]
			hand = [Vector3(-4, 3, 9), Vector3(4, 3, 9)]
			body = Vector3(0, -1, 8)
			head = Vector3(0, 1, 11)
			dir = (dir + int(t * 30.0)) % 8
			flap = 0
		"dash":
			foot = [Vector3(-3, -6 + sin(t * 50.0) * 2.0, 3), Vector3(3, -6 - sin(t * 50.0) * 2.0, 3)]
			hand = [Vector3(-6.5, -5, 8), Vector3(6.5, -5, 8)]
			body = Vector3(0, 0, 7)
			head = Vector3(0, 6, 11)
			flap = 0
		"hurt":
			foot = [Vector3(-5, 3, 5), Vector3(5, 3, 4)]
			hand = [Vector3(-9, 2, 13), Vector3(9, 2, 13)]
			head = Vector3(0, -2, 16)
			blink = true
		"swim":
			feet = false
			body.z = 1.0
			head.z = 10.0 + sin(t * 5.0) * 0.8
			hand = [Vector3(-7 - sin(t * 8.0), 3 + cos(t * 8.0) * 3.0, 4), Vector3(7 + sin(t * 8.0), 3 + cos(t * 8.0) * 3.0, 4)]
			flap = 0
		"cart":
			feet = false
			body.z = 13.0
			head.z = 21.5
			hand = [Vector3(-6, 4, 15), Vector3(6, 4, 15)]
		"cheer":
			var j := absf(sin(t * 7.0)) * 5.0
			hand = [Vector3(-7, 1, 20 + j), Vector3(7, 1, 20 + j)]
			body.z += j
			head.z += j
			foot[0].z += j * 0.8
			foot[1].z += j * 0.8
			flap = int(t * 10.0) % 2
	for i in 2:
		if punch[i] > 0.0:
			var to := punch_at if punch_at != Vector3.ZERO else Vector3(0.0, punch_reach, 9.0)
			if punch[1 - i] > 0.0:               # both at once: side by side
				to.x += -4.0 if i == 0 else 4.0
			hand[i] = (hand[i] as Vector3).lerp(to, punch[i])
	var fox := who == "vixen"
	if fox:                                  # a little taller than the others
		body.z += 0.4
		head.z += 1.0
		if anim == "cheer":                  # keep those sleeves out of her face
			for i in 2:
				hand[i] += Vector3(-4.5 if i == 0 else 4.5, -1.0, 2.0)
	puppet.clear()
	if feet:
		puppet.add(p + "foot", foot[0])
		puppet.add(p + "foot", foot[1])
	puppet.add(p + "body", body)
	puppet.add(p + ("blink" if blink else "head"), head, true, 1.0)
	for i in 2:                              # a punching hand is a bigger one; the fox's sleeves have a front and a back
		puppet.add(p + ("fist" if punch[i] > 0.1 and who in FISTED else "hand"), hand[i], fox, 0.5)
	if who in WINGED:
		puppet.add(p + "wingl%d" % flap, body + Vector3(-3.0, -3.2, 3.4))
		puppet.add(p + "wingr%d" % flap, body + Vector3(3.0, -3.2, 3.4))
	if who in ARMED:
		puppet.add(p + "gear", (hand[1] as Vector3) + Vector3(0, 1.0, 0.5), true, 0.6)
	if who == "guardian":
		puppet.add(p + "shield", (hand[0] as Vector3) + Vector3(-1.0, 2.0, 0.5), true, 0.7)
	if anim == "cart":
		pass
	elif fox:                                # one big brush, drawn at three stages of its swish
		puppet.add(p + "tail%d" % clampi(roundi(sin(t * 3.4 + w * 0.5) * 1.4) + 1, 0, 2), body + Vector3(0, -3.0, -2.4), true, -1.0)
	elif who == "anigi" or who in TAILED:
		var sway := sin(t * 5.0 + w * 0.5) * 1.5
		var root := (body + Vector3(0, 0, -2.6)) if who != "anigi" else (head + Vector3(0, -3.4, 1.0))
		var drop := 0.7 if who != "anigi" else -1.8
		for i in 3:
			puppet.add(p + "tail%d" % i, root + Vector3(sway * (i + 1) * 0.5, -4.6 - i * 2.8, i * drop), false)
	puppet.draw(ci, dir, color, origin, squash)
