class_name Entity
extends Node2D

## Anything that lives in a room. The level calls tick() once per physics frame, in a fixed order,
## and only for entities near the camera.

var world_pos := Vector3.ZERO     ## x, y in world units (2 per cell), z in pixels
var vel := Vector3.ZERO
var level: Level = null
var props: Dictionary = {}
var key := ""                     ## stable id used to remember collected / opened things
var home := Vector3.ZERO

var radius := 0.45                ## collision radius, world units
var body_height := 14.0
var step_up := 7.0                ## walks onto things this much higher without jumping
var aim_height := 8.0             ## where homing attacks aim, above world_pos
var shadow := ""                  ## shadow sprite, empty for none
var homing_target := false        ## can the homing attack lock on?
var always_tick := false          ## keep running when far off screen

# Solid objects behave like a box that can be stood on or bumped into.
var is_box := false
var box_half := Vector2(1.0, 1.0)
var box_height := 16.0
var one_way := false              ## can be jumped through from below
var boxed_in: PackedInt32Array = []   ## kept by Level: in which lists of solid objects it is ...
var boxed_at := Vector4(INF, 0, 0, 0) ## ... and its place and size at that time
var last_move := Vector3.ZERO     ## movement this frame, applied to riders

var fx := 0                       ## Sprites.Fx
var opacity := 1.0
var squash := Vector2.ONE
var draw_depth_bias := 0.0
var _covering := false
var _seen_as := Vector4(NAN, 0, 0, 0)
var _look_clock := 0.0
var reveal := 0                  ## Sprites.Reveal: how it shines through walls

func _init() -> void:
	material = Sprites.material()

func setup(o: Dictionary) -> void:
	props = o
	z_index = 0

## Called once the entity is in the room.
func spawned() -> void:
	pass

func tick(_delta: float) -> void:
	pass

func prop(n: String, fallback: Variant) -> Variant:
	return props.get(n, fallback)

func aim_point() -> Vector3:
	return world_pos + Vector3(0, 0, aim_height)

func box_top() -> float:
	return world_pos.z + box_height

func box_contains(x: float, y: float, slack: float = 0.0) -> bool:
	return absf(x - world_pos.x) <= box_half.x + slack and absf(y - world_pos.y) <= box_half.y + slack

## Returns true if the hit did something. kind: punch, dash, stomp, homing, blast, fire, ice, cart, crush
func hit(_amount: int, _dir: Vector2, _kind: String, _source: Entity = null) -> bool:
	return false

func remember(value: Variant = true) -> void:
	if level:
		level.remember(key, value)

func depth() -> float:
	return world_pos.x + world_pos.y

## Update the node from world_pos. Call at the end of tick().
func sync() -> void:
	position = IsoUtils.world_to_screen(world_pos).round()
	z_index = clampi(int((depth() + draw_depth_bias) * 10.0) + 10, 1, 4000)
	if level == null or level.draw_area.has_point(position):
		queue_redraw()

## Like sync(), for things that look the same most of the time: draws again only if this number,
## the place or the opacity changed.
func sync_as(look: int) -> void:
	var now := Vector4(look, world_pos.x + world_pos.y * 1000.0, world_pos.z, opacity)
	if now == _seen_as:
		return
	if level.draw_area.has_point(IsoUtils.world_to_screen(world_pos)):
		_seen_as = now
	sync()

func ctx(extra_fx: int = 0) -> Color:
	return Sprites.ctx(world_pos.z, depth(), (fx | extra_fx) + reveal * 16, opacity)

func spr(n: String, offset: Vector2 = Vector2.ZERO) -> void:
	Sprites.draw(self, n, offset, ctx(), squash)

func draw_shadow(size_name: String = "", alpha: float = 1.0) -> void:
	var n := size_name if size_name != "" else shadow
	if n == "" or level == null:
		return
	var floor_z := level.floor_at(world_pos.x, world_pos.y, world_pos.z, self)
	if floor_z < -100.0:
		return
	Sprites.draw(self, n, Vector2(0, world_pos.z - floor_z), Sprites.ctx(floor_z, depth(), Sprites.Fx.SHADOW, alpha))

