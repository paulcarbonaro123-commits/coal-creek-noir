class_name StreetBuilder
extends Node3D
## Builds the block from StreetLayout: ground, facades, the shop, the back lot and the cellar. Looks and collision come from the same numbers.
## Everything that does something (people, tapes, doors, fires) is a node in marrow_creek_hub.tscn, where it can be moved by hand.

const NORTH_FACE: float = -8.0
const SOUTH_FACE: float = 8.0
const DEPTH: float = 12.0

var _batch: StaticBatch


func _ready() -> void:
	_ground()
	for building: Dictionary in StreetLayout.BUILDINGS:
		_building(building)
	_shop()
	_clinic()
	_back_lot()
	_stockroom()
	_footbridge()
	_cellar()
	_edges()
	_street_furniture()
	var tank: WaterTank = WaterTank.new()
	tank.name = "WaterTank"
	add_child(tank)


func _begin(label: String) -> void:
	_batch = StaticBatch.new()
	_batch.name = label
	add_child(_batch)


func _mat(slot: String, tint: Color = Color.WHITE) -> StandardMaterial3D:
	return PBRMaterialLibrary.material(slot, tint)


# ------------------------------------------------------------------ ground
func _ground() -> void:
	_begin("Ground")
	for patch: Array in StreetLayout.GROUND:
		var low: Vector3 = Vector3(patch[0], float(patch[4]) - 0.3, patch[2])
		var high: Vector3 = Vector3(patch[1], patch[4], patch[3])
		var surface: String = patch[5]
		var wet: float = patch[6]
		var look: Material = _mat(surface) if wet < 0.0 else PBRMaterialLibrary.wet(surface, wet)
		_batch.block(low, high, look, surface, 0.0)
	# Curbstones, a touch proud of the walk.
	for side: float in [-1.0, 1.0]:
		var spans: Array[Vector2] = [Vector2(-40, 40)]
		if side > 0.0:
			spans = [Vector2(-40, 19.5), Vector2(27, 40)]
		for span: Vector2 in spans:
			var x: float = span.x
			while x < span.y - 0.1:
				var to: float = minf(x + 2.0, span.y)
				_batch.box(Vector3(x + 0.01, -0.1, side * 5.0 - 0.11), Vector3(to - 0.01, StreetLayout.CURB + 0.012, side * 5.0 + 0.11), _mat("concrete", Color("b5b2aa")), 0.03)
				x = to
	for i: int in StreetLayout.SNOW.size():
		var s: Array = StreetLayout.SNOW[i]
		var at: Transform3D = Transform3D(Basis.IDENTITY, Vector3(s[0], float(s[4]) - 0.01, s[1]))
		_batch.add(MeshKit.mound(s[2], s[3], 0.13, i + 3), PBRMaterialLibrary.wet("snow", 0.12), at)
		var shape: CylinderShape3D = CylinderShape3D.new()
		shape.radius = 1.0
		shape.height = 0.05
		# One thin disc each, stretched over by several so an oval heap crunches all the way along.
		var across: float = minf(s[2], s[3])
		var along_x: bool = float(s[2]) > float(s[3])
		var reach: float = maxf(s[2], s[3]) - across
		shape.radius = across * 0.9
		var count: int = maxi(1, int(ceilf(reach / across)) + 1)
		for k: int in count:
			var offset: float = 0.0 if count == 1 else lerpf(-reach, reach, float(k) / (count - 1))
			var spot: Vector3 = Vector3(offset, 0.03, 0.0) if along_x else Vector3(0.0, 0.03, offset)
			_batch.solid_shape(shape, Transform3D(Basis.IDENTITY, at.origin + spot), "snow")
	_batch.commit("ground")


# --------------------------------------------------------------- buildings
func _building(b: Dictionary) -> void:
	_begin("Building_" + str(b["id"]))
	var south: bool = b.get("south", false)
	var x0: float = b["x0"]
	var x1: float = b["x1"]
	var h: float = b["h"]
	var out: float = -1.0 if south else 1.0
	var face: float = b.get("face", SOUTH_FACE if south else NORTH_FACE)
	var deep: float = b.get("deep", DEPTH)
	var back: float = face - out * deep
	var wall: StandardMaterial3D = _mat(b["wall"])
	var trim: StandardMaterial3D = _mat("concrete", Color("a8a297"))
	var wood: StandardMaterial3D = _mat("painted")
	var front: String = b["front"]

	if front == "shop":
		var r: Dictionary = StreetLayout.REXALL
		_batch.block(Vector3(x0, 0, face), Vector3(r["x0"], h, back), wall)
		_batch.block(Vector3(r["x1"], 0, face), Vector3(x1, h, back), wall)
		_batch.block(Vector3(r["x0"], 0, r["z1"]), Vector3(r["x1"], h, back), wall)
		_batch.block(Vector3(r["x0"], r["h"], face), Vector3(r["x1"], h, r["z1"]), wall)
	elif b.has("room"):
		_hollow(b, face, out, back, wall)
	elif b.has("clinic"):
		var c: Dictionary = StreetLayout.CLINIC
		_batch.block(Vector3(x0, -0.25, back), Vector3(c["x0"], h, face), wall, "concrete", 0.04)
		_batch.block(Vector3(c["x1"], -0.25, back), Vector3(x1, h, face), wall, "concrete", 0.04)
		_batch.block(Vector3(c["x0"], -0.25, back), Vector3(c["x1"], h, c["z1"]), wall)
		_batch.block(Vector3(c["x0"], c["h"], c["z1"]), Vector3(c["x1"], h, face), wall)
	elif b.has("snug"):
		var s: Dictionary = StreetLayout.SNUG
		_batch.block(Vector3(x0, s["h"], face), Vector3(x1, h, back), wall)
		_batch.block(Vector3(x0, -0.25, face), Vector3(x1, s["h"], s["z0"]), wall)
		_batch.block(Vector3(x0, -0.25, s["z1"]), Vector3(x1, s["h"], back), wall)
		_batch.block(Vector3(s["x1"], -0.25, s["z0"]), Vector3(x1, s["h"], s["z1"]), wall)
		_batch.block(Vector3(x0, -0.25, s["z0"]), Vector3(s["x0"], s["h"], s["door0"]), wall)
		_batch.block(Vector3(x0, -0.25, s["door1"]), Vector3(s["x0"], s["h"], s["z1"]), wall)
		_batch.block(Vector3(x0, s["door_h"], s["door0"]), Vector3(s["x0"], s["h"], s["door1"]), wall)
		_batch.block(Vector3(x0, -0.25, s["z0"]), Vector3(s["x1"], 0.15, s["z1"]), _mat("wood", Color("8a7360")), "wood", 0.0)
		_batch.block(Vector3(x0 - 0.3, -0.1, float(s["door0"]) - 0.1), Vector3(x0, 0.08, float(s["door1"]) + 0.1), trim, "concrete", 0.02)
	elif b.get("stock", false):
		_carve(AABB(Vector3(x0, -0.25, back), Vector3(x1 - x0, h + 0.25, face - back)), wall, "concrete")
	else:
		_batch.block(Vector3(x0, -0.25, minf(face, back)), Vector3(x1, h, maxf(face, back)), wall, "concrete", 0.04)

	# Plinth, corner piers, cornice with its row of blocks.
	if front == "room":
		var r: Dictionary = b["room"]
		for span: Vector2 in [Vector2(x0, r["x0"]), Vector2(r["x1"], x1)]:
			_face_box(span.x, span.y, 0.0, 0.55, face, out, 0.09, trim)
	elif front != "shop":
		_face_box(x0, float(b.get("shop_to", x1)) + (0.4 if b.has("shop_to") else 0.0), 0.0, 0.55, face, out, 0.09, trim)
	for x: float in [x0, x1 - 0.5]:
		_face_box(x, x + 0.5, 0.0, h, face, out, 0.13, wall)
	for layer: int in 3:
		_face_box(x0, x1, h - 0.52 + layer * 0.2, h - 0.34 + layer * 0.2, face, out, 0.16 + layer * 0.11, trim)
	var tooth: float = x0 + 0.35
	while tooth < x1 - 0.3:
		_face_box(tooth, tooth + 0.16, h - 0.76, h - 0.5, face, out, 0.22, trim)
		tooth += 0.62

	_storefront(b, face, out, trim, wood)
	_upper_windows(b, face, out, trim)

	if b.has("flag"):
		StoreFlag.hang(self, Vector3(float(b["flag"]), 3.05, face + out * 0.1), 0.0 if out > 0.0 else PI, Color(b.get("paint", "b03a2e")), hash(b["id"]) % 3)
	if b.has("gable"):
		var rise: float = b["gable"]
		var ridge_x: bool = b["ridge_x"]
		var roof: ArrayMesh = MeshKit.gable(x1 - x0 + (0.0 if ridge_x else 0.5), deep + (0.9 if ridge_x else 0.0), rise, ridge_x)
		var on_top: Transform3D = Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, h + 0.06, (face + back) * 0.5))
		_batch.add(roof, _mat("shingle"), on_top)
		# People go up there now.
		_batch.solid_shape(roof.create_convex_shape(), on_top, "wood")
	else:
		# Tar and gravel, a hatch, and two vents nobody has looked at since the furnace went.
		var tar: Material = _mat("asphalt", Color("8d9092"))
		var flat: AABB = AABB(Vector3(x0 + 0.02, h - 0.02, minf(face - out * 0.3, back)), Vector3(x1 - x0 - 0.04, 0.032, deep - 0.3))
		if b.get("stock", false):
			_carve(flat, tar, "asphalt")
		else:
			_batch.block(flat.position, flat.end, tar, "asphalt", 0.0)
		for vent: Vector2 in [Vector2(x0 + 2.2, face - out * deep * 0.62), Vector2(x1 - 2.4, face - out * deep * 0.78)]:
			_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.13, 0), Vector2(0.13, 0.5), Vector2(0.24, 0.52), Vector2(0.24, 0.6), Vector2(0, 0.74)]), 16), _mat("rust"), Transform3D(Basis.IDENTITY, Vector3(vent.x, h, vent.y)))
			_batch.solid(Vector3(vent.x - 0.16, h, vent.y - 0.16), Vector3(vent.x + 0.16, h + 0.7, vent.y + 0.16), "metal")
		_batch.block(Vector3(x0, h, face - out * 0.3), Vector3(x1, h + 0.55, face), wall)
		_batch.box(Vector3(x0 - 0.04, h + 0.55, face - out * 0.38), Vector3(x1 + 0.04, h + 0.66, face + out * 0.08), trim)
	# A downpipe with its straps.
	var px: float = x1 - 0.75
	var pz: float = face + out * 0.2
	_batch.bar(Vector3(px, 0.2, pz), Vector3(px, h - 0.6, pz), 0.05, _mat("metal"))
	for y: float in [0.9, 2.8, 4.7]:
		_batch.box(Vector3(px - 0.08, y, pz - 0.07), Vector3(px + 0.08, y + 0.06, pz + 0.07), _mat("rust"))
	_batch.commit(b["id"])


