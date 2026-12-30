class_name StreetClutter
extends RigidBody3D
## Loose things in an alley. Each is a Jolt body with a voice: kick it, shoot it or walk into it and it clatters, and whoever is listening hears where.
## Only what Howard has set moving counts as noise, so the lookout never gives himself a fright.

enum Kind { CRATE, BOTTLE, CAN, CINDERBLOCK, BOARD, BRICK, STICK, COBBLE }

## Heavy enough to stop a man. The rest is brushed aside, so nothing can ever pin him in a corner.
const HEAVY: int = 64
const LIGHT: int = 8
const STIRRED: float = 4.0
const HARD_LANDING: float = 0.9
const HALVES_LAST: float = 9.0
## [slot, mass, box or drum size, sound, pitch, how far a good knock carries]
const KINDS: Array[Array] = [
	["crate", 14.0, Vector3(0.58, 0.5, 1.2), "wood_clatter", 0.75, 15.0],
	["bottle", 0.45, Vector3(0.072, 0.24, 0.072), "glass_clink", 1.0, 12.0],
	["can", 0.12, Vector3(0.09, 0.11, 0.09), "tin", 1.0, 11.0],
	["cinderblock", 13.0, Vector3(0.4, 0.2, 0.2), "step_concrete", 0.6, 9.0],
	["loose_board", 1.6, Vector3(1.1, 0.03, 0.14), "wood_clatter", 1.15, 11.0],
	["brick", 1.4, Vector3(0.13, 0.065, 0.1), "step_concrete", 0.85, 14.0],
	["stick", 0.6, Vector3(0.72, 0.045, 0.045), "wood_clatter", 1.3, 12.0],
	["cobble", 1.6, Vector3(0.12, 0.085, 0.1), "step_concrete", 0.7, 14.0],
]
## The ones he can pick up, and how each sits in his fist.
const IN_HAND: Dictionary[int, Transform3D] = {
	Kind.BRICK: Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(0, 0.02, -0.05)),
	Kind.STICK: Transform3D(Basis(Vector3(0, 0.35, -0.94), Vector3(0, 0.94, 0.35), Vector3(1, 0, 0)), Vector3(0, 0.05, -0.16)),
	Kind.COBBLE: Transform3D(Basis.IDENTITY, Vector3(0, 0.01, -0.05)),
}
## Thrown at something harder than itself, at this many meters a second, it comes apart, or something comes off it.
const SMASHES: float = 6.0

@export var kind: Kind = Kind.CAN

## In the air, from his hand. The first thing it hits gets all of it.
var thrown: bool = false

var _stirred: float = 0.0
var _hush: float = 1.0
var _speed: float = 0.0


func _ready() -> void:
	var spec: Array = KINDS[kind]
	var size: Vector3 = spec[2]
	mass = spec[1]
	var heavy: bool = mass > 5.0
	collision_layer = HEAVY if heavy else LIGHT
	collision_mask = 1 | LIGHT | HEAVY | (2 if heavy else 0)
	continuous_cd = not heavy
	contact_monitor = true
	max_contacts_reported = 3
	angular_damp = 0.6
	var grip: PhysicsMaterial = PhysicsMaterial.new()
	grip.friction = 0.55 if heavy else 0.4
	grip.bounce = 0.05 if heavy else 0.3
	physics_material_override = grip
	var collider: CollisionShape3D = CollisionShape3D.new()
	if kind == Kind.BOTTLE or kind == Kind.CAN:
		var drum: CylinderShape3D = CylinderShape3D.new()
		drum.radius = size.x * 0.5
		drum.height = size.y
		collider.shape = drum
	else:
		var box: BoxShape3D = BoxShape3D.new()
		box.size = size
		collider.shape = box
	add_child(collider)
	if IN_HAND.has(kind):
		Interactable.ball(self, 0.24, Vector3(0, 0.04, 0)).used.connect(func(by: Howard) -> void: by.pick_up(self))
	PropLoader.spawn(spec[0], self, shape_of(kind), Transform3D(Basis.IDENTITY, Vector3.DOWN * size.y * 0.5))
	# The node in the scene is where it stands. The body turns about its middle.
	position += basis.y * size.y * 0.5
	add_to_group(&"clutter")
	body_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	_stirred = maxf(0.0, _stirred - delta)
	_hush = maxf(0.0, _hush - delta)
	# Contacts are told after the bounce, so remember how fast it was going into it.
	_speed = maxf(linear_velocity.length(), _speed - 30.0 * delta)


func take_kick(direction: Vector3, shove: float) -> void:
	stir()
	apply_impulse((direction + Vector3.UP * 0.4) * shove * mass * (0.5 if mass > 5.0 else 0.95), Vector3(0, -0.04, 0))
	apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * mass * 0.03)
	_say_it(shove)