## For tall things: turns see-through while a hero or something important stands behind it.
## area is what the sprite covers around position. Call it every tick.
func make_way(area: Rect2, delta: float) -> void:
	_look_clock -= delta
	if _look_clock <= 0.0:
		_look_clock = randf_range(0.08, 0.14)
		_covering = bool(GameState.settings["see_through"]) and on_screen(60.0) and _hides_something(area)
	var goal := 0.5 if _covering else 1.0
	if opacity != goal:
		opacity = move_toward(opacity, goal, delta * 4.0)
		queue_redraw()

func _hides_something(area: Rect2) -> bool:
	var r := Rect2(area.position + position, area.size).grow_individual(0, 0, 0, -4)
	for e in level.active_entities():
		if e != self and (e.reveal > 0 or e is Player) and e.depth() < depth() - 0.5 and r.has_point(e.position - Vector2(0, 8)):
			return true
	return false

## Slide by (dx, dy) with wall collision. Returns true if something blocked the way.
func slide(dx: float, dy: float, keep_off_ledges: bool = false) -> bool:
	var blocked := false
	if dx != 0.0:
		if _can_step(dx, 0.0, keep_off_ledges):
			world_pos.x += dx
		else:
			blocked = true
	if dy != 0.0:
		if _can_step(0.0, dy, keep_off_ledges):
			world_pos.y += dy
		else:
			blocked = true
	return blocked

func _can_step(dx: float, dy: float, keep_off_ledges: bool) -> bool:
	var ax := signf(dx) * radius
	var ay := signf(dy) * radius
	for k: float in [-0.7, 0.0, 0.7]:
		var ox := ax if dx != 0.0 else k * radius
		var oy := ay if dy != 0.0 else k * radius
		var px := world_pos.x + ox
		var py := world_pos.y + oy
		if not level.blocked_at(px + dx, py + dy, world_pos.z, body_height, self, step_up):
			continue
		# The front must never go deeper into a wall, or falling past a ledge would lift you onto it.
		# The corners may already overlap one (so nothing gets stuck), and so may something buried in it.
		if k == 0.0:
			if not level.blocked_at(world_pos.x, world_pos.y, world_pos.z, body_height, self, step_up):
				return false
		elif not level.blocked_at(px, py, world_pos.z, body_height, self, step_up):
			return false
	if keep_off_ledges:
		var ahead := level.floor_at(world_pos.x + dx + ax, world_pos.y + dy + ay, world_pos.z, self)
		var t := level.terrain.tile_at(world_pos.x + dx + ax, world_pos.y + dy + ay)
		if ahead < world_pos.z - 10.0 or Tiles.is_liquid(t) or t == Tiles.SPIKES:
			return false
	return true

func nearest_player(max_dist: float, max_dz: float = 1000.0) -> Player:
	var best: Player = null
	var best_d := max_dist
	for p in level.players:
		if p.is_dead:
			continue
		var d := Vector2(p.world_pos.x - world_pos.x, p.world_pos.y - world_pos.y).length()
		if d < best_d and absf(p.world_pos.z - world_pos.z) <= max_dz:
			best_d = d
			best = p
	return best

func touching(p: Entity, reach: float, z_low: float = -6.0, z_high: float = 14.0) -> bool:
	if Vector2(p.world_pos.x - world_pos.x, p.world_pos.y - world_pos.y).length() > reach:
		return false
	var dz := p.world_pos.z - world_pos.z
	return dz >= z_low and dz <= z_high

func on_screen(margin: float = 24.0) -> bool:
	return level != null and level.view_rect().grow(margin).has_point(position)

func sfx(n: String) -> void:
	if on_screen(40.0):
		AudioManager.play_sfx(n)
