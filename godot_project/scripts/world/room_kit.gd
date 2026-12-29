class_name RoomKit
extends RefCounted
## What rooms are furnished with: walls, counters, stools, pendant lamps, pictures, posters, shelves of books with a title on every spine, and flags. Everything goes into the
## room's own StaticBatch, so a whole shop is a handful of meshes. Never people.

const INK: Color = Color("1d1714")
const CLOTHS: Array[Color] = [Color("6a2420"), Color("2f4a5a"), Color("3d5a3a"), Color("7a5a2c"), Color("4a3046"), Color("2a3230"), Color("8a7a52"), Color("54301f"), Color("1f2c44"), Color("70685a")]


static func wood(tint: Color = Color("8a6444")) -> Material:
	return PBRMaterialLibrary.material("wood", tint)


static func paint(color: Color, rough: float = 0.75) -> Material:
	return PBRMaterialLibrary.worn(color, rough, 0.0, 1.2)


static func brass() -> Material:
	return PBRMaterialLibrary.worn(Color("a07c3c"), 0.32, 0.9, 0.1)


static func steel() -> Material:
	return PBRMaterialLibrary.worn(Color("9aa0a2"), 0.34, 0.85, 0.3)


## The inside of a room: paper on the walls, a dado under it, a rail between them, and a ceiling. `gaps` are doorways to leave alone: [side, from, to, how high]. Sides are "n", "s", "e", "w".
static func paper(batch: StaticBatch, room: AABB, wall: Material, dado: Material, ceiling: Material, gaps: Array[Array] = []) -> void:
	var a: Vector3 = room.position
	var b: Vector3 = room.end
	batch.box(Vector3(a.x, b.y - 0.04, a.z), Vector3(b.x, b.y, b.z), ceiling, 0.0)
	for side: String in ["n", "s", "e", "w"]:
		var along_x: bool = side in ["n", "s"]
		var from: float = a.x if along_x else a.z
		var to: float = b.x if along_x else b.z
		var runs: Array[Vector2] = [Vector2(from, to)]
		for gap: Array in gaps:
			if gap[0] != side:
				continue
			var cut: Array[Vector2] = []
			for run: Vector2 in runs:
				if float(gap[1]) > run.x and float(gap[2]) < run.y:
					cut.append(Vector2(run.x, gap[1]))
					cut.append(Vector2(gap[2], run.y))
				else:
					cut.append(run)
			runs = cut
			_strip(batch, side, room, Vector2(gap[1], gap[2]), gap[3], b.y, 0.02, wall)
		for run: Vector2 in runs:
			_strip(batch, side, room, run, a.y, b.y, 0.02, wall)
			_strip(batch, side, room, run, a.y, a.y + 0.95, 0.045, dado)
			_strip(batch, side, room, run, a.y + 0.95, a.y + 1.0, 0.065, dado)


static func _strip(batch: StaticBatch, side: String, room: AABB, run: Vector2, y0: float, y1: float, thick: float, material: Material) -> void:
	if run.y - run.x < 0.02 or y1 - y0 < 0.01:
		return
	match side:
		"n": batch.box(Vector3(run.x, y0, room.position.z), Vector3(run.y, y1, room.position.z + thick), material, 0.0)
		"s": batch.box(Vector3(run.x, y0, room.end.z - thick), Vector3(run.y, y1, room.end.z), material, 0.0)
		"w": batch.box(Vector3(room.position.x, y0, run.x), Vector3(room.position.x + thick, y1, run.y), material, 0.0)
		"e": batch.box(Vector3(room.end.x - thick, y0, run.x), Vector3(room.end.x, y1, run.y), material, 0.0)


## A shade on a cord, and the light in it. `shade` of zero alpha leaves only the light.
static func pendant(batch: StaticBatch, at: Vector3, ceiling: float, color: Color, energy: float, reach: float, shade: Color = Color("2f463c")) -> OmniLight3D:
	if shade.a > 0.0:
		batch.bar(at + Vector3.UP * 0.12, Vector3(at.x, ceiling, at.z), 0.006, PBRMaterialLibrary.plain(Color("0c0d0f"), 0.7))
		batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.2, 0), Vector2(0.17, 0.07), Vector2(0.05, 0.14), Vector2(0, 0.15)]), 20), paint(shade, 0.4), Transform3D(Basis.IDENTITY, at))
		batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, -0.03), Vector2(0.04, -0.01), Vector2(0.045, 0.03), Vector2(0, 0.06)]), 12), PBRMaterialLibrary.glow(color, 3.0), Transform3D(Basis.IDENTITY, at))
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.4
	light.light_volumetric_fog_energy = 0.5
	light.position = at - Vector3.UP * 0.12
	batch.add_child(light)
	return light


