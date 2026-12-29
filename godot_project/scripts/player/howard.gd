class_name Howard
extends CharacterBody3D
## Howard Roarke, fifty-one, in a good coat. He has weight: no double jump, no dash. He speeds up fast, stops faster, and dips when he lands.

signal reach_changed(in_reach: bool)
## The small line under the dot at a pipe, a ladder or a wire. "" when there is nothing to hold.
signal grip_changed(label: String)
## Nothing left. Zone sees to the rest.
signal knocked_out

const WALK: float = 3.1
const RUN: float = 5.0
const CROUCH: float = 1.55
const ACCELERATION: float = 13.0
const FRICTION: float = 9.0
const STOP_SPEED: float = 2.4
const AIR_ACCELERATION: float = 2.2
const GRAVITY: float = 24.0
const JUMP: float = 6.4
const COYOTE: float = 0.1
const STEP: float = 0.35
const RADIUS: float = 0.3
const TALL: float = 1.85
const LOW: float = 1.15
const EYE_BELOW_CROWN: float = 0.12
const REACH: float = 2.2
const KICK_REACH: float = 2.3
const KICK_STRIKE: float = 0.17
const KICK_COOLDOWN: float = 0.95
const KICK_SHOVE: float = 7.5
## With a steel shank in the sole.
const SHANK_SHOVE: float = 12.0
## At arm's length, and how long they think about it.
const HOOK_REACH: float = 1.7
const HOOK_COOLDOWN: float = 1.3
const HOOK_SITS: float = 9.0
## No gun in his hand this close to somebody's children.
const CHILDREN_NEAR: float = 18.0
const RELOAD: float = 1.8
const QUICK_RELOAD: float = 0.75
const TOSS: float = 9.5
const FIRE_DELAY: float = 0.5
const ROUNDS: int = 6
## The revolver by version: how far a shot carries, how loud and how high it sounds, how hard it kicks, and how bright it is.
## V3 has the suppressor on it: next to no flash, and nobody further off than a card table hears it.
const SHOTS: Dictionary[int, Array] = {1: [50.0, 6.0, 1.0, 1.0, 7.0], 2: [60.0, 6.0, 0.85, 1.3, 9.0], 3: [3.5, -5.0, 1.0, 0.75, 0.05]}
const SUPPRESSED: int = 3
const FLASH_REACH: float = 15.0
const FLASH_COOLDOWN: float = 2.6
const QUICK_FLASH: float = 1.1
## Below this there is no town. He is put back where he last stood.
const BOTTOM: float = -7.0
## What a shove from a man who means it takes out of a hundred. Three close together and he goes down.
const SHOVE_HURTS: float = 33.4
## Left alone this long he starts to get his breath back, to the end of whatever bar he's in and no further. The rest of it is in the pipe, or in a field kit.
const SHAKES_OFF: float = 14.0
const BREATH_BACK: float = 3.0
const SETTLES: float = 3.5
## Seconds of looking at nothing in particular, for a bar.
const PIPE_BAR: float = 4.5
const PIPE_SETTLES: float = 14.0
const PIPE_LIGHTS: float = 1.1
## Nobody lights a pipe with somebody this close looking for him.
const NOT_NOW: float = 26.0
## He can drop this far onto two good shoes. More costs a bar, a roof or the top of a pole costs two, and there's no walking away from a water tank.
const DROP: float = 3.8
const ROOF: float = 6.45
const TOO_HIGH: float = 12.5
## Between landing and saying something about it.
const GETS_WIND: float = 1.1
## Bars back from a field kit, and how long it takes with cold hands.
const KIT_MENDS: int = 2
const KIT_TAKES: float = 1.5
const THROW: float = 14.5
## Where his hands are, from his eyes: the gun low on the right, the lamp low on the left.
const GUN_AT: Vector3 = Vector3(0.15, -0.165, -0.36)
const LAMP_AT: Vector3 = Vector3(-0.2, -0.2, -0.4)
## How the gun sits in the glove, and how the other fist turns to hold a lamp level.
const GUN_IN_HAND: Vector3 = Vector3(0, 0, 0)
const LAMP_FIST: Vector3 = Vector3(1.35, 0, 0)
## A brick in the left hand, and the pipe near his chin.
const CARRY_AT: Vector3 = Vector3(-0.24, -0.22, -0.46)
const PIPE_AT: Vector3 = Vector3(-0.05, -0.165, -0.34)
## A paper cup, out of the picture and at his mouth, and how long it takes to get there.
const CUP_LOW: Vector3 = Vector3(0.2, -0.5, -0.34)
const CUP_HIGH: Vector3 = Vector3(0.05, -0.15, -0.34)
const CUP_UP: float = 0.45
const CUP_GRIP: float = 0.16
const RAISE: float = 0.32
const LIGHTS_OUT: float = 14.0
const DAZZLE: float = 6.0

## What a boot sounds like, and how far it carries at a walk.
const SURFACES: Dictionary[String, Array] = {
	"asphalt": ["step_asphalt", 6.0], "concrete": ["step_concrete", 6.5], "dirt": ["step_dirt", 4.5], "snow": ["step_snow", 7.0],
	"tile": ["step_tile", 7.5], "metal": ["step_metal", 11.0], "wood": ["step_wood", 6.0],
}

var crouching: bool = false
var high: HighMoves
var hands: ClimbingHands
## The pipe or ladder he is on, if he is on one.
var climbing: Climbable:
	get:
		return high.pipe
var rounds: int = ROUNDS

var _busy: int = 0
var _head: Node3D
var _camera: Camera3D
var _shape: CylinderShape3D
var _collider: CollisionShape3D
var _ray: RayCast3D
var _lamp: SpotLight3D
var _feet: AudioStreamPlayer3D
var _hand: Node3D
var _held: Node3D
var _arm: FirstPersonArm
## The other hand, and the lamp in it.
var _lamp_hand: Node3D
var _lamp_held: Node3D
var _hook_hand: Node3D
var _hook_wait: float = 0.0
## What he picked up off the ground, as a StreetClutter.Kind, or -1.
var carrying: int = -1
var smoking: bool = false
## A line about why not, somewhere he'd never draw it. "" anywhere else.
var keeps_it_holstered: String = ""
var _carry_hand: Node3D
var _carry_held: Node3D
var _briar: BriarPipe
var _smoke_time: float = 0.0
## Seconds of gauze left, and whatever tool is in his hands.
var _patching: float = 0.0
var _tool_hand: Node3D
var _tool_tween: Tween
var _tool_grip: FirstPersonArm
var knockout: KnockoutRig
## 0 is here, and 1 is a long way off, with the pipe going.
var _gaze: float = 0.0
## 0 is down by his side, 1 is up. Each hand takes a moment.
var _gun_up: float = 0.0
var _lamp_up: float = 0.0
var _breath: float = 0.0
var _boot: Node3D
var _drawn: bool = false

