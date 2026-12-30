class_name LineupStreet
extends StreetBuilder
## Two of the street's own buildings with an alley between them, put up by the street's own builder, for tools/style_lineup.tscn.

const FACE: float = -3.0
const HOUSES: Array[Dictionary] = [
	{"id": "lineup_brick", "x0": -15.0, "x1": -3.2, "h": 8.0, "wall": "brick_red", "sign": "HOLLIS SHOES", "paint": "e6d9b8", "front": "boarded", "lived_in": true, "face": FACE, "deep": 9.0},
	{"id": "lineup_boards", "x0": 2.6, "x1": 15.0, "h": 7.4, "gable": 2.6, "ridge_x": false, "wall": "clapboard", "sign": "KESSLER HARDWARE", "paint": "a9c7a4", "front": "soaped", "lived_in": true, "face": FACE, "deep": 9.0},
]


func _ready() -> void:
	_begin("LineupGround")
	_batch.block(Vector3(-26, -0.3, -46), Vector3(26, 0.0, 16), PBRMaterialLibrary.wet("asphalt", 0.75), "asphalt", 0.0)
	_batch.block(Vector3(-15, 0, FACE), Vector3(-3.2, CURB, FACE + 1.1), _mat("concrete"), "concrete", 0.02)
	_batch.block(Vector3(2.6, 0, FACE), Vector3(15, CURB, FACE + 1.1), _mat("concrete"), "concrete", 0.02)
	_batch.commit("lineup_ground")
	for house: Dictionary in HOUSES:
		_building(house)


const CURB: float = StreetLayout.CURB
