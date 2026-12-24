class_name FormOrb
extends Entity

## Transformation orb on a pedestal. It grows back, so a route that needs a form can always be retried.

var _t := 0.0
var _gone := 0.0

func setup(o: Dictionary) -> void:
	super.setup(o)
	shadow = "shadow_m"

func tick(delta: float) -> void:
	_t += delta
	if _gone > 0.0:
		_gone -= delta
		if _gone <= 0.0:
			level.effects.sparkle(world_pos + Vector3(0, 0, 18), 8)
	else:
		for p in level.players:
			if not p.is_dead and not p.cart and touching(p, 1.3, -6.0, 24.0):
				_take(p)
				break
	sync()

func used_up() -> bool:
	return _gone > 0.0

func _take(p: Player) -> void:
	var f := str(prop("form", "serpent"))
	if f == "time":
		f = "default"
	if p.form == f:
		return
	_gone = 4.0
	p.set_form(f)
	AudioManager.play_sfx("powerup" if f != "default" else "powerdown")
	GameState.request_hit_stop(0.12, 0.05)
	level.pops.pop(world_pos + Vector3(0, 0, 24), str(Player.FORM_DATA[f]["name"] if f != "default" else GameState.HEROES[p.pose.who]).to_upper() + "!", Color("a4e4fc"))
	level.hud.hint(FORM_HINTS[f])
	if level.lien and p.player_id == 1:
		level.lien.cheer()

const FORM_HINTS := {
	"default": "BACK TO NORMAL",
	"serpent": "SERPENT: JUMP HIGHER. HOLD {jump} TO GLIDE.",
	"bush": "BURNING BUSH: {attack} THROWS FIRE. BURNS BRAMBLE, MELTS ICE.",
	"phocid": "PHOCID: SWIM FREELY, NEVER SLIP. {attack} FREEZES ENEMIES: PUSH THEM, STAND ON THEM.",
	"metal": "METALSAUR: SPIKE-PROOF. {dash} SMASHES CRACKED ROCK. SINKS!",
}

func _draw() -> void:
	draw_shadow()
	spr("pedestal")
	if _gone <= 0.0:
		spr("orb_" + str(prop("form", "serpent")), Vector2(0, -17.0 + sin(_t * 3.0) * 1.5).round())
