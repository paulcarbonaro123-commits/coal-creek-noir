class_name StandIns
extends RefCounted
## What fills a prop slot until a .glb does. Turned, cut and rounded shapes with real surfaces on them. Props only: people have their own rule.

static var _pine_look: StandardMaterial3D


## For a slot that is simply left empty until there is a model.
static func nothing(_into: Node3D) -> void:
	pass


static func _put(into: Node3D, mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var out: MeshInstance3D = MeshKit.instance(mesh, material, at, turn)
	into.add_child(out)
	return out


static func _box(into: Node3D, low: Vector3, high: Vector3, material: Material, bevel: float = 0.02) -> void:
	_put(into, MeshKit.box((high - low).abs(), bevel), material, (low + high) * 0.5)


static func _drum(into: Node3D, radius: float, tall: float, material: Material, open: bool) -> void:
	var p: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(radius, 0)])
	for i: int in 3:
		var y: float = tall * (i + 1) / 4.0
		p.append_array(PackedVector2Array([Vector2(radius, y - 0.03), Vector2(radius + 0.014, y), Vector2(radius, y + 0.03)]))
	p.append_array(PackedVector2Array([Vector2(radius, tall - 0.02), Vector2(radius + 0.012, tall)]))
	if open:
		p.append_array(PackedVector2Array([Vector2(radius - 0.018, tall), Vector2(radius - 0.018, tall - 0.3), Vector2(0, tall - 0.3)]))
	else:
		p.append_array(PackedVector2Array([Vector2(radius - 0.02, tall), Vector2(radius - 0.02, tall - 0.02), Vector2(0, tall - 0.02)]))
	_put(into, MeshKit.lathe(p, 28), material)


static func pine(into: Node3D) -> void:
	if _pine_look == null:
		var image: Image = Image.create(128, 256, true, Image.FORMAT_RGBA8)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 9
		for y: int in 256:
			var down: float = y / 255.0
			var tier: float = fmod(down * 11.0, 1.0)
			var wide: float = (6.0 + down * 54.0) * (0.45 + 0.55 * tier)
			for x: int in 128:
				var off: float = absf(x - 64.0)
				var trunk: bool = off < 1.0 + down * 2.0
				var needle: bool = down < 0.93 and off < wide * rng.randf_range(0.55, 1.05)
				var tone: float = 0.045 + 0.05 * rng.randf() + (0.14 if tier < 0.22 and rng.randf() < 0.6 else 0.0)
				image.set_pixel(x, y, Color(tone * 0.8, tone, tone * 0.95, 1.0 if trunk or needle else 0.0))
		image.generate_mipmaps()
		_pine_look = StandardMaterial3D.new()
		_pine_look.albedo_texture = ImageTexture.create_from_image(image)
		_pine_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_pine_look.alpha_scissor_threshold = 0.45
		_pine_look.cull_mode = BaseMaterial3D.CULL_DISABLED
		_pine_look.roughness = 0.95
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(4.2, 7.6)
	card.center_offset = Vector3(0, 3.8, 0)
	for i: int in 3:
		_put(into, card, _pine_look, Vector3.ZERO, Vector3(0, PI * i / 3.0, 0))


