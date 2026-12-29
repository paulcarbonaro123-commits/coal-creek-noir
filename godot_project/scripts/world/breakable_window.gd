class_name BreakableWindow
extends StaticBody3D
## A glazed case on a wall, with something in it. A brick, a boot or a bullet all do the same thing to it, and half the street hears. The node is the middle of the back of it,
## and +Z is out of the wall.

const LOUD: float = 18.0
const SHARDS: int = 12
const LIFE: float = 9.0

@export var wide: float = 1.5
@export var tall: float = 1.1
@export var deep: float = 0.34
## What is painted on the board at the back of it.
@export_multiline var words: String = ""

var broken: bool = false

var _pane: MeshInstance3D
var _collider: CollisionShape3D
static var _glass: StandardMaterial3D


func _ready() -> void:
	collision_layer = StaticBatch.WORLD_LAYER
	collision_mask = 0
	set_meta(&"surface", "tile")
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	var wood: Material = PBRMaterialLibrary.material("painted", Color("5a6a62"))
	var x: float = wide * 0.5
	var y: float = tall * 0.5
	batch.box(Vector3(-x, -y, 0.0), Vector3(x, y, 0.03), PBRMaterialLibrary.worn(Color("8c7f68"), 0.9))
	for bar: Array in [[-x - 0.05, -y - 0.05, x + 0.05, -y], [-x - 0.05, y, x + 0.05, y + 0.05], [-x - 0.05, -y, -x, y], [x, -y, x + 0.05, y]]:
		batch.block(Vector3(bar[0], bar[1], 0.0), Vector3(bar[2], bar[3], deep), wood, "wood", 0.008)
	batch.commit("case")
	if not words.is_empty():
		var bill: Label3D = Label3D.new()
		bill.text = words
		bill.font_size = 64
		bill.pixel_size = 0.0016
		bill.modulate = Color("2a1c18")
		bill.shaded = true
		bill.position = Vector3(0, tall * 0.12, 0.034)
		add_child(bill)
	_pane = MeshKit.instance(MeshKit.box(Vector3(wide, tall, 0.008), 0.0), glass(), Vector3(0, 0, deep - 0.02))
	add_child(_pane)
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(wide, tall, 0.03)
	_collider = CollisionShape3D.new()
	_collider.shape = box
	_collider.position.z = deep - 0.02
	add_child(_collider)
	if CaseState.is_used_up(self):
		broken = true
		_pane.visible = false
		_collider.disabled = true


static func glass() -> StandardMaterial3D:
	if _glass == null:
		_glass = PBRMaterialLibrary.plain(Color(0.55, 0.68, 0.72, 0.2), 0.04).duplicate() as StandardMaterial3D
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _glass


func take_shot(_version: int, direction: Vector3) -> void:
	shatter(direction)


func take_kick(direction: Vector3, _shove: float) -> void:
	shatter(direction)


func take_brick(direction: Vector3) -> void:
	shatter(direction)


func shatter(direction: Vector3) -> void:
	if broken:
		return
	broken = true
	CaseState.use_up(self)
	SaveManager.save_soon()
	_pane.visible = false
	_collider.set_deferred("disabled", true)
	SoundBank.play_at("glass_break", global_position, 4.0)
	CaseState.make_noise(global_position, LOUD)
	get_tree().call_group(&"lookouts", &"go_and_look", global_position + global_basis.z * 1.2, LOUD)
	for i: int in SHARDS:
		var span: float = randf_range(0.12, 0.3)
		var cut: PackedVector2Array = PackedVector2Array([Vector2(-span, -span * 0.4), Vector2(span * 0.8, -span * 0.6), Vector2(span * randf_range(-0.4, 0.4), span)])
		var shard: RigidBody3D = RigidBody3D.new()
		shard.mass = 0.2
		shard.collision_layer = 0
		shard.collision_mask = 1
		shard.continuous_cd = true
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = Vector3(0.02, span, span)
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = shape
		shard.add_child(collider)
		var piece: MeshInstance3D = MeshKit.instance(MeshKit.cutout(cut, 0.007), glass())
		shard.add_child(piece)
		get_parent().add_child(shard)
		shard.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(randf_range(-0.45, 0.45) * wide, randf_range(-0.45, 0.45) * tall, deep))
		shard.linear_velocity = direction * randf_range(0.2, 1.2) + global_basis.z * randf_range(0.2, 1.4) + Vector3(randf_range(-0.6, 0.6), randf_range(0.0, 1.0), randf_range(-0.6, 0.6))
		shard.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		get_tree().create_timer(LIFE, false).timeout.connect(shard.queue_free)
