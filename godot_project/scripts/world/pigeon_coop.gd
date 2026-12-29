class_name PigeonCoop
extends Node3D
## A loft on the picture house roof: boards, wire, eleven pigeons. They nod, they coo, and if somebody runs at them or a gun goes off they're in the air for a few seconds and then back,
## as if it had been their idea. E scatters a crust. The node is on the roof in the middle, with the open side along +Z.

const BIRDS: int = 11
const SHY: float = 2.1
const UP_FOR: float = 3.2
const EATS: float = 14.0

var birds: Array[Node3D] = []
var flying: float = 0.0
var eating: float = 0.0

var _homes: Array[Vector3] = []
var _crumbs: Array[Vector3] = []
var _time: float = 0.0
var _coo: float = 2.0
var _dust: MeshInstance3D


func _ready() -> void:
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	var wood: Material = RoomKit.wood(Color("9a8468"))
	for x: float in [-1.25, 1.17]:
		for z: float in [-0.7, 0.62]:
			batch.block(Vector3(x, 0, z), Vector3(x + 0.08, 1.95, z + 0.08), wood, "wood", 0.006)
	batch.box(Vector3(-1.25, 0.32, -0.7), Vector3(1.25, 0.37, 0.7), wood, 0.004)
	for i: int in 9:
		batch.box(Vector3(-1.25, 0.4 + i * 0.17, -0.7), Vector3(1.25, 0.56 + i * 0.17, -0.675), wood, 0.004)
	batch.turned_box(Vector3(0, 2.03, 0), Vector3(2.8, 0.04, 1.75), Vector3(0.12, 0, 0), PBRMaterialLibrary.material("rust"), 0.006)
	for y: float in [0.8, 1.25]:
		batch.bar(Vector3(-1.2, y, -0.25), Vector3(1.2, y, -0.25), 0.018, wood)
	batch.solid(Vector3(-1.25, 0, -0.7), Vector3(1.25, 1.95, 0.55), "wood")
	for side: Array in [[Vector3(-1.21, 1.15, 0), PI * 0.5, 1.32], [Vector3(1.21, 1.15, 0), PI * 0.5, 1.32], [Vector3(0.62, 1.15, 0.66), 0.0, 1.16]]:
		var sheet: QuadMesh = QuadMesh.new()
		sheet.size = Vector2(side[2], 1.55)
		var mesh: MeshInstance3D = MeshKit.instance(sheet, StreetBuilder.chain_link(), side[0], Vector3(0, side[1], 0))
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.add_child(mesh)
	batch.commit("loft")
	RoomKit.words(self, "NO VACANCY", Vector3(-0.6, 1.8, 0.705), 0.0, 0.12, Color("c8bca0"))
	for i: int in BIRDS:
		var home: Vector3 = [Vector3(-1.0 + i * 0.42, 0.82, -0.25), Vector3(-1.0 + (i - 5) * 0.45, 1.27, -0.25), Vector3(-0.9 + (i - 8) * 0.6, 0.37, 0.25)][0 if i < 5 else (1 if i < 8 else 2)]
		var bird: Node3D = Node3D.new()
		_pigeon(bird, i)
		bird.position = home
		bird.rotation.y = randf_range(-0.7, 0.7)
		add_child(bird)
		birds.append(bird)
		_homes.append(home)
		_crumbs.append(Vector3(cos(i * 2.4), 0.0, sin(i * 2.4)) * (0.25 + 0.07 * i) + Vector3(-0.4, 0.012, 1.7))
	var crumbs: StaticBatch = StaticBatch.new()
	add_child(crumbs)
	for i: int in 26:
		crumbs.turned_box(Vector3(-0.4 + cos(i * 2.4) * 0.018 * i, 0.012, 1.7 + sin(i * 2.4) * 0.018 * i), Vector3(0.016, 0.01, 0.013), Vector3(0, i, 0), RoomKit.paint(Color("c89a5a"), 0.9), 0.002)
	crumbs.commit("crumbs")
	_dust = crumbs.get_child(0) as MeshInstance3D
	_dust.visible = false
	Interactable.ball(self, 0.55, Vector3(-0.6, 1.1, 0.7)).used.connect(_scatter)
	add_to_group(&"coops")
	RoomKit.pendant(crumbs, Vector3(0.5, 1.7, 0.2), 2.0, Color("ffb868"), 0.8, 3.0, Color("6a7a5a"))
	CaseState.gunfire.connect(func(at: Vector3, radius: float, quiet: bool) -> void:
		if not quiet and CaseState.carries(at, global_position, radius):
			startle())


