class_name PriedDoor
extends BreakableDoor
## Somebody boarded this one up from the outside, with proper nails. A boot only finds that out. The prybar has the boards off, and what's left of them on the floor.

@export var wants: String = "needs_prybar"
@export var line: String = ""

var lock: ToolLock


func _ready() -> void:
	super()
	if is_queued_for_deletion():
		return
	# Its padlock line belongs to the stockroom.
	for node: Node in find_children("*", "Interactable", false, false):
		node.queue_free()
	lock = ToolLock.on(self, "prybar", Vector3(0, 1.2, 0.1), 0.5, wants)
	lock.opened.connect(_off)


func _off(_at_once: bool) -> void:
	if not line.is_empty():
		CaseState.say(line)
	super.take_kick(global_basis.z * -0.4 + Vector3.UP * 0.2, 4.0)


func take_kick(_direction: Vector3, _shove: float) -> void:
	SoundBank.play_at("wood_clatter", global_position + Vector3.UP, 0.0, 0.7)
	CaseState.say_if_quiet(wants)
