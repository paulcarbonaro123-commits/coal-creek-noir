class_name StoreRadio
extends Node3D
## A set somebody left on. Through a wall it is a murmur, through glass or an open door it's a tune, and in the room with it, it's warm.
## The node is where the set stands. Each one has a bus of its own with a low-pass on it, and `openness` is how far that is open.

## A file in assets/audio/, from `npm run godot:muzak`.
@export var tune: String = "muzak_rexall"
## The room it's in, in world space. Empty when nobody can go in there.
@export var room: AABB = AABB()
## Where the sound gets out: just outside the door, or the window. In world space.
@export var mouth: Vector3 = Vector3.ZERO
## How much gets out there: about 0.5 for an open door, 0.25 for a window.
@export_range(0.0, 1.0) var leak: float = 0.5
@export var volume_db: float = -9.0
@export var reach: float = 24.0
## False for a set behind a lit window, that nobody is going to see.
@export var in_sight: bool = true

const SHUT_HZ: float = 380.0
const OPEN_HZ: float = 8500.0
const WALL_DB: float = -11.0
const TURNS: float = 1.9
const LOOK_EVERY: float = 0.15
## Every couple of minutes the station says who it is, in five notes.
const JINGLES: Array[String] = ["jingle_wmcp", "jingle_savings", "jingle_weather"]
const STATION_EVERY: float = 110.0

## 0 is through a wall, 1 is in the room.
var openness: float = 0.0

var _player: AudioStreamPlayer3D
var _bus: int
var _wanted: float = 0.0
var _look: float = 0.0
var _station: AudioStreamPlayer3D
var _until_station: float = 0.0


func _ready() -> void:
	var called: StringName = StringName("Radio_" + tune)
	_bus = SoundBank.muffled_bus(called)
	_player = SoundBank.make_speaker(tune, volume_db, reach)
	_player.bus = called
	_player.unit_size = 3.2
	add_child(_player)
	_player.play()
	_station = SoundBank.make_speaker(JINGLES[0], volume_db, reach)
	_station.bus = called
	_station.unit_size = 3.2
	add_child(_station)
	_until_station = STATION_EVERY * randf_range(0.3, 1.0)
	if in_sight:
		PropLoader.spawn("radio", self, GearModels.radio)
	add_to_group(&"radios")
	_apply()


func _exit_tree() -> void:
	_player.stop()
	_station.stop()


func cutoff() -> float:
	return (AudioServer.get_bus_effect(_bus, 0) as AudioEffectLowPassFilter).cutoff_hz


func _physics_process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = LOOK_EVERY
		_wanted = _heard_through()
	openness = lerpf(openness, _wanted, 1.0 - exp(-TURNS * delta))
	_until_station -= delta
	if _until_station <= 0.0:
		station()
	_apply()


## The tune ducks out for a moment, and the station comes in.
func station() -> void:
	_until_station = STATION_EVERY * randf_range(0.7, 1.5)
	_station.stream = SoundBank.stream(JINGLES.pick_random())
	_station.play()
	_player.stream_paused = true
	_station.finished.connect(func() -> void: _player.stream_paused = false, CONNECT_ONE_SHOT)


func _heard_through() -> float:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	if howard == null:
		return 0.0
	var ear: Vector3 = howard.eye_position()
	if room.has_volume() and room.has_point(ear):
		return 1.0
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ear, mouth, StaticBatch.WORLD_LAYER)
	return leak if get_world_3d().direct_space_state.intersect_ray(query).is_empty() else 0.0


func _apply() -> void:
	(AudioServer.get_bus_effect(_bus, 0) as AudioEffectLowPassFilter).cutoff_hz = SHUT_HZ * pow(OPEN_HZ / SHUT_HZ, openness)
	_player.volume_db = volume_db + lerpf(WALL_DB, 0.0, sqrt(openness))
	if _station != null:
		_station.volume_db = _player.volume_db + 1.0
