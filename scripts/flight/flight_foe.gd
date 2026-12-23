class_name FlightFoe
extends Flyer

## Tempura's flying demons, the cannons of his fort, and mines. How each one moves is its "path":
##   line    straight at the heroes           sine    the same, weaving
##   cross   sweeps past from the side        hover   stops in front, shoots, leaves
##   dive    a fly that waits, then rushes at the nearest hero

const KINDS := {
	"imp": {"hp": 1, "radius": 1.5, "score": 100},
	"fly": {"hp": 2, "radius": 1.5, "score": 200},
	"cannon": {"hp": 4, "radius": 1.6, "score": 300},
	"mine": {"hp": 3, "radius": 1.5, "score": 50},
}

var kind := "imp"
var path := "line"
var start := Vector2.ZERO
var hold := 12.0                ## how far ahead a hovering one stops
var shoots := true
var wave := -1                  ## its group; see Flight.wave_down
var hp := 1
var worth := 100
var _t := 0.0
var _shot := 0
var _flash := 0.0
var _face := Vector2(0, -1)
var _rush := Vector2.ZERO
var _puppet := Puppet.new()

func dress(what: String) -> void:
	kind = what
	var k: Dictionary = KINDS[what]
	hp = k["hp"]
	radius = k["radius"]
	worth = k["score"]
	grounded = what == "cannon" or what == "mine"
	shadow = "" if what == "cannon" else "shadow_m"

func can_be_hit() -> bool:
	return spot.y < 27.0

func hit(amount: int, by: FlightHero = null) -> void:
	hp -= amount
	_flash = 0.09
	if hp > 0:
		AudioManager.play_sfx("hit", -10.0)
		return
	leave()
	flight.effects.burst(world(), "chip_2" if grounded else "chip_1", 7)
	AudioManager.play_sfx("blast" if kind == "mine" else "enemy_die", -5.0)
	if kind == "mine":
		flight.blast(spot, 5.0, by)
	flight.foe_down(self, by)

func tick(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	match kind:
		"cannon": _cannon(delta)
		"mine": spot.y -= flight.pace * delta
		_: _fly(delta)
	if spot.y < -32.0 or absf(spot.x) > 34.0 or (_t > 1.0 and spot.y > 44.0):
		leave()
	for h in flight.heroes:
		if not h.is_down() and not h.led and near(h, radius * 0.75 + h.radius * 0.7):
			h.hurt()
	fx = Sprites.Fx.FLASH if _flash > 0.0 else 0
	sync()

func _fly(delta: float) -> void:
	var was := spot
	match path:
		"line":
			spot.y -= 11.0 * delta
		"sine":
			spot.y -= 10.0 * delta
			spot.x = start.x + sin(_t * 2.3) * 4.5
		"cross":
			spot += Vector2(-signf(start.x) * 13.0, -4.5) * delta
		"hover":
			if _t < 5.0:
				spot = spot.lerp(Vector2(start.x + sin(_t * 1.7) * 1.6, hold), 1.0 - exp(-2.4 * delta))
				if _t > 1.7 + _shot * 1.3 and _shot < 3:
					_shot += 1
					_shoot_at_hero()
			else:
				spot += Vector2(signf(start.x + 0.01) * 6.0, 15.0) * delta
		"dive":
			if _t < 2.1:
				spot = spot.lerp(Vector2(start.x, hold), 1.0 - exp(-3.0 * delta))
				var h := flight.nearest_hero(spot)
				if h:
					_face = (h.spot - spot).normalized()
				if _t > 1.5 and _t - delta <= 1.5:
					flight.effects.sparkle(world(), 5, 0.6)
					AudioManager.play_sfx("alert", -8.0)
			else:
				if _rush == Vector2.ZERO:
					_rush = _face * 25.0
				spot += _rush * delta
	if path in ["line", "sine", "cross"]:
		_face = (spot - was).normalized()
		if shoots and _shot == 0 and spot.y < 19.0 and spot.y > 2.0 and absf(spot.x) < 14.0:
			_shot = 1
			_shoot_at_hero()
	elif path == "hover":
		var h := flight.nearest_hero(spot)
		if h:
			_face = (h.spot - spot).normalized()

func _cannon(delta: float) -> void:
	spot.y -= flight.pace * delta
	var h := flight.nearest_hero(spot)
	if h:
		_face = (h.spot - spot).normalized()
	if spot.y < 24.0 and spot.y > 3.0 and _t > 1.2 + _shot * 2.2 and h and h.spot.y < spot.y - 2.0:
		_t = maxf(_t, 1.2 + _shot * 2.2)
		_shot += 1
		_shoot_at_hero()

func _shoot_at_hero() -> void:
	var h := flight.nearest_hero(spot)
	if h and spot.distance_to(h.spot) > 5.0:
		flight.shoot(spot, (h.spot - spot).normalized())

func _draw() -> void:
	if shadow != "":
		draw_shadow()
	var dir := Puppet.facing(Vector2(_face.x, -_face.y))
	var flap := int(_t * 14.0) % 2
	match kind:
		"cannon":
			spr("cannon_%d" % dir)
			return
		"mine":
			spr("mine", Vector2(0, 9 + roundf(sin(_t * 2.0) * 1.5)))
			return
		"imp":
			_puppet.clear()
			_puppet.add("imp_blink" if fmod(_t, 2.3) > 2.15 else "imp", Vector3.ZERO)
			_puppet.add("imp_wingl%d" % flap, Vector3(-4, -3, 1))
			_puppet.add("imp_wingr%d" % flap, Vector3(4, -3, 1))
		"fly":
			var shake := sin(_t * 60.0) if path == "dive" and _t > 1.5 and _t < 2.1 else 0.0
			_puppet.clear()
			_puppet.add("buzzfly", Vector3(shake, 0, 0))
			_puppet.add("buzz_wingl%d" % flap, Vector3(-3 + shake, -1, 5))
			_puppet.add("buzz_wingr%d" % flap, Vector3(3 + shake, -1, 5))
	_puppet.draw(self, dir, ctx())
