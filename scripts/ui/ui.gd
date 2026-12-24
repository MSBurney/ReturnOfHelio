class_name UI
extends RefCounted

## Pixel text, window frames and shared colours.

const WHITE := Color("fcfcfc")
const DIM := Color("7c7c7c")
const GOLD := Color("f8b800")
const SKY := Color("a4e4fc")
const PINK := Color("f85898")
const GREEN := Color("58d854")
const SCREEN := Vector2(426, 240)

## Gamepad buttons are letters of the font (tools/art/gen_ui.py), each with this invisible mark in front, so that
## texts without any are not searched. InputManager puts them into texts and sets their colours.
const PAD_MARK := "\uE0FF"
static var pad_colors: Dictionary = {}

static var _font: Font
static var _win: Texture2D
static var _icons: Texture2D
const ICONS := ["draw", "erase", "fill", "rect", "up", "down", "move", "undo", "redo", "play", "stop", "save", "menu", "room", "pick", "help", "grid", "map", "copy"]

static func font() -> Font:
	if _font == null:
		_font = load("res://assets/gfx/font8.fnt")
	return _font

static func width(s: String) -> float:
	return font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x

## p is the top-left corner of the text.
static func text(ci: CanvasItem, s: String, p: Vector2, color: Color = WHITE, shade: bool = true) -> void:
	var q := p.round() + Vector2(0, 8)
	if shade:
		for o: Vector2 in [Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
			ci.draw_string(font(), q + o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.BLACK)
	ci.draw_string(font(), q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)
	if s.contains(PAD_MARK):
		for i in range(1, s.length()):
			if s[i - 1] == PAD_MARK:
				ci.draw_string(font(), q + Vector2(width(s.left(i)), 0), s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, pad_colors.get(s[i], Color("d8d8d8")))

static func center(ci: CanvasItem, s: String, p: Vector2, color: Color = WHITE, shade: bool = true) -> void:
	text(ci, s, p - Vector2(width(s) * 0.5, 0), color, shade)

static func right(ci: CanvasItem, s: String, p: Vector2, color: Color = WHITE, shade: bool = true) -> void:
	text(ci, s, p - Vector2(width(s), 0), color, shade)

## Word wrap to a pixel width.
static func wrap(s: String, w: float) -> PackedStringArray:
	var out: PackedStringArray = []
	for para in s.split("\n"):
		var line := ""
		for word in para.split(" "):
			var t := word if line == "" else line + " " + word
			if width(t) > w and line != "":
				out.append(line)
				line = word
			else:
				line = t
		out.append(line)
	return out

## Framed window. style: 0 menu blue, 1 dark, 2 red/gold, 3 teal
static func window(ci: CanvasItem, r: Rect2, style: int = 0) -> void:
	if _win == null:
		_win = load("res://assets/gfx/windows.png")
	r = Rect2(r.position.round(), r.size.round())
	var o := Vector2(style * 24, 0)
	var xs := [0.0, 8.0, r.size.x - 8.0]
	var ys := [0.0, 8.0, r.size.y - 8.0]
	var ws := [8.0, r.size.x - 16.0, 8.0]
	var hs := [8.0, r.size.y - 16.0, 8.0]
	for j in 3:
		for i in 3:
			ci.draw_texture_rect_region(_win, Rect2(r.position + Vector2(xs[i], ys[j]), Vector2(ws[i], hs[j])), Rect2(o + Vector2(i * 8, j * 8), Vector2(8, 8)))

static func icon(ci: CanvasItem, n: String, p: Vector2, color: Color = Color.WHITE) -> void:
	if _icons == null:
		_icons = load("res://assets/gfx/icons.png")
	ci.draw_texture_rect_region(_icons, Rect2(p.round(), Vector2(16, 16)), Rect2(ICONS.find(n) * 16, 0, 16, 16), color)

static func time_text(t: float) -> String:
	return "%d:%02d.%02d" % [int(t / 60.0), int(t) % 60, int(fmod(t, 1.0) * 100.0)]
