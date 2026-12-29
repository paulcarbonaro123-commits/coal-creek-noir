class_name BoltedDoor
extends StaticBody3D
## Two steel leaves with an electric bolt top and bottom, and a red eye. Nothing Howard owns will move it. The wiring is under the floor. The node is the middle of the
## threshold, and +Z is the street.

const TALL: float = 2.8

var width: float = 2.4
var open: bool = false

var _leaves: Array[Node3D] = []
var _eye: MeshInstance3D
var _light: OmniLight3D
var _reach: Interactable


func _ready() -> void:
	# On the layer that stops people but isn't street: grunts can work out a way through it once it opens.
	collision_layer = StreetClutter.HEAVY
	collision_mask = 0
	set_meta(&"surface", "metal")
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(width, TALL, 0.16)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = TALL * 0.5
	add_child(collider)
	var steel: Material = PBRMaterialLibrary.material("metal", Color("8b8f94"))
	var dark: Material = PBRMaterialLibrary.worn(Color("2b2f33"), 0.5, 0.6)
	for side: float in [-1.0, 1.0]:
		var leaf: StaticBatch = StaticBatch.new()
		add_child(leaf)
		var near: float = 0.01 if side > 0.0 else -width * 0.5
		leaf.box(Vector3(near, 0.02, -0.05), Vector3(near + width * 0.5 - 0.01, TALL - 0.02, 0.05), steel, 0.01)
		for y: float in [0.3, 1.35, 2.4]:
			leaf.box(Vector3(near + 0.05, y, 0.04), Vector3(near + width * 0.5 - 0.06, y + 0.14, 0.075), dark, 0.01)
		leaf.box(Vector3(side * 0.12 - 0.02, 0.9, 0.05), Vector3(side * 0.12 + 0.02, 1.25, 0.12), dark, 0.01)
		leaf.commit("leaf")
		_leaves.append(leaf)
	add_child(MeshKit.instance(MeshKit.box(Vector3(0.2, 0.3, 0.09), 0.015), dark, Vector3(width * 0.5 + 0.14, 1.42, 0.24)))
	_eye = MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.01), Vector2(0.03, -0.01), Vector2(0.026, 0.012), Vector2(0, 0.018)]), 14), PBRMaterialLibrary.glow(Color("ff3524"), 5.0), Vector3(width * 0.5 + 0.14, 1.5, 0.295), Vector3(PI * 0.5, 0, 0))
	add_child(_eye)
	_light = OmniLight3D.new()
	_light.light_color = Color("ff3a28")
	_light.light_energy = 0.8
	_light.omni_range = 2.4
	_light.position = Vector3(width * 0.5 + 0.1, 1.5, 0.5)
	add_child(_light)
	_reach = Interactable.ball(self, 0.55, Vector3(0, 1.2, 0.1))
	_reach.used.connect(_tried)
	if CaseState.marks.has("wires"):
		_stand_open()


func _tried(by: Howard) -> void:
	CaseState.mark("lockup_seen")
	SoundBank.play_at("door_clunk", global_position + Vector3.UP, 0.0, 0.8)
	by.cushion(0.3)
	CaseState.say("lockup_bolted")


func take_kick(_direction: Vector3, _shove: float) -> void:
	SoundBank.play_at("clang", global_position + Vector3.UP, 2.0, 0.6)


func take_shot(_version: int, _direction: Vector3) -> void:
	SoundBank.play_at("clang", global_position + Vector3.UP, 0.0, 1.3)


func _stand_open() -> void:
	open = true
	_reach.enabled = false
	collision_layer = 0
	_eye.material_override = PBRMaterialLibrary.glow(Color("5fe07a"), 3.0)
	_light.light_color = Color("5fe07a")
	for i: int in 2:
		_leaves[i].position.x = (i * 2 - 1) * (width * 0.5 - 0.12)


## The bolts drop, one after the other, and then the whole thing remembers that it's on rollers.
func let_go() -> void:
	if open:
		return
	open = true
	_reach.enabled = false
	SoundBank.play_at("door_clunk", global_position + Vector3.UP * 2.4, 4.0, 0.7)
	await get_tree().create_timer(0.35, false).timeout
	SoundBank.play_at("door_clunk", global_position, 4.0, 0.6)
	_eye.material_override = PBRMaterialLibrary.glow(Color("5fe07a"), 3.0)
	_light.light_color = Color("5fe07a")
	collision_layer = 0
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for i: int in 2:
		tween.tween_property(_leaves[i], "position:x", (i * 2 - 1) * (width * 0.5 - 0.12), 1.6)
	SoundBank.play_at("clang", global_position + Vector3.UP, -6.0, 0.4)
