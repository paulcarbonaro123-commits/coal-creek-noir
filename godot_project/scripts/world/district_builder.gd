class_name DistrictBuilder
extends StreetBuilder
## Past the lockup: Breaker Street, which nobody told about the rest, and the three TownSectors off either end of it. The same builder as Coal Street, reading TownLayout instead. Everything that does something is a node in the scene.
## The big shapes are occluders too, so from one street the other one isn't drawn.


func _ready() -> void:
	name = "District"
	_paving(TownLayout.GROUND, TownLayout.SNOW)
	for building: Dictionary in TownLayout.BUILDINGS:
		_building(building)
	_curbs()
	_ends()
	_bulbs()
	_lamps()
	_hand(Vector3(14.0, 1.75, 46.52))
	for list: Array[Dictionary] in [TownLayout.BUILDINGS, StreetLayout.BUILDINGS]:
		for building: Dictionary in list:
			_occlude(building)
	add_child(TownDressing.new())
	for sector: String in TownLayout.SECTORS:
		add_child(TownSector.make(sector))


func _paving(ground: Array[Array], snow: Array[Array]) -> void:
	_begin("BreakerGround")
	for patch: Array in ground:
		var look: Material = PBRMaterialLibrary.wet(patch[5], patch[6]) if float(patch[6]) >= 0.0 else _mat(patch[5])
		_batch.block(Vector3(patch[0], float(patch[4]) - 0.3, patch[2]), Vector3(patch[1], patch[4], patch[3]), look, patch[5], 0.0)
	for i: int in snow.size():
		var s: Array = snow[i]
		_batch.add(MeshKit.mound(s[2], s[3], 0.12, i + 90), PBRMaterialLibrary.wet("snow", 0.12), Transform3D(Basis.IDENTITY, Vector3(s[0], float(s[4]) - 0.01, s[1])))
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = Vector3(float(s[2]) * 1.7, 0.05, float(s[3]) * 1.7)
		_batch.solid_shape(shape, Transform3D(Basis.IDENTITY, Vector3(s[0], float(s[4]) + 0.02, s[1])), "snow")
	_batch.commit("breaker_ground")


func _curbs() -> void:
	_begin("Curbs")
	for row: Array in [[49.5, [Vector2(TownLayout.WEST, 19.5), Vector2(27.0, TownLayout.EAST)]], [57.5, [Vector2(TownLayout.WEST, TownLayout.EAST)]]]:
		for span: Vector2 in row[1]:
			var x: float = span.x
			while x < span.y - 0.1:
				var to: float = minf(x + 2.0, span.y)
				_batch.box(Vector3(x + 0.01, -0.1, float(row[0]) - 0.11), Vector3(to - 0.01, StreetLayout.CURB + 0.012, float(row[0]) + 0.11), _mat("concrete", Color("b5b2aa")), 0.03)
				x = to
	# The side road's own fence goes on down to the corner.
	_fence(Vector3(19.5, 0, 36), Vector3(19.5, 0, 36.6), 2.4)
	_fence(Vector3(27, 0, 36), Vector3(27, 0, 36.6), 2.4)
	for car: Array in [["sedan", Vector3(36.0, 0, 56.3), Color("4a5a48")], ["covered_car", Vector3(-4.0, 0, 50.7), Color.WHITE], ["sedan_b", Vector3(57.5, 0, 50.7), Color("5b3a33")]]:
		_car(car[0], car[1], StandIns.covered_car if car[0] == "covered_car" else StandIns.sedan.bind(car[2]))
	for at: Vector3 in [Vector3(29.2, StreetLayout.CURB, 47.2), Vector3(12.0, StreetLayout.CURB, 59.8), Vector3(55.4, StreetLayout.CURB, 47.2)]:
		PropLoader.spawn("trash_drum", _batch, StandIns.trash_drum, Transform3D(Basis.IDENTITY, at))
		_batch.solid(at + Vector3(-0.29, 0, -0.29), at + Vector3(0.29, 0.85, 0.29), "metal")
	PropLoader.spawn("bench", _batch, StandIns.bench, Transform3D(Basis.IDENTITY, Vector3(23.2, StreetLayout.CURB, 59.9)))
	_batch.solid(Vector3(22.15, 0.15, 59.7), Vector3(24.25, 0.6, 60.1), "wood")
	_batch.commit("curbs")


## The sidewalks stop at either end. What's across the road itself is a node in the scene: sawhorses at one end, and a crossing arm at the other.
func _ends() -> void:
	_begin("Ends")
	for x: float in [TownLayout.WEST, TownLayout.EAST]:
		_fence(Vector3(x, 0, 46.5), Vector3(x, 0, 49.5), 2.6)
		_fence(Vector3(x, 0, 57.5), Vector3(x, 0, 60.5), 2.6)
	_batch.commit("ends")


