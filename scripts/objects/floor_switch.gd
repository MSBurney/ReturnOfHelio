class_name FloorSwitch
extends Entity

## Opens gates and starts platforms on its channel: for good, for some seconds, or ("hold") only while
## a hero or a frozen enemy stands on it.

var _left := 0.0
var _tick := 0.0
var _held := false            ## this switch is what keeps the channel on

func setup(o: Dictionary) -> void:
	super.setup(o)
	always_tick = true

func _exit_tree() -> void:
	if _held and is_instance_valid(level):
		level.set_channel(int(prop("ch", 1)), false)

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
	if _held and not pressed:
		_held = false
		level.set_channel(int(prop("ch", 1)), false)
		sfx("switch")
	if pressed and on() and not _held and not prop("hold", false):       # a normal switch takes over for good
		for e in level.active_entities():
			if e is FloorSwitch and e.prop("ch", 1) == prop("ch", 1):
				(e as FloorSwitch)._held = false
	if pressed and not on():
		_held = bool(prop("hold", false))
		level.set_channel(int(prop("ch", 1)), true)
		AudioManager.play_sfx("switch")
		level.effects.puff(world_pos, 6)
	var secs := int(prop("timer", 0))
	if on() and secs > 0 and not _held:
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