var _pitch: float = 0.0
var _height: float = TALL
var _view_lag: float = 0.0
var _dip: float = 0.0
## How long until he starts to get his breath back.
var _sore: float = 0.0
var _dip_speed: float = 0.0
var _bob: float = 0.0
var _stride: float = 0.0
var _since_floor: float = 0.0
var _fall_speed: float = 0.0
var _offer: String = ""
var _last_safe: Vector3
var _safe_wait: float = 0.0
var _kick_wait: float = 0.0
var _fire_wait: float = 0.0
## The gun's kick: x is back, y is up, z is the twist of it. A spring brings it home, a little past, and home again.
var _recoil: Vector3 = Vector3.ZERO
var _recoil_speed: Vector3 = Vector3.ZERO
var _view_kick: float = 0.0
var _muzzle: OmniLight3D
var _flare: MeshInstance3D
var _flare_left: float = 0.0
var _flare_peak: float = 0.0
var _flare_look: StandardMaterial3D
var _was_in_reach: bool = false
## Flashes ready to go. One, or two with a spare battery.
var _flashes: float = 1.0
var _reloading: bool = false


func _ready() -> void:
	add_to_group(&"howard")
	collision_layer = 2
	collision_mask = 1 | 4 | StreetClutter.HEAVY
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(48.0)
	# Flat-bottomed, so a curb is a step and not a slope.
	_shape = CylinderShape3D.new()
	_shape.radius = RADIUS
	_shape.height = TALL
	_collider = CollisionShape3D.new()
	_collider.shape = _shape
	_collider.position.y = TALL * 0.5
	add_child(_collider)

	_head = Node3D.new()
	_head.position.y = TALL - EYE_BELOW_CROWN
	add_child(_head)
	_camera = Camera3D.new()
	_camera.fov = 72.0
	_camera.near = 0.04
	_camera.far = 160.0
	_head.add_child(_camera)
	_camera.make_current()

	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0, 0, -REACH)
	_ray.collide_with_areas = true
	_ray.collision_mask = 1 | 4 | StreetClutter.HEAVY | Interactable.LAYER
	_ray.add_exception(self)
	_camera.add_child(_ray)

	_lamp = SpotLight3D.new()
	_lamp.position = Vector3(0.22, -0.2, 0.0)
	_lamp.visible = true
	_lamp.light_energy = 0.0
	_lamp.light_volumetric_fog_energy = 0.7
	_lamp.light_cull_mask = 0xFFFFFFFF & ~FirstPersonArm.LAYER
	_lamp.add_to_group(GraphicsSettings.EXTRA_LAMPS)
	_camera.add_child(_lamp)
	_fit_lamp()

	_feet = SoundBank.make_speaker("step_asphalt", -9.0, 18.0)
	_feet.max_polyphony = 3
	add_child(_feet)

	_hand = Node3D.new()
	_hand.position = GUN_AT
	_camera.add_child(_hand)
	_arm = FirstPersonArm.make()
	_hand.add_child(_arm)
	_lamp_hand = Node3D.new()
	_lamp_hand.visible = false
	_camera.add_child(_lamp_hand)
	var fist: FirstPersonArm = FirstPersonArm.make(true)
	fist.rotation = LAMP_FIST
	_lamp_hand.add_child(fist)
	_hook_hand = Node3D.new()
	_hook_hand.visible = false
	_camera.add_child(_hook_hand)
	_hook_hand.add_child(FirstPersonArm.make(true))
	knockout = KnockoutRig.new()
	add_child(knockout)
	knockout.fit(_hook_hand)
	_hold_lamp()
	hands = ClimbingHands.new()
	hands.of = self
	_camera.add_child(hands)
	_carry_hand = Node3D.new()
	_carry_hand.visible = false
	_carry_hand.position = CARRY_AT
	_camera.add_child(_carry_hand)
	var grasp: FirstPersonArm = FirstPersonArm.make(true)
	grasp.rotation = LAMP_FIST
	_carry_hand.add_child(grasp)
	_briar = BriarPipe.new()
	_briar.position = PIPE_AT
	_briar.visible = false
	_camera.add_child(_briar)
	_tool_hand = Node3D.new()
	_tool_hand.visible = false
	_camera.add_child(_tool_hand)
	var grip: FirstPersonArm = FirstPersonArm.make()
	_tool_hand.add_child(grip)
	grip.close_fist()
	_tool_grip = grip
	_muzzle = OmniLight3D.new()
	_muzzle.light_color = Color("ffb765")
	_muzzle.light_energy = 0.0
	_muzzle.omni_range = 9.0
	_muzzle.light_volumetric_fog_energy = 1.5
	_hand.add_child(_muzzle)
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(0.26, 0.26)
	_flare_look = PBRMaterialLibrary.glint().duplicate() as StandardMaterial3D
	_flare = MeshKit.instance(card, _flare_look)
	_flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flare.visible = false
	_hand.add_child(_flare)
	_hold_revolver()
	_boot = Node3D.new()
	_boot.visible = false
	_camera.add_child(_boot)
	PropLoader.spawn("howard_boot", _boot, StandIns.howard_boot, Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3.ZERO))
	CaseState.gear_evolved.connect(_on_gear_evolved)
	high = HighMoves.new()
	add_child(high)
	high.watch(self)
	_last_safe = global_position


