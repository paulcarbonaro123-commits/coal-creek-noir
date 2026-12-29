class_name CampLayout
extends RefCounted
## New Marrow Creek on paper, in meters: +X east, +Z south. The road comes in from the west, the creek runs down the middle, and the rail spur is on the far side.

const WEST: float = -38.0
const EAST: float = 40.0
const NORTH: float = -31.0
const SOUTH: float = 29.0
const CELL: float = 0.75

## Where the water is, and how far down.
const WATER_Y: float = -1.5
const BED: float = -1.95
## Half the width of the bed, and of the whole cut at the top.
const HALF_BED: float = 1.5
const HALF_CUT: float = 5.4

const ROAD_HALF: float = 2.3
const BRIDGE_Z: float = 0.0
const DECK_Y: float = 0.16

## The boxcar: middle, half its width, half its length, floor and roof. Its door is on the west side.
const CAR: Dictionary = {"x": 29.0, "z": -9.0, "half_x": 1.45, "half_z": 6.0, "floor": 0.95, "roof": 3.45, "door0": -8.2, "door1": -5.8, "wall": -10.2, "gate0": 28.3}
const TRACK_X: float = 29.0

## Pines somebody can climb: [the foot, how high the seat is]. The first has the ladder.
const SEATS: Array[Array] = [[Vector3(3.5, 0.0, -13.5), 7.4], [Vector3(24.0, 0.0, -19.0), 8.0]]

## [x, z, radius]: where nothing grows.
const CLEARINGS: Array[Vector3] = [Vector3(-9, -9, 9.5), Vector3(-4, 9, 8.5), Vector3(8, 5, 6.0), Vector3(29, -8, 9.5), Vector3(23, 6, 7.5), Vector3(-28, 2, 6.5), Vector3(5, -9, 5.0), Vector3(-3.6, -13.5, 5.0), Vector3(24, -19, 1.6), Vector3(3.5, -13.5, 1.6)]


## Where the middle of the creek is, at some z.
static func creek_x(z: float) -> float:
	return 16.2 + sin(z * 0.115 + 0.25) * 1.5 - 0.37


## The ground, anywhere. Uneven, flat where the road is, and cut through by the creek.
static func height(x: float, z: float) -> float:
	var roll: float = sin(x * 0.31 + 1.3) * cos(z * 0.27) * 0.11 + sin(x * 0.83 + z * 0.61) * 0.035
	var road: float = (1.0 - smoothstep(ROAD_HALF, ROAD_HALF + 2.0, absf(z))) * (1.0 - smoothstep(10.0, 13.0, x))
	var flat: float = maxf(road, 1.0 - smoothstep(2.0, 4.5, absf(x - TRACK_X)))
	for clearing: Vector3 in CLEARINGS:
		flat = maxf(flat, 1.0 - smoothstep(clearing.z * 0.6, clearing.z, Vector2(x - clearing.x, z - clearing.y).length()))
	var ground: float = roll * (1.0 - flat * 0.85) - road * 0.05
	# Up into the woods, all round.
	var rim: float = maxf(smoothstep(-24.0, NORTH, z), smoothstep(22.0, SOUTH, z)) if absf(x - creek_x(z)) > 7.0 else 0.0
	ground += rim * 1.3
	var off: float = absf(x - creek_x(z))
	return lerpf(BED + sin(z * 1.7 + x) * 0.05, ground, smoothstep(HALF_BED, HALF_CUT, off))


## 1 on the road and where people have walked it bare, 0 on the floor of the woods.
static func bare(x: float, z: float) -> float:
	var out: float = 1.0 - smoothstep(ROAD_HALF - 0.6, ROAD_HALF + 0.9, absf(z)) if x < 38.0 else 0.0
	for clearing: Vector3 in CLEARINGS:
		out = maxf(out, 1.0 - smoothstep(clearing.z * 0.35, clearing.z * 0.85, Vector2(x - clearing.x, z - clearing.y).length()))
	return maxf(out, 1.0 - smoothstep(HALF_BED, HALF_CUT * 0.75, absf(x - creek_x(z))))


static func on_ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)
