class_name FlightHero
extends Flyer

## Lien, and in co-op her "friend" Happyday. Hold attack to shoot, dash to dodge, and jump to let
## a full gauge go as one big wave. Only Lien's head can be hurt, never her long body.

const SPEED := 150.0            ## pixels per second on screen, the same in every direction
const RELOAD := 0.14
const DODGE := 0.28
const GAUGE := 100.0
const BOUNDS := Rect2(-196, -84, 392, 176)      ## from the middle of the screen
const LANE := 12.0

var player_id := 1
var hp := 3
var max_hp := 3
var power := 1                  ## 1 to 3
var gauge := 0.0
var safe := 0.0                 ## seconds without harm
var dodge := 0.0
var down := 0.0                 ## seconds until a fallen partner is back
var led := false                ## the level moves this hero, not the player
var aim: Flyer = null           ## what the shots will lean towards
var clear_ahead := 26.0         ## distance to the next wall in the way
var dragon: LienDragon = null
var _reload := 0.0
var _rest := 0.0
var _dodge_way := Vector2.ZERO
var _tilt := 0.0
var _t := 0.0

func _init() -> void:
	super()
	radius = 1.1
	shadow = "shadow_m"

func join(id: int) -> void:
	player_id = id
	max_hp = int(GameState.rule("hearts"))
	hp = max_hp
	if id == 1:
		dragon = LienDragon.new()

func is_down() -> bool:
	return down > 0.0

func action(n: String) -> String:
	return "p%d_%s" % [player_id, n]

func tick(delta: float) -> void:
	_t += delta
	safe = maxf(safe - delta, 0.0)
	_reload = maxf(_reload - delta, 0.0)
	_rest = maxf(_rest - delta, 0.0)
	if is_down():
		_wait(delta)
	elif not led:
		_steer(delta)
		_walls(delta)
		_act()
	if dragon:
		var w := Vector2(spot.x, -spot.y)
		dragon.follow(w, Vector2(0, 13), delta)
	fx = Sprites.Fx.STAR if dodge > 0.0 else 0
	opacity = 0.5 if safe > 0.0 and dodge <= 0.0 and int(_t * 14.0) % 2 == 0 and not led else 1.0
	sync()

func _steer(delta: float) -> void:
	var push := Input.get_vector(action("move_left"), action("move_right"), action("move_up"), action("move_down"))
	var step := push * SPEED * delta
	if dodge > 0.0:
		dodge -= delta
		step = _dodge_way * SPEED * 2.4 * delta
	elif Input.is_action_just_pressed(action("dash")) and _rest <= 0.0:
		_dodge_way = push.normalized() if push.length() > 0.2 else Vector2(0.8, 0.6) * (1.0 if spot.x < 0.0 else -1.0)
		dodge = DODGE
		safe = maxf(safe, DODGE + 0.12)
		_rest = 0.75
		AudioManager.play_sfx("dash")
	_tilt = move_toward(_tilt, push.x, delta * 6.0)
	var was := spot
	go_to(spot + Flight.from_screen(step))
	if flight.is_wall(spot) and not flight.is_wall(was):       # steering against a wall only stops there
		var both := spot
		spot = Vector2(was.x, both.y)
		if flight.is_wall(spot):
			spot = Vector2(both.x, was.y)
			if flight.is_wall(spot):
				spot = was

## Stay on the way and on the screen.
func go_to(p: Vector2) -> void:
	p.x = clampf(p.x, -LANE, LANE)
	var s := Flight.to_screen(p)
	s = s.clamp(BOUNDS.position, BOUNDS.end)
	spot = Flight.from_screen(s)

## Only flying head-on into a tower hurts, and it is never fatal by itself: the hero is set down on the nearer free side.
func _walls(delta: float) -> void:
	clear_ahead = flight.wall_ahead(spot, 26.0)
	if not flight.is_wall(spot):
		return
	hurt()
	for d in range(1, 24):
		for side: float in [-1.0, 1.0]:
			var x := spot.x + side * d * 0.5
			if absf(x) <= LANE and not flight.is_wall(Vector2(x, spot.y)):
				spot.x = move_toward(spot.x, x + side * 0.4, 46.0 * delta)
				return

