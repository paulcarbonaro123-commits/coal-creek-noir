class_name ToolLock
extends Interactable
## Something that opens to one of three tools and to nothing else: a prybar, bolt cutters, or a bypass pick. E without it, and Howard says what's in the way. E with it, and he's busy with
## his hands for a second and it's open for good. What opening means is up to whatever this belongs to.

signal opened(at_once: bool)

const TAKES: float = 0.95
const SOUNDS: Dictionary[String, String] = {"prybar": "splinter", "bolt_cutters": "lock_break", "bypass_pick": "tumbler"}
## How far it's heard. Picking a lock isn't, and that's the point of it.
const CARRIES: Dictionary[String, float] = {"prybar": 12.0, "bolt_cutters": 7.0, "bypass_pick": 1.0}

## A mod in CaseState.gear.
@export var needs: String = "prybar"
## What he says when he hasn't got it: a set of lines in LoreDB.
@export var wants: String = "needs_prybar"

var is_open: bool = false


static func on(parent: Node3D, tool_name: String, at: Vector3, radius: float, line: String = "") -> ToolLock:
	var out: ToolLock = ToolLock.new()
	out.needs = tool_name
	out.wants = line if not line.is_empty() else "needs_" + tool_name
	out.reach_radius = radius
	out.position = at
	parent.add_child(out)
	return out


func _ready() -> void:
	super()
	used.connect(_try)
	# The keeper is what the save knows about.
	if CaseState.is_used_up(get_parent()):
		is_open = true
		enabled = false
		(func() -> void: opened.emit(true)).call_deferred()


func _try(by: Howard) -> void:
	if is_open:
		return
	if not CaseState.has_mod(needs):
		SoundBank.play_at("door_double" if needs == "bypass_pick" else "door_rattle", global_position, -4.0)
		CaseState.say(wants)
		return
	enabled = false
	by.work_with(needs, TAKES)
	await get_tree().create_timer(TAKES * 0.8, false).timeout
	give()


func give() -> void:
	if is_open:
		return
	is_open = true
	enabled = false
	SoundBank.play_at(SOUNDS[needs], global_position, 0.0)
	CaseState.make_noise(global_position, CARRIES[needs])
	CaseState.use_up(get_parent())
	SaveManager.save_soon()
	opened.emit(false)
