class_name StreetLayout
extends RefCounted
## Coal Street on paper, in meters: +X east, +Z south. The block is the one in the browser version's data/map.js, with a cellar under the back lot.

const CURB: float = 0.15
## The stairs down to the machinist: a hole in the back lot.
const STAIR: Dictionary = {"x0": -16.4, "x1": -14.8, "z0": -26.5, "z1": -21.0, "deep": 3.0, "steps": 12}
const CELLAR: Dictionary = {"x0": -16.6, "x1": -8.0, "z0": -35.6, "z1": -26.5, "y0": -3.0, "y1": -0.3}

## [x0, x1, z0, z1, top, what it is, how wet]
const GROUND: Array[Array] = [
	[-40.0, 40.0, -5.0, 5.0, 0.0, "asphalt", 0.76],
	[-40.0, 40.0, -8.0, -5.0, CURB, "concrete", 0.22],
	[-40.0, 19.5, 5.0, 8.0, CURB, "concrete", 0.22],
	[27.0, 40.0, 5.0, 8.0, CURB, "concrete", 0.22],
	[19.5, 27.0, 5.0, 36.0, 0.0, "dirt", 0.45],
	[-5.0, 0.0, -20.0, -8.0, 0.0, "asphalt", 0.72],
	[-17.0, 14.0, -21.0, -20.0, 0.0, "dirt", 0.4],
	[-17.0, -16.4, -26.5, -21.0, 0.0, "dirt", 0.4],
	[-14.8, 14.0, -26.5, -21.0, 0.0, "dirt", 0.4],
	[-17.0, 14.0, -36.0, -26.5, 0.0, "dirt", 0.4],
	[7.6, 14.4, 8.0, 14.8, CURB, "tile", -1.0],
	[-34.2, -29.2, -15.6, -8.0, CURB, "tile", -1.0],
]

## `south` buildings are on the south side and look north.
const BUILDINGS: Array[Dictionary] = [
	{"id": "shoes", "x0": -40.0, "x1": -28.0, "h": 7.5, "wall": "brick_red", "sign": "HOLLIS SHOES", "paint": "e6d9b8", "front": "boarded", "shop_to": -34.7, "clinic": true},
	{"id": "hardware", "x0": -28.0, "x1": -17.0, "h": 6.5, "gable": 2.8, "ridge_x": false, "wall": "clapboard", "sign": "KESSLER HARDWARE", "paint": "a9c7a4", "front": "soaped"},
	{"id": "majestic", "x0": -17.0, "x1": -5.0, "h": 10.0, "wall": "brick_dark", "sign": "MAJESTIC", "paint": "c96a55", "front": "room", "marquee": "THANK YOU\nGOODNIGHT",
		"room": {"x0": -15.2, "x1": -7.2, "deep": 6.6, "h": 3.55, "door0": -11.8, "door1": -10.4, "floor": "wood", "tint": "7a4a44", "trim": "7a2a26", "lit": "ffb070"}},
	{"id": "savings", "x0": 0.0, "x1": 14.0, "h": 8.5, "wall": "stucco", "sign": "FIRST ANTHRACITE SAVINGS & TRUST", "paint": "a7b9d0", "front": "boarded", "stock": true},
	{"id": "fiveten", "x0": 14.0, "x1": 27.0, "h": 6.5, "wall": "brick_red", "sign": "MILLERS 5 AND 10", "paint": "d08a72", "front": "soaped"},
	{"id": "bakery", "x0": 27.0, "x1": 40.0, "h": 7.2, "gable": 2.4, "ridge_x": true, "wall": "brick_dark", "sign": "COAL ST BAKERY", "paint": "e6d9b8", "front": "boarded"},
	{"id": "skate", "x0": -40.0, "x1": -26.0, "h": 6.2, "south": true, "wall": "brick_dark", "sign": "SKATELAND", "paint": "9fb6cf", "front": "boarded"},
	{"id": "diner", "x0": -26.0, "x1": -12.0, "h": 6.8, "gable": 2.6, "ridge_x": true, "south": true, "wall": "stucco", "sign": "DOTTIES DINER", "paint": "d0826c", "front": "room", "flag": -25.2,
		"room": {"x0": -24.4, "x1": -14.2, "deep": 7.4, "h": 3.1, "door0": -20.2, "door1": -19.0, "floor": "tile", "tint": "c8b8a8", "trim": "6d8a84", "lit": "ff8a5c", "boarded": true}},
	{"id": "liquor", "x0": -12.0, "x1": 2.0, "h": 6.0, "south": true, "wall": "brick_red", "front": "open", "lit": "ffb060", "flag": 1.2, "knock": "door_liquor"},
	{"id": "drug", "x0": 2.0, "x1": 19.5, "h": 7.8, "gable": 2.8, "ridge_x": true, "south": true, "wall": "clapboard", "sign": "GABLE'S REXALL", "paint": "a9c7a4", "front": "shop"},
	{"id": "union", "x0": 27.0, "x1": 40.0, "h": 8.2, "south": true, "wall": "brick_red", "sign": "UNION HALL  LOCAL 214", "paint": "e6d9b8", "front": "open", "lit": "ff9a3c", "curtains": true, "snug": true},
]

