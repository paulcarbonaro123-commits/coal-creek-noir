class_name TownSector
extends StreetBuilder
## One of the three districts past the ends of Breaker Street: "mulberry", "keystone" or "river". It's all there from the start, walls and ground and all, but none of it is drawn, lit or
## lamp included, until Howard is within SEEN of it. By then the fog has let go of it anyway.

const SEEN: float = 46.0
const LOOKS_EVERY: float = 0.25

var sector: String = "mulberry"
var bounds: AABB
var open: bool = false

var _wait: float = 0.0
var _hums: Array[AudioStreamPlayer3D] = []


static func make(called: String) -> TownSector:
	var out: TownSector = TownSector.new()
	out.sector = called
	out.name = called.to_pascal_case()
	out.bounds = TownLayout.SECTORS[called]
	return out


func _ready() -> void:
	match sector:
		"mulberry": _mulberry()
		"keystone": _keystone()
		"river": _river()
	visible = false
	add_to_group(&"sectors")


func distance_from(spot: Vector3) -> float:
	return spot.distance_to(spot.clamp(bounds.position, bounds.end))


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOKS_EVERY
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye: Vector3 = camera.global_position
	# On Coal Street there's a whole row of buildings in the way, unless he's up on one of them.
	open = distance_from(eye) < SEEN and (eye.z > 22.0 or eye.y > 5.0)
	visible = open
	for tube: AudioStreamPlayer3D in _hums:
		if tube.playing != open:
			tube.playing = open


func _paving(patches: Array[Array]) -> void:
	for patch: Array in patches:
		var look: Material = PBRMaterialLibrary.wet(patch[5], patch[6]) if float(patch[6]) >= 0.0 else _mat(patch[5])
		_batch.block(Vector3(patch[0], float(patch[4]) - 0.3, patch[2]), Vector3(patch[1], patch[4], patch[3]), look, patch[5], 0.0)


func _lamp_post(at: Vector3, turn: float, energy: float = 8.0) -> void:
	var lamp: StreetLamp = StreetLamp.new()
	lamp.position = at
	lamp.rotation.y = turn
	lamp.energy = energy
	add_child(lamp)


func _drift(at: Vector3, wide: float, deep: float, n: int) -> void:
	_batch.add(MeshKit.mound(wide, deep, 0.13, n), PBRMaterialLibrary.wet("snow", 0.12), Transform3D(Basis.IDENTITY, at))


# ------------------------------------------------------------- Mulberry Row
func _mulberry() -> void:
	_begin("MulberryGround")
	for field: Array in [[-110.0, -10.0, 65.1, 100.0], [-110.0, -60.0, 10.0, 41.9], [-110.0, -78.1, 41.9, 65.1]]:
		_batch.box(Vector3(field[0], -0.4, field[2]), Vector3(field[1], -0.03, field[3]), _mat("dirt"), 0.0)
	var west: float = bounds.position.x
	_paving([[west, -10.0, 49.5, 57.5, 0.0, "asphalt", 0.7], [west, -10.0, 46.5, 49.5, StreetLayout.CURB, "concrete", 0.24], [west, -10.0, 57.5, 60.5, StreetLayout.CURB, "concrete", 0.24],
		[west, -10.0, 42.0, 46.5, StreetLayout.CURB, "dirt", 0.3], [west, -10.0, 60.5, 65.0, StreetLayout.CURB, "dirt", 0.3]])
	_fence(Vector3(west, 0, 42.0), Vector3(west, 0, 65.0), 2.4)
	for z: float in [47.0, 60.0]:
		for i: int in 7:
			_drift(Vector3(-15.0 - i * 9.0, StreetLayout.CURB - 0.01, z), 2.4 + (i % 3) * 0.6, 0.5, i + 200 + int(z))
	for x: float in [-24.6, -37.6, -50.6, -63.6]:
		_maple(Vector3(x, StreetLayout.CURB, 48.1), int(x * -7.0))
		_maple(Vector3(x + 6.4, StreetLayout.CURB, 59.0), int(x * -11.0))
	_car("sedan", Vector3(-28.0, 0, 50.7), StandIns.sedan.bind(Color("5b3a33")))
	_car("sedan_b", Vector3(-48.0, 0, 56.3), StandIns.sedan.bind(Color("3d4a57")))
	_batch.commit("mulberry_ground")
	# One batch for the lot: the whole row is drawn or none of it is.
	_begin("Houses")
	for house: Dictionary in TownLayout.HOUSES:
		_house(house)
	_batch.commit("houses")
	for x: float in [-20.0, -46.0, -70.0]:
		_lamp_post(Vector3(x, 0, 49.15), 0.0)
	_lamp_post(Vector3(-33.0, 0, 57.85), PI)
	_lamp_post(Vector3(-58.0, 0, 57.85), PI)


## Bare, in March, with the lamps showing through it.
func _maple(at: Vector3, roll: int) -> void:
	var bark: Material = _mat("bark")
	_batch.solid(at + Vector3(-0.16, 0, -0.16), at + Vector3(0.16, 3.0, 0.16), "wood")
	_branch(at - Vector3.UP * 0.1, Vector3(0.04, 1, 0.02).normalized(), 2.5, 0.15, 4, roll, bark)


