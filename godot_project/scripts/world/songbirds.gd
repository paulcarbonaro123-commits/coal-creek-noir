class_name Songbirds
extends Node3D
## A few small birds in a tree or a gutter, never seen. Under a street lamp a robin can't tell nine at night from five in the morning, so it sings at both. Faint, and from over there.
## Not in sleet, not with somebody running underneath, and not for a while after a gun.

const EVERY: float = 13.0
const HEARD: float = 42.0
const SHY: float = 7.0
const HUSHED: float = 45.0

@export var volume_db: float = -15.0

var hushed: float = 0.0

var _wait: float = 3.0


func _ready() -> void:
	_wait = randf_range(2.0, EVERY)
	CaseState.gunfire.connect(_on_gunfire)
	add_to_group(&"songbirds")


func can_sing() -> bool:
	return hushed <= 0.0 and EnvironmentRig.value("sleet_db") < -40.0


func sing() -> void:
	SoundBank.call_out("songbird", global_position + Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0)), volume_db, randf_range(0.94, 1.06))


func _on_gunfire(at: Vector3, radius: float, quiet: bool) -> void:
	if not quiet and CaseState.carries(at, global_position, radius):
		hushed = HUSHED


func _process(delta: float) -> void:
	hushed = maxf(0.0, hushed - delta)
	_wait -= delta
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	if howard == null:
		return
	var far: float = howard.global_position.distance_to(global_position)
	if far < SHY and Vector2(howard.velocity.x, howard.velocity.z).length() > Howard.WALK + 0.8:
		hushed = maxf(hushed, 12.0)
	if _wait > 0.0:
		return
	_wait = EVERY * randf_range(0.5, 1.6)
	if can_sing() and far < HEARD:
		sing()