## The one shop with a floor, and a stockroom somebody shut in a hurry.
const REXALL: Dictionary = {"x0": 7.6, "x1": 14.4, "z1": 14.8, "h": 3.2, "door0": 10.4, "door1": 11.6, "wall": 12.0, "stock0": 12.5, "stock1": 13.7}

## The other half of the shoe store: a waiting room, and a surgery behind it. `wall` is the partition, and `gap0` to `gap1` the way through it.
const CLINIC: Dictionary = {"x0": -34.2, "x1": -29.2, "z1": -15.6, "h": 3.1, "door0": -32.3, "door1": -31.2, "wall": -11.0, "gap0": -31.7, "gap1": -30.5}

## Behind the bank: a stockroom, and a loft over it. The window and the door are in the back wall, the skylight's in the roof, and `hatch` is the hole a ladder comes up through. All of it is holes in the
## one building: [x0, x1, y0, y1, z0, z1].
const STOCKROOM: Dictionary = {"x0": 8.4, "x1": 13.4, "z0": -19.75, "z1": -15.0, "top": 4.6, "loft": 4.9, "ceiling": 8.2, "holes": {
	"room": [8.4, 13.4, 0.15, 4.6, -19.75, -15.0], "loft": [8.4, 13.4, 4.9, 8.2, -19.75, -15.0],
	"window": [9.0, 10.2, 0.6, 2.65, -20.1, -19.75], "door": [11.7, 12.7, 0.15, 2.54, -20.1, -19.75],
	"hatch": [12.3, 13.4, 4.6, 4.9, -16.4, -15.0], "skylight": [9.0, 10.4, 8.2, 8.6, -18.0, -16.6]}}

## What's left of a footbridge from the hall's roof to the drug store's, over the side road: two girders, and the slabs that haven't gone yet. The slabs are CrumblingLedges in the scene.
const FOOTBRIDGE: Dictionary = {"x0": 19.5, "x1": 27.0, "z": 10.0, "y0": 8.42, "y1": 7.92}

## The bonded warehouse on the side road, behind the drug store. `racks` are barrels: [x, z, how many, along x, how high].
const LOCKUP: Dictionary = {"x0": 3.0, "x1": 19.5, "z0": 21.0, "z1": 35.0, "h": 5.2, "door0": 24.2, "door1": 26.6, "door_h": 2.8, "racks": [
	[3.8, 21.8, 10, true, 2], [3.8, 23.4, 9, false, 2], [6.4, 34.2, 9, true, 2], [14.6, 34.2, 5, true, 1], [13.6, 21.8, 4, true, 1], [8.6, 26.6, 3, true, 1], [12.6, 30.6, 3, true, 1], [15.4, 28.8, 2, false, 1]]}

## The back room of the pub, in the hall's side. The way in is off the side road, just south of the pipe.
const SNUG: Dictionary = {"x0": 27.35, "x1": 35.4, "z0": 11.2, "z1": 19.5, "h": 3.15, "door0": 17.5, "door1": 18.6, "door_h": 2.35}