## Flat words. `turn` is about the upright: 0 faces +Z.
static func words(parent: Node3D, text: String, at: Vector3, turn: float, tall: float, color: Color, lit: bool = false) -> Label3D:
	var out: Label3D = Label3D.new()
	out.text = text
	out.font_size = 72
	out.pixel_size = tall / 72.0
	out.modulate = color
	out.outline_size = 0
	out.shaded = not lit
	out.double_sided = false
	out.position = at
	out.rotation.y = turn
	out.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	out.visibility_range_end = 45.0
	parent.add_child(out)
	return out


## A sheet of paper on a wall with something printed on it. The first line is the big one.
static func poster(batch: StaticBatch, at: Vector3, turn: float, size: Vector2, lines: Array, sheet: Color = Color("c9bd9c"), ink: Color = INK, tilt: float = 0.0) -> void:
	var face: Basis = Basis(Vector3.UP, turn) * Basis(Vector3.BACK, tilt)
	batch.add_arrays(MeshKit.box_arrays(Vector3(size.x, size.y, 0.006), 0.0), PBRMaterialLibrary.worn(sheet, 0.9), Transform3D(face, at))
	# The big line, and then the rest of it as one piece of lettering.
	var rows: float = 1.6 + (lines.size() - 1)
	var row: float = size.y * 0.86 / rows
	var top: float = size.y * 0.43 - row * 0.8
	var heading: String = str(lines[0])
	if not heading.is_empty():
		words(batch, heading, at + face * Vector3(0, top, 0.007), turn, minf(row * 0.95, size.x * 1.7 / maxf(4.0, heading.length())), ink).rotation.z = tilt
	if lines.size() < 2:
		return
	var longest: int = 4
	for line: Variant in lines.slice(1):
		longest = maxi(longest, str(line).length())
	var small: float = minf(row * 0.62, size.x * 1.7 / longest)
	var rest: Label3D = words(batch, "\n".join(PackedStringArray(lines.slice(1))), at + face * Vector3(0, top - row * (1.3 + (lines.size() - 2) * 0.5), 0.007), turn, small, ink)
	rest.rotation.z = tilt
	rest.line_spacing = (row / small - 1.36) * 72.0


## A framed picture. `which` picks the view: the ridge, the breaker, a bowl of something, the creek, a horse. All of them were done by the same lady at the same class.
static func picture(batch: StaticBatch, at: Vector3, turn: float, size: Vector2, which: int) -> void:
	var face: Basis = Basis(Vector3.UP, turn)
	var frame: Material = wood([Color("6b4a34"), Color("a2844c"), Color("3a2c24")][which % 3])
	for edge: Array in [[Vector3(0, size.y * 0.5, 0), Vector3(size.x + 0.08, 0.05, 0.035)], [Vector3(0, -size.y * 0.5, 0), Vector3(size.x + 0.08, 0.05, 0.035)],
			[Vector3(size.x * 0.5, 0, 0), Vector3(0.05, size.y, 0.035)], [Vector3(-size.x * 0.5, 0, 0), Vector3(0.05, size.y, 0.035)]]:
		batch.add_arrays(MeshKit.box_arrays(edge[1], 0.008), frame, Transform3D(face, at + face * (edge[0] as Vector3)))
	var canvas: QuadMesh = QuadMesh.new()
	canvas.size = size
	var out: MeshInstance3D = MeshKit.instance(canvas, _painting(which % 5), at + face * Vector3(0, 0, 0.012), Vector3(0, turn, 0))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visibility_range_end = 30.0
	batch.add_child(out)


static var _paintings: Dictionary[int, StandardMaterial3D] = {}