func _unhandled_input(event: InputEvent) -> void:
	if is_busy():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var move: Vector2 = (event as InputEventMouseMotion).relative * 0.0022 * GraphicsSettings.sensitivity
		rotation.y -= move.x
		_pitch = clampf(_pitch - move.y * (-1.0 if GraphicsSettings.invert_y else 1.0), -1.5, 1.5)
	elif event.is_action_pressed("interact"):
		var thing: Interactable = in_reach()
		# Up a pole, a thing in reach comes before climbing down.
		if thing == null or (high.is_aloft() and high.perch == null):
			high.tap()
		else:
			thing.use(self)
	elif event.is_action_pressed("crouch_toggle"):
		_set_crouch(not crouching)
	elif event.is_action_pressed("lamp"):
		_lamp.light_energy = 0.0 if _lamp.light_energy > 0.0 else _lamp_power()
		SoundBank.play_at("dry_fire", eye_position(), -18.0, 1.3)
	elif event.is_action_pressed("arc_flash"):
		arc_flash()
	elif event.is_action_pressed("kick"):
		kick()
	elif event.is_action_pressed("disarm"):
		collar_hook()
	elif event.is_action_pressed("draw_revolver") and not keeps_it_holstered.is_empty():
		CaseState.say_if_quiet(keeps_it_holstered)
	elif event.is_action_pressed("draw_revolver") and not _drawn and children_about():
		CaseState.say_if_quiet("kids_gun")
	elif event.is_action_pressed("draw_revolver"):
		_drawn = not _drawn
		SoundBank.play_at("step_dirt", eye_position(), -24.0, 1.5)
	elif event.is_action_pressed("smoke_pipe"):
		smoke(not smoking)
	elif event.is_action_pressed("medkit"):
		use_medkit()
	elif event.is_action_pressed("fire"):
		if carrying >= 0:
			throw_it()
		else:
			fire()
	elif event.is_action_pressed("reload"):
		_reload()
	elif event.is_action_pressed("decoy"):
		toss_decoy()


# ---------------------------------------------------------------- who has him
## Cards, maps and cutscenes hold him still. Each hold needs its own release.
func hold(still: bool) -> void:
	_busy = maxi(0, _busy + (1 if still else -1))
	smoke(false)
	if is_busy():
		velocity.x = 0.0
		velocity.z = 0.0
		_hand.visible = false
		_lamp_hand.visible = false
		_set_in_reach(false)
		_set_offer("")


## Where he last had both feet on something.
func last_safe() -> Vector3:
	return _last_safe


func is_busy() -> bool:
	return _busy > 0


func eye_position() -> Vector3:
	return _camera.global_position


func look_direction() -> Vector3:
	return -_camera.global_basis.z


## Drawn, and pointed at that spot: near enough that whoever is standing there would take it personally.
func is_aiming_at(spot: Vector3, reach: float) -> bool:
	if not _drawn or high.hands_full() or is_busy():
		return false
	var to: Vector3 = spot - eye_position()
	return to.length() < reach and look_direction().angle_to(to) < maxf(0.07, atan2(0.35, to.length()))


## Somebody's two hands in the chest, or something worse.
func take_shove(push: Vector3, hurts: float = SHOVE_HURTS) -> void:
	velocity += push
	_dip_speed -= 1.1
	_view_kick += 0.05
	if not is_busy():
		hurt(hurts)


## `how_much` out of a hundred. The vest takes it first, unless it's the ground. It rattles him, too. At nothing, he goes down.
func hurt(how_much: float, vest: bool = true) -> void:
	if is_busy() or how_much <= 0.0 or CaseState.health <= 0.0:
		return
	smoke(false)
	_sore = SHAKES_OFF
	CaseState.composure = maxf(0.0, CaseState.composure - how_much * 0.6)
	var soaked: float = minf(CaseState.armor, how_much) if vest else 0.0
	CaseState.armor -= soaked
	if soaked > 0.0:
		SoundBank.play_flat("step_dirt", -4.0, 0.6)
	CaseState.health = maxf(0.0, CaseState.health - (how_much - soaked))
	if CaseState.health <= 0.5:
		CaseState.health = 0.0
		knocked_out.emit()


## The knockout. See KnockoutRig, which has the hand, the sky and the raven.
func go_down() -> void:
	high.let_go(Vector3.ZERO)
	drop_it()
	await knockout.play(self)


## Standing at `at`, facing `turn`, as if he'd been there all along.
func put_at(at: Vector3, turn: float) -> void:
	velocity = Vector3.ZERO
	global_position = at
	rotation.y = turn
	_last_safe = at


## On his feet at `at`, facing `toward`, with nothing in his hands and nothing missing from his pockets.
func wake_at(at: Vector3, toward: Vector3) -> void:
	high.let_go(Vector3.ZERO)
	velocity = Vector3.ZERO
	global_position = at
	_last_safe = at
	_set_crouch(false)
	_drawn = false
	knockout.over()
	_sore = 0.0
	CaseState.health = 100.0
	CaseState.composure = 100.0
	if CaseState.has_mod("vest"):
		CaseState.armor = CaseState.BAR
	drop_it()
	look_at_point(toward)
	_dip = -0.35


## Up, a good mouthful while it's too hot for one, and what comes after that.
func drink_coffee(seconds: float = HighMoves.WARM_FOR) -> void:
	_dip_speed -= 0.25
	smoke(false)
	high.warm_up(seconds)
	_raise_cup()
	_mouthfuls("slurp", [CUP_UP])
	_mouthfuls("warm_sigh", [CUP_UP + 0.75])


func _raise_cup() -> void:
	if high.is_aloft() or is_busy():
		return
	var tween: Tween = _take_tool("coffee_cup", Transform3D(Basis.IDENTITY, Vector3(-0.004, -0.018, -0.008)))
	_tool_grip.open_hand(true, CUP_GRIP)
	_tool_hand.position = CUP_LOW
	_tool_hand.rotation = Vector3(0.0, 0.35, 0.0)
	tween.tween_property(_tool_hand, "position", CUP_HIGH, CUP_UP).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_tool_hand, "rotation:x", 0.75, CUP_UP + 0.1)
	tween.tween_interval(0.4)
	tween.tween_property(_tool_hand, "rotation:x", 0.0, 0.3)
	tween.parallel().tween_property(_tool_hand, "position", CUP_LOW.lerp(CUP_HIGH, 0.45), 0.35)
	tween.tween_interval(0.5)
	tween.tween_property(_tool_hand, "position", CUP_LOW, 0.35).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: _tool_hand.visible = false)


## Standing up, out of paper.
func eat(seconds: float) -> void:
	_dip_speed -= 0.25
	high.warm_up(seconds, "fed")
	_mouthfuls("bite", [0.25, 1.9])
	_mouthfuls("chew", [0.95, 2.7])


## Quietly. He was brought up over a dry cleaner's.
func _mouthfuls(sound: String, when: Array[float]) -> void:
	for wait: float in when:
		create_tween().tween_callback(func() -> void: SoundBank.play_at(sound, eye_position() + Vector3.DOWN * 0.1, -11.0, randf_range(0.94, 1.05))).set_delay(wait)


## Knees. Called when he comes down on something narrow.
func cushion(speed: float) -> void:
	_dip_speed -= speed


## Part of the way round to face `yaw`, and up to `pitch`: 1 is all of it. For a hand on a rung.
func ease_view(yaw: float, pitch: float, by: float) -> void:
	rotation.y = lerp_angle(rotation.y, yaw, clampf(by, 0.0, 1.0))
	_pitch = lerpf(_pitch, pitch, clampf(by, 0.0, 1.0))


