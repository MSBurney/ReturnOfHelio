class_name Sprites
extends RefCounted

## The shared sprite sheet. Every sprite is stored with its own origin, so callers only give a point.
## Regenerate the sheet with tools/art/gen_sprites.py, or paint over assets/gfx/sprites.png directly.

enum Fx { NONE = 0, FLASH = 2, FROZEN = 4, STAR = 6, SHADOW = 8, GREY = 10, MARK = 12, BEHIND = 14 }   ## BEHIND: only shows behind walls
const HERO := 1                    ## add to an effect to show a blue silhouette through walls
## Things worth knowing about shine through walls in the colour of their kind. Times 16, on top of the effect.
enum Reveal { NONE, FOE, TREASURE, WAY, GIMMICK, HAZARD }

static var _tex: Texture2D
static var _map: Dictionary = {}
static var _mat: ShaderMaterial

static func texture() -> Texture2D:
	if _tex == null:
		_tex = load("res://assets/gfx/sprites.png")
		_map = JSON.parse_string(FileAccess.get_file_as_string("res://assets/gfx/sprites.json"))
	return _tex

static func has(n: String) -> bool:
	texture()
	return _map.has(n)

## Material shared by everything that stands in the world.
static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/entity.gdshader")
	return _mat

## Draw context for the entity shader: feet height, depth along the view, effect and opacity.
static func ctx(feet_z: float, depth: float, fx: int = 0, alpha: float = 1.0) -> Color:
	return Color((feet_z + 256.0) / 1024.0, maxf(depth, 0.0) / 1024.0, fx / 16.0, alpha)

static func region(n: String) -> Rect2:
	texture()
	var m: Array = _map.get(n, [0, 0, 1, 1, 0, 0])
	return Rect2(m[0], m[1], m[2], m[3])

## Where a sprite lies around the point it is drawn at.
static func area(n: String) -> Rect2:
	texture()
	var m: Array = _map.get(n, [0, 0, 1, 1, 0, 0])
	return Rect2(m[4], m[5], m[2], m[3])

static func draw(ci: CanvasItem, n: String, at: Vector2, color: Color = Color.WHITE, scale: Vector2 = Vector2.ONE) -> void:
	texture()
	var m: Variant = _map.get(n)
	if m == null:
		return
	var pos := Vector2(m[4], m[5]) * scale + at
	ci.draw_texture_rect_region(_tex, Rect2(pos.round(), (Vector2(m[2], m[3]) * scale).round()), Rect2(m[0], m[1], m[2], m[3]), color)

## Centre a sprite in a box (used by menus and the editor palette).
static func draw_icon(ci: CanvasItem, n: String, box: Rect2, color: Color = Color.WHITE, fit: bool = true) -> void:
	texture()
	var m: Variant = _map.get(n)
	if m == null:
		return
	var size := Vector2(m[2], m[3])
	if fit:
		var k := minf(box.size.x / size.x, box.size.y / size.y)
		if k < 1.0:
			size *= k
	ci.draw_texture_rect_region(_tex, Rect2((box.get_center() - size * 0.5).round(), size.round()), Rect2(m[0], m[1], m[2], m[3]), color)
