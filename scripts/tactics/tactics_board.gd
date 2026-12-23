class_name TacticsBoard
extends RefCounted

## The rules of a tactical battle: units, terrain, movement, damage and the enemy's decisions.
## Nothing here draws or waits, so whole battles can be played out instantly in a test.
## There is no luck involved: what the forecast shows is exactly what happens.

const HERO := 0
const FOE := 1

## Everyone who can take part. "look": [HeroPose name, form], or an enemy from ObjectDB.
## The hero's name and look are replaced by whoever player one plays as.
const CLASSES := {
	"hero": {"name": "Helio", "hp": 16, "atk": 7, "def": 2, "move": 5, "range": [1, 1], "flies": true, "skill": "FLIES", "look": ["helio", "default"]},
	"anigi": {"name": "Anigi", "hp": 14, "atk": 6, "def": 1, "move": 4, "range": [1, 2], "leader": true, "skill": "RALLY", "look": ["anigi", "default"]},
	"fire_dragon": {"name": "Fire Dragon", "hp": 13, "atk": 8, "def": 1, "move": 4, "range": [1, 2], "element": "fire", "look": ["fire", "default"]},
	"ice_dragon": {"name": "Ice Dragon", "hp": 16, "atk": 7, "def": 2, "move": 4, "range": [1, 1], "element": "ice", "skill": "FREEZE", "look": ["ice", "default"]},
	"stone_dragon": {"name": "Stone Dragon", "hp": 19, "atk": 7, "def": 3, "move": 3, "range": [1, 1], "look": ["stone", "default"]},
	"wind_dragon": {"name": "Wind Dragon", "hp": 12, "atk": 7, "def": 1, "move": 6, "range": [1, 1], "element": "wind", "flies": true, "skill": "FLIES", "look": ["wind", "default"]},
	"knight": {"name": "Shield Knight", "hp": 18, "atk": 7, "def": 3, "move": 3, "range": [1, 1], "look": "knight"},
	"buzzfly": {"name": "Buzzfly", "hp": 10, "atk": 6, "def": 1, "move": 5, "range": [1, 1], "element": "wind", "flies": true, "skill": "FLIES", "look": "buzzfly"},
	"spitter": {"name": "Spitter", "hp": 10, "atk": 6, "def": 0, "move": 3, "range": [1, 2], "element": "fire", "look": "spitter"},
	"hopper": {"name": "Hopper", "hp": 13, "atk": 6, "def": 1, "move": 4, "range": [1, 1], "element": "ice", "look": "hopper"},
	"spikeback": {"name": "Spikeback", "hp": 13, "atk": 6, "def": 3, "move": 3, "range": [1, 1], "skill": "SPIKES", "look": "spikeback"},
	"nibbler": {"name": "Nibbler", "hp": 10, "atk": 5, "def": 1, "move": 4, "range": [1, 1], "look": "nibbler"},
	# --- angels
	"guardian": {"name": "Guardian Angel", "hp": 14, "atk": 6, "def": 2, "move": 3, "range": [1, 1], "look": ["guardian", "default"]},
	"archangel": {"name": "Archangel", "hp": 17, "atk": 7, "def": 2, "move": 4, "range": [1, 2], "element": "wind", "look": ["archangel", "default"]},
	"cherub": {"name": "Cherub", "hp": 9, "atk": 5, "def": 0, "move": 5, "range": [2, 2], "flies": true, "skill": "HEAL", "look": ["cherub", "default"]},
	# --- demons
	"wrath_demon": {"name": "Wrath Demon", "hp": 14, "atk": 6, "def": 1, "move": 4, "range": [1, 1], "element": "fire", "skill": "RAGE", "look": ["wrath", "default"]},
	"sloth_demon": {"name": "Sloth Demon", "hp": 18, "atk": 5, "def": 1, "move": 2, "range": [1, 1], "skill": "SLEEP", "look": ["sloth", "default"]},
}
const HEALS := 6                   ## what one HEAL gives back
const RAGE := 3                    ## extra attack below half health
const STOPS := {"FREEZE": "FROZEN", "SLEEP": "ASLEEP"}     ## skills that cost the target its next turn

