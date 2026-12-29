class_name Lockup
extends Node3D
## Valley Bottle and Bond: the bonded warehouse on the side road, the electric door on the front of it, the vent beside that, and the crawl space under the floor. The
## numbers are in StreetLayout.LOCKUP. Everything in it is built where it stands, so this node belongs at the origin.

const BOARDS: float = 0.14

var door: BoltedDoor
var crawl: GusCrawl

var _batch: StaticBatch


func _ready() -> void:
	_batch = StaticBatch.new()
	add_child(_batch)
	_shell()
	_stock()
	_batch.commit("lockup")
	var plan: Dictionary = StreetLayout.LOCKUP
	door = BoltedDoor.new()
	door.name = "Door"
	door.width = float(plan["door1"]) - float(plan["door0"])
	door.position = Vector3(float(plan["x1"]) - 0.15, 0.0, (float(plan["door0"]) + float(plan["door1"])) * 0.5)
	door.rotation.y = PI * 0.5
	add_child(door)
	crawl = GusCrawl.new()
	crawl.name = "Vent"
	add_child(crawl)
	crawl.finished.connect(door.let_go)


func _shell() -> void:
	var plan: Dictionary = StreetLayout.LOCKUP
	var x0: float = plan["x0"]
	var x1: float = plan["x1"]
	var z0: float = plan["z0"]
	var z1: float = plan["z1"]
	var h: float = plan["h"]
	var brick: Material = PBRMaterialLibrary.material("brick_dark")
	var stone: Material = PBRMaterialLibrary.material("concrete", Color("a8a297"))
	var wood: Material = PBRMaterialLibrary.material("wood", Color("a08a70"))
	var tar: Material = PBRMaterialLibrary.material("asphalt", Color("8d9092"))
	var steel: Material = PBRMaterialLibrary.material("rust")
	const T: float = 0.3
	_batch.block(Vector3(x0, -0.75, z0), Vector3(x1, h, z0 + T), brick)
	_batch.block(Vector3(x0, -0.75, z1 - T), Vector3(x1, h, z1), brick)
	_batch.block(Vector3(x0, -0.75, z0 + T), Vector3(x0 + T, h, z1 - T), brick)
	# The front, on the side road. The vent is a hole at the bottom of it.
	var vent: Vector3 = GusCrawl.MOUTH
	_batch.block(Vector3(x1 - T, 0.0, z0 + T), Vector3(x1, h, plan["door0"]), brick)
	_batch.block(Vector3(x1 - T, 0.42, plan["door1"]), Vector3(x1, h, z1 - T), brick)
	_batch.block(Vector3(x1 - T, 0.0, plan["door1"]), Vector3(x1, 0.42, vent.z - 0.2), brick)
	_batch.block(Vector3(x1 - T, 0.0, vent.z + 0.2), Vector3(x1, 0.42, z1 - T), brick)
	_batch.block(Vector3(x1 - T, plan["door_h"], plan["door0"]), Vector3(x1, h, plan["door1"]), brick)
	_batch.block(Vector3(x1 - T, -0.75, z0 + T), Vector3(x1, -BOARDS, z1 - T), brick)
	_batch.box(Vector3(x1 - 0.05, float(plan["door_h"]) - 0.04, float(plan["door0"]) - 0.25), Vector3(x1 + 0.12, float(plan["door_h"]) + 0.24, float(plan["door1"]) + 0.25), stone)
	for z: float in [float(plan["door0"]) - 0.22, float(plan["door1"]) + 0.02]:
		_batch.box(Vector3(x1 - 0.05, 0.0, z), Vector3(x1 + 0.09, plan["door_h"], z + 0.2), steel)
	_batch.block(Vector3(x0 + T, -BOARDS, z0 + T), Vector3(x1, 0.0, z1 - T), wood, "wood", 0.0)
	_batch.block(Vector3(x0, h, z0), Vector3(x1, h + 0.2, z1), tar, "asphalt", 0.0)
	_batch.box(Vector3(x0 - 0.08, h + 0.2, z0 - 0.08), Vector3(x1 + 0.08, h + 0.34, z0 + 0.3), stone)
	_batch.box(Vector3(x1 - 0.3, h + 0.2, z0), Vector3(x1 + 0.08, h + 0.34, z1), stone)
	# Trusses, and three lamps on long cords.
	var x: float = x0 + 2.6
	while x < x1 - 1.0:
		_batch.box(Vector3(x, h - 0.5, z0 + T), Vector3(x + 0.16, h - 0.3, z1 - T), steel)
		x += 3.6
	for lamp: Vector3 in [Vector3(15.6, 3.5, 25.4), Vector3(11.0, 3.5, 30.4), Vector3(6.6, 3.5, 25.0)]:
		_batch.bar(lamp, Vector3(lamp.x, h, lamp.z), 0.012, PBRMaterialLibrary.plain(Color("0c0d0f"), 0.7))
		_batch.add(MeshKit.lathe(PackedVector2Array([Vector2(0.24, 0), Vector2(0.2, 0.05), Vector2(0.06, 0.16), Vector2(0, 0.17)]), 22), PBRMaterialLibrary.worn(Color("26352f"), 0.45, 0.3), Transform3D(Basis.IDENTITY, lamp))
		add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.03), Vector2(0.05, 0.0), Vector2(0.045, 0.05), Vector2(0, 0.06)]), 14), PBRMaterialLibrary.glow(Color("ffc27a"), 4.0), lamp))
		var light: SpotLight3D = SpotLight3D.new()
		light.position = lamp + Vector3.DOWN * 0.02
		light.rotation.x = -PI * 0.5
		light.light_color = Color("ffbf7a")
		light.light_energy = 7.0
		light.spot_range = 7.5
		light.spot_angle = 64.0
		light.light_volumetric_fog_energy = 1.4
		light.add_to_group(GraphicsSettings.EXTRA_LAMPS)
		add_child(light)
	var words: Label3D = Label3D.new()
	words.text = "VALLEY BOTTLE & BOND"
	words.font_size = 96
	words.pixel_size = 0.0052
	words.modulate = Color("d8c8a0")
	words.shaded = true
	words.position = Vector3(x1 + 0.02, 3.95, 28.6)
	words.rotation.y = PI * 0.5
	add_child(words)


