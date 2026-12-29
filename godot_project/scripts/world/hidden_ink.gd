class_name HiddenInk
extends Node3D
## Words for the drivers. Nobody sees them without the V2 lamp on the wall in front of them.

const RANGE: float = 7.0

@export var words: String = "SEVEN UP\nSIX DOWN"

var _ink: ShaderMaterial


func _ready() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(512, 256)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var label: Label = Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", 84)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(512, 256)
	view.add_child(label)
	add_child(view)
	_ink = ShaderMaterial.new()
	_ink.shader = load("res://shaders/hidden_ink.gdshader")
	_ink.set_shader_parameter("ink", view.get_texture())
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(1.8, 0.9)
	add_child(MeshKit.instance(card, _ink))


func _process(delta: float) -> void:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	var wanted: float = 0.0
	if howard != null and howard.lamp_reads_ink():
		var to: Vector3 = global_position - howard.eye_position()
		if to.length() < RANGE * (1.5 if CaseState.has_mod("loupe") else 1.0) and howard.look_direction().angle_to(to) < howard.ink_cone():
			wanted = 1.0
	var now: float = _ink.get_shader_parameter("reveal") if _ink.get_shader_parameter("reveal") != null else 0.0
	_ink.set_shader_parameter("reveal", move_toward(now, wanted, delta * 2.5))
	if now > 0.7:
		CaseState.think_once("ink")
