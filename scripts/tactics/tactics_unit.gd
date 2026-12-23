class_name TacticsUnit
extends Entity

## A unit on the battlefield: shows a TacticsBoard.Unit using the characters from the platform levels.

const HOVER := 9.0                ## how high flying enemies float

var unit: TacticsBoard.Unit
var face := Vector2(1, -1)
var anim := "idle"
var lift := 0.0                   ## height above the ground while hopping
var flash := 0.0
var fade := 1.0
var hero: HeroPose = null
var model: Enemy = null           ## borrowed for its pose, never added to the scene
var _t := 0.0

func show_unit(u: TacticsBoard.Unit, look: Variant) -> void:
	unit = u
	_t = randf() * 3.0
	if look is Array:
		hero = HeroPose.new()
		hero.who = look[0]
		hero.form = look[1]
	else:
		model = ObjectDB.create(str(look)) as Enemy
		model.setup({})
	face = Vector2(1, -1) if u.side == TacticsBoard.HERO else Vector2(-1, 1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(model):
		model.free()

func place(cell: Vector2i, ground: float) -> void:
	world_pos = Tiles.cell_center(cell.x, cell.y, ground)
	home = world_pos
	sync()

func look_at_cell(c: Vector2i) -> void:
	var d := Vector2(c - unit.cell)
	if d != Vector2.ZERO:
		face = d

func strike_pose(on: bool) -> void:
	if hero:
		hero.punch[1] = 1.0 if on else 0.0
		hero.punch_reach = 16.0
	elif model is ShieldKnight:
		(model as ShieldKnight).s = ShieldKnight.S.SWING if on else ShieldKnight.S.MARCH
	elif model is Nibbler:
		(model as Nibbler).s = Nibbler.S.LUNGE if on else Nibbler.S.values()[0]
	elif model is Spikeback:
		(model as Spikeback).s = Spikeback.S.CURL if on else Spikeback.S.WALK
	elif model is Spitter:
		model.set("_puff", 1.0 if on else 0.0)

func _process(delta: float) -> void:
	if unit == null:
		return
	flash = maxf(flash - delta, 0.0)
	squash = squash.lerp(Vector2.ONE, clampf(delta * 10.0, 0.0, 1.0))
	if not unit.frozen:
		_t += delta
	if hero:
		hero.time = _t
		hero.stride = _t * 16.0
	else:
		model.clock = _t
		model.stride = _t * 12.0 if anim == "walk" else 0.0
		model.set("_grounded", anim != "jump")
	fx = Sprites.Fx.NONE
	if flash > 0.0:
		fx = Sprites.Fx.FLASH
	elif unit.frozen:
		fx = Sprites.Fx.FROZEN if unit.trouble != "ASLEEP" else Sprites.Fx.GREY
	elif unit.acted:
		fx = Sprites.Fx.GREY
	opacity = fade
	sync()

func _draw() -> void:
	if unit == null:
		return
	Sprites.draw(self, "shadow_m", Vector2.ZERO, Sprites.ctx(world_pos.z, depth(), Sprites.Fx.SHADOW))
	var up := lift + (HOVER + sin(_t * 4.0) * 1.5 if (model or unit.side == TacticsBoard.FOE) and unit.flies else 0.0)
	var at := Vector2(0, -up).round()
	if hero:
		hero.draw(self, anim, Puppet.facing(face), ctx(), 1.0, at, squash)
		return
	if model is Spitter:
		spr("spitter_base", at)
	model.puppet.clear()
	model.pose()
	model.puppet.draw(self, Puppet.facing(face), ctx(), at, squash)
