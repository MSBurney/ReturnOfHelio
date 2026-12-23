class_name Themes
extends RefCounted

## Visual themes: which tile sheet, backdrop and default music a room uses.
## "shade" and "light" color the ground below and above the heroes.
## "sea" voids are filled with liquid at height -1; "abyss" voids fade into darkness.

const ALL := {
	"grass": {"shade": Color("5c74b0"), "light": Color("fffbd0"), "name": "Hills", "bg": "sea", "void": "sea", "music": "grass", "parallax": 1.0},
	"mine": {"shade": Color("5a4678"), "light": Color("ffd890"), "name": "Mine", "bg": "shaft", "void": "abyss", "music": "mine", "parallax": 0.5},
	"ice": {"shade": Color("6878c8"), "light": Color("ffffff"), "name": "Ice", "bg": "icesea", "void": "sea", "music": "ice", "parallax": 1.0},
	"keep": {"shade": Color("604880"), "light": Color("ffc8a0"), "name": "Keep", "bg": "lava", "void": "sea", "music": "keep", "parallax": 1.0},
	"fort": {"shade": Color("5868a8"), "light": Color("fff0d0"), "name": "Fort", "bg": "sea", "void": "sea", "music": "keep", "parallax": 1.0, "tiles": "keep"},
	"temple": {"shade": Color("485098"), "light": Color("ffe8c0"), "name": "Temple", "bg": "stars", "void": "abyss", "music": "temple", "parallax": 0.35},
}
const MUSIC: Array[String] = ["", "grass", "mine", "ice", "keep", "temple", "boss", "map", "title", "credits"]

static func info(theme: String) -> Dictionary:
	return ALL.get(theme, ALL["grass"])

static func names() -> Array:
	return ALL.keys()