func camera() -> Camera3D:
	return _camera


func look_at_point(target: Vector3) -> void:
	var to: Vector3 = target - (global_position + Vector3.UP * _head.position.y)
	rotation.y = atan2(-to.x, -to.z)
	_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.5, 1.5)
	_head.rotation.x = _pitch


func in_reach() -> Interactable:
	_ray.force_raycast_update()
	var hit: Interactable = _ray.get_collider() as Interactable
	return hit if hit != null and hit.enabled else null


func surface_below() -> String:
	var from: Vector3 = global_position + Vector3.UP * 0.25
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.7, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return "asphalt"
	return str((hit["collider"] as Object).get_meta(&"surface", "asphalt"))


# ---------------------------------------------------------------- every frame
func _process(delta: float) -> void:
	_kick_wait = maxf(0.0, _kick_wait - delta)
	if _drawn and children_about():
		_drawn = false
		CaseState.say_if_quiet("kids_gun")
	_hook_wait = maxf(0.0, _hook_wait - delta)
	_mend(delta)
	_fire_wait = maxf(0.0, _fire_wait - delta)
	_flashes = minf(1.0 + (1.0 if CaseState.has_mod("battery") else 0.0) + (1.0 if CaseState.has_mod("battery_heater") else 0.0), _flashes + delta / (QUICK_FLASH if CaseState.has_mod("copper_coil") else FLASH_COOLDOWN))
	_height = lerpf(_height, LOW if crouching else TALL, 1.0 - exp(-12.0 * delta))
	_view_lag = lerpf(_view_lag, 0.0, 1.0 - exp(-14.0 * delta))
	for i: int in 2:
		_dip_speed += (-190.0 * _dip - 24.0 * _dip_speed) * delta * 0.5
		_dip += _dip_speed * delta * 0.5
	_dip = clampf(_dip, -0.35, 0.1)
	for i: int in 3:
		_recoil_speed += (_recoil * -420.0 - _recoil_speed * 24.0) * delta / 3.0
		_recoil += _recoil_speed * delta / 3.0
	_view_kick = lerpf(_view_kick, 0.0, 1.0 - exp(-8.0 * delta))
	_fade_flare(delta)
	var pace: float = clampf(Vector2(velocity.x, velocity.z).length() / RUN, 0.0, 1.0) if is_on_floor() else 0.0
	var sway: Vector2 = Vector2(cos(_bob * 0.5) * 0.014, -absf(sin(_bob * 0.5)) * 0.032) * pace
	_head.position.y = lerpf(_height - EYE_BELOW_CROWN + _view_lag + _dip, 0.24, knockout.sunk)
	_gaze = move_toward(_gaze, 1.0 if smoking and _smoke_time > PIPE_LIGHTS else 0.0, delta * 0.5)
	# With the pipe going, his eyes find somewhere over the roofs, and don't stay there either.
	var drifts: float = smoothstep(0.0, 1.0, _gaze)
	_head.rotation.x = lerpf(_pitch + _dip * 0.18, KnockoutRig.UP, knockout.tip) + drifts * (0.035 + sin(_smoke_time * 0.41) * 0.022)
	_camera.rotation.y = drifts * sin(_smoke_time * 0.29) * 0.045
	_camera.position = Vector3(sway.x + high.lean, sway.y, 0.0)
	_camera.rotation.x = _view_kick + high.nod
	_camera.rotation.z = -sway.x * 0.25 + high.roll + _recoil.z * 0.06 + knockout.sunk * 0.2 + drifts * sin(_smoke_time * 0.21) * 0.008
	# With the pipe going, everything stands off a little.
	_camera.fov = lerpf(_camera.fov, 66.0 if smoking and _smoke_time > PIPE_LIGHTS else 72.0, 1.0 - exp(-1.2 * delta))
	_breath += delta
	# Slower than a clock and never the same way twice. He is fifty-one, and it's cold.
	var drift: Vector3 = Vector3(sin(_breath * 0.83) * 0.0022 + sin(_breath * 0.37) * 0.0016, sin(_breath * 1.35) * 0.0034, 0.0) * lerpf(3.2, 1.0, CaseState.composure / 100.0)
	var free: bool = not is_busy() and not high.hands_full() and _patching <= 0.0
	_gun_up = move_toward(_gun_up, 1.0 if _drawn and free else 0.0, delta / RAISE)
	_lamp_up = move_toward(_lamp_up, 1.0 if _lamp.light_energy > 0.0 and free and carrying < 0 and not smoking else 0.0, delta / RAISE)
	var gun: float = 1.0 - smoothstep(0.0, 1.0, _gun_up)
	var carry: Vector3 = Vector3(sway.x * 0.7, sway.y * 0.5 + _dip * 0.3, 0.0) + drift
	_hand.position = GUN_AT + carry + Vector3(gun * 0.07, _recoil.y * 0.1 - gun * 0.3, _recoil.x + gun * 0.1)
	_hand.rotation = Vector3(_recoil.y - (0.7 if _reloading else 0.0) - gun * 0.9 + drift.y * 1.5, gun * -0.25 + drift.x * 2.0, _recoil.z + gun * 0.35)
	_hand.visible = _gun_up > 0.0 and free
	var lamp: float = 1.0 - smoothstep(0.0, 1.0, _lamp_up)
	_lamp_hand.position = LAMP_AT + Vector3(-carry.x, carry.y, 0.0) + Vector3(-lamp * 0.08, -lamp * 0.32, lamp * 0.05)
	_lamp_hand.rotation = Vector3(-lamp * 0.6, 0.0, -lamp * 0.3)
	_lamp_hand.visible = _lamp_up > 0.0 and free
	_carry_hand.visible = carrying >= 0 and free
	_carry_hand.position = CARRY_AT + Vector3(-carry.x, carry.y, 0.0)
	if not is_busy():
		var near: bool = in_reach() != null and not high.is_aloft()
		_set_in_reach(near)
		_set_offer("" if near else high.offer())