func _branch(from: Vector3, way: Vector3, long: float, thick: float, forks: int, roll: int, bark: Material) -> void:
	var to: Vector3 = from + way * long
	_batch.add_arrays(MeshKit.bar_arrays(snappedf(long, 0.05), snappedf(thick, 0.004), 7 if forks > 2 else 4), bark, Transform3D(MeshKit._basis_along(way), from))
	if forks == 0:
		return
	var count: int = 3 if forks > 2 else 2
	for i: int in count:
		var turn: float = TAU * i / count + float(absi(hash(roll + forks * 7 + i)) % 100) * 0.02
		var side: Vector3 = way.cross(Vector3.FORWARD if absf(way.z) < 0.8 else Vector3.RIGHT).normalized().rotated(way, turn)
		_branch(to, (way * 0.72 + side * 0.62 + Vector3.UP * 0.22).normalized(), long * (0.62 + float(absi(hash(roll + i)) % 20) * 0.008), thick * 0.6, forks - 1, roll * 3 + i, bark)


static var _painted_boards: Dictionary[Color, StandardMaterial3D] = {}


## Clapboard somebody has painted: the boards' own bumps, and one color over all of it.
func _boards(paint: Color) -> StandardMaterial3D:
	if not _painted_boards.has(paint):
		var out: StandardMaterial3D = _mat("clapboard").duplicate() as StandardMaterial3D
		out.albedo_texture = null
		out.albedo_color = paint.darkened(0.22)
		_painted_boards[paint] = out
	return _painted_boards[paint]