## One character per cell in data/battles.json. cost 0 = only flying units can enter.
const TERRAIN := {
	".": {"name": "PLAIN", "cost": 1, "cover": 0, "heal": 0},
	"f": {"name": "FOREST", "cost": 2, "cover": 1, "heal": 0},
	"h": {"name": "FORT", "cost": 1, "cover": 2, "heal": 3},
	"b": {"name": "BRIDGE", "cost": 1, "cover": 0, "heal": 0},
	"w": {"name": "WATER", "cost": 0, "cover": 0, "heal": 0},
	"r": {"name": "ROCK", "cost": 0, "cover": 0, "heal": 0},
}
const BEATS := {"fire": "ice", "ice": "wind", "wind": "fire"}
## Enemy health multiplier and attack change for each choice under Options > Battles.
const LEVELS := {"Easy": [0.7, -2], "Normal": [0.85, -1], "Hard": [1.0, 0]}
## Experience. Everyone keeps what they earned; whoever is still standing at the end gets a bonus.
const XP_LEVEL := 100
const MAX_LEVEL := 5
const XP_HIT := 12
const XP_DEFEAT := 25              ## on top of the hit; twice that for a leader
const XP_RALLY := 12
const XP_WIN := 30
const STRONG := 1.5
const WEAK := 0.75

class Unit:
	var kind := ""
	var name := ""
	var side := 0
	var hp := 1
	var max_hp := 1
	var atk := 1
	var def := 0
	var move := 1
	var reach_min := 1
	var reach_max := 1
	var element := ""
	var skill := ""
	var flies := false
	var leader := false
	var holds := false            ## stays put until someone comes within reach
	var level := 1
	var xp := 0                   ## earned in this battle
	var cell := Vector2i.ZERO
	var acted := false
	var frozen := false           ## loses its next turn and cannot strike back
	var thawed := false           ## cannot be stopped again right away
	var trouble := ""             ## what stopped it: FROZEN or ASLEEP
	func alive() -> bool:
		return hp > 0
	func raging() -> bool:
		return skill == "RAGE" and hp * 2 < max_hp
	func power() -> int:
		return atk + (RAGE if raging() else 0)

var w := 0
var h := 0
var rows: Array = []
var units: Array[Unit] = []
var turn := 1
var difficulty := "Hard"
var usual := 0                    ## average experience of the army, for newcomers
var survive := 0                  ## holding out this many turns also wins; 0 = no such goal

## army: unit kind -> experience earned so far, see GameState.army.
func _init(battle: Dictionary, how_hard: String = "Hard", army: Dictionary = {}) -> void:
	# Someone new joins with as much experience as the others have on average.
	usual = 0
	for n: int in army.values():
		usual += n
	usual /= maxi(army.size(), 1)
	survive = int(battle.get("survive", 0))
	difficulty = how_hard if LEVELS.has(how_hard) else "Normal"
	rows = battle["map"]
	h = rows.size()
	w = str(rows[0]).length()
	for side in 2:
		for d: Dictionary in battle["party" if side == HERO else "foes"]:
			var u := add(d, side)
			raise_to(u, int(d.get("level", 1)) if side == FOE else level_for(int(army.get(u.kind, usual))))
			u.hp = u.max_hp

func add(d: Dictionary, side: int) -> Unit:
	var c: Dictionary = CLASSES[d["unit"]]
	var u := Unit.new()
	u.kind = d["unit"]
	u.side = side
	u.name = c["name"]
	u.max_hp = c["hp"]
	u.hp = u.max_hp
	u.atk = c["atk"]
	if side == FOE:
		u.max_hp = maxi(roundi(u.max_hp * LEVELS[difficulty][0]), 1)
		u.hp = u.max_hp
		u.atk = maxi(u.atk + int(LEVELS[difficulty][1]), 1)
	u.def = c["def"]
	u.move = c["move"]
	u.reach_min = c["range"][0]
	u.reach_max = c["range"][1]
	u.element = c.get("element", "")
	u.skill = c.get("skill", "")
	u.flies = c.get("flies", false)
	u.leader = d.get("leader", c.get("leader", false))
	u.holds = d.get("holds", false)
	u.cell = Vector2i(int(d["at"][0]), int(d["at"][1]))
	units.append(u)
	return u

