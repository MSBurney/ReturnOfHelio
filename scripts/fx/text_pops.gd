class_name TextPops
extends Node2D

## Floating score and message text. Separate from Effects because text ignores the world shader.

var _items: Array[Dictionary] = []
var _font: Font = load("res://assets/gfx/font8.fnt")

func _init() -> void:
	z_index = 4060

func pop(world_pos: Vector3, text: String, color: Color = Color.WHITE) -> void:
	_items.append({"pos": IsoUtils.world_to_screen(world_pos), "text": text, "color": color, "age": 0.0})

func busy() -> bool:
	return not _items.is_empty()

func clear() -> void:
	_items.clear()
	queue_redraw()

func tick(delta: float) -> void:
	if _items.is_empty():
		return
	for i in range(_items.size() - 1, -1, -1):
		_items[i]["age"] += delta
		if _items[i]["age"] > 0.8:
			_items.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for it in _items:
		var w := _font.get_string_size(it["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var p := ((it["pos"] as Vector2) + Vector2(-w * 0.5, -10.0 - 22.0 * minf(it["age"] * 2.0, 1.0))).round()
		UI.text(self, it["text"], p, it["color"])
