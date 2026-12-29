class_name DiceCrate
extends TableGame
## A chalked crate with a lantern over it, a leather cup, and real Jolt dice. Whatever comes to rest on top is what was thrown. The games played on it are BrassDice and
## PokerDice. The node's +Z is the side Howard sits on.

const TOP: float = 0.62
const HALF: float = 0.36
const DIE: float = 0.044
## The rim nobody sees: dice hit it, and nothing else does.
const RIM: int = 128
const FLAT: float = 0.985
const LONGEST_ROLL: int = 260

var last_throw: Array[int] = []

var _dice: Array[RigidBody3D] = []
var _cup: Node3D
var _knocks: float = 0.0


## The crate, its chalk ring, the rim, the cup and the lantern, and a die for each builder.
func _build(kinds: Array[Callable]) -> void:
	var wood: Material = PBRMaterialLibrary.material("wood")
	var pale: Material = PBRMaterialLibrary.material("wood", Color("c9b394"))
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	batch.block(Vector3(-0.46, 0.0, -0.46), Vector3(0.46, TOP, 0.46), wood, "wood", 0.012)
	for side: float in [-0.45, 0.45]:
		for y: float in [0.05, 0.3, 0.54]:
			batch.box(Vector3(-0.48, y, side - 0.02), Vector3(0.48, y + 0.07, side + 0.02), pale)
			batch.box(Vector3(side - 0.02, y, -0.48), Vector3(side + 0.02, y + 0.07, 0.48), pale)
	# The ring, in chalk.
	var chalk: Material = PBRMaterialLibrary.worn(Color("b9b6ac"), 0.95)
	for i: int in 40:
		var a: Vector3 = Vector3(cos(TAU * i / 40.0), 0, sin(TAU * i / 40.0)) * 0.33 + Vector3.UP * (TOP + 0.0005)
		var b: Vector3 = Vector3(cos(TAU * (i + 0.86) / 40.0), 0, sin(TAU * (i + 0.86) / 40.0)) * 0.33 + Vector3.UP * (TOP + 0.0005)
		batch.bar(a, b, 0.0035, chalk)
	batch.commit("dice_crate")
	var rim: StaticBody3D = StaticBody3D.new()
	rim.collision_layer = RIM
	rim.collision_mask = 0
	for side: float in [-1.0, 1.0]:
		for turned: bool in [false, true]:
			var shape: BoxShape3D = BoxShape3D.new()
			shape.size = Vector3(1.4, 1.2, 0.2) if not turned else Vector3(0.2, 1.2, 1.4)
			var collider: CollisionShape3D = CollisionShape3D.new()
			collider.shape = shape
			collider.position = Vector3(0, TOP + 0.6, side * (HALF + 0.1)) if not turned else Vector3(side * (HALF + 0.1), TOP + 0.6, 0)
			rim.add_child(collider)
	add_child(rim)
	for i: int in kinds.size():
		_dice.append(_make_die(Vector3((i - (kinds.size() - 1) * 0.5) * 0.07, TOP + DIE * 0.5, 0.1), kinds[i]))
	_cup = PropLoader.spawn("dice_cup", self, GearModels.dice_cup, Transform3D(Basis.IDENTITY, _cup_rest()))
	var light: SpotLight3D = SpotLight3D.new()
	light.position = Vector3(0.25, 2.3, -0.2)
	light.rotation.x = -PI * 0.5
	light.light_color = Color("ffbe78")
	light.light_energy = 4.0
	light.light_size = 0.05
	light.spot_range = 3.4
	light.spot_angle = 40.0
	light.spot_angle_attenuation = 1.4
	light.add_to_group(GraphicsSettings.EXTRA_LAMPS)
	add_child(light)
	# A lantern on a bent rod, tied to the crate.
	var iron: Material = PBRMaterialLibrary.material("metal")
	add_child(MeshKit.instance(MeshKit.bar(Vector3(0.42, 0.3, -0.44), Vector3(0.42, 2.4, -0.44), 0.012, 8), iron))
	add_child(MeshKit.instance(MeshKit.bar(Vector3(0.42, 2.4, -0.44), Vector3(0.25, 2.5, -0.2), 0.012, 8), iron))
	add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0.12, 0), Vector2(0.09, 0.07), Vector2(0.02, 0.13), Vector2(0, 0.13)]), 20), iron, Vector3(0.25, 2.33, -0.2)))
	_build_camera()