## Two floors, a porch, a flag, and a front door. `hall` is the one with nobody in it, which has a front room that can be walked into.
func _house(h: Dictionary) -> void:
	var called: String = h["id"]
	var south: bool = h.get("south", false)
	var out: float = -1.0 if south else 1.0
	var cx: float = h["x"]
	var face: float = 63.4 if south else 43.6
	var back: float = face - out * 8.0
	const HALF: float = 4.3
	const FLOOR: float = 0.6
	const TALL: float = 6.0
	var wall: Material = _boards(Color(h["paint"]))
	var trim: Material = RoomKit.paint(Color(h.get("trim", "c8c0ac")), 0.7)
	var dark: bool = h.get("dark", false)
	var put: Callable = func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, look: Material, solid: bool) -> void:
		# z is measured out from the front of the house, toward the street.
		var a: Vector3 = Vector3(cx + x0, y0, face + out * z0)
		var b: Vector3 = Vector3(cx + x1, y1, face + out * z1)
		if solid:
			_batch.block(a.min(b), a.max(b), look, "wood", 0.02)
		else:
			_batch.box(a.min(b), a.max(b), look, 0.012)
	if h.get("hall", false):
		put.call(-HALF, -1.9, -0.2, TALL, -8.0, 0.0, wall, true)
		put.call(1.9, HALF, -0.2, TALL, -8.0, 0.0, wall, true)
		put.call(-1.9, 1.9, -0.2, TALL, -8.0, -4.4, wall, true)
		put.call(-1.9, 1.9, 3.0, TALL, -4.4, 0.0, wall, true)
		put.call(-1.9, 1.9, -0.2, FLOOR, -4.4, 0.0, _mat("wood", Color("9a8468")), true)
		put.call(-1.9, -0.52, FLOOR, 3.0, -0.16, 0.0, wall, true)
		put.call(0.52, 1.9, FLOOR, 3.0, -0.16, 0.0, wall, true)
		put.call(-0.52, 0.52, FLOOR + 2.16, 3.0, -0.16, 0.0, wall, true)
		_hall(cx, face, out, FLOOR)
	else:
		put.call(-HALF, HALF, -0.2, TALL, -8.0, 0.0, wall, true)
	# The porch: two steps, a deck, four posts, a rail and a roof of its own.
	put.call(-2.9, 2.9, 0.0, FLOOR, 0.0, 1.7, _mat("wood", Color("8a8074")), true)
	put.call(-0.75, 0.75, 0.0, 0.45, 1.7, 1.98, _mat("wood", Color("8a8074")), true)
	put.call(-0.75, 0.75, 0.0, 0.3, 1.98, 2.26, _mat("wood", Color("8a8074")), true)
	for x: float in [-2.8, -0.95, 0.83, 2.68]:
		put.call(x, x + 0.12, FLOOR, 3.0, 1.52, 1.64, trim, true)
	for side: Vector2 in [Vector2(-2.7, -0.95), Vector2(0.95, 2.7)]:
		put.call(side.x, side.y, FLOOR + 0.78, FLOOR + 0.86, 1.54, 1.62, trim, false)
		var x: float = side.x + 0.12
		while x < side.y:
			put.call(x, x + 0.035, FLOOR, FLOOR + 0.78, 1.56, 1.6, trim, false)
			x += 0.16
		var a: Vector3 = Vector3(cx + side.x, FLOOR, face + out * 1.52)
		var b: Vector3 = Vector3(cx + side.y, FLOOR + 0.9, face + out * 1.64)
		_batch.solid(a.min(b), a.max(b), "wood")
	put.call(-3.1, 3.1, 3.0, 3.16, -0.05, 2.0, _mat("shingle"), true)
	# Door, windows, and the light over the mat.
	if not h.get("hall", false):
		put.call(-0.52, 0.52, FLOOR, FLOOR + 2.15, 0.0, 0.04, RoomKit.paint(Color(h.get("door", "4a2a20")), 0.5), false)
		for y: float in [0.25, 1.2]:
			put.call(-0.34, 0.34, FLOOR + y, FLOOR + y + 0.75, 0.04, 0.055, RoomKit.paint(Color(h.get("door", "4a2a20")), 0.5), false)
		if dark or h.has("knock"):
			var knob: LockedDoor = LockedDoor.new()
			knob.lit = not dark
			knob.line = h.get("knock", "")
			knob.position = Vector3(cx + 0.4 * out, FLOOR + 1.05, face + out * 0.047)
			knob.rotation.y = PI if south else 0.0
			add_child(knob)
	for frame: Array in [[-0.66, -0.52, FLOOR, FLOOR + 2.3], [0.52, 0.66, FLOOR, FLOOR + 2.3], [-0.66, 0.66, FLOOR + 2.16, FLOOR + 2.3]]:
		put.call(frame[0], frame[1], frame[2], frame[3], 0.0, 0.07, trim, false)
	var turn: float = PI if south else 0.0
	var panes: Array[Vector2] = [Vector2(-1.75, FLOOR + 1.35), Vector2(1.75, FLOOR + 1.35), Vector2(-2.9, 4.7), Vector2(0.0, 4.7), Vector2(2.9, 4.7)]
	for i: int in panes.size():
		if h.get("hall", false) and i < 2:
			continue
		var at: Vector3 = Vector3(cx + panes[i].x, panes[i].y, face + out * 0.02)
		if dark or (i > 1 and absi(hash(called + str(i))) % 3 == 0):
			put.call(panes[i].x - 0.5, panes[i].x + 0.5, panes[i].y - 0.7, panes[i].y + 0.7, 0.0, 0.015, PBRMaterialLibrary.worn(Color("171b20"), 0.1), false)
			if h.get("boarded", false):
				for board: int in 3:
					put.call(panes[i].x - 0.62, panes[i].x + 0.62, panes[i].y - 0.5 + board * 0.42, panes[i].y - 0.3 + board * 0.42, 0.05, 0.08, _mat("wood", Color("a39c92")), false)
		else:
			UpstairsWindow.put(_batch, at, turn, hash(called + str(i * 5)))
		for frame: Array in [[-0.6, -0.5, -0.7, 0.7], [0.5, 0.6, -0.7, 0.7], [-0.7, 0.7, -0.82, -0.7], [-0.66, 0.66, 0.7, 0.84]]:
			put.call(panes[i].x + float(frame[0]), panes[i].x + float(frame[1]), panes[i].y + float(frame[2]), panes[i].y + float(frame[3]), 0.0, 0.08, trim, false)
		if h.has("shutters"):
			for side: float in [-0.86, 0.62]:
				put.call(panes[i].x + side, panes[i].x + side + 0.24, panes[i].y - 0.72, panes[i].y + 0.74, 0.0, 0.05, RoomKit.paint(Color(h["shutters"]), 0.6), false)
	_batch.add(MeshKit.gable(HALF * 2.0 + 0.5, 8.7, 2.3, true), _mat("shingle"), Transform3D(Basis.IDENTITY, Vector3(cx, TALL, (face + back) * 0.5)))
	put.call(2.4, 3.1, TALL + 0.6, TALL + 3.0, -5.2, -4.4, _mat("brick_dark"), false)
	RoomKit.words(_batch, str(h["number"]), Vector3(cx + 0.95, FLOOR + 1.75, face + out * 0.05), turn, 0.16, Color("2a2622") if not dark else Color("6a6458"))
	if not dark:
		StoreFlag.hang(_batch, Vector3(cx - 2.74, 2.0, face + out * 1.66), turn, Color(h.get("flag", "8a2f28")), absi(hash(called)) % 3)
		var bulb: Vector3 = Vector3(cx, 2.82, face + out * 0.9)
		_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, -0.07), Vector2(0.05, -0.05), Vector2(0.055, 0.02), Vector2(0, 0.08)]), 12), PBRMaterialLibrary.glow(Color("ffc070"), 3.0), Transform3D(Basis.IDENTITY, bulb))
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color("ffb868")
		light.light_energy = 1.3
		light.omni_range = 5.0
		light.light_specular = 0.3
		light.position = bulb - Vector3.UP * 0.2
		light.distance_fade_enabled = true
		light.distance_fade_begin = 32.0
		light.distance_fade_length = 8.0
		_batch.add_child(light)
	# Nobody goes round the side.
	var hedge: float = cx + HALF
	_batch.block(Vector3(hedge, 0.0, face - out * 0.6).min(Vector3(hedge + 4.4, 1.0, face)), Vector3(hedge, 2.3, face - out * 0.6).max(Vector3(hedge + 4.4, 2.3, face)), RoomKit.paint(Color("2f3a28"), 1.0), "wood", 0.12)
	_occluder_for(Vector3(cx - HALF + 0.2, 3.1 if h.get("hall", false) else 0.0, minf(face, back) + 0.2), Vector3(cx + HALF - 0.2, TALL - 0.1, maxf(face, back) - 0.2))


