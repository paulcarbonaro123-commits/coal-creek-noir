class_name StoreFlag
extends MeshInstance3D
## A cloth flag on a short pole outside a shop. It hangs, mostly, and stirs when the weather does.

const SIZE: Vector2 = Vector2(0.95, 0.62)

static var _cloth: Shader
static var _plane: PlaneMesh


## `turn` is the way the shopfront faces.
static func hang(parent: Node3D, at: Vector3, turn: float, color: Color, pattern: int) -> StoreFlag:
	var out: StoreFlag = StoreFlag.new()
	var face: Basis = Basis(Vector3.UP, turn)
	var pole: Vector3 = face * Vector3(0, 0.55, 1.15)
	var staff: MeshInstance3D = MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.014, 0), Vector2(0.014, 1.27), Vector2(0, 1.27)]), 8), PBRMaterialLibrary.material("wood", Color("a08a6a")))
	staff.transform = Transform3D(MeshKit._basis_along(pole), at)
	parent.add_child(staff)
	parent.add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.03), Vector2(0.026, 0), Vector2(0, 0.03)]), 10), RoomKit.brass(), at + pole))
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.size = SIZE
		_plane.subdivide_width = 14
		_plane.subdivide_depth = 4
		_plane.orientation = PlaneMesh.FACE_Z
	out.mesh = _plane
	if _cloth == null:
		_cloth = load("res://shaders/cloth_flag.gdshader")
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = _cloth
	look.set_shader_parameter("dye", color)
	look.set_shader_parameter("pattern", pattern)
	look.set_shader_parameter("phase", at.x)
	out.material_override = look
	# Down from the pole, long edge along it.
	var along: Vector3 = pole.normalized()
	var up: Vector3 = (Vector3.UP - along * along.y).normalized()
	out.basis = Basis(along, up, along.cross(up))
	out.position = at + pole * 0.58 - out.basis.y * SIZE.y * 0.5
	out.extra_cull_margin = 0.4
	out.visibility_range_end = 60.0
	parent.add_child(out)
	return out
