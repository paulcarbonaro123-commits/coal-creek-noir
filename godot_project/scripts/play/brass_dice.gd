class_name BrassDice
extends TableGame
## Four-five-six on a chalked crate, by the side road fence. Three Jolt dice, a leather cup, and whatever comes up is what is paid on.
## The node's +Z is the side Howard sits on.

enum Phase { AWAY, WAGER, ROLL, PAY }

const TOP: float = 0.62
const HALF: float = 0.36
const DIE: float = 0.044
## The rim nobody sees: dice hit it, and nothing else does.
const RIM: int = 128
const FLAT: float = 0.985
const LONGEST_ROLL: int = 260
const MOST_THROWS: int = 9

var phase: Phase = Phase.AWAY
var stake_at: int = 0
var last_throw: Array[int] = []

var _dice: Array[RigidBody3D] = []
var _cup: Node3D
var _knocks: float = 0.0


func _ready() -> void:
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
	for i: int in 3:
		_dice.append(_make_die(Vector3(-0.07 + i * 0.07, TOP + DIE * 0.5, 0.1)))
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
	Interactable.ball(self, 0.5, Vector3(0, TOP + 0.1, 0)).used.connect(sit)


func table_view() -> Transform3D:
	var eye: Vector3 = global_transform * Vector3(0, TOP + 0.78, 0.62)
	return Transform3D(Basis.IDENTITY, eye).looking_at(global_transform * Vector3(0, TOP, -0.02), Vector3.UP)


func sit(howard: Howard) -> void:
	if phase != Phase.AWAY:
		return
	if is_shut():
		CaseState.say("heat_shooter")
		return
	if CaseState.scrip < BrassDiceLogic.STAKES[0]:
		CaseState.say("dice_broke")
		return
	phase = Phase.WAGER
	CaseState.say("dice")
	_sit_down(howard)
	_show_wager()


func leave() -> void:
	if phase == Phase.AWAY:
		return
	phase = Phase.AWAY
	_cup.position = _cup_rest()
	_get_up()


func stake() -> int:
	return BrassDiceLogic.STAKES[stake_at]


func change_stake(by: int) -> void:
	stake_at = clampi(stake_at + by, 0, BrassDiceLogic.STAKES.size() - 1)
	while stake_at > 0 and stake() > CaseState.scrip:
		stake_at -= 1
	SoundBank.play_at("coin", global_position + Vector3.UP * TOP, -14.0, 1.2)
	_show_wager()


func roll() -> void:
	if phase != Phase.WAGER or not CaseState.spend_scrip(stake()):
		return
	phase = Phase.ROLL
	var sitting: int = _sitting
	var bet: int = stake()
	SoundBank.play_at("coin", global_position + Vector3.UP * TOP, -4.0)
	CaseState.say("dice_roll")
	var his: int = await _throw_until_it_counts(1.0, "YOURS", bet)
	if sitting != _sitting:
		return
	var result: BrassDiceLogic.Result = BrassDiceLogic.Result.LOSE
	var line: String = "dice_123"
	if his == BrassDiceLogic.FOUR_FIVE_SIX:
		result = BrassDiceLogic.Result.WIN
		line = "dice_456"
	elif not BrassDiceLogic.is_over(his):
		CaseState.say("dice_point")
		await _pause(0.9)
		if sitting != _sitting:
			return
		var shooters: int = await _throw_until_it_counts(-1.0, "HIS", bet)
		if sitting != _sitting:
			return
		result = BrassDiceLogic.settle(his, shooters)
		line = ["dice_win", "dice_lose", "dice_tie"][result]
	pay(bet, result, line)
	await _pause(1.8)
	if sitting != _sitting:
		return
	if CaseState.scrip < BrassDiceLogic.STAKES[0]:
		leave()
		return
	phase = Phase.WAGER
	change_stake(0)


## Settles up, out loud.
func pay(bet: int, result: BrassDiceLogic.Result, line: String) -> void:
	phase = Phase.PAY
	var knows: bool = CaseState.favor("drop") == CaseState.Favor.DONE
	var back: int = BrassDiceLogic.pays(bet, result, knows)
	if back > 0:
		CaseState.add_scrip(back)
		SoundBank.play_at("coin", global_position + Vector3.UP * TOP, 0.0)
	CaseState.say("dice_tie_paid" if result == BrassDiceLogic.Result.TIE and knows else line)
	card_changed.emit("PAID: %d" % back if back > 0 else "GONE", PackedStringArray())


## Throws, and throws again while it comes to nothing. `side` is +1 from Howard's side of the crate and -1 from the other.
func _throw_until_it_counts(side: float, whose: String, bet: int) -> int:
	var sitting: int = _sitting
	for throw: int in MOST_THROWS:
		card_changed.emit("ON THE CRATE: %d" % bet, PackedStringArray(["%s ..." % whose, "[SPACE] Walk away, and leave it"]))
		await _shake(side)
		if sitting != _sitting:
			return 0
		await _tumble(side)
		if sitting != _sitting:
			return 0
		var value: int = BrassDiceLogic.worth(last_throw)
		card_changed.emit("ON THE CRATE: %d" % bet, PackedStringArray(["%s   %d  %d  %d" % [whose, last_throw[0], last_throw[1], last_throw[2]], "[SPACE] Walk away, and leave it"]))
		if value != BrassDiceLogic.NOTHING:
			return value
		if side > 0.0:
			CaseState.say_if_quiet("dice_nothing")
		await _pause(0.7)
		if sitting != _sitting:
			return 0
	return 1


func _shake(side: float) -> void:
	var over: Vector3 = Vector3(0.0, TOP + 0.24, side * 0.3)
	for die: RigidBody3D in _dice:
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
func _tumble(side: float) -> void:
	for i: int in _dice.size():
		var die: RigidBody3D = _dice[i]
		die.visible = true
		die.freeze = false
		die.global_transform = global_transform * Transform3D(Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU)), Vector3((i - 1) * 0.062, TOP + 0.2 + i * 0.012, side * 0.24))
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
		for die: RigidBody3D in _dice:
			quiet = quiet and die.linear_velocity.length() < 0.03 and die.angular_velocity.length() < 0.25
		still = still + 1 if quiet else 0
		if still < 10 and frames < LONGEST_ROLL:
			continue
		for die: RigidBody3D in _dice:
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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("walk_away") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		leave()
	elif phase == Phase.WAGER:
		if event.is_action_pressed("move_right") or event.is_action_pressed("wager_up"):
			change_stake(1)
		elif event.is_action_pressed("move_left") or event.is_action_pressed("wager_down"):
			change_stake(-1)
		elif event.is_action_pressed("interact") or event.is_action_pressed("fire"):
			roll()


func _show_wager() -> void:
	card_changed.emit("WAGER: %d    PAYS: %d" % [stake(), stake() * BrassDiceLogic.PAYOUT], PackedStringArray([
		"4-5-6 takes it. Then triples, then a pair and a point.", "1-2-3 loses it.", "[A] [D] Five, fifteen or thirty", "[E] Roll", "[SPACE] Walk away"]))


func _make_die(at: Vector3) -> RigidBody3D:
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
	PropLoader.spawn("brass_die", die, GearModels.brass_die)
	die.position = at
	add_child(die)
	die.body_entered.connect(func(_body: Node) -> void:
		if phase == Phase.ROLL and _knocks <= 0.0 and die.linear_velocity.length() > 0.12:
			_knocks = 0.035
			SoundBank.play_at("dice_wood", die.global_position, -7.0, randf_range(0.85, 1.2)))
	return die


func _cup_rest() -> Vector3:
	return Vector3(0.33, TOP, 0.32)


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
