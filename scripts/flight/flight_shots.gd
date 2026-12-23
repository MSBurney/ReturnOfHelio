class_name FlightShots
extends Node2D

## Every shot in the air, ours and theirs, handled and drawn by one node.

class Bolt:
	var at: Vector2
	var way: Vector2            ## units per second
	var look := ""
	var hero: FlightHero = null ## who fired it; null for enemies
	var aim: Flyer = null
	var age := 0.0
	var gone := false

var flight: Flight
var list: Array[Bolt] = []

func _init() -> void:
	material = Sprites.material()
	z_index = 4040

func fire(at: Vector2, way: Vector2, look: String, hero: FlightHero = null, aim: Flyer = null) -> void:
	if list.size() > 240:
		return
	var s := Bolt.new()
	s.at = at
	s.way = way
	s.look = look
	s.hero = hero
	s.aim = aim
	list.append(s)

## Enemy shots vanish; each one leaves a little sparkle.
func clear_foes() -> int:
	var n := 0
	for s in list:
		if s.hero == null and not s.gone:
			flight.effects.sparkle(flight.to_world(s.at, 0.0), 2, 0.3)
			s.gone = true
			n += 1
	return n

func tick(delta: float) -> void:
	for i in list.size():            # a hit can fire new shots or wash others away, so nothing is removed in here
		var s := list[i]
		if s.gone:
			continue
		s.age += delta
		if s.hero and is_instance_valid(s.aim) and not s.aim.gone and s.aim.spot.y > s.at.y:
			s.at.x = move_toward(s.at.x, s.aim.spot.x, 9.0 * delta)        # leans towards the target
		s.at += s.way * delta
		if s.age > 9.0 or absf(s.at.x) > 32.0 or s.at.y > 36.0 or s.at.y < -34.0 or _lands(s):
			s.gone = true
	list = list.filter(func(s: Bolt) -> bool: return not s.gone)
	queue_redraw()

func _lands(s: Bolt) -> bool:
	if flight.is_wall(s.at):
		flight.effects.spawn(flight.to_world(s.at, 0.0), Vector3.ZERO, ["puff_1", "puff_2", "puff_3"], 0.2)
		return true
	if s.hero:
		for f in flight.foes:
			if not f.gone and f.can_be_hit() and f.spot.distance_squared_to(s.at) < (f.radius + 0.9) * (f.radius + 0.9):
				f.hit(1, s.hero)
				return true
		return false
	for h in flight.heroes:
		if not h.is_down() and not h.led and h.safe <= 0.0 and h.spot.distance_squared_to(s.at) < (h.radius + 0.25) * (h.radius + 0.25):
			h.hurt()
			return true
	return false

func _draw() -> void:
	for s in list:
		if s.gone:
			continue
		var w := flight.to_world(s.at, 0.0)
		var n := "%s%d" % [s.look, int(s.age * 12.0) % 2]
		if s.look == "shot_water":
			n += "_%d" % Puppet.facing(Vector2(s.way.x, -s.way.y))
		Sprites.draw(self, n, flight.on_canvas(s.at, 0.0), Sprites.ctx(w.z, w.x + w.y))
