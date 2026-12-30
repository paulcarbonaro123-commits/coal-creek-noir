class_name BreakableWindow
extends StaticBody3D
## Glass. A brick, a boot or a bullet all do the same thing to it, and half the street hears. It's either a glazed case on a wall, with something in it, or with `through` it's a window, and once
## the glass has gone it's a way in. The node is the middle of the back of it, and +Z is out of the wall. A skylight is one on its back, and a man who jumps on it goes through.

const LOUD: float = 18.0
const SHARDS: int = 12
const LIFE: float = 9.0
## Coming down on it at this many meters a second is more than it can take. An honest jump is 6.4.
const BEARS: float = 5.0

@export var wide: float = 1.5
@export var tall: float = 1.1
@export var deep: float = 0.34
## A window in a wall, or a roof: nothing behind the glass but the room.
@export var through: bool = false
## What is painted on the board at the back of it.
@export_multiline var words: String = ""

var broken: bool = false

var _pane: MeshInstance3D
var _collider: CollisionShape3D
## What's left in the frame afterward.
var _teeth: Node3D
static var _glass: StandardMaterial3D
static var _grimy: StandardMaterial3D


func _ready() -> void:
	collision_layer = StaticBatch.WORLD_LAYER
	collision_mask = 0
	set_meta(&"surface", "tile")
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	var wood: Material = PBRMaterialLibrary.material("painted", Color("5a6a62"))
	var x: float = wide * 0.5
	var y: float = tall * 0.5
	if not through:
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
	_pane = MeshKit.instance(MeshKit.box(Vector3(wide, tall, 0.008), 0.0), grimy() if through else glass(), Vector3(0, 0, deep - 0.02))
	add_child(_pane)
	if through:
		# The bars go with it.
		_pane.add_child(MeshKit.instance(MeshKit.box(Vector3(0.035, tall, 0.03), 0.004), wood))
		for row: float in [-0.17, 0.17]:
			_pane.add_child(MeshKit.instance(MeshKit.box(Vector3(wide, 0.035, 0.028), 0.004), wood, Vector3(0, tall * row, 0)))
		_teeth = Node3D.new()
		_teeth.position.z = deep - 0.02
		_teeth.visible = false
		add_child(_teeth)
		for i: int in 12:
			var long: float = 0.05 + (i * 37 % 11) * 0.007
			var piece: MeshInstance3D = MeshKit.instance(MeshKit.cutout(PackedVector2Array([Vector2(-0.05, 0.0), Vector2(0.06, 0.0), Vector2(0.012 * (i % 3 - 1), long)]), 0.007), glass())
			var edge: int = i % 4
			var along: float = ((i / 4) - 1.0) * 0.36
			var foot: Vector3 = [Vector3(along * wide, -y, 0), Vector3(x, along * tall, 0), Vector3(-along * wide, y, 0), Vector3(-x, -along * tall, 0)][edge]
			piece.transform = Transform3D(Basis(Vector3.BACK, edge * PI * 0.5) * Basis(Vector3.UP, PI * 0.5), foot)
			_teeth.add_child(piece)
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
		if _teeth != null:
			_teeth.visible = true


static func glass() -> StandardMaterial3D:
	if _glass == null:
		_glass = PBRMaterialLibrary.plain(Color(0.55, 0.68, 0.72, 0.2), 0.04).duplicate() as StandardMaterial3D
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _glass


## Glass that nobody has washed since the bank had a cleaner.
static func grimy() -> StandardMaterial3D:
	if _grimy == null:
		_grimy = glass().duplicate() as StandardMaterial3D
		_grimy.albedo_color = Color(0.2, 0.24, 0.24, 0.72)
		_grimy.roughness = 0.35
	return _grimy


## It holds a man who's standing on it.
func take_weight(speed: float) -> void:
	if through and global_basis.z.y > 0.7 and speed > BEARS:
		shatter(Vector3.DOWN)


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
	if _teeth != null:
		_teeth.visible = true
	_collider.set_deferred("disabled", true)
	SoundBank.play_at("glass_break", global_position, 4.0)
	CaseState.make_noise(global_position, LOUD)
	get_tree().call_group(&"lookouts", &"go_and_look", global_position + global_basis.z * 1.2, LOUD)
	for i: int in (SHARDS * 2 if through else SHARDS):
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