## Not a likeness of any one of them.
static func _pigeon(into: Node3D, i: int) -> void:
	var gray: Color = [Color("6a7078"), Color("8a8c90"), Color("4a4c54"), Color("a89c90")][i % 4]
	var coat: Material = RoomKit.paint(gray, 0.6)
	into.add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.13), Vector2(0.03, -0.09), Vector2(0.056, -0.02), Vector2(0.052, 0.04), Vector2(0.025, 0.085), Vector2(0, 0.1)]), 14), coat, Vector3(0, 0.095, 0), Vector3(PI * 0.42, 0, 0)))
	var head: Node3D = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.15, 0.07)
	into.add_child(head)
	head.add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0.026, -0.05), Vector2(0.02, 0.0), Vector2(0.027, 0.025), Vector2(0.018, 0.047), Vector2(0, 0.052)]), 12), RoomKit.paint(Color("3a5a50") if i % 3 else Color("5a3a5a"), 0.35)))
	head.add_child(MeshKit.instance(MeshKit.box(Vector3(0.008, 0.008, 0.026), 0.002), RoomKit.paint(Color("2a2624"), 0.5), Vector3(0, 0.022, 0.034)))
	for side: float in [-1.0, 1.0]:
		var wing: Node3D = Node3D.new()
		wing.name = "WingL" if side < 0.0 else "WingR"
		wing.position = Vector3(side * 0.045, 0.115, 0.0)
		into.add_child(wing)
		wing.add_child(MeshKit.instance(MeshKit.box(Vector3(0.014, 0.06, 0.16), 0.006), RoomKit.paint(gray.darkened(0.25), 0.6), Vector3(side * 0.004, -0.015, -0.03), Vector3(0.25, 0, 0)))
		into.add_child(MeshKit.instance(MeshKit.bar(Vector3(side * 0.018, 0.0, 0.01), Vector3(side * 0.018, 0.05, 0.0), 0.003, 5), RoomKit.paint(Color("a8564a"), 0.6)))


func _scatter(_by: Howard) -> void:
	if eating > 0.0 or flying > 0.0:
		CaseState.say_if_quiet("pigeons")
		return
	eating = EATS
	_dust.visible = true
	SoundBank.play_at("crunch", global_position + Vector3(0, 0.5, 1.5), -14.0, 1.3)
	CaseState.say("pigeons_fed")


func startle() -> void:
	if flying > 0.0:
		return
	flying = UP_FOR
	SoundBank.play_at("flutter", global_position + Vector3.UP, 0.0)


func _process(delta: float) -> void:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	if howard == null or howard.global_position.distance_to(global_position) > 30.0:
		return
	_time += delta
	eating = maxf(0.0, eating - delta)
	_dust.visible = eating > 0.0
	_coo -= delta
	if _coo <= 0.0 and flying <= 0.0:
		_coo = randf_range(1.6, 5.0)
		SoundBank.play_at("coo", global_position + Vector3.UP, -10.0, randf_range(0.88, 1.14))
	# They don't mind a man who's walking.
	if eating <= 0.0 and Vector2(howard.velocity.x, howard.velocity.z).length() > Howard.WALK + 0.8 and howard.global_position.distance_to(global_position) < SHY + 1.0:
		startle()
	flying = maxf(0.0, flying - delta)
	var air: float = sin(clampf(1.0 - flying / UP_FOR, 0.0, 1.0) * PI) if flying > 0.0 else 0.0
	for i: int in birds.size():
		var bird: Node3D = birds[i]
		var ground: Vector3 = _crumbs[i] if eating > 0.0 and i % 4 != 3 else _homes[i]
		var turn: float = _time * 2.2 + i * TAU / BIRDS
		var wheel: Vector3 = Vector3(cos(turn) * 2.4, 2.6 + sin(turn * 1.7) * 0.5, 1.0 + sin(turn) * 2.0)
		var wanted: Vector3 = ground.lerp(wheel, air)
		var before: Vector3 = bird.position
		bird.position = bird.position.lerp(wanted, 1.0 - exp(-(7.0 if air > 0.0 else 3.0) * delta))
		var going: Vector3 = bird.position - before
		if Vector2(going.x, going.z).length() > delta * 0.15:
			bird.rotation.y = lerp_angle(bird.rotation.y, atan2(going.x, going.z), 1.0 - exp(-8.0 * delta))
		var off_ground: bool = air > 0.05 or bird.position.distance_to(ground) > 0.12
		var beat: float = sin(_time * 34.0 + i) if off_ground else 0.0
		(bird.get_node("WingL") as Node3D).rotation.z = -0.9 * absf(beat) - (0.5 if off_ground else 0.0)
		(bird.get_node("WingR") as Node3D).rotation.z = 0.9 * absf(beat) + (0.5 if off_ground else 0.0)
		# The nod: forward in a snap, and back slowly.
		var nod: float = fmod(_time * (1.9 if eating > 0.0 else 0.8) + i * 0.37, 1.0)
		var head: Node3D = bird.get_node("Head") as Node3D
		head.position.z = 0.07 + 0.022 * (smoothstep(0.0, 0.12, nod) - smoothstep(0.12, 1.0, nod))
		head.position.y = 0.15 - (0.09 * smoothstep(0.3, 0.5, nod) * (1.0 - smoothstep(0.5, 0.7, nod)) if eating > 0.0 and not off_ground else 0.0)
