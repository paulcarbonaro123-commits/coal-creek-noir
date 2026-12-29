class_name GusModel
extends Node3D
## Gus, a golden hamster, about eleven centimeters of him. One smooth skin over a set of soft lumps, two ears, four feet and two very black eyes. A model dropped into
## the `hamster` slot takes over. He faces +Z, with his feet at the origin.

const LONG: float = 0.11
## [middle, radii] of what is under the fur, before anything is scaled. He faces +Z.
const LUMPS: Array[Array] = [
	[Vector3(0, 0.36, -0.16), Vector3(0.35, 0.34, 0.42)], [Vector3(0, 0.4, 0.22), Vector3(0.27, 0.27, 0.28)], [Vector3(0, 0.38, 0.42), Vector3(0.13, 0.12, 0.13)],
]
const CHEEK: Vector3 = Vector3(0.17, 0.31, 0.28)
const RINGS: int = 28
const SIDES: int = 36

## 0 to 1: how much is in there.
var cheeks: float = 0.0:
	set(now):
		if absf(now - cheeks) > 0.02:
			cheeks = now
			if _skin != null:
				_skin.mesh = _pelt(cheeks)

var _skin: MeshInstance3D
var _body: Node3D
var _feet: Array[MeshInstance3D] = []
var _time: float = 0.0
var _chewing: float = 0.0
static var _fur: StandardMaterial3D
static var _pelts: Dictionary[int, ArrayMesh] = {}


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	if not AssetManifest.find_model(AssetManifest.PROPS, "hamster").is_empty():
		PropLoader.spawn("hamster", _body, StandIns.nothing)
		return
	_body.scale = Vector3.ONE * LONG
	_skin = MeshKit.instance(_pelt(cheeks), _coat())
	_body.add_child(_skin)
	var pink: Material = PBRMaterialLibrary.plain(Color("b87f72"), 0.7)
	var black: Material = PBRMaterialLibrary.plain(Color("050405"), 0.06)
	for side: float in [-1.0, 1.0]:
		_ball(_body, Vector3(side * 0.17, 0.61, 0.13), Vector3(0.1, 0.11, 0.035), PBRMaterialLibrary.plain(Color("5c3a1c"), 0.95), Vector3(-0.3, side * 0.5, side * -0.3))
		_ball(_body, Vector3(side * 0.175, 0.61, 0.142), Vector3(0.068, 0.078, 0.03), pink, Vector3(-0.3, side * 0.5, side * -0.3))
		_ball(_body, Vector3(side * 0.163, 0.475, 0.39), Vector3(0.042, 0.046, 0.036), black)
		_ball(_body, Vector3(side * 0.176, 0.495, 0.415), Vector3(0.009, 0.009, 0.006), PBRMaterialLibrary.glow(Color.WHITE, 0.6))
		for z: float in [-0.3, 0.24]:
			_feet.append(_ball(_body, Vector3(side * 0.17, 0.05, z), Vector3(0.05, 0.045, 0.085), pink))
	_ball(_body, Vector3(0, 0.41, 0.548), Vector3(0.026, 0.02, 0.018), pink)


## Runs his feet and his nose. `speed` in meters a second.
func animate(delta: float, speed: float) -> void:
	_time += delta * (2.0 + speed * 26.0)
	_chewing = maxf(0.0, _chewing - delta)
	var pace: float = clampf(speed * 1.6, 0.0, 1.0)
	_body.position.y = absf(sin(_time)) * 0.006 * pace
	_body.rotation.x = sin(_time * 2.0) * 0.05 * pace + (sin(_time * 9.0) * 0.06 if _chewing > 0.0 else 0.0)
	_body.rotation.z = sin(_time) * 0.05 * pace
	if _skin == null:
		return
	# Breathing, which in a hamster is mostly nose.
	_skin.scale = Vector3(1.0 + sin(_time * 1.4) * 0.008, 1.0 + sin(_time * 1.4 + 1.0) * 0.01, 1.0)
	for i: int in _feet.size():
		_feet[i].position.z = [-0.3, 0.24][i % 2] + sin(_time + (PI if i in [0, 3] else 0.0)) * 0.12 * pace
		_feet[i].position.y = 0.05 + maxf(0.0, cos(_time + (PI if i in [0, 3] else 0.0))) * 0.06 * pace


