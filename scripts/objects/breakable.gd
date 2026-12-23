class_name Breakable
extends Entity

## Solid obstacles that need the right power: cracked rock (Metalsaur), bramble (fire), ice (fire), barrels (anything).

var type := "cracked"
var _shake := 0.0
var _tall := 1

func setup(o: Dictionary) -> void:
	super.setup(o)
	type = o["t"]
	is_box = true
	box_half = Vector2(0.98, 0.98)
	_tall = clampi(int(prop("tall", 1)), 1, 3)
	box_height = 16.0 * _tall - (3.0 if type == "bramble" else 0.0)
	body_height = box_height
	set_meta("punchable", true)
	if type == "barrel":
		box_half = Vector2(0.55, 0.55)
		homing_target = true
		shadow = "shadow_m"

func spawned() -> void:
	if level.recall(key):
		is_box = false
		queue_free()

func tick(delta: float) -> void:
	_shake = maxf(_shake - delta, 0.0)
	if _tall > 1:
		make_way(Rect2(-16, -16 * _tall - 8, 32, 16 * _tall + 8), delta)
	if type == "bramble":
		for p in level.players:
			if touching(p, 1.75, -8.0, box_height) and p.vulnerable():
				p.hurt_by(1, Vector2(p.world_pos.x - world_pos.x, p.world_pos.y - world_pos.y))
	sync()

func stepped_on(p: Player) -> void:
	if type == "cracked" and p.form == "metal":
		_break("break", "chip_0")
	elif type == "bramble":
		p.vel.z = 120.0
		p.on_ground = false
		p.hurt_by(1, -p.facing)

func hit(_amount: int, _dir: Vector2, kind: String, source: Entity = null) -> bool:
	match type:
		"barrel":
			_break("break", "chip_0")
			if randf() < 0.75:
				var c := level.spawn({"t": "coin" if randf() < 0.85 else "heart", "x": props["x"], "y": props["y"]}) as Pickup
				c.key = ""
				c.toss()
			return true
		"cracked":
			if (source is Player and (source as Player).form == "metal") or kind == "crush":
				_break("break", "chip_0")
				return true
		"bramble", "iceblock":
			if kind == "fire":
				_break("burn", "chip_1" if type == "bramble" else "chip_4")
				return true
	if _shake <= 0.0:
		_shake = 0.25
		AudioManager.play_sfx("locked", -6.0)
		if type == "cracked":
			level.hud.hint("TOO TOUGH! SOMETHING HEAVIER COULD BREAK THIS.")
		elif type == "bramble" or type == "iceblock":
			level.hud.hint("FIRE WOULD CLEAR THIS.")
	return false

func _break(sound: String, chip: String) -> void:
	is_box = false
	remember()
	AudioManager.play_sfx(sound)
	GameState.request_camera_shake(1.2, 0.12)
	for i in _tall:
		level.effects.burst(world_pos + Vector3(0, 0, 8 + 16 * i), chip, 10)
	queue_free()

func _draw() -> void:
	var off := Vector2(sin(_shake * 70.0) * 1.5, 0).round() if _shake > 0.0 else Vector2.ZERO
	if type == "barrel":
		draw_shadow()
		spr("deco_barrel", off)
		return
	var n: String = {"cracked": "block_cracked", "iceblock": "block_ice"}.get(type, "bramble")
	for i in _tall:
		spr(n, off + Vector2(0, -16 * i))
