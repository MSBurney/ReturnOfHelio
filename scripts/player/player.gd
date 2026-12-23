class_name Player
extends Entity

## Player 1 (Helio or the secret character, see GameState.hero) and player 2 (Anigi).
## Movement, homing, dash and combo numbers are carried over unchanged from the original prototype.

const FORM_DATA := {
	"default": {"name": "Helio", "move": 1.0, "jump": 1.0, "gravity": 1.0, "homing": 1.0, "dash": 1.0, "attack": 0},
	"serpent": {"name": "Serpent", "move": 1.0, "jump": 1.27, "gravity": 0.92, "homing": 1.1, "dash": 1.0, "attack": 0},
	"bush": {"name": "Burning Bush", "move": 0.95, "jump": 1.0, "gravity": 1.0, "homing": 1.0, "dash": 1.0, "attack": 1},
	"phocid": {"name": "Phocid", "move": 1.12, "jump": 1.05, "gravity": 1.0, "homing": 1.25, "dash": 1.1, "attack": 0},
	"metal": {"name": "Metalsaur", "move": 0.8, "jump": 0.88, "gravity": 1.0, "homing": 0.9, "dash": 0.9, "attack": 2},
}

# --- movement (original tuning)
const MOVE_SPEED := 108.0
const ACCELERATION := 80.0
const DECELERATION := 60.0
const JUMP_VELOCITY := 135.0
const GRAVITY := 350.0
const HOMING_SPEED := 200.0
const HOMING_RANGE := 64.0         ## on screen, pixels
const HOMING_REACH := 8.0          ## and in the room, world units: near on screen can still be far away
const HOMING_CLIMB := 36.0         ## ground under a target may be this much above where the jump started (a double jump)
const HOMING_DROP := 64.0
const AIR_STEP := 2.0              ## ledge help while airborne; more would add a block to some jumps
const STOMP_BOUNCE := 150.0
const HOMING_BOUNCE := 150.0
const DOUBLE_JUMP_MUL := 0.8
const AIR_ACCEL := 0.7
const AIR_DECEL := 0.8
const COYOTE := 0.12
const JUMP_BUFFER := 0.12
const STEP_UP := 7.0
# --- combat
const PUNCH_REACH := 5.5           ## how far a fist flies by itself
const PUNCH_PULL := 7.5            ## how far a target can draw it
const PUNCH_CONE := 90.0           ## a target has to be this close to where the hero looks, in degrees from side to side
const PUNCH_BEND := 30.0           ## how far to the side it can draw the fist
const FIST_SIZE := 1.4             ## what a fist hits around itself, more than it looks
const SHOT_RANGE := 14.0
const SHOT_CONE := 90.0
const COMBO_WINDOW := 0.5
const COMBO_RECOVERY := 0.2
const CHARGE_TIME := 1.0
const CHARGE_DAMAGE := 3
const CHARGE_RADIUS := 4.0
const PUNCH_TIME := 0.18
const DASH_DISTANCE := 9.0
const DASH_TIME := 0.18
const DASH_RECOVERY := 0.1
const DASH_DAMAGE := 2
const DASH_HIT_RADIUS := 1.3
const DASH_WINDOW := 0.12
const AIR_DASH := 0.6              ## share of the ground dash; one per jump, keeps its height
const AIR_DASH_WINDOW := 0.06      ## jump + attack have to come this close together in the air
const SLING_SPEED := 27.0          ## co-op slingshot, see Level._co_op
# --- new surfaces
const BELT_SPEED := 6.0
const BOOST_SPEED := 25.0

signal died

enum State { IDLE, WALK, JUMP, FALL, DOUBLE_JUMP, HOMING, HURT, DEAD, CART }

var player_id := 1
var state := State.IDLE
var hvel := Vector2.ZERO
var facing := Vector2(1, 1)
var on_ground := true
var is_dead := false
var is_homing := false
var is_dashing := false
var can_double_jump := false
var can_air_dash := true
var target: Entity = null
var hp := 3
var max_hp := 3
var form := "default"
var control_locked := false      ## cutscenes, doors, victory
var pose := HeroPose.new()
var cheer := false

var ride: Entity = null          ## platform under our feet
var cart: Entity = null
var in_water := false
var sink := 0.0
var star_time := 0.0             ## Rock Dust: invincible
var speed_time := 0.0            ## Dash Dust: faster
var boost_time := 0.0
var lift := 0.0                  ## upward push from fans this frame
var spring_time := 0.0
var sling_time := 0.0            ## shot off by the elastic band: rams enemies on the way

var _coyote := 0.0
var _jump_buffer := 0.0
var _dash_jump := 0.0
var _dash_attack := 0.0
var _invuln := 0.0
var _homing_invuln := 0.0
var _hurt_time := 0.0
var _flash := 0.0
var _homing_time := 0.0
var _combo := 0
var _combo_time := 0.0
var _cooldown := 0.0
var _hand := 0
var _punch_t: Array[float] = [1.0, 1.0]
var _charging := false
var _charge := 0.0
var _charge_done := false
var _dash_left := 0.0
var _dash_t := 0.0
var _dash_dir := Vector2.ZERO
var _dash_length := 0.0
var _dash_hits := {}
var _slick := 0.0                ## how far a frozen enemy lifts us above the real ground
var _squash_time := 0.0
var _safe := Vector3.ZERO
var _safe_clock := 0.0
var _trail := 0.0
var _just_left := false
var _from_z := 0.0               ## height of the ground last stood on
var _floor_z := -1000.0          ## what is straight below, see _look_down
var _spot: Node2D
var _spot_at := Vector3.INF      ## where the current jump will land
var _spike_clock := 0.0
var _actions := {}

