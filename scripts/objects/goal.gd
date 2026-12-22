class_name GoalRing
extends Entity

var _t := 0.0
var _hidden := false

func setup(o: Dictionary) -> void:
	super.setup(o)
	shadow = "shadow_l"
	always_tick = true

func secret() -> bool:
	return str(prop("exit", "normal")) == "secret"

func tick(delta: float) -> void:
	_t += delta
	var was := _hidden
	_hidden = level.boss != null and is_instance_valid(level.boss)
	if was and not _hidden:
		AudioManager.play_sfx("relic")
		level.effects.sparkle(world_pos + Vector3(0, 0, 20), 20, 2.0)
	if not _hidden:
		for p in level.players:
			if not p.is_dead and touching(p, 1.7, -10.0, 34.0):
				level.finish(str(prop("exit", "normal")), world_pos)
				break
	sync()

func _draw() -> void:
	if _hidden:
		return
	draw_shadow()
	spr("goal%s_%d" % ["_secret" if secret() else "", int(_t * 10.0) % 4])