## A block with the STOCKROOM's holes cut out of it. Each hole takes whatever it touches apart into the pieces on its six sides.
func _carve(whole: AABB, look: Material, surface: String) -> void:
	var pieces: Array[AABB] = [whole]
	for hole: Array in (StreetLayout.STOCKROOM["holes"] as Dictionary).values():
		var gap: AABB = AABB(Vector3(hole[0], hole[2], hole[4]), Vector3(float(hole[1]) - float(hole[0]), float(hole[3]) - float(hole[2]), float(hole[5]) - float(hole[4])))
		var left: Array[AABB] = []
		for piece: AABB in pieces:
			if not piece.intersects(gap):
				left.append(piece)
				continue
			var low: Vector3 = piece.position
			var high: Vector3 = piece.end
			for axis: int in [1, 0, 2]:
				if gap.position[axis] > low[axis]:
					var top: Vector3 = high
					top[axis] = gap.position[axis]
					left.append(AABB(low, top - low))
					low[axis] = gap.position[axis]
				if gap.end[axis] < high[axis]:
					var from: Vector3 = low
					from[axis] = gap.end[axis]
					left.append(AABB(from, high - from))
					high[axis] = gap.end[axis]
		pieces = left
	for piece: AABB in pieces:
		_batch.block(piece.position, piece.end, look, surface, 0.0)


## A room behind the front, with a floor in it: { x0, x1, deep, h, door0, door1, floor, trim, boarded }. The walls are what's left of the building. What's in the room is a ShopRoom.
func _hollow(b: Dictionary, face: float, out: float, back: float, wall: Material) -> void:
	var r: Dictionary = b["room"]
	var x0: float = b["x0"]
	var x1: float = b["x1"]
	var h: float = b["h"]
	var end: float = face - out * float(r["deep"])
	_batch.block(Vector3(x0, -0.25, face), Vector3(r["x0"], h, back), wall, "concrete", 0.04)
	_batch.block(Vector3(r["x1"], -0.25, face), Vector3(x1, h, back), wall, "concrete", 0.04)
	_batch.block(Vector3(r["x0"], -0.25, end), Vector3(r["x1"], h, back), wall)
	_batch.block(Vector3(r["x0"], r["h"], face), Vector3(r["x1"], h, end), wall)
	_batch.block(Vector3(r["x0"], -0.25, face), Vector3(r["x1"], StreetLayout.CURB, end), _mat(r["floor"], Color(r.get("tint", "ffffff"))), r["floor"], 0.0)
	# The front: a sill, a lintel, posts, and a door that somebody has propped open. From across the street the glass is only lit.
	var trim: Material = _mat("painted", Color(r["trim"]))
	var near: float = face - out * 0.1
	for bay: Vector2 in [Vector2(r["x0"], r["door0"]), Vector2(r["door1"], r["x1"])]:
		_batch.block(Vector3(bay.x, 0.1, near), Vector3(bay.y, 0.8, face), trim, "wood")
		_batch.solid(Vector3(bay.x, 0.8, near), Vector3(bay.y, 2.5, near + out * 0.05))
		var posts: int = maxi(1, roundi((bay.y - bay.x) / 1.9))
		for i: int in posts + 1:
			var x: float = lerpf(bay.x + 0.04, bay.y - 0.04, float(i) / posts)
			_batch.box(Vector3(x - 0.04, 0.8, near), Vector3(x + 0.04, 2.5, face), trim, 0.008)
		if r.get("boarded", false):
			_batch.box(Vector3(bay.x, 0.8, near + out * 0.02), Vector3(bay.y, 2.5, near + out * 0.05), PBRMaterialLibrary.worn(Color("5b6064"), 0.3), 0.0)
			continue
		var wide: Vector3 = Vector3(bay.y - bay.x, 1.7, 0.012)
		var middle: Vector3 = Vector3((bay.x + bay.y) * 0.5, 1.65, near + out * 0.03)
		var clear: MeshInstance3D = MeshKit.instance(MeshKit.box(wide, 0.0), _shop_glass(Color(r["lit"])), middle)
		clear.visibility_range_end = ShopRoom.OPENS
		var lit: MeshInstance3D = MeshKit.instance(MeshKit.box(wide, 0.0), PBRMaterialLibrary.window(Color(r["lit"]), 1.0, false), middle)
		lit.visibility_range_begin = ShopRoom.OPENS
		for pane: MeshInstance3D in [clear, lit]:
			pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_batch.add_child(pane)
	_batch.block(Vector3(r["x0"], 2.5, near), Vector3(r["x1"], r["h"], face), trim, "wood")
	if not r.get("boarded", false):
		var ajar: Transform3D = Transform3D(Basis(Vector3.UP, 1.25 * out), Vector3(float(r["door0"]) + 0.03, 0.16, face + out * 0.02))
		var leaf: float = float(r["door1"]) - float(r["door0"]) - 0.06
		for part: Array in [[Vector3(leaf, 0.75, 0.045), 0.375], [Vector3(leaf, 0.12, 0.045), 2.22]]:
			_batch.add_arrays(MeshKit.box_arrays(part[0], 0.01), trim, ajar * Transform3D(Basis.IDENTITY, Vector3(leaf * 0.5, part[1], 0)))
		for x: float in [0.05, leaf - 0.05]:
			_batch.add_arrays(MeshKit.box_arrays(Vector3(0.1, 1.5, 0.045), 0.01), trim, ajar * Transform3D(Basis.IDENTITY, Vector3(x, 1.45, 0)))
	# Until somebody's near enough to look in, there's a room's worth of dark in the doorway.
	var dark: MeshInstance3D = MeshKit.instance(MeshKit.box(Vector3(float(r["door1"]) - float(r["door0"]), 2.35, 0.02), 0.0), PBRMaterialLibrary.plain(Color(r["lit"]).darkened(0.82), 1.0), Vector3((float(r["door0"]) + float(r["door1"])) * 0.5, 1.32, near - out * 0.1))
	dark.visibility_range_begin = ShopRoom.OPENS
	_batch.add_child(dark)


static var _clear_glass: Dictionary[Color, StandardMaterial3D] = {}


## `warm` is what's on inside: a little of it is always in the glass.
static func _shop_glass(warm: Color = Color.BLACK) -> StandardMaterial3D:
	if not _clear_glass.has(warm):
		var glass: StandardMaterial3D = PBRMaterialLibrary.plain(Color(0.4, 0.42, 0.42, 0.14), 0.05).duplicate() as StandardMaterial3D
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.emission_enabled = warm != Color.BLACK
		glass.emission = warm
		glass.emission_energy_multiplier = 0.55
		_clear_glass[warm] = glass
	return _clear_glass[warm]


## A slab standing `proud` meters off a facade.
func _face_box(x0: float, x1: float, y0: float, y1: float, face: float, out: float, proud: float, material: Material, bevel: float = 0.02) -> void:
	var near: float = face - out * 0.04
	var far: float = face + out * proud
	_batch.box(Vector3(x0, y0, minf(near, far)), Vector3(x1, y1, maxf(near, far)), material, bevel)


