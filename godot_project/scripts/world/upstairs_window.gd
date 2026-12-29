class_name UpstairsWindow
extends MeshInstance3D
## A lit window on a second or third floor, with somebody at home: a curtain, a lamp, and a shape that goes across, stops, and goes back. It's all drawn on the pane. There is no room and
## nobody in it.

const SIZE: Vector2 = Vector2(1.0, 1.4)
const LAMPS: Array[Color] = [Color("ffb45e"), Color("ffc98a"), Color("ff9c4a"), Color("d8e0c8"), Color("ffb0a0")]

static var _look: ShaderMaterial
static var _pane: QuadMesh


static func put(parent: Node3D, at: Vector3, turn: float, roll: int) -> UpstairsWindow:
	var out: UpstairsWindow = UpstairsWindow.new()
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = load("res://shaders/upstairs_window.gdshader")
	if _pane == null:
		_pane = QuadMesh.new()
		_pane.size = SIZE
	out.mesh = _pane
	out.material_override = _look
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position = at
	out.rotation.y = turn
	var r: int = absi(roll)
	out.set_instance_shader_parameter("seed", float(r % 977) * 0.137)
	out.set_instance_shader_parameter("lamp", LAMPS[r % LAMPS.size()])
	# Two in three have somebody in them. The rest have only left the light on.
	out.set_instance_shader_parameter("home", 0.0 if r % 3 == 0 else 1.0)
	out.set_instance_shader_parameter("curtain", float((r / 7) % 3))
	out.visibility_range_end = 75.0
	out.add_to_group(&"upstairs")
	parent.add_child(out)
	return out