static func bus(into: Node3D) -> void:
	var paint: Material = PBRMaterialLibrary.worn(Color("a8761d"), 0.42, 0.1)
	var dark: Material = PBRMaterialLibrary.worn(Color("15181b"), 0.5)
	var glass: Material = PBRMaterialLibrary.worn(Color("10151a"), 0.05)
	_box(into, Vector3(-4.85, 0.55, -1.2), Vector3(3.7, 2.85, 1.2), paint, 0.16)
	_box(into, Vector3(3.4, 0.55, -1.05), Vector3(4.9, 1.65, 1.05), paint, 0.18)
	_box(into, Vector3(-4.6, 2.8, -1.02), Vector3(3.4, 2.98, 1.02), PBRMaterialLibrary.worn(Color("c9c4b4"), 0.5), 0.08)
	for side: float in [-1.0, 1.0]:
		for i: int in 9:
			_box(into, Vector3(-4.5 + i * 0.86, 1.72, side * 1.19), Vector3(-3.78 + i * 0.86, 2.42, side * 1.215), glass, 0.01)
		for y: float in [0.95, 1.35, 1.6]:
			_box(into, Vector3(-4.8, y, side * 1.19), Vector3(3.6, y + 0.05, side * 1.225), dark, 0.01)
		var number: Label3D = Label3D.new()
		number.text = "17   COAL CREEK TRANSIT"
		number.font_size = 72
		number.pixel_size = 0.0034
		number.modulate = Color("14171a")
		number.outline_size = 0
		number.shaded = true
		number.double_sided = false
		number.position = Vector3(-0.6, 1.17, side * 1.232)
		number.rotation.y = 0.0 if side > 0.0 else PI
		into.add_child(number)
	_box(into, Vector3(3.68, 1.75, -1.0), Vector3(3.72, 2.6, 1.0), glass, 0.01)
	_box(into, Vector3(4.88, 0.6, -0.95), Vector3(5.0, 0.8, 0.95), dark, 0.04)
	# The back: an emergency door with its window, and four lamps.
	_box(into, Vector3(-4.88, 0.75, -0.42), Vector3(-4.84, 2.6, 0.42), PBRMaterialLibrary.worn(Color("946616"), 0.45, 0.1), 0.03)
	for pane: Array in [[-0.34, 0.34], [-1.0, -0.5], [0.5, 1.0]]:
		_box(into, Vector3(-4.91, 1.75, pane[0]), Vector3(-4.85, 2.4, pane[1]), glass, 0.02)
	_box(into, Vector3(-4.98, 0.55, -1.12), Vector3(-4.84, 0.75, 1.12), dark, 0.04)
	for z: float in [-1.0, 1.0]:
		for y: float in [1.2, 2.55]:
			_put(into, MeshKit.bar(Vector3(-4.9, y, z), Vector3(-4.84, y, z), 0.07), PBRMaterialLibrary.worn(Color("5a0f0c"), 0.15))
	for z: float in [-0.8, 0.8]:
		_put(into, MeshKit.bar(Vector3(4.86, 1.15, z), Vector3(4.92, 1.15, z), 0.12), PBRMaterialLibrary.glow(Color("ffd9a0"), 0.7))
	for x: float in [-3.1, 3.55]:
		for z: float in [-1.02, 1.02]:
			_wheel(into, Vector3(x, 0.5, z), 0.5, 0.3)


static func sedan(into: Node3D, color: Color) -> void:
	var paint: Material = PBRMaterialLibrary.worn(color, 0.22, 0.45)
	var glass: Material = PBRMaterialLibrary.worn(Color("0c1013"), 0.04)
	var chrome: Material = PBRMaterialLibrary.worn(Color("8d9196"), 0.2, 0.9)
	# Cut from a side view, so it has a hood, a rake and a trunk. (z here becomes the car's length.)
	var side_view: PackedVector2Array = PackedVector2Array([
		Vector2(-2.2, 0.35), Vector2(-2.24, 0.72), Vector2(-2.1, 0.93), Vector2(-1.35, 0.98), Vector2(0.95, 0.95), Vector2(1.95, 0.82), Vector2(2.2, 0.68), Vector2(2.22, 0.36), Vector2(1.9, 0.27), Vector2(-1.9, 0.27)])
	var cabin: PackedVector2Array = PackedVector2Array([Vector2(-1.45, 0.95), Vector2(-0.85, 1.38), Vector2(-0.5, 1.43), Vector2(0.25, 1.42), Vector2(1.05, 0.93)])
	var along: Vector3 = Vector3(0, PI * 0.5, 0)
	_put(into, MeshKit.cutout(side_view, 1.74), paint, Vector3.ZERO, along)
	_put(into, MeshKit.cutout(cabin, 1.36), glass, Vector3.ZERO, along)
	_box(into, Vector3(-0.82, 1.4, -0.66), Vector3(0.24, 1.46, 0.66), paint, 0.03)
	for z: float in [-0.69, 0.69]:
		_put(into, MeshKit.bar(Vector3(-1.44, 0.96, z), Vector3(-0.82, 1.42, z), 0.03, 6), paint)
		_put(into, MeshKit.bar(Vector3(1.04, 0.95, z), Vector3(0.24, 1.43, z), 0.03, 6), paint)
		_put(into, MeshKit.bar(Vector3(-0.3, 0.96, z), Vector3(-0.3, 1.43, z), 0.03, 6), paint)
	for z: float in [-0.875, 0.875]:
		_box(into, Vector3(-2.0, 0.6, z - 0.012), Vector3(2.0, 0.64, z + 0.012), chrome, 0.005)
	for x: float in [-2.27, 2.25]:
		_box(into, Vector3(x - 0.05, 0.36, -0.84), Vector3(x + 0.05, 0.52, 0.84), chrome, 0.04)
	for z: float in [-0.62, 0.62]:
		_box(into, Vector3(-2.26, 0.66, z - 0.18), Vector3(-2.2, 0.8, z + 0.18), PBRMaterialLibrary.worn(Color("5a0f0c"), 0.15), 0.02)
		_box(into, Vector3(2.14, 0.6, z - 0.17), Vector3(2.23, 0.72, z + 0.17), PBRMaterialLibrary.worn(Color("c8ccd0"), 0.08), 0.02)
	for x: float in [-1.35, 1.4]:
		for z: float in [-0.8, 0.8]:
			_wheel(into, Vector3(x, 0.32, z), 0.32, 0.2)


