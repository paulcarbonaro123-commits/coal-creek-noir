class_name LibraryHush
extends Node3D
## The library has no radio, no music and no exceptions. What it has is a clock, a page now and then, and the weather, on the other side of the glass. The node is where the clock is.

const TICK: float = 1.0
const HEARD: float = 13.0

@export var room: AABB = AABB()
@export var window: Vector3 = Vector3.ZERO

var _tick: float = 0.0
var _tock: bool = false
var _page: float = 4.0
var _rain: AudioStreamPlayer3D


func _ready() -> void:
	var glass: StringName = &"LibraryGlass"
	var bus: int = SoundBank.muffled_bus(glass)
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter).cutoff_hz = 620.0
	_rain = SoundBank.make_speaker("sleet", -14.0, 16.0)
	_rain.bus = glass
	add_child(_rain)
	_rain.global_position = window
	add_to_group(&"hushes")


func is_heard() -> bool:
	return _rain.playing


func _process(delta: float) -> void:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	var inside: bool = howard != null and room.has_point(howard.eye_position())
	if inside != _rain.playing:
		_rain.playing = inside
	if not inside:
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = TICK
		_tock = not _tock
		SoundBank.play_at("dial_tick", global_position, -14.0, 0.62 if _tock else 0.54)
	_page -= delta
	if _page <= 0.0:
		_page = randf_range(5.0, 14.0)
		SoundBank.play_at("page", room.get_center() + Vector3(randf_range(-4, 4), 0, randf_range(-2, 3)), -16.0, randf_range(0.9, 1.1))