## A front room that somebody has left: a mantel, a height chart, a deed, and squares on the paper where the pictures were.
func _hall(cx: float, face: float, out: float, floor_y: float) -> void:
	var a: Vector3 = Vector3(cx - 1.88, floor_y, face - out * 4.36)
	var b: Vector3 = Vector3(cx + 1.88, 2.98, face - out * 0.18)
	var room: AABB = AABB(a.min(b), (b - a).abs())
	RoomKit.paper(_batch, room, RoomKit.paint(Color("a89a78"), 0.9), RoomKit.paint(Color("6a5a48"), 0.7), RoomKit.paint(Color("b0a890"), 0.9), [["s" if out > 0.0 else "n", cx - 0.52, cx + 0.52, floor_y + 2.16]])
	var end: float = face - out * 4.33
	_batch.block(Vector3(cx - 0.8, floor_y, minf(end, end + out * 0.3)), Vector3(cx + 0.8, floor_y + 1.1, maxf(end, end + out * 0.3)), RoomKit.wood(Color("7a6048")), "wood", 0.015)
	_batch.box(Vector3(cx - 0.45, floor_y + 0.02, minf(end + out * 0.29, end + out * 0.31)), Vector3(cx + 0.45, floor_y + 0.8, maxf(end + out * 0.29, end + out * 0.31)), PBRMaterialLibrary.plain(Color("0c0a09"), 1.0), 0.0)
	_batch.turned_box(Vector3(cx + 0.35, floor_y + 1.105, end + out * 0.16), Vector3(0.21, 0.003, 0.28), Vector3(0, 0.2, 0), PBRMaterialLibrary.plain(Color("d8d0b8"), 0.95), 0.0)
	for i: int in 7:
		var y: float = floor_y + 0.78 + i * 0.085
		_batch.box(Vector3(cx + 0.56, y, face - out * 0.2 - 0.004), Vector3(cx + 0.7, y + 0.006, face - out * 0.2 + 0.004), PBRMaterialLibrary.plain(Color("2c3350"), 0.9), 0.0)
	RoomKit.pendant(_batch, Vector3(cx, 2.4, face - out * 2.2), 2.98, Color("b8c4d8"), 0.7, 4.0, Color(0, 0, 0, 0))


