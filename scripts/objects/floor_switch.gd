class_name FloorSwitch
extends Entity

var _left := 0.0
var _tick := 0.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	always_tick = true

func on() -> bool:
	return level.channel_on(int(prop("ch", 1)))

func tick(delta: float) -> void:
	var pressed := false
	for p in level.players:
		if not p.is_dead and p.on_ground and touching(p, 1.15, -4.0, 9.0):
			pressed = true
	for e in level.active_entities():
		if e is Enemy and (e as Enemy).is_frozen() and touching(e, 1.3, -4.0, 9.0):
			pressed = true
	if pressed and not on():
		level.set_channel(int(prop("ch", 1)), true)
		AudioManager.play_sfx("switch")
		level.effects.puff(world_pos, 6)
	var secs := int(prop("timer", 0))
	if on() and secs > 0:
		if pressed:
			_left = secs
		else:
			_left -= delta
			_tick -= delta
			if _tick <= 0.0:
				_tick = 0.5 if _left > 3.0 else 0.2
				sfx("tally")
			if _left <= 0.0:
				level.set_channel(int(prop("ch", 1)), false)
				sfx("switch")
	sync()

func _draw() -> void:
	spr("button_down" if on() else "button_up")
