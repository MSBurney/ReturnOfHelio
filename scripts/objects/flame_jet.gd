class_name FlameJet
extends Entity

const PERIOD := 2.8
var _was := false

func _phase() -> float:
	return fposmod(level.time + int(prop("delay", 0)) * 0.35, PERIOD)

func lit() -> bool:
	return _phase() > 1.5

func tick(_delta: float) -> void:
	if lit() and not _was:
		sfx("flame")
	_was = lit()
	if lit():
		for p in level.players:
			if touching(p, 1.1, -4.0, 30.0) and p.form != "bush":
				p.hurt_by(1, Vector2(p.world_pos.x - world_pos.x, p.world_pos.y - world_pos.y))
	sync()

func _draw() -> void:
	spr("jet")
	var t := _phase()
	var f := int(level.time * 12.0) % 2
	if lit():
		var grow := clampf((t - 1.5) * 6.0, 0.3, 1.0)
		Sprites.draw(self, "flame_%d" % f, Vector2(0, -3), ctx(), Vector2(1.0, 1.6 * grow))
	elif t > 1.0 and f == 0:
		Sprites.draw(self, "flame_0", Vector2(0, -2), ctx(), Vector2(0.5, 0.35))
