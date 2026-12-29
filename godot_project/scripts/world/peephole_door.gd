class_name PeepholeDoor
extends StaticBody3D
## The local's own door. E knocks, a slot slides back, somebody asks, and Howard says one of three things. The words are LoreDB.password. The node is the middle of the threshold,
## and +Z is the street.

const TALL: float = 2.24
const WIDE: float = 1.06

var open: bool = false
var asking: bool = false

var _leaf: Node3D
var _slot: MeshInstance3D
var _light: OmniLight3D
var _reach: Interactable
var _box: ConversationBox
var _howard: Howard


func _ready() -> void:
	# On the layer that stops people but isn't street, like the lockup's: see BoltedDoor.
	collision_layer = StreetClutter.HEAVY
	collision_mask = 0
	set_meta(&"surface", "wood")
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(WIDE, TALL, 0.09)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = TALL * 0.5
	add_child(collider)
	_leaf = Node3D.new()
	_leaf.position.x = -WIDE * 0.5
	add_child(_leaf)
	var batch: StaticBatch = StaticBatch.new()
	_leaf.add_child(batch)
	var oak: Material = PBRMaterialLibrary.material("wood", Color("5e4636"))
	var iron: Material = PBRMaterialLibrary.worn(Color("24272a"), 0.5, 0.7)
	for i: int in 5:
		var x: float = i * WIDE / 5.0
		# The slot is a gap between two boards' worth of door.
		for part: Vector2 in [Vector2(0.0, 1.5), Vector2(1.62, TALL)]:
			batch.box(Vector3(x + 0.003, part.x, -0.03), Vector3(x + WIDE / 5.0 - 0.003, part.y, 0.03), oak, 0.006)
		if i != 2:
			batch.box(Vector3(x + 0.003, 1.5, -0.03), Vector3(x + WIDE / 5.0 - 0.003, 1.62, 0.03), oak, 0.004)
	for y: float in [0.32, 1.95]:
		batch.box(Vector3(0.0, y, 0.028), Vector3(WIDE * 0.86, y + 0.07, 0.042), iron, 0.006)
	batch.box(Vector3(WIDE * 0.38, 1.47, 0.028), Vector3(WIDE * 0.62, 1.5, 0.05), iron, 0.004)
	batch.box(Vector3(WIDE * 0.38, 1.62, 0.028), Vector3(WIDE * 0.62, 1.65, 0.05), iron, 0.004)
	batch.commit("leaf")
	_slot = MeshKit.instance(MeshKit.box(Vector3(WIDE * 0.24, 0.13, 0.012), 0.002), iron, Vector3(WIDE * 0.5, 1.56, 0.034))
	_leaf.add_child(_slot)
	_light = OmniLight3D.new()
	_light.light_color = Color("ffb56a")
	_light.light_energy = 0.0
	_light.omni_range = 1.8
	_light.position = Vector3(0, 1.56, 0.25)
	add_child(_light)
	VoiceBox.give(self, "doorman", 1.55)
	_box = ConversationBox.new()
	add_child(_box)
	_box.chosen.connect(_say)
	_box.walked_away.connect(_never_mind)
	_reach = Interactable.ball(self, 0.45, Vector3(0.1, 1.25, 0.1))
	_reach.used.connect(_knock)
	if CaseState.marks.has("password"):
		_swing(0.0)


func _knock(by: Howard) -> void:
	if asking or open:
		return
	asking = true
	_howard = by
	by.hold(true)
	SoundBank.play_at("knock", global_position + Vector3.UP * 1.4, -2.0, 0.6)
	await get_tree().create_timer(0.7, false).timeout
	SoundBank.play_at("slit", global_position + Vector3.UP * 1.5, 0.0)
	create_tween().tween_property(_slot, "position:x", WIDE * 0.5 + 0.26, 0.12)
	_light.light_energy = 1.1
	CaseState.say("slot_ask")
	await get_tree().create_timer(0.9, false).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_box.open()
	var words: PackedStringArray = PackedStringArray()
	for one: Dictionary in LoreDB.password:
		words.append(one["say"])
	_box.ask(words)


func _say(i: int) -> void:
	_box.listen()
	var said: Dictionary = LoreDB.password[i]
	CaseState.say_line("HOWARD", said["say"])
	await get_tree().create_timer(1.3, false).timeout
	_put_card_away()
	if said["right"]:
		CaseState.say("slot_right")
		SoundBank.play_at("door_clunk", global_position + Vector3.UP, 0.0, 1.1)
		CaseState.mark("password")
		_swing(0.9)
	else:
		CaseState.say("slot_wrong")
		_shut_slot()


func _never_mind() -> void:
	_put_card_away()
	_shut_slot()


func _put_card_away() -> void:
	_box.close()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_howard.hold(false)
	asking = false


func _shut_slot() -> void:
	SoundBank.play_at("slit", global_position + Vector3.UP * 1.5, 0.0, 0.85)
	create_tween().tween_property(_slot, "position:x", WIDE * 0.5, 0.09)
	_light.light_energy = 0.0


## Into the room, and out of everybody's way.
func _swing(seconds: float) -> void:
	open = true
	_reach.enabled = false
	collision_layer = 0
	_light.light_energy = 0.0
	if seconds <= 0.0:
		_leaf.rotation.y = 1.5
		return
	create_tween().tween_property(_leaf, "rotation:y", 1.5, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
