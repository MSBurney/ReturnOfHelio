class_name CoopBand
extends Node2D

## The elastic band between two players: a string of beads that sags when slack, tightens and
## reddens when stretched, and flashes once it is wound up for a slingshot.

const BEADS := 13

class Bead extends Entity:
	var look := 0
	var small := false
	func _draw() -> void:
		Sprites.draw(self, "band_s%d" % look if small else "band_%d" % look, Vector2.ZERO, ctx())

var _beads: Array[Bead] = []
var _t := 0.0

func _ready() -> void:
	for i in BEADS:
		var b := Bead.new()
		b.fx = Sprites.Fx.MARK            # like landing marks, dotted when behind a wall
		b.small = i % 2 == 0
		add_child(b)
		_beads.append(b)
	visible = false

func slack() -> void:
	visible = false

func stretch(level: Level, a: Player, b: Player, d: float, charge: float) -> void:
	visible = d > 1.2 and d < Level.TETHER_MAX * 2.2
	if not visible:
		return
	_t += 1.0 / 60.0
	var from := a.world_pos + Vector3(0, 0, 7)
	var to := b.world_pos + Vector3(0, 0, 7)
	var pull := clampf((d - Level.TETHER_REST) / (Level.SLING_STRETCH - Level.TETHER_REST), 0.0, 1.0)
	var sag := maxf(Level.TETHER_REST - d, 0.0) * 1.1
	var side := Vector2(a.world_pos.y - b.world_pos.y, b.world_pos.x - a.world_pos.x).normalized()
	for i in BEADS:
		var k := (i + 1.0) / (BEADS + 1.0)
		var p := from.lerp(to, k)
		var bow := sin(k * PI)
		p.z -= bow * sag
		if charge > 0.0:                  # trembles as it winds up
			var w := sin(_t * 70.0 + i) * bow * charge * 0.12
			p += Vector3(side.x, side.y, 0) * w
		var ground := level.terrain.height_at(p.x, p.y)
		if ground < p.z + 7.0:
			p.z = maxf(p.z, ground + 2.0)
		_beads[i].world_pos = p
		_beads[i].look = (3 if int(_t * 16.0) % 2 == 0 else 0) if charge >= 1.0 else roundi(pull * 2.0)
		_beads[i].sync()
