class_name ThoughtSpot
extends Area3D
## Howard walks in and thinks a thing, once.

@export var thought: String = ""
@export var radius: float = 2.5


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = radius
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)
	body_entered.connect(func(body: Node3D) -> void:
		if body is Howard:
			CaseState.think_once(thought))