static func _wheel(into: Node3D, at: Vector3, radius: float, wide: float) -> void:
	var tread: PackedVector2Array = PackedVector2Array([
		Vector2(0, -wide * 0.42), Vector2(radius * 0.55, -wide * 0.42), Vector2(radius * 0.62, -wide * 0.5), Vector2(radius * 0.92, -wide * 0.5), Vector2(radius, -wide * 0.36),
		Vector2(radius, wide * 0.36), Vector2(radius * 0.92, wide * 0.5), Vector2(radius * 0.62, wide * 0.5), Vector2(radius * 0.55, wide * 0.42), Vector2(0, wide * 0.42)])
	_put(into, MeshKit.lathe(tread, 26), PBRMaterialLibrary.worn(Color("131416"), 0.85), at, Vector3(PI * 0.5, 0, 0))
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, -wide * 0.47), Vector2(radius * 0.5, -wide * 0.44), Vector2(radius * 0.5, wide * 0.44), Vector2(0, wide * 0.47)]), 20), PBRMaterialLibrary.worn(Color("6d7176"), 0.3, 0.8), at, Vector3(PI * 0.5, 0, 0))


static func tire(into: Node3D) -> void:
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.17
	ring.outer_radius = 0.33
	ring.rings = 28
	_put(into, ring, PBRMaterialLibrary.plain(Color("151618"), 0.9), Vector3(0, 0.1, 0)).scale.y = 1.25


static func bench(into: Node3D) -> void:
	var wood: Material = PBRMaterialLibrary.material("wood", Color("b9a184"))
	var iron: Material = PBRMaterialLibrary.material("metal")
	for z: float in [-0.17, -0.02, 0.13]:
		_box(into, Vector3(-1.05, 0.41, z - 0.06), Vector3(1.05, 0.45, z + 0.06), wood, 0.012)
	for y: float in [0.62, 0.78]:
		_box(into, Vector3(-1.05, y, -0.25), Vector3(1.05, y + 0.11, -0.22), wood, 0.012)
	for x: float in [-0.85, 0.85]:
		_put(into, MeshKit.bar(Vector3(x, 0, -0.2), Vector3(x, 0.92, -0.26), 0.025), iron)
		_put(into, MeshKit.bar(Vector3(x, 0, 0.16), Vector3(x, 0.42, 0.14), 0.025), iron)
		_put(into, MeshKit.bar(Vector3(x, 0.39, -0.22), Vector3(x, 0.39, 0.18), 0.02), iron)


static func payphone(into: Node3D) -> void:
	var steel: Material = PBRMaterialLibrary.material("metal", Color("c0c4c8"))
	var black: Material = PBRMaterialLibrary.worn(Color("0f1012"), 0.35)
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.17, 0.03), Vector2(0.05, 0.06), Vector2(0.05, 1.0), Vector2(0, 1.0)]), 20), steel)
	_box(into, Vector3(-0.27, 0.92, -0.18), Vector3(0.27, 1.62, 0.02), steel, 0.04)
	for x: float in [-0.28, 0.25]:
		_box(into, Vector3(x, 0.9, -0.18), Vector3(x + 0.03, 1.66, 0.3), PBRMaterialLibrary.worn(Color("2b4a66"), 0.4), 0.012)
	_box(into, Vector3(-0.28, 1.62, -0.18), Vector3(0.28, 1.72, 0.3), PBRMaterialLibrary.glow(Color("8fb4d8"), 0.5), 0.02)
	_box(into, Vector3(-0.13, 1.0, 0.0), Vector3(0.17, 1.5, 0.08), black, 0.02)
	_put(into, MeshKit.bar(Vector3(-0.19, 1.12, 0.08), Vector3(-0.19, 1.4, 0.08), 0.022), black)
	for y: float in [1.12, 1.4]:
		_put(into, MeshKit.bar(Vector3(-0.19, y, 0.05), Vector3(-0.19, y, 0.12), 0.034), black)
	for i: int in 12:
		_box(into, Vector3(-0.04 + (i % 3) * 0.055, 1.18 + (i / 3) * 0.05, 0.075), Vector3(-0.002 + (i % 3) * 0.055, 1.215 + (i / 3) * 0.05, 0.09), steel, 0.004)


static func trash_drum(into: Node3D) -> void:
	_drum(into, 0.28, 0.86, PBRMaterialLibrary.material("rust", Color("8fa08c")), true)


