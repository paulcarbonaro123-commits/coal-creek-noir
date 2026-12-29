class_name MeshKit
extends RefCounted
## Shapes for stand-in architecture and props: rounded boxes, turned pieces, cut profiles. Never people.

## Shapes that have been worked out once, in ordinary memory. A mesh made of one only stays on the graphics card for as long as something is showing it.
static var _shapes: Dictionary[String, Array] = {}
static var _shown: Dictionary[String, WeakRef] = {}


## A box with its edges taken off and smoothed, so it catches a highlight.
static func box(size: Vector3, bevel: float = 0.02) -> ArrayMesh:
	var key: String = "%.3f,%.3f,%.3f,%.3f" % [size.x, size.y, size.z, bevel]
	var there: ArrayMesh = _still_shown(key)
	return there if there != null else _show(key, box_arrays(size, bevel))


## Two of the same shape share one mesh, as long as either of them is about.
static func _still_shown(key: String) -> ArrayMesh:
	return (_shown[key] as WeakRef).get_ref() as ArrayMesh if _shown.has(key) else null


static func _show(key: String, arrays: Array) -> ArrayMesh:
	var out: ArrayMesh = _from_arrays(arrays)
	_shown[key] = weakref(out)
	return out


## The same box as mesh arrays, for a StaticBatch.
static func box_arrays(size: Vector3, bevel: float = 0.02) -> Array:
	var key: String = "%.3f,%.3f,%.3f,%.3f" % [size.x, size.y, size.z, bevel]
	if _shapes.has(key):
		return _shapes[key]
	var half: Vector3 = size * 0.5
	var cut: float = minf(bevel, minf(half.x, minf(half.y, half.z)) * 0.8)
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	for corner: int in 8:
		var s: Vector3 = Vector3(1.0 if corner & 1 else -1.0, 1.0 if corner & 2 else -1.0, 1.0 if corner & 4 else -1.0)
		for axis: int in 3:
			var p: Vector3 = Vector3(half.x - cut, half.y - cut, half.z - cut)
			p[axis] = half[axis]
			points.append(p * s)
			var n: Vector3 = Vector3.ZERO
			n[axis] = s[axis]
			normals.append(n)
	var faces: PackedInt32Array = PackedInt32Array()
	for axis: int in 3:
		var u: int = 1 << ((axis + 1) % 3)
		var v: int = 1 << ((axis + 2) % 3)
		for side: int in [0, 1 << axis]:
			_quad(faces, points, normals, side * 3 + axis, (side | u) * 3 + axis, (side | u | v) * 3 + axis, (side | v) * 3 + axis)
		# The four edges that run along this axis join the faces of the other two.
		var j: int = (axis + 1) % 3
		var k: int = (axis + 2) % 3
		for around: int in 4:
			var low: int = (u if around & 1 else 0) | (v if around & 2 else 0)
			var high: int = low | (1 << axis)
			_quad(faces, points, normals, low * 3 + j, high * 3 + j, high * 3 + k, low * 3 + k)
	for corner: int in 8:
		_triangle(faces, points, normals, corner * 3, corner * 3 + 1, corner * 3 + 2)
	_shapes[key] = _arrays(points, normals, faces)
	return _shapes[key]


## Turned on a lathe: `profile` is (radius, height) from the bottom up. Repeat a point to get a hard edge.
static func lathe(profile: PackedVector2Array, sides: int = 24) -> ArrayMesh:
	var key: String = "lathe%d,%d,%d" % [hash(profile), profile.size(), sides]
	var there: ArrayMesh = _still_shown(key)
	return there if there != null else _show(key, lathe_arrays(profile, sides))


static func lathe_arrays(profile: PackedVector2Array, sides: int = 24) -> Array:
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var faces: PackedInt32Array = PackedInt32Array()
	for i: int in profile.size() - 1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		if a.distance_to(b) < 0.0001:
			continue
		var slope: Vector2 = Vector2(b.y - a.y, a.x - b.x).normalized()
		var base: int = points.size()
		for side: int in sides + 1:
			var turn: float = TAU * side / sides
			var out: Vector3 = Vector3(cos(turn), 0.0, sin(turn))
			var n: Vector3 = (out * slope.x + Vector3.UP * slope.y).normalized()
			points.append(out * a.x + Vector3.UP * a.y)
			points.append(out * b.x + Vector3.UP * b.y)
			normals.append(n)
			normals.append(n)
		for side: int in sides:
			var at: int = base + side * 2
			_quad(faces, points, normals, at, at + 1, at + 3, at + 2)
	return _arrays(points, normals, faces)


## A round bar standing on the origin. Bars of one thickness are all the same bar, stretched.
static func bar_arrays(length: float, radius: float, sides: int = 12) -> Array:
	var key: String = "bar%.4f,%.3f,%d" % [radius, length, sides]
	if not _shapes.has(key):
		_shapes[key] = lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(radius, 0), Vector2(radius, length), Vector2(0, length)]), sides)
	return _shapes[key]


