class_name SealedDoor
extends Node3D
## A door up one step, with a light on behind it. It is locked, it stays locked, and he can't say why he minds. The node is on the step, and +Z is the street.

const WARM: Color = Color("ffc36a")

var tries: int = 0

var _leaf: Node3D
var _light: OmniLight3D
var _time: float = 0.0


func _ready() -> void:
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	var green: Material = PBRMaterialLibrary.material("painted", Color("4a5f52"))
	var stone: Material = PBRMaterialLibrary.material("concrete", Color("b8b0a2"))
	for x: float in [-0.66, 0.54]:
		batch.box(Vector3(x, 0.0, -0.05), Vector3(x + 0.12, 2.82, 0.12), stone)
	batch.box(Vector3(-0.72, 2.7, -0.05), Vector3(0.72, 2.9, 0.18), stone)
	batch.block(Vector3(-0.7, -0.02, -0.02), Vector3(0.7, 0.07, 0.3), stone, "concrete")
	batch.box(Vector3(-0.54, 0.07, -0.04), Vector3(0.54, 2.7, -0.03), PBRMaterialLibrary.glow(WARM, 1.6), 0.0)
	batch.box(Vector3(-0.56, 2.24, -0.02), Vector3(0.56, 2.32, 0.07), green)
	batch.commit("sealed")
	_leaf = Node3D.new()
	_leaf.position = Vector3(-0.54, 0.095, 0.02)
	add_child(_leaf)
	var leaf: StaticBatch = StaticBatch.new()
	_leaf.add_child(leaf)
	# A finger's width short at the bottom, where the light comes out.
	leaf.box(Vector3(0.0, 0.0, -0.025), Vector3(1.08, 2.14, 0.025), green, 0.008)
	for panel: Array in [[0.12, 0.16, 0.48, 0.86], [0.6, 0.16, 0.96, 0.86], [0.12, 1.02, 0.48, 1.98], [0.6, 1.02, 0.96, 1.98]]:
		leaf.box(Vector3(panel[0], panel[1], 0.02), Vector3(panel[2], panel[3], 0.04), green, 0.012)
	var brass: Material = PBRMaterialLibrary.worn(Color("a07c3c"), 0.3, 0.9, 0.1)
	leaf.add(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.035), Vector2(0.032, -0.02), Vector2(0.032, 0.02), Vector2(0, 0.035)]), 14), brass, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.98, 0.97, 0.07)))
	leaf.box(Vector3(0.94, 0.8, 0.026), Vector3(1.02, 1.08, 0.034), brass, 0.004)
	leaf.commit("leaf")
	_light = OmniLight3D.new()
	_light.light_color = WARM
	_light.light_energy = 1.5
	_light.omni_range = 2.2
	_light.position = Vector3(0, 0.13, 0.34)
	add_child(_light)
	Interactable.ball(self, 0.42, Vector3(0.25, 1.1, 0.12)).used.connect(_tried)


func _process(delta: float) -> void:
	_time += delta
	# Somebody crosses the room, once in a while.
	_light.light_energy = 1.5 * (0.25 if fmod(_time, 41.0) > 40.1 else 1.0)


## Twice: the knob, and then the shoulder.
func _tried(by: Howard) -> void:
	tries += 1
	SoundBank.play_at("door_rattle", global_position + Vector3.UP, 0.0)
	by.cushion(0.35)
	var tween: Tween = create_tween()
	for push: float in [0.012, 0.0, 0.016, 0.0]:
		tween.tween_property(_leaf, "rotation:y", push, 0.055)
		if push == 0.0:
			tween.tween_interval(0.17)
	CaseState.mark("sealed_door")
	CaseState.say("sealed_door")