static func dumpster(into: Node3D) -> void:
	var skin: Material = PBRMaterialLibrary.material("rust", Color("6f8a72"))
	for side: float in [-1.0, 1.0]:
		_box(into, Vector3(side * 0.95 - 0.03, 0.1, -1.3), Vector3(side * 0.95 + 0.03, 1.25, 1.3), skin)
		_box(into, Vector3(-0.95, 0.1, side * 1.27 - 0.03), Vector3(0.95, 1.25, side * 1.27 + 0.03), skin)
		for z: float in [-0.8, 0.0, 0.8]:
			_box(into, Vector3(side * 1.0 - 0.03, 0.15, z - 0.05), Vector3(side * 1.0 + 0.03, 1.2, z + 0.05), skin)
	_box(into, Vector3(-0.95, 0.1, -1.3), Vector3(0.95, 0.2, 1.3), skin)
	_box(into, Vector3(-1.02, 1.2, -1.36), Vector3(-0.92, 1.3, 1.36), skin)
	_box(into, Vector3(0.92, 1.2, -1.36), Vector3(1.02, 1.3, 1.36), skin)
	# The lid, thrown back against the wall, and what is in there.
	_put(into, MeshKit.box(Vector3(0.05, 1.0, 2.5), 0.02), PBRMaterialLibrary.worn(Color("1c2220"), 0.6), Vector3(1.0, 1.75, 0), Vector3(0, 0, -0.06))
	_put(into, MeshKit.mound(0.85, 1.15, 0.22, 21), PBRMaterialLibrary.worn(Color("17181b"), 0.35), Vector3(0, 0.24, 0))
	for x: float in [-0.7, 0.7]:
		for z: float in [-1.0, 1.0]:
			_put(into, MeshKit.bar(Vector3(x - 0.03, 0.06, z), Vector3(x + 0.03, 0.06, z), 0.06), PBRMaterialLibrary.worn(Color("111214"), 0.8))


static func trash_bag(into: Node3D) -> void:
	_put(into, MeshKit.mound(0.27, 0.24, 0.5, 31), PBRMaterialLibrary.worn(Color("101113"), 0.3))


static func covered_car(into: Node3D) -> void:
	sedan(into, Color("4d4f45"))


static func wall_lamp(into: Node3D) -> void:
	var iron: Material = PBRMaterialLibrary.material("metal")
	_put(into, MeshKit.bar(Vector3.ZERO, Vector3(0, 0.05, 0.3), 0.018, 8), iron)
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.2, 0), Vector2(0.17, 0.05), Vector2(0.05, 0.12), Vector2(0, 0.12)]), 22), iron, Vector3(0, 0.0, 0.32))


static func crate(whole: Node3D) -> void:
	var into: Node3D = Node3D.new()
	into.scale = Vector3(0.6, 0.5, 1.25)
	whole.add_child(into)
	var wood: Material = PBRMaterialLibrary.material("wood")
	var pale: Material = PBRMaterialLibrary.material("wood", Color("c9b394"))
	_box(into, Vector3(-0.47, 0.03, -0.47), Vector3(0.47, 0.97, 0.47), wood)
	for a: float in [-0.46, 0.46]:
		for b: float in [-0.46, 0.46]:
			_box(into, Vector3(a - 0.05, 0, b - 0.05), Vector3(a + 0.05, 1.0, b + 0.05), pale)
		for y: float in [0.04, 0.92]:
			_box(into, Vector3(-0.46, y, a - 0.035), Vector3(0.46, y + 0.07, a + 0.035), pale)
			_box(into, Vector3(a - 0.035, y, -0.46), Vector3(a + 0.035, y + 0.07, 0.46), pale)


static func street_lamp(into: Node3D) -> void:
	var iron: Material = PBRMaterialLibrary.material("metal", Color("7f8a86"))
	_put(into, MeshKit.lathe(PackedVector2Array([
		Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0.13, 0.2), Vector2(0.13, 0.55), Vector2(0.15, 0.6), Vector2(0.08, 0.72), Vector2(0.055, 4.9), Vector2(0.08, 4.95), Vector2(0.05, 5.05), Vector2(0, 5.12)]), 18), iron)
	var last: Vector3 = Vector3(0, 4.9, 0)
	for i: int in range(1, 9):
		var turn: float = PI * 0.5 * i / 8.0
		var at: Vector3 = Vector3(0, 4.9 + sin(turn) * 0.5, (1.0 - cos(turn)) * 1.15)
		_put(into, MeshKit.bar(last, at, 0.034, 10), iron)
		last = at
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.24, 0), Vector2(0.21, 0.07), Vector2(0.1, 0.17), Vector2(0.05, 0.24), Vector2(0, 0.24)]), 20), iron, Vector3(0, 5.2, 1.2))
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, -0.07), Vector2(0.12, -0.05), Vector2(0.19, 0.0), Vector2(0.19, 0.03)]), 20), PBRMaterialLibrary.glow(Color("ffb45e"), 5.0), Vector3(0, 5.2, 1.2))


