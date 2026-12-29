class_name KidPack
extends Node3D
## Two or three kids being bored near something that's lit. They face each other and not Howard. A loud shot anywhere within earshot, and they're through the nearest door before he's
## turned round, and they stay in till it's been quiet for a good while. Howard won't have a gun in his hand near them: see Howard.children_about(). Nothing in the game can hurt them.

## Slots in models/characters/, and where each one stands and faces: [id, spot, turn], from this node.
@export var ids: Array[String] = ["kid", "skater"]
@export var spots: PackedVector3Array = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0.2)])
@export var turns: PackedFloat32Array = PackedFloat32Array([1.3, -1.4])
@export var loop: String = "kids_cone"
## Indoors, from this node.
@export var door: Vector3 = Vector3(0, 0, -3)

const RUNS: float = 4.6
const STAYS_IN: float = 40.0

var kids: Array[StreetNPC] = []
var hiding: bool = false

var _quiet: float = 0.0


func _ready() -> void:
	for i: int in ids.size():
		var kid: StreetNPC = StreetNPC.new()
		kid.name = "Kid%d" % i
		kid.character_id = ids[i]
		kid.odd = false
		# One of them carries the talk for all of them.
		kid.loop = loop if i == 0 else ""
		kid.hear_radius = 6.5
		kid.gap = 9.0
		add_child(kid)
		kid.position = spots[i]
		kid.rotation.y = turns[i]
		kids.append(kid)
	add_to_group(&"children")
	CaseState.gunfire.connect(_on_gunfire)


func _on_gunfire(at: Vector3, radius: float, quiet: bool) -> void:
	if quiet or not CaseState.carries(at, global_position, maxf(radius, 60.0)):
		return
	_quiet = STAYS_IN
	if hiding:
		return
	hiding = true
	CaseState.say("kids_run")
	for i: int in kids.size():
		var kid: StreetNPC = kids[i]
		kid._visual.set_pose("run")
		kid.set_process(false)
		var tween: Tween = create_tween()
		tween.tween_interval(i * 0.12)
		tween.tween_property(kid, "position", door, kid.position.distance_to(door) / RUNS)
		tween.tween_callback(func() -> void:
			kid.visible = false
			kid.process_mode = Node.PROCESS_MODE_DISABLED)


func _process(delta: float) -> void:
	if not hiding:
		return
	_quiet -= delta
	if _quiet > 0.0:
		return
	hiding = false
	for i: int in kids.size():
		kids[i].position = spots[i]
		kids[i].visible = true
		kids[i].process_mode = Node.PROCESS_MODE_INHERIT
		kids[i].set_process(true)


## Whether any of them are out where a man with a gun could be seen by them.
func are_out() -> bool:
	return not hiding
