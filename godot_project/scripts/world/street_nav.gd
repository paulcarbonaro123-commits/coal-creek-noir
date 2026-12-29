class_name StreetNav
extends NavigationRegion3D
## Where a man can walk, worked out from the street's own walls when the scene loads, so that a grunt can chase somebody round a corner. Ground level and the
## cellar only: nobody is paid enough to go up on a roof.

const CELL: float = 0.15
const GROUND: AABB = AABB(Vector3(-41, -3.4, -36.5), Vector3(82, 5.6, 73))

static var _baked: NavigationMesh


func build(street: Node) -> void:
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map, CELL)
	NavigationServer3D.map_set_cell_height(get_world_3d().navigation_map, CELL)
	# There is one region and it never changes, so there is nothing to gain from handing it over in the background.
	NavigationServer3D.map_set_use_async_iterations(get_world_3d().navigation_map, false)
	NavigationServer3D.region_set_use_async_iterations(get_rid(), false)
	if _baked != null:
		navigation_mesh = _baked
		return
	var plan: NavigationMesh = NavigationMesh.new()
	plan.cell_size = CELL
	plan.cell_height = CELL
	plan.agent_radius = 0.3
	plan.agent_height = 1.8
	plan.agent_max_climb = 0.3
	plan.agent_max_slope = 46.0
	plan.filter_baking_aabb = GROUND
	plan.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	plan.geometry_collision_mask = StaticBatch.WORLD_LAYER
	var walls: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(plan, walls, street)
	NavigationServer3D.bake_from_source_geometry_data_async(plan, walls, func() -> void:
		_baked = plan
		if is_instance_valid(self):
			navigation_mesh = plan)


## Worked out, and handed over to the server, which takes a moment longer.
func is_ready() -> bool:
	if navigation_mesh == null:
		return false
	return not NavigationServer3D.map_get_path(get_world_3d().navigation_map, Vector3(-20, 0, 0), Vector3(-10, 0, 0), true).is_empty()


## The way from one spot to another, corners and all. Until the plan is ready, or off the edge of it, it's a straight line.
static func way(walker: Node3D, to: Vector3) -> PackedVector3Array:
	var found: PackedVector3Array = NavigationServer3D.map_get_path(walker.get_world_3d().navigation_map, walker.global_position, to, true)
	return found if found.size() > 0 else PackedVector3Array([walker.global_position, to])
