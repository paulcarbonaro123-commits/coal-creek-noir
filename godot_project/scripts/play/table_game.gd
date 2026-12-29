class_name TableGame
extends Node3D
## A game somebody runs on a box in the street. E sits Howard down, the camera swoops over the table, and he can walk away at any point.

signal card_changed(title: String, rows: PackedStringArray)
signal closed

const SWOOP: float = 1.1
const TABLE_FOV: float = 46.0

var _howard: Howard
## Nobody deals while a man is waving a loud gun about.
var _heat: StreetHeat
var _camera: Camera3D
## Goes up whenever Howard sits or leaves, so anything still in flight knows to stop.
var _sitting: int = 0


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.fov = TABLE_FOV
	_camera.near = 0.03
	_camera.far = 160.0
	add_child(_camera)
	set_process_unhandled_input(false)
	_heat = StreetHeat.watch(self)


func is_shut() -> bool:
	return _heat.is_hot()


## Where the camera ends up: over Howard's side, looking down at the table.
func table_view() -> Transform3D:
	return global_transform


func _sit_down(howard: Howard) -> void:
	_howard = howard
	_howard.hold(true)
	_sitting += 1
	_swoop(howard.camera().global_transform, table_view(), howard.camera().fov, TABLE_FOV)
	set_process_unhandled_input(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _get_up() -> void:
	_sitting += 1
	set_process_unhandled_input(false)
	card_changed.emit("", PackedStringArray())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var howard: Howard = _howard
	var home: Tween = _swoop(table_view(), howard.camera().global_transform, TABLE_FOV, howard.camera().fov)
	home.finished.connect(func() -> void:
		howard.camera().make_current()
		howard.hold(false)
		closed.emit())


func _swoop(from: Transform3D, to: Transform3D, from_fov: float, to_fov: float) -> Tween:
	_camera.global_transform = from
	_camera.fov = from_fov
	_camera.make_current()
	var tween: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(t: float) -> void:
		var at: Transform3D = from.interpolate_with(to, t)
		# A little lift in the middle, so it swoops and doesn't slide.
		at.origin.y += sin(t * PI) * 0.16
		_camera.global_transform = at
		_camera.fov = lerpf(from_fov, to_fov, t), 0.0, 1.0, SWOOP)
	return tween
