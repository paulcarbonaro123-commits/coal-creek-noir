class_name PadlockedGate
extends StaticBody3D
## A chain-link gate with hardened steel on it. A boot rattles it. The .357 as issued introduces itself. The V2 opens it, and so do the bolt cutters, without waking anybody.
## Hinged at the node, with the gate running along its +X. It always opens away from Howard, and it stops short of whatever is behind it.

@export var width: float = 1.4
@export var tall: float = 2.3
## What he says about it with nothing to open it.
@export var line: String = "lock_heavy"

const WIDE_OPEN: float = 1.75
const THICK: float = 0.08
const SWING: float = 1.3

var open: bool = false

var _lock: MeshInstance3D
var _reach: Interactable
var _swinging: bool = false
## Whoever the gate has agreed not to touch until he is clear of it.
var _ghost: Howard = null


func _ready() -> void:
	collision_layer = 1
	set_meta(&"surface", "metal")
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(width, tall, THICK)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(width * 0.5, tall * 0.5, 0)
	add_child(collider)
	var metal: Material = PBRMaterialLibrary.material("metal")
	for y: float in [0.08, tall * 0.5, tall]:
		add_child(MeshKit.instance(MeshKit.bar(Vector3(0.03, y, 0), Vector3(width - 0.03, y, 0), 0.022), metal))
	for x: float in [0.03, width - 0.03]:
		add_child(MeshKit.instance(MeshKit.bar(Vector3(x, 0.05, 0), Vector3(x, tall, 0), 0.026), metal))
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(width - 0.06, tall - 0.1)
	add_child(MeshKit.instance(sheet, StreetBuilder.chain_link(), Vector3(width * 0.5, tall * 0.5, 0)))
	_lock = MeshKit.instance(MeshKit.box(Vector3(0.1, 0.09, 0.14), 0.015), PBRMaterialLibrary.material("gunsteel", Color("d8a850")), Vector3(width - 0.04, 1.05, 0))
	add_child(_lock)
	_reach = Interactable.ball(self, 0.4, Vector3(width - 0.1, 1.1, 0))
	_reach.used.connect(_tried)
	if CaseState.is_used_up(self):
		_stand_open()


## Opened on some other night. The walls have to be there before it can tell how far it goes.
func _stand_open() -> void:
	open = true
	_reach.enabled = false
	_lock.visible = false
	collision_layer = 0
	await get_tree().physics_frame
	await get_tree().physics_frame
	var one: float = _room(1.0)
	var other: float = _room(-1.0)
	rotation.y += one if one >= other else -other
	collision_layer = 1


## With the cutters it's a second's work.
func _tried(by: Howard) -> void:
	if not CaseState.has_mod("bolt_cutters"):
		CaseState.say(line)
		return
	_reach.enabled = false
	by.work_with("bolt_cutters", ToolLock.TAKES)
	await get_tree().create_timer(ToolLock.TAKES * 0.8, false).timeout
	if open:
		return
	CaseState.make_noise(global_position, ToolLock.CARRIES["bolt_cutters"])
	CaseState.think_once("chain_cut")
	_give(-4.0)


func take_kick(_direction: Vector3, _shove: float) -> void:
	SoundBank.play_at("clang", global_position + Vector3.UP, 0.0)


func take_shot(version: int, _direction: Vector3) -> void:
	if open:
		return
	if version < 2 and not CaseState.has_mod("lock_slug"):
		SoundBank.play_at("clang", global_position + Vector3.UP, 0.0, 1.4)
		CaseState.say(line)
		return
	_give(4.0)


func _give(loud: float) -> void:
	open = true
	_reach.enabled = false
	CaseState.use_up(self)
	SaveManager.save_soon()
	SoundBank.play_at("lock_break", _lock.global_position, loud)
	var fallen: RigidBody3D = RigidBody3D.new()
	fallen.mass = 0.6
	fallen.collision_layer = 8
	fallen.collision_mask = 1
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.1, 0.09, 0.14)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	fallen.add_child(collider)
	get_parent().add_child(fallen)
	fallen.global_transform = _lock.global_transform
	_lock.reparent(fallen)
	fallen.apply_central_impulse(Vector3(0, 1.2, 0))
	_swing_away_from(get_tree().get_first_node_in_group(&"howard") as Howard)


func _physics_process(_delta: float) -> void:
	if _ghost == null or _swinging:
		return
	# The gate has stopped. It is only solid to him again once none of him is in it.
	var out: Vector3 = _way_out(_ghost)
	if out.is_zero_approx():
		_ghost.remove_collision_exception_with(self)
		_ghost = null
	elif not _ghost.test_move(_ghost.global_transform, out):
		_ghost.global_position += out
	elif not _ghost.test_move(_ghost.global_transform, -out.normalized() * 0.1):
		_ghost.global_position -= out.normalized() * 0.1


## Turning by plus takes the free end toward -Z, so it goes plus when he is on the +Z side.
func _swing_away_from(howard: Howard) -> void:
	var side: float = 1.0
	if howard != null:
		side = 1.0 if (global_transform.affine_inverse() * howard.global_position).z >= 0.0 else -1.0
		_ghost = howard
		howard.add_collision_exception_with(self)
	_swinging = true
	var tween: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "rotation:y", rotation.y + side * _room(side), SWING)
	tween.tween_callback(func() -> void: _swinging = false)


## How far it can go that way before it meets a wall.
func _room(side: float) -> float:
	var shape: BoxShape3D = BoxShape3D.new()
	# The hinge end is always against its own post, so ask about the rest.
	shape.size = Vector3(width - 0.35, tall - 0.3, THICK)
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	query.exclude = [get_rid()]
	var good: float = 0.0
	var turn: float = 0.15
	while turn <= WIDE_OPEN:
		query.transform = global_transform * Transform3D(Basis(Vector3.UP, side * turn), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0.35 + (width - 0.35) * 0.5, tall * 0.5 + 0.1, 0.0))
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			break
		good = turn
		turn += 0.05
	return good


## The shortest step that takes him clear of the gate, or zero if he already is.
func _way_out(howard: Howard) -> Vector3:
	var spot: Vector3 = global_transform.affine_inverse() * howard.global_position
	var near: Vector2 = Vector2(clampf(spot.x, 0.0, width), clampf(spot.z, -THICK * 0.5, THICK * 0.5))
	var gap: Vector2 = Vector2(spot.x, spot.z) - near
	var need: float = Howard.RADIUS + 0.02 - gap.length()
	if need <= 0.0:
		return Vector3.ZERO
	var way: Vector2 = gap.normalized() if gap.length() > 0.001 else Vector2(0.0, 1.0 if spot.z >= 0.0 else -1.0)
	return global_basis * Vector3(way.x, 0.0, way.y) * minf(need + 0.01, 0.12)