## Barrels, and more barrels. What they stand on is solid, and so is the desk.
func _stock() -> void:
	var spots: Array[Transform3D] = []
	for rack: Array in StreetLayout.LOCKUP["racks"]:
		var from: Vector3 = Vector3(rack[0], 0.0, rack[1])
		for i: int in int(rack[2]):
			for up: int in int(rack[4]):
				var at: Vector3 = from + (Vector3(0.76, 0, 0) if rack[3] else Vector3(0, 0, 0.76)) * i + Vector3.UP * 0.92 * up
				spots.append(Transform3D(Basis(Vector3.UP, hash(at) % 7), at))
		var along: float = 0.76 * (int(rack[2]) - 1)
		var high: Vector3 = from + (Vector3(along, 0, 0) if rack[3] else Vector3(0, 0, along)) + Vector3(0.36, 0.92 * int(rack[4]), 0.36)
		_batch.solid(from - Vector3(0.36, 0, 0.36), high, "wood")
	if not PropLoader.scatter("whiskey_barrel", self, spots):
		for spot: Transform3D in spots:
			_batch.add(GearModels.barrel_shape(), PBRMaterialLibrary.material("wood"), spot)
	var wood: Material = PBRMaterialLibrary.material("wood")
	_batch.block(Vector3(4.0, 0.0, 31.4), Vector3(5.0, 0.76, 33.6), wood, "wood", 0.03)
	_batch.turned_box(Vector3(4.5, 0.785, 32.3), Vector3(0.34, 0.04, 0.46), Vector3(0, 0.2, 0), PBRMaterialLibrary.worn(Color("4a1f1c"), 0.6))
	_batch.turned_box(Vector3(4.5, 0.81, 32.3), Vector3(0.31, 0.012, 0.43), Vector3(0, 0.2, 0), PBRMaterialLibrary.worn(Color("d6cba8"), 0.9))
	CloseLook.at(self, "ledger", Vector3(4.6, 0.86, 32.3), 0.4).looked_at.connect(func(_line: String) -> void: CaseState.mark("ledger"))
	# A step inside is all it takes.
	var inside: Area3D = Area3D.new()
	inside.collision_layer = 0
	inside.collision_mask = 2
	var room: BoxShape3D = BoxShape3D.new()
	room.size = Vector3(3.0, 2.0, 8.0)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = room
	inside.add_child(collider)
	inside.position = Vector3(17.4, 1.0, 26.0)
	add_child(inside)
	inside.body_entered.connect(func(body: Node3D) -> void:
		if body is Howard:
			CaseState.mark("lockup")
			CaseState.think_once("lockup_smell"))
