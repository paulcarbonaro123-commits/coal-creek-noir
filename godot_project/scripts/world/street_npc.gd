class_name StreetNPC
extends Node3D
## Somebody on the street. They run their loop while Howard is near. If he speaks to them they ask a favor, once, then wait for it, then pay for it.

@export var character_id: String = ""
## A set of lines in LoreDB. Whoever starts the loop carries it: the other half of an argument leaves this empty.
@export var loop: String = ""
## An id in FavorBook. Two people can share one.
@export var favor: String = ""
@export var hear_radius: float = 7.0
@export var gap: float = 6.5
@export var turns_to_look: bool = true

var _visual: CharacterVisualLoader
var _wait: float = 1.5
var _talking: float = 0.0


func _ready() -> void:
	_visual = CharacterVisualLoader.new()
	_visual.character_id = character_id
	add_child(_visual)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 4
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.27
	shape.height = 1.8
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.9
	body.add_child(collider)
	add_child(body)
	if not loop.is_empty() or not favor.is_empty():
		Interactable.ball(self, 0.42, Vector3(0, 1.35, 0)).used.connect(_spoken_to)
	CaseState.line_spoken.connect(_on_line)


func _process(delta: float) -> void:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	if howard == null:
		return
	var near: bool = howard.global_position.distance_to(global_position) < hear_radius
	if turns_to_look and howard.global_position.distance_to(global_position) < 3.5:
		_visual.face(howard.global_position, delta)
	_talking = maxf(0.0, _talking - delta)
	_visual.set_pose("talk" if _talking > 0.0 else "idle")
	if loop.is_empty() or not near or howard.is_busy():
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = gap if CaseState.say_if_quiet(loop) else 1.0


func _spoken_to(_by: Howard) -> void:
	_wait = gap
	match CaseState.favor(favor) if not favor.is_empty() else CaseState.Favor.DONE:
		CaseState.Favor.NONE: FavorBook.ask(favor, "favor_%s_ask" % favor)
		CaseState.Favor.ASKED: CaseState.say("favor_%s_wait" % favor)
		CaseState.Favor.READY: FavorBook.settle(favor, "favor_%s_done" % favor)
		_:
			if not loop.is_empty():
				CaseState.say(loop)


func _on_line(who: String, _text: String) -> void:
	if not who.is_empty() and character_id.contains(who.to_lower()):
		_talking = 3.0
