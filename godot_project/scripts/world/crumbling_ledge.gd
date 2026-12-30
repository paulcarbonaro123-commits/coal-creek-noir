class_name CrumblingLedge
extends StaticBody3D
## A shelf of old masonry that has been waiting for an excuse. The moment his shoes are on it, it grinds, the joints open and it trickles, and then it isn't there. It is back after a while, for the next go.
## The node is the middle of the top.

const HOLDS: float = 0.9
const GONE: float = 12.0
const LUMPS: int = 6

@export var size: Vector3 = Vector3(1.2, 0.34, 1.3)

var standing: bool = true

var _time: float = 0.0
var _whole: Node3D
var _collider: CollisionShape3D
var _dust: GPUParticles3D
var _pieces: Array[Transform3D] = []
var _lump: ArrayMesh
var _stone: Material
var _grind: AudioStreamPlayer3D


func _ready() -> void:
	collision_layer = StaticBatch.WORLD_LAYER
	collision_mask = 0
	set_meta(&"surface", "concrete")
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	_collider = CollisionShape3D.new()
	_collider.shape = box
	_collider.position.y = -size.y * 0.5
	add_child(_collider)
	_whole = Node3D.new()
	add_child(_whole)
	_stone = PBRMaterialLibrary.material("concrete", Color("a8916f"))
	# Three by two, with the joints showing.
	_lump = MeshKit.box(Vector3(size.x / 3.0 - 0.02, size.y, size.z / 2.0 - 0.02), 0.035)
	for i: int in LUMPS:
		var at: Vector3 = Vector3(size.x * ((i % 3) - 1) / 3.0, -size.y * 0.5 - (i % 2) * 0.012, size.z * ((i / 3) - 0.5) * 0.5)
		_pieces.append(Transform3D(Basis.from_euler(Vector3((i % 2) * 0.03, (i % 3) * 0.04 - 0.04, 0.02)), at))
		var part: MeshInstance3D = MeshKit.instance(_lump, _stone)
		part.transform = _pieces[i]
		_whole.add_child(part)
	_grind = SoundBank.make_speaker("stone_grind", 2.0, 26.0)
	_grind.position.y = -size.y
	add_child(_grind)
	_dust = GPUParticles3D.new()
	_dust.amount = 30
	_dust.lifetime = 1.3
	_dust.emitting = false
	_dust.position.y = -size.y
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(size.x * 0.45, 0.02, size.z * 0.45)
	move.direction = Vector3.DOWN
	move.spread = 12.0
	move.initial_velocity_min = 0.2
	move.initial_velocity_max = 0.8
	move.gravity = Vector3(0, -3.5, 0)
	move.scale_curve = BurnBarrel._curve([0.5, 0.9, 1.3])
	move.color_ramp = BurnBarrel._ramp([Color(0.62, 0.58, 0.52, 0.0), Color(0.62, 0.58, 0.52, 0.35), Color(0.62, 0.58, 0.52, 0.0)])
	_dust.process_material = move
	_dust.draw_pass_1 = BurnBarrel._card(0.14, 0.7)
	_dust.add_to_group(&"particles")
	add_child(_dust)


func _physics_process(delta: float) -> void:
	if not standing:
		return
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	var on_it: bool = howard != null and _is_on(howard)
	if on_it and _time <= 0.0:
		SoundBank.play_at("stone_crack", global_position, 0.0)
		_dust.emitting = true
		_grind.play()
	# Once it has started, stepping off doesn't talk it out of it.
	if on_it or _time > 0.0:
		_time += delta
		_open_up(_time / HOLDS)
	if _time >= HOLDS:
		_give_way()


## The joints open from the middle out, and each stone finds its own angle.
func _open_up(far: float) -> void:
	_whole.position = Vector3(sin(_time * 71.0), 0.0, sin(_time * 53.0)) * 0.012 * far
	for i: int in LUMPS:
		var out: Vector3 = Vector3((i % 3) - 1.0, -0.35 - (i % 2) * 0.5, (i / 3) - 0.5)
		var part: Node3D = _whole.get_child(i) as Node3D
		part.transform = _pieces[i].translated(out * 0.045 * far * far) * Transform3D(Basis.from_euler(Vector3(((i % 2) - 0.5) * 0.12, 0.0, ((i % 3) - 1.0) * 0.1) * far * far), Vector3.ZERO)


func _is_on(howard: Howard) -> bool:
	var at: Vector3 = global_transform.affine_inverse() * howard.global_position
	return howard.is_on_floor() and absf(at.y) < 0.25 and absf(at.x) < size.x * 0.5 + 0.25 and absf(at.z) < size.z * 0.5 + 0.25


func _give_way() -> void:
	standing = false
	_time = 0.0
	_collider.disabled = true
	_whole.visible = false
	_grind.stop()
	SoundBank.play_at("stone_fall", global_position, 2.0)
	CaseState.make_noise(global_position, 14.0)
	CaseState.think_once("ledge_goes")
	for at: Transform3D in _pieces:
		var chunk: RigidBody3D = RigidBody3D.new()
		chunk.mass = 18.0
		chunk.collision_layer = StreetClutter.LIGHT
		chunk.collision_mask = 1 | StreetClutter.LIGHT
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = Vector3(size.x / 3.0 - 0.05, size.y - 0.03, size.z / 2.0 - 0.05)
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = shape
		chunk.add_child(collider)
		chunk.add_child(MeshKit.instance(_lump, _stone))
		get_parent().add_child(chunk)
		chunk.global_transform = global_transform * at
		chunk.linear_velocity = Vector3(randf_range(-0.6, 0.6), randf_range(-0.8, 0.0), randf_range(-0.6, 0.6))
		chunk.angular_velocity = Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3))
		get_tree().create_timer(GONE - 0.5, false).timeout.connect(chunk.queue_free)
	await get_tree().create_timer(0.5, false).timeout
	_dust.emitting = false
	await get_tree().create_timer(GONE - 0.5, false).timeout
	_mend()


## Never with somebody standing where it goes.
func _mend() -> void:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	while howard != null and howard.global_position.distance_to(global_position) < 1.8:
		await get_tree().physics_frame
	_collider.disabled = false
	_whole.visible = true
	_open_up(0.0)
	_whole.scale = Vector3.ONE * 0.6
	create_tween().tween_property(_whole, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	standing = true
