class_name Themes
extends RefCounted

## Visual themes: which tile sheet, backdrop and default music a room uses.
## "sea" voids are filled with liquid at height -1; "abyss" voids fade into darkness.

const ALL := {
	"grass": {"name": "Hills", "bg": "sea", "void": "sea", "music": "grass", "parallax": 1.0},
	"mine": {"name": "Mine", "bg": "shaft", "void": "abyss", "music": "mine", "parallax": 0.5},
	"ice": {"name": "Ice", "bg": "icesea", "void": "sea", "music": "ice", "parallax": 1.0},
	"keep": {"name": "Keep", "bg": "lava", "void": "sea", "music": "keep", "parallax": 1.0},
	"fort": {"name": "Fort", "bg": "sea", "void": "sea", "music": "keep", "parallax": 1.0, "tiles": "keep"},
	"temple": {"name": "Temple", "bg": "stars", "void": "abyss", "music": "temple", "parallax": 0.35},
}
const MUSIC: Array[String] = ["", "grass", "mine", "ice", "keep", "temple", "boss", "map", "title", "credits"]

static func info(theme: String) -> Dictionary:
	return ALL.get(theme, ALL["grass"])

static func names() -> Array:
	return ALL.keys()