func chew(seconds: float) -> void:
	_chewing = seconds


static func _ball(into: Node3D, at: Vector3, size: Vector3, skin: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 16
	ball.rings = 8
	var out: MeshInstance3D = MeshKit.instance(ball, skin, at, turn)
	out.scale = size
	into.add_child(out)
	return out


static func _coat() -> StandardMaterial3D:
	if _fur == null:
		_fur = StandardMaterial3D.new()
		_fur.vertex_color_use_as_albedo = true
		_fur.vertex_color_is_srgb = true
		_fur.roughness = 0.95
		_fur.rim_enabled = true
		_fur.rim = 0.25
		_fur.rim_tint = 0.7
		var hair: FastNoiseLite = FastNoiseLite.new()
		hair.frequency = 0.06
		hair.fractal_octaves = 4
		var nap: NoiseTexture2D = NoiseTexture2D.new()
		nap.noise = hair
		nap.width = 256
		nap.height = 256
		nap.seamless = true
		nap.as_normal_map = true
		nap.bump_strength = 5.0
		_fur.normal_enabled = true
		_fur.normal_texture = nap
		_fur.normal_scale = 0.7
		_fur.uv1_scale = Vector3(3, 5, 1)
	return _fur


## How far a spot is outside of him, with every lump run into the next.
static func _outside(p: Vector3, full: float) -> float:
	var out: float = 10.0
	var all: Array[Array] = LUMPS.duplicate()
	var puff: float = 0.1 + 0.09 * full
	for side: float in [-1.0, 1.0]:
		all.append([Vector3(CHEEK.x * side * (1.0 + full * 0.35), CHEEK.y, CHEEK.z), Vector3(puff, puff, puff * 1.25)])
	for lump: Array in all:
		var middle: Vector3 = lump[0]
		var radii: Vector3 = lump[1]
		var one: float = (((p - middle) / radii).length() - 1.0) * minf(radii.x, minf(radii.y, radii.z))
		var h: float = clampf(0.5 + 0.5 * (one - out) / 0.09, 0.0, 1.0)
		out = lerpf(one, out, h) - 0.09 * h * (1.0 - h)
	return out


## Skin: from a long way out in every direction, inward until it touches him.
static func _pelt(full: float) -> ArrayMesh:
	var key: int = roundi(full * 10.0)
	if _pelts.has(key):
		return _pelts[key]
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle: Vector3 = Vector3(0, 0.37, 0.05)
	for ring: int in RINGS + 1:
		for side: int in SIDES + 1:
			var up: float = PI * ring / RINGS
			var turn: float = TAU * side / SIDES
			var way: Vector3 = Vector3(sin(up) * cos(turn), sin(up) * sin(turn), cos(up))
			var far: float = 1.0
			for step: int in 28:
				far -= maxf(0.0005, _outside(middle + way * far, key / 10.0)) * 0.85
			var p: Vector3 = middle + way * far
			var gold: Color = Color("8a6034").lerp(Color("553618"), clampf((p.y - 0.5) * 3.0, 0.0, 1.0))
			var pale: float = clampf((0.3 - p.y) * 5.0, 0.0, 1.0)
			pale = maxf(pale, clampf((p.z - 0.36) * 6.0, 0.0, 0.75) * clampf((0.45 - p.y) * 9.0, 0.0, 1.0))
			tool.set_color(gold.lerp(Color("c9bda6"), pale))
			tool.set_uv(Vector2(float(side) / SIDES, float(ring) / RINGS))
			tool.set_smooth_group(0)
			tool.add_vertex(p)
	for ring: int in RINGS:
		for side: int in SIDES:
			var a: int = ring * (SIDES + 1) + side
			for index: int in [a, a + 1, a + SIDES + 1, a + 1, a + SIDES + 2, a + SIDES + 1]:
				tool.add_index(index)
	tool.generate_normals()
	tool.generate_tangents()
	_pelts[key] = tool.commit()
	return _pelts[key]
