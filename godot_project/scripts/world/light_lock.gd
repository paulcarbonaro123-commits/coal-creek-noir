class_name LightLock
extends Node3D
## A box on a wall with a lamp in it, that wants its mirrors straight. What it was holding shut hears about it from `opened`. The node's +Z is out of the wall.

signal opened

## 0 has two beams, and 1 has three and geared rings.
@export_range(0, 1) var level: int = 0
## A step in CaseState.marks, once it's open.
@export var step: String = ""
## What's behind it, if it's only a box: brass, and what Howard says.
@export var inside: int = 0
@export var line: String = ""

var hack: LaserHack = null

var _eye: MeshInstance3D
var _reach: Interactable


func _ready() -> void:
	var gray: Material = PBRMaterialLibrary.worn(Color("5b6167"), 0.45, 0.6)
	add_child(MeshKit.instance(MeshKit.box(Vector3(0.36, 0.46, 0.14), 0.015), gray, Vector3(0, 0, 0.07)))
	add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0.1, 0), Vector2(0.115, 0.0), Vector2(0.115, 0.02), Vector2(0.1, 0.02), Vector2(0.095, 0.006), Vector2(0, 0.006)]), 28), PBRMaterialLibrary.worn(Color("22262a"), 0.25, 0.7), Vector3(0, 0.05, 0.14), Vector3(PI * 0.5, 0, 0)))
	_eye = MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.024, 0.014), Vector2(0, 0.02)]), 16), PBRMaterialLibrary.glow(Color("ff3a28"), 4.0), Vector3(0, 0.05, 0.145), Vector3(PI * 0.5, 0, 0))
	add_child(_eye)
	if inside > 0:
		var plate: Label3D = Label3D.new()
		plate.text = "NIGHT DEPOSIT"
		plate.font_size = 48
		plate.pixel_size = 0.0008
		plate.modulate = Color("d8c8a0")
		plate.position = Vector3(0, -0.14, 0.142)
		add_child(plate)
	_reach = Interactable.ball(self, 0.34, Vector3(0, 0, 0.12))
	_reach.used.connect(_look)
	if _is_done():
		_go_green()


func _is_done() -> bool:
	return CaseState.marks.has(step) if not step.is_empty() else CaseState.is_used_up(self)


func _go_green() -> void:
	_reach.enabled = false
	_eye.material_override = PBRMaterialLibrary.glow(Color("5fe07a"), 3.0)


func _look(by: Howard) -> void:
	if hack != null:
		return
	CaseState.think_once("hack_look")
	hack = LaserHack.play(self, by, level)
	hack.finished.connect(_on_finished)


func _on_finished(good: bool) -> void:
	hack = null
	if not good:
		return
	_go_green()
	SoundBank.play_at("door_clunk", global_position, 2.0, 1.2)
	CaseState.say(line if not line.is_empty() else "hack_done")
	if inside > 0:
		CaseState.earn(inside)
		SoundBank.play_at("coin", global_position, -4.0)
	if step.is_empty():
		CaseState.use_up(self)
		SaveManager.save_soon()
	else:
		CaseState.mark(step)
	opened.emit()
