class_name TownLayout
extends RefCounted
## Everything past the end of the side road, on paper, in meters: Breaker Street, and the sectors off either end of it. +X east, +Z south, like StreetLayout. The buildings are read by
## DistrictBuilder, which is StreetBuilder with other numbers.

const NORTH_FACE: float = 46.5
const SOUTH_FACE: float = 60.5
const DEEP: float = 10.0
## The middle of the road, and its two ends.
const MIDDLE: float = 53.5
const WEST: float = -10.0
const EAST: float = 64.0

## [x0, x1, z0, z1, top, what it is, how wet]
const GROUND: Array[Array] = [
	[19.5, 27.0, 36.0, 49.5, 0.0, "dirt", 0.45],
	[WEST, EAST, 49.5, 57.5, 0.0, "asphalt", 0.74],
	[WEST, 19.5, 46.5, 49.5, StreetLayout.CURB, "concrete", 0.24],
	[27.0, EAST, 46.5, 49.5, StreetLayout.CURB, "concrete", 0.24],
	[WEST, EAST, 57.5, 60.5, StreetLayout.CURB, "concrete", 0.24],
]
const SNOW: Array[Array] = [
	[-4.0, 47.4, 3.6, 0.6, StreetLayout.CURB], [40.0, 47.3, 3.4, 0.55, StreetLayout.CURB], [58.0, 47.4, 3.2, 0.6, StreetLayout.CURB], [6.0, 59.7, 4.0, 0.6, StreetLayout.CURB], [34.0, 59.8, 3.4, 0.5, StreetLayout.CURB],
	[50.0, 59.7, 3.4, 0.6, StreetLayout.CURB], [-3.0, 50.2, 5.0, 0.5, 0.0], [44.0, 56.8, 6.0, 0.5, 0.0], [20.4, 40.0, 0.6, 2.6, 0.0], [26.2, 43.0, 0.6, 2.4, 0.0],
]

## North of the road first. `room` is a shop that can be walked into: see StreetBuilder._hollow. `lived_in` has more lamps on upstairs.
const BUILDINGS: Array[Dictionary] = [
	{"id": "laundry", "x0": -10.0, "x1": -1.0, "h": 6.6, "wall": "brick_dark", "sign": "SUDS & SORROWS LAUNDRY", "paint": "a9c4d0", "front": "open", "lit": "cfe0e6", "knock": "door_laundry", "lived_in": true, "face": NORTH_FACE, "deep": DEEP},
	{"id": "pizza", "x0": -1.0, "x1": 11.0, "h": 6.9, "wall": "brick_red", "sign": "SAL'S BRICK OVEN PIZZA", "paint": "e8c070", "front": "room", "flag": 10.4, "lived_in": true, "face": NORTH_FACE, "deep": DEEP,
		"room": {"x0": 0.0, "x1": 10.0, "deep": 8.8, "h": 3.3, "door0": 1.0, "door1": 2.2, "floor": "tile", "tint": "c89a80", "trim": "7a2a1e", "lit": "ffb060"}},
	{"id": "zora", "x0": 11.0, "x1": 19.5, "h": 6.2, "gable": 2.4, "ridge_x": false, "wall": "clapboard", "sign": "MADAME ZORA SEES", "paint": "c9a0d8", "front": "room", "face": NORTH_FACE, "deep": DEEP,
		"room": {"x0": 12.2, "x1": 18.3, "deep": 6.2, "h": 2.9, "door0": 16.6, "door1": 17.7, "floor": "wood", "tint": "7a5a6a", "trim": "4a2a50", "lit": "b070e0"}},
	{"id": "library", "x0": 27.0, "x1": 46.0, "h": 7.6, "wall": "stucco", "sign": "MARROW CREEK PUBLIC LIBRARY", "paint": "e6dcc0", "front": "room", "face": NORTH_FACE, "deep": DEEP,
		"room": {"x0": 28.4, "x1": 44.6, "deep": 9.0, "h": 3.9, "door0": 35.8, "door1": 37.2, "floor": "wood", "tint": "a08468", "trim": "5a4632", "lit": "ffd9a0"}},
	{"id": "cone", "x0": 46.0, "x1": 56.0, "h": 6.4, "wall": "clapboard", "sign": "THE FROSTY CONE", "paint": "f0b8c0", "front": "room", "flag": 46.7, "lived_in": true, "face": NORTH_FACE, "deep": DEEP,
		"room": {"x0": 47.0, "x1": 55.0, "deep": 6.8, "h": 3.2, "door0": 47.9, "door1": 49.1, "floor": "tile", "tint": "f0e8e0", "trim": "b8747e", "lit": "ffe0e0"}},
	{"id": "sewing", "x0": 56.0, "x1": 64.0, "h": 6.0, "wall": "brick_red", "sign": "ALTERATIONS & REGRETS", "paint": "d8c8a0", "front": "soaped", "lived_in": true, "face": NORTH_FACE, "deep": DEEP},
	{"id": "bait", "x0": -10.0, "x1": 0.0, "h": 6.2, "south": true, "wall": "clapboard", "sign": "BAIT TACKLE & TAX RETURNS", "paint": "a8c090", "front": "soaped", "flag": -0.8, "face": SOUTH_FACE, "deep": DEEP},
	{"id": "tv", "x0": 0.0, "x1": 14.0, "h": 6.8, "south": true, "wall": "brick_dark", "sign": "HONEST ED'S TV REPAIR  (ED IS OUT)", "paint": "d0a880", "front": "boarded", "lived_in": true, "face": SOUTH_FACE, "deep": DEEP},
	{"id": "byte", "x0": 14.0, "x1": 27.0, "h": 6.6, "south": true, "wall": "brick_red", "sign": "BEAN & BYTE", "paint": "a0d8c8", "front": "room", "flag": 26.3, "lived_in": true, "face": SOUTH_FACE, "deep": DEEP,
		"room": {"x0": 15.0, "x1": 26.0, "deep": 8.8, "h": 3.3, "door0": 16.0, "door1": 17.2, "floor": "wood", "tint": "8a7060", "trim": "2f5a54", "lit": "ffcf90"}},
	{"id": "rooms", "x0": 27.0, "x1": 40.0, "h": 9.4, "south": true, "wall": "brick_dark", "sign": "ROOMS  BY THE WEEK OR THE MOOD", "paint": "e0c090", "front": "open", "lit": "e8a860", "curtains": true, "knock": "door_rooms", "lived_in": true, "face": SOUTH_FACE, "deep": DEEP},
	{"id": "bowl", "x0": 40.0, "x1": 54.0, "h": 6.0, "south": true, "wall": "stucco", "sign": "LUCKY STRIKE LANES  (LANE)", "paint": "d88870", "front": "boarded", "face": SOUTH_FACE, "deep": DEEP},
	{"id": "video", "x0": 54.0, "x1": 64.0, "h": 6.4, "south": true, "wall": "clapboard", "sign": "BE KIND VIDEO", "paint": "90b0d8", "front": "soaped", "lived_in": true, "face": SOUTH_FACE, "deep": DEEP},
]