func _storefront(b: Dictionary, face: float, out: float, trim: Material, wood: Material) -> void:
	var x0: float = float(b["x0"]) + 0.8
	var x1: float = b.get("shop_to", float(b["x1"]) - 1.1)
	var front: String = b["front"]
	var middle: float = (x0 + x1) * 0.5
	var painted: Material = _mat("painted", Color(b.get("paint", "8a6a50")).darkened(0.25))
	if b.has("sign"):
		_face_box(x0, x1, 3.15, 3.95, face, out, 0.14, painted)
		_face_box(x0 - 0.06, x1 + 0.06, 3.95, 4.05, face, out, 0.24, trim)
		_face_box(x0 - 0.06, x1 + 0.06, 3.06, 3.15, face, out, 0.2, trim)
		var words: Label3D = _lettering(b["sign"], Color(b["paint"]), 0.0048)
		words.position = Vector3(middle, 3.55, face + out * 0.155)
		words.rotation.y = 0.0 if out > 0.0 else PI
		add_child(words)
	if b.has("marquee"):
		_batch.block(Vector3(middle - 3.2, 3.9, face), Vector3(middle + 3.2, 5.1, face + out * 2.2), _mat("metal", Color("8a8078")), "metal")
		_batch.box(Vector3(middle - 3.0, 4.05, face + out * 2.19), Vector3(middle + 3.0, 4.95, face + out * 2.24), _mat("plaster", Color("c9c0a8")))
		var letters: Label3D = _lettering(b["marquee"], Color("1b1a19"), 0.0045)
		letters.position = Vector3(middle, 4.5, face + out * 2.255)
		letters.rotation.y = 0.0 if out > 0.0 else PI
		add_child(letters)
	if front in ["shop", "room"]:
		return

	var door0: float = middle - 0.55
	var door1: float = middle + 0.55
	for bay: Vector2 in [Vector2(x0, door0 - 0.25), Vector2(door1 + 0.25, x1)]:
		var panes: int = maxi(1, int((bay.y - bay.x) / 1.9))
		var wide: float = (bay.y - bay.x) / panes
		_face_box(bay.x, bay.y, 0.55, 0.82, face, out, 0.12, wood)
		_face_box(bay.x, bay.y, 2.78, 2.95, face, out, 0.12, wood)
		for i: int in panes + 1:
			var x: float = bay.x + i * wide
			_face_box(x - 0.05, x + 0.05, 0.8, 2.8, face, out, 0.12, wood)
		match front:
			"open":
				_face_box(bay.x, bay.y, 0.82, 2.78, face, out, 0.02, PBRMaterialLibrary.window(Color(b["lit"]), 1.15, b.get("curtains", false)), 0.0)
				if not b.get("curtains", false):
					_bottles(bay, face, out)
			"soaped":
				_face_box(bay.x, bay.y, 0.82, 2.78, face, out, 0.02, PBRMaterialLibrary.worn(Color("5b6064"), 0.3), 0.0)
			"boarded":
				var y: float = 0.86
				var row: int = 0
				while y < 2.7:
					var skew: float = ((hash(str(b["id"]) + str(row) + str(bay.x)) % 100) / 100.0 - 0.5) * 0.035
					_batch.turned_box(Vector3((bay.x + bay.y) * 0.5, y + 0.12, face + out * 0.15), Vector3(bay.y - bay.x + 0.1, 0.23, 0.035), Vector3(0, 0, skew), _mat("wood", Color("a39c92")))
					y += 0.27
					row += 1
	# Somebody has talked through the hall's, and there's a light on behind the hardware store's. The rest are only locked.
	if not b["id"] in ["union", "hardware"]:
		var knob: LockedDoor = LockedDoor.new()
		knob.lit = front == "open"
		knob.line = b.get("knock", "")
		knob.position = Vector3(middle + 0.44 * out, 1.17, face + out * 0.056)
		knob.rotation.y = 0.0 if out > 0.0 else PI
		add_child(knob)
	# The door, set back behind its frame, with a transom over it.
	for x: float in [door0 - 0.14, door1]:
		_face_box(x, x + 0.14, 0.15, 2.95, face, out, 0.17, trim)
	_face_box(door0 - 0.14, door1 + 0.14, 2.82, 2.98, face, out, 0.19, trim)
	_face_box(door0, door1, 0.15, 2.3, face, out, 0.05, wood)
	for panel: float in [0.35, 1.3]:
		_face_box(door0 + 0.16, door1 - 0.16, panel, panel + 0.8, face, out, 0.075, wood)
	_face_box(door0, door1, 2.36, 2.8, face, out, 0.03, PBRMaterialLibrary.worn(Color("22272b"), 0.12), 0.0)


## Something to see against a lit window.
func _bottles(bay: Vector2, face: float, out: float) -> void:
	var glass: Array[Material] = [PBRMaterialLibrary.plain(Color("2a1a10"), 0.12), PBRMaterialLibrary.plain(Color("18261c"), 0.12), PBRMaterialLibrary.plain(Color("3a2a1a"), 0.15)]
	var bottle: ArrayMesh = MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.04, 0.17), Vector2(0.015, 0.23), Vector2(0.015, 0.3), Vector2(0, 0.3)]), 10)
	for shelf: float in [0.84, 1.5]:
		_face_box(bay.x, bay.y, shelf - 0.03, shelf, face, out, 0.11, _mat("wood"))
		var x: float = bay.x + 0.18
		var i: int = 0
		while x < bay.y - 0.1:
			if hash(Vector2(x, shelf)) % 5 != 0:
				_batch.add(bottle, glass[i % 3], Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.9 + (i % 4) * 0.08)), Vector3(x, shelf, face + out * 0.065)))
			x += 0.145
			i += 1


func _upper_windows(b: Dictionary, face: float, out: float, trim: Material) -> void:
	var x0: float = float(b["x0"]) + 1.2
	var x1: float = float(b["x1"]) - 1.4
	var h: float = b["h"]
	var y: float = 5.35 if b.has("marquee") else 4.45
	while y + 1.5 < h - 0.6:
		var count: int = maxi(2, int((x1 - x0) / 2.3))
		var step: float = (x1 - x0) / count
		for i: int in count:
			var x: float = x0 + (i + 0.5) * step
			var roll: int = hash(str(b["id"]) + str(i) + str(y)) % 10
			var pane: Material = PBRMaterialLibrary.worn(Color("171b20"), 0.1)
			# Somebody lives up there: a lamp, a curtain, and whoever it is, going to and fro behind it.
			if roll in [0, 5] or (b.get("lived_in", false) and roll in [1, 2, 6]):
				UpstairsWindow.put(_batch, Vector3(x, y + 0.7, face + out * 0.022), 0.0 if out > 0.0 else PI, hash(str(b["id"]) + str(x) + str(y)))
				roll = 9
			_face_box(x - 0.5, x + 0.5, y, y + 1.4, face, out, 0.02, pane, 0.0)
			_face_box(x - 0.6, x - 0.48, y, y + 1.4, face, out, 0.1, trim)
			_face_box(x + 0.48, x + 0.6, y, y + 1.4, face, out, 0.1, trim)
			_face_box(x - 0.72, x + 0.72, y - 0.12, y, face, out, 0.2, trim)
			_face_box(x - 0.7, x + 0.7, y + 1.4, y + 1.6, face, out, 0.15, trim)
			_face_box(x - 0.5, x + 0.5, y + 0.68, y + 0.74, face, out, 0.06, trim)
			_face_box(x - 0.025, x + 0.025, y, y + 1.4, face, out, 0.055, trim)
			if roll in [3, 4]:
				for board: int in 3:
					_batch.turned_box(Vector3(x, y + 0.3 + board * 0.42, face + out * 0.12), Vector3(1.24, 0.2, 0.03), Vector3(0, 0, (board - 1) * 0.05), _mat("wood", Color("a39c92")))
		y += 2.7


func _lettering(words: String, color: Color, pixel: float) -> Label3D:
	var out: Label3D = Label3D.new()
	out.text = words
	out.font_size = 96
	out.pixel_size = pixel
	out.modulate = color.darkened(0.15)
	out.outline_size = 0
	out.shaded = true
	out.double_sided = false
	out.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return out


