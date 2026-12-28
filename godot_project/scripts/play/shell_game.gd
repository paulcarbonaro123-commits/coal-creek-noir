class_name ShellGame
extends Node3D
## The hustler's oil drum. E sits Howard down, the camera swoops over, and three real cups move about on a real table.
## The node's +Z is the side Howard stands on.

signal card_changed(title: String, rows: PackedStringArray)
signal closed

enum Phase { AWAY, WAGER, SHUFFLE, PICK, REVEAL }

const TOP: float = 0.95
const SPREAD: float = 0.17
const SWOOP: float = 1.1

var phase: Phase = Phase.AWAY
var logic: ShellGameLogic = ShellGameLogic.new()
var stake: int = 1

var _howard: Howard
var _camera: Camera3D
var _light: SpotLight3D
var _cups: Array[Node3D] = []
var _touch: Array[Area3D] = []
var _pea: MeshInstance3D
var _hand: int = 0
## Goes up when Howard leaves, so a shuffle still in flight knows to stop.
var _sitting: int = 0


func _ready() -> void:
	PropLoader.spawn("oil_drum_table", self, StandIns.oil_drum_table)
	var body: StaticBody3D = StaticBody3D.new()
	body.set_meta(&"surface", "metal")
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.44
	shape.height = TOP
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = TOP * 0.5
	body.add_child(collider)
	add_child(body)

	for i: int in ShellGameLogic.CUPS:
		var cup: Node3D = PropLoader.spawn("shot_cup", self, StandIns.shot_cup, Transform3D(Basis.IDENTITY, _place(i)))
		_cups.append(cup)
		var area: Area3D = Area3D.new()
		area.collision_layer = 32
		area.collision_mask = 0
		var ball: SphereShape3D = SphereShape3D.new()
		ball.radius = 0.062
		var touch: CollisionShape3D = CollisionShape3D.new()
		touch.shape = ball
		touch.position.y = 0.045
		area.add_child(touch)
		cup.add_child(area)
		_touch.append(area)
	var round_pea: SphereMesh = SphereMesh.new()
	round_pea.radius = 0.014
	round_pea.height = 0.028
	_pea = MeshKit.instance(round_pea, PBRMaterialLibrary.plain(Color("8c1f16"), 0.35), _place(0) + Vector3.UP * 0.014)
	add_child(_pea)
	_pea.visible = false

	_light = SpotLight3D.new()
	_light.position = Vector3(0.12, 2.35, 0.1)
	_light.rotation.x = -PI * 0.5
	_light.light_color = Color("ffb765")
	_light.light_energy = 4.5
	_light.light_size = 0.05
	_light.spot_range = 3.2
	_light.spot_angle = 34.0
	_light.spot_angle_attenuation = 1.6
	_light.add_to_group(GraphicsSettings.KEY_LAMPS)
	add_child(_light)
	# The lamp it comes from, on a bent bit of conduit clamped to the drum.
	var metal: Material = PBRMaterialLibrary.material("metal")
	for piece: Array in [[Vector3(0.36, 0.5, -0.28), Vector3(0.36, 2.35, -0.28)], [Vector3(0.36, 2.35, -0.28), Vector3(0.12, 2.5, 0.1)]]:
		add_child(MeshKit.instance(MeshKit.bar(piece[0], piece[1], 0.012, 8), metal))
	add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0.13, 0), Vector2(0.1, 0.08), Vector2(0.03, 0.14), Vector2(0, 0.14)]), 20), metal, Vector3(0.12, 2.37, 0.1)))

	_camera = Camera3D.new()
	_camera.fov = 46.0
	_camera.near = 0.03
	_camera.far = 160.0
	add_child(_camera)
	Interactable.ball(self, 0.5, Vector3(0, TOP, 0)).used.connect(sit)
	set_process_unhandled_input(false)