func _physics_process(delta: float) -> void:
	if high.step(delta):
		_since_floor = COYOTE
		_fall_speed = 0.0
		return
	if global_position.y < BOTTOM:
		global_position = _last_safe + Vector3.UP * 0.1
		velocity = Vector3.ZERO
	var wish: Vector2 = Vector2.ZERO if is_busy() else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if Input.is_action_just_released("crouch_hold") and crouching:
		_set_crouch(false)
	elif Input.is_action_just_pressed("crouch_hold") and not is_busy():
		_set_crouch(true)
	var direction: Vector3 = (global_basis * Vector3(wish.x, 0.0, wish.y))
	direction.y = 0.0
	var top_speed: float = CROUCH if crouching else (RUN if Input.is_action_pressed("run") and wish.y < 0.1 else WALK)
	var grounded: bool = is_on_floor()
	_since_floor = 0.0 if grounded else _since_floor + delta
	_steer(direction.limit_length(1.0), top_speed, grounded, delta)

	if not grounded:
		velocity.y -= GRAVITY * delta
	if not is_busy() and Input.is_action_just_pressed("jump") and not crouching:
		if high.try_mantle(direction):
			return
		if _since_floor < COYOTE:
			velocity.y = JUMP
			_since_floor = COYOTE
	_fall_speed = -velocity.y

	var before: float = global_position.y
	if grounded and velocity.y <= 0.0:
		_step_up(delta)
	move_and_slide()
	StreetClutter.brush_past(self)
	# Going up or down a step, the body jumps and the eyes don't.
	if grounded and is_on_floor():
		_view_lag = clampf(_view_lag + before - global_position.y, -0.45, 0.45)
	if not grounded and is_on_floor():
		_land(_fall_speed)
	_footsteps(delta)
	_safe_wait = _safe_wait + delta if is_on_floor() else 0.0
	if _safe_wait > 0.4:
		_safe_wait = 0.0
		_last_safe = global_position


## Friction first, then a push along the wish: the old Valve pair, so stopping is a decision and starting has weight.
func _steer(wish: Vector3, top_speed: float, grounded: bool, delta: float) -> void:
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if grounded:
		var speed: float = flat.length()
		if speed > 0.001:
			var drop: float = (maxf(speed, STOP_SPEED) if wish.is_zero_approx() else speed) * FRICTION * delta
			flat *= maxf(0.0, speed - drop) / speed
	if not wish.is_zero_approx():
		var along: Vector3 = wish.normalized()
		var limit: float = top_speed * wish.length()
		var push: float = minf(limit - flat.dot(along), (ACCELERATION if grounded else AIR_ACCELERATION) * top_speed * delta)
		if push > 0.0:
			flat += along * push
	velocity.x = flat.x
	velocity.z = flat.z


## Curbs and stairs: if the way is blocked at the feet and clear one step up, stand on the step.
func _step_up(delta: float) -> void:
	var move: Vector3 = Vector3(velocity.x, 0.0, velocity.z) * delta
	if move.length_squared() < 0.000001 or not test_move(global_transform, move):
		return
	var rise: Vector3 = Vector3.UP * STEP
	if test_move(global_transform, rise):
		return
	var ahead: Vector3 = move.normalized() * maxf(move.length(), 0.08)
	var raised: Transform3D = global_transform.translated(rise)
	if test_move(raised, ahead):
		return
	var landing: KinematicCollision3D = KinematicCollision3D.new()
	if not test_move(raised.translated(ahead), -rise, landing):
		return
	if landing.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return
	var gained: float = STEP - landing.get_travel().length()
	if gained > 0.01:
		global_position.y += gained + 0.005


func _land(speed: float) -> void:
	if speed < 2.5:
		return
	_dip_speed = -minf(2.4, speed * 0.22)
	var soft: bool = CaseState.has_mod("grip_liners")
	var fell: float = speed * speed / (2.0 * GRAVITY)
	if fell > DROP and CaseState.has_mod("insoles"):
		# He comes down like something that was meant to.
		SoundBank.play_at("rubber_thump", global_position, 1.0, randf_range(0.94, 1.05))
		_dip_speed = -1.5
		CaseState.think_once("insoles_land")
	elif fell > DROP:
		SoundBank.play_at("bone_thud", global_position, 0.0, randf_range(0.92, 1.04))
		SoundBank.play_at("crunch", global_position, 2.0, 0.55)
		# The wind goes out of him, and it's a while before there's a remark in it.
		SoundBank.play_at((SoundBank.GROANS["winded"] as Array).pick_random(), eye_position() + Vector3.DOWN * 0.1, -3.0, randf_range(0.9, 0.96))
		var bars: int = falling_costs(fell)
		_dip_speed = -3.4 - bars * 0.8
		_recoil_speed += Vector3(0.0, 0.0, 9.0 * (1.0 if randf() < 0.5 else -1.0))
		_view_kick -= 0.08 + bars * 0.05
		if bars > 1:
			SoundBank.play_at("land", global_position, 4.0, 0.55)
		if bars < CaseState.MAX_HEALTH_BARS:
			create_tween().tween_callback(func() -> void:
				if not is_busy():
					CaseState.say_if_quiet("roof_drop" if bars > 1 else "fall_hard")).set_delay(GETS_WIND)
		hurt(bars * CaseState.BAR + 0.1 * (bars / 3), false)
	SoundBank.play_at("land", global_position, -10.0 + minf(speed, 9.0) - (9.0 if soft else 0.0))
	CaseState.make_noise(global_position, minf(16.0, speed * 1.6) * (0.35 if soft else 1.0) * EnvironmentRig.value("steps"))


## In bars, for a drop of so many meters.
static func falling_costs(fell: float) -> int:
	return 0 if fell <= DROP else (1 if fell < ROOF else (2 if fell < TOO_HIGH else 3))


func _footsteps(delta: float) -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or speed < 0.4:
		_stride = minf(_stride, 0.35)
		return
	var length: float = 0.62 if crouching else lerpf(0.78, 1.15, clampf((speed - WALK) / (RUN - WALK), 0.0, 1.0))
	_stride += speed * delta
	_bob += speed * delta / length * TAU
	if _stride < length:
		return
	_stride = 0.0
	var surface: Array = SURFACES.get(surface_below(), SURFACES["asphalt"])
	var weight: float = 0.35 if crouching else clampf(speed / WALK, 0.6, 1.7)
	_feet.stream = SoundBank.stream(surface[0])
	_feet.volume_db = -12.0 + linear_to_db(weight)
	_feet.pitch_scale = randf_range(0.92, 1.08)
	_feet.play()
	CaseState.make_noise(global_position, float(surface[1]) * weight * (0.45 if crouching else 1.0) * EnvironmentRig.value("steps"))


func _set_crouch(down: bool) -> void:
	if down == crouching:
		return
	if not down and test_move(global_transform, Vector3.UP * (TALL - LOW)):
		return
	crouching = down
	_shape.height = LOW if down else TALL
	_collider.position.y = _shape.height * 0.5