## Ninety-six dabs by sixty-four, and the filter does the rest.
static func _painting(which: int) -> StandardMaterial3D:
	if _paintings.has(which):
		return _paintings[which]
	var image: Image = Image.create(96, 64, true, Image.FORMAT_RGB8)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 90 + which
	noise.frequency = 0.05
	for y: int in 64:
		for x: int in 96:
			var dab: float = noise.get_noise_2d(x * 2.4, y * 5.0) * 0.12
			var color: Color = Color("8fa0a8").lerp(Color("d9b98a"), clampf(y / 40.0 + dab, 0.0, 1.0))
			var hill: float = 30.0 + sin(x * 0.07 + which) * 7.0 + noise.get_noise_1d(x * 3.0) * 6.0
			if y > hill:
				color = Color("3c4a34").lerp(Color("5a5234"), clampf((y - hill) / 26.0 + dab * 2.0, 0.0, 1.0))
			match which:
				1:
					# Number Nine's breaker, from the good side.
					if x > 40 and x < 72 and y > 14 + absi(x - 56) * 0.5 and y < 46:
						color = Color("3a302c").lightened(0.1 * float((x / 4 + y / 5) % 2) + dab)
				2:
					var from: Vector2 = Vector2(x - 48, (y - 38) * 1.6)
					color = Color("5a4030").lightened(dab + 0.05)
					if from.length() < 26.0 and y > 34:
						color = Color("b8b2a0").darkened(0.3 * absf(from.x) / 26.0)
					for fruit: Vector2 in [Vector2(38, 30), Vector2(50, 26), Vector2(60, 31)]:
						if Vector2(x, y).distance_to(fruit) < 9.0:
							color = Color("a83a24").lightened(clampf((fruit.y - y) * 0.03, 0.0, 0.3))
				3:
					if y > hill and absf(x - 48.0 - sin(y * 0.18) * 12.0) < (y - hill) * 0.35:
						color = Color("7f98a4").lightened(dab)
				4:
					# It's a horse. She had trouble with the legs.
					if Vector2((x - 46) / 17.0, (y - 34) / 7.0).length() < 1.0 or Vector2((x - 65) / 5.0, (y - 25) / 6.0).length() < 1.0 or (y > 36 and y < 52 and x in [33, 34, 40, 52, 58, 59]):
						color = Color("4a2c1c").lightened(dab)
			image.set_pixel(x, y, color.darkened(0.25))
	image.generate_mipmaps()
	var out: StandardMaterial3D = StandardMaterial3D.new()
	out.albedo_texture = ImageTexture.create_from_image(image)
	out.roughness = 0.55
	_paintings[which] = out
	return out


## A run of books on one shelf, standing. With `titled`, one after another gets its own title down the spine, starting at `first`. Returns the next one to use.
static func books(batch: StaticBatch, from: Vector3, to: Vector3, face: Vector3, titled: bool, first: int) -> int:
	var along: Vector3 = (to - from).normalized()
	var length: float = from.distance_to(to)
	var basis: Basis = Basis(Vector3.UP, atan2(face.x, face.z))
	var at: float = 0.02
	var n: int = first
	while at < length - 0.05:
		var roll: int = absi(hash(Vector3(from.x + at, from.y, from.z)))
		if roll % 13 == 0:
			at += 0.05 + (roll % 5) * 0.02
			continue
		var wide: float = 0.03 + (roll % 7) * 0.0045
		var tall: float = 0.2 + (roll % 11) * 0.008
		var middle: Vector3 = from + along * (at + wide * 0.5) + Vector3.UP * tall * 0.5
		batch.add_arrays(_book(wide, tall), PBRMaterialLibrary.worn(CLOTHS[(roll / 7) % CLOTHS.size()], 0.7, 0.0, 0.3), Transform3D(basis, middle))
		if titled:
			batch.add_arrays(SpineAtlas.strip(n % TownSigns.TITLES.size(), minf(wide * 0.8, 0.026), tall * 0.94), SpineAtlas.ink(), Transform3D(basis * Basis(Vector3.BACK, -PI * 0.5), middle + face * 0.0808))
			n += 1
		at += wide + 0.002
	return n


static var _volumes: Dictionary[Vector2i, Array] = {}


## The four sides of a book that anybody sees on a shelf: the spine, the two boards and the top.
static func _book(wide: float, tall: float) -> Array:
	var key: Vector2i = Vector2i(roundi(wide * 10000.0), roundi(tall * 1000.0))
	if _volumes.has(key):
		return _volumes[key]
	var h: Vector3 = Vector3(wide, tall, 0.16) * 0.5
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var faces: PackedInt32Array = PackedInt32Array()
	for side: Array in [[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD]]:
		var out: Vector3 = side[0]
		var across: Vector3 = side[1]
		var up: Vector3 = side[2]
		var base: int = points.size()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
			points.append((out + across * corner.x + up * corner.y) * h)
			normals.append(out)
		faces.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = faces
	_volumes[key] = arrays
	return arrays