static func burn_barrel(into: Node3D) -> void:
	_drum(into, 0.29, 0.9, PBRMaterialLibrary.material("rust"), true)
	_put(into, MeshKit.mound(0.27, 0.27, 0.1, 5), PBRMaterialLibrary.glow(Color("ff5a14"), 2.6), Vector3(0, 0.66, 0))
	for i: int in 9:
		var turn: float = TAU * i / 9.0
		_put(into, MeshKit.bar(Vector3(cos(turn) * 0.28, 0.26, sin(turn) * 0.28), Vector3(cos(turn) * 0.297, 0.26, sin(turn) * 0.297), 0.022, 8), PBRMaterialLibrary.glow(Color("ff7a22"), 3.5))


static func oil_drum_table(into: Node3D) -> void:
	_drum(into, 0.29, 0.88, PBRMaterialLibrary.material("rust", Color("8a9ab0")), false)
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0.88), Vector2(0.44, 0.88), Vector2(0.45, 0.895), Vector2(0.45, 0.935), Vector2(0.44, 0.95), Vector2(0, 0.95)]), 40), PBRMaterialLibrary.material("wood", Color("d0a878")))


static func shot_cup(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([
		Vector2(0.036, 0), Vector2(0.041, 0.0), Vector2(0.042, 0.006), Vector2(0.039, 0.012), Vector2(0.031, 0.078), Vector2(0.027, 0.085), Vector2(0, 0.086)]), 28), PBRMaterialLibrary.plain(Color("b98a45"), 0.24, 0.92))


static func machinist_bench(into: Node3D) -> void:
	var wood: Material = PBRMaterialLibrary.material("wood", Color("c0a080"))
	var iron: Material = PBRMaterialLibrary.material("metal")
	var green: Material = PBRMaterialLibrary.worn(Color("2f4a3f"), 0.4, 0.3)
	_box(into, Vector3(-1.2, 0.84, -0.38), Vector3(1.2, 0.92, 0.38), wood)
	_box(into, Vector3(-1.15, 0.22, -0.34), Vector3(1.15, 0.27, 0.34), wood)
	for x: float in [-1.1, 1.1]:
		for z: float in [-0.3, 0.3]:
			_box(into, Vector3(x - 0.05, 0, z - 0.05), Vector3(x + 0.05, 0.84, z + 0.05), iron)
	# The lathe: bed, headstock, chuck, tailstock.
	_box(into, Vector3(-1.05, 0.92, -0.26), Vector3(0.15, 1.02, -0.02), green)
	_box(into, Vector3(-1.05, 1.02, -0.28), Vector3(-0.72, 1.32, 0.0), green, 0.05)
	_put(into, MeshKit.bar(Vector3(-0.72, 1.18, -0.14), Vector3(-0.64, 1.18, -0.14), 0.09), iron)
	_put(into, MeshKit.bar(Vector3(-0.64, 1.18, -0.14), Vector3(-0.1, 1.18, -0.14), 0.02), PBRMaterialLibrary.worn(Color("a9adb2"), 0.2, 0.95))
	_box(into, Vector3(-0.1, 1.02, -0.24), Vector3(0.08, 1.26, -0.04), green, 0.04)
	# The vise, and a pegboard with everything where it should be.
	_box(into, Vector3(0.62, 0.92, 0.1), Vector3(0.84, 1.06, 0.34), iron, 0.03)
	_put(into, MeshKit.bar(Vector3(0.73, 1.0, 0.34), Vector3(0.73, 1.0, 0.5), 0.018), iron)
	_put(into, MeshKit.bar(Vector3(0.6, 1.0, 0.48), Vector3(0.86, 1.0, 0.48), 0.01), iron)
	_box(into, Vector3(-1.2, 1.35, -0.42), Vector3(1.2, 2.1, -0.39), wood, 0.005)
	for i: int in 11:
		var x: float = -1.05 + i * 0.21
		var long: float = 0.2 + (hash(i * 5) % 20) / 100.0
		_put(into, MeshKit.bar(Vector3(x, 1.98 - long, -0.37), Vector3(x, 1.98, -0.37), 0.012, 8), iron)
		_box(into, Vector3(x - 0.03, 1.9, -0.385), Vector3(x + 0.03, 1.98, -0.355), iron if i % 2 == 0 else wood, 0.008)


