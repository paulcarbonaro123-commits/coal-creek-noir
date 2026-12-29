class_name BreakableDoor
extends StaticBody3D
## Planks, two braces and a padlock across a doorway. A boot takes it down: every board becomes a Jolt body and gets its share of the kick.
## The node sits at the middle of the threshold. Its +Z faces whoever is locked out.

@export var width: float = 1.2
@export var tall: float = 2.2

const BOARDS: int = 6
const LIFE: float = 14.0

var broken: bool = false

var _parts: Array[Dictionary] = []


func _ready() -> void:
	if CaseState.is_used_up(self):
		queue_free()
		return
	collision_layer = 1
	set_meta(&"surface", "wood")
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(width, tall, 0.1)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = tall * 0.5
	add_child(collider)
	var wood: Material = PBRMaterialLibrary.material("wood")
	var pale: Material = PBRMaterialLibrary.material("wood", Color("c9b394"))
	var wide: float = width / BOARDS
	for i: int in BOARDS:
		var x: float = -width * 0.5 + wide * (i + 0.5)
		# Each board is already two halves. They just haven't been told yet.
		var split: float = tall * (0.38 + 0.2 * fmod(i * 0.61, 1.0))
		_part(Vector3(wide - 0.008, split, 0.05), Vector3(x, split * 0.5, 0), Vector3.ZERO, wood)
		_part(Vector3(wide - 0.008, tall - split, 0.05), Vector3(x, (tall + split) * 0.5, 0), Vector3.ZERO, wood)
	for y: float in [0.55, 1.65]:
		for side: float in [-0.25, 0.25]:
			_part(Vector3(width * 0.52, 0.16, 0.035), Vector3(side * width, y, 0.045), Vector3(0, 0, 0.09), pale)
	var steel: Material = PBRMaterialLibrary.plain(Color("8d8f92"), 0.3, 0.9)
	_part(Vector3(0.09, 0.075, 0.035), Vector3(width * 0.36, 1.05, 0.085), Vector3.ZERO, steel)
	Interactable.ball(self, 0.45, Vector3(0, 1.2, 0.1)).used.connect(func(_by: Howard) -> void: CaseState.say("door_shut"))


func _part(size: Vector3, at: Vector3, turn: Vector3, material: Material) -> void:
	var mesh: MeshInstance3D = MeshKit.instance(MeshKit.box(size, 0.008), material, at, turn)
	add_child(mesh)
	_parts.append({"mesh": mesh, "size": size})


func take_kick(direction: Vector3, shove: float) -> void:
	if broken:
		return
	broken = true
	CaseState.use_up(self)
	SaveManager.save_soon()
	SoundBank.play_at("splinter", global_position + Vector3.UP, 4.0)
	SoundBank.play_at("lock_break", global_position + Vector3.UP, 0.0)
	var strike: Vector3 = global_position + Vector3.UP * 1.0
	for part: Dictionary in _parts:
		var mesh: MeshInstance3D = part["mesh"]
		var size: Vector3 = part["size"]
		var board: RigidBody3D = RigidBody3D.new()
		board.mass = maxf(0.4, size.x * size.y * size.z * 520.0)
		board.collision_layer = 8
		board.collision_mask = 1 | 8
		board.continuous_cd = true
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = size * 0.94
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = shape
		board.add_child(collider)
		get_parent().add_child(board)
		board.global_transform = mesh.global_transform
		mesh.reparent(board)
		var near: float = clampf(1.5 - board.global_position.distance_to(strike), 0.35, 1.5)
		var push: Vector3 = direction * shove * 0.75 * near + Vector3(randf_range(-0.8, 0.8), randf_range(0.3, 1.8), randf_range(-0.4, 0.4))
		board.apply_impulse(push * board.mass, Vector3(0, randf_range(-0.3, 0.3) * size.y, 0))
		board.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * board.mass * 0.12)
		get_tree().create_timer(LIFE, false).timeout.connect(board.queue_free)
	queue_free()


func take_shot(_version: int, _direction: Vector3) -> void:
	SoundBank.play_at("splinter", global_position + Vector3.UP, -8.0, 1.5)
