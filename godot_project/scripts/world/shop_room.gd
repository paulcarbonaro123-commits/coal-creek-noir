class_name ShopRoom
extends Node3D
## What's inside a shop: counters, shelves, lamps, pictures. The walls are StreetBuilder's. Everything is put up when the scene loads and only drawn when Howard is near enough to see
## in, so a street of shops costs what the one he's in costs. The node belongs at the origin; the numbers are TownLayout's.

## How far off a shop's glass goes from a lit picture to a window.
const OPENS: float = 17.0
const LOOKS_EVERY: float = 0.2

@export var shop: String = "pizza"

var space: AABB
var open: bool = false

var _inside: StaticBatch
var _wait: float = 0.0


func _ready() -> void:
	space = TownLayout.space(shop)
	_inside = StaticBatch.new()
	_inside.name = "Inside"
	add_child(_inside)
	ShopFittings.new(_inside, space, TownLayout.room(shop)).fit(shop)
	_inside.commit(shop)
	_inside.visible = false
	add_to_group(&"shops")


## The nearest part of the room to a spot.
func distance_from(spot: Vector3) -> float:
	return spot.distance_to(spot.clamp(space.position, space.end))


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOKS_EVERY
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	open = distance_from(camera.global_position) < OPENS
	_inside.visible = open