## Places with a ceiling, where the wind drops.
const INDOORS: Array[AABB] = [AABB(Vector3(7.6, 0, 8.05), Vector3(6.8, 3.3, 6.75)), AABB(Vector3(-34.2, 0, -15.6), Vector3(5.0, 3.2, 7.55)), AABB(Vector3(-16.6, -3.2, -35.6), Vector3(8.6, 2.9, 9.1)), AABB(Vector3(3.3, -0.7, 21.3), Vector3(16.0, 5.9, 13.4)), AABB(Vector3(27.35, 0, 11.2), Vector3(8.05, 3.2, 8.3)), AABB(Vector3(8.4, 0, -19.75), Vector3(5.0, 8.2, 4.75))]

const LAMPS: Array[Vector3] = [Vector3(-31, 0, -5.35), Vector3(-13.5, 0, -5.35), Vector3(8.5, 0, -5.35), Vector3(31, 0, -5.35), Vector3(-21, 0, 5.35), Vector3(18.6, 0, 5.35)]
const POLES: Array[float] = [-36.0, -16.5, 10.6, 32.0]
const POLE_Z: float = 5.7
const PERCH_Y: float = 8.47
## Roofs a cable is made fast to: [the anchor on the parapet, where he steps down behind it].
const ANCHORS: Dictionary[String, Array] = {
	"union": [Vector3(32.0, 8.92, 7.95), Vector3(32.0, 8.25, 9.1)],
	"bank": [Vector3(10.6, 9.22, -7.95), Vector3(10.6, 8.55, -9.1)],
	"majestic": [Vector3(-15.6, 10.72, -7.95), Vector3(-15.6, 10.05, -9.1)],
	"tank": [Vector3(-2.7, 13.6, 16.4), Vector3(-2.0, 13.07, 16.6)],
}
## The old water tank on the liquor store's roof: [middle, how high its deck is]. Its ladder stops short of the roof, so there is a way down and no way up.
const TANK: Array = [Vector3(-1.2, 6.0, 17.0), 13.05]
## [from, to, slack, how hard]. A number is one of POLES. The last one is iced, uphill, and longer than a rested man can manage on nothing, with or without resin on his gloves.
## On a hot coffee there's a little left over. godot.test.js works that out.
const CABLES: Array[Array] = [["union", 3, 0.08], [3, 2, 0.85], [2, "bank", 0.4], [2, 1, 0.95], [1, "majestic", 0.4], [1, 0, 0.8], [0, "tank", 0.9, 1.9]]

## [x, z, radius x, radius z, top it lies on]
const SNOW: Array[Array] = [
	[-34.0, -7.0, 4.6, 0.9, CURB], [-23.5, -7.1, 3.2, 0.8, CURB], [-12.0, -7.0, 4.0, 0.8, CURB], [6.0, -7.0, 4.4, 0.9, CURB], [22.0, -6.9, 4.4, 0.9, CURB], [34.0, -7.0, 4.2, 0.8, CURB],
	[-33.0, 7.0, 4.6, 0.8, CURB], [-15.0, 7.2, 2.4, 0.6, CURB], [16.0, 7.0, 2.6, 0.7, CURB],
	[-26.0, -4.3, 5.4, 0.55, 0.0], [10.0, -4.4, 2.0, 0.45, 0.0], [31.0, -4.4, 4.0, 0.5, 0.0], [-8.0, 4.4, 6.0, 0.5, 0.0], [33.0, 4.4, 5.0, 0.5, 0.0],
	[-0.8, -10.2, 0.7, 1.7, 0.0], [-4.0, -17.4, 0.7, 2.0, 0.0], [-12.5, -30.0, 3.2, 2.4, 0.0], [-1.4, -30.0, 3.6, 2.8, 0.0], [10.0, -24.0, 3.0, 2.6, 0.0], [9.5, -32.0, 3.4, 1.8, 0.0],
	[20.6, 14.0, 0.9, 4.0, 0.0], [25.8, 24.0, 0.9, 5.0, 0.0], [23.4, 33.6, 2.6, 1.4, 0.0],
]
