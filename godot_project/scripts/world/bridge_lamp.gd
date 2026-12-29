class_name BridgeLamp
extends Node3D
## The hook by the third plank. Empty until somebody brings the lamp back, and then it is lit, low, for feet.

var _lamp: Node3D
var _light: OmniLight3D


func _ready() -> void:
	add_child(MeshKit.instance(MeshKit.bar(Vector3(0, 0.36, 0), Vector3(0, 0.36, 0.16), 0.007, 8), PBRMaterialLibrary.material("metal"), Vector3(0, 0, -0.16)))
	_lamp = PropLoader.spawn("oil_lamp", self, StandIns.nothing)
	_light = OmniLight3D.new()
	_light.light_color = Color("ffb765")
	_light.omni_range = 7.0
	_light.position = Vector3(0, 0.14, 0.12)
	add_child(_light)
	CaseState.favor_changed.connect(_look)
	_look("lantern")


func _look(id: String) -> void:
	if id != "lantern":
		return
	var lit: bool = CaseState.favor("lantern") == CaseState.Favor.DONE
	_lamp.visible = lit
	_light.light_energy = 1.6 if lit else 0.0