# ------------------------------------------------------------- the Keystone
func _keystone() -> void:
	_begin("KeystoneGround")
	_paving([[64.0, 100.0, 49.5, 57.5, 0.0, "asphalt", 0.74], [64.0, 100.0, 57.5, 60.5, StreetLayout.CURB, "concrete", 0.24], [66.0, 97.0, 36.8, 49.5, 0.0, "concrete", 0.3], [64.0, 66.0, 46.5, 49.5, 0.0, "concrete", 0.24]])
	for run: Array in [[Vector3(66, 0, 36.9), Vector3(69.9, 0, 36.9)], [Vector3(88.1, 0, 36.9), Vector3(97, 0, 36.9)], [Vector3(66, 0, 36.9), Vector3(66, 0, 46.5)], [Vector3(64, 0, 46.5), Vector3(66, 0, 46.5)], [Vector3(97, 0, 36.9), Vector3(97, 0, 49.5)], [Vector3(97, 0, 49.5), Vector3(100, 0, 49.5)], [Vector3(64, 0, 60.5), Vector3(100, 0, 60.5)]]:
		_fence(run[0], run[1], 2.4)
	_batch.commit("keystone_ground")
	for building: Dictionary in TownLayout.STATION:
		_building(building)
	_begin("Canopy")
	var white: Material = RoomKit.paint(Color("b8b8ac"), 0.5)
	var red: Material = RoomKit.paint(Color("9a2a22"), 0.5)
	_batch.block(Vector3(73, 4.5, 40.4), Vector3(87, 4.95, 46.6), white, "metal", 0.04)
	_batch.box(Vector3(72.95, 4.62, 40.35), Vector3(87.05, 4.82, 46.65), red, 0.01)
	RoomKit.words(_batch, "KEYSTONE  ALL NIGHT", Vector3(80, 4.72, 46.67), 0.0, 0.3, Color("f0e8d0"), true)
	var tube: Material = PBRMaterialLibrary.glow(Color("dff0ff"), 4.2)
	for i: int in 11:
		var at: Vector3 = Vector3(74.2 + (i % 6) * 2.3 + (0.6 if i > 5 else 0.0), 4.46, 42.2 if i < 6 else 44.8)
		_batch.box(at - Vector3(0.62, 0.03, 0.05), at + Vector3(0.62, 0.02, 0.05), tube, 0.01)
	for x: float in [75.4, 84.6]:
		_batch.block(Vector3(x - 0.15, 0, 43.35), Vector3(x + 0.15, 4.5, 43.65), white, "metal", 0.03)
	for x: float in [77.0, 80.0, 83.0]:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color("cfe4ff")
		light.light_energy = 2.4
		light.omni_range = 7.5
		light.light_volumetric_fog_energy = 1.4
		light.position = Vector3(x, 3.9, 43.5)
		_batch.add_child(light)
		var buzz: AudioStreamPlayer3D = SoundBank.make_speaker("neon", -13.0, 20.0)
		buzz.pitch_scale = 1.0 if x < 82.0 else 1.19
		buzz.position = Vector3(x, 4.4, 43.5)
		add_child(buzz)
		_hums.append(buzz)
	_batch.block(Vector3(76.4, 0, 43.05), Vector3(83.6, 0.16, 43.95), _mat("concrete", Color("b5b2aa")), "concrete", 0.05)
	for i: int in 3:
		_pump(Vector3(77.8 + i * 2.2, 0.16, 43.5), i + 1, red, white)
	# The price of it, on a pole you can see from the bridge.
	_batch.bar(Vector3(92.5, 0, 48.4), Vector3(92.5, 7.2, 48.4), 0.09, _mat("metal"))
	_batch.solid(Vector3(92.4, 0, 48.3), Vector3(92.6, 4, 48.5), "metal")
	_batch.box(Vector3(91.2, 5.2, 48.28), Vector3(93.8, 7.4, 48.52), PBRMaterialLibrary.glow(Color("e8e0c8"), 0.5), 0.05)
	for face: float in [0.0, PI]:
		var z: float = 48.53 if face == 0.0 else 48.27
		RoomKit.words(_batch, "KEYSTONE", Vector3(92.5, 7.0, z), face, 0.36, Color("9a2a22"), true)
		RoomKit.words(_batch, "3.49 9/10", Vector3(92.5, 6.35, z), face, 0.5, Color("241c18"), true)
		RoomKit.words(_batch, "OPEN ALWAYS, SORRY", Vector3(92.5, 5.6, z), face, 0.17, Color("241c18"), true)
	# Free air.
	var air: Vector3 = Vector3(89.2, 0, 38.4)
	_batch.block(air + Vector3(-0.25, 0, -0.2), air + Vector3(0.25, 1.35, 0.2), red, "metal", 0.05)
	RoomKit.poster(_batch, air + Vector3(0, 1.0, 0.205), 0.0, Vector2(0.4, 0.4), ["FREE AIR", "for now"], Color("e0d8c0"), Color("9a2a22"))
	for i: int in 9:
		var a: float = TAU * i / 9.0
		var b: float = TAU * (i + 1) / 9.0
		_batch.bar(air + Vector3(0.29, 0.62 + sin(a) * 0.2, cos(a) * 0.2), air + Vector3(0.29, 0.62 + sin(b) * 0.2, cos(b) * 0.2), 0.016, PBRMaterialLibrary.plain(Color("141414"), 0.8))
	_truck(Vector3(91.8, 0, 43.6))
	_batch.commit("canopy")
	_lamp_post(Vector3(69.0, 0, 49.15), 0.0)
	_lamp_post(Vector3(94.0, 0, 57.85), PI)


func _pump(at: Vector3, number: int, red: Material, white: Material) -> void:
	_batch.block(at + Vector3(-0.36, 0, -0.25), at + Vector3(0.36, 1.5, 0.25), red, "metal", 0.05)
	_batch.box(at + Vector3(-0.3, 0.9, -0.27), at + Vector3(0.3, 1.4, 0.27), white, 0.01)
	_batch.box(at + Vector3(-0.22, 1.12, 0.27), at + Vector3(0.22, 1.34, 0.275), PBRMaterialLibrary.glow(Color("c8d8a0"), 0.8), 0.0)
	RoomKit.words(_batch, "0.00", at + Vector3(0, 1.23, 0.28), 0.0, 0.13, Color("20241c"))
	RoomKit.words(_batch, ["REGULAR", "PREMIUM", "ASK DALE"][number - 1], at + Vector3(0, 0.98, 0.28), 0.0, 0.085, Color("241c18"))
	RoomKit.words(_batch, str(number), at + Vector3(0, 0.55, 0.26), 0.0, 0.3, Color("e8e0c8"))
	_batch.bar(at + Vector3(0.38, 1.1, 0.05), at + Vector3(0.42, 0.45, 0.16), 0.016, PBRMaterialLibrary.plain(Color("141414"), 0.8))
	_batch.bar(at + Vector3(0.42, 0.45, 0.16), at + Vector3(0.38, 1.0, -0.12), 0.016, PBRMaterialLibrary.plain(Color("141414"), 0.8))


