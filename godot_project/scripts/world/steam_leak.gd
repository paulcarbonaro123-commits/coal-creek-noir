class_name SteamLeak
extends Node3D
## The leaky copper pipe. Plink, plink, hiss. Then the gap, which is the interesting part, and now and then three knocks.
## The node's +Z points out from the wall.

const CYCLE: float = 7.5

@export var length: float = 5.0

var _fog: FogMaterial
var _jet: GPUParticles3D
var _hiss: AudioStreamPlayer3D
var _time: float = 0.0
var _step: int = 0
var _rounds: int = 0


func _ready() -> void:
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	var copper: Material = PBRMaterialLibrary.material("copper")
	batch.bar(Vector3(-length * 0.5, 1.9, 0.14), Vector3(length * 0.5, 1.9, 0.14), 0.06, copper)
	batch.bar(Vector3(length * 0.5, 1.9, 0.14), Vector3(length * 0.5, 0.0, 0.14), 0.06, copper)
	for x: float in [-length * 0.5 + 0.3, 0.0, length * 0.5 - 0.3]:
		batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.06, -0.05), Vector2(0.1, -0.05), Vector2(0.1, 0.05), Vector2(0.06, 0.05)]), 8), copper, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 1.9, 0.14)))
	batch.commit("pipe")

	_fog = FogMaterial.new()
	_fog.albedo = Color("d9dee4")
	_fog.density = 0.0
	_fog.edge_fade = 0.6
	_fog.height_falloff = 0.15
	_fog.density_texture = smoke_texture()
	var volume: FogVolume = FogVolume.new()
	volume.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	volume.size = Vector3(2.6, 2.8, 2.4)
	volume.position = Vector3(0, 2.1, 0.9)
	volume.material = _fog
	add_child(volume)

	_jet = GPUParticles3D.new()
	_jet.amount = 40
	_jet.lifetime = 1.5
	_jet.position = Vector3(0, 1.93, 0.2)
	_jet.emitting = false
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.direction = Vector3(0, 0.45, 1)
	move.spread = 9.0
	move.initial_velocity_min = 1.3
	move.initial_velocity_max = 2.1
	move.damping_min = 0.8
	move.damping_max = 1.2
	move.gravity = Vector3(0, 0.6, 0)
	move.scale_curve = BurnBarrel._curve([0.2, 0.75, 1.3])
	move.color_ramp = BurnBarrel._ramp([Color(0.75, 0.8, 0.86, 0.0), Color(0.75, 0.8, 0.86, 0.13), Color(0.75, 0.8, 0.86, 0.0)])
	_jet.process_material = move
	var card: QuadMesh = BurnBarrel._card(0.8, 1.0)
	var look: StandardMaterial3D = card.material as StandardMaterial3D
	look.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	look.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	look.proximity_fade_enabled = true
	look.proximity_fade_distance = 0.4
	_jet.draw_pass_1 = card
	_jet.add_to_group(&"particles")
	add_child(_jet)

	_hiss = SoundBank.make_speaker("hiss", -60.0, 16.0)
	_hiss.position = _jet.position
	add_child(_hiss)
	_hiss.play()


func _process(delta: float) -> void:
	_time += delta * clampf(EnvironmentRig.value("drip"), 0.7, 1.8)
	var beats: Array[float] = [0.0, 0.9, 1.9, 4.2, 4.55, 4.9]
	while _step < beats.size() and _time >= beats[_step]:
		_beat(_step)
		_step += 1
	if _time >= CYCLE:
		_time = 0.0
		_step = 0
		_rounds += 1
	var venting: bool = _time > 1.9 and _time < 4.0
	_jet.emitting = venting
	_fog.density = move_toward(_fog.density, 1.6 if venting else 0.25, delta * (1.4 if venting else 0.4))
	_hiss.volume_db = move_toward(_hiss.volume_db, -7.0 if venting else -60.0, delta * (160.0 if venting else 45.0))


func _beat(step: int) -> void:
	if step < 2:
		SoundBank.play_at("drip", global_transform * Vector3(0.4, 0.2, 0.3), -2.0, randf_range(0.92, 1.08))
	elif step > 2 and _rounds % 3 == 1:
		SoundBank.play_at("knock", global_transform * Vector3(-1.2, 1.9, 0.1), 0.0)
		var howard: Node3D = get_tree().get_first_node_in_group(&"howard") as Node3D
		if step == 5 and howard != null and howard.global_position.distance_to(global_position) < 5.0:
			CaseState.think_once("pipe_knock")


static var _smoke: NoiseTexture3D


static func smoke_texture() -> NoiseTexture3D:
	if _smoke == null:
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.frequency = 0.045
		noise.fractal_octaves = 3
		_smoke = NoiseTexture3D.new()
		_smoke.width = 48
		_smoke.height = 48
		_smoke.depth = 48
		_smoke.seamless = true
		_smoke.noise = noise
	return _smoke
