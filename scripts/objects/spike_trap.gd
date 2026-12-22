class_name SpikeTrap
extends Entity

const PERIOD := 2.2
var _up := false

func tick(_delta: float) -> void:
	var t := fposmod(level.time + int(prop("delay", 0)) * 0.3, PERIOD)
	var up := t > PERIOD * 0.55
	if up != _up:
		_up = up
		if up:
			sfx("spikes")
	if _up:
		for p in level.players:
			if touching(p, 1.1, -4.0, 9.0):
				p.hurt_by(1, Vector2(p.world_pos.x - world_pos.x, p.world_pos.y - world_pos.y))
	sync()

func _draw() -> void:
	var t := fposmod(level.time + int(prop("delay", 0)) * 0.3, PERIOD)
	spr("tspike_up" if _up else "tspike_down", Vector2(sin(t * 90.0), 0).round() if t > PERIOD * 0.42 and not _up else Vector2.ZERO)
