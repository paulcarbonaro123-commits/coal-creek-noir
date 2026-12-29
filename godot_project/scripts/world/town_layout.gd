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
	{"id": "laundry", "x0": -10.0, "x1": -1.0, "h": 6.6, "wall": "brick_dark", "sign": "SUDS & SORROWS LAUNDRY", "paint": "a9c4d0", "front": "open", "lit": "cfe0e6", "lived_in": true, "face": NORTH_FACE, "deep": DEEP},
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
	{"id": "rooms", "x0": 27.0, "x1": 40.0, "h": 9.4, "south": true, "wall": "brick_dark", "sign": "ROOMS  BY THE WEEK OR THE MOOD", "paint": "e0c090", "front": "open", "lit": "e8a860", "curtains": true, "lived_in": true, "face": SOUTH_FACE, "deep": DEEP},
	{"id": "bowl", "x0": 40.0, "x1": 54.0, "h": 6.0, "south": true, "wall": "stucco", "sign": "LUCKY STRIKE LANES  (LANE)", "paint": "d88870", "front": "boarded", "face": SOUTH_FACE, "deep": DEEP},
	{"id": "video", "x0": 54.0, "x1": 64.0, "h": 6.4, "south": true, "wall": "clapboard", "sign": "BE KIND VIDEO", "paint": "90b0d8", "front": "soaped", "lived_in": true, "face": SOUTH_FACE, "deep": DEEP},
]

const LAMPS: Array[Vector3] = [Vector3(2.0, 0, 49.15), Vector3(31.0, 0, 49.15), Vector3(50.0, 0, 49.15), Vector3(14.0, 0, 57.85), Vector3(42.0, 0, 57.85)]


static func room(id: String) -> Dictionary:
	for list: Array[Dictionary] in [BUILDINGS, StreetLayout.BUILDINGS]:
		for b: Dictionary in list:
			if b["id"] == id:
				return b["room"]
	push_error("TownLayout: no room called '%s'" % id)
	return {}


## The inside of a shop, in world space. `id` is its building's.
static func space(id: String) -> AABB:
	for list: Array[Dictionary] in [BUILDINGS, StreetLayout.BUILDINGS]:
		for b: Dictionary in list:
			if b["id"] != id:
				continue
			var r: Dictionary = b["room"]
			var south: bool = b.get("south", false)
			var face: float = b.get("face", 8.0 if south else -8.0)
			var z0: float = face + 0.1 if south else face - float(r["deep"])
			return AABB(Vector3(r["x0"], StreetLayout.CURB, z0), Vector3(float(r["x1"]) - float(r["x0"]), float(r["h"]) - StreetLayout.CURB, float(r["deep"]) - 0.1))
	return AABB()


const SHOPS: Array[String] = ["majestic", "diner", "pizza", "zora", "library", "cone", "byte"]