## One of Tunn's, by the lettering. It's parked with its nose out.
func _truck(at: Vector3) -> void:
	var white: Material = RoomKit.paint(Color("a8a8a0"), 0.45)
	var dark: Material = PBRMaterialLibrary.plain(Color("131416"), 0.35)
	_batch.block(at + Vector3(-1.05, 0.62, -3.6), at + Vector3(1.05, 2.95, 0.9), white, "metal", 0.05)
	_batch.block(at + Vector3(-0.98, 0.45, 1.0), at + Vector3(0.98, 2.15, 2.5), white, "metal", 0.12)
	_batch.block(at + Vector3(-0.95, 0.45, 2.5), at + Vector3(0.95, 1.2, 3.3), white, "metal", 0.14)
	_batch.box(at + Vector3(-0.86, 1.35, 2.42), at + Vector3(0.86, 2.02, 2.53), dark, 0.02)
	for side: float in [-1.0, 1.0]:
		_batch.box(at + Vector3(side * 0.985 - 0.01, 1.35, 1.3), at + Vector3(side * 0.985 + 0.01, 2.0, 2.2), dark, 0.0)
		_batch.box(at + Vector3(side * 0.68 - 0.13, 0.78, 3.28), at + Vector3(side * 0.68 + 0.13, 0.98, 3.32), PBRMaterialLibrary.plain(Color("d8d4c0"), 0.1), 0.01)
		for z: float in [-2.6, 2.1]:
			_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, -0.13), Vector2(0.24, -0.13), Vector2(0.42, -0.1), Vector2(0.43, 0.1), Vector2(0.24, 0.13), Vector2(0, 0.13)]), 20), dark, Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(side * 0.88, 0.43, z)))
		RoomKit.words(_batch, "VALLEY BOTTLE\n& BOND", at + Vector3(side * 1.056, 1.95, -1.35), side * PI * 0.5, 0.36, Color("6a1822"))
	_batch.box(at + Vector3(-1.0, 0.4, -3.75), at + Vector3(1.0, 0.55, -3.6), dark, 0.02)
	RoomKit.words(_batch, "HOW'S MY DRIVING?\nDON'T", at + Vector3(0, 1.4, -3.61), PI, 0.15, Color("3a3230"))


# --------------------------------------------------------- bridge and siding
func _river() -> void:
	_begin("Bridge")
	var iron: Material = _mat("metal", Color("4f6a5c"))
	var rust: Material = _mat("rust", Color("8a8a7c"))
	const Z0: float = 50.4
	const Z1: float = 56.6
	# The deck, and then nothing for a long way.
	_batch.block(Vector3(100, -0.35, Z0), Vector3(126, 0.0, Z1), _mat("wood", Color("8a8078")), "wood", 0.0)
	var x: float = 100.3
	while x < 126.0:
		_batch.box(Vector3(x, 0.0, Z0), Vector3(x + 0.03, 0.012, Z1), PBRMaterialLibrary.plain(Color("15120f"), 1.0), 0.0)
		x += 0.42
	for z: float in [Z0, Z1]:
		var out: float = -1.0 if z == Z0 else 1.0
		var c: float = z + out * 0.1
		_batch.box(Vector3(100, -0.6, c - 0.16), Vector3(126, 0.1, c + 0.16), iron, 0.02)
		_batch.box(Vector3(103, 4.5, c - 0.14), Vector3(123, 4.85, c + 0.14), iron, 0.02)
		_batch.solid(Vector3(100, 0, c - 0.12), Vector3(126, 1.25, c + 0.12), "metal")
		for y: float in [0.6, 1.15]:
			_batch.bar(Vector3(100, y, c), Vector3(126, y, c), 0.035, iron)
		for i: int in 6:
			var at: float = 103.0 + i * 4.0
			_batch.box(Vector3(at - 0.1, 0, c - 0.1), Vector3(at + 0.1, 4.6, c + 0.1), iron, 0.012)
			if i < 5:
				for lean: Array in [[at, 0.2, at + 4.0, 4.5], [at, 4.5, at + 4.0, 0.2]]:
					_batch.bar(Vector3(lean[0], lean[1], c), Vector3(lean[2], lean[3], c), 0.04, iron)
			for rivet: int in 4:
				_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.03, 0), Vector2(0.02, 0.018), Vector2(0, 0.022)]), 8), rust, Transform3D(Basis(Vector3.RIGHT, -out * PI * 0.5), Vector3(at - 0.05 + (rivet % 2) * 0.1, 0.3 + (rivet / 2) * 4.0, c - out * 0.1)))
		for end: Array in [[100.0, 103.0], [126.0, 123.0]]:
			_batch.bar(Vector3(end[0], 0.1, c), Vector3(end[1], 4.65, c), 0.09, iron)
	for i: int in 6:
		_batch.box(Vector3(102.9 + i * 4.0, 4.55, Z0), Vector3(103.1 + i * 4.0, 4.75, Z1), iron, 0.012)
	RoomKit.poster(_batch, Vector3(101.2, 1.55, Z0 + 0.06), 0.0, Vector2(0.62, 0.46), ["1908", "Built by eleven men", "and Pete"], Color("8a7040"), Color("241a10"))
	# Fences either side of each end, down to where nobody would.
	for run: Array in [[Vector3(99.5, 0, 49.5), Vector3(99.5, 0, 52.2)], [Vector3(99.5, 0, 54.8), Vector3(99.5, 0, 60.5)], [Vector3(126.2, 0, 36), Vector3(126.2, 0, 50.3)], [Vector3(126.2, 0, 56.7), Vector3(126.2, 0, 76)]]:
		_fence(run[0], run[1], 2.6)
	_batch.commit("bridge")
	_begin("Water")
	var bank: Material = _mat("dirt", Color("8a8074"))
	for side: Array in [[101.95, -0.8], [124.05, 0.8]]:
		_batch.turned_box(Vector3(side[0], -2.6, 55.0), Vector3(6.0, 0.4, 110.0), Vector3(0, 0, side[1]), bank, 0.0)
	# Fields nobody can get to, so that there's something under the dark.
	for field: Array in [[60.0, 100.0, 60.6, 110.0], [66.0, 100.0, 0.0, 28.8], [97.1, 100.0, 28.8, 49.4], [126.0, 176.0, 0.0, 35.9], [126.0, 176.0, 76.1, 110.0], [156.0, 176.0, 35.9, 76.1]]:
		_batch.box(Vector3(field[0], -0.4, field[2]), Vector3(field[1], -0.02, field[3]), bank, 0.0)
	var water: PlaneMesh = PlaneMesh.new()
	water.size = Vector2(30.0, 110.0)
	var run_of_it: MeshInstance3D = MeshKit.instance(water, PBRMaterialLibrary.creek(), Vector3(113.0, -4.3, 55.0))
	run_of_it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_batch.add_child(run_of_it)
	for rock: Array in [["rock_a", Vector3(107.5, -4.6, 46.0), 1.6], ["rock_b", Vector3(118.0, -4.5, 60.0), 1.9], ["rock_a", Vector3(115.0, -4.8, 66.0), 1.3]]:
		PropLoader.spawn(rock[0], _batch, StandIns.nothing, Transform3D(Basis(Vector3.UP, rock[2]).scaled(Vector3.ONE * float(rock[2])), rock[1]))
	_batch.commit("water")
	var roar: AudioStreamPlayer3D = SoundBank.make_speaker("creek", 3.0, 44.0)
	roar.position = Vector3(113, -3.5, 53.5)
	add_child(roar)
	_hums.append(roar)
	_siding()
	_lamp_post(Vector3(98.2, 0, 49.9), 0.0)
	_lamp_post(Vector3(128.4, 0, 57.4), PI)