func _set_in_reach(now: bool) -> void:
	if now != _was_in_reach:
		_was_in_reach = now
		reach_changed.emit(now)


func _set_offer(label: String) -> void:
	if label != _offer:
		_offer = label
		grip_changed.emit(label)


# ---------------------------------------------------------------- his own skin
## Breath first, up to a point. Nerves after that. Hunger in a small cage slows both of them down.
func _mend(delta: float) -> void:
	var settle: float = CaseState.composure_regen()
	var hunted: bool = _is_hunted()
	_sore = maxf(0.0, _sore - delta * settle)
	if hunted:
		CaseState.composure = maxf(0.0, CaseState.composure - 2.5 * delta)
	elif _sore <= 0.0:
		CaseState.composure = minf(100.0, CaseState.composure + SETTLES * settle * delta)
		var bar_ends: float = ceilf(CaseState.health / CaseState.BAR - 0.01) * CaseState.BAR
		CaseState.health = minf(minf(100.0, bar_ends), CaseState.health + BREATH_BACK * settle * delta) if CaseState.health < bar_ends and not smoking else CaseState.health
	if _patching > 0.0:
		_patching -= delta
		if _patching <= 0.0:
			_patched_up()
	if not smoking:
		return
	_smoke_time += delta
	var stirs: bool = Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.1
	if hunted or stirs or not is_on_floor() or Vector2(velocity.x, velocity.z).length() > 0.7:
		smoke(false)
		return
	var better: float = CaseState.BAR / PIPE_BAR * delta
	if CaseState.health >= 100.0 and CaseState.has_mod("vest"):
		CaseState.armor = minf(CaseState.BAR, CaseState.armor + better)
	CaseState.health = minf(100.0, CaseState.health + better)
	CaseState.composure = minf(100.0, CaseState.composure + PIPE_SETTLES * delta)


func _is_hunted() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"lookouts"):
		if (node as StreetGoon).is_angry() and (node as StreetGoon).global_position.distance_to(global_position) < NOT_NOW:
			return true
	return false


## P: his father's pipe. Only standing still, and only when nobody is after him. Moving puts it away.
func smoke(lit: bool) -> bool:
	if lit == smoking:
		return false
	if not lit:
		smoking = false
		_briar.put_away()
		return true
	if is_busy() or high.is_aloft() or not is_on_floor() or Vector2(velocity.x, velocity.z).length() > 0.7:
		return false
	if _is_hunted():
		CaseState.say_if_quiet("briar_not_now")
		return false
	smoking = true
	_smoke_time = 0.0
	_drawn = false
	_briar.light_up(PIPE_LIGHTS)
	CaseState.say_if_quiet("briar")
	return true


## H: gauze and tape, wherever he is and whoever is after him. Both hands, for a second and a half.
func use_medkit() -> bool:
	if _patching > 0.0 or is_busy() or high.hands_full():
		return false
	if CaseState.medkits <= 0:
		CaseState.say_if_quiet("medkit_none")
		return false
	if CaseState.health >= 100.0 and (CaseState.armor >= CaseState.BAR or not CaseState.has_mod("vest")):
		return false
	smoke(false)
	_drawn = false
	_patching = KIT_TAKES
	for wait: float in [0.15, 0.75]:
		create_tween().tween_callback(func() -> void: SoundBank.play_at("cloth_tear", eye_position() + Vector3.DOWN * 0.2, -5.0, randf_range(0.92, 1.08))).set_delay(wait)
	_show_tool("medkit", KIT_TAKES)
	return true


func _patched_up() -> void:
	CaseState.medkits -= 1
	CaseState.health = minf(100.0, CaseState.health + CaseState.BAR * KIT_MENDS)
	if CaseState.has_mod("vest"):
		CaseState.armor = CaseState.BAR
	CaseState.composure = minf(100.0, CaseState.composure + 15.0)
	SoundBank.play_flat("step_dirt", -10.0, 1.4)
	CaseState.say_if_quiet("medkit")
	SaveManager.save_soon()


## Busy with his hands: a bar under a lid, a pick in a lock.
func work_with(tool_name: String, seconds: float) -> void:
	smoke(false)
	drop_it()
	hold(true)
	_show_tool(tool_name, seconds)
	await get_tree().create_timer(seconds, false).timeout
	hold(false)


## Whatever was in that hand is put away first, and so is whatever it was doing.
func _take_tool(tool_name: String, held: Transform3D = Transform3D.IDENTITY) -> Tween:
	if _tool_tween != null:
		_tool_tween.kill()
	_tool_grip.open_hand(false)
	for old: Node in _tool_hand.get_children().slice(1):
		old.queue_free()
	FirstPersonArm.hold_close(PropLoader.spawn(tool_name, _tool_hand, EvolutionCutscene.stand_in(tool_name), held))
	_tool_hand.visible = true
	_tool_tween = create_tween().set_trans(Tween.TRANS_QUAD)
	return _tool_tween


func _show_tool(tool_name: String, seconds: float) -> void:
	var tween: Tween = _take_tool(tool_name)
	var rest: Vector3 = Vector3(0.12, -0.2, -0.42)
	_tool_hand.position = rest + Vector3(0.05, -0.3, 0.1)
	_tool_hand.rotation = Vector3(0.1, 0.25, 0.0)
	tween.tween_property(_tool_hand, "position", rest, seconds * 0.22).set_ease(Tween.EASE_OUT)
	for i: int in 3:
		tween.tween_property(_tool_hand, "rotation:x", 0.1 - 0.3 * (1.0 - i * 0.2), seconds * 0.1)
		tween.tween_property(_tool_hand, "rotation:x", 0.1, seconds * 0.09)
	tween.tween_property(_tool_hand, "position", rest + Vector3(0.05, -0.35, 0.1), seconds * 0.2).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: _tool_hand.visible = false)


# ------------------------------------------------------------ bricks and sticks
## Off the ground and into his left hand. Whatever was in it goes down first.
func pick_up(thing: StreetClutter) -> void:
	drop_it()
	carrying = thing.kind
	smoke(false)
	_carry_held = Node3D.new()
	_carry_hand.add_child(_carry_held)
	PropLoader.spawn(StreetClutter.KINDS[carrying][0], _carry_held, StreetClutter.shape_of(carrying), StreetClutter.IN_HAND[carrying])
	FirstPersonArm.hold_close(_carry_held)
	SoundBank.play_at("step_concrete", eye_position(), -16.0, 1.3)
	CaseState.think_once("brick")
	thing.queue_free()


