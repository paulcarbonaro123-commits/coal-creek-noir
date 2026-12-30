class_name VisionSet
extends RefCounted
## What a vision builds round the edges of the street: nothing anybody can touch, and gone again with it.


## Number Nine, as it is in somebody's dream of it: the breaker, its stacks and its headframe, and a viaduct going past behind on legs. About ninety meters to the top, and a hundred and fifty across.
static func colossus() -> Node3D:
	var out: Node3D = Node3D.new()
	out.name = "Colossus"
	var batch: StaticBatch = StaticBatch.new()
	out.add_child(batch)
	var iron: Material = PBRMaterialLibrary.worn(Color("2c2e31"), 0.9, 0.0, 6.0)
	var stone: Material = PBRMaterialLibrary.worn(Color("3a3835"), 0.95, 0.0, 6.0)
	# The breaker goes up in steps, each one set back, with a long roof falling the other way.
	var y: float = -4.0
	for tier: Array in [[30.0, 22.0, 26.0], [25.0, 20.0, 18.0], [19.0, 16.0, 15.0], [12.0, 12.0, 13.0]]:
		batch.box(Vector3(-tier[0] * 0.5 - 6.0, y, -tier[1]), Vector3(tier[0] * 0.5 - 6.0, y + float(tier[2]), 0.0), iron, 0.3)
		# Ribs, so that it's something somebody built.
		var x: float = -float(tier[0]) * 0.5 - 5.0
		while x < float(tier[0]) * 0.5 - 6.0:
			batch.box(Vector3(x, y, -0.2), Vector3(x + 0.7, y + float(tier[2]), 0.8), iron, 0.1)
			x += 3.4
		y += float(tier[2])
	batch.turned_box(Vector3(-24.0, 34.0, -8.0), Vector3(48.0, 5.0, 6.0), Vector3(0, 0, 0.72), iron, 0.2)
	for i: int in 4:
		var foot: Vector3 = Vector3(-15.0 - i * 6.5, -4.0, -8.0)
		batch.box(foot + Vector3(-0.6, 0, -2.4), foot + Vector3(0.6, 38.0 - i * 5.6, 2.4), iron, 0.1)
	for stack: Array in [[17.0, 84.0, 3.2], [25.0, 71.0, 2.7], [32.0, 77.0, 2.9]]:
		batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(stack[2], 0), Vector2(float(stack[2]) * 0.62, stack[1]), Vector2(float(stack[2]) * 0.8, float(stack[1]) + 1.5), Vector2(0, float(stack[1]) + 1.5)]), 14), stone, Transform3D(Basis.IDENTITY, Vector3(stack[0], -4.0, -14.0)))
	# The headframe, and its wheel, which hasn't gone round since 2004.
	var head: Vector3 = Vector3(-52.0, -4.0, -12.0)
	for side: float in [-1.0, 1.0]:
		batch.bar(head + Vector3(side * 5.0, 0, 3), head + Vector3(side * 2.0, 58, 0), 0.9, iron)
		batch.bar(head + Vector3(side * 5.0, 0, -3), head + Vector3(side * 2.0, 58, 0), 0.9, iron)
		batch.bar(head + Vector3(16, 0, side * 3.0), head + Vector3(0, 52, side), 0.7, iron)
	for i: int in 5:
		batch.bar(head + Vector3(-4.6 + i * 0.5, 9.0 + i * 10.0, 2), head + Vector3(4.6 - i * 0.5, 9.0 + i * 10.0, 2), 0.45, iron)
	for i: int in 24:
		var a: float = TAU * i / 24.0
		var b: float = TAU * (i + 1) / 24.0
		batch.bar(head + Vector3(cos(a) * 6.0, 60.0 + sin(a) * 6.0, 0), head + Vector3(cos(b) * 6.0, 60.0 + sin(b) * 6.0, 0), 0.5, iron)
		if i % 4 == 0:
			batch.bar(head + Vector3(0, 60, 0), head + Vector3(cos(a) * 6.0, 60.0 + sin(a) * 6.0, 0), 0.25, iron)
	# And behind it a railroad, a long way over everybody's head.
	for i: int in 9:
		var x: float = -84.0 + i * 21.0
		batch.box(Vector3(x - 2.6, -4.0, -36.0), Vector3(x + 2.6, 40.0, -29.0), stone, 0.3)
		batch.box(Vector3(x - 3.6, 36.0, -36.6), Vector3(x + 3.6, 40.0, -28.4), stone, 0.3)
		for k: int in 7:
			var turn: float = PI * (k + 0.5) / 7.0
			batch.turned_box(Vector3(x + 10.5 - cos(turn) * 8.6, 39.0 + sin(turn) * 8.0, -32.5), Vector3(4.2, 2.2, 7.0), Vector3(0, 0, PI * 0.5 - turn), stone, 0.2)
	batch.box(Vector3(-98, 47.0, -37.0), Vector3(98, 51.0, -28.0), stone, 0.3)
	batch.box(Vector3(-98, 51.0, -28.6), Vector3(98, 52.2, -28.0), stone, 0.1)
	batch.commit("colossus")
	# Pinpricks. Somebody's still paying for the bulbs.
	for lamp: Array in [[Vector3(17, 82.0, -10.6), "ff3a2a"], [Vector3(25, 69.0, -11.0), "ff3a2a"], [Vector3(32, 75.0, -11.0), "ff3a2a"], [Vector3(-52, 67.0, -11.0), "ff3a2a"], [Vector3(-9, 69.5, 1.0), "ffb050"], [Vector3(-2, 53.0, 1.2), "ffb050"],
			[Vector3(-16, 38.5, 1.2), "ffd9a0"], [Vector3(5, 21.0, 1.2), "ffd9a0"], [Vector3(-13, 20.0, 1.2), "ffd9a0"], [Vector3(-6, 30.0, 1.2), "ffb050"], [Vector3(-40, 52.8, -27.6), "bcd4ff"], [Vector3(44, 52.8, -27.6), "bcd4ff"]]:
		var bulb: MeshInstance3D = MeshKit.instance(MeshKit.box(Vector3.ONE * 0.55, 0.0), _pinprick(Color(str(lamp[1]))), lamp[0])
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(bulb)
	for node: Node in batch.get_children():
		if node is GeometryInstance3D:
			(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _pinprick(color: Color) -> StandardMaterial3D:
	var out: StandardMaterial3D = StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.albedo_color = Color(color.r * 5.0, color.g * 5.0, color.b * 5.0)
	out.disable_fog = true
	return out


## Roofs that come out too far over the road, one over another, and every wire in town between them.
static func eaves(length: float, across: float) -> Node3D:
	var out: Node3D = Node3D.new()
	out.name = "Eaves"
	var batch: StaticBatch = StaticBatch.new()
	out.add_child(batch)
	var slate: Material = PBRMaterialLibrary.material("shingle")
	var beam: Material = PBRMaterialLibrary.material("painted")
	var black: Material = PBRMaterialLibrary.plain(Color("0b0b0d"), 0.8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 29
	for side: float in [-1.0, 1.0]:
		var x: float = -length * 0.5
		while x < length * 0.5:
			var wide: float = rng.randf_range(3.2, 6.4)
			var high: float = rng.randf_range(5.7, 7.6)
			var out_by: float = rng.randf_range(1.7, 2.9)
			var middle: Vector3 = Vector3(x + wide * 0.5, high, side * (across * 0.5 - out_by * 0.5))
			batch.turned_box(middle, Vector3(wide, 0.16, out_by + 0.5), Vector3(side * 0.42, 0, rng.randf_range(-0.05, 0.05)), slate, 0.03)
			batch.turned_box(middle + Vector3(0, -0.5 * sin(0.42) * out_by - 0.1, -side * out_by * 0.5), Vector3(wide + 0.2, 0.18, 0.16), Vector3(0, 0, rng.randf_range(-0.04, 0.04)), beam, 0.02)
			for i: int in 2:
				var foot: Vector3 = Vector3(x + wide * (i + 0.5) / 2.0, high - 1.3, side * across * 0.5)
				batch.bar(foot, foot + Vector3(0, 0.95, -side * out_by * 0.66), 0.045, beam)
			x += wide * rng.randf_range(0.8, 1.05)
	for i: int in int(length * 0.9):
		var from: Vector3 = Vector3(rng.randf_range(-0.5, 0.5) * length, rng.randf_range(5.4, 8.4), -across * 0.5)
		var to: Vector3 = Vector3(from.x + rng.randf_range(-5.0, 5.0), rng.randf_range(5.4, 8.4), across * 0.5)
		var last: Vector3 = from
		var sag: float = rng.randf_range(0.3, 1.1)
		for k: int in range(1, 11):
			var t: float = k / 10.0
			var at: Vector3 = from.lerp(to, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
			batch.add(MeshKit.bar(last, at, 0.014, 5), black, Transform3D.IDENTITY)
			last = at
	batch.commit("eaves")
	return out


## A little warmth where somebody's standing.
static func pool(reach: float, much: float) -> Node3D:
	var out: OmniLight3D = OmniLight3D.new()
	out.name = "Pool"
	out.light_color = Color("ffb066")
	out.light_energy = 2.6 * much
	out.omni_range = reach
	out.omni_attenuation = 1.3
	out.light_volumetric_fog_energy = 0.4
	return out
