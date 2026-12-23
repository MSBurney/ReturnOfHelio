class_name Scenery
extends Entity

const SHAPES := {   # sprite, collision half size (0 = walk through), shadow
	"tree": ["deco_tree", 0.45, "shadow_l"], "palm": ["deco_palm", 0.35, "shadow_m"], "bush": ["deco_bush", 0.0, "shadow_l"],
	"mushroom": ["deco_mushroom", 0.4, "shadow_m"], "rock": ["deco_rock", 0.7, "shadow_l"], "crystal": ["deco_crystal", 0.5, "shadow_m"],
	"lamp": ["deco_lamp", 0.25, "shadow_s"], "pine": ["deco_pine", 0.4, "shadow_l"], "snowman": ["deco_snowman", 0.5, "shadow_m"],
	"statue": ["deco_statue", 0.6, "shadow_l"], "pillar": ["deco_pillar", 0.7, "shadow_l"], "torch": ["deco_torch", 0.25, "shadow_s"], "banner": ["deco_banner", 0.2, "shadow_s"],
}
var type := "tree"

func setup(o: Dictionary) -> void:
	super.setup(o)
	type = o["t"]
	var s: Array = SHAPES.get(type, SHAPES["tree"])
	shadow = s[2]
	if s[1] > 0.0:
		is_box = true
		box_half = Vector2(s[1], s[1])
		box_height = 60.0 if type != "rock" and type != "mushroom" else 13.0

func tick(delta: float) -> void:
	if box_height > 20.0 or type == "bush":
		make_way(Sprites.area(SHAPES[type][0]), delta)
	if type == "torch":
		sync()

func stepped_on(p: Player) -> void:
	if type == "mushroom":
		p.launch(185.0)
		AudioManager.play_sfx("spring")
		level.effects.puff(p.world_pos, 5)

func _draw() -> void:
	draw_shadow()
	spr(SHAPES.get(type, SHAPES["tree"])[0])
	if type == "torch":
		spr("flame_%d" % (int(Time.get_ticks_msec() / 90.0) % 2), Vector2(0, -19))