## A bank, two rails, and three cars that nobody has come back for.
func _siding() -> void:
	_begin("Siding")
	_paving([[126.0, 156.0, 36.0, 76.0, 0.0, "dirt", 0.5]])
	const TOP: float = 1.1
	_batch.block(Vector3(139, 0, 36), Vector3(146, TOP, 76), _mat("dirt", Color("9a9488")), "dirt", 0.06)
	_batch.turned_box(Vector3(136.9, 0.42, 53.5), Vector3(4.7, 0.3, 3.4), Vector3(0, 0, 0.26), _mat("dirt", Color("a8a090")), 0.02)
	var ramp: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	ramp.points = PackedVector3Array([Vector3(134.6, 0, 51.8), Vector3(134.6, 0, 55.2), Vector3(139.1, 0, 51.8), Vector3(139.1, 0, 55.2), Vector3(139.1, TOP, 51.8), Vector3(139.1, TOP, 55.2)])
	_batch.solid_shape(ramp, Transform3D.IDENTITY, "dirt")
	var rust: Material = _mat("rust")
	const X: float = 142.6
	var z: float = 36.2
	var i: int = 0
	while z < 75.8:
		_batch.turned_box(Vector3(X, TOP + 0.03, z), Vector3(2.5, 0.12, 0.24), Vector3(0, ((hash(i * 3) % 100) / 100.0 - 0.5) * 0.06, 0), _mat("wood", Color("6f665c")), 0.02)
		z += 0.62
		i += 1
	for side: float in [-0.7175, 0.7175]:
		_batch.box(Vector3(X + side - 0.035, TOP + 0.08, 36.0), Vector3(X + side + 0.035, TOP + 0.22, 76.0), _mat("metal", Color("9a7f6c")), 0.008)
	for car: Array in [[42.0, Color("8a5a48"), "4417"], [62.6, Color("5a6a62"), "VALLEY FREIGHT"], [72.0, Color("7a6a5a"), ""]]:
		_freight(Vector3(X, TOP + 0.2, car[0]), car[1], car[2])
	# A signal, and a shelter with a timetable in it.
	var mast: Vector3 = Vector3(140.2, TOP, 51.0)
	_batch.bar(mast, mast + Vector3.UP * 4.6, 0.06, _mat("metal"))
	_batch.solid(mast - Vector3(0.08, 0, 0.08), mast + Vector3(0.08, 3.0, 0.08), "metal")
	_batch.box(mast + Vector3(-0.16, 3.6, 0.04), mast + Vector3(0.16, 4.5, 0.18), PBRMaterialLibrary.plain(Color("101112"), 0.6), 0.02)
	for lamp: Array in [[4.26, Color("3a0a08"), 0.2], [3.86, Color("3cff9a"), 5.0]]:
		_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.09, 0), Vector2(0.07, 0.03), Vector2(0, 0.04)]), 16), PBRMaterialLibrary.glow(lamp[1], lamp[2]), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), mast + Vector3(0, lamp[0], 0.18)))
	var green: OmniLight3D = OmniLight3D.new()
	green.light_color = Color("4cffa0")
	green.light_energy = 1.4
	green.omni_range = 8.0
	green.position = mast + Vector3(0, 3.8, 0.6)
	_batch.add_child(green)
	var hut: Vector3 = Vector3(131.5, 0, 60.5)
	for wall: Array in [[Vector3(-1.4, 0, 0.9), Vector3(1.4, 2.4, 1.0)], [Vector3(-1.4, 0, -0.6), Vector3(-1.3, 2.4, 0.9)], [Vector3(1.3, 0, -0.6), Vector3(1.4, 2.4, 0.9)]]:
		_batch.block(hut + (wall[0] as Vector3), hut + (wall[1] as Vector3), _mat("wood", Color("8a7a68")), "wood", 0.01)
	_batch.turned_box(hut + Vector3(0, 2.5, 0.1), Vector3(3.2, 0.06, 2.1), Vector3(-0.1, 0, 0), rust, 0.01)
	RoomKit.poster(_batch, hut + Vector3(0, 1.6, 0.89), PI, Vector2(0.9, 0.7), ["SIDING 4", "2:10   freight", "does not stop"], Color("c0b494"))
	_batch.block(hut + Vector3(-1.1, 0.42, 0.45), hut + Vector3(1.1, 0.47, 0.88), _mat("wood", Color("8a7a68")), "wood", 0.01)
	RoomKit.pendant(_batch, hut + Vector3(0, 2.05, 0.1), 2.45, Color("ffb868"), 1.2, 4.5, Color("4a5a4a"))
	for run: Array in [[Vector3(126.2, 0, 36), Vector3(156, 0, 36)], [Vector3(126.2, 0, 76), Vector3(156, 0, 76)], [Vector3(147.4, 0, 36), Vector3(147.4, 0, 76)], [Vector3(129.6, 0, 50.3), Vector3(129.6, 0, 52.2)], [Vector3(129.6, 0, 54.8), Vector3(129.6, 0, 56.7)], [Vector3(126.2, 0, 50.3), Vector3(129.6, 0, 50.3)], [Vector3(126.2, 0, 56.7), Vector3(129.6, 0, 56.7)]]:
		_fence(run[0], run[1], 2.6)
	_batch.commit("siding")
	for n: int in 14:
		var size: float = 0.8 + float(absi(hash(n * 29)) % 60) / 100.0
		PropLoader.spawn("pine", _batch, StandIns.pine, Transform3D(Basis(Vector3.UP, n * 1.7).scaled(Vector3.ONE * size), Vector3(150.0 + float(absi(hash(n * 5)) % 60) / 10.0, -0.1, 37.0 + n * 2.8)))