func throw_it() -> bool:
	if carrying < 0 or is_busy() or high.hands_full():
		return false
	var thing: StreetClutter = _let_fly()
	thing.linear_velocity = look_direction() * THROW + Vector3.UP * 1.5 + velocity * 0.5
	thing.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-6, 6), randf_range(-9, 9))
	thing.thrown = true
	_dip_speed -= 0.3
	SoundBank.play_at("step_dirt", eye_position(), -14.0, 1.6)
	return true


func drop_it() -> void:
	if carrying >= 0 and is_inside_tree():
		_let_fly()


func _let_fly() -> StreetClutter:
	var thing: StreetClutter = StreetClutter.new()
	thing.kind = carrying as StreetClutter.Kind
	get_parent().add_child(thing)
	thing.global_position = eye_position() + look_direction() * 0.5 + Vector3.DOWN * 0.1
	thing.stir()
	carrying = -1
	if _carry_held != null:
		_carry_held.queue_free()
		_carry_held = null
	return thing


# ---------------------------------------------------------------- boot and gun
func kick() -> bool:
	if _kick_wait > 0.0 or not CaseState.moves.has("kick") or high.is_aloft() or is_busy():
		return false
	_kick_wait = KICK_COOLDOWN
	_boot.visible = true
	_boot.position = Vector3(0.05, -0.75, -0.2)
	var tween: Tween = create_tween()
	tween.tween_property(_boot, "position", Vector3(0.02, -0.2, -0.85), KICK_STRIKE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_kick_lands)
	tween.tween_interval(0.08)
	tween.tween_property(_boot, "position", Vector3(0.05, -0.85, -0.15), 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _boot.visible = false)
	return true


func _kick_lands() -> void:
	SoundBank.play_at("kick", eye_position() + look_direction(), 2.0)
	CaseState.make_noise(global_position, 24.0)
	_dip_speed -= 0.7
	var level: Vector3 = Vector3(look_direction().x, 0.0, look_direction().z).normalized()
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = 0.4
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = 1 | 4 | 8 | StreetClutter.HEAVY
	query.exclude = [get_rid()]
	var done: Array[Object] = []
	var shove: float = SHANK_SHOVE if CaseState.has_mod("breaching_sole") else KICK_SHOVE
	# From the hip outward, in short steps, so the nearest thing is hit and nothing is skipped.
	for i: int in 10:
		# Hip high for doors and people, then along the ground for whatever is lying on it.
		var low: bool = i >= 5
		query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (0.42 if low else 0.95) + level * lerpf(0.5, KICK_REACH - 0.4, (i % 5) / 4.0))
		for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 16):
			var thing: Object = hit["collider"]
			if done.has(thing) or (low and not thing is StreetClutter):
				continue
			done.append(thing)
			if thing.has_method(&"take_kick"):
				thing.call(&"take_kick", level, shove)
			elif thing is RigidBody3D:
				(thing as RigidBody3D).apply_central_impulse((level + Vector3.UP * 0.35) * shove * (thing as RigidBody3D).mass * 0.5)


## Q: by the collar, and the wrist goes round. Quiet, close and over quickly. True if somebody is now sitting down.
func collar_hook() -> bool:
	if _hook_wait > 0.0 or not CaseState.moves.has("hook") or high.hands_full() or is_busy():
		return false
	_hook_wait = HOOK_COOLDOWN
	_reach_out()
	var cuffed: bool = CaseState.has_mod("hook_cuff")
	var nearest: StreetGoon = null
	var closest: float = HOOK_REACH + (0.6 if cuffed else 0.0)
	for node: Node in get_tree().get_nodes_in_group(&"lookouts"):
		var man: StreetGoon = node as StreetGoon
		var to: Vector3 = man.global_position - global_position
		var flat: Vector3 = Vector3(to.x, 0.0, to.z)
		if absf(to.y) > 1.0 or flat.length() > closest or look_direction().angle_to(man.global_position + Vector3.UP * 1.5 - eye_position()) > 0.95:
			continue
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye_position(), man.global_position + Vector3.UP * 1.5, 1)
		if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			nearest = man
			closest = flat.length()
	if nearest == null or not nearest.take_hook(HOOK_SITS + (4.0 if cuffed else 0.0)):
		return false
	SoundBank.play_at("step_dirt", nearest.global_position + Vector3.UP, -8.0, 0.8)
	CaseState.make_noise(global_position, 2.0)
	CaseState.say("hook_done")
	return true


## The left hand, out and round and back.
func _reach_out() -> void:
	_hook_hand.visible = true
	_hook_hand.position = Vector3(-0.34, -0.42, -0.3)
	_hook_hand.rotation = Vector3(0.2, -0.5, 0.0)
	var tween: Tween = create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_hook_hand, "position", Vector3(-0.06, -0.12, -0.62), 0.12).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_hook_hand, "rotation", Vector3(0.1, 0.1, -0.2), 0.12)
	tween.tween_property(_hook_hand, "rotation", Vector3(0.5, 0.25, -1.5), 0.13)
	tween.parallel().tween_property(_hook_hand, "position", Vector3(-0.1, -0.24, -0.5), 0.13)
	tween.tween_property(_hook_hand, "position", Vector3(-0.38, -0.55, -0.25), 0.22).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: _hook_hand.visible = false)