static func cassette(into: Node3D) -> void:
	var shell: Material = PBRMaterialLibrary.worn(Color("26282c"), 0.35)
	_box(into, Vector3(-0.075, 0, -0.05), Vector3(0.075, 0.022, 0.05), shell, 0.005)
	_box(into, Vector3(-0.06, 0.0215, -0.036), Vector3(0.06, 0.0235, 0.012), PBRMaterialLibrary.worn(Color("c9bfa4"), 0.8), 0.001)
	for x: float in [-0.03, 0.03]:
		var reel: MeshInstance3D = _put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.007, 0.0), Vector2(0.012, 0.0), Vector2(0.012, 0.004), Vector2(0.007, 0.004)]), 6), PBRMaterialLibrary.worn(Color("e8e4d8"), 0.5), Vector3(x, 0.0222, -0.008))
		reel.name = "Reel"


static func brass_scrip(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([
		Vector2(0.007, 0), Vector2(0.03, 0), Vector2(0.032, 0.001), Vector2(0.032, 0.0035), Vector2(0.03, 0.0045), Vector2(0.026, 0.0045), Vector2(0.025, 0.0035),
		Vector2(0.012, 0.0035), Vector2(0.011, 0.0045), Vector2(0.007, 0.0045), Vector2(0.007, 0)]), 28), PBRMaterialLibrary.plain(Color("c08e3a"), 0.26, 0.95))


# ---------------------------------------------------------------- his things
static func revolver_v1(into: Node3D) -> void:
	_revolver(into, 1)


static func revolver_v2(into: Node3D) -> void:
	if not _built_on_his(into, 2):
		_revolver(into, 2)


static func revolver_v3(into: Node3D) -> void:
	if not _built_on_his(into, 3):
		_revolver(into, 3)


## V2 and V3 are the gun he already had, with work done to it. When there is a model of that gun, the work goes on the model.
static func _built_on_his(into: Node3D, version: int) -> bool:
	if AssetManifest.find_model(AssetManifest.PROPS, "revolver_v1").is_empty():
		return false
	var gun: Node3D = PropLoader.spawn("revolver_v1", into, nothing)
	var front: float = PropLoader.bounds_of(gun).position.z
	var bore: float = 0.061
	var steel: Material = PBRMaterialLibrary.material("gunsteel", Color("4a525c"))
	var bright: Material = PBRMaterialLibrary.material("gunsteel")
	var hole: Material = PBRMaterialLibrary.plain(Color("050505"), 1.0)
	var muzzle: float = front - 0.045
	# V2: a sleeve pinned over the barrel, eight flats, a compensator and a heavier lug under it.
	_put(into, MeshKit.bar(Vector3(0, bore, front + 0.078), Vector3(0, bore, muzzle), 0.0145, 8), steel)
	_put(into, MeshKit.bar(Vector3(0, bore, front + 0.012), Vector3(0, bore, front - 0.002), 0.0168, 24), bright)
	_put(into, MeshKit.bar(Vector3(0, bore, muzzle - 0.0002), Vector3(0, bore, muzzle - 0.0006), 0.0062, 14), hole)
	_box(into, Vector3(-0.0065, bore - 0.03, front - 0.03), Vector3(0.0065, bore - 0.008, front + 0.075), steel, 0.003)
	_box(into, Vector3(-0.005, bore + 0.0125, muzzle + 0.006), Vector3(0.005, bore + 0.0185, front + 0.075), steel, 0.001)
	for i: int in 3:
		_box(into, Vector3(-0.0135, bore + 0.002, muzzle + 0.008 + i * 0.011), Vector3(0.0135, bore + 0.007, muzzle + 0.013 + i * 0.011), hole, 0.0005)
	_put(into, MeshKit.cutout(PackedVector2Array([Vector2(muzzle + 0.004, bore + 0.018), Vector2(muzzle + 0.01, bore + 0.031), Vector2(muzzle + 0.026, bore + 0.018)]), 0.003), PBRMaterialLibrary.worn(Color("a33a24"), 0.5, 0.0, 0.05))
	if version == 3:
		_suppressor(into, Vector3(0, bore, muzzle))
	return true


