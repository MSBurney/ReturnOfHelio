class_name Tiles
extends RefCounted

## Cell types and the measurements every level is built from.
##
## One level cell is 2x2 world units (a 32x16 px diamond) and one block of height is 16 px.
## Helio's jump clears 1 block, a double jump clears 2.

const CELL := 2.0          ## world units per cell
const BLOCK := 16.0        ## pixels per height block
const MAX_HEIGHT := 14
const LIQUID_DROP := 5.0   ## liquids sit slightly below the rim of their cell

enum {
	VOID, GROUND, PATH, ICE, MUD, CRUMBLE, SPIKES, WATER, LAVA,
	BELT_N, BELT_E, BELT_S, BELT_W,
	DASH_N, DASH_E, DASH_S, DASH_W,
	RAMP_N_LO, RAMP_N_HI, RAMP_E_LO, RAMP_E_HI, RAMP_S_LO, RAMP_S_HI, RAMP_W_LO, RAMP_W_HI,
	RAIL,
}

## One character per type, in enum order. This is what appears in level files.
const CHARS := ".#=imc^wlnesvNESV12345678r"
const HEIGHT_CHARS := "0123456789abcdef"

## N is up-right on screen, E down-right, S down-left, W up-left.
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const DIR_NAMES: Array[String] = ["Up-Right", "Down-Right", "Down-Left", "Up-Left"]

static func from_char(c: String) -> int:
	return maxi(CHARS.find(c), 0)

static func is_ramp(t: int) -> bool:
	return t >= RAMP_N_LO and t <= RAMP_W_HI

static func ramp_dir(t: int) -> int:
	return (t - RAMP_N_LO) >> 1

static func ramp_is_high(t: int) -> bool:
	return ((t - RAMP_N_LO) & 1) == 1

static func is_belt(t: int) -> bool:
	return t >= BELT_N and t <= BELT_W

static func is_dash(t: int) -> bool:
	return t >= DASH_N and t <= DASH_W

static func is_liquid(t: int) -> bool:
	return t == WATER or t == LAVA

## Somewhere a hero can safely be put back after a fall.
static func is_safe(t: int) -> bool:
	return t == GROUND or t == PATH or t == ICE or t == MUD or t == RAIL

## Surface height in pixels inside a cell. fx, fy are 0..1 positions across the cell.
static func surface(h: int, t: int, fx: float, fy: float) -> float:
	if t == VOID:
		return -1000.0
	var z := h * BLOCK
	if is_liquid(t):
		return z - LIQUID_DROP
	if is_ramp(t):
		var f := 0.0
		match ramp_dir(t):
			0: f = 1.0 - fy
			1: f = fx
			2: f = fy
			3: f = 1.0 - fx
		z += (8.0 if ramp_is_high(t) else 0.0) + 8.0 * f
	return z

static func cell_center(x: float, y: float, z: float = 0.0) -> Vector3:
	return Vector3((x + 0.5) * CELL, (y + 0.5) * CELL, z)

static func to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))