func sit(howard: Howard) -> void:
	if phase != Phase.AWAY:
		return
	_howard = howard
	_howard.hold(true)
	_sitting += 1
	phase = Phase.WAGER
	if CaseState.scrip <= 0:
		# Nobody is stuck at nothing.
		CaseState.add_scrip(2)
		SoundBank.play_at("coin", global_position + Vector3.UP * TOP)
		CaseState.say("hustler_broke")
	else:
		CaseState.say("hustler")
	stake = clampi(stake, 1, maxi(1, logic.most_allowed(CaseState.scrip)))
	_swoop(howard.camera().global_transform, table_view(), howard.camera().fov, 46.0)
	set_process_unhandled_input(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show_wager()


func leave() -> void:
	if phase == Phase.AWAY:
		return
	_sitting += 1
	logic.in_play = false
	phase = Phase.AWAY
	set_process_unhandled_input(false)
	card_changed.emit("", PackedStringArray())
	_settle_cups()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var howard: Howard = _howard
	var home: Tween = _swoop(table_view(), howard.camera().global_transform, 46.0, howard.camera().fov)
	home.finished.connect(func() -> void:
		howard.camera().make_current()
		howard.hold(false)
		closed.emit())


## Where the camera ends up: over Howard's side, looking down at the cups.
func table_view() -> Transform3D:
	var eye: Vector3 = global_transform * Vector3(0, TOP + 0.52, 0.62)
	return Transform3D(Basis.IDENTITY, eye).looking_at(global_transform * Vector3(0, TOP + 0.03, 0.0), Vector3.UP)


func _swoop(from: Transform3D, to: Transform3D, from_fov: float, to_fov: float) -> Tween:
	_camera.global_transform = from
	_camera.fov = from_fov
	_camera.make_current()
	var tween: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(t: float) -> void:
		var at: Transform3D = from.interpolate_with(to, t)
		# A little lift in the middle, so it swoops and doesn't slide.
		at.origin.y += sin(t * PI) * 0.16
		_camera.global_transform = at
		_camera.fov = lerpf(from_fov, to_fov, t), 0.0, 1.0, SWOOP)
	return tween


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
			deal()
	elif phase == Phase.PICK:
		for i: int in ShellGameLogic.CUPS:
			if event.is_action_pressed("choice_%d" % (i + 1)):
				pick(logic.places.find(i))
				return
		if event.is_action_pressed("fire") and event is InputEventMouseButton:
			var cup: int = _cup_under((event as InputEventMouseButton).position)
			if cup >= 0:
				pick(cup)


func change_stake(by: int) -> void:
	stake = clampi(stake + by, 1, maxi(1, logic.most_allowed(CaseState.scrip)))
	SoundBank.play_at("coin", global_position + Vector3.UP * TOP, -14.0, 1.2)
	_show_wager()


func deal() -> void:
	if phase != Phase.WAGER or not CaseState.spend_scrip(stake):
		return
	phase = Phase.SHUFFLE
	card_changed.emit("ON THE DRUM: %d" % stake, PackedStringArray(["[SPACE] Walk away, and leave it"]))
	var sitting: int = _sitting
	var moves: Array[Dictionary] = logic.deal(stake)
	_settle_cups()
	SoundBank.play_at("coin", global_position + Vector3.UP * TOP, -4.0)
	CaseState.say("hustler_deal")
	# Show it, honestly, once.
	_pea.position = _cups[logic.pea_cup].position + Vector3.UP * 0.014
	_pea.visible = true
	await _lift(logic.pea_cup, 0.9)
	if sitting != _sitting:
		return
	_pea.visible = false
	for move: Dictionary in moves:
		await _slide(move)
		if sitting != _sitting:
			return
	phase = Phase.PICK
	card_changed.emit("WHICH ONE?", PackedStringArray(["[1] Left   [2] Middle   [3] Right", "Or click a cup", "[SPACE] Walk away, and leave it"]))