func take_shot(_version: int, direction: Vector3) -> void:
	stir()
	apply_impulse(direction * minf(mass * 6.0, 9.0) + Vector3.UP * mass * 1.2, Vector3(randf_range(-0.03, 0.03), 0.05, randf_range(-0.03, 0.03)))
	_say_it(6.0)


## From now until it settles, whatever it hits is Howard's doing, and it's heard.
func stir() -> void:
	_stirred = STIRRED
	_hush = minf(_hush, 0.05)
	sleeping = false


## Called after Howard has moved. Heavy things are leaned on, light ones go off his shoes.
static func brush_past(howard: Howard) -> void:
	var going: Vector3 = Vector3(howard.velocity.x, 0.0, howard.velocity.z)
	for i: int in howard.get_slide_collision_count():
		var touch: KinematicCollision3D = howard.get_slide_collision(i)
		var block: StreetClutter = touch.get_collider() as StreetClutter
		if block != null and touch.get_normal().y < 0.6:
			block.stir()
			block.apply_central_impulse(-touch.get_normal() * block.mass * 0.22)
	if going.length() < 0.6:
		return
	for node: Node in howard.get_tree().get_nodes_in_group(&"clutter"):
		var thing: StreetClutter = node as StreetClutter
		if thing.collision_layer != LIGHT:
			continue
		var to: Vector3 = thing.global_position - howard.global_position
		if to.y < -0.1 or to.y > 0.7 or Vector2(to.x, to.z).length() > 0.42 or thing.linear_velocity.length() > going.length():
			continue
		thing.stir()
		var aside: Vector3 = (going.normalized() + Vector3(to.x, 0, to.z).normalized() * 0.7).normalized()
		thing.apply_impulse(aside * going.length() * thing.mass * 0.8, Vector3(0, -0.03, 0))
		thing._say_it(going.length())


static func shape_of(what: int) -> Callable:
	return [StandIns.crate, GearModels.bottle, GearModels.can, GearModels.cinderblock, GearModels.loose_board, GearModels.brick, GearModels.stick, GearModels.cobble][what]


func _on_hit(body: Node) -> void:
	if thrown:
		thrown = false
		if body.has_method(&"take_brick"):
			body.call(&"take_brick", linear_velocity.normalized() if linear_velocity.length() > 0.5 else -global_basis.z)
		# And somebody goes to see what that was.
		get_tree().call_group(&"lookouts", &"go_and_look", global_position, float(KINDS[kind][5]))
		if _speed > SMASHES:
			_smash()
	if _speed < HARD_LANDING or _hush > 0.0:
		return
	if _stirred > 0.0 and body is StreetClutter:
		(body as StreetClutter).stir()
	_say_it(_speed)


## A stick is two sticks. Stone only loses a corner, and says so to the whole street.
func _smash() -> void:
	HitPuff.at(get_parent(), global_position, linear_velocity, false)
	if kind != Kind.STICK:
		SoundBank.play_at("stone_crack", global_position, -5.0, 1.7 if kind == Kind.BRICK else 1.35)
		return
	SoundBank.play_at("splinter", global_position, -9.0, 1.5)
	CaseState.make_noise(global_position, KINDS[kind][5])
	for side: float in [-1.0, 1.0]:
		var half: RigidBody3D = RigidBody3D.new()
		half.mass = 0.3
		half.collision_layer = 0
		half.collision_mask = 1
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(0.34, 0.04, 0.04)
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = box
		half.add_child(collider)
		half.add_child(MeshKit.instance(MeshKit.bar(Vector3(-0.17, 0, 0), Vector3(0.17, 0, 0), 0.018, 10), PBRMaterialLibrary.material("wood")))
		get_parent().add_child(half)
		half.global_transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(side * 0.18, 0, 0))
		half.linear_velocity = linear_velocity * 0.4 + global_basis.x * side * 1.4 + Vector3.UP * 1.2
		half.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
		get_tree().create_timer(HALVES_LAST, false).timeout.connect(half.queue_free)
	queue_free()


func _say_it(speed: float) -> void:
	if _hush > 0.0:
		return
	_hush = 0.14
	var spec: Array = KINDS[kind]
	var loud: float = clampf(speed / 6.0, 0.15, 1.0)
	SoundBank.play_at(spec[3], global_position, -16.0 + 14.0 * loud, float(spec[4]) * randf_range(0.92, 1.08))
	if _stirred > 0.0:
		CaseState.make_noise(global_position, float(spec[5]) * (0.4 + 0.6 * loud))
