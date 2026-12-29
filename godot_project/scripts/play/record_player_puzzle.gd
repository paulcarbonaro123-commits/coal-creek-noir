class_name RecordPlayerPuzzle
extends Node3D
## A shelf of four records, a turntable, and one woman at the bar who only wants to hear one of them. The words are LoreDB.records. E takes a sleeve, E at the turntable puts it on.
## The node is on the floor under the turntable, and +Z is the room.

const LISTENS: float = 4.5
const PAYS: int = 10
const SHELF: Vector3 = Vector3(1.55, 1.18, -0.36)
const APART: float = 0.36
const PLATTER: Vector3 = Vector3(-0.005, 0.632, -0.055)
const IN_HAND: Transform3D = Transform3D(Basis(Vector3(0.96, 0.05, 0.28), Vector3(-0.09, 0.99, 0.12), Vector3(-0.27, -0.14, 0.95)), Vector3(-0.2, -0.17, -0.5))
const COLORS: Array[Color] = [Color("27405a"), Color("8a3a2a"), Color("7c8a92"), Color("4a5a34")]

## Index into LoreDB.records, or -1.
var holding: int = -1
var playing: int = -1

var _sleeves: Array[Node3D] = []
var _homes: Array[Transform3D] = []
var _disc: Node3D
var _speaker: AudioStreamPlayer3D
var _heard: float = 0.0
var _judged: bool = false


func _ready() -> void:
	PropLoader.spawn("turntable", self, GearModels.turntable)
	var body: StaticBody3D = StaticBody3D.new()
	body.set_meta(&"surface", "wood")
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.85, 0.7, 0.55)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.35
	body.add_child(collider)
	add_child(body)
	_disc = Node3D.new()
	_disc.position = PLATTER
	_disc.visible = false
	add_child(_disc)
	_disc.add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0.135, 0), Vector2(0.137, 0.002), Vector2(0.135, 0.003), Vector2(0.05, 0.003), Vector2(0, 0.003)]), 40), PBRMaterialLibrary.plain(Color("0a0a0c"), 0.18)))
	var label: MeshInstance3D = MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0.045, 0.0031), Vector2(0.045, 0.0036), Vector2(0, 0.0036)]), 24), PBRMaterialLibrary.plain(Color("a8432c"), 0.7))
	_disc.add_child(label)
	_disc.add_child(MeshKit.instance(MeshKit.box(Vector3(0.03, 0.0006, 0.008), 0.0), PBRMaterialLibrary.plain(Color("e8dcc0"), 0.8), Vector3(0.024, 0.004, 0)))
	var ledge: StaticBatch = StaticBatch.new()
	add_child(ledge)
	var wood: Material = PBRMaterialLibrary.material("wood", Color("7a5a40"))
	ledge.block(SHELF + Vector3(-0.22, -0.05, -0.12), SHELF + Vector3(APART * 3.0 + 0.22, -0.02, 0.1), wood, "wood", 0.006)
	ledge.box(SHELF + Vector3(-0.22, -0.02, 0.07), SHELF + Vector3(APART * 3.0 + 0.22, 0.02, 0.09), wood, 0.004)
	ledge.commit("ledge")
	for i: int in LoreDB.records.size():
		var sleeve: Node3D = _sleeve(i)
		sleeve.transform = Transform3D(Basis(Vector3.RIGHT, -0.2), SHELF + Vector3(i * APART, 0.0, 0.03))
		add_child(sleeve)
		_sleeves.append(sleeve)
		_homes.append(sleeve.transform)
		Interactable.ball(self, 0.165, SHELF + Vector3(i * APART, 0.16, 0.04)).used.connect(_took.bind(i))
	Interactable.ball(self, 0.3, Vector3(0, 0.72, 0.1)).used.connect(_at_the_table)
	_speaker = SoundBank.make_speaker("record_cellar", -5.0, 22.0)
	_speaker.position = Vector3(0, 0.8, 0.1)
	add_child(_speaker)
	CaseState.marked.connect(func(_id: String) -> void: _tell_vera())
	_tell_vera.call_deferred()