func _is_rolling() -> bool:
	return false


func _shake(side: float, which: Array[RigidBody3D] = _dice) -> void:
	var over: Vector3 = Vector3(0.0, TOP + 0.24, side * 0.3)
	for die: RigidBody3D in which:
		die.freeze = true
		die.visible = false
	SoundBank.play_at("dice_shake", global_transform * over, -4.0)
	var tween: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_cup, "position", over, 0.22)
	for i: int in 5:
		tween.tween_property(_cup, "position", over + Vector3(randf_range(-0.03, 0.03), 0.05 if i % 2 == 0 else -0.02, randf_range(-0.02, 0.02)), 0.09)
	tween.tween_property(_cup, "rotation:x", -side * 2.0, 0.12)
	await tween.finished


## Out of the cup and across the crate. Whatever Jolt says is what was thrown, and a die that ends up leaning gets a flick until it lies flat.
func _tumble(side: float, which: Array[RigidBody3D] = _dice) -> void:
	for i: int in which.size():
		var die: RigidBody3D = which[i]
		die.visible = true
		die.freeze = false
		die.global_transform = global_transform * Transform3D(Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU)), Vector3((i - (which.size() - 1) * 0.5) * 0.062, TOP + 0.2 + i * 0.012, side * 0.24))
		die.linear_velocity = global_basis * Vector3(randf_range(-0.45, 0.45), randf_range(-0.6, 0.1), -side * randf_range(1.0, 1.7))
		die.angular_velocity = Vector3(randf_range(-24, 24), randf_range(-24, 24), randf_range(-24, 24))
	var back: Tween = create_tween()
	back.tween_interval(0.25)
	back.tween_property(_cup, "position", _cup_rest(), 0.3)
	back.parallel().tween_property(_cup, "rotation:x", 0.0, 0.3)
	var still: int = 0
	var frames: int = 0
	while still < 10:
		await get_tree().physics_frame
		frames += 1
		var quiet: bool = true
		for die: RigidBody3D in which:
			quiet = quiet and die.linear_velocity.length() < 0.03 and die.angular_velocity.length() < 0.25
		still = still + 1 if quiet else 0
		if still < 10 and frames < LONGEST_ROLL:
			continue
		for die: RigidBody3D in which:
			var local: Vector3 = global_transform.affine_inverse() * die.global_position
			var lost: bool = local.y < TOP - 0.05 or absf(local.x) > HALF + 0.05 or absf(local.z) > HALF + 0.05
			if lost or BrassDiceLogic.read(global_basis.inverse() * die.global_basis).y < FLAT:
				if lost:
					die.global_position = global_transform * Vector3(0, TOP + 0.2, 0)
				die.linear_velocity = Vector3(randf_range(-0.4, 0.4), 1.1, randf_range(-0.4, 0.4))
				die.angular_velocity = Vector3(randf_range(-15, 15), randf_range(-15, 15), randf_range(-15, 15))
				still = 0
				frames = 0
	last_throw = values()


func values() -> Array[int]:
	var out: Array[int] = []
	for die: RigidBody3D in _dice:
		out.append(int(BrassDiceLogic.read(global_basis.inverse() * die.global_basis).x))
	return out


func _physics_process(delta: float) -> void:
	_knocks = maxf(0.0, _knocks - delta)


func _make_die(at: Vector3, look: Callable) -> RigidBody3D:
	var die: RigidBody3D = RigidBody3D.new()
	die.mass = 0.09
	die.collision_layer = RIM
	die.collision_mask = 1 | RIM
	die.continuous_cd = true
	die.contact_monitor = true
	die.max_contacts_reported = 2
	var skin: PhysicsMaterial = PhysicsMaterial.new()
	skin.bounce = 0.34
	skin.friction = 0.42
	die.physics_material_override = skin
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3.ONE * DIE
	shape.margin = 0.001
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	die.add_child(collider)
	PropLoader.spawn("bone_die" if look == GearModels.bone_die else "brass_die", die, look)
	die.position = at
	add_child(die)
	die.body_entered.connect(func(_body: Node) -> void:
		if _is_rolling() and _knocks <= 0.0 and die.linear_velocity.length() > 0.12:
			_knocks = 0.035
			SoundBank.play_at("dice_wood", die.global_position, -7.0, randf_range(0.85, 1.2)))
	return die


func _cup_rest() -> Vector3:
	return Vector3(0.33, TOP, 0.32)


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
