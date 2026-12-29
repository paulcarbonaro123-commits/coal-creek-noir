class_name StreetStreamer
extends StreetNPC
## Wes. Once he has asked for something live he goes and stands where it might happen, and films it if it does.

## Where he sets up, and what the phone is pointed at. In world space.
@export var film_spot: Vector3 = Vector3(-0.9, 0.15, -6.6)
@export var points_at: Vector3 = Vector3(-3.0, 1.2, -11.0)

const LENS: float = 24.0
const HALF_FRAME: float = 1.35

var set_up: bool = false


func _ready() -> void:
	super()
	CaseState.spectacle.connect(_on_spectacle)


func _process(delta: float) -> void:
	super(delta)
	if not set_up and CaseState.favor(favor) == CaseState.Favor.ASKED:
		_try_to_move()
	elif set_up and CaseState.favor(favor) == CaseState.Favor.ASKED:
		_visual.face(points_at, delta)


## He moves while nobody is looking, like anybody carrying a tripod.
func _try_to_move() -> void:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	if howard == null or howard.is_busy():
		return
	for spot: Vector3 in [global_position, film_spot]:
		var to: Vector3 = spot + Vector3.UP - howard.eye_position()
		if to.length() < 7.0 or (to.length() < 40.0 and howard.look_direction().angle_to(to) < 0.95):
			return
	set_up = true
	turns_to_look = false
	global_position = film_spot


func _on_spectacle(at: Vector3, _what: String) -> void:
	if not set_up or CaseState.favor(favor) != CaseState.Favor.ASKED:
		return
	var to: Vector3 = Vector3(at.x - global_position.x, 0.0, at.z - global_position.z)
	var frame: Vector3 = Vector3(points_at.x - global_position.x, 0.0, points_at.z - global_position.z)
	if to.length() < LENS and frame.angle_to(to) < HALF_FRAME:
		CaseState.deliver(favor)
		turns_to_look = true
		CaseState.say_if_quiet("found_live")
