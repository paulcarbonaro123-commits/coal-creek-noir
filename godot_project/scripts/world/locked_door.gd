class_name LockedDoor
extends Node3D
## Every other door on the street: the handle shakes, clack-clack, and no. If the lights are on, he has something to say about that, and more if he knows who's in there. The node is on the
## door, where the handle is, and +Z is the street.

const TALKS_EVERY: float = 9.0
## Between the first knock and the second. The sound has the same gap in it: SoundBank, "door_double".
const BEAT: float = 0.25

@export var lit: bool = false
## A set of lines about this door and nobody else's. "" and it's one of the usual ones.
@export var line: String = ""

var _said_at: float = -100.0
var _handle: Node3D


func _ready() -> void:
	_handle = handle()
	add_child(_handle)
	Interactable.ball(self, 0.4).used.connect(_tried)


## A plate, a keyhole and a lever that has had fifty years of people being surprised.
static func handle() -> Node3D:
	var out: Node3D = Node3D.new()
	out.name = "Handle"
	var brass: Material = PBRMaterialLibrary.worn(Color("a07c3c"), 0.3, 0.9, 0.1)
	out.add_child(MeshKit.instance(MeshKit.box(Vector3(0.05, 0.2, 0.01), 0.004), brass, Vector3(0, -0.02, 0.0)))
	var lever: Node3D = Node3D.new()
	lever.name = "Lever"
	out.add_child(lever)
	lever.add_child(MeshKit.instance(MeshKit.bar(Vector3.ZERO, Vector3(0, 0, 0.055), 0.011, 10), brass))
	lever.add_child(MeshKit.instance(MeshKit.bar(Vector3(0.012, 0, 0.05), Vector3(-0.11, -0.008, 0.05), 0.01, 10), brass))
	out.add_child(MeshKit.instance(MeshKit.box(Vector3(0.008, 0.02, 0.004), 0.0), PBRMaterialLibrary.plain(Color("0a0806"), 1.0), Vector3(0, -0.08, 0.005)))
	return out


## Down and back, twice, on the beat, with everything the lever's bolted to moving a little as well.
static func double_rattle(shaken: Node3D, by: Howard) -> void:
	SoundBank.play_at("door_double", shaken.global_position, 0.0, randf_range(0.96, 1.04))
	var lever: Node3D = shaken.get_node("Lever") as Node3D
	var rest: float = shaken.position.z
	var tween: Tween = shaken.create_tween()
	for hit: float in [0.55, 0.7]:
		tween.tween_callback(func() -> void: by.cushion(0.2))
		tween.tween_property(lever, "rotation:z", hit, 0.05).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(shaken, "position:z", rest + 0.006, 0.05)
		tween.tween_property(lever, "rotation:z", 0.0, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(shaken, "position:z", rest, 0.06)
		tween.tween_interval(BEAT - 0.14)


func _tried(by: Howard) -> void:
	double_rattle(_handle, by)
	# He asked, so he gets an answer, whoever else is talking.
	if CaseState.now() - _said_at > TALKS_EVERY:
		CaseState.say(line if not line.is_empty() else ("door_lit" if lit else "door_locked"))
		_said_at = CaseState.now()