## The districts past either end, and how far each of them goes. See TownSector.
const SECTORS: Dictionary[String, AABB] = {
	"mulberry": AABB(Vector3(-78, -1, 35), Vector3(68, 12, 37)),
	"keystone": AABB(Vector3(64, -1, 28), Vector3(36, 10, 33)),
	"river": AABB(Vector3(99, -6, 36), Vector3(57, 14, 40)),
}
## Mulberry Row, from the corner. `x` is the middle of the house. The families on both sides of 414 have moved out. `knock` is what he says at the door if it's locked with a lamp on. The one with salt on the step hasn't got one: he leaves that door alone.
const HOUSES: Array[Dictionary] = [
	{"id": "house_1", "x": -18.0, "number": 406, "paint": "b8c0b8", "flag": "3a5a8a", "door": "2f4a3c", "knock": "door_house"},
	{"id": "house_vacant", "x": -31.0, "number": 410, "paint": "a8a294", "dark": true, "hall": true},
	{"id": "house_414", "x": -44.0, "number": 414, "paint": "eceae0", "trim": "f0ece0", "shutters": "2f5a3c", "flag": "2f5a3c", "door": "2f5a3c", "knock": "door_414"},
	{"id": "house_boarded", "x": -57.0, "number": 418, "paint": "98948a", "dark": true, "boarded": true},
	{"id": "house_6", "x": -70.0, "number": 422, "paint": "c8b090", "flag": "c89a3a", "knock": "door_house"},
	{"id": "house_2", "x": -18.0, "number": 405, "south": true, "paint": "c8a890", "flag": "8a2f28", "knock": "door_house"},
	{"id": "house_3", "x": -31.0, "number": 409, "south": true, "paint": "90a0b0", "flag": "5a3a6a", "door": "7a2a22", "knock": "door_jess"},
	{"id": "house_5", "x": -44.0, "number": 413, "south": true, "paint": "b0b890", "flag": "3a6a6a", "knock": "door_house"},
	{"id": "house_7", "x": -57.0, "number": 417, "south": true, "paint": "d0c8b8", "flag": "8a8a94", "door": "3a3a4a"},
	{"id": "house_last", "x": -70.0, "number": 421, "south": true, "paint": "a09888", "dark": true},
]
const STATION: Array[Dictionary] = [
	{"id": "gas", "x0": 70.0, "x1": 88.0, "h": 4.4, "wall": "stucco", "sign": "KEYSTONE ALL-NIGHT", "paint": "e8c0a0", "front": "room", "face": 37.0, "deep": 8.0,
		"room": {"x0": 73.0, "x1": 83.0, "deep": 6.6, "h": 3.05, "door0": 77.4, "door1": 78.6, "floor": "tile", "tint": "d8d4c8", "trim": "8a2a22", "lit": "dcecff"}},
]

const LAMPS: Array[Vector3] = [Vector3(2.0, 0, 49.15), Vector3(31.0, 0, 49.15), Vector3(50.0, 0, 49.15), Vector3(14.0, 0, 57.85), Vector3(42.0, 0, 57.85)]


static func room(id: String) -> Dictionary:
	for list: Array[Dictionary] in [BUILDINGS, STATION, StreetLayout.BUILDINGS]:
		for b: Dictionary in list:
			if b["id"] == id:
				return b["room"]
	push_error("TownLayout: no room called '%s'" % id)
	return {}


## The inside of a shop, in world space. `id` is its building's.
static func space(id: String) -> AABB:
	for list: Array[Dictionary] in [BUILDINGS, STATION, StreetLayout.BUILDINGS]:
		for b: Dictionary in list:
			if b["id"] != id:
				continue
			var r: Dictionary = b["room"]
			var south: bool = b.get("south", false)
			var face: float = b.get("face", 8.0 if south else -8.0)
			var z0: float = face + 0.1 if south else face - float(r["deep"])
			return AABB(Vector3(r["x0"], StreetLayout.CURB, z0), Vector3(float(r["x1"]) - float(r["x0"]), float(r["h"]) - StreetLayout.CURB, float(r["deep"]) - 0.1))
	return AABB()


const SHOPS: Array[String] = ["majestic", "diner", "pizza", "zora", "library", "cone", "byte", "gas"]