## Bulbs on a wire, from one side of the street to the other. Somebody put them up for a wedding, and then nobody took them down.
func _bulbs() -> void:
	_begin("Bulbs")
	var cord: Material = PBRMaterialLibrary.plain(Color("0c0d0f"), 0.7)
	var lit: Material = PBRMaterialLibrary.glow(Color("ffbe70"), 3.2)
	var bulb: ArrayMesh = MeshKit.lathe(PackedVector2Array([Vector2(0, -0.055), Vector2(0.03, -0.035), Vector2(0.034, -0.01), Vector2(0.014, 0.03), Vector2(0, 0.03)]), 8)
	for span: Array in [[6.0, 10.0], [20.0, 16.0], [33.0, 38.0], [47.0, 43.0], [59.0, 55.0]]:
		var a: Vector3 = Vector3(span[0], 5.7, 46.6)
		var b: Vector3 = Vector3(span[1], 5.6, 60.4)
		_wire(a, b, 0.42)
		for i: int in range(1, 18):
			var t: float = i / 18.0
			var at: Vector3 = a.lerp(b, t) - Vector3.UP * 0.42 * 4.0 * t * (1.0 - t)
			_batch.bar(at, at - Vector3.UP * 0.06, 0.008, cord)
			_batch.add(bulb, lit, Transform3D(Basis.IDENTITY, at - Vector3.UP * 0.09))
	_batch.commit("bulbs")
	for x: float in [8.0, 35.5, 57.0]:
		var glow: OmniLight3D = OmniLight3D.new()
		glow.light_color = Color("ffb868")
		glow.light_energy = 0.9
		glow.omni_range = 9.0
		glow.light_specular = 0.3
		glow.position = Vector3(x, 4.6, TownLayout.MIDDLE)
		glow.distance_fade_enabled = true
		glow.distance_fade_begin = 40.0
		glow.distance_fade_length = 10.0
		_batch.add_child(glow)


func _lamps() -> void:
	for i: int in TownLayout.LAMPS.size():
		var lamp: StreetLamp = StreetLamp.new()
		lamp.name = "BreakerLamp%d" % (i + 1)
		lamp.position = TownLayout.LAMPS[i]
		lamp.rotation.y = 0.0 if lamp.position.z < TownLayout.MIDDLE else PI
		lamp.flickers = i == 3
		# It's a shorter street than the other one, and it pays its own electric.
		lamp.energy = 8.0
		add_child(lamp)


## Zora's: an open palm in pink glass, with an eye in it.
func _hand(at: Vector3) -> void:
	_begin("Hand")
	var pink: Material = PBRMaterialLibrary.glow(Color("ff5aa8"), 4.0)
	var blue: Material = PBRMaterialLibrary.glow(Color("6ab8ff"), 3.4)
	var palm: PackedVector2Array = PackedVector2Array([Vector2(-0.16, -0.42), Vector2(-0.2, -0.12), Vector2(-0.36, 0.08), Vector2(-0.33, 0.14), Vector2(-0.2, 0.06), Vector2(-0.2, 0.36), Vector2(-0.14, 0.38), Vector2(-0.11, 0.1), Vector2(-0.08, 0.46),
			Vector2(-0.01, 0.47), Vector2(0.0, 0.1), Vector2(0.05, 0.42), Vector2(0.11, 0.41), Vector2(0.1, 0.08), Vector2(0.17, 0.3), Vector2(0.22, 0.27), Vector2(0.18, -0.12), Vector2(0.13, -0.42)])
	for i: int in palm.size() - 1:
		_batch.bar(at + Vector3(palm[i].x, palm[i].y, 0), at + Vector3(palm[i + 1].x, palm[i + 1].y, 0), 0.011, pink)
	for i: int in 16:
		var a: float = TAU * i / 16.0
		var b: float = TAU * (i + 1) / 16.0
		_batch.bar(at + Vector3(cos(a) * 0.1, sin(a) * 0.05 - 0.12, 0), at + Vector3(cos(b) * 0.1, sin(b) * 0.05 - 0.12, 0), 0.008, blue)
	_batch.commit("hand")
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color("ff70b8")
	light.light_energy = 1.6
	light.omni_range = 5.5
	light.light_specular = 0.0
	light.position = at + Vector3(0, 0, 0.6)
	light.distance_fade_enabled = true
	light.distance_fade_begin = 30.0
	light.distance_fade_length = 8.0
	_batch.add_child(light)


## The solid part of a building, a little smaller than it is. A shop's room is left out.
func _occlude(b: Dictionary) -> void:
	var south: bool = b.get("south", false)
	var face: float = b.get("face", SOUTH_FACE if south else NORTH_FACE)
	var out: float = -1.0 if south else 1.0
	var back: float = face - out * float(b.get("deep", DEPTH))
	var low: float = 0.0
	if b.has("room"):
		low = float((b["room"] as Dictionary)["h"]) + 0.05
	elif b.has("clinic") or b.has("snug") or b["front"] == "shop":
		low = 3.4
	_occluder(Vector3(float(b["x0"]) + 0.15, low, minf(face, back) + 0.15), Vector3(float(b["x1"]) - 0.15, float(b["h"]) - 0.1, maxf(face, back) - 0.15))


func _occluder(low: Vector3, high: Vector3) -> void:
	var box: BoxOccluder3D = BoxOccluder3D.new()
	box.size = high - low
	var out: OccluderInstance3D = OccluderInstance3D.new()
	out.occluder = box
	out.position = (low + high) * 0.5
	out.add_to_group(&"occluders")
	add_child(out)
