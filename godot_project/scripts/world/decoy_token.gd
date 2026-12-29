class_name DecoyToken
extends RigidBody3D
## A weighted brass slug off the machinist's bench. It rings when it lands, and anybody paid to mind something goes to see what it was. It can be picked up again.

const CALLS: float = 15.0
const RINGS: int = 3

var _rings: int = RINGS
var _hush: float = 0.0


func _ready() -> void:
	mass = 0.18
	collision_layer = StreetClutter.LIGHT
	collision_mask = 1 | StreetClutter.LIGHT | StreetClutter.HEAVY
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	angular_damp = 0.8
	var bounce: PhysicsMaterial = PhysicsMaterial.new()
	bounce.bounce = 0.42
	bounce.friction = 0.5
	physics_material_override = bounce
	var disc: CylinderShape3D = CylinderShape3D.new()
	disc.radius = 0.026
	disc.height = 0.018
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = disc
	add_child(collider)
	PropLoader.spawn("decoy_token", self, GearModels.decoy_token, Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.006))
	Interactable.ball(self, 0.2).used.connect(_pocketed)
	body_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	_hush = maxf(0.0, _hush - delta)
	if global_position.y < Howard.BOTTOM:
		CaseState.decoys += 1
		queue_free()


func _on_hit(_body: Node) -> void:
	if _rings <= 0 or _hush > 0.0:
		return
	_hush = 0.12
	SoundBank.play_at("coin", global_position, -3.0 * (RINGS - _rings), 0.7)
	CaseState.make_noise(global_position, CALLS * 0.6)
	if _rings == RINGS:
		get_tree().call_group(&"lookouts", &"go_and_look", global_position, CALLS)
	_rings -= 1


func _pocketed(_by: Howard) -> void:
	CaseState.decoys += 1
	SoundBank.play_at("coin", global_position, -10.0, 0.9)
	queue_free()
