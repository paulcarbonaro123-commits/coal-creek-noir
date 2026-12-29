class_name FloorSafe
extends Node3D
## The local's old safe. Three numbers. The dial has a tick for every one, and a heavier click for the right one, so the ear will do if nobody has told him.
## The node is on the floor, and +Z is the front.

const COMBINATION: Array[int] = [19, 9, 14]
const INSIDE: int = 25

var panel: SafeDial = null

var _reach: Interactable


func _ready() -> void:
	PropLoader.spawn("safe", self, GearModels.safe)
	var body: StaticBody3D = StaticBody3D.new()
	body.set_meta(&"surface", "metal")
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.66, 0.98, 0.74)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.49
	body.add_child(collider)
	add_child(body)
	_reach = Interactable.ball(self, 0.4, Vector3(0, 0.62, 0.36))
	_reach.used.connect(_kneel)
	_reach.enabled = not CaseState.marks.has("safe")


func _kneel(by: Howard) -> void:
	if panel != null:
		return
	CaseState.think_once("safe_look")
	panel = SafeDial.play(self, by)
	panel.finished.connect(_on_finished)


func _on_finished(open: bool) -> void:
	panel = null
	if not open:
		return
	_reach.enabled = false
	SoundBank.play_at("door_clunk", global_position + Vector3.UP * 0.6, 2.0, 0.6)
	CaseState.earn(INSIDE)
	SoundBank.play_flat("coin", -6.0)
	CaseState.mark("safe")
	CaseState.say_all("safe_open")