func _init() -> void:
	super._init()
	shadow = "shadow_m"
	radius = 0.45
	always_tick = true
	_spot = Node2D.new()
	_spot.material = Sprites.material()
	_spot.z_as_relative = false
	_spot.z_index = 4090
	_spot.draw.connect(_draw_spot)
	add_child(_spot)

func configure(id: int) -> void:
	player_id = id
	pose.who = GameState.hero if id == 1 else "anigi"
	for a: String in ["move_left", "move_right", "move_up", "move_down", "jump", "attack", "dash"]:
		_actions[a] = StringName("p%d_%s" % [id, a])
	_set_hearts()
	hp = max_hp
	GameState.settings_changed.connect(_set_hearts)

## Changing the difficulty mid-level keeps full hearts full and never adds any to a hurt hero.
func _set_hearts() -> void:
	var full := hp >= max_hp
	max_hp = GameState.rule("hearts")
	hp = max_hp if full else mini(hp, max_hp)

# ------------------------------------------------------------------ input
func _down(a: String) -> bool:
	return not control_locked and Input.is_action_pressed(_actions[a])

func _pressed(a: String) -> bool:
	return not control_locked and Input.is_action_just_pressed(_actions[a])

func input_vector() -> Vector2:
	if control_locked:
		return Vector2.ZERO
	return Vector2(Input.get_axis(_actions["move_left"], _actions["move_right"]), Input.get_axis(_actions["move_up"], _actions["move_down"]))

func _data(k: String) -> float:
	return float(FORM_DATA[form][k])

func speed() -> float:
	return MOVE_SPEED * _data("move") * (1.35 if speed_time > 0.0 else 1.0)

# ------------------------------------------------------------------ frame
func tick(delta: float) -> void:
	pose.time += delta
	if is_dead:
		vel.z -= GRAVITY * delta
		world_pos.z += vel.z * delta
		sync()
		return
	_timers(delta)
	step_up = STEP_UP if on_ground else AIR_STEP
	if cart:
		_ride_cart(delta)
		_finish(delta)
		return
	if ride and is_instance_valid(ride) and on_ground:
		var m: Vector3 = ride.last_move
		slide(m.x, m.y)
		world_pos.z += m.z
	_try_dash()
	_attack(delta)
	if is_dashing:
		_dash(delta)
	elif is_homing:
		_home(delta)
	else:
		var from := world_pos
		_move(delta)
		_jump()
		_gravity(delta)
		if sling_time > 0.0:
			_ram(from, facing)
	_ground(delta)
	if not is_homing:
		_stomp()
	_pick_target()
	_finish(delta)

func _finish(delta: float) -> void:
	var sp := hvel.length() * 8.0 / MOVE_SPEED
	pose.stride += delta * (6.0 + 15.0 * sp)
	pose.form = form
	for i in 2:
		_punch_t[i] = minf(_punch_t[i] + delta / PUNCH_TIME, 1.0)
		var t := _punch_t[i]
		pose.punch[i] = (t / 0.5 if t <= 0.5 else (1.0 - t) / 0.5) if t < 1.0 else 0.0
	if _squash_time > 0.0:
		_squash_time -= delta
		if _squash_time <= 0.0:
			squash = Vector2.ONE
	if star_time > 0.0 or speed_time > 0.0 or boost_time > 0.0 or sling_time > 0.0 or is_dashing or is_homing:
		_trail -= delta
		if _trail <= 0.0:
			_trail = 0.04
			if star_time > 0.0:
				level.effects.sparkle(world_pos + Vector3(0, 0, 8), 1, 0.8)
			else:
				level.effects.puff(world_pos, 1, 0.5)
	fx = Sprites.Fx.NONE
	if _flash > 0.0:
		fx = Sprites.Fx.FLASH
	elif star_time > 0.0 and not GameState.reduced_flashes():
		fx = Sprites.Fx.STAR
	opacity = 1.0
	if _invuln > 0.0 and star_time <= 0.0 and int(pose.time * 15.0) % 2 == 0:
		opacity = 0.5
	lift = 0.0
	sync()

func sync() -> void:
	super.sync()
	if level == null or level.terrain == null:
		return
	# On or above something wide: draw after it even when over its far corner, shadow included.
	_floor_z = level.floor_at(world_pos.x, world_pos.y, world_pos.z, self, step_up)
	if level.floor_box:
		z_index = maxi(z_index, level.floor_box.z_index + 1 + player_id)
	_spot_at = _landing_spot()
	_spot.queue_redraw()

