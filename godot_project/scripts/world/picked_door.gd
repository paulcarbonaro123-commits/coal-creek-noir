class_name PickedDoor
extends StaticBody3D
## A front door with a proper deadbolt. The bypass pick turns it without a sound, and it swings in, away from whoever's on the step, and stays open. The node is at the hinge, on the
## threshold, with the door along its +X and the street on its +Z.

@export var width: float = 1.0
@export var tall: float = 2.15
@export var color: Color = Color("4a2a20")
@export var wants: String = "needs_bypass_pick"
## What he says as it opens. "" for nothing.
@export var line: String = ""
## Other than the pick, a step of the case that opens it: CaseState.marks.
@export var or_after: String = ""

var lock: ToolLock


func _ready() -> void:
	collision_layer = 1
	set_meta(&"surface", "wood")
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(width, tall, 0.06)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(width * 0.5, tall * 0.5, 0)
	add_child(collider)
	var wood: Material = PBRMaterialLibrary.worn(color, 0.55, 0.0, 0.5)
	add_child(MeshKit.instance(MeshKit.box(Vector3(width - 0.01, tall, 0.045), 0.008), wood, Vector3(width * 0.5, tall * 0.5, 0)))
	for panel: Array in [[0.3, 0.55, 0.62], [0.3, 1.45, 0.72]]:
		for side: float in [-1.0, 1.0]:
			add_child(MeshKit.instance(MeshKit.box(Vector3(width * 0.32, panel[2], 0.012), 0.01), wood, Vector3(width * (0.5 + side * 0.2), panel[1], 0.026)))
	add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.03), Vector2(0.03, -0.02), Vector2(0.03, 0.02), Vector2(0, 0.03)]), 12), RoomKit.brass(), Vector3(width - 0.09, 1.02, 0.06)))
	add_child(MeshKit.instance(MeshKit.box(Vector3(0.05, 0.07, 0.02), 0.006), RoomKit.brass(), Vector3(width - 0.09, 1.2, 0.03)))
	lock = ToolLock.on(self, "bypass_pick", Vector3(width - 0.12, 1.1, 0.08), 0.4, wants)
	lock.opened.connect(_swing)
	if not or_after.is_empty():
		CaseState.marked.connect(func(id: String) -> void:
			if id == or_after:
				lock.give())


func _swing(at_once: bool) -> void:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	if at_once:
		rotation.y += 1.75
		return
	if howard != null:
		howard.add_collision_exception_with(self)
	var tween: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "rotation:y", rotation.y + 1.75, 1.1)
	tween.tween_callback(func() -> void:
		if howard != null:
			howard.remove_collision_exception_with(self))
	if not line.is_empty():
		CaseState.say(line)