# ------------------------------------------------------------ Gable's Rexall
func _shop() -> void:
	_begin("Rexall")
	var r: Dictionary = StreetLayout.REXALL
	var x0: float = r["x0"]
	var x1: float = r["x1"]
	var h: float = r["h"]
	var wall_z: float = r["wall"]
	var paint: Material = _mat("plaster", Color("a9b8a6"))
	var wood: Material = _mat("wood")
	var trim: Material = _mat("wood", Color("8fa08c"))
	# The front, with a door standing open.
	_batch.block(Vector3(x0, 0.15, 8.0), Vector3(r["door0"], 0.85, 8.14), trim, "wood")
	_batch.block(Vector3(r["door1"], 0.15, 8.0), Vector3(x1, 0.85, 8.14), trim, "wood")
	_batch.block(Vector3(x0, 2.45, 8.0), Vector3(x1, h, 8.14), trim, "wood")
	for bay: Vector2 in [Vector2(x0, r["door0"]), Vector2(r["door1"], x1)]:
		_batch.solid(Vector3(bay.x, 0.85, 8.04), Vector3(bay.y, 2.45, 8.1))
		for x: float in [bay.x + 0.05, (bay.x + bay.y) * 0.5, bay.y - 0.05]:
			_batch.box(Vector3(x - 0.04, 0.8, 8.0), Vector3(x + 0.04, 2.5, 8.14), trim)
		var glass: StandardMaterial3D = PBRMaterialLibrary.plain(Color(0.5, 0.62, 0.55, 0.16), 0.05)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_batch.box(Vector3(bay.x, 0.85, 8.06), Vector3(bay.y, 2.45, 8.08), glass, 0.0)
	_batch.turned_box(Vector3(float(r["door0"]) + 0.12, 1.3, 8.7), Vector3(0.05, 2.25, 1.1), Vector3(0, 0.18, 0), wood)
	# Inside: papered walls, ceiling, and the partition with the stockroom doorway.
	_batch.box(Vector3(x0, 0.15, 8.14), Vector3(x0 + 0.03, h, 14.8), paint, 0.0)
	_batch.box(Vector3(x1 - 0.03, 0.15, 8.14), Vector3(x1, h, 14.8), paint, 0.0)
	_batch.box(Vector3(x0, 0.15, 14.77), Vector3(x1, h, 14.8), paint, 0.0)
	_batch.box(Vector3(x0, h - 0.04, 8.0), Vector3(x1, h, 14.8), _mat("plaster"), 0.0)
	_batch.block(Vector3(x0, 0.15, wall_z), Vector3(r["stock0"], h, wall_z + 0.15), paint)
	_batch.block(Vector3(r["stock1"], 0.15, wall_z), Vector3(x1, h, wall_z + 0.15), paint)
	_batch.block(Vector3(r["stock0"], 2.35, wall_z), Vector3(r["stock1"], h, wall_z + 0.15), paint)
	# The counter, the shelves, and the machine that keeps the ledger.
	_batch.block(Vector3(8.1, 0.15, 10.5), Vector3(11.4, 1.02, 11.1), wood, "wood", 0.03)
	_batch.block(Vector3(8.0, 1.02, 10.42), Vector3(11.5, 1.1, 11.18), _mat("wood", Color("c8a078")), "wood", 0.03)
	_shelf(Vector3(x0 + 0.1, 0.15, wall_z - 0.32), Vector3(12.2, 2.4, wall_z), true)
	_shelf(Vector3(x0 + 0.03, 0.15, 8.6), Vector3(x0 + 0.35, 2.4, 10.2), false)
	_batch.box(Vector3(9.5, 1.1, 10.6), Vector3(10.0, 1.24, 10.98), PBRMaterialLibrary.worn(Color("39423f"), 0.45), 0.05)
	_batch.box(Vector3(9.52, 1.22, 10.82), Vector3(9.98, 1.31, 10.94), PBRMaterialLibrary.worn(Color("22282a"), 0.4), 0.04)
	_batch.box(Vector3(9.62, 1.3, 10.87), Vector3(9.88, 1.52, 10.875), _mat("plaster", Color("fff8e0")), 0.0)
	for crate: Array in [[8.7, 13.7, 9.9, 1.0, 14.6], [7.75, 13.5, 8.6, 1.65, 14.6]]:
		_batch.block(Vector3(crate[0], 0.15, crate[1]), Vector3(crate[2], crate[3], crate[4]), wood, "wood", 0.03)
	_batch.commit("rexall")
	_lamp_at(Vector3(9.6, 1.75, 10.8), Color("8fe0a4"), 1.1, 5.0, "GableLamp")
	_batch.add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.11, 0.08), Vector2(0.03, 0.13), Vector2(0, 0.13)])), PBRMaterialLibrary.glow(Color("5fc97e"), 1.6), Vector3(8.4, 1.42, 10.8)))
	_batch.add_child(MeshKit.instance(MeshKit.bar(Vector3.ZERO, Vector3(0, 0.33, 0), 0.015), PBRMaterialLibrary.worn(Color("a07c3c"), 0.3, 0.9, 0.1), Vector3(8.4, 1.1, 10.8)))


# --------------------------------------------------------- the doctor's office
## The shell of it. What is in it is DoctorsOffice.
func _clinic() -> void:
	_begin("Clinic")
	var c: Dictionary = StreetLayout.CLINIC
	var x0: float = c["x0"]
	var x1: float = c["x1"]
	var z1: float = c["z1"]
	var h: float = c["h"]
	var door0: float = c["door0"]
	var door1: float = c["door1"]
	# The green every surgery was painted, once, and a wall that has been looked after.
	var paint: Material = PBRMaterialLibrary.worn(Color("6f7a66"), 0.62, 0.0, 1.3)
	var trim: Material = _mat("wood", Color("7d8f86"))
	var stone: Material = _mat("concrete", Color("a8a297"))
	# The front: a dado, frosted glass either side, and a door that somebody has left on the latch.
	for bay: Vector2 in [Vector2(x0, door0), Vector2(door1, x1)]:
		_batch.block(Vector3(bay.x, 0.15, -8.14), Vector3(bay.y, 0.95, -8.0), trim, "wood")
		_batch.solid(Vector3(bay.x, 0.95, -8.1), Vector3(bay.y, 2.45, -8.04))
		for x: float in [bay.x + 0.05, bay.y - 0.05]:
			_batch.box(Vector3(x - 0.05, 0.9, -8.14), Vector3(x + 0.05, 2.5, -7.98), trim)
		_batch.box(Vector3(bay.x, 0.95, -8.08), Vector3(bay.y, 2.45, -8.06), _frosted(), 0.0)
	_batch.block(Vector3(x0, 2.45, -8.14), Vector3(x1, h, -8.0), trim, "wood")
	_face_box(x0 - 0.1, x1 + 0.1, 2.98, 3.12, NORTH_FACE, 1.0, 0.2, stone)
	_face_box(x0 - 0.12, x0, 0.15, 3.0, NORTH_FACE, 1.0, 0.12, stone)
	_face_box(x1, x1 + 0.12, 0.15, 3.0, NORTH_FACE, 1.0, 0.12, stone)
	var swung: Transform3D = Transform3D(Basis(Vector3.UP, 1.32), Vector3(door0 + 0.06, 0.17, -8.12))
	for part: Array in [[Vector3(0, 0, -0.02), Vector3(1.0, 0.85, 0.02)], [Vector3(0, 0.85, -0.02), Vector3(0.12, 2.2, 0.02)], [Vector3(0.88, 0.85, -0.02), Vector3(1.0, 2.2, 0.02)], [Vector3(0, 2.08, -0.02), Vector3(1.0, 2.24, 0.02)]]:
		var low: Vector3 = part[0]
		var high: Vector3 = part[1]
		_batch.add_arrays(MeshKit.box_arrays(high - low, 0.012), trim, swung * Transform3D(Basis.IDENTITY, (low + high) * 0.5))
	_batch.add_arrays(MeshKit.box_arrays(Vector3(0.78, 1.25, 0.008), 0.0), _frosted(), swung * Transform3D(Basis.IDENTITY, Vector3(0.5, 1.46, 0)))
	var leaf: BoxShape3D = BoxShape3D.new()
	leaf.size = Vector3(1.0, 2.24, 0.05)
	_batch.solid_shape(leaf, swung * Transform3D(Basis.IDENTITY, Vector3(0.5, 1.12, 0)), "wood")
	var left: float = (x0 + door0) * 0.5
	var right: float = (door1 + x1) * 0.5
	for words: Array in [["PHYSICIAN", left, 1.98, 0.0023], ["& SURGEON", left, 1.66, 0.0023], ["RING, THEN WAIT", left, 1.18, 0.0009], ["COUGHS", right, 2.05, 0.0015], ["NERVES", right, 1.8, 0.0015], ["SLEEP", right, 1.55, 0.0015], ["NO APPOINTMENT", right, 1.18, 0.0009]]:
		var painted: Label3D = _lettering(words[0], Color("1c150e"), words[3])
		painted.position = Vector3(words[1], words[2], -8.052)
		_batch.add_child(painted)
	# Inside. Papered walls, a ceiling, and a partition with a doorway in it.
	_batch.box(Vector3(x0, 0.15, z1), Vector3(x0 + 0.03, h, -8.14), paint, 0.0)
	_batch.box(Vector3(x1 - 0.03, 0.15, z1), Vector3(x1, h, -8.14), paint, 0.0)
	_batch.box(Vector3(x0, 0.15, z1), Vector3(x1, h, z1 + 0.03), paint, 0.0)
	_batch.box(Vector3(x0, h - 0.04, z1), Vector3(x1, h, -8.0), _mat("stucco", Color("b4ae9e")), 0.0)
	var wall: float = c["wall"]
	_batch.block(Vector3(x0, 0.15, wall - 0.12), Vector3(c["gap0"], h, wall), paint)
	_batch.block(Vector3(c["gap1"], 0.15, wall - 0.12), Vector3(x1, h, wall), paint)
	_batch.block(Vector3(c["gap0"], 2.35, wall - 0.12), Vector3(c["gap1"], h, wall), paint)
	for x: float in [float(c["gap0"]) - 0.05, float(c["gap1"]) - 0.03]:
		_batch.box(Vector3(x, 0.15, wall - 0.15), Vector3(x + 0.08, 2.4, wall + 0.03), trim)
	for side: Vector2 in [Vector2(x0 + 0.03, x0 + 0.05), Vector2(x1 - 0.05, x1 - 0.03)]:
		_batch.box(Vector3(side.x, 0.15, z1), Vector3(side.y, 0.3, -8.14), trim, 0.004)
		_batch.box(Vector3(side.x, 1.05, z1), Vector3(side.y, 1.11, -8.14), trim, 0.004)
	_batch.commit("clinic_shell")
	add_child(DoctorsOffice.new())


