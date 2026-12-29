class_name CrossingArm
extends StaticBody3D
## A railroad crossing arm that came down some time ago and has had no reason to go up again. The prybar changes its mind. The node is at the pivot, on the ground, with the arm along +X.

@export var length: float = 8.0

var lock: ToolLock

var _arm: Node3D
var _shape: CollisionShape3D


func _ready() -> void:
	collision_layer = 1
	set_meta(&"surface", "metal")
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(length, 2.6, 0.4)
	_shape = CollisionShape3D.new()
	_shape.shape = box
	_shape.position = Vector3(length * 0.5, 1.3, 0)
	add_child(_shape)
	var post: StaticBatch = StaticBatch.new()
	add_child(post)
	post.block(Vector3(-0.35, 0, -0.3), Vector3(0.15, 1.25, 0.3), PBRMaterialLibrary.material("metal", Color("8a8a84")), "metal", 0.03)
	post.bar(Vector3(-0.1, 1.2, 0.2), Vector3(-0.1, 3.2, 0.2), 0.05, PBRMaterialLibrary.material("metal"))
	for turn: float in [0.78, -0.78]:
		post.turned_box(Vector3(-0.1, 2.9, 0.26), Vector3(1.3, 0.2, 0.02), Vector3(0, 0, turn), RoomKit.paint(Color("d0ccbc"), 0.6), 0.004)
	RoomKit.words(post, "RAILROAD  CROSSING", Vector3(-0.1, 2.9, 0.275), 0.0, 0.1, RoomKit.INK).rotation.z = 0.78
	post.commit("post")
	_arm = Node3D.new()
	_arm.position = Vector3(0, 1.08, 0)
	add_child(_arm)
	var striped: StaticBatch = StaticBatch.new()
	_arm.add_child(striped)
	var each: float = length / 12.0
	for i: int in 12:
		striped.box(Vector3(i * each, -0.06, -0.025), Vector3((i + 1) * each, 0.06, 0.025), RoomKit.paint(Color("b83a28") if i % 2 == 0 else Color("d8d4c4"), 0.6), 0.0)
	for x: float in [length * 0.4, length * 0.75]:
		striped.bar(Vector3(x, -0.06, 0), Vector3(x, -0.9, 0), 0.012, PBRMaterialLibrary.material("metal"))
	striped.box(Vector3(length * 0.3, -0.95, -0.01), Vector3(length * 0.85, -0.6, 0.01), RoomKit.paint(Color("d8d4c4"), 0.7), 0.0)
	RoomKit.words(striped, "KEYSTONE ALL NIGHT GAS  500 FT  IF THIS EVER GOES UP", Vector3(length * 0.575, -0.775, 0.013), 0.0, 0.12, RoomKit.INK)
	striped.commit("arm")
	lock = ToolLock.on(self, "prybar", Vector3(0.5, 1.15, 0.1), 0.55, "needs_prybar_arm")
	lock.opened.connect(_up)


func _up(at_once: bool) -> void:
	_shape.set_deferred(&"disabled", true)
	if at_once:
		_arm.rotation.z = 1.35
		return
	SoundBank.play_at("wire_creak", global_position + Vector3.UP, 0.0, 0.6)
	CaseState.say("arm_up")
	var tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_arm, "rotation:z", 1.35, 1.6)
