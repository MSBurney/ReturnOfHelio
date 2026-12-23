class_name Spikeback
extends Enemy

## Watches for jumps: pops its spikes when you try to land on it, and rolls at you when you stay on foot.
## It is defenceless while dizzy.

enum S { WALK, GUARD, CURL, ROLL, DIZZY }
var s := S.WALK
var _cool := 0.0
var _roll := Vector2(1, 0)

func setup(o: Dictionary) -> void:
	super.setup(o)
	points = 250
	radius = 0.75
	aim_height = 9.0

func is_spiky() -> bool:
	return _frozen <= 0.0 and ((s == S.GUARD and t > 0.12) or s == S.CURL or s == S.ROLL)

func _go(n: S) -> void:
	s = n
	t = 0.0

func think(delta: float) -> void:
	_cool = maxf(_cool - delta, 0.0)
	var p := nearest_player(14.0, 60.0)
	match s:
		S.WALK:
			if walk(2.4, delta) or t > 3.0:
				face = -face
				t = 0.0
			if p and not p.on_ground and to_player(p).length() < 6.0 and _cool <= 0.0:
				sfx("spikes")
				_go(S.GUARD)
			elif p and p.on_ground and sees(p, 11.0, 14.0) and _cool <= 0.0:
				alert()
				_go(S.CURL)
		S.GUARD:
			if t > 1.1:
				_cool = 1.3
				_go(S.WALK)
		S.CURL:
			if p:
				turn_to(to_player(p), 10.0, delta)
			if t > 0.55:
				_roll = face
				sfx("dash")
				_go(S.ROLL)
		S.ROLL:
			var b := world_pos
			face = _roll
			if slide(_roll.x * 12.5 * delta, _roll.y * 12.5 * delta, true):
				if absf(world_pos.x - b.x) < 0.001:
					_roll.x = -_roll.x
				if absf(world_pos.y - b.y) < 0.001:
					_roll.y = -_roll.y
				sfx("thud")
			if fmod(clock, 0.1) < delta:
				level.effects.puff(world_pos, 1, 1.0)
			if t > 1.7:
				_go(S.DIZZY)
		S.DIZZY:
			if t > 1.9:
				_cool = 0.8
				_go(S.WALK)

func hit(amount: int, dir: Vector2, kind: String, source: Entity = null) -> bool:
	if is_spiky() and kind in ["punch", "dash", "fire"]:
		sfx("locked")
		_knock = dir.normalized() * 10.0
		if kind == "dash":          # a dash knocks it silly
			_go(S.DIZZY)
		return false
	return super.hit(amount, dir, kind, source)

func pose() -> void:
	if s == S.ROLL and _frozen <= 0.0:
		puppet.add("spikeback_out", Vector3(0, 0, 9.0 + absf(sin(clock * 20.0)) * 2.0))
		return
	feet("spikeback_foot", 5.0)
	puppet.add("spikeback_out" if is_spiky() else "spikeback", Vector3(0, 0, 8.0))
	if s != S.GUARD and s != S.CURL:
		puppet.add("spikeback_head", Vector3(sin(clock * 9.0) * 2.0 if s == S.DIZZY else 0.0, 8.0, 7.5))

func _draw() -> void:
	if s == S.ROLL and _frozen <= 0.0:
		var keep := face
		face = Vector2.from_angle(clock * 22.0)
		super._draw()
		face = keep
	else:
		super._draw()
	if s == S.DIZZY:
		for i in 3:
			var a := clock * 6.0 + TAU * i / 3.0
			spr("dizzy", Vector2(cos(a) * 9.0, -24.0 + sin(a) * 3.0))
