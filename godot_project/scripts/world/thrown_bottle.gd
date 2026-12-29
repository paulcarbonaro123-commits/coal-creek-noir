class_name ThrownBottle
extends RigidBody3D
## A full one, from Tunn. It breaks on the first thing it meets.

const HURTS: float = 16.0


func _ready() -> void:
	mass = 0.9
	collision_layer = 0
	collision_mask = 1 | 2 | StreetClutter.HEAVY
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = 0.07
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)
	PropLoader.spawn("bottle_green", self, GearModels.bottle_green, Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.13))
	body_entered.connect(_broke)
	get_tree().create_timer(4.0, false).timeout.connect(queue_free)


func _broke(body: Node) -> void:
	if is_queued_for_deletion():
		return
	SoundBank.play_at("glass_break", global_position, -4.0, 1.3)
	if body is Howard:
		(body as Howard).take_shove(linear_velocity.normalized() * 1.5, HURTS)
	queue_free()
