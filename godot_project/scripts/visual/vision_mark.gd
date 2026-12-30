class_name VisionMark
extends Marker3D
## Where a vision may put something up. It draws nothing itself, and in 0_RAW_STOCK it's only a place. Move it by hand in the editor.
## COLOSSUS: a coal breaker and a viaduct, standing back from here, with +Z toward the street. EAVES: roofs and wires over a stretch of road that runs along X. FOCUS: a small warm light.

enum Kind { COLOSSUS, EAVES, FOCUS }

@export var kind: Kind = Kind.COLOSSUS
## EAVES: how long the stretch is. FOCUS: how far the light goes.
@export var reach: float = 20.0
## EAVES: from one side of the road to the other, wall to wall.
@export var across: float = 16.0


func _ready() -> void:
	add_to_group(&"vision_marks")