## Where the jump in progress will come down if the stick stays as it is. INF when that is no ground.
func _landing_spot() -> Vector3:
	if on_ground or is_dead or is_homing or is_dashing or cart:
		return Vector3.INF
	var p := world_pos
	var v := hvel
	var vz := vel.z
	var dir := IsoUtils.input_to_world_direction(input_vector())
	var dt := 0.04
	for i in 45:
		var goal := dir * speed()
		var rate := ACCELERATION * AIR_ACCEL if dir != Vector2.ZERO else DECELERATION * AIR_DECEL
		if boost_time <= 0.0 and v.length() > goal.length() and v.length() > 15.0:
			rate *= 0.35 if dir != Vector2.ZERO else 0.2
		if spring_time > i * dt:
			rate *= 0.12
		v = v.move_toward(goal, rate * dt)
		vz -= GRAVITY * _data("gravity") * dt
		if form == "serpent" and _down("jump"):
			vz = maxf(vz, -45.0)
		if not level.blocked_at(p.x + v.x * dt, p.y, p.z, body_height, self, AIR_STEP):
			p.x += v.x * dt
		if not level.blocked_at(p.x, p.y + v.y * dt, p.z, body_height, self, AIR_STEP):
			p.y += v.y * dt
		p.z += vz * dt
		if vz <= 0.0:
			var f := level.floor_at(p.x, p.y, p.z - vz * dt, self, AIR_STEP)
			if p.z <= f:
				p.z = f
				return p
	return Vector3.INF

