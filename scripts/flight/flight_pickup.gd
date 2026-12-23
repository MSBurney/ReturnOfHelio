class_name FlightPickup
extends Flyer

## Coins and orbs. Like everything worth having, they fly to a hero who comes anywhere near.

const MAGNET := 8.0

var kind := "coin"              ## coin, heart, orb_water (fills the wave gauge), orb_power (more shots)
var _t := 0.0
var _pull := 0.0

func _init() -> void:
	super()
	shadow = "shadow_s"

func tick(delta: float) -> void:
	_t += delta
	var best: FlightHero = null
	for h in flight.heroes:
		if not h.is_down() and not h.led and near(h, MAGNET) and (best == null or near(h, spot.distance_to(best.spot))):
			best = h
	if best:
		_pull = minf(_pull + delta * 90.0, 46.0)
		spot = spot.move_toward(best.spot, _pull * delta)
		if near(best, 1.3):
			_take(best)
	else:
		_pull = 0.0
		spot.y -= flight.pace * delta
	if spot.y < -32.0:
		leave()
	sync()

func _take(h: FlightHero) -> void:
	leave()
	flight.effects.sparkle(world(), 4, 0.5)
	match kind:
		"coin":
			flight.coins += 1
			h.charge(2.0)
			AudioManager.play_sfx("coin", -6.0)
		"heart":
			if h.hp < h.max_hp:
				h.hp += 1
			else:
				flight.score += 500
			AudioManager.play_sfx("heart")
		"orb_water":
			h.charge(25.0)
			AudioManager.play_sfx("splash", -4.0)
		"orb_power":
			if h.power < 3:
				h.power += 1
				flight.hud.note("SHOTS UP!")
			else:
				flight.score += 500
			AudioManager.play_sfx("powerup")

func _draw() -> void:
	draw_shadow()
	var bob := Vector2(0, roundf(sin(_t * 4.0) * 2.0))
	spr("coin_%d" % (int(_t * 9.0) % 6) if kind == "coin" else kind, bob)