func pick(cup: int) -> void:
	if phase != Phase.PICK or cup < 0:
		return
	phase = Phase.REVEAL
	var sitting: int = _sitting
	var old_tier: int = logic.tier
	var won: int = logic.pick(cup)
	_pea.position = _cups[logic.pea_cup].position + Vector3.UP * 0.014
	_pea.visible = true
	if won > 0:
		CaseState.add_scrip(won)
		SoundBank.play_at("coin", global_position + Vector3.UP * TOP, 0.0)
	card_changed.emit("PAID: %d" % won if won > 0 else "GONE", PackedStringArray())
	CaseState.say("hustler_win" if won > 0 else "hustler_lose")
	await _lift(cup, 1.3)
	if sitting != _sitting:
		return
	if won <= 0:
		await _lift(logic.pea_cup, 1.0)
		if sitting != _sitting:
			return
	_pea.visible = false
	if logic.tier > old_tier:
		CaseState.say("hustler_tier")
	elif CaseState.scrip <= 0:
		CaseState.add_scrip(2)
		CaseState.say("hustler_broke")
	stake = clampi(stake, 1, maxi(1, logic.most_allowed(CaseState.scrip)))
	phase = Phase.WAGER
	_show_wager()


func _show_wager() -> void:
	card_changed.emit("WAGER: %d    PAYS: %d" % [stake, stake * ShellGameLogic.PAYOUT], PackedStringArray([
		"[A] [D] Change it   (up to %d)" % logic.most_allowed(CaseState.scrip), "[E] Deal", "[SPACE] Walk away"]))


func _place(at: int) -> Vector3:
	return Vector3((at - 1) * SPREAD, TOP, 0.06)


func _settle_cups() -> void:
	for i: int in _cups.size():
		_cups[i].position = _place(i)
		_cups[i].rotation = Vector3.ZERO
	logic.places = [0, 1, 2]
	_pea.visible = false


func _lift(cup: int, seconds: float) -> void:
	var node: Node3D = _cups[cup]
	var rest: Vector3 = node.position
	var tween: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "position", rest + Vector3(0, 0.1, -0.05), 0.24)
	tween.parallel().tween_property(node, "rotation:x", -0.5, 0.24)
	tween.tween_interval(seconds)
	tween.tween_property(node, "position", rest, 0.2)
	tween.parallel().tween_property(node, "rotation:x", 0.0, 0.2)
	tween.tween_callback(func() -> void: SoundBank.play_at("cup", global_transform * rest, -5.0))
	await tween.finished


func _slide(move: Dictionary) -> void:
	var a: int = move["a"]
	var b: int = move["b"]
	var feint: bool = move["feint"]
	var seconds: float = move["seconds"]
	var from_a: Vector3 = _place(logic.places[a])
	var from_b: Vector3 = _place(logic.places[b])
	_hand = 1 - _hand
	var bow: float = 0.085 if _hand == 0 else -0.085
	var reach: float = 0.42 if feint else 1.0
	SoundBank.play_at("cup", global_transform * from_a, -12.0, randf_range(0.8, 1.1))
	if feint:
		CaseState.say_if_quiet("hustler_feint")
	var tween: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var draw: Callable = func(t: float) -> void:
		var lean: Vector3 = Vector3(0, 0, sin(t * PI) * bow)
		_cups[a].position = from_a.lerp(from_b, t) + lean
		_cups[b].position = from_b.lerp(from_a, t) - lean
	if feint:
		tween.tween_method(draw, 0.0, reach, seconds * 0.55)
		tween.tween_method(draw, reach, 0.0, seconds * 0.45)
	else:
		tween.tween_method(draw, 0.0, 1.0, seconds)
		logic.swap(a, b)
	await tween.finished


func _cup_under(point: Vector2) -> int:
	var from: Vector3 = _camera.project_ray_origin(point)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + _camera.project_ray_normal(point) * 3.0, 32)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return -1 if hit.is_empty() else _touch.find(hit["collider"] as Area3D)