static func level_for(xp: int) -> int:
	return clampi(1 + xp / XP_LEVEL, 1, MAX_LEVEL)

## What a level adds in total: [health, attack, defense]. The same for friend and foe.
static func growth(level: int) -> Array[int]:
	return [2 * (level - 1), level / 2, (level - 1) / 2]

func raise_to(u: Unit, level: int) -> void:
	var was := growth(u.level)
	var now := growth(level)
	u.level = level
	u.max_hp += now[0] - was[0]
	u.atk += now[1] - was[1]
	u.def += now[2] - was[2]

# ------------------------------------------------------------------ looking things up
func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h

func terrain(c: Vector2i) -> Dictionary:
	return TERRAIN.get(str(rows[c.y])[c.x], TERRAIN["."])

func unit_at(c: Vector2i) -> Unit:
	for u in units:
		if u.alive() and u.cell == c:
			return u
	return null

func side_units(side: int) -> Array[Unit]:
	var out: Array[Unit] = []
	for u in units:
		if u.side == side and u.alive():
			out.append(u)
	return out

static func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

## Flying units ignore the ground: every cell costs 1, but they get no cover either.
func cover(u: Unit, c: Vector2i) -> int:
	return 0 if u.flies else int(terrain(c)["cover"])

func leader(side: int) -> Unit:
	for u in units:
		if u.side == side and u.leader:
			return u
	return null

# ------------------------------------------------------------------ moving
## Every cell a unit can get to: cell -> [cost, previous cell]. Allies can be passed, enemies cannot.
func flood(u: Unit, limit: int) -> Dictionary:
	var out := {u.cell: [0, u.cell]}
	var open: Array[Vector2i] = [u.cell]
	while not open.is_empty():
		var best := 0
		for i in open.size():
			if out[open[i]][0] < out[open[best]][0]:
				best = i
		var c: Vector2i = open.pop_at(best)
		for d in Tiles.DIRS:
			var n := c + d
			if not inside(n):
				continue
			var cost := 1 if u.flies else int(terrain(n)["cost"])
			if cost == 0:
				continue
			var there := unit_at(n)
			if there and there.side != u.side:
				continue
			var total: int = out[c][0] + cost
			if total <= limit and (not out.has(n) or total < out[n][0]):
				out[n] = [total, c]
				if n not in open:
					open.append(n)
	return out

## The cells a unit may end its move on, its own included.
func destinations(u: Unit) -> Dictionary:
	var out := flood(u, u.move)
	for c: Vector2i in out.keys():
		if c != u.cell and unit_at(c):
			out.erase(c)
	return out

func path(u: Unit, to: Vector2i) -> Array[Vector2i]:
	var f := flood(u, u.move)
	var out: Array[Vector2i] = []
	if not f.has(to):
		return out
	while to != u.cell:
		out.push_front(to)
		to = f[to][1]
	return out

# ------------------------------------------------------------------ fighting
func in_reach(u: Unit, from: Vector2i, c: Vector2i) -> bool:
	var d := distance(from, c)
	return d >= u.reach_min and d <= u.reach_max

func targets(u: Unit, from: Vector2i) -> Array[Unit]:
	var out: Array[Unit] = []
	for o in units:
		if o.alive() and o.side != u.side and in_reach(u, from, o.cell):
			out.append(o)
	return out

## Every cell a unit could strike this turn, wherever it walks.
func threat(u: Unit) -> Dictionary:
	var out := {}
	for c: Vector2i in destinations(u):
		for dy in range(-u.reach_max, u.reach_max + 1):
			for dx in range(-u.reach_max, u.reach_max + 1):
				var t := c + Vector2i(dx, dy)
				if inside(t) and in_reach(u, c, t):
					out[t] = true
	return out

static func advantage(a: Unit, d: Unit) -> float:
	if a.element == "" or d.element == "":
		return 1.0
	if BEATS[a.element] == d.element:
		return STRONG
	return WEAK if BEATS[d.element] == a.element else 1.0

func damage(a: Unit, d: Unit, d_cell: Vector2i) -> int:
	return maxi(roundi(maxi(a.power() - d.def - cover(d, d_cell), 1) * advantage(a, d)), 1)