## V3: a bright thread at the muzzle, a knurled collar, and a matte black can screwed on in front of it. `muzzle` is the end of the barrel under it.
static func _suppressor(into: Node3D, muzzle: Vector3) -> void:
	var black: Material = PBRMaterialLibrary.worn(Color("101112"), 0.62, 0.25, 0.09)
	var steel: Material = PBRMaterialLibrary.material("gunsteel", Color("4a525c"))
	var along: Callable = func(z: float) -> Vector3: return muzzle + Vector3(0, 0, z)
	_put(into, MeshKit.bar(along.call(0.002), along.call(-0.009), 0.0098, 24), PBRMaterialLibrary.material("gunsteel"))
	for i: int in 3:
		_put(into, MeshKit.bar(along.call(-0.0012 - i * 0.0026), along.call(-0.0024 - i * 0.0026), 0.0106, 24), steel)
	# The collar, cut so that cold fingers can turn it.
	_put(into, MeshKit.bar(along.call(-0.008), along.call(-0.024), 0.0172, 32), black)
	for i: int in 20:
		var turn: float = TAU * i / 20.0
		var rim: Vector3 = Vector3(cos(turn), sin(turn), 0.0) * 0.0172
		_put(into, MeshKit.bar(along.call(-0.01) + rim, along.call(-0.022) + rim, 0.0009, 6), black)
	# The can, with its shoulders eased, and a face with one hole in it.
	_put(into, MeshKit.lathe(PackedVector2Array([
		Vector2(0, 0), Vector2(0.0175, 0), Vector2(0.0192, 0.002), Vector2(0.0192, 0.138), Vector2(0.0192, 0.138), Vector2(0.0186, 0.139), Vector2(0.0186, 0.141), Vector2(0.0192, 0.142),
		Vector2(0.0192, 0.15), Vector2(0.0174, 0.153), Vector2(0.0085, 0.153), Vector2(0.0066, 0.15)]), 36), black, along.call(-0.024), Vector3(-PI * 0.5, 0, 0))
	_put(into, MeshKit.bar(along.call(-0.1735), along.call(-0.1745), 0.0068, 18), PBRMaterialLibrary.plain(Color("020202"), 1.0))


static func _revolver(into: Node3D, version: int) -> void:
	var blued: Material = PBRMaterialLibrary.material("gunsteel", Color("4a525c") if version == 1 else Color("3a4048"))
	var bright: Material = PBRMaterialLibrary.material("gunsteel")
	var barrel: float = 0.10 if version == 1 else 0.17
	# (z, y): the muzzle is toward -Z.
	_put(into, MeshKit.cutout(PackedVector2Array([
		Vector2(0.035, 0.03), Vector2(0.05, 0.075), Vector2(0.03, 0.1), Vector2(-0.062, 0.1), Vector2(-0.066, 0.04), Vector2(-0.05, 0.028), Vector2(0.0, 0.026)]), 0.018), blued)
	_put(into, MeshKit.bar(Vector3(0, 0.066, -0.054), Vector3(0, 0.066, -0.002), 0.0215, 24), blued)
	for i: int in 6:
		var turn: float = TAU * (i + 0.5) / 6.0
		_put(into, MeshKit.bar(Vector3(cos(turn) * 0.021, 0.066 + sin(turn) * 0.021, -0.056), Vector3(cos(turn) * 0.021, 0.066 + sin(turn) * 0.021, -0.022), 0.0042, 8), bright)
	_put(into, MeshKit.bar(Vector3(0, 0.078, -0.062), Vector3(0, 0.078, -0.062 - barrel), 0.0095 if version == 1 else 0.012, 18), blued)
	_put(into, MeshKit.bar(Vector3(0, 0.078, -0.0622 - barrel), Vector3(0, 0.078, -0.0626 - barrel), 0.006, 12), PBRMaterialLibrary.plain(Color.BLACK, 1.0))
	_put(into, MeshKit.bar(Vector3(0, 0.056, -0.062), Vector3(0, 0.056, -0.062 - barrel * 0.72), 0.0045, 10), bright)
	# Hammer, trigger, guard.
	_put(into, MeshKit.cutout(PackedVector2Array([Vector2(0.026, 0.09), Vector2(0.05, 0.118), Vector2(0.06, 0.114), Vector2(0.042, 0.085)]), 0.008), bright)
	_put(into, MeshKit.cutout(PackedVector2Array([Vector2(-0.012, 0.028), Vector2(-0.018, 0.012), Vector2(-0.013, 0.002), Vector2(-0.009, 0.014), Vector2(-0.003, 0.028)]), 0.006), bright)
	var last: Vector3 = Vector3(0, 0.03, -0.045)
	for i: int in range(1, 11):
		var turn: float = PI * i / 10.0
		var at: Vector3 = Vector3(0, 0.03 - sin(turn) * 0.038, -0.016 - cos(turn) * 0.029)
		_put(into, MeshKit.bar(last, at, 0.0032, 8), blued)
		last = at
	var grip: PackedVector2Array = PackedVector2Array([
		Vector2(0.016, 0.035), Vector2(0.046, 0.072), Vector2(0.056, 0.05), Vector2(0.066, 0.0), Vector2(0.078, -0.05), Vector2(0.066, -0.062), Vector2(0.038, -0.056), Vector2(0.034, -0.015)])
	_put(into, MeshKit.cutout(grip, 0.027), PBRMaterialLibrary.material("walnut"))
	if version == 1:
		_box(into, Vector3(-0.0015, 0.086, -0.158), Vector3(0.0015, 0.097, -0.146), blued, 0.0005)
		return
	if version == 3:
		_suppressor(into, Vector3(0, 0.078, -0.062 - barrel))
	# V2: a ventilated rib, a tall front sight, and his mother's tape still on the grip.
	_box(into, Vector3(-0.005, 0.094, -0.228), Vector3(0.005, 0.099, -0.05), blued, 0.001)
	for i: int in 5:
		_box(into, Vector3(-0.004, 0.087, -0.215 + i * 0.033), Vector3(0.004, 0.095, -0.205 + i * 0.033), blued, 0.001)
	_put(into, MeshKit.cutout(PackedVector2Array([Vector2(-0.228, 0.098), Vector2(-0.222, 0.112), Vector2(-0.206, 0.098)]), 0.003), PBRMaterialLibrary.plain(Color("a33a24"), 0.5))
	_box(into, Vector3(-0.006, 0.042, -0.2), Vector3(0.006, 0.062, -0.066), blued, 0.003)
	for i: int in 5:
		_put(into, MeshKit.box(Vector3(0.0292, 0.0132, 0.045), 0.002), PBRMaterialLibrary.worn(Color("8c7a5e"), 0.75, 0.0, 0.05), Vector3(0, 0.012 - i * 0.0135, 0.049 + i * 0.0035), Vector3(0.22, 0, 0))


