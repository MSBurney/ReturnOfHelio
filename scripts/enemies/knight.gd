class_name ShieldKnight
extends Enemy

## Keeps its shield between you and it. Get behind, land on its head, or strike after it swings.

enum S { MARCH, STALK, RAISE, SWING, OPEN }
var s := S.MARCH
var _block := 0.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	points = 300
	hp = 2
	radius = 0.65
	aim_height = 12.0
	body_height = 22.0

func _go(n: S) -> void:
	s = n
	t = 0.0

func guarding() -> bool:
	return s == S.MARCH or s == S.STALK

func think(delta: float) -> void:
	_block = maxf(_block - delta, 0.0)
	var p := nearest_player(16.0, 40.0)
	match s:
		S.MARCH:
			if walk(2.6, delta) or t > 3.4:
				face = -face
				t = 0.0
			if sees(p, 13.0):
				alert()
				_go(S.STALK)
		S.STALK:
			if not sees(p, 17.0):
				_go(S.MARCH)
				return
			var to := to_player(p)
			turn_to(to, 2.6, delta)          # slow to turn: circle around it
			if to.length() > 3.0:
				walk(4.6, delta)
			elif t > 0.5 and to.normalized().dot(face) > 0.7:
				_go(S.RAISE)
		S.RAISE:
			if t > 0.42:
				sfx("attack")
				_go(S.SWING)
		S.SWING:
			slide(face.x * 7.0 * delta, face.y * 7.0 * delta, true)
			for q in level.players:
				var to := to_player(q)
				if to.length() < 3.2 and to.normalized().dot(face) > 0.3 and absf(q.world_pos.z - world_pos.z) < 16.0:
					q.hurt_by(1, face)
			if t > 0.2:
				level.effects.puff(world_pos + Vector3(face.x, face.y, 0) * 2.0, 4)
				_go(S.OPEN)
		S.OPEN:
			if t > 1.0:
				_go(S.STALK)

func hit(amount: int, dir: Vector2, kind: String, source: Entity = null) -> bool:
	if _frozen <= 0.0 and guarding() and kind in ["punch", "dash", "fire", "ice", "homing"] and dir.normalized().dot(face) < -0.35:
		_block = 0.2
		sfx("locked")
		_knock = dir.normalized() * (16.0 if kind == "dash" else 6.0)
		level.effects.sparkle(world_pos + Vector3(face.x, face.y, 12), 4, 0.4)
		if kind == "dash":
			_go(S.OPEN)             # a dash breaks the guard
		return kind == "homing"     # homing still bounces off, so you can come down behind it
	return super.hit(amount, dir, kind, source)

func pose() -> void:
	feet("knight_foot", 3.2)
	puppet.add("knight_body", Vector3(0, 0, 8.5))
	puppet.add("knight_head", Vector3(0, 0.8, 18.0 + absf(sin(stride)) * 0.8), true, 1.0)
	var shield := Vector3(-3.5, 7.5, 9.5)
	var mace := Vector3(8.5, 1.0, 9.0)
	match s:
		S.RAISE:
			mace = Vector3(8.0, -4.0, 20.0)
			shield = Vector3(-8.0, 2.0, 8.0)
		S.SWING:
			mace = Vector3(2.0, 13.0, 6.0)
			shield = Vector3(-9.0, -1.0, 8.0)
		S.OPEN:
			mace = Vector3(3.0, 10.0, 2.0)
			shield = Vector3(-9.0, -2.0, 6.0)
	if _block > 0.0:
		shield.y -= 3.0
	puppet.add("knight_shield", shield)
	puppet.add("knight_hand", mace, false)
	puppet.add("knight_mace", mace + Vector3(0, 1, 2))
