class_name ObjectDB
extends RefCounted

## Catalogue of everything that can be placed in a room. The level loader and the editor both read
## this table, so adding an entry here (plus its script) makes a new object available everywhere.
##
## props: [key, label, type, default, extra]   type = int (extra = [min, max]), bool, dir, pick (extra = names)

const FORMS := ["serpent", "bush", "phocid", "metal"]

const ALL := {
	# --- essentials
	"start": {"name": "Start", "cat": "Basics", "icon": "helio_default_head_1", "script": "", "unique": true},
	"goal": {"name": "Goal Ring", "cat": "Basics", "icon": "goal_0", "script": "goal", "props": [["exit", "Exit", "pick", "normal", ["normal", "secret"]]]},
	"checkpoint": {"name": "Checkpoint", "cat": "Basics", "icon": "checkpoint_on", "script": "checkpoint"},
	"door": {"name": "Door", "cat": "Basics", "icon": "door_s", "script": "door", "props": [["pair", "Pair no.", "int", 1, [1, 99]], ["face", "Faces", "dir", 2], ["locked", "Needs key", "bool", false], ["secret", "Secret style", "bool", false]]},
	"key": {"name": "Key", "cat": "Basics", "icon": "key_0", "script": "pickup"},
	"sign": {"name": "Sign", "cat": "Basics", "icon": "sign", "script": "sign", "props": [["text", "Message", "text", "HELLO!"]]},
	# --- treasure
	"coin": {"name": "Sun Coin", "cat": "Items", "icon": "coin_0", "script": "pickup"},
	"heart": {"name": "Heart", "cat": "Items", "icon": "heart", "script": "pickup"},
	"oneup": {"name": "Extra Life", "cat": "Items", "icon": "oneup", "script": "pickup"},
	"relic": {"name": "Relic", "cat": "Items", "icon": "relic_0", "script": "pickup", "props": [["index", "Number", "int", 1, [1, 3]]]},
	"form": {"name": "Form Orb", "cat": "Items", "icon": "orb_serpent", "script": "form_orb", "props": [["form", "Form", "pick", "serpent", ["serpent", "bush", "phocid", "metal", "time"]]]},
	"rockdust": {"name": "Rock Dust", "cat": "Items", "icon": "orb_rock", "script": "pickup"},
	"dashdust": {"name": "Dash Dust", "cat": "Items", "icon": "orb_dashdust", "script": "pickup"},
	"itembox": {"name": "Item Box", "cat": "Items", "icon": "block_item", "script": "item_box", "props": [["holds", "Holds", "pick", "coin", ["coin", "heart", "oneup", "rockdust", "dashdust", "key"]]]},
	# --- enemies
	"nibbler": {"name": "Nibbler", "cat": "Enemies", "icon": "nibbler_1", "script": "nibbler", "props": [["face", "Faces", "dir", 2]]},
	"hopper": {"name": "Hopper", "cat": "Enemies", "icon": "hopper_1", "script": "hopper"},
	"buzzfly": {"name": "Buzzfly", "cat": "Enemies", "icon": "buzzfly_1", "script": "buzzfly"},
	"spitter": {"name": "Spitter", "cat": "Enemies", "icon": "spitter_1", "script": "spitter"},
	"spikeback": {"name": "Spikeback", "cat": "Enemies", "icon": "spikeback_out_1", "script": "spikeback", "props": [["face", "Faces", "dir", 1]]},
	"knight": {"name": "Shield Knight", "cat": "Enemies", "icon": "knight_head_1", "script": "knight", "props": [["face", "Faces", "dir", 2]]},
	"boss": {"name": "King Ribbit", "cat": "Enemies", "icon": "ribbit_1", "script": "king_ribbit", "unique": true},
	# --- gimmicks
	"spring": {"name": "Spring", "cat": "Gimmicks", "icon": "spring_red", "script": "spring", "props": [["power", "Power", "int", 1, [1, 3]], ["aim", "Throws", "pick", "up", ["up", "up-right", "down-right", "down-left", "up-left"]]]},
	"lantern": {"name": "Homing Lantern", "cat": "Gimmicks", "icon": "lantern_0", "script": "lantern", "z": 2},
	"platform": {"name": "Moving Platform", "cat": "Gimmicks", "icon": "plat_wood_1", "script": "platform", "z": 0, "props": [["size", "Size", "int", 2, [1, 2]], ["dx", "Move ↘", "int", 4, [-24, 24]], ["dy", "Move ↙", "int", 0, [-24, 24]], ["dz", "Move ↑", "int", 0, [-10, 10]], ["speed", "Speed", "int", 4, [1, 12]], ["mode", "Mode", "pick", "loop", ["loop", "ride", "switch"]], ["ch", "Channel", "int", 1, [1, 9]]]},
	"cart": {"name": "Minecart", "cat": "Gimmicks", "icon": "cart_x", "script": "minecart", "props": [["face", "Heads", "dir", 1], ["speed", "Speed", "int", 13, [6, 20]]]},
	"switch": {"name": "Switch", "cat": "Gimmicks", "icon": "button_up", "script": "floor_switch", "props": [["ch", "Channel", "int", 1, [1, 9]], ["timer", "Seconds (0=stay)", "int", 0, [0, 30]], ["hold", "Only while held", "bool", false]]},
	"gate": {"name": "Gate", "cat": "Gimmicks", "icon": "gate_s", "script": "gate", "props": [["ch", "Channel", "int", 1, [1, 9]], ["face", "Faces", "dir", 2]]},
	"fan": {"name": "Updraft Fan", "cat": "Gimmicks", "icon": "fan", "script": "fan", "props": [["power", "Height", "int", 4, [1, 8]]]},
	"cracked": {"name": "Cracked Rock", "cat": "Gimmicks", "icon": "block_cracked", "script": "breakable", "props": [["tall", "Height", "int", 1, [1, 3]]]},
	"bolted": {"name": "Bolted Crate", "cat": "Gimmicks", "icon": "block_bolted", "script": "breakable", "props": [["holds", "Holds", "pick", "coins", ["coins", "heart", "oneup", "dashdust", "rockdust"]]]},
	"bramble": {"name": "Bramble", "cat": "Gimmicks", "icon": "bramble", "script": "breakable", "props": [["tall", "Height", "int", 1, [1, 3]]]},
	"iceblock": {"name": "Ice Block", "cat": "Gimmicks", "icon": "block_ice", "script": "breakable", "props": [["tall", "Height", "int", 1, [1, 3]]]},
	# --- hazards
	"spiketrap": {"name": "Spike Trap", "cat": "Hazards", "icon": "tspike_up", "script": "spike_trap", "props": [["delay", "Start delay", "int", 0, [0, 9]]]},
	"flame": {"name": "Flame Jet", "cat": "Hazards", "icon": "flame_0", "script": "flame_jet", "props": [["delay", "Start delay", "int", 0, [0, 9]]]},
	"crusher": {"name": "Crusher", "cat": "Hazards", "icon": "crusher", "script": "crusher"},
	"boulder": {"name": "Boulder Chute", "cat": "Hazards", "icon": "boulder_0", "script": "boulder_chute", "props": [["face", "Rolls", "dir", 1], ["every", "Every (sec)", "int", 3, [1, 12]]]},
	# --- scenery
	"tree": {"name": "Tree", "cat": "Scenery", "icon": "deco_tree", "script": "scenery"},
	"palm": {"name": "Palm", "cat": "Scenery", "icon": "deco_palm", "script": "scenery"},
	"bush": {"name": "Bush", "cat": "Scenery", "icon": "deco_bush", "script": "scenery"},
	"mushroom": {"name": "Mushroom", "cat": "Scenery", "icon": "deco_mushroom", "script": "scenery"},
	"rock": {"name": "Rock", "cat": "Scenery", "icon": "deco_rock", "script": "scenery"},
	"barrel": {"name": "Barrel", "cat": "Scenery", "icon": "deco_barrel", "script": "breakable"},
	"crystal": {"name": "Crystal", "cat": "Scenery", "icon": "deco_crystal", "script": "scenery"},
	"lamp": {"name": "Lamp", "cat": "Scenery", "icon": "deco_lamp", "script": "scenery"},
	"pine": {"name": "Pine", "cat": "Scenery", "icon": "deco_pine", "script": "scenery"},
	"snowman": {"name": "Snowman", "cat": "Scenery", "icon": "deco_snowman", "script": "scenery"},
	"statue": {"name": "Statue", "cat": "Scenery", "icon": "deco_statue", "script": "scenery"},
	"pillar": {"name": "Pillar", "cat": "Scenery", "icon": "deco_pillar", "script": "scenery"},
	"torch": {"name": "Torch", "cat": "Scenery", "icon": "deco_torch", "script": "scenery"},
	"banner": {"name": "Banner", "cat": "Scenery", "icon": "deco_banner", "script": "scenery"},
}
const CATEGORIES: Array[String] = ["Basics", "Items", "Enemies", "Gimmicks", "Hazards", "Scenery"]
## How things show up behind walls. Scenery is left out, and enemies set it themselves.
const REVEAL := {
	"goal": Sprites.Reveal.WAY, "checkpoint": Sprites.Reveal.WAY, "door": Sprites.Reveal.WAY, "gate": Sprites.Reveal.WAY, "sign": Sprites.Reveal.WAY, "switch": Sprites.Reveal.WAY,
	"coin": Sprites.Reveal.TREASURE, "heart": Sprites.Reveal.TREASURE, "oneup": Sprites.Reveal.TREASURE, "relic": Sprites.Reveal.TREASURE, "form": Sprites.Reveal.TREASURE,
	"rockdust": Sprites.Reveal.TREASURE, "dashdust": Sprites.Reveal.TREASURE, "itembox": Sprites.Reveal.TREASURE, "key": Sprites.Reveal.TREASURE,
	"spring": Sprites.Reveal.GIMMICK, "lantern": Sprites.Reveal.GIMMICK, "platform": Sprites.Reveal.GIMMICK, "cart": Sprites.Reveal.GIMMICK, "fan": Sprites.Reveal.GIMMICK,
	"cracked": Sprites.Reveal.GIMMICK, "bolted": Sprites.Reveal.TREASURE, "bramble": Sprites.Reveal.HAZARD, "iceblock": Sprites.Reveal.GIMMICK,
	"spiketrap": Sprites.Reveal.HAZARD, "flame": Sprites.Reveal.HAZARD, "crusher": Sprites.Reveal.HAZARD, "boulder": Sprites.Reveal.HAZARD,
}
const ENEMY_SCRIPTS := ["nibbler", "hopper", "buzzfly", "spitter", "spikeback", "knight", "king_ribbit"]

static func info(type: String) -> Dictionary:
	return ALL.get(type, {})

static func in_category(cat: String) -> Array[String]:
	var out: Array[String] = []
	for k: String in ALL:
		if ALL[k]["cat"] == cat:
			out.append(k)
	return out

static func defaults(type: String) -> Dictionary:
	var out := {}
	for p: Array in info(type).get("props", []):
		out[p[0]] = p[3]
	if info(type).has("z"):
		out["z"] = info(type)["z"]
	return out

static func create(type: String) -> Entity:
	var s := str(info(type).get("script", ""))
	if s == "":
		return null
	var folder := "enemies" if s in ENEMY_SCRIPTS else "objects"
	var e: Entity = (load("res://scripts/%s/%s.gd" % [folder, s]) as GDScript).new()
	e.reveal = REVEAL.get(type, Sprites.Reveal.NONE)
	return e
