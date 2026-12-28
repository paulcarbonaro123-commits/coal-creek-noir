class_name PadlockedGate
extends StaticBody3D
## A chain-link gate with hardened steel on it. A boot rattles it. The .357 as issued introduces itself. The V2 opens it.
## Hinged at the node, with the gate running along its +X.

@export var width: float = 1.4
@export var tall: float = 2.3

var open: bool = false

var _lock: MeshInstance3D
var _reach: Interactable


func _ready() -> void:
	collision_layer = 1
	set_meta(&"surface", "metal")
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(width, tall, 0.08)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(width * 0.5, tall * 0.5, 0)
	add_child(collider)
	var metal: Material = PBRMaterialLibrary.material("metal")
	for y: float in [0.08, tall * 0.5, tall]:
		add_child(MeshKit.instance(MeshKit.bar(Vector3(0.03, y, 0), Vector3(width - 0.03, y, 0), 0.022), metal))
	for x: float in [0.03, width - 0.03]:
		add_child(MeshKit.instance(MeshKit.bar(Vector3(x, 0.05, 0), Vector3(x, tall, 0), 0.026), metal))
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(width - 0.06, tall - 0.1)
	add_child(MeshKit.instance(sheet, StreetBuilder.chain_link(), Vector3(width * 0.5, tall * 0.5, 0)))
	_lock = MeshKit.instance(MeshKit.box(Vector3(0.1, 0.09, 0.14), 0.015), PBRMaterialLibrary.plain(Color("b08a3e"), 0.28, 0.9), Vector3(width - 0.04, 1.05, 0))
	add_child(_lock)
	_reach = Interactable.ball(self, 0.4, Vector3(width - 0.1, 1.1, 0))
	_reach.used.connect(func(_by: Howard) -> void: CaseState.say("lock_heavy"))


func take_kick(_direction: Vector3, _shove: float) -> void:
	SoundBank.play_at("clang", global_position + Vector3.UP, 0.0)


func take_shot(version: int, _direction: Vector3) -> void:
	if open:
		return
	if version < 2:
		SoundBank.play_at("clang", global_position + Vector3.UP, 0.0, 1.4)
		CaseState.say("lock_heavy")
		return
	open = true
	_reach.enabled = false
	SoundBank.play_at("lock_break", _lock.global_position, 4.0)
	var fallen: RigidBody3D = RigidBody3D.new()
	fallen.mass = 0.6
	fallen.collision_layer = 8
	fallen.collision_mask = 1
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.1, 0.09, 0.14)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	fallen.add_child(collider)
	get_parent().add_child(fallen)
	fallen.global_transform = _lock.global_transform
	_lock.reparent(fallen)
	fallen.apply_central_impulse(Vector3(0, 1.2, 0))
	var tween: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "rotation:y", rotation.y + 1.75, 1.3)
