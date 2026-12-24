class_name SignPost
extends Entity

var _near := false

func setup(o: Dictionary) -> void:
	super.setup(o)
	shadow = "shadow_s"

func tick(_delta: float) -> void:
	var p := nearest_player(3.4, 24.0)
	if (p != null) != _near:
		_near = p != null
		if _near:
			AudioManager.play_sfx("text", -4.0)
			level.hud.say(InputManager.expand(str(prop("text", "")), p.player_id), self)
		else:
			level.hud.hush(self)
	sync()

func _draw() -> void:
	draw_shadow()
	spr("sign")
