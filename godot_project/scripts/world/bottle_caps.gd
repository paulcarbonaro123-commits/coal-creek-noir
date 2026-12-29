class_name BottleCaps
extends MultiMeshInstance3D
## Bottle caps on the ground, a few paces apart, the way somebody would drop them walking from here to there. Only a few ahead of him at a time, and only with the signposts on.
## They are measured back from where they lead to, so they stay put while he walks.

const MOST: int = 8
const APART: float = 2.4
const STARTS: float = 1.8
const AGAIN: float = 0.45

var spine: CaseSpine
var howard: Howard

var _wait: float = 0.0


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_color = Color("c8893c")
	look.metallic = 0.7
	look.roughness = 0.3
	look.emission_enabled = true
	look.emission = Color("a8641c")
	look.emission_energy_multiplier = 0.55
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = MeshKit.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.047, 0.006), Vector2(0.038, 0.016), Vector2(0, 0.018)]), 18)
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	material_override = look


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = AGAIN
	lay()


func lay() -> void:
	var to: Vector3 = spine.where() if CaseState.bumpers() else Vector3.INF
	if to == Vector3.INF or not (howard.is_on_floor() or howard.is_busy()):
		multimesh.visible_instance_count = 0
		return
	var way: PackedVector3Array = StreetNav.way(howard, Vector3(to.x, 0.0, to.z))
	# From the far end back, so a cap that has been laid is still there when he gets to it.
	way.reverse()
	var spots: Array[Vector3] = []
	var gone: float = 0.0
	var next: float = APART * 0.5
	for i: int in way.size() - 1:
		var leg: float = way[i].distance_to(way[i + 1])
		while next <= gone + leg:
			spots.append(way[i].lerp(way[i + 1], (next - gone) / leg))
			next += APART
		gone += leg
	spots.reverse()
	var laid: int = 0
	for spot: Vector3 in spots:
		if laid >= MOST:
			break
		if spot.distance_to(howard.global_position) < STARTS:
			continue
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 0.5, spot + Vector3.DOWN * 0.8, StaticBatch.WORLD_LAYER)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			continue
		var turn: float = float(hash(Vector3i(spot * 4.0)) % 62) * 0.1
		multimesh.set_instance_transform(laid, Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.12), (hit["position"] as Vector3) + Vector3(sin(turn) * 0.14, 0.004, cos(turn) * 0.14)))
		laid += 1
	multimesh.visible_instance_count = laid
