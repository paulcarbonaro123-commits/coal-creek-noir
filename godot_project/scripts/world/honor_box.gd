class_name HonorBox
extends Node3D
## A trolley outside Dottie's: an urn of black coffee that somebody keeps filling, and apple slices with a tin for the money. The node's +Z is the side he stands on.

const APPLE: int = 1

var _steam: GPUParticles3D


func _ready() -> void:
	PropLoader.spawn("coffee_trolley", self, GearModels.coffee_trolley)
	var body: StaticBody3D = StaticBody3D.new()
	body.set_meta(&"surface", "metal")
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(1.0, 1.35, 0.5)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.67
	body.add_child(collider)
	add_child(body)
	_steam = GPUParticles3D.new()
	_steam.amount = 14
	_steam.lifetime = 2.2
	_steam.position = Vector3(-0.24, 1.44, 0)
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.direction = Vector3.UP
	move.spread = 12.0
	move.initial_velocity_min = 0.12
	move.initial_velocity_max = 0.25
	move.gravity = Vector3(0.04, 0.08, 0)
	move.scale_curve = BurnBarrel._curve([0.3, 0.8, 1.4])
	move.color_ramp = BurnBarrel._ramp([Color(0.8, 0.8, 0.8, 0.0), Color(0.8, 0.8, 0.82, 0.12), Color(0.8, 0.8, 0.82, 0.0)])
	_steam.process_material = move
	_steam.draw_pass_1 = BurnBarrel._card(0.3, 0.6)
	_steam.add_to_group(&"particles")
	add_child(_steam)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = Color("ffbf80")
	lamp.light_energy = 0.9
	lamp.omni_range = 2.6
	lamp.position = Vector3(0, 1.75, 0.3)
	add_child(lamp)
	Interactable.ball(self, 0.3, Vector3(-0.24, 1.15, 0.2)).used.connect(pour)
	Interactable.ball(self, 0.22, Vector3(0.3, 0.98, 0.2)).used.connect(_buy)


## On the house.
func pour(by: Howard) -> void:
	SoundBank.play_at("pour", global_position + Vector3.UP, -6.0)
	by.drink_coffee()
	CaseState.mark("coffee")
	CaseState.say("coffee")


func _buy(_by: Howard) -> void:
	if not CaseState.spend_scrip(APPLE):
		CaseState.say("honor_poor")
		return
	SoundBank.play_at("coin", global_position + Vector3.UP, -8.0, 0.9)
	CaseState.find_gus_food("apple")
	CaseState.say("honor_box")
