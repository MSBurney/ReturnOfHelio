class_name CheckpointPost
extends Entity

var _on := false

func setup(o: Dictionary) -> void:
	super.setup(o)
	shadow = "shadow_s"

func spawned() -> void:
	_on = bool(level.recall(key))

func tick(_delta: float) -> void:
	if not _on:
		for p in level.players:
			if not p.is_dead and touching(p, 2.0, -8.0, 24.0):
				_on = true
				remember()
				p.heal(1)
				level.set_checkpoint(world_pos + Vector3(0, 0, 0))
				AudioManager.play_sfx("checkpoint")
				level.pops.pop(world_pos + Vector3(0, 0, 34), "CHECKPOINT", Color("f8b800"))
				level.effects.sparkle(world_pos + Vector3(0, 0, 28), 12)
				break
	sync()

func _draw() -> void:
	draw_shadow()
	spr("checkpoint_on" if _on else "checkpoint_off")
