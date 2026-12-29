class_name StuckCrate
extends Node3D
## A crate with its lid nailed down by somebody who meant it. A prybar has it up in a second. The node is on the ground in the middle.

@export var inside: int = 10
## What he says about it: a set of lines.
@export var line: String = "crate_open"

var lid: Node3D
var lock: ToolLock


func _ready() -> void:
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	var wood: Material = RoomKit.wood(Color("a08464"))
	batch.solid(Vector3(-0.45, 0, -0.3), Vector3(0.45, 0.52, 0.3), "wood")
	for wall: Array in [[-0.45, -0.3, 0.45, -0.26], [-0.45, 0.26, 0.45, 0.3], [-0.45, -0.26, -0.41, 0.26], [0.41, -0.26, 0.45, 0.26]]:
		batch.box(Vector3(wall[0], 0, wall[1]), Vector3(wall[2], 0.5, wall[3]), wood, 0.006)
	batch.box(Vector3(-0.41, 0.02, -0.26), Vector3(0.41, 0.3, 0.26), PBRMaterialLibrary.worn(Color("8a7a4a"), 1.0), 0.0)
	for x: float in [-0.3, 0.3]:
		batch.box(Vector3(x - 0.05, 0, -0.32), Vector3(x + 0.05, 0.5, 0.32), RoomKit.wood(Color("7a5f44")), 0.006)
	batch.commit("crate")
	lid = Node3D.new()
	lid.position = Vector3(0, 0.51, -0.3)
	add_child(lid)
	for i: int in 3:
		lid.add_child(MeshKit.instance(MeshKit.box(Vector3(0.94, 0.03, 0.19), 0.005), wood, Vector3(0, 0.015, 0.105 + i * 0.2)))
	lock = ToolLock.on(self, "prybar", Vector3(0, 0.55, 0), 0.42, "needs_prybar_crate")
	lock.opened.connect(_up)


func _up(at_once: bool) -> void:
	if at_once:
		lid.rotation.x = -1.9
		return
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(lid, "rotation:x", -1.9, 0.5)
	SoundBank.play_at("coin", global_position + Vector3.UP * 0.4, -4.0)
	CaseState.earn(inside)
	CaseState.say(line)