static func lamp_v1(into: Node3D) -> void:
	_lamp(into, 1)


static func lamp_v2(into: Node3D) -> void:
	_lamp(into, 2)


static func _lamp(into: Node3D, version: int) -> void:
	var body: Material = PBRMaterialLibrary.material("gunsteel", Color("4c4f54"))
	var lying: Vector3 = Vector3(-PI * 0.5, 0, 0)
	var wide: float = 0.024 if version == 1 else 0.038
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, -0.09), Vector2(0.015, -0.09), Vector2(0.016, -0.08), Vector2(0.016, 0.05), Vector2(wide, 0.075), Vector2(wide, 0.105), Vector2(wide - 0.004, 0.105), Vector2(wide - 0.006, 0.098)]), 26), body, Vector3.ZERO, lying)
	var light: Color = Color("ffe0a8") if version == 1 else Color("8f78ff")
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(wide - 0.004, 0.097), Vector2(0, 0.1)]), 26), PBRMaterialLibrary.glow(light, 2.0), Vector3.ZERO, lying)
	for i: int in 7:
		_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.0165, -0.06 + i * 0.013), Vector2(0.0178, -0.056 + i * 0.013), Vector2(0.0165, -0.052 + i * 0.013)]), 20), body, Vector3.ZERO, lying)
	if version == 2:
		var copper: Material = PBRMaterialLibrary.material("gunsteel", Color("d08050"))
		_box(into, Vector3(-0.02, 0.014, -0.03), Vector3(0.02, 0.046, 0.05), PBRMaterialLibrary.plain(Color("17191c"), 0.4), 0.004)
		for i: int in 8:
			_box(into, Vector3(-0.022, 0.018, -0.024 + i * 0.009), Vector3(0.022, 0.049, -0.019 + i * 0.009), copper, 0.002)
		_put(into, MeshKit.bar(Vector3(0.018, 0.04, -0.03), Vector3(0.026, 0.01, -0.075), 0.0025, 8), PBRMaterialLibrary.plain(Color("a33a24"), 0.5))


static func howard_boot(into: Node3D) -> void:
	var leather: Material = PBRMaterialLibrary.worn(Color("15130f"), 0.2)
	_put(into, MeshKit.cutout(PackedVector2Array([
		Vector2(0.1, 0.018), Vector2(0.105, 0.08), Vector2(0.085, 0.13), Vector2(0.0, 0.14), Vector2(-0.04, 0.105), Vector2(-0.12, 0.075), Vector2(-0.18, 0.06), Vector2(-0.205, 0.035), Vector2(-0.2, 0.018)]), 0.085), leather)
	_put(into, MeshKit.cutout(PackedVector2Array([Vector2(0.108, 0.0), Vector2(0.108, 0.02), Vector2(-0.212, 0.02), Vector2(-0.2, 0.004), Vector2(-0.06, 0.004), Vector2(0.02, 0.012), Vector2(0.03, 0.0)]), 0.096), PBRMaterialLibrary.worn(Color("2a1f14"), 0.7))
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.05, 0.105), Vector2(0.07, 0.115), Vector2(0.066, 0.2), Vector2(0.069, 0.27), Vector2(0, 0.27)]), 24), PBRMaterialLibrary.worn(Color("33302b"), 0.95), Vector3(0, 0, 0.045))
	for i: int in 4:
		_box(into, Vector3(-0.03, 0.112 + i * 0.008, -0.05 + i * 0.016), Vector3(0.03, 0.118 + i * 0.008, -0.045 + i * 0.016), PBRMaterialLibrary.worn(Color("0a0908"), 0.8), 0.001)
