class_name Crusher
extends Entity

## Waits overhead, trembles when someone comes close, then slams down.

enum S { WAIT, SHAKE, FALL, REST, RISE }
var _s := S.WAIT
var _t := 0.0
var _up := 0.0
const LIFT := 56.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	is_box = true
	box_half = Vector2(0.95, 0.95)
	box_height = 20.0
	shadow = "shadow_l"
	_up = LIFT
	world_pos.z = home.z + LIFT

func tick(delta: float) -> void:
	_t += delta
	var z0 := world_pos.z
	match _s:
		S.WAIT:
			for p in level.players:
				if not p.is_dead and Vector2(p.world_pos.x - world_pos.x, p.world_pos.y - world_pos.y).length() < 3.4 and p.world_pos.z < world_pos.z:
					_go(S.SHAKE)
		S.SHAKE:
			if _t > 0.35:
				_go(S.FALL)
		S.FALL:
			_up = maxf(_up - (120.0 + _t * 900.0) * delta, 0.0)
			world_pos.z = home.z + _up
			for p in level.players:
				if box_contains(p.world_pos.x, p.world_pos.y, 0.35) and p.world_pos.z < world_pos.z + 8.0 and p.world_pos.z > home.z - 6.0:
					p.hurt_by(1, Vector2(p.world_pos.x - world_pos.x + 0.01, p.world_pos.y - world_pos.y), "crush")
			for e in level.active_entities():
				if e is Enemy and box_contains(e.world_pos.x, e.world_pos.y):
					e.hit(9, Vector2.ZERO, "crush", self)
			if _up <= 0.0:
				_go(S.REST)
				sfx("thud")
				if on_screen():
					GameState.request_camera_shake(2.0, 0.16)
				level.effects.puff(world_pos, 8, 5.0)
		S.REST:
			if _t > 0.9:
				_go(S.RISE)
		S.RISE:
			_up = minf(_up + 45.0 * delta, LIFT)
			if _up >= LIFT:
				_go(S.WAIT)
	world_pos.z = home.z + _up
	last_move = Vector3(0, 0, world_pos.z - z0)
	sync()

func _go(s: S) -> void:
	_s = s
	_t = 0.0

func _draw() -> void:
	Sprites.draw(self, "shadow_l", Vector2(0, _up), Sprites.ctx(home.z, depth(), Sprites.Fx.SHADOW))
	spr("crusher", Vector2(sin(_t * 90.0) * 1.4, 0).round() if _s == S.SHAKE else Vector2.ZERO)
