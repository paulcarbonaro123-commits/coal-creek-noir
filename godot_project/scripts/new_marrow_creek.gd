class_name NewMarrowCreek
extends Zone
## The camp out along the creek. The tailgate, the welder and tapes 07 to 12 are here. The vault's note on it is New_Marrow_Creek.

const BESIDE_CAR: Vector3 = Vector3(-26.4, 0.1, 0.3)

@onready var tailgate: PokerDice = $PokerDice
@onready var bench: FieldBench = $FieldBench


func id() -> String:
	return "new_marrow_creek"


func level() -> String:
	return "depot"


func beside_car() -> Vector3:
	return BESIDE_CAR


func from_car_he_sees() -> Vector3:
	return Vector3(-8.0, 1.4, -5.0)


func first_thought() -> String:
	return "camp_start"


func ground() -> AABB:
	return AABB(Vector3(CampLayout.WEST, -2.6, CampLayout.NORTH), Vector3(CampLayout.EAST - CampLayout.WEST, 5.8, CampLayout.SOUTH - CampLayout.NORTH))


func certainly_a_way() -> PackedVector3Array:
	return PackedVector3Array([Vector3(-20, 0, 0), Vector3(-10, 0, 0)])


func indoors() -> Array[AABB]:
	var c: Dictionary = CampLayout.CAR
	return [AABB(Vector3(float(c["x"]) - float(c["half_x"]), c["floor"], float(c["z"]) - float(c["half_z"])), Vector3(float(c["half_x"]) * 2.0, float(c["roof"]) - float(c["floor"]), float(c["half_z"]) * 2.0))]


## The road, both banks, the bridge, the rails and the car on them, and a square for every roof.
func sketch() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		var bank: PackedVector3Array = PackedVector3Array()
		var z: float = CampLayout.NORTH
		while z <= CampLayout.SOUTH:
			bank.append(Vector3(CampLayout.creek_x(z) + side * 2.6, 0, z))
			z += 3.0
		out.append(bank)
		out.append(PackedVector3Array([Vector3(CampLayout.WEST, 0, side * CampLayout.ROAD_HALF), Vector3(10.0, 0, side * CampLayout.ROAD_HALF)]))
		out.append(PackedVector3Array([Vector3(10.0, 0, side), Vector3(22.0, 0, side)]))
		out.append(PackedVector3Array([Vector3(CampLayout.TRACK_X + side * 0.7, 0, -24), Vector3(CampLayout.TRACK_X + side * 0.7, 0, 16)]))
	for roof: Rect2 in [Rect2(-13, -13.8, 5, 3.8), Rect2(-5.4, -14.4, 3.8, 3.2), Rect2(-20.6, -10, 4, 3.8), Rect2(-18.6, -17, 4, 3), Rect2(-10, 9.6, 2.8, 2.8), Rect2(-14.8, 7.2, 2.8, 2.8), Rect2(27.5, -15, 3, 12)]:
		out.append(PackedVector3Array([Vector3(roof.position.x, 0, roof.position.y), Vector3(roof.end.x, 0, roof.position.y), Vector3(roof.end.x, 0, roof.end.y), Vector3(roof.position.x, 0, roof.end.y), Vector3(roof.position.x, 0, roof.position.y)]))
	return out


## The county never drew it. Nobody is going to ring the Captain from out here.
func is_public(_at: Vector3) -> bool:
	return false


func _set_the_table() -> void:
	tailgate.card_changed.connect(hud.show_card)