## What will happen if a attacks d from a cell. Attacks always land.
func forecast(a: Unit, from: Vector2i, d: Unit) -> Dictionary:
	var hit := mini(damage(a, d, d.cell), d.hp)
	var kills := hit >= d.hp
	var back := 0
	if not kills and not d.frozen and in_reach(d, d.cell, from):
		var full := d.skill == "SPIKES" and distance(from, d.cell) == 1
		back = mini(ceili(damage(d, a, from) * (1.0 if full else 0.5)), a.hp)
	return {"hit": hit, "kills": kills, "back": back, "dies": back >= a.hp, "edge": advantage(a, d),
		"freezes": STOPS.has(a.skill) and not kills and back < a.hp and not d.thawed and not d.frozen}

func attack(a: Unit, d: Unit) -> Dictionary:
	var f := forecast(a, a.cell, d)
	d.hp -= f["hit"]
	a.hp -= f["back"]
	settle(a, d, f)
	return f

## What an attack leaves behind, once the damage has been dealt.
func settle(a: Unit, d: Unit, f: Dictionary) -> void:
	if f["freezes"]:
		d.frozen = true
		d.trouble = STOPS[a.skill]
	a.xp += XP_HIT + ((XP_DEFEAT * (2 if d.leader else 1)) if f["kills"] else 0)
	if f["dies"]:
		d.xp += XP_DEFEAT
	a.acted = true

## Allies next to a cell that have already acted and could be sent out again.
func rally_targets(u: Unit, from: Vector2i) -> Array[Unit]:
	var out: Array[Unit] = []
	if u.skill == "RALLY":
		for o in side_units(u.side):
			if o != u and o.acted and not o.frozen and distance(from, o.cell) == 1:
				out.append(o)
	return out

func rally(u: Unit, friend: Unit) -> void:
	friend.acted = false
	u.acted = true
	u.xp += XP_RALLY

## Hurt allies a healer could reach from a cell.
func heal_targets(u: Unit, from: Vector2i) -> Array[Unit]:
	var out: Array[Unit] = []
	if u.skill == "HEAL":
		for o in side_units(u.side):
			if o != u and o.hp < o.max_hp and in_reach(u, from, o.cell):
				out.append(o)
	return out

## Returns how much health came back.
func heal(u: Unit, friend: Unit) -> int:
	var n := mini(HEALS, friend.max_hp - friend.hp)
	friend.hp += n
	u.acted = true
	u.xp += XP_RALLY
	return n

# ------------------------------------------------------------------ turns
## Gets a side ready to move. Returns [unit, health gained] for everyone resting in a fort.
func begin_phase(side: int) -> Array:
	var healed: Array = []
	for u in side_units(side):
		u.acted = u.frozen
		var n := 0 if u.flies else mini(int(terrain(u.cell)["heal"]), u.max_hp - u.hp)
		if n > 0:
			u.hp += n
			healed.append([u, n])
	return healed

func end_phase(side: int) -> void:
	for u in side_units(side):
		u.thawed = u.frozen
		u.frozen = false
		u.acted = false
	if side == FOE:
		turn += 1

func all_done(side: int) -> bool:
	for u in side_units(side):
		if not u.acted:
			return false
	return true

## Which side has won, or -1. A side loses when its leader falls or nobody is left. Some battles are
## also won by holding out.
func winner() -> int:
	for side: int in [HERO, FOE]:
		var l := leader(side)
		if side_units(side).is_empty() or (l and not l.alive()):
			return 1 - side
	return HERO if survive > 0 and turn > survive else -1

# ------------------------------------------------------------------ help for the player
## Which enemies could strike each cell next turn if a unit stood there: cell -> [Unit, ...]
func danger(u: Unit) -> Dictionary:
	var out := {}
	var keep := u.cell
	u.cell = Vector2i(-99, -99)            # it will have moved, so it blocks nobody's way
	for e in side_units(1 - u.side):
		if e.frozen:
			continue
		for c: Vector2i in threat(e):
			if not out.has(c):
				out[c] = []
			out[c].append(e)
	u.cell = keep
	return out

