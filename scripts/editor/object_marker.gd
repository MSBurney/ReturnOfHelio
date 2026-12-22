class_name ObjectMarker
extends Entity

## Stand-in for a placed object while editing: same sprite and position as in play, no behaviour.

func place(o: Dictionary, terrain: Terrain) -> void:
	props = o
	world_pos = Tiles.cell_center(o["x"], o["y"])
	world_pos.z = maxf(terrain.height_at(world_pos.x, world_pos.y), 0.0) + float(o.get("z", 0)) * Tiles.BLOCK
	home = world_pos
	sync()

func _facing() -> int:
	return Puppet.facing(Vector2(Tiles.DIRS[int(prop("face", 2))]))

func _draw() -> void:
	var t := str(props["t"])
	var side := "s" if int(prop("face", 2)) % 2 == 0 else "e"
	Sprites.draw(self, "shadow_s", Vector2.ZERO, Sprites.ctx(world_pos.z, depth(), Sprites.Fx.SHADOW))
	match t:
		"start":
			var p := HeroPose.new()
			p.draw(self, "idle", 1, ctx())
		"goal": spr("goal_secret_0" if prop("exit", "normal") == "secret" else "goal_0")
		"door": spr(("door_locked_" if prop("locked", false) else ("door_secret_" if prop("secret", false) else "door_")) + side)
		"gate":
			spr("gate_frame_" + side)
			spr("gate_" + side)
		"form":
			spr("pedestal")
			spr("orb_" + str(prop("form", "serpent")), Vector2(0, -17))
		"spring": spr("spring_" + ["red", "yellow", "blue"][clampi(int(prop("power", 1)) - 1, 0, 2)])
		"cart": spr("cart_x" if int(prop("face", 1)) % 2 == 1 else "cart_y")
		"platform": spr("plat_wood_%d" % int(prop("size", 2)))
		"nibbler", "spikeback", "hopper": spr("%s_%d" % [t, _facing()], Vector2(0, -9))
		"buzzfly": spr("buzzfly_1", Vector2(0, -26))
		"spitter":
			spr("spitter_base")
			spr("spitter_1", Vector2(0, -15))
		"knight":
			spr("knight_body_%d" % _facing(), Vector2(0, -8))
			spr("knight_head_%d" % _facing(), Vector2(0, -17))
			spr("knight_shield_%d" % _facing(), Vector2(0, -7))
		"boss": spr("ribbit_1", Vector2(0, -15))
		"cracked", "iceblock", "bramble":
			for i in int(prop("tall", 1)):
				spr({"cracked": "block_cracked", "iceblock": "block_ice", "bramble": "bramble"}[t], Vector2(0, -16 * i))
		"flame": spr("jet")
		"crusher": spr("crusher", Vector2(0, -20))
		"boulder": spr("boulder_0")
		_:
			var info := ObjectDB.info(t)
			if not info.is_empty():
				spr(str(info["icon"]), Vector2(0, -8 if info["cat"] == "Items" and t != "itembox" or t == "key" else 0))