static var _frost: StandardMaterial3D


## Glass you can tell somebody's lamp through, and nothing else.
static func _frosted() -> StandardMaterial3D:
	if _frost == null:
		_frost = PBRMaterialLibrary.plain(Color(0.3, 0.31, 0.27, 0.84), 0.6).duplicate() as StandardMaterial3D
		_frost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_frost.emission_enabled = true
		_frost.emission = Color("d9a865")
		_frost.emission_energy_multiplier = 0.17
	return _frost


func _shelf(low: Vector3, high: Vector3, along_x: bool) -> void:
	_batch.solid(low, high, "wood")
	var wood: Material = _mat("wood")
	var bottle: ArrayMesh = MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.035, 0.1), Vector2(0.02, 0.12), Vector2(0.024, 0.15), Vector2(0, 0.15)]), 10)
	var brown: Material = PBRMaterialLibrary.plain(Color("4a2a14"), 0.2)
	var white: Material = PBRMaterialLibrary.plain(Color("b8b4a4"), 0.6)
	var y: float = low.y
	while y < high.y - 0.2:
		_batch.box(Vector3(low.x, y, low.z), Vector3(high.x, y + 0.03, high.z), wood, 0.005)
		var from: float = (low.x if along_x else low.z) + 0.1
		var to: float = (high.x if along_x else high.z) - 0.1
		while from < to:
			var roll: int = hash(Vector2(from, y)) % 6
			if roll > 0:
				var at: Vector3 = Vector3(from, y + 0.03, (low.z + high.z) * 0.5) if along_x else Vector3((low.x + high.x) * 0.5, y + 0.03, from)
				_batch.add(bottle, brown if roll < 4 else white, Transform3D(Basis.IDENTITY, at))
			from += 0.11
		y += 0.42


# ----------------------------------------------------------------- back lot
func _back_lot() -> void:
	_begin("BackLot")
	var brick: Material = _mat("brick_dark")
	var metal: Material = _mat("metal")
	var cap: Material = _mat("concrete", Color("a8a297"))
	for wall: Array in [[-17.3, -36.3, 14.3, -36.0], [-17.3, -36.0, -17.0, -20.0], [14.0, -36.0, 14.3, -20.0]]:
		_batch.block(Vector3(wall[0], -0.25, wall[1]), Vector3(wall[2], 3.4, wall[3]), brick)
		_batch.box(Vector3(float(wall[0]) - 0.08, 3.4, float(wall[1]) - 0.08), Vector3(float(wall[2]) + 0.08, 3.5, float(wall[3]) + 0.08), cap)
	# The bank's alley side was never rendered. It's the brick that the sign is painted on.
	_batch.box(Vector3(-0.012, 0.0, -19.96), Vector3(0.0, 8.0, -8.04), _mat("brick_red", Color("b7a79c")), 0.0)
	# Backs of the buildings, so the alley has something to look at.
	for x: float in [2.0, 5.5]:
		_batch.box(Vector3(x, 1.6, -20.12), Vector3(x + 1.1, 3.1, -20.0), cap)
		_batch.box(Vector3(x + 0.1, 1.7, -20.14), Vector3(x + 1.0, 3.0, -20.1), PBRMaterialLibrary.worn(Color("171b20"), 0.1), 0.0)

	# Fire escape: landing in the alley, catwalk along the back of the picture house.
	for deck: Array in [[-5.0, -20.0, -3.6, -14.0], [-9.0, -21.4, -3.6, -20.0]]:
		_batch.solid(Vector3(deck[0], 3.94, deck[1]), Vector3(deck[2], 4.0, deck[3]), "metal")
		var x: float = deck[0]
		while x < float(deck[2]):
			_batch.box(Vector3(x, 3.955, deck[1]), Vector3(x + 0.03, 4.0, deck[3]), metal, 0.0)
			x += 0.1
		for z: float in [deck[1], float(deck[3]) - 0.06]:
			_batch.box(Vector3(deck[0], 3.88, z), Vector3(deck[2], 4.0, z + 0.06), metal)
	for rail: Array in [[-3.6, -20.0, -3.6, -14.0], [-9.0, -21.4, -3.6, -21.4], [-9.0, -21.4, -9.0, -20.0], [-3.6, -21.4, -3.6, -20.0]]:
		_railing(Vector3(rail[0], 4.0, rail[1]), Vector3(rail[2], 4.0, rail[3]))
	for z: float in [-19.6, -17.0, -14.3]:
		_batch.bar(Vector3(-5.0, 3.0, z), Vector3(-3.7, 3.92, z), 0.03, metal)

	# The breaker cage under it. The gate is a node in the scene.
	_fence(Vector3(-5.0, 0, -26.0), Vector3(-5.0, 0, -20.0), 2.4)
	_fence(Vector3(-13.0, 0, -26.0), Vector3(-5.0, 0, -26.0), 2.4)
	_fence(Vector3(-13.0, 0, -26.0), Vector3(-13.0, 0, -23.7), 2.4)
	_fence(Vector3(-13.0, 0, -22.3), Vector3(-13.0, 0, -20.0), 2.4)
	# And over the top of it, since the catwalk is a short step above.
	_batch.solid(Vector3(-13.0, 2.4, -26.0), Vector3(-5.0, 2.45, -20.0), "metal")
	var lid: QuadMesh = QuadMesh.new()
	lid.size = Vector2(8.0, 6.0)
	var weave: MeshInstance3D = MeshKit.instance(lid, chain_link(), Vector3(-9.0, 2.43, -23.0), Vector3(-PI * 0.5, 0, 0))
	weave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_batch.add_child(weave)
	# The gap over the alley: a sign painter's plank on one side, a pigeon loft's ledge on the other.
	var boards: Material = _mat("wood", Color("a39c92"))
	_batch.block(Vector3(-6.2, 10.0, -13.4), Vector3(-3.1, 10.06, -12.2), boards, "wood", 0.01)
	_batch.block(Vector3(-1.4, 8.44, -14.2), Vector3(0.6, 8.5, -11.4), boards, "wood", 0.01)
	for z: float in [-13.9, -11.7]:
		_batch.bar(Vector3(-1.3, 8.44, z), Vector3(0.0, 7.5, z), 0.03, metal)
	for z: float in [-13.2, -12.4]:
		_batch.bar(Vector3(-3.2, 10.0, z), Vector3(-5.0, 9.0, z), 0.03, metal)
	_batch.box(Vector3(-11.4, 0.9, -20.3), Vector3(-10.6, 2.0, -20.0), metal, 0.04)
	_batch.box(Vector3(-11.05, 1.3, -20.4), Vector3(-10.95, 1.6, -20.28), PBRMaterialLibrary.worn(Color("7c2a20"), 0.5), 0.02)
	_batch.bar(Vector3(-11.0, 2.0, -20.12), Vector3(-11.0, 3.9, -20.12), 0.03, metal)

	# Rails round the stairwell.
	var s: Dictionary = StreetLayout.STAIR
	_railing(Vector3(s["x1"], 0, s["z0"]), Vector3(s["x1"], 0, s["z1"]))
	_railing(Vector3(s["x0"], 0, s["z0"]), Vector3(s["x1"], 0, s["z0"]))
	_railing(Vector3(s["x0"], 0, s["z0"]), Vector3(s["x0"], 0, s["z1"]))
	# The storm hatch behind the bank. Shut: what is under it belongs to Level 1.
	_batch.block(Vector3(3.0, 0.0, -23.0), Vector3(5.2, 0.28, -20.6), _mat("concrete"), "concrete")
	for x: float in [3.12, 4.14]:
		_batch.turned_box(Vector3(x + 0.47, 0.34, -21.8), Vector3(0.93, 0.07, 2.1), Vector3.ZERO, _mat("rust"))
	_batch.solid(Vector3(3.0, 0.28, -23.0), Vector3(5.2, 0.38, -20.6), "metal")
	_batch.commit("lot")


func _railing(from: Vector3, to: Vector3) -> void:
	var metal: Material = _mat("metal")
	for y: float in [0.55, 1.05]:
		_batch.bar(from + Vector3.UP * y, to + Vector3.UP * y, 0.022, metal)
	var posts: int = maxi(1, int(from.distance_to(to) / 1.3))
	for i: int in posts + 1:
		var at: Vector3 = from.lerp(to, float(i) / posts)
		_batch.bar(at, at + Vector3.UP * 1.05, 0.022, metal)
	var grow: Vector3 = Vector3(0.04, 0, 0.04)
	_batch.solid(from.min(to) - grow, from.max(to) + grow + Vector3.UP * 1.1, "metal")


