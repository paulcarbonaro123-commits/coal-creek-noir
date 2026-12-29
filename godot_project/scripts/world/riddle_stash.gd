class_name RiddleStash
extends Node3D
## A loose bit of the street with brass behind it. It looks a little wrong at any time, and only comes out for somebody who has heard the riddle.
## The node's +Z points out from the wall.

const LAST: int = 3
const INSIDE: int = 8

@export_range(1, 3) var number: int = 1
@export var surface: String = "brick_dark"

var _brick: MeshInstance3D
var _reach: Interactable


func _ready() -> void:
	add_child(MeshKit.instance(MeshKit.box(Vector3(0.34, 0.2, 0.02), 0.002), PBRMaterialLibrary.plain(Color("060505"), 1.0)))
	_brick = MeshKit.instance(MeshKit.box(Vector3(0.3, 0.16, 0.12), 0.012), PBRMaterialLibrary.material(surface, Color("c9beb0")), Vector3(0, 0, 0.0), Vector3(0, 0.09, 0.05))
	add_child(_brick)
	_reach = Interactable.ball(self, 0.32, Vector3(0, 0, 0.05))
	_reach.used.connect(_opened)
	CaseState.favor_changed.connect(func(_id: String) -> void: _wake())
	_wake()


func _wake() -> void:
	if CaseState.riddle > number or CaseState.favor("riddles") >= CaseState.Favor.READY:
		_brick.position = Vector3(0.1, -0.05, 0.16)
	_reach.enabled = CaseState.favor("riddles") == CaseState.Favor.ASKED and CaseState.riddle == number


func _opened(_by: Howard) -> void:
	_reach.enabled = false
	SoundBank.play_at("step_concrete", global_position, 0.0, 0.7)
	create_tween().tween_property(_brick, "position", Vector3(0.1, -0.05, 0.16), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	CaseState.add_scrip(INSIDE)
	SoundBank.play_at("coin", global_position, -2.0)
	if number == LAST:
		CaseState.say("stash_%d" % number)
		CaseState.deliver("riddles")
		return
	CaseState.riddle = number + 1
	var lines: Array[Dictionary] = LoreDB.all_lines("stash_%d" % number)
	lines.append_array(LoreDB.all_lines("riddle_%d" % CaseState.riddle))
	CaseState.lines_queued.emit(lines)
	CaseState.favor_changed.emit("riddles")
