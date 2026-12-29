class_name DoctorsBookshelf
extends Node3D
## A doctor's shelves: a few hundred spines, and four that have been taken down more often than the rest. Those stand a finger's width proud, and each one can be
## looked at. The node is at the foot of the case, in the middle, with its +Z facing the room.

const WIDE: float = 2.2
const TALL: float = 2.25
const DEEP: float = 0.3
const SHELVES: Array[float] = [0.1, 0.52, 0.94, 1.36, 1.78]
## [its line in LoreDB, shelf, how far along, wide, tall, cloth, title down the spine, lettering]
const BOOKS: Array[Array] = [
	["book_milton", 3, -0.62, 0.052, 0.27, Color("5a1c1a"), "PARADISE LOST    MILTON", Color("c9a254")],
	["book_dante", 3, 0.34, 0.046, 0.255, Color("1d2a3a"), "INFERNO    DANTE", Color("b9b2a0")],
	["book_atlas", 2, -0.2, 0.066, 0.36, Color("55603f"), "SUBSIDENCE & SEAM ATLAS  1974", Color("d8cfae")],
	["book_ledger", 2, 0.72, 0.058, 0.32, Color("3b2a1c"), "MATERIA MEDICA    LEDGER", Color("a8895a")],
]
## The encyclopedia, on the top shelf. Nobody has needed volume Q.
const SET_AT: float = 0.4
const CLOTHS: Array[Color] = [Color("3a2a22"), Color("4a3a2c"), Color("2c3430"), Color("3d1f1c"), Color("26303c"), Color("5a5140"), Color("2a2622"), Color("4b4636")]

## Each of the four, by its line.
var books: Dictionary[String, CloseLook] = {}


func _ready() -> void:
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	var oak: Material = PBRMaterialLibrary.material("wood", Color("b08a68"))
	for x: float in [-WIDE * 0.5, WIDE * 0.5 - 0.04]:
		batch.box(Vector3(x, 0, 0), Vector3(x + 0.04, TALL, DEEP), oak, 0.006)
	batch.box(Vector3(-WIDE * 0.5, 0, 0), Vector3(WIDE * 0.5, TALL, 0.02), oak, 0.0)
	batch.box(Vector3(-WIDE * 0.5 - 0.04, TALL, -0.0), Vector3(WIDE * 0.5 + 0.04, TALL + 0.06, DEEP + 0.05), oak, 0.012)
	batch.box(Vector3(-WIDE * 0.5, 0, 0), Vector3(WIDE * 0.5, 0.09, DEEP - 0.02), oak, 0.006)
	batch.box(Vector3(-0.012, 0.09, 0.02), Vector3(0.012, TALL, DEEP - 0.015), oak, 0.004)
	batch.solid(Vector3(-WIDE * 0.5, 0, 0), Vector3(WIDE * 0.5, TALL, DEEP), "wood")
	for shelf: int in SHELVES.size():
		batch.box(Vector3(-WIDE * 0.5, SHELVES[shelf] - 0.025, 0.02), Vector3(WIDE * 0.5, SHELVES[shelf], DEEP - 0.01), oak, 0.004)
		_fill(batch, shelf)
	# A brass picture lamp along the top, pointed at the titles.
	var brass: Material = PBRMaterialLibrary.worn(Color("8a6c36"), 0.35, 0.8, 0.1)
	for x: float in [-0.35, 0.35]:
		batch.bar(Vector3(x, TALL + 0.03, DEEP), Vector3(x, TALL + 0.12, DEEP + 0.3), 0.008, brass)
	batch.bar(Vector3(-0.5, TALL + 0.12, DEEP + 0.3), Vector3(0.5, TALL + 0.12, DEEP + 0.3), 0.025, brass)
	batch.commit("bookcase")
	if not AssetManifest.find_model(AssetManifest.PROPS, "book_set").is_empty():
		PropLoader.spawn("book_set", self, StandIns.nothing, Transform3D(Basis.IDENTITY, Vector3(SET_AT, SHELVES[4], 0.14)))
	for x: float in [-0.55, 0.55]:
		var light: SpotLight3D = SpotLight3D.new()
		light.position = Vector3(x, TALL + 0.1, DEEP + 0.42)
		light.rotation.x = -PI * 0.5 + 0.3
		light.light_color = Color("ffcf94")
		light.light_energy = 2.4
		light.light_specular = 0.3
		light.spot_range = 3.2
		light.spot_angle = 50.0
		light.spot_angle_attenuation = 1.0
		add_child(light)
	for book: Array in BOOKS:
		_put_out(book)