func fire() -> bool:
	if children_about() or _patching > 0.0 or not _drawn or not keeps_it_holstered.is_empty() or _fire_wait > 0.0 or _reloading or high.hands_full() or is_busy():
		return false
	_fire_wait = FIRE_DELAY
	if rounds <= 0:
		SoundBank.play_at("dry_fire", eye_position(), -6.0)
		return false
	rounds -= 1
	var version: int = CaseState.gear["revolver"]
	var shot: Array = SHOTS[version]
	var weight: float = shot[3]
	# Straight back, then up and over, with a twist that is never the same twice.
	_recoil_speed += Vector3(1.15, 5.6, randf_range(-1.6, 1.0)) * weight
	_view_kick += 0.03 * weight
	_dip_speed -= 0.12 * weight
	_flare_left = 0.075
	_flare.rotation.z = randf() * TAU
	_flare.scale = Vector3.ONE * randf_range(0.8, 1.2)
	_flare_peak = shot[4]
	var quiet: bool = version >= SUPPRESSED
	SoundBank.play_at("shot_silenced" if quiet else "shot", eye_position() + look_direction() * 0.4, shot[1], shot[2])
	CaseState.make_gunfire(global_position, shot[0], quiet)
	var from: Vector3 = eye_position()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + look_direction() * 60.0, 1 | 4 | 8 | StreetClutter.HEAVY, [get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var thing: Object = hit["collider"]
		if thing is StreetGoon:
			(thing as StreetGoon).take_shot(version, look_direction(), hit["position"])
		elif thing.has_method(&"take_shot"):
			thing.call(&"take_shot", version, look_direction())
		elif thing is RigidBody3D:
			(thing as RigidBody3D).apply_impulse(look_direction() * 3.0, (hit["position"] as Vector3) - (thing as RigidBody3D).global_position)
	return true


func _reload() -> void:
	if not _drawn or _reloading or rounds == ROUNDS:
		return
	_reloading = true
	SoundBank.play_at("cassette", eye_position(), -8.0, 0.8)
	await get_tree().create_timer(QUICK_RELOAD if CaseState.has_mod("speedloader") else RELOAD, false).timeout
	rounds = ROUNDS
	_reloading = false
	SoundBank.play_at("dry_fire", eye_position(), -8.0, 0.8)


## Two frames of daylight at the muzzle, and a smaller second bounce off the smoke.
func _fade_flare(delta: float) -> void:
	_flare_left = maxf(0.0, _flare_left - delta)
	var t: float = _flare_left / 0.075
	_muzzle.light_energy = _flare_peak * (t * t if t > 0.55 else 0.35 * sin(t / 0.55 * PI)) if _flare_left > 0.0 else 0.0
	_flare.visible = t > 0.45 and _flare_peak > 0.5
	_flare_look.albedo_color = Color(3.2, 2.1, 1.0) * (_flare_peak / 7.0)


## G: a weighted brass slug, underhand, into the dark. Whoever is minding something goes to see what it was.
func toss_decoy() -> bool:
	if CaseState.decoys <= 0 or high.hands_full() or is_busy():
		return false
	CaseState.decoys -= 1
	var slug: DecoyToken = DecoyToken.new()
	get_parent().add_child(slug)
	slug.global_position = eye_position() + look_direction() * 0.45 + Vector3.DOWN * 0.15
	slug.linear_velocity = look_direction() * TOSS + Vector3.UP * 2.2 + velocity * 0.5
	slug.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	SoundBank.play_at("coin", eye_position(), -20.0, 0.8)
	return true


## Kids near enough to see what's in his hand, with no wall in the way. It stays in the coat, and goes back in it if it's out.
func children_about() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"children"):
		var pack: KidPack = node as KidPack
		if not pack.are_out() or pack.global_position.distance_to(global_position) > CHILDREN_NEAR:
			continue
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye_position(), pack.global_position + Vector3.UP * 1.2, StaticBatch.WORLD_LAYER)
		if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return true
	return false


func draw_revolver() -> void:
	_drawn = keeps_it_holstered.is_empty() and not children_about()
	if _drawn:
		smoke(false)


func _hold_revolver() -> void:
	if _held != null:
		_held.queue_free()
	var version: int = CaseState.gear["revolver"]
	_held = PropLoader.spawn("revolver_v%d" % version, _hand, [StandIns.revolver_v1, StandIns.revolver_v2, StandIns.revolver_v3][version - 1], Transform3D(Basis(Vector3.UP, 0.0), GUN_IN_HAND))
	# It's inches from his eyes and nowhere near the street. A lamp would throw it across the road like a crane.
	FirstPersonArm.hold_close(_held)
	var box: AABB = PropLoader.bounds_of(_held)
	_muzzle.position = Vector3(0, 0.062, box.position.z - 0.06)
	_flare.position = Vector3(0, 0.062, box.position.z - 0.03)


# ---------------------------------------------------------------------- lamp
func _hold_lamp() -> void:
	if _lamp_held != null:
		_lamp_held.queue_free()
	var second: bool = CaseState.gear["lamp"] >= 2
	_lamp_held = PropLoader.spawn("lamp_v2" if second else "lamp_v1", _lamp_hand, StandIns.lamp_v2 if second else StandIns.lamp_v1)
	FirstPersonArm.hold_close(_lamp_held)


## How far off his line of sight ink still shows. The wide ballast is for walls you haven't thought of looking at.
func ink_cone() -> float:
	return 0.95 if CaseState.has_mod("uv_ballast") else 0.5


func lamp_reads_ink() -> bool:
	return _lamp.light_energy > 0.0 and CaseState.gear["lamp"] >= 2


## The mod from the bench: one white second. Every lamp he can see goes out for a while, and anybody looking his way sees nothing.
func arc_flash() -> bool:
	if CaseState.gear["arc_flash"] < 1 or _flashes < 1.0 or high.hands_full() or is_busy():
		return false
	_flashes -= 1.0
	SoundBank.play_at("lock_break", eye_position(), -6.0, 1.7)
	CaseState.make_noise(global_position, 8.0)
	var beam: float = _lamp.light_energy
	_lamp.light_energy = 60.0
	create_tween().tween_property(_lamp, "light_energy", beam, 0.35)
	for node: Node in get_tree().get_nodes_in_group(&"flashable"):
		var spot: Vector3 = node.call(&"flash_point")
		if spot.distance_to(eye_position()) > FLASH_REACH * (1.5 if CaseState.has_mod("loupe") else 1.0) or look_direction().angle_to(spot - eye_position()) > 1.0:
			continue
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye_position(), spot, 1)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		# A lamp may be inside its own post. Close enough is seen.
		if hit.is_empty() or (hit["position"] as Vector3).distance_to(spot) < 0.6:
			# A good look at it, and whatever comes next lands twice as hard: see StreetGoon.
			node.call(&"flashed", DAZZLE * (1.4 if CaseState.has_mod("battery_heater") else 1.0) if node is StreetGoon else LIGHTS_OUT)
	return true


func _lamp_power() -> float:
	return 5.0 if CaseState.gear["lamp"] == 1 else 8.0


func _fit_lamp() -> void:
	var second: bool = CaseState.gear["lamp"] >= 2
	_lamp.light_color = Color("9f94ff") if second else Color("ffe0a8")
	_lamp.spot_angle = (42.0 if CaseState.has_mod("uv_ballast") else 27.0) if second else 21.0
	_lamp.spot_range = 22.0 if second else 15.0
	_lamp.spot_angle_attenuation = 0.8
	if _lamp.light_energy > 0.0:
		_lamp.light_energy = _lamp_power()


func _on_gear_evolved(what: String, _version: int) -> void:
	if what == "revolver":
		_hold_revolver()
	elif what == "lamp" or what == "uv_ballast":
		_hold_lamp()
		_fit_lamp()
