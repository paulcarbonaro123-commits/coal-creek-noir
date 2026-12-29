class_name SteamPuff
extends Node3D
## A cracked joint under the floor that breathes out across a lane. It gives a little warning, and anybody small in front of it is blown back the way he came.

const EVERY: float = 3.4
const WARNS: float = 0.45
const BLOWS: float = 1.25
const WIDE: float = 2.9
const DEEP: float = 0.5

var phase: float = 0.0

var _time: float = 0.0
var _jet: GPUParticles3D


func _ready() -> void:
	_time = phase
	_jet = GPUParticles3D.new()
	_jet.amount = 46
	_jet.lifetime = 0.7
	_jet.position = Vector3(-WIDE * 0.5, 0.2, 0)
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.direction = Vector3.RIGHT
	move.spread = 7.0
	move.initial_velocity_min = 3.4
	move.initial_velocity_max = 4.4
	move.gravity = Vector3(0, 0.5, 0)
	move.scale_curve = BurnBarrel._curve([0.25, 0.7, 1.1])
	move.color_ramp = BurnBarrel._ramp([Color(0.85, 0.88, 0.92, 0.0), Color(0.85, 0.88, 0.92, 0.2), Color(0.85, 0.88, 0.92, 0.0)])
	_jet.process_material = move
	_jet.draw_pass_1 = BurnBarrel._card(0.4, 0.8)
	_jet.emitting = false
	_jet.visibility_aabb = AABB(Vector3(-0.5, -0.4, -0.8), Vector3(WIDE + 1.0, 1.0, 1.6))
	add_child(_jet)
	add_to_group(&"steam_puffs")


func is_blowing() -> bool:
	var t: float = fmod(_time, EVERY)
	return t > WARNS and t < WARNS + BLOWS


## Whether somebody at `at` is in it.
func catches(at: Vector3) -> bool:
	return is_blowing() and absf(at.x - global_position.x) < WIDE * 0.5 and absf(at.z - global_position.z) < DEEP * 0.5


func _physics_process(delta: float) -> void:
	var before: float = fmod(_time, EVERY)
	_time += delta
	var now: float = fmod(_time, EVERY)
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	# Nobody is down there to see it, most of the time.
	var watched: bool = howard != null and howard.is_busy() and get_tree().get_first_node_in_group(&"gus") != null
	_jet.emitting = watched and now > WARNS * 0.4 and now < WARNS + BLOWS - 0.2
	if watched and now < before:
		SoundBank.play_at("steam_puff", global_position, -8.0)
