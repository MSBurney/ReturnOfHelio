extends CanvasLayer

## Diamond wipe between rooms and scenes.

var _rect: ColorRect
var _mat: ShaderMaterial
var _tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/wipe.gdshader")
	_rect = ColorRect.new()
	_rect.material = _mat
	_rect.size = Vector2(430, 244)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.visible = false
	add_child(_rect)

func cover(time: float = 0.22) -> void:
	_rect.visible = true
	await _run(0.0, 1.0, time)

func uncover(time: float = 0.26) -> void:
	await _run(1.0, 0.0, time)
	_rect.visible = false

## Shows the wipe wide open for a moment, see TitleScreen._warm_up().
func warm_up() -> void:
	_mat.set_shader_parameter("amount", 0.0)
	_rect.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	if not _changing:
		_rect.visible = false

func _run(a: float, b: float, time: float) -> void:
	if _tween:
		_tween.kill()
	_mat.set_shader_parameter("amount", a)
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.tween_method(func(v: float) -> void: _mat.set_shader_parameter("amount", v), a, b, time)
	await get_tree().create_timer(time + 0.02, true, false, true).timeout

var _changing := false

func change_scene(path: String) -> void:
	if _changing:
		return
	_changing = true
	await cover()
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	_changing = false
	uncover()

func busy() -> bool:
	return _changing
