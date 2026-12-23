class_name DoorArch
extends Entity

## Doors with the same pair number lead to each other, in the same room or another one.

var _cool := 0.4
var _locked := false

func setup(o: Dictionary) -> void:
	super.setup(o)
	shadow = ""

func face() -> int:
	return int(prop("face", 2))

func spawned() -> void:
	if bool(prop("secret", false)):
		reveal = Sprites.Reveal.NONE      # a secret stays one
	_locked = bool(prop("locked", false)) and not bool(level.memory.get("pair|%d" % int(prop("pair", 1)), false))

func tick(delta: float) -> void:
	_cool = maxf(_cool - delta, 0.0)
	if _cool <= 0.0:
		for p in level.players:
			if p.is_dead or p.control_locked or p.cart or not touching(p, 1.0, -8.0, 20.0):
				continue
			if _locked:
				if level.keys > 0:
					level.keys -= 1
					_locked = false
					level.memory["pair|%d" % int(prop("pair", 1))] = true
					AudioManager.play_sfx("unlock")
					level.pops.pop(world_pos + Vector3(0, 0, 30), "UNLOCKED!", Color("f8b800"))
					level.effects.sparkle(world_pos + Vector3(0, 0, 14), 12)
					_cool = 0.45
				else:
					AudioManager.play_sfx("locked")
					level.pops.pop(world_pos + Vector3(0, 0, 30), "NEED A KEY", Color("f85898"))
					_cool = 1.4
			else:
				_cool = 1.0
				level.go_through(self)
			break
	sync()

func _draw() -> void:
	var side := "s" if face() % 2 == 0 else "e"
	var kind := "door_locked_" if _locked else ("door_secret_" if bool(prop("secret", false)) else "door_")
	spr(kind + side)
