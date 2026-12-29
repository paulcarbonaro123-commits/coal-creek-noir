class_name HonorBox
extends Node3D
## A trolley outside Dottie's: an urn of black coffee that somebody keeps filling, and apple slices with a tin for the money. The node's +Z is the side he stands on.

const APPLE: int = 1

## The one standing under the tap.
var cup: CoffeePickup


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
	var steam: GPUParticles3D = CoffeePickup.steam(0.3)
	steam.position = Vector3(-0.24, 1.44, 0)
	add_child(steam)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = Color("ffbf80")
	lamp.light_energy = 0.9
	lamp.omni_range = 2.6
	lamp.position = Vector3(0, 1.75, 0.3)
	add_child(lamp)
	cup = CoffeePickup.new()
	cup.name = "Cup"
	cup.reach_radius = 0.14
	cup.position = Vector3(-0.24, 0.89, 0.185)
	add_child(cup)
	cup.served.connect(func(_by: Howard) -> void: CaseState.mark("coffee"))
	# The urn itself will do as well.
	Interactable.ball(self, 0.16, Vector3(-0.24, 1.25, 0.18)).used.connect(cup.serve)
	Interactable.ball(self, 0.22, Vector3(0.3, 0.98, 0.2)).used.connect(_buy)


func _buy(_by: Howard) -> void:
	if not CaseState.spend_scrip(APPLE):
		CaseState.say("honor_poor")
		return
	SoundBank.play_at("coin", global_position + Vector3.UP, -8.0, 0.9)
	CaseState.find_gus_food("apple")
	CaseState.say("honor_box")
