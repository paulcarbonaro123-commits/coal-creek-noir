class_name Interactable
extends Area3D
## Something in arm's reach. It never lights up: the only sign of it is the crosshair.

signal used(by: Howard)

const LAYER: int = 16

@export var reach_radius: float = 0.35
## Off, it isn't in the way of whatever is behind it.
@export var enabled: bool = true:
	set(now):
		enabled = now
		collision_layer = LAYER if now else 0


static func ball(parent: Node3D, radius: float, at: Vector3 = Vector3.ZERO) -> Interactable:
	var out: Interactable = Interactable.new()
	out.reach_radius = radius
	out.position = at
	parent.add_child(out)
	return out


func _ready() -> void:
	collision_layer = LAYER if enabled else 0
	collision_mask = 0
	monitoring = false
	if find_children("*", "CollisionShape3D", false, false).is_empty():
		var shape: SphereShape3D = SphereShape3D.new()
		shape.radius = reach_radius
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = shape
		add_child(collider)


func use(by: Howard) -> void:
	if enabled:
		used.emit(by)