## Chain-link: posts, rails, and a woven sheet between them.
func _fence(from: Vector3, to: Vector3, tall: float) -> void:
	var metal: Material = _mat("metal")
	var length: float = from.distance_to(to)
	var posts: int = maxi(1, int(length / 2.4))
	for i: int in posts + 1:
		var at: Vector3 = from.lerp(to, float(i) / posts)
		_batch.bar(at, at + Vector3.UP * (tall + 0.08), 0.03, metal)
	_batch.bar(from + Vector3.UP * tall, to + Vector3.UP * tall, 0.02, metal)
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(length, tall)
	var turn: float = atan2(-(to.z - from.z), to.x - from.x)
	var weave: MeshInstance3D = MeshKit.instance(sheet, chain_link(), (from + to) * 0.5 + Vector3.UP * tall * 0.5, Vector3(0, turn, 0))
	weave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_batch.add_child(weave)
	var grow: Vector3 = Vector3(0.04, 0, 0.04)
	_batch.solid(from.min(to) - grow, from.max(to) + grow + Vector3.UP * tall, "metal")


static var _chain: StandardMaterial3D


static func chain_link() -> StandardMaterial3D:
	if _chain != null:
		return _chain
	var size: int = 64
	var image: Image = Image.create(size, size, true, Image.FORMAT_RGBA8)
	for y: int in size:
		for x: int in size:
			var a: int = (x + y) % 32
			var b: int = (x - y + size) % 32
			var wire: bool = mini(a, 32 - a) < 2 or mini(b, 32 - b) < 2
			image.set_pixel(x, y, Color(0.42, 0.44, 0.46, 1.0) if wire else Color(0.42, 0.44, 0.46, 0.0))
	image.generate_mipmaps()
	_chain = StandardMaterial3D.new()
	_chain.albedo_texture = ImageTexture.create_from_image(image)
	_chain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_chain.alpha_scissor_threshold = 0.3
	_chain.cull_mode = BaseMaterial3D.CULL_DISABLED
	_chain.metallic = 0.6
	_chain.roughness = 0.5
	_chain.uv1_triplanar = true
	_chain.uv1_world_triplanar = true
	_chain.uv1_scale = Vector3.ONE * 5.0
	_chain.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _chain


# -------------------------------------------------------- behind the bank
## The inside of it: boards on both floors, shelves of boxes with street names on, a ladder, and one bulb a floor that nobody has turned off. The glass and the door are nodes in the scene.
func _stockroom() -> void:
	_begin("Stockroom")
	var s: Dictionary = StreetLayout.STOCKROOM
	var x0: float = s["x0"]
	var x1: float = s["x1"]
	var z0: float = s["z0"]
	var z1: float = s["z1"]
	var loft: float = s["loft"]
	var boards: Material = _mat("wood", Color("8a7a64"))
	var plaster: Material = _mat("plaster", Color("a8a08c"))
	var timber: Material = _mat("painted")
	_batch.block(Vector3(x0, 0.13, z0), Vector3(x1, 0.162, z1), boards, "wood", 0.0)
	for floor_piece: Array in [[x0, z0, x1, -16.4], [x0, -16.4, 12.3, z1]]:
		_batch.block(Vector3(floor_piece[0], loft - 0.02, floor_piece[1]), Vector3(floor_piece[2], loft + 0.02, floor_piece[3]), boards, "wood", 0.0)
	for level: Vector2 in [Vector2(0.16, s["top"]), Vector2(loft + 0.02, s["ceiling"])]:
		for wall: Array in [[x0, z0, x0 + 0.015, z1], [x1 - 0.015, z0, x1, z1], [x0, z1 - 0.015, x1, z1]]:
			_batch.box(Vector3(wall[0], level.x, wall[1]), Vector3(wall[2], level.y, wall[3]), plaster, 0.0)
	for z: float in [-18.8, -17.4, -16.6]:
		_batch.box(Vector3(x0, float(s["top"]) - 0.18, z), Vector3(x1, s["top"], z + 0.12), timber, 0.01)
	# A step at the back door, and a lintel over each hole in the wall.
	_batch.block(Vector3(11.6, -0.1, -20.35), Vector3(12.8, 0.13, -20.0), _mat("concrete"), "concrete", 0.02)
	for lintel: Vector3 in [Vector3(8.85, 10.35, 2.65), Vector3(11.55, 12.85, 2.54)]:
		_batch.box(Vector3(lintel.x, lintel.z, -20.07), Vector3(lintel.y, lintel.z + 0.2, -19.98), _mat("concrete", Color("a8a297")), 0.015)
	for y: float in [0.16, loft + 0.02]:
		_files(Vector3(x0 + 0.03, y, -18.6 if y < 1.0 else -19.6), Vector3(x0 + 0.46, y + 2.05, -15.1), y < 1.0)
	_files(Vector3(9.2, 0.16, z1 - 0.46), Vector3(11.8, 2.2, z1 - 0.03), true)
	# Round the hatch, so nobody walks into it reading.
	_railing(Vector3(12.26, loft + 0.02, -16.4), Vector3(12.26, loft + 0.02, -15.05))
	_batch.commit("stockroom", 60.0)
	for bulb: Vector3 in [Vector3(10.9, 3.2, -17.3), Vector3(11.6, 7.2, -17.6)]:
		_batch.add_child(MeshKit.instance(MeshKit.bar(bulb, bulb + Vector3.UP * (1.4 if bulb.y < 4.0 else 1.0), 0.006, 6), timber))
		_batch.add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.09), Vector2(0.03, -0.07), Vector2(0.034, -0.03), Vector2(0.016, 0.02), Vector2(0, 0.02)]), 14), PBRMaterialLibrary.glow(Color("ffc37a"), 2.2), bulb))
		_lamp_at(bulb - Vector3.UP * 0.15, Color("ffbe78"), 1.1, 4.6, "StockLamp")
		(_batch.get_child(-1) as OmniLight3D).distance_fade_enabled = true
		(_batch.get_child(-1) as OmniLight3D).distance_fade_begin = 24.0
	var ladder: Climbable = Climbable.new()
	ladder.name = "StockLadder"
	ladder.look = Climbable.Look.LADDER
	ladder.needs_gloves = false
	ladder.height = loft - 0.13
	ladder.ledge = Vector3(0, loft - 0.1, 1.95)
	ladder.position = Vector3(12.85, 0.15, z1 - 0.03)
	ladder.rotation.y = PI
	add_child(ladder)


## Steel shelving with archive boxes on it, each with a label.
func _files(low: Vector3, high: Vector3, labels: bool) -> void:
	var steel: Material = _mat("metal", Color("7c8278"))
	var card: Material = PBRMaterialLibrary.worn(Color("8a7450"), 0.95)
	var label: Material = PBRMaterialLibrary.plain(Color("d8d0b8"), 0.9)
	var along_z: bool = high.z - low.z > high.x - low.x
	_batch.solid(low, high, "metal")
	for shelf: int in 4:
		var y: float = low.y + 0.08 + shelf * 0.62
		_batch.box(Vector3(low.x, y, low.z), Vector3(high.x, y + 0.025, high.z), steel, 0.0)
		var from: float = (low.z if along_z else low.x) + 0.08
		var to: float = high.z if along_z else high.x
		while from < to - 0.42 and shelf < 3:
			var roll: int = absi(hash(Vector2(from, y))) % 7
			if roll > 1:
				var a: Vector3 = Vector3(low.x + 0.05, y + 0.03, from) if along_z else Vector3(from, y + 0.03, low.z + 0.05)
				var b: Vector3 = Vector3(high.x - 0.04, y + 0.36, from + 0.34) if along_z else Vector3(from + 0.34, y + 0.36, high.z - 0.04)
				_batch.box(a, b, card, 0.006)
				if along_z:
					_batch.box(Vector3(b.x, y + 0.14, from + 0.09), Vector3(b.x + 0.004, y + 0.26, from + 0.25), label, 0.0)
				else:
					_batch.box(Vector3(from + 0.09, y + 0.14, a.z - 0.004), Vector3(from + 0.25, y + 0.26, a.z), label, 0.0)
			from += 0.4
	for x: float in [low.x, high.x - 0.03]:
		for z: float in [low.z, high.z - 0.03]:
			_batch.box(Vector3(x, low.y, z), Vector3(x + 0.03, high.y, z + 0.03), steel, 0.0)
	if labels and along_z:
		RoomKit.words(_batch, "MULBERRY ROW", Vector3(high.x + 0.005, low.y + 1.99, (low.z + high.z) * 0.5), PI * 0.5, 0.09, Color("d8d0b8"))