func _timers(delta: float) -> void:
	_coyote = maxf(_coyote - delta, 0.0)
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)
	_dash_jump = maxf(_dash_jump - delta, 0.0)
	_dash_attack = maxf(_dash_attack - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	_homing_invuln = maxf(_homing_invuln - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_cooldown = maxf(_cooldown - delta, 0.0)
	star_time = maxf(star_time - delta, 0.0)
	speed_time = maxf(speed_time - delta, 0.0)
	boost_time = maxf(boost_time - delta, 0.0)
	spring_time = maxf(spring_time - delta, 0.0)
	sling_time = maxf(sling_time - delta, 0.0)
	_spike_clock = maxf(_spike_clock - delta, 0.0)
	if _combo_time > 0.0:
		_combo_time -= delta
		if _combo_time <= 0.0:
			_combo = 0
	if _hurt_time > 0.0:
		_hurt_time -= delta
		if _hurt_time <= 0.0 and state == State.HURT:
			state = State.IDLE if on_ground else State.FALL
	if _pressed("jump"):
		_jump_buffer = JUMP_BUFFER
		_dash_jump = DASH_WINDOW
	if _pressed("attack"):
		_dash_attack = DASH_WINDOW

func _move(delta: float) -> void:
	var dir := IsoUtils.input_to_world_direction(input_vector())
	var goal := dir * speed()
	var accel := ACCELERATION
	var decel := DECELERATION
	if dir.length_squared() > 0.0:
		facing = dir.normalized()
	if not on_ground:
		accel *= AIR_ACCEL
		decel *= AIR_DECEL
		if boost_time <= 0.0 and hvel.length() > goal.length() and hvel.length() > 15.0:
			accel *= 0.35      # keep the momentum of springs and dash pads while airborne
			decel *= 0.2
	elif form != "phocid":
		var t := level.tile_under(self)
		if t == Tiles.ICE:
			accel *= 0.22
			decel *= 0.08
		elif t == Tiles.MUD:
			goal *= 0.5
	if in_water:
		goal *= 1.2 if form == "phocid" else 0.55
	if boost_time > 0.0:
		accel = 14.0
		decel = 4.0
		if dir == Vector2.ZERO:
			goal = hvel
	if _hurt_time > 0.0 or spring_time > 0.0:
		accel *= 0.15
		decel *= 0.1
	hvel = hvel.move_toward(goal, (accel if dir != Vector2.ZERO else decel) * delta)
	var step := hvel * delta
	if on_ground and ride == null:
		var bt := level.tile_under(self)
		if Tiles.is_belt(bt):
			step += Vector2(Tiles.DIRS[bt - Tiles.BELT_N]) * BELT_SPEED * delta
	var before := world_pos
	slide(step.x, step.y)
	if absf(world_pos.x - before.x) < absf(step.x) * 0.1:
		hvel.x = 0.0
	if absf(world_pos.y - before.y) < absf(step.y) * 0.1:
		hvel.y = 0.0

func _gravity(delta: float) -> void:
	if not on_ground:
		vel.z -= GRAVITY * _data("gravity") * delta
		if lift > 0.0:
			vel.z = minf(vel.z + lift * delta, 95.0 if form != "serpent" else 125.0)
		# Serpent form glides while jump is held.
		if form == "serpent" and vel.z < -45.0 and _down("jump"):
			vel.z = -45.0
	world_pos.z += vel.z * delta

func _jump() -> void:
	if _jump_buffer <= 0.0:
		return
	if on_ground or _coyote > 0.0:
		_jump_buffer = 0.0
		vel.z = JUMP_VELOCITY * _data("jump") * (0.9 if in_water and form != "phocid" else 1.0)
		if _slick > 0.0:           # ice is slippery: no higher from a frozen enemy than from the ground
			vel.z = sqrt(maxf(vel.z * vel.z - 2.0 * GRAVITY * _data("gravity") * _slick, 1600.0))
		_leave_ground()
		state = State.JUMP
		can_double_jump = true
		AudioManager.play_sfx("jump")
		level.effects.puff(world_pos, 4, 2.0)
		_squash(Vector2(0.75, 1.25), 0.1)
	elif target:
		_jump_buffer = 0.0
		is_homing = true
		_homing_time = 0.0
		state = State.HOMING
		can_double_jump = false
		hvel = Vector2.ZERO
		vel.z = 0.0
		AudioManager.play_sfx("homing")
	elif can_double_jump:
		_jump_buffer = 0.0
		vel.z = JUMP_VELOCITY * DOUBLE_JUMP_MUL * _data("jump")
		can_double_jump = false
		state = State.DOUBLE_JUMP
		AudioManager.play_sfx("double_jump")
		level.effects.puff(world_pos, 5, 2.5)

func _leave_ground() -> void:
	on_ground = false
	_just_left = true
	_coyote = 0.0
	in_water = false
	ride = null

## Launch from springs, bumpers and the like. Refreshes the air actions.
func launch(up: float, push: Vector2 = Vector2.ZERO) -> void:
	is_homing = false
	_end_dash()
	vel.z = up
	if push != Vector2.ZERO:
		hvel = push
		facing = push.normalized()
		spring_time = 0.45
	_leave_ground()
	state = State.JUMP
	can_double_jump = true
	can_air_dash = true
	_squash(Vector2(0.7, 1.3), 0.14)

## The elastic band lets go: a low, fast flight past the partner.
func sling(dir: Vector2) -> void:
	launch(80.0, dir * SLING_SPEED)
	spring_time = 0.3
	sling_time = 0.55
	can_air_dash = false              # together they would cross gaps that are meant to be locks
	_dash_hits.clear()
	AudioManager.play_sfx("spring")
	AudioManager.play_sfx("dash")
	level.effects.puff(world_pos, 8, 4.0)
	level.effects.sparkle(world_pos + Vector3(0, 0, 8), 6, 1.0)

func boost(dir: Vector2) -> void:
	hvel = dir * BOOST_SPEED
	facing = dir
	boost_time = 0.55
	AudioManager.play_sfx("boost")

# ------------------------------------------------------------------ homing and stomping
func _pick_target() -> void:
	if is_homing:
		return
	var old := target
	target = null
	if on_ground or cart or in_water or control_locked:
		return
	var me := IsoUtils.world_to_screen(world_pos + Vector3(0, 0, 6))
	var face := IsoUtils.world_to_screen(Vector3(facing.x, facing.y, 0)).normalized()
	var best := HOMING_RANGE * (1.15 if form == "phocid" else 1.0)
	for e in level.homing_targets():
		if not _can_home(e):
			continue
		var to := IsoUtils.world_to_screen(e.aim_point()) - me
		var d := to.length()
		if d > 14.0 and to.normalized().dot(face) < -0.25:
			d *= 1.6            # prefer what we are heading toward
		if d < best and level.clear_path(world_pos, e.aim_point(), e):
			best = d
			target = e
	if target and target != old and target.on_screen():
		AudioManager.play_sfx("lock", -8.0)

## Really within reach, not just close on the flat screen, and not a shortcut up a cliff.
func _can_home(e: Entity) -> bool:
	var up := e.world_pos.z - world_pos.z
	if e == level.boss:
		return up < 44.0             # an open arena, nothing to skip
	if Vector2(e.world_pos.x - world_pos.x, e.world_pos.y - world_pos.y).length() > HOMING_REACH + e.radius or up < -HOMING_DROP:
		return false
	if up >= 44.0:
		return false
	if up < 4.0 or e is HomingLantern:           # lanterns are made for climbing
		return true
	# What counts is the ground it is on or above, so leaping and flying enemies stay fair game.
	return minf(level.floor_at(e.world_pos.x, e.world_pos.y, e.world_pos.z, e), e.world_pos.z) <= _from_z + HOMING_CLIMB

func _home(delta: float) -> void:
	_homing_time += delta
	if target == null or not is_instance_valid(target) or not target.homing_target or _homing_time > 0.9:
		_end_homing(false)
		return
	var goal := target.aim_point()
	var to := goal - world_pos
	# The original attack treats x, y units and z pixels alike; keep that arc but steer in screen space.
	var flat := Vector2(to.x, to.y)
	if flat.length() > 0.01:
		facing = flat.normalized()
	var dist := IsoUtils.world_to_screen(goal).distance_to(IsoUtils.world_to_screen(world_pos)) + absf(to.z) * 0.3
	var step := HOMING_SPEED * 1.25 * _data("homing") * delta
	if dist <= step + 4.0:
		world_pos = goal
		var e := target
		var spiky := e is Enemy and (e as Enemy).is_spiky()
		if spiky and form != "metal" and star_time <= 0.0:
			_end_homing(false)
			vel.z = 90.0
			hurt(1, -facing)
			return
		var ok := e.hit(1 + int(_data("attack")), facing, "homing", self)
		if state == State.HOMING:      # springs and lanterns may already have launched us
			_end_homing(ok)
	else:
		var next := world_pos + to * minf(step / maxf(dist, 0.001), 1.0)
		if level.blocked_at(next.x, next.y, next.z, 8.0, target) and not level.blocked_at(world_pos.x, world_pos.y, world_pos.z, 8.0, target):
			_end_homing(false)       # something moved into the way
			return
		world_pos = next

func _end_homing(landed: bool) -> void:
	is_homing = false
	target = null
	state = State.JUMP
	if landed:
		_homing_invuln = 0.5
		vel.z = HOMING_BOUNCE
		can_double_jump = true
		can_air_dash = true
		_impact(1.0)

func _stomp() -> void:
	if on_ground or vel.z >= 0.0:
		return
	for e in level.homing_targets():
		if not (e is Enemy):
			continue
		var d := Vector2(world_pos.x - e.world_pos.x, world_pos.y - e.world_pos.y).length()
		var dz := world_pos.z - e.world_pos.z
		if d < e.radius + 0.75 and dz > 3.0 and dz < e.body_height + 5.0:
			if (e as Enemy).is_spiky() and form != "metal" and star_time <= 0.0:
				hurt(1, Vector2(world_pos.x - e.world_pos.x, world_pos.y - e.world_pos.y))
				vel.z = 110.0
				return
			e.hit(1 + int(_data("attack")), facing, "stomp", self)
			vel.z = STOMP_BOUNCE
			can_double_jump = true
			can_air_dash = true
			_homing_invuln = maxf(_homing_invuln, 0.25)
			state = State.JUMP
			AudioManager.play_sfx("stomp")
			_impact(0.8)
			_squash(Vector2(0.75, 1.25), 0.08)
			return

func _impact(strength: float) -> void:
	GameState.request_hit_stop(0.04, 0.12)
	GameState.request_camera_shake(1.4 * strength, 0.12)
	AudioManager.play_sfx("hit")

# ------------------------------------------------------------------ dash
func _try_dash() -> void:
	if is_dashing or is_homing or in_water or _hurt_time > 0.0 or not (on_ground or can_air_dash):
		return
	var late := 0.0 if on_ground else DASH_WINDOW - AIR_DASH_WINDOW      # so that a punch in the air stays a punch
	if not _pressed("dash") and (_dash_jump <= late or _dash_attack <= late):
		return
	var dir := IsoUtils.input_to_world_direction(input_vector())
	if dir.length_squared() > 0.0:
		facing = dir.normalized()
	is_dashing = true
	_dash_dir = facing
	_dash_t = 0.0
	_dash_length = DASH_DISTANCE * _data("dash") * (1.4 if speed_time > 0.0 else 1.0)
	if not on_ground:
		can_air_dash = false
		_dash_length *= AIR_DASH
		vel.z = 0.0
		level.effects.burst(world_pos + Vector3(0, 0, 6), "chip_4", 5)
		_squash(Vector2(1.25, 0.8), 0.12)
	_dash_left = _dash_length
	_dash_hits.clear()
	_dash_jump = 0.0
	_dash_attack = 0.0
	_jump_buffer = 0.0
	_charging = false
	_cooldown = maxf(_cooldown, DASH_RECOVERY)
	AudioManager.play_sfx("dash")

func _dash(delta: float) -> void:
	if _dash_t > 0.0 and _pressed("jump"):       # leap out of a dash and keep the speed
		var ground := on_ground or _coyote > 0.0
		_end_dash()
		hvel = _dash_dir * 19.0 if ground else _dash_dir * speed() / 8.0
		_jump()
		return
	_dash_t += delta
	var profile := maxf(sin(clampf(_dash_t / DASH_TIME, 0.0, 1.0) * PI), 0.12)
	var step := minf(_dash_length / DASH_TIME * profile * (PI / 2.0) * delta, _dash_left)
	var from := world_pos
	while step > 0.0:
		var s := minf(step, 0.4)
		var b := world_pos
		slide(_dash_dir.x * s, _dash_dir.y * s)
		if world_pos.distance_squared_to(b) < 0.0001:
			_dash_left = 0.0
			break
		step -= s
		_dash_left -= s
	world_pos.z += vel.z * delta
	_ram(from, _dash_dir)
	if _dash_t >= DASH_TIME or _dash_left <= 0.0:
		_end_dash()
		hvel = _dash_dir * speed() / 8.5

## Hits everything on the way from one point to where we are now, each only once.
func _ram(from: Vector3, dir: Vector2) -> void:
	for e in level.active_entities():
		if e == self or _dash_hits.has(e) or absf(e.world_pos.z - world_pos.z) > 18.0:
			continue
		var seg := Geometry2D.get_closest_point_to_segment(Vector2(e.world_pos.x, e.world_pos.y), Vector2(from.x, from.y), Vector2(world_pos.x, world_pos.y) + dir * 0.8)
		if seg.distance_to(Vector2(e.world_pos.x, e.world_pos.y)) <= DASH_HIT_RADIUS + (0.6 if e.is_box else 0.0):
			_dash_hits[e] = true
			if e.hit(DASH_DAMAGE + int(_data("attack")), dir, "dash", self):
				_impact(1.1)

func _end_dash() -> void:
	is_dashing = false

# ------------------------------------------------------------------ attacks
func _attack(delta: float) -> void:
	if is_dashing or is_homing:
		return
	if _pressed("attack") and _cooldown <= 0.0:
		_charging = true
		_charge = 0.0
		_charge_done = false
	if not _charging:
		return
	_charge += delta
	if _charge >= 0.35 and int(pose.time * 20.0) % 3 == 0 and not _charge_done:
		level.effects.sparkle(world_pos + Vector3(0, 0, 8), 1, 1.0)
	if _charge >= CHARGE_TIME and not _charge_done:
		_charge_done = true
		_blast()
	if not _down("attack"):
		_charging = false
		if not _charge_done:
			_punch()

func _punch() -> void:
	if form == "bush" or form == "phocid":
		_punch_t[_hand] = 0.0
		_hand = 1 - _hand
		_cooldown = 0.28
		var aim := facing
		var near := _attack_target(SHOT_RANGE, SHOT_CONE)
		if near:
			aim = Vector2(near.world_pos.x - world_pos.x, near.world_pos.y - world_pos.y).normalized()
		_reach_out(near)
		level.shoot("fireball" if form == "bush" else "iceball", world_pos + Vector3(facing.x, facing.y, 6), aim * 19.0, self)
		AudioManager.play_sfx("fire" if form == "bush" else "freeze", -4.0)
		return
	AudioManager.play_sfx("attack")
	_combo += 1
	var finisher := _combo >= 3
	_punch_t[_hand] = 0.0
	if finisher:
		_punch_t[1 - _hand] = 0.0
		_combo = 0
		_cooldown = COMBO_RECOVERY
	else:
		_combo_time = COMBO_WINDOW
	_hand = 1 - _hand
	var dmg := (3 if finisher else 1) + int(_data("attack"))
	var way := _reach_out(_attack_target(PUNCH_PULL, PUNCH_CONE))
	for e in _in_the_way(way):
		if e.hit(dmg, Vector2(e.world_pos.x - world_pos.x, e.world_pos.y - world_pos.y), "punch", self):
			_impact(0.9)

## Sends the fist out where the hero looks. A target pulls it a little to its side and a little further;
## the hero never turns for it. Returns where the fist goes, seen from the hero.
func _reach_out(e: Entity) -> Vector2:
	var way := facing.normalized() * PUNCH_REACH
	var up := 0.0
	if e:
		var to := Vector2(e.world_pos.x - world_pos.x, e.world_pos.y - world_pos.y)
		var bend := deg_to_rad(PUNCH_BEND)
		way = way.rotated(clampf(way.angle_to(to), -bend, bend)).normalized() * clampf(to.length(), 1.5, PUNCH_PULL)
		up = clampf(e.world_pos.z - world_pos.z, -10.0, 14.0)
	var f: Vector2 = Puppet.YAW[Puppet.facing(facing)]          # the body is drawn in eight steps, the fist goes exactly there
	var seen := way if e == null else way.normalized() * maxf(way.length() - e.radius - 0.8, 1.2)     # stops at its skin, or it would vanish behind it
	var g := Vector2(seen.x - seen.y, seen.x + seen.y) * 8.0
	pose.punch_at = Vector3(g.y * f.x - g.x * f.y, g.x * f.x + g.y * f.y, up + 9.0)
	return way

## Everything the big fist touches on its way, nearest first.
func _in_the_way(way: Vector2) -> Array[Entity]:
	var out: Array[Entity] = []
	var from := way.normalized() * 0.8
	for e in level.active_entities():
		if e == self or not e.has_meta("punchable") or absf(e.world_pos.z - world_pos.z) > 22.0:
			continue
		var to := Vector2(e.world_pos.x - world_pos.x, e.world_pos.y - world_pos.y)
		if to.distance_to(Geometry2D.get_closest_point_to_segment(to, from, way)) <= FIST_SIZE + e.radius and level.clear_path(world_pos + Vector3(0, 0, 4), e.world_pos + Vector3(0, 0, 4), e):
			out.append(e)
	out.sort_custom(func(a: Entity, b: Entity) -> bool: return a.world_pos.distance_squared_to(world_pos) < b.world_pos.distance_squared_to(world_pos))
	return out

## The nearest thing worth hitting that the hero looks at. Enemies come before crates and boxes, and
## something a little further away wins if it is much closer to where the hero looks.
func _attack_target(reach: float, cone: float) -> Entity:
	var best: Entity = null
	var best_d := INF
	var cos_half := cos(deg_to_rad(cone * 0.5))
	for e in level.active_entities():
		if e == self or not e.has_meta("punchable") or absf(e.world_pos.z - world_pos.z) > 22.0:
			continue
		var to := Vector2(e.world_pos.x - world_pos.x, e.world_pos.y - world_pos.y)
		var d := to.length()
		var ahead := to.normalized().dot(facing)
		if d - e.radius > reach or (d > 1.0 and ahead < cos_half):
			continue
		d *= 1.6 - 0.6 * ahead
		if not e is Enemy:
			d += 4.0
		if d >= best_d or not level.clear_path(world_pos + Vector3(0, 0, 4), e.world_pos + Vector3(0, 0, 4), e):
			continue
		best_d = d
		best = e
	return best

func _blast() -> void:
	AudioManager.play_sfx("blast")
	GameState.request_camera_shake(2.0, 0.18)
	_cooldown = COMBO_RECOVERY
	_flash = 0.1
	_punch_t = [0.0, 0.0]
	var r := CHARGE_RADIUS * (1.35 if form == "bush" else 1.0)
	level.effects.burst(world_pos + Vector3(0, 0, 8), "chip_1" if form == "bush" else "chip_4", 12)
	level.effects.puff(world_pos, 10, 8.0)
	for e in level.active_entities():
		if e == self or absf(e.world_pos.z - world_pos.z) > 26.0:
			continue
		var to := Vector2(e.world_pos.x - world_pos.x, e.world_pos.y - world_pos.y)
		if to.length() <= r + e.radius:
			e.hit(CHARGE_DAMAGE + int(_data("attack")), to, "fire" if form == "bush" else ("ice" if form == "phocid" else "blast"), self)

# ------------------------------------------------------------------ ground contact
func _ground(delta: float) -> void:
	if _just_left:
		_just_left = false
		return
	if is_homing:
		return
	var was := on_ground
	# Falling: look from where this frame started, so nothing thin is ever skipped.
	var floor_z := level.floor_at(world_pos.x, world_pos.y, maxf(world_pos.z - minf(vel.z, 0.0) * delta, world_pos.z), self, step_up + 2.0)
	var box := level.floor_box
	var snap := 5.0 if was and vel.z <= 0.0 else 0.0     # stay glued when running down ramps
	if world_pos.z <= floor_z + snap and vel.z <= 0.0:
		var fall := vel.z
		world_pos.z = floor_z
		vel.z = 0.0
		on_ground = true
		_slick = (box as Enemy).raised() if box is Enemy else 0.0
		_from_z = floor_z - _slick
		can_air_dash = true
		ride = box
		_coyote = COYOTE
		if not was:
			_land(fall)
		can_double_jump = false
		if state != State.HURT:
			state = State.WALK if input_vector() != Vector2.ZERO else State.IDLE
		if box:
			in_water = false
			if box.has_method("stepped_on"):
				box.call("stepped_on", self)
		else:
			_surface(delta)
	else:
		if on_ground and vel.z <= 0.0:
			if is_dashing:
				can_air_dash = false
			else:
				can_double_jump = true      # walked off an edge: still allow one air jump
		on_ground = false
		in_water = false
		ride = null
		if state != State.HURT and not (state == State.DOUBLE_JUMP and vel.z > 0.0):
			state = State.JUMP if vel.z > 0.0 else State.FALL
	if world_pos.z < -70.0:
		level.effects.splash(Vector3(world_pos.x, world_pos.y, -16))
		AudioManager.play_sfx("splash" if Themes.info(level.terrain.theme)["void"] == "sea" else "powerdown")
		_fell()

func _land(fall: float) -> void:
	if fall < -60.0 and not in_water:
		AudioManager.play_sfx("land", -6.0)
		level.effects.puff(world_pos, 5, 3.0)
		_squash(Vector2(1.25, 0.75), 0.1)

func _surface(delta: float) -> void:
	var t := level.tile_under(self)
	var swim := t == Tiles.WATER
	if swim and not in_water:
		AudioManager.play_sfx("splash")
		level.effects.splash(world_pos)
		sink = 0.0
	in_water = swim
	if swim:
		if form == "metal":
			_fell()
			return
		if form != "phocid":
			sink += delta
			if fmod(sink, 0.35) < delta:
				level.effects.spawn(world_pos + Vector3(0, 0, 8), Vector3(0, 0, 20), ["bubble"], 0.4)
			if sink > GameState.rule("breath"):
				_fell()
				return
	elif t == Tiles.LAVA:
		if star_time <= 0.0:
			_invuln = 0.0
			AudioManager.play_sfx("burn")
			hurt(1, Vector2.ZERO)
			if is_dead:
				return
		vel.z = 165.0
		_leave_ground()
		can_double_jump = true
		return
	elif t == Tiles.SPIKES:
		if form != "metal":
			hurt(1, -facing)
	elif t == Tiles.CRUMBLE:
		level.crumble(Tiles.to_cell(world_pos))
	elif Tiles.is_dash(t):
		if boost_time < 0.4:
			boost(Vector2(Tiles.DIRS[t - Tiles.DASH_N]))
	if Tiles.is_safe(t):
		_safe_clock -= delta
		if _safe_clock <= 0.0:
			_safe_clock = 0.15
			for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				if absf(level.terrain.height_at(world_pos.x + d.x, world_pos.y + d.y) - world_pos.z) > 9.0 or not Tiles.is_safe(level.terrain.tile_at(world_pos.x + d.x, world_pos.y + d.y)):
					return
			_safe = world_pos

## Fell off the level or drowned: lose a heart, except on Easy, and return to the last safe footing.
func _fell() -> void:
	_invuln = 0.0
	if GameState.rule("falls_hurt") and not GameState.settings["no_damage"]:
		hurt(1, Vector2.ZERO, true)
	if not is_dead:
		respawn_at(_safe)
		_invuln = 1.5

func respawn_at(p: Vector3) -> void:
	is_homing = false
	target = null
	_end_dash()
	_charging = false
	cart = null
	ride = null
	in_water = false
	sink = 0.0
	boost_time = 0.0
	sling_time = 0.0
	hvel = Vector2.ZERO
	vel = Vector3.ZERO
	world_pos = p
	_safe = p
	_from_z = p.z
	_slick = 0.0
	can_air_dash = true
	on_ground = true
	state = State.IDLE
	_hurt_time = 0.0
	sync()

# ------------------------------------------------------------------ damage
func vulnerable() -> bool:
	return not (is_dead or GameState.settings["no_damage"] or _invuln > 0.0 or star_time > 0.0 or is_dashing or is_homing or sling_time > 0.0 or _homing_invuln > 0.0 or control_locked)

## Contact with enemies and hazards. Metalsaur armour shrugs off everything except crushing.
func hurt_by(amount: int, dir: Vector2, kind: String = "contact") -> void:
	if not vulnerable():
		return
	if form == "metal" and kind != "crush":
		_invuln = 0.3
		hvel = dir.normalized() * 5.0
		AudioManager.play_sfx("stomp", -4.0)
		return
	hurt(amount, dir)

func hurt(amount: int, dir: Vector2, unavoidable: bool = false) -> void:
	if is_dead or level._busy or GameState.settings["no_damage"] or (_invuln > 0.0 and not unavoidable) or (star_time > 0.0 and not unavoidable):
		return
	_end_dash()
	is_homing = false
	_charging = false
	_invuln = GameState.rule("grace")
	_flash = 0.12
	_hurt_time = 0.3
	state = State.HURT
	GameState.request_camera_shake(2.2, 0.14)
	_squash(Vector2(1.3, 0.7), 0.12)
	if form != "default" and not unavoidable:
		set_form("default")            # a transformation absorbs one hit
		AudioManager.play_sfx("powerdown")
	else:
		hp -= amount
		AudioManager.play_sfx("hurt")
	if dir.length_squared() > 0.0:
		hvel = dir.normalized() * 9.0
	if hp <= 0:
		die()

func die() -> void:
	if is_dead:
		return
	hp = 0
	is_dead = true
	cart = null
	state = State.DEAD
	vel = Vector3(0, 0, 150)
	hvel = Vector2.ZERO
	draw_depth_bias = 200.0
	died.emit()

func revive(p: Vector3) -> void:
	is_dead = false
	draw_depth_bias = 0.0
	hp = max_hp
	set_form("default")
	respawn_at(p)
	_invuln = 1.5
	AudioManager.play_sfx("respawn")

func heal(n: int) -> void:
	hp = mini(hp + n, max_hp)

func set_form(f: String) -> void:
	if not FORM_DATA.has(f) or f == form:
		return
	form = f
	_flash = 0.15
	if level:
		level.effects.burst(world_pos + Vector3(0, 0, 10), "chip_2", 8)

func _squash(s: Vector2, t: float) -> void:
	squash = s
	_squash_time = t

# ------------------------------------------------------------------ minecart
func enter_cart(c: Entity) -> void:
	cart = c
	is_homing = false
	target = null
	_end_dash()
	boost_time = 0.0
	hvel = Vector2.ZERO
	vel = Vector3.ZERO
	in_water = false
	state = State.CART
	on_ground = true

func leave_cart(v: Vector2, up: float) -> void:
	cart = null
	world_pos.z += 10.0
	launch(up, v)

func _ride_cart(_delta: float) -> void:
	world_pos = cart.world_pos
	facing = Vector2(Tiles.DIRS[cart.get("dir")])
	if _jump_buffer > 0.0 and cart.call("hop"):
		_jump_buffer = 0.0
		AudioManager.play_sfx("jump")

# ------------------------------------------------------------------ drawing
func anim_name() -> String:
	if cheer:
		return "cheer"
	if is_dead:
		return "hurt"
	if cart:
		return "cart"
	if is_dashing:
		return "dash"
	if is_homing:
		return "homing"
	if in_water:
		return "swim"
	match state:
		State.HURT: return "hurt"
		State.WALK: return "walk" if hvel.length() > 1.0 else "idle"
		State.JUMP: return "jump"
		State.FALL: return "fall"
		State.DOUBLE_JUMP: return "double_jump"
	return "walk" if on_ground and hvel.length() > 6.0 else "idle"

## Shadow straight below, always. In the air it gets a ring: yellow over ground, red over a pit or
## something that hurts. Over a pit it stays level with the ground you jumped from, to line up the far side.
func _draw_marker() -> void:
	var pit := _floor_z < -100.0
	var z := minf(_from_z, world_pos.z) if pit else _floor_z
	var at := Vector2(0, world_pos.z - z).round()
	var c := Sprites.ctx(z, depth(), Sprites.Fx.MARK)
	Sprites.draw(self, shadow, at, Sprites.ctx(z, depth(), Sprites.Fx.MARK, 0.5 if pit else 1.0))
	if not on_ground:
		Sprites.draw(self, "mark_bad" if pit or _hurts() else ("mark_1" if player_id == 1 else "mark_2"), at, c)

func _hurts() -> bool:
	if level.floor_at(world_pos.x, world_pos.y, world_pos.z, self, step_up) > level.terrain.height_at(world_pos.x, world_pos.y):
		return false             # a platform covers it
	var t := level.tile_under(self)
	return (t == Tiles.LAVA and star_time <= 0.0) or (t in [Tiles.SPIKES] and form != "metal") or (t == Tiles.WATER and form == "metal")

## Dotted ring where this jump comes down, once that is somewhere else than straight below.
func _draw_spot() -> void:
	if _spot_at == Vector3.INF or is_dead or Vector2(_spot_at.x - world_pos.x, _spot_at.y - world_pos.y).length() < 1.2:
		return
	Sprites.draw(_spot, "mark_land", IsoUtils.world_to_screen(_spot_at).round() - position, Sprites.ctx(_spot_at.z, _spot_at.x + _spot_at.y, Sprites.Fx.MARK))

func _draw() -> void:
	if not is_dead and cart == null:
		if in_water:
			Sprites.draw(self, "ring", Vector2.ZERO, ctx())
		else:
			_draw_marker()
	var dir := Puppet.facing(facing)
	if is_dead:
		dir = int(pose.time * 14.0) % 8
	pose.draw(self, anim_name(), dir, ctx(Sprites.HERO), clampf(hvel.length() / 10.0, 0.0, 1.3), Vector2.ZERO, squash)
	if _charge >= 0.35 and _charging and not _charge_done:
		var r := int(_charge * 14.0) % 3
		Sprites.draw(self, "burst_%d" % r, Vector2(0, -9), ctx())
