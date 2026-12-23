class_name Flyer
extends Node2D

## Anything in a flying level. Everybody flies at the same height, so a place is just two numbers
## measured from the middle of the view: spot.x to the right of the way, spot.y ahead along it.

var flight: Flight
var spot := Vector2.ZERO
var up := 0.0                   ## pixels above (or below) flying height
var grounded := false           ## stands on the land below and drifts by with it
var radius := 1.4               ## for being hit
var shadow := "shadow_m"
var fx := 0
var opacity := 1.0
var gone := false

func _init() -> void:
	material = Sprites.material()

func tick(_delta: float) -> void:
	pass

func world() -> Vector3:
	return flight.to_world(spot, up)

func sync() -> void:
	position = flight.on_canvas(spot, up, grounded)
	z_index = clampi(1500 + int((spot.x - spot.y) * 10.0), 1, 4000)
	queue_redraw()

func leave() -> void:
	gone = true
	visible = false

func ctx() -> Color:
	var w := world()
	return Sprites.ctx(w.z, w.x + w.y, fx, opacity)

func spr(n: String, offset: Vector2 = Vector2.ZERO) -> void:
	Sprites.draw(self, n, offset, ctx())

## On the land or the sea underneath, so that it shows where things really are.
func draw_shadow(size_name: String = "") -> void:
	var w := world()
	var ground := maxf(flight.terrain.height_at(w.x, w.y), -Tiles.BLOCK)
	if ground < w.z + 4.0:
		Sprites.draw(self, size_name if size_name != "" else shadow, Vector2(0, w.z - ground), Sprites.ctx(ground, w.x + w.y, Sprites.Fx.SHADOW, 0.8))

func near(other: Flyer, reach: float) -> bool:
	return spot.distance_squared_to(other.spot) < reach * reach