## Two girders over the side road with nothing much left on them. They're too thin to stand on, and he knows it.
func _footbridge() -> void:
	_begin("Footbridge")
	var f: Dictionary = StreetLayout.FOOTBRIDGE
	var iron: Material = _mat("rust")
	for side: float in [-0.5, 0.5]:
		var a: Vector3 = Vector3(f["x0"], f["y0"], float(f["z"]) + side)
		var b: Vector3 = Vector3(f["x1"], f["y1"], float(f["z"]) + side)
		var turn: float = atan2(b.y - a.y, b.x - a.x)
		for part: Array in [[0.0, 0.035, 0.14], [-0.17, 0.035, 0.14], [-0.085, 0.16, 0.03]]:
			_batch.turned_box((a + b) * 0.5 + Vector3.UP * (float(part[0]) - 0.02), Vector3(a.distance_to(b) + 0.3, part[1], part[2]), Vector3(0, 0, turn), iron, 0.004)
		# What's left of a handrail.
		for i: int in 4:
			var foot: Vector3 = a.lerp(b, 0.12 + i * 0.25)
			_batch.bar(foot, foot + Vector3(0.05 * (i - 1.5), 1.0 - (i % 2) * 0.3, side * 0.16), 0.016, iron)
	for i: int in 5:
		var at: Vector3 = Vector3(lerpf(f["x0"], f["x1"], (i + 0.5) / 5.0), lerpf(f["y0"], f["y1"], (i + 0.5) / 5.0) - 0.12, f["z"])
		_batch.bar(at + Vector3(0, 0, -0.5), at + Vector3(0, 0, 0.5), 0.02, iron)
	_batch.commit("footbridge")


# ------------------------------------------------------------------- cellar
func _cellar() -> void:
	_begin("Cellar")
	var s: Dictionary = StreetLayout.STAIR
	var c: Dictionary = StreetLayout.CELLAR
	var stone: Material = _mat("concrete", Color("9a948a"))
	var brick: Material = _mat("brick_dark")
	var steps: int = s["steps"]
	var deep: float = s["deep"]
	var run: float = (float(s["z1"]) - float(s["z0"])) / steps
	for i: int in steps:
		var top: float = -deep * (i + 1) / steps
		var z: float = float(s["z1"]) - i * run
		_batch.block(Vector3(s["x0"], -deep - 0.3, z - run), Vector3(s["x1"], top, z), stone, "concrete", 0.015)
	# Stairwell sides, then the room. A gap in the south wall is the way in.
	_batch.block(Vector3(float(s["x0"]) - 0.25, -deep, s["z0"]), Vector3(s["x0"], -0.02, s["z1"]), brick)
	_batch.block(Vector3(s["x1"], -deep, s["z0"]), Vector3(float(s["x1"]) + 0.25, -0.31, s["z1"]), brick)
	_batch.block(Vector3(float(s["x0"]) - 0.2, -deep, s["z1"]), Vector3(float(s["x1"]) + 0.2, -0.31, float(s["z1"]) + 0.25), brick)
	var y0: float = c["y0"]
	var y1: float = c["y1"]
	_batch.block(Vector3(c["x0"], y0 - 0.3, c["z0"]), Vector3(c["x1"], y0, c["z1"]), _mat("concrete"), "concrete", 0.0)
	_batch.block(Vector3(float(c["x0"]) - 0.3, y0 - 0.1, float(c["z0"]) - 0.3), Vector3(c["x0"], y1 + 0.1, float(c["z1"]) + 0.1), brick)
	_batch.block(Vector3(c["x1"], y0 - 0.1, float(c["z0"]) - 0.3), Vector3(float(c["x1"]) + 0.3, y1 + 0.1, c["z1"]), brick)
	_batch.block(Vector3(float(c["x0"]) - 0.2, y0 - 0.1, float(c["z0"]) - 0.3), Vector3(float(c["x1"]) + 0.2, y1 + 0.1, c["z0"]), brick)
	_batch.block(Vector3(s["x1"], y0 - 0.1, float(c["z1"]) - 0.3), Vector3(float(c["x1"]) + 0.2, y1 + 0.1, c["z1"]), brick)
	_batch.box(Vector3(s["x0"], y0 + 2.3, float(c["z1"]) - 0.34), Vector3(s["x1"], y0 + 2.7, c["z1"]), stone)
	# Beams, a rack of bar stock, crates.
	var x: float = float(c["x0"]) + 1.4
	while x < float(c["x1"]):
		_batch.box(Vector3(x, y1 - 0.22, c["z0"]), Vector3(x + 0.18, y1, c["z1"]), _mat("painted"), 0.015)
		x += 1.9
	for i: int in 7:
		_batch.bar(Vector3(-8.35 - i * 0.07, y0 + 0.02, -28.0), Vector3(-8.15 - i * 0.05, y0 + 2.2, -28.0 - i * 0.12), 0.02, _mat("rust") if i % 2 == 0 else _mat("metal"))
	_batch.block(Vector3(-16.2, y0, -35.2), Vector3(-15.2, y0 + 0.9, -34.2), _mat("wood"), "wood", 0.03)
	_batch.block(Vector3(-16.1, y0 + 0.9, -35.1), Vector3(-15.4, y0 + 1.5, -34.4), _mat("wood"), "wood", 0.03)
	_batch.bar(Vector3(c["x0"], y0 + 2.2, -30.0), Vector3(c["x1"], y0 + 2.2, -30.0), 0.06, _mat("copper"))
	_batch.commit("cellar")


# --------------------------------------------------------- ends of the block
func _edges() -> void:
	_begin("Edges")
	var stone: Material = _mat("concrete", Color("8a857c"))
	# West: a railroad underpass, bricked up.
	_batch.block(Vector3(-42, 0, -8), Vector3(-40, 7, 8), stone)
	_batch.box(Vector3(-40.05, 0, -3.5), Vector3(-39.95, 4.4, 3.5), _mat("brick_red"))
	for i: int in 13:
		var turn: float = PI * i / 12.0
		_batch.turned_box(Vector3(-39.95, 4.3 + sin(turn) * 1.4, cos(turn) * 3.6), Vector3(0.3, 0.5, 0.85), Vector3(-turn + PI * 0.5, 0, 0), stone, 0.04)
	_batch.box(Vector3(-42.2, 7, -9), Vector3(-39.7, 7.4, 9), _mat("rust"))
	# East: coal hoppers on a dead siding.
	for z: float in [-7.8, -2.4, 3.0]:
		_batch.block(Vector3(40.2, 1.1, z), Vector3(43, 4.2, z + 5.0), _mat("rust"), "metal", 0.06)
		for rib: int in 5:
			_batch.box(Vector3(40.1, 1.1, z + 0.35 + rib), Vector3(40.24, 4.25, z + 0.47 + rib), _mat("rust", Color("8a7a70")))
		_batch.add(MeshKit.mound(1.3, 2.3, 0.7, int(z) + 40), _mat("asphalt", Color("4a4a4c")), Transform3D(Basis.IDENTITY, Vector3(41.6, 4.1, z + 2.5)))
	_batch.solid(Vector3(40, 0, -8), Vector3(40.3, 4.2, 8), "metal")
	_batch.box(Vector3(40.6, 0, -8), Vector3(42.6, 1.1, 8), _mat("metal", Color("6a6460")))
	# The side road: fence, then trees that go up the ridge.
	# The lockup's front stands where most of the west fence was.
	_fence(Vector3(19.5, 0, 20), Vector3(19.5, 0, 21), 2.4)
	_fence(Vector3(19.5, 0, 35), Vector3(19.5, 0, 36), 2.4)
	_fence(Vector3(27, 0, 20), Vector3(27, 0, 36), 2.4)
	_batch.box(Vector3(-60, -0.4, 20), Vector3(3.0, -0.02, 70), _mat("dirt"), 0.0)
	_batch.box(Vector3(3.0, -0.4, 20), Vector3(19.4, -0.02, 21), _mat("dirt"), 0.0)
	_batch.box(Vector3(3.0, -0.4, 35), Vector3(19.4, -0.02, 70), _mat("dirt"), 0.0)
	_batch.box(Vector3(27.1, -0.4, 20), Vector3(80, -0.02, 70), _mat("dirt"), 0.0)
	_batch.box(Vector3(19.4, -0.4, 36), Vector3(27.1, -0.02, 70), _mat("dirt"), 0.0)
	_batch.commit("edges")
	for i: int in 26:
		var x: float = 6.0 + (hash(i * 7) % 340) / 10.0
		var z: float = 76.5 + (hash(i * 13) % 160) / 10.0
		var size: float = 0.8 + (hash(i * 29) % 60) / 100.0
		PropLoader.spawn("pine", _batch, StandIns.pine, Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * size), Vector3(x, -0.1, z)))


