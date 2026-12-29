class_name CloseLook
extends Interactable
## Something that repays being looked at. E, close up, and Howard says what he sees. It never lights up: the crosshair opens, and that's all.

signal looked_at(line: String)

## A set of lines in LoreDB.
@export var line: String = ""


static func at(parent: Node3D, loop: String, spot: Vector3, radius: float) -> CloseLook:
	var out: CloseLook = CloseLook.new()
	out.line = loop
	out.name = loop.to_pascal_case()
	out.reach_radius = radius
	out.position = spot
	parent.add_child(out)
	return out


func _ready() -> void:
	super()
	used.connect(func(_by: Howard) -> void:
		CaseState.say(line)
		looked_at.emit(line))
