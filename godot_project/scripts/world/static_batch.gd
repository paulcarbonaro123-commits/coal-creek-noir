class_name StaticBatch
extends Node3D
## Gathers a street's worth of small pieces into one mesh for each material, and its walls into one body for each footstep surface.

const WORLD_LAYER: int = 1

var _tools: Dictionary[Material, SurfaceTool] = {}
var _bodies: Dictionary[String, StaticBody3D] = {}


func add(mesh: Mesh, material: Material, at: Transform3D) -> void:
	if not _tools.has(material):
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[material] = tool
	_tools[material].append_from(mesh, 0, at)


## A rounded box from its two corners, in meters.
func box(low: Vector3, high: Vector3, material: Material, bevel: float = 0.02) -> void:
	add(MeshKit.box((high - low).abs(), bevel), material, Transform3D(Basis.IDENTITY, (low + high) * 0.5))


func turned_box(center: Vector3, size: Vector3, turn: Vector3, material: Material, bevel: float = 0.01) -> void:
	add(MeshKit.box(size, bevel), material, Transform3D(Basis.from_euler(turn), center))


func bar(from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	add(MeshKit.bar(from, to, radius), material, Transform3D.IDENTITY)


## Collision only. `surface` is what a boot hears.
func solid(low: Vector3, high: Vector3, surface: String = "concrete") -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = (high - low).abs()
	solid_shape(shape, Transform3D(Basis.IDENTITY, (low + high) * 0.5), surface)


func solid_shape(shape: Shape3D, at: Transform3D, surface: String) -> void:
	if not _bodies.has(surface):
		var body: StaticBody3D = StaticBody3D.new()
		body.name = "Solid" + surface.to_pascal_case()
		body.collision_layer = WORLD_LAYER
		body.collision_mask = 0
		body.set_meta(&"surface", surface)
		add_child(body)
		_bodies[surface] = body
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.transform = at
	_bodies[surface].add_child(collider)


## Seen and solid.
func block(low: Vector3, high: Vector3, material: Material, surface: String = "concrete", bevel: float = 0.02) -> void:
	box(low, high, material, bevel)
	solid(low, high, surface)


func commit(label: String) -> void:
	for material: Material in _tools:
		var tool: SurfaceTool = _tools[material]
		tool.index()
		var out: MeshInstance3D = MeshInstance3D.new()
		out.name = "%s_%s" % [label, material.resource_name if not material.resource_name.is_empty() else "mesh"]
		out.mesh = tool.commit()
		out.material_override = material
		add_child(out, true)
	_tools.clear()