# --------------------------------------------------------- street furniture
func _street_furniture() -> void:
	_begin("Furniture")
	var metal: Material = _mat("metal")
	for i: int in StreetLayout.POLES.size():
		var x: float = StreetLayout.POLES[i]
		_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.15, 0), Vector2(0.11, 8.4), Vector2(0, 8.4)]), 12), _mat("painted"), Transform3D(Basis.IDENTITY, Vector3(x, 0, 5.7)))
		_batch.solid(Vector3(x - 0.13, 0, 5.57), Vector3(x + 0.13, 8.3, 5.83), "wood")
		_batch.box(Vector3(x - 0.06, 8.3, 4.7), Vector3(x + 0.06, 8.45, 6.7), _mat("painted"))
		if i > 0:
			for z: float in [4.85, 6.55]:
				_wire(Vector3(StreetLayout.POLES[i - 1], 8.5, z), Vector3(x, 8.5, z), 0.9)
	_wire(Vector3(-16.5, 8.4, 5.7), Vector3(-9.0, 6.0, -8.0), 0.5)
	_wire(Vector3(32.0, 8.4, 5.7), Vector3(33.0, 7.2, 8.0), 0.2)
	# The pub's window ledge, where the glass sweats.
	_batch.block(Vector3(28, 0.65, 7.68), Vector3(32.1, 0.74, 8.0), _mat("wood"), "wood")
	# The hut on the union hall roof, and the board inside it.
	var y: float = 8.2
	var brick: Material = _mat("brick_red")
	for wall: Array in [[33.4, 11.6, 37.6, 11.8], [33.4, 15.6, 37.6, 15.8], [37.4, 11.6, 37.6, 15.8], [33.4, 11.6, 33.6, 13.0], [33.4, 14.3, 33.6, 15.8]]:
		_batch.block(Vector3(wall[0], y, wall[1]), Vector3(wall[2], y + 2.5, wall[3]), brick)
	_batch.block(Vector3(33.2, y + 2.5, 11.4), Vector3(37.8, y + 2.65, 16.0), _mat("rust"), "metal")
	_batch.box(Vector3(37.3, y + 0.8, 12.3), Vector3(37.4, y + 2.0, 15.1), _mat("wood"))
	for hook: int in 24:
		var spot: Vector3 = Vector3(37.28, y + 1.75 - (hook / 8) * 0.38, 12.55 + (hook % 8) * 0.33)
		_batch.bar(spot, spot + Vector3(-0.05, 0.015, 0), 0.008, metal)
	# Local 214's one new tag.
	_batch.box(Vector3(37.225, y + 1.24, 13.5), Vector3(37.235, y + 1.34, 13.58), PBRMaterialLibrary.plain(Color("c99a3e"), 0.22, 0.95), 0.002)
	_batch.commit("furniture")

	_bus()
	PropLoader.spawn("bench", _batch, StandIns.bench, Transform3D(Basis.IDENTITY, Vector3(13.55, StreetLayout.CURB, -7.5)))
	_batch.solid(Vector3(12.5, 0.15, -7.72), Vector3(14.6, 0.6, -7.28), "wood")
	for car: Array in [["sedan", 9.0, Color("3d4a57")], ["sedan_b", -17.0, Color("5b3a33")]]:
		_salted(_car(car[0], Vector3(car[1], 0, 3.8), StandIns.sedan.bind(car[2])))
	# The sweeper has leaned it on the wall to think.
	PropLoader.spawn("broom", _batch, StandIns.nothing, Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, -0.12), Vector3(-9.75, StreetLayout.CURB, -7.0)))
	# Out for the plows that never came, in front of the hardware store.
	PropLoader.spawn("snowblower", _batch, StandIns.nothing, Transform3D(Basis(Vector3.UP, 0.5), Vector3(-25.4, StreetLayout.CURB, -7.1)))
	_batch.solid(Vector3(-25.8, 0.15, -7.45), Vector3(-25.0, 0.8, -6.75), "metal")
	_car("covered_car", Vector3(27.5, 0, -3.7), StandIns.covered_car)
	_car("sedan_howard", Vector3(-31.8, 0, 3.6), StandIns.sedan.bind(Color("1d2126")))
	PropLoader.spawn("trash_drum", _batch, StandIns.trash_drum, Transform3D(Basis.IDENTITY, Vector3(11.35, StreetLayout.CURB, -7.05)))
	_batch.solid(Vector3(11.06, 0.15, -7.34), Vector3(11.64, 1.0, -6.76), "metal")
	# Hollow, so a hand can go in.
	PropLoader.spawn("dumpster", _batch, StandIns.dumpster, Transform3D(Basis.IDENTITY, Vector3(-1.05, 0, -13.7)))
	if not AssetManifest.find_model(AssetManifest.PROPS, "dumpster").is_empty():
		for bag: Vector3 in [Vector3(-1.35, 0.1, -14.4), Vector3(-0.75, 0.05, -14.0), Vector3(-1.4, 0.0, -13.5), Vector3(-1.45, 0.0, -12.85)]:
			PropLoader.spawn("trash_bag", _batch, StandIns.trash_bag, Transform3D(Basis(Vector3.UP, bag.z * 2.0).scaled(Vector3.ONE * 0.8), bag))
	for side: Array in [[-2.0, -15.0, -1.92, -12.4], [-0.18, -15.0, -0.1, -12.4], [-2.0, -15.0, -0.1, -14.92], [-2.0, -12.48, -0.1, -12.4]]:
		_batch.solid(Vector3(side[0], 0, side[1]), Vector3(side[2], 1.25, side[3]), "metal")
	_batch.solid(Vector3(-2.0, 0, -15.0), Vector3(-0.1, 0.42, -12.4), "metal")
	for at: Vector3 in [Vector3(20.6, 0, 31.2), Vector3(20.6, 0.2, 31.2), Vector3(20.64, 0.4, 31.22), Vector3(21.4, 0, 31.8), Vector3(21.4, 0.2, 31.8)]:
		PropLoader.spawn("tire", _batch, StandIns.tire, Transform3D(Basis.IDENTITY, at))
	_batch.solid(Vector3(20.3, 0, 30.9), Vector3(20.95, 0.6, 31.5), "dirt")
	_batch.solid(Vector3(21.1, 0, 31.5), Vector3(21.7, 0.4, 32.1), "dirt")
	for at: Vector3 in [Vector3(12.6, 0, -34.6), Vector3(13.2, 0, -33.3), Vector3(-3.0, 0, -35.2)]:
		var turned: Basis = Basis(Vector3.UP, at.x)
		for lift: float in [0.0, 0.5]:
			PropLoader.spawn("crate", _batch, StandIns.crate, Transform3D(turned, at + Vector3.UP * lift))
		var stack: BoxShape3D = BoxShape3D.new()
		stack.size = Vector3(0.6, 1.0, 1.25)
		_batch.solid_shape(stack, Transform3D(turned, at + Vector3.UP * 0.5), "wood")
	for bag: Vector3 in [Vector3(-0.5, 0, -11.75), Vector3(-0.95, 0, -11.95), Vector3(12.0, StreetLayout.CURB, -7.5), Vector3(3.2, StreetLayout.CURB, 7.6)]:
		PropLoader.spawn("trash_bag", _batch, StandIns.trash_bag, Transform3D(Basis(Vector3.UP, bag.x * 3.0), bag))


## Bus 17, at the curb. Whatever model is in the slot, the wall round it is the size of the model.
func _bus() -> void:
	var bus: Node3D = PropLoader.spawn("transit_bus", _batch, StandIns.bus, Transform3D(Basis.IDENTITY, Vector3(16, 0, -3.5)))
	var box: AABB = PropLoader.bounds_of(bus)
	var narrow: float = minf(box.size.z, 2.5) * 0.5
	_batch.solid(Vector3(box.position.x, 0, box.get_center().z - narrow), Vector3(box.end.x, box.end.y - 0.05, box.get_center().z + narrow), "metal")
	_salted(bus)
	if AssetManifest.find_model(AssetManifest.PROPS, "transit_bus").is_empty():
		return
	# Whatever city it was bought from, the board says seventeen. Front and back.
	for end: float in [-1.0, 1.0]:
		var x: float = box.position.x if end < 0.0 else box.end.x
		_batch.add_child(MeshKit.instance(MeshKit.box(Vector3(0.03, 0.44, 2.12), 0.01), PBRMaterialLibrary.worn(Color("0b0c0e"), 0.3), Vector3(x + end * 0.02, 2.47, box.get_center().z)))
		var board: Label3D = _lettering("17  COAL CREEK", Color("ffb64a"), 0.0026)
		board.shaded = false
		board.position = Vector3(x + end * 0.04, 2.47, box.get_center().z)
		board.rotation.y = end * PI * 0.5
		_batch.add_child(board)


func _car(slot: String, at: Vector3, stand_in: Callable) -> Node3D:
	var car: Node3D = PropLoader.spawn(slot, _batch, stand_in, Transform3D(Basis.IDENTITY, at))
	_batch.solid(at + Vector3(-2.2, 0.15, -0.88), at + Vector3(2.2, 0.95, 0.88), "metal")
	_batch.solid(at + Vector3(-1.3, 0.95, -0.75), at + Vector3(0.9, 1.42, 0.75), "metal")
	return car


## A winter's worth of road on the doors.
func _salted(car: Node3D) -> void:
	for node: Node in car.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).get_aabb().size.length() > 2.0:
			(node as MeshInstance3D).material_overlay = PBRMaterialLibrary.road_dirt()


func _wire(from: Vector3, to: Vector3, sag: float) -> void:
	var last: Vector3 = from
	for i: int in range(1, 13):
		var t: float = i / 12.0
		var at: Vector3 = from.lerp(to, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		_batch.add(MeshKit.bar(last, at, 0.012, 5), PBRMaterialLibrary.plain(Color("0c0d0f"), 0.7), Transform3D.IDENTITY)
		last = at


func _lamp_at(at: Vector3, color: Color, energy: float, reach: float, label: String) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.name = label
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = at
	_batch.add_child(light)