## The ones nobody has taken down since the funeral they were bought at.
func _fill(batch: StaticBatch, shelf: int) -> void:
	var x: float = -WIDE * 0.5 + 0.06
	var y: float = SHELVES[shelf]
	var i: int = 0
	while x < WIDE * 0.5 - 0.1:
		var roll: int = hash(Vector2i(shelf * 97 + 13, i))
		var wide: float = 0.022 + (roll % 27) * 0.001
		var tall: float = 0.2 + ((roll / 31) % 13) * 0.011
		var deep: float = 0.17 + ((roll / 7) % 5) * 0.012
		i += 1
		if (x < 0.02 and x + wide > -0.02) or _is_taken(shelf, x, wide):
			x += 0.012
			continue
		if roll % 23 == 0:
			# A gap, and the next one leaning into it.
			batch.turned_box(Vector3(x + 0.05, y + tall * 0.48, 0.12), Vector3(wide, tall, deep), Vector3(0, 0, 0.17), _cloth(roll), 0.003)
			x += 0.095
			continue
		batch.box(Vector3(x, y, 0.03), Vector3(x + wide, y + tall, 0.03 + deep), _cloth(roll), 0.004)
		if roll % 3 == 0:
			for band: float in [0.2, 0.78]:
				batch.box(Vector3(x + 0.002, y + tall * band, 0.03 + deep - 0.002), Vector3(x + wide - 0.002, y + tall * band + 0.007, 0.0312 + deep), PBRMaterialLibrary.worn(Color("8a6c36"), 0.5, 0.5, 0.1), 0.0)
		x += wide + 0.0015


func _cloth(roll: int) -> Material:
	return PBRMaterialLibrary.worn(CLOTHS[(roll / 11) % CLOTHS.size()], 0.8, 0.0, 0.16)


func _is_taken(shelf: int, x: float, wide: float) -> bool:
	if shelf == 4 and x + wide > SET_AT - 0.29 and x < SET_AT + 0.29 and not AssetManifest.find_model(AssetManifest.PROPS, "book_set").is_empty():
		return true
	for book: Array in BOOKS:
		if int(book[1]) == shelf and x < float(book[2]) + float(book[3]) + 0.004 and x + wide > float(book[2]) - 0.004:
			return true
	return false


func _put_out(book: Array) -> void:
	var wide: float = book[3]
	var tall: float = book[4]
	var foot: Vector3 = Vector3(float(book[2]) + wide * 0.5, SHELVES[book[1]], 0.155)
	var holder: Node3D = Node3D.new()
	holder.position = foot
	add_child(holder)
	holder.add_child(MeshKit.instance(MeshKit.box(Vector3(wide, tall, 0.22), 0.006), PBRMaterialLibrary.worn(book[5], 0.72, 0.0, 0.16), Vector3(0, tall * 0.5, 0)))
	var gilt: Material = PBRMaterialLibrary.worn((book[7] as Color).darkened(0.25), 0.45, 0.5, 0.1)
	for band: float in [0.06, 0.94]:
		holder.add_child(MeshKit.instance(MeshKit.box(Vector3(wide - 0.006, 0.004, 0.002), 0.0), gilt, Vector3(0, tall * band, 0.1105)))
	# A slip of paper in the page he keeps going back to.
	holder.add_child(MeshKit.instance(MeshKit.box(Vector3(0.0015, 0.05, 0.03), 0.0), PBRMaterialLibrary.plain(Color("cfc6ac"), 0.9), Vector3(wide * 0.12, tall + 0.012, 0.05), Vector3(0.12, 0, 0)))
	var title: Label3D = Label3D.new()
	title.text = book[6]
	title.font_size = 64
	title.outline_size = 0
	title.modulate = book[7]
	title.shaded = true
	title.double_sided = false
	title.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var long: float = ThemeDB.fallback_font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
	title.pixel_size = minf(tall * 0.8 / long, wide * 0.62 / 64.0)
	title.rotation.z = -PI * 0.5
	title.position = Vector3(0, tall * 0.5, 0.1125)
	holder.add_child(title)
	books[book[0]] = CloseLook.at(self, book[0], foot + Vector3(0, tall * 0.5, 0.06), 0.13)