## A straight round bar from one point to another, closed at both ends.
static func bar(from: Vector3, to: Vector3, radius: float, sides: int = 12) -> ArrayMesh:
	var straight: Array = bar_arrays(from.distance_to(to), radius, sides)
	var turn: Transform3D = Transform3D(_basis_along(to - from), from)
	return _mesh(turn * (straight[Mesh.ARRAY_VERTEX] as PackedVector3Array), Transform3D(turn.basis, Vector3.ZERO) * (straight[Mesh.ARRAY_NORMAL] as PackedVector3Array), straight[Mesh.ARRAY_INDEX])


## A flat outline given thickness along X. `outline` is (z, y). For grips, frames, boots.
static func cutout(outline: PackedVector2Array, thickness: float) -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var faces: PackedInt32Array = PackedInt32Array()
	var cut: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	for side: float in [-1.0, 1.0]:
		var base: int = points.size()
		for p: Vector2 in outline:
			points.append(Vector3(side * thickness * 0.5, p.y, p.x))
			normals.append(Vector3(side, 0.0, 0.0))
		for i: int in range(0, cut.size(), 3):
			_triangle(faces, points, normals, base + cut[i], base + cut[i + 1], base + cut[i + 2])
	var clockwise: float = -1.0 if Geometry2D.is_polygon_clockwise(outline) else 1.0
	for i: int in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var n: Vector2 = Vector2(b.y - a.y, a.x - b.x).normalized() * clockwise
		var base: int = points.size()
		for p: Vector2 in [a, b]:
			for side: float in [-1.0, 1.0]:
				points.append(Vector3(side * thickness * 0.5, p.y, p.x))
				normals.append(Vector3(0.0, n.y, n.x))
		_quad(faces, points, normals, base, base + 1, base + 3, base + 2)
	return _mesh(points, normals, faces)


## A pitched roof: a triangle along X (`ridge_x`) or Z, sitting on y = 0.
static func gable(width: float, depth: float, rise: float, ridge_x: bool) -> ArrayMesh:
	var span: float = depth if ridge_x else width
	var length: float = width if ridge_x else depth
	var mesh: ArrayMesh = cutout(PackedVector2Array([Vector2(-span * 0.5, 0.0), Vector2(span * 0.5, 0.0), Vector2(0.0, rise)]), length)
	if ridge_x:
		return mesh
	var tool: SurfaceTool = SurfaceTool.new()
	tool.append_from(mesh, 0, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
	return tool.commit()


## A low, uneven heap: old snow, slush, coal.
static func mound(radius_x: float, radius_z: float, height: float, noise_seed: int) -> ArrayMesh:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = 0.55
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: int = 6
	var sides: int = 40
	for ring: int in rings + 1:
		for side: int in sides:
			var turn: float = TAU * side / sides
			var out: float = float(ring) / rings
			var ragged: float = 1.0 + noise.get_noise_2d(cos(turn) * 1.6, sin(turn) * 1.6) * 0.3
			var p: Vector3 = Vector3(cos(turn) * radius_x * out * ragged, 0.0, sin(turn) * radius_z * out * ragged)
			p.y = height * (1.0 - out * out) * (1.0 + noise.get_noise_2d(p.x * 3.0, p.z * 3.0) * 0.6)
			tool.set_smooth_group(0)
			tool.add_vertex(p)
	for ring: int in rings:
		for side: int in sides:
			var a: int = ring * sides + side
			var b: int = ring * sides + (side + 1) % sides
			for index: int in [a, a + sides, b, b, a + sides, b + sides]:
				tool.add_index(index)
	tool.generate_normals(true)
	return tool.commit()


static func instance(mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var out: MeshInstance3D = MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = material
	out.position = at
	out.rotation = turn
	return out


static func _basis_along(direction: Vector3) -> Basis:
	var y: Vector3 = direction.normalized()
	var x: Vector3 = y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


static func _quad(faces: PackedInt32Array, points: PackedVector3Array, normals: PackedVector3Array, a: int, b: int, c: int, d: int) -> void:
	_triangle(faces, points, normals, a, b, c)
	_triangle(faces, points, normals, a, c, d)


## Adds a triangle the right way round for its own normals. Godot's front faces wind clockwise.
static func _triangle(faces: PackedInt32Array, points: PackedVector3Array, normals: PackedVector3Array, a: int, b: int, c: int) -> void:
	var facing: Vector3 = (points[b] - points[a]).cross(points[c] - points[a])
	var outward: Vector3 = normals[a] + normals[b] + normals[c]
	if facing.dot(outward) > 0.0:
		faces.append_array(PackedInt32Array([a, c, b]))
	else:
		faces.append_array(PackedInt32Array([a, b, c]))


static func _mesh(points: PackedVector3Array, normals: PackedVector3Array, faces: PackedInt32Array) -> ArrayMesh:
	return _from_arrays(_arrays(points, normals, faces))


static func _arrays(points: PackedVector3Array, normals: PackedVector3Array, faces: PackedInt32Array) -> Array:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = faces
	return arrays


static func _from_arrays(arrays: Array) -> ArrayMesh:
	var out: ArrayMesh = ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