func _freight(at: Vector3, paint: Color, chalk: String) -> void:
	var steel: Material = _mat("metal", paint)
	_batch.block(at + Vector3(-1.35, 0.72, -4.2), at + Vector3(1.35, 3.5, 4.2), steel, "metal", 0.03)
	_batch.box(at + Vector3(-1.42, 3.5, -4.28), at + Vector3(1.42, 3.6, 4.28), _mat("rust"), 0.02)
	for side: float in [-1.0, 1.0]:
		for rib: int in 9:
			var z: float = -4.0 + rib * 1.0
			_batch.box(at + Vector3(side * 1.37 - 0.03, 0.74, z - 0.04), at + Vector3(side * 1.37 + 0.03, 3.48, z + 0.04), steel, 0.006)
		_batch.box(at + Vector3(side * 1.4 - 0.03, 0.85, -0.95), at + Vector3(side * 1.4 + 0.03, 3.3, 0.95), _mat("metal", paint.darkened(0.2)), 0.012)
	if not chalk.is_empty():
		RoomKit.words(_batch, chalk, at + Vector3(-1.44, 1.75, 0.0), -PI * 0.5, 0.34 if chalk.length() < 6 else 0.2, Color("cfcabc"))
	for z: float in [-3.0, 3.0]:
		PropLoader.spawn("bogie", _batch, StandIns.nothing, Transform3D(Basis.IDENTITY.scaled(Vector3(0.9, 0.7, 0.9)), at + Vector3(0, 0.02, z)))
	_batch.solid(at + Vector3(-1.1, 0, -4.0), at + Vector3(1.1, 0.72, 4.0), "metal")


func _occluder_for(low: Vector3, high: Vector3) -> void:
	var box: BoxOccluder3D = BoxOccluder3D.new()
	box.size = high - low
	var out: OccluderInstance3D = OccluderInstance3D.new()
	out.occluder = box
	out.position = (low + high) * 0.5
	out.add_to_group(&"occluders")
	add_child(out)