func _act() -> void:
	aim = flight.best_target(spot, 4.0, minf(30.0, clear_ahead))
	if Input.is_action_pressed(action("attack")) and _reload <= 0.0 and dodge <= 0.0:
		_reload = RELOAD
		var look := "shot_water" if player_id == 1 else "shot_candy"
		for i in power:
			var side := i - (power - 1) * 0.5
			flight.shots.fire(spot + Vector2(side * 1.1, 1.6), Vector2(side * 2.4, 44.0), look, self, aim)
		AudioManager.play_sfx("shoot", -11.0)
	if Input.is_action_just_pressed(action("jump")):
		if gauge >= GAUGE:
			gauge = 0.0
			flight.big_wave(self)
		else:
			AudioManager.play_sfx("ui_error", -8.0)

func charge(n: float) -> void:
	if gauge < GAUGE and gauge + n >= GAUGE:
		AudioManager.play_sfx("charge")
		flight.hud.note("WAVE READY!  PRESS %s" % InputManager.key_name(player_id, "jump"))
	gauge = minf(gauge + n, GAUGE)

func hurt() -> void:
	if safe > 0.0 or led or is_down():
		return
	safe = float(GameState.rule("grace")) + 0.4
	flight.effects.burst(world(), "chip_4", 6)
	AudioManager.play_sfx("hurt")
	GameState.request_camera_shake(3.0, 0.2)
	if GameState.settings["no_damage"]:
		return
	hp -= 1
	flight.hits_taken += 1
	if GameState.settings["levels"] == "Hard":
		power = maxi(power - 1, 1)
	if hp <= 0:
		_fall()

func _fall() -> void:
	hp = 0
	down = 4.0
	aim = null
	flight.effects.puff(world(), 10, 5.0)
	AudioManager.play_sfx("powerdown")
	flight.hero_fell()

func _wait(delta: float) -> void:
	up -= delta * 70.0
	visible = up > -60.0
	if flight.failed:
		return
	down -= delta
	if down <= 0.0:
		revive(maxi(ceili(max_hp * 0.5), 1))

func revive(hearts: int) -> void:
	down = 0.0
	up = 0.0
	hp = hearts
	safe = 2.5
	visible = true
	go_to(Vector2(-4.0 if player_id == 1 else 4.0, -14.0))
	flight.effects.sparkle(world(), 10)
	AudioManager.play_sfx("respawn")

func _draw() -> void:
	draw_shadow("shadow_m" if dragon else "shadow_l")
	if not led and not is_down():
		_guide()
	var ahead := Puppet.facing(Vector2(0, -1))
	if dragon:
		dragon.draw(self, world(), ahead if absf(_tilt) < 0.45 else posmod(ahead - int(signf(_tilt)), 8), fx, opacity, hp > 0 and safe > 1.0)
	else:
		spr("happyday_fly_%d" % (ahead if absf(_tilt) < 0.45 else posmod(ahead - int(signf(_tilt)), 8)), Vector2(0, roundf(sin(_t * 3.0) * 1.5)))

## A dotted line shows where the shots go, and a cross where a wall is in the way.
func _guide() -> void:
	var end := minf(clear_ahead, 26.0)
	var d := 3.5 + fmod(_t * 6.0, 2.5)
	while d < end:
		var w := flight.to_world(spot + Vector2(0, d), 0.0)
		draw_rect(Rect2((Flight.to_screen(Vector2(0, d)) - Vector2.ONE).round(), Vector2(2, 2)), Sprites.ctx(w.z, w.x + w.y))
		d += 2.5
	if clear_ahead < 26.0:
		var at := Flight.to_screen(Vector2(0, clear_ahead)).round()
		if int(_t * 8.0) % 2 == 0:
			spr("mark_bad", at)
			spr("alert", Vector2(0, -26))