static func stool(batch: StaticBatch, at: Vector3, tall: float, seat: Color = Color("5a1f22")) -> void:
	batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, tall - 0.06), Vector2(0.17, tall - 0.055), Vector2(0.18, tall - 0.02), Vector2(0.16, tall), Vector2(0, tall)]), 18), PBRMaterialLibrary.worn(seat, 0.5), Transform3D(Basis.IDENTITY, at))
	batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.17, 0.015), Vector2(0.025, 0.05), Vector2(0.025, tall - 0.05), Vector2(0, tall - 0.05)]), 14), steel(), Transform3D(Basis.IDENTITY, at))


## Two benches with a table between them, along Z.
static func booth(batch: StaticBatch, at: Vector3, seat: Color) -> void:
	var cloth: Material = PBRMaterialLibrary.worn(seat, 0.45, 0.0, 0.4)
	for side: float in [-1.0, 1.0]:
		batch.block(at + Vector3(-0.55, 0, side * 0.62 - 0.22), at + Vector3(0.55, 0.44, side * 0.62 + 0.22), cloth, "wood", 0.04)
		batch.block(at + Vector3(-0.55, 0.44, side * 0.86 - 0.06), at + Vector3(0.55, 1.05, side * 0.86 + 0.06), cloth, "wood", 0.04)
	batch.block(at + Vector3(-0.5, 0.71, -0.33), at + Vector3(0.5, 0.75, 0.33), wood(Color("b89468")), "wood", 0.012)
	batch.bar(at, at + Vector3.UP * 0.71, 0.035, steel())


## A round table for two, and where the cup goes.
static func small_table(batch: StaticBatch, at: Vector3, top: Color = Color("8a6444")) -> void:
	batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.24, 0), Vector2(0.24, 0.02), Vector2(0.03, 0.05), Vector2(0.03, 0.7), Vector2(0.36, 0.71), Vector2(0.36, 0.74), Vector2(0, 0.745)]), 24), wood(top), Transform3D(Basis.IDENTITY, at))
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.34
	shape.height = 0.74
	batch.solid_shape(shape, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.37), "wood")


static func cup(batch: StaticBatch, at: Vector3, color: Color = Color("c9c2b0")) -> void:
	batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.038, 0.08), Vector2(0.034, 0.08), Vector2(0.025, 0.01), Vector2(0, 0.01)]), 14), PBRMaterialLibrary.plain(color, 0.3), Transform3D(Basis.IDENTITY, at))


## A counter with a top on it, solid.
static func counter(batch: StaticBatch, low: Vector3, high: Vector3, front: Material, top: Material) -> void:
	batch.block(low, Vector3(high.x, high.y - 0.05, high.z), front, "wood", 0.02)
	batch.block(Vector3(low.x - 0.06, high.y - 0.05, low.z - 0.06), high + Vector3(0.06, 0, 0.06), top, "wood", 0.015)


## A wall clock. It's eight minutes to nine, in here as everywhere.
static func clock(batch: StaticBatch, at: Vector3, turn: float) -> void:
	var face: Basis = Basis(Vector3.UP, turn)
	var flat: Basis = face * Basis(Vector3.RIGHT, PI * 0.5)
	batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.17, 0), Vector2(0.18, 0.03), Vector2(0.155, 0.045), Vector2(0.15, 0.03)]), 28), PBRMaterialLibrary.plain(Color("241e1a"), 0.4), Transform3D(flat, at))
	batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.155, 0.02), Vector2(0, 0.02)]), 28), PBRMaterialLibrary.plain(Color("d8d0b8"), 0.6), Transform3D(flat, at))
	for hand: Array in [[TAU * 52.0 / 60.0, 0.12, 0.007], [TAU * 8.87 / 12.0, 0.08, 0.011]]:
		var way: Vector3 = face * Vector3(sin(hand[0]), cos(hand[0]), 0.0)
		var up: Vector3 = at + face * Vector3(0, 0, 0.027)
		batch.bar(up, up + way * float(hand[1]), float(hand[2]) * 0.5, PBRMaterialLibrary.plain(Color("15110f"), 0.5))