## The most health a unit could lose on a cell if every enemy in reach went for it.
func risk(u: Unit, c: Vector2i, dangers: Dictionary, spared: Unit = null) -> int:
	var n := 0
	for e: Unit in dangers.get(c, []):
		if e != spared:
			n += damage(e, u, c)
	return n

## A sensible next move for a side: {"unit", "to", "target" or null}. Empty if everyone has acted.
func advise(side: int) -> Dictionary:
	var best := {}
	var best_score := -100000.0
	var care := clampf(1.2 - turn * 0.2, 0.25, 1.0) if survive == 0 else 1.0       # let them come first, then press on
	var push := 0.2 + turn * 0.1 if survive == 0 else 0.05
	for u in side_units(side):
		if u.acted:
			continue
		var dangers := danger(u)
		var spots := destinations(u)
		for c: Vector2i in spots:
			var near := 99
			for e in side_units(1 - side):
				near = mini(near, distance(c, e.cell))
			var options: Array = targets(u, c)
			options.append(null)
			for t: Unit in options:
				var s: float = -near * push - spots[c][0] * 0.01
				var hp: int = u.hp
				var spared: Unit = null
				if t:
					var f := forecast(u, c, t)
					hp -= f["back"]
					s += f["hit"] * 1.2 + (10.0 if f["kills"] else 0.0) + (4.0 if f["freezes"] else 0.0) - f["back"] * 0.6
					if t.leader:
						s += 200.0 if f["kills"] else 3.0
					if f["kills"] or f["freezes"]:
						spared = t
				var r := risk(u, c, dangers, spared)
				s -= r * care * (1.2 if u.leader else 0.9)
				if hp <= 0 or r >= hp:
					s -= 40.0 if u.leader else 7.0
				if s > best_score:
					best_score = s
					best = {"unit": u, "to": c, "target": t}
	return best

# ------------------------------------------------------------------ taking moves back
func snapshot() -> Dictionary:
	var state: Array = []
	for u in units:
		state.append([u.hp, u.cell, u.acted, u.frozen, u.thawed, u.xp, u.trouble])
	return {"turn": turn, "units": state}

func restore(s: Dictionary) -> void:
	turn = s["turn"]
	for i in units.size():
		var u := units[i]
		var x: Array = s["units"][i]
		u.hp = x[0]
		u.cell = x[1]
		u.acted = x[2]
		u.frozen = x[3]
		u.thawed = x[4]
		u.xp = x[5]
		u.trouble = x[6]

# ------------------------------------------------------------------ the enemy's decisions
## Best thing a unit can do now: {"to": cell, "target": Unit or null}. The target of a healer may be a friend.
func plan(u: Unit) -> Dictionary:
	var spots := destinations(u)
	var best := {"to": u.cell, "target": null}
	var best_score := -1000.0
	for c: Vector2i in spots:
		for t in targets(u, c):
			var f := forecast(u, c, t)
			var s: float = f["hit"] + (12.0 if f["kills"] else 0.0) + (3.0 if t.leader else 0.0) - f["back"] * 0.6 - (8.0 if f["dies"] else 0.0)
			s += cover(u, c) * 0.5 - t.hp * 0.1 - spots[c][0] * 0.01
			if s > best_score:
				best_score = s
				best = {"to": c, "target": t}
		for o in heal_targets(u, c):
			var lost := o.max_hp - o.hp
			if lost < 4:
				continue                  # not worth a turn
			var s: float = mini(lost, HEALS) * 1.4 + (4.0 if o.leader else 0.0) - spots[c][0] * 0.01
			if s > best_score:
				best_score = s
				best = {"to": c, "target": o}
	if best["target"] or u.holds:
		return best
	# Nobody in reach: walk toward whoever is closest on foot.
	var far := flood(u, 99)
	var goal := u.cell
	var goal_cost := 9999
	for o in side_units(1 - u.side):
		for d in Tiles.DIRS:
			var c := o.cell + d
			if far.has(c) and (c == u.cell or unit_at(c) == null) and far[c][0] < goal_cost:
				goal_cost = far[c][0]
				goal = c
	while goal != u.cell and not spots.has(goal):
		goal = far[goal][1]
	best["to"] = goal
	return best