## Until she has heard it, that's what she'd rather talk about.
func _tell_vera() -> void:
	var vera: StreetNPC = get_parent().get_node_or_null("People/Vera") as StreetNPC
	if vera != null:
		vera.loop = "vera" if CaseState.marks.has("record") else "vera_riddle"


func _sleeve(i: int) -> Node3D:
	var out: Node3D = Node3D.new()
	out.add_child(MeshKit.instance(MeshKit.box(Vector3(0.31, 0.31, 0.008), 0.001), PBRMaterialLibrary.worn(COLORS[i % COLORS.size()], 0.75, 0.0, 0.4), Vector3(0, 0.155, 0)))
	var art: Material = PBRMaterialLibrary.plain(Color("d8ccb0"), 0.8)
	# Something for the eye on each: stairs, a coin, snow, and a row of stools.
	for k: int in 5:
		var spot: Array = [
			[Vector3(-0.1 + k * 0.045, 0.2 - k * 0.022, 0.0045), Vector3(0.045, 0.006, 0.001)],
			[Vector3(cos(k * 1.257) * 0.04, 0.15 + sin(k * 1.257) * 0.04, 0.0045), Vector3(0.022, 0.022, 0.001)],
			[Vector3(-0.1 + fmod(k * 0.083, 0.2), 0.1 + fmod(k * 0.057, 0.11), 0.0045), Vector3(0.007, 0.007, 0.001)],
			[Vector3(-0.1 + k * 0.05, 0.13, 0.0045), Vector3(0.03, 0.01, 0.001)],
		][i % 4]
		out.add_child(MeshKit.instance(MeshKit.box(spot[1], 0.0), art, spot[0]))
	for row: Array in [[LoreDB.records[i]["title"], 0.265, 0.00042], [LoreDB.records[i]["by"], 0.035, 0.0003]]:
		var words: Label3D = Label3D.new()
		words.text = row[0]
		words.font_size = 72
		words.pixel_size = row[2]
		words.width = 700
		words.modulate = Color("efe6cf")
		words.position = Vector3(0, row[1], 0.0052)
		out.add_child(words)
	return out


func _took(howard: Howard, i: int) -> void:
	SoundBank.play_flat("paper", -14.0, 1.1)
	if holding == i:
		_put_back()
		return
	_put_back()
	holding = i
	_sleeves[i].reparent(howard.camera(), false)
	_sleeves[i].transform = IN_HAND
	_sleeves[i].scale = Vector3.ONE * 0.62


func _put_back() -> void:
	if holding < 0:
		return
	_sleeves[holding].reparent(self, false)
	_sleeves[holding].transform = _homes[holding]
	holding = -1


func _at_the_table(_by: Howard) -> void:
	if holding >= 0:
		put_on(holding)
		_put_back()
	elif playing >= 0:
		stop()
	else:
		CaseState.say("record_none")


func put_on(i: int) -> void:
	playing = i
	_heard = 0.0
	_judged = false
	_disc.visible = true
	SoundBank.play_at("needle", global_position + Vector3.UP * 0.7, -6.0)
	_speaker.stream = SoundBank.stream(LoreDB.records[i]["id"])
	_speaker.play(0.0)


func stop() -> void:
	playing = -1
	_disc.visible = false
	_speaker.stop()
	SoundBank.play_at("needle", global_position + Vector3.UP * 0.7, -10.0, 1.3)


func _process(delta: float) -> void:
	if playing < 0:
		return
	# Thirty-three and a third.
	_disc.rotation.y -= delta * TAU * 0.5556
	_heard += delta
	if not _judged and _heard > LISTENS:
		_judged = true
		_judge()
	if not _speaker.playing and _heard > 1.0:
		_speaker.play()


func _judge() -> void:
	if CaseState.marks.has("record"):
		return
	if not LoreDB.records[playing]["hers"]:
		CaseState.say("vera_wrong")
		return
	CaseState.mark("record")
	CaseState.say_all("vera_right")
	CaseState.earn(PAYS)


func _exit_tree() -> void:
	if holding >= 0 and is_instance_valid(_sleeves[holding]) and not is_ancestor_of(_sleeves[holding]):
		_sleeves[holding].queue_free()
