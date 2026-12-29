class_name StaticBatch
extends Node3D
## Gathers a street's worth of small pieces into one mesh for each material, and its walls into one body for each footstep surface. The gathering is done in ordinary memory: a piece never
## goes to the graphics card by itself. (On Direct3D every buffer takes at least 64 KB there, however small it is, and a street has thousands of pieces.)

const WORLD_LAYER: int = 1

## Everything of one material, so far.
class Heap:
	extends RefCounted
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var spots: PackedVector2Array = PackedVector2Array()
	var faces: PackedInt32Array = PackedInt32Array()

	## Ready for an ArrayMesh.
	func arrays() -> Array:
		var out: Array = []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = points
		out[Mesh.ARRAY_NORMAL] = normals
		out[Mesh.ARRAY_INDEX] = faces
		if not spots.is_empty():
			spots.resize(points.size())
			out[Mesh.ARRAY_TEX_UV] = spots
		return out

var _heaps: Dictionary[Material, Heap] = {}
var _bodies: Dictionary[String, StaticBody3D] = {}


## A mesh that already exists. For the shapes that a street is made of, add_arrays() is a good deal quicker.
func add(mesh: Mesh, material: Material, at: Transform3D) -> void:
	add_arrays(mesh.surface_get_arrays(0), material, at)


## Mesh arrays, straight from MeshKit.
func add_arrays(arrays: Array, material: Material, at: Transform3D) -> void:
	if not _heaps.has(material):
		_heaps[material] = Heap.new()
	var heap: Heap = _heaps[material]
	var base: int = heap.points.size()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	heap.points.append_array(at * points)
	heap.normals.append_array(Transform3D(at.basis.orthonormalized(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		if heap.spots.size() < base:
			heap.spots.resize(base)
		heap.spots.append_array(arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
	var from: int = heap.faces.size()
	if arrays[Mesh.ARRAY_INDEX] == null:
		heap.faces.resize(from + points.size())
		for i: int in points.size():
			heap.faces[from + i] = base + i
		return
	var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	heap.faces.append_array(faces)
	if base > 0:
		for i: int in range(from, from + faces.size()):
			heap.faces[i] += base


## A rounded box from its two corners, in meters.
func box(low: Vector3, high: Vector3, material: Material, bevel: float = 0.02) -> void:
	add_arrays(MeshKit.box_arrays((high - low).abs(), bevel), material, Transform3D(Basis.IDENTITY, (low + high) * 0.5))


func turned_box(center: Vector3, size: Vector3, turn: Vector3, material: Material, bevel: float = 0.01) -> void:
	add_arrays(MeshKit.box_arrays(size, bevel), material, Transform3D(Basis.from_euler(turn), center))


func bar(from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	add_arrays(MeshKit.bar_arrays(from.distance_to(to), radius, 12), material, Transform3D(MeshKit._basis_along(to - from), from))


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


## What has been gathered and not yet committed.
func heaps() -> Dictionary[Material, Heap]:
	return _heaps


## `range_end` is how far off it's still drawn, in meters. 0 is always.
func commit(label: String, range_end: float = 0.0) -> void:
	for material: Material in _heaps:
		var whole: ArrayMesh = ArrayMesh.new()
		whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _heaps[material].arrays())
		var out: MeshInstance3D = MeshInstance3D.new()
		out.name = "%s_%s" % [label, material.resource_name if not material.resource_name.is_empty() else "mesh"]
		out.mesh = whole
		out.material_override = material
		out.visibility_range_end = range_end
		add_child(out, true)
	_heaps.clear()
