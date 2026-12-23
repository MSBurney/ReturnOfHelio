class_name HiddenFloor
extends Node2D

## While a hero is behind a wall, outlines the floor around them on top of it, so you can see where
## it ends and what is dangerous. The shader only draws the parts that are really out of sight.

const REACH := 3

var _was: Array = []

func _init() -> void:
	material = Sprites.material()
	z_index = 4080

func update(level: Level) -> void:
	var now: Array = []
	if GameState.settings["see_through"]:
		for p in level.players:
			if not p.is_dead and level.terrain.hides(p.world_pos + Vector3(0, 0, 10)):
				now.append(Tiles.to_cell(p.world_pos))
				now.append(int(p._from_z))
	if now != _was:
		_was = now
		queue_redraw()
	_level = level

var _level: Level

func _draw() -> void:
	if _level == null:
		return
	var done := {}
	for i in range(0, _was.size(), 2):
		var at: Vector2i = _was[i]
		for y in range(at.y - REACH, at.y + REACH + 1):
			for x in range(at.x - REACH, at.x + REACH + 1):
				var c := Vector2i(x, y)
				if done.has(c) or Vector2(c - at).length() > REACH + 0.3:
					continue
				done[c] = true
				var t := _level.room.tile(x, y)
				var p := Tiles.cell_center(x, y)
				p.z = _level.terrain.height_at(p.x, p.y)
				if t == Tiles.VOID or absf(p.z - float(_was[i + 1])) > 40.0:
					continue
				var bad := t == Tiles.SPIKES or t == Tiles.LAVA or t == Tiles.WATER
				Sprites.draw(self, "cell_bad" if bad else "cell_mark", IsoUtils.world_to_screen(p).round(), Sprites.ctx(p.z, x * 2 + y * 2 + 2, Sprites.Fx.BEHIND))
