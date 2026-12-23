class_name Buzzlebub
extends FlightFoe

## Tempura's spy, a fat fly with a trumpet for a tongue. Loud, vain, and gone the moment it gets serious.

enum S { ENTER, SWAY, BLOW, AIM, RUSH, BACK, CALL, FLEE }

const FULL := 75

var s := S.ENTER
var _wait := 0.0
var _turn := 0
var _mark := 0.0

func _init() -> void:
	super()
	kind = "boss"
	hp = FULL
	radius = 3.0
	worth = 3000
	shadow = "shadow_xl"
	spot = Vector2(6, 40)

func angry() -> bool:
	return hp < FULL * 0.5

func can_be_hit() -> bool:
	return s != S.ENTER and s != S.FLEE

func hit(amount: int, by: FlightHero = null) -> void:
	if not can_be_hit():
		return
	var was_angry := angry()
	hp -= amount
	_flash = 0.07
	AudioManager.play_sfx("hit", -12.0)
	if by and randf() < 0.05:
		flight.drop("orb_water", spot)
	if hp <= 0:
		hp = 0
		_go(S.FLEE)
		flight.boss_beaten(by)
	elif angry() and not was_angry:
		AudioManager.play_sfx("boss_hit")
		flight.talk([["bub", "OW! Do you know who I AM?"]])
		flight.drop("heart", spot)
		flight.drop("orb_power", spot + Vector2(2, 0))

func _go(to: S) -> void:
	s = to
	_wait = 0.0

func tick(delta: float) -> void:
	_t += delta
	_wait += delta
	_flash = maxf(_flash - delta, 0.0)
	var hurry := 1.35 if angry() else 1.0
	var home_at := Vector2(sin(_t * 0.9 * hurry) * 8.0, 14.0 + sin(_t * 1.7) * 1.5)
	var h := flight.nearest_hero(spot)
	if h and s != S.RUSH and s != S.FLEE:
		_face = _face.lerp((h.spot - spot).normalized(), minf(delta * 5.0, 1.0))
	match s:
		S.ENTER:
			spot = spot.lerp(home_at, 1.0 - exp(-1.6 * delta))
			if _wait > 2.6:
				_go(S.SWAY)
		S.SWAY, S.BLOW, S.CALL:
			spot = spot.lerp(home_at, 1.0 - exp(-2.5 * delta))
			if s == S.SWAY and _wait > 1.5 / hurry:
				_go([S.BLOW, S.AIM, S.BLOW, S.CALL][_turn % 4])
				_turn += 1
				_shot = 0
			elif s == S.BLOW:
				_blow(hurry)
			elif s == S.CALL and _wait > 0.5:
				flight.spawn_wave({"foe": "imp", "n": 4 if angry() else 3, "path": "cross", "u": 22.0 if _turn % 8 < 4 else -22.0, "v": 13.0, "gap": 0.35, "drop": "orb_water"})
				AudioManager.play_sfx("tongue")
				_go(S.SWAY)
		S.AIM:                                 # the marked line is where the rush will go
			if h and _wait < 0.65:
				_mark = move_toward(_mark, h.spot.x, 22.0 * delta)
			spot = spot.lerp(Vector2(_mark, 17.0), 1.0 - exp(-7.0 * delta))
			_face = Vector2(0, -1)
			if _wait > 1.15:
				_go(S.RUSH)
				AudioManager.play_sfx("boost")
		S.RUSH:
			spot.y -= 38.0 * delta
			_face = Vector2(0, -1)
			if spot.y < -34.0:
				spot = Vector2(_mark, 40.0)
				_go(S.BACK)
		S.BACK:
			spot = spot.lerp(home_at, 1.0 - exp(-2.2 * delta))
			if _wait > 1.6:
				_go(S.SWAY)
		S.FLEE:
			_face = Vector2(0.5, 1.0).normalized()
			if _wait < 0.9:
				spot.x += sin(_t * 50.0) * 0.25
				if int(_wait * 12.0) != int((_wait - delta) * 12.0):
					flight.effects.burst(flight.to_world(spot + Vector2(randf_range(-2, 2), randf_range(-2, 2)), randf_range(-8, 14)), "chip_2", 3)
			else:
				spot += Vector2(9, 32) * delta
			if spot.y > 42.0:
				leave()
	if s != S.FLEE and s != S.ENTER:
		for q in flight.heroes:
			if not q.is_down() and not q.led and near(q, 3.0):
				q.hurt()
	if s == S.SWAY and h:
		_mark = spot.x
	fx = Sprites.Fx.FLASH if _flash > 0.0 else 0
	sync()

## Fans of slow shots with gaps wide enough to slip through; more of them once it is angry.
func _blow(hurry: float) -> void:
	var volleys := 3 if angry() else 2
	if _shot < volleys and _wait > 0.45 + _shot * 0.62 / hurry:
		_shot += 1
		AudioManager.play_sfx("wind", -4.0)
		var n := 5 if angry() else 3
		for i in n:
			var a := (i - (n - 1) * 0.5) * 0.42 + (0.21 if _shot % 2 == 0 else 0.0)
			flight.shoot(spot + Vector2(0, -3), Vector2(0, -1).rotated(a))
	elif _shot >= volleys and _wait > 1.0 + volleys * 0.62 / hurry:
		_go(S.SWAY)

func _draw() -> void:
	draw_shadow()
	if s == S.AIM and int(_t * 12.0) % 2 == 0:
		for i in range(2, 16):
			var w := flight.to_world(spot - Vector2(0, i * 2.4), 0.0)
			Sprites.draw(self, "mark_bad", Flight.to_screen(Vector2(0, -i * 2.4)).round(), Sprites.ctx(w.z, w.x + w.y))
	var flap := int(_t * 20.0) % 2
	var blow := s == S.BLOW or s == S.CALL
	_puppet.clear()
	_puppet.add("bub_open" if blow and int(_t * 9.0) % 2 == 0 else "bub", Vector3(sin(_t * 60.0) if s == S.AIM else 0.0, 0, sin(_t * 3.0) * 1.5))
	_puppet.add("bub_wingl%d" % flap, Vector3(-5, -2, 9))
	_puppet.add("bub_wingr%d" % flap, Vector3(5, -2, 9))
	_puppet.draw(self, Puppet.facing(Vector2(_face.x, -_face.y)), ctx())
	if s == S.FLEE:
		for i in 4:
			var a := _t * 6.0 + TAU * i / 4.0
			spr("dizzy", Vector2(cos(a) * 20.0, -26.0 + sin(a) * 6.0))
