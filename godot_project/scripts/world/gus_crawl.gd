class_name GusCrawl
extends Node3D
## The space under the lockup's floor, half a meter high, and the vent that leads into it. Howard sets Gus down at the vent and for a minute the game is eleven centimeters
## tall: along the joists, past the steam, and through three wires. Space calls him back. Nothing in here can hurt him.
## Built in world space, from StreetLayout.LOCKUP.

signal finished

## In the front wall, at the bottom.
const MOUTH: Vector3 = Vector3(19.5, 0.2, 28.6)
const FLOOR: float = -0.62
const LID: float = -0.14
## Joists that go all the way across but for one end, by x: true is a gap at the south end.
const JOISTS: Array[Array] = [[16.4, false], [13.4, true], [10.4, false]]
const WEST: float = 7.4
const NORTH: float = 21.3
const SOUTH: float = 34.7
const GAP: float = 1.0
## [where, color, what the card calls it]
const WIRES: Array[Array] = [[Vector3(18.7, FLOOR, 34.2), Color("ff4632"), "Red"], [Vector3(13.75, FLOOR, 27.2), Color("4fdc6e"), "Green"], [Vector3(7.9, FLOOR, 34.1), Color("4a90ff"), "Blue"]]
## Across a lane at [x of the middle, z], and how far into its breath each one starts.
const STEAM: Array[Array] = [[17.95, 24.4, 0.0], [17.95, 31.4, 1.4], [14.9, 24.6, 0.4], [14.9, 30.2, 1.9], [11.9, 31.2, 0.9], [11.9, 24.6, 2.2], [8.9, 26.0, 0.2], [8.9, 30.6, 1.6]]
const BITES: int = 4
## Lamps down here light what is down here, and don't come up through the boards.
const LAYER: int = 4

var player: GusPlayer = null
## Bites taken out of each wire.
var bites: Array[int] = [0, 0, 0]

var _howard: Howard
var _grate: Node3D
var _boxes: Array[Node3D] = []
var _reach: Interactable


func _ready() -> void:
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	_dig(batch)
	batch.commit("crawl")
	for i: int in WIRES.size():
		_boxes.append(_junction(i))
	for jet: Array in STEAM:
		var puff: SteamPuff = SteamPuff.new()
		puff.position = Vector3(jet[0], FLOOR, jet[1])
		puff.phase = jet[2]
		add_child(puff)
	var steel: Material = PBRMaterialLibrary.material("metal", Color("9a9c98"))
	var bars: StaticBatch = StaticBatch.new()
	for i: int in 7:
		bars.box(Vector3(-0.18, 0.03 + i * 0.052, -0.012), Vector3(0.18, 0.045 + i * 0.052, 0.012), steel, 0.002)
	for x: float in [-0.2, 0.18]:
		bars.box(Vector3(x, 0.0, -0.015), Vector3(x + 0.02, 0.4, 0.02), steel, 0.004)
	bars.commit("grate")
	_grate = bars
	_grate.position = Vector3(MOUTH.x + 0.01, 0.0, MOUTH.z)
	_grate.rotation.y = PI * 0.5
	add_child(_grate)
	_reach = Interactable.ball(self, 0.38, MOUTH + Vector3(0.1, 0.05, 0))
	_reach.used.connect(_offered)
	for part: Node in batch.find_children("*", "MeshInstance3D", true, false) + _boxes[0].find_children("*", "MeshInstance3D", true, false) + _boxes[1].find_children("*", "MeshInstance3D", true, false) + _boxes[2].find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).layers = 1 | LAYER
	for lamp: Node in find_children("*", "OmniLight3D", true, false):
		(lamp as OmniLight3D).light_cull_mask = LAYER
		(lamp as OmniLight3D).light_volumetric_fog_energy = 0.0
	if CaseState.marks.has("wires"):
		_grate.rotation.x = -1.2
		_reach.enabled = false


## Dirt, joists, and daylight between the boards.
func _dig(batch: StaticBatch) -> void:
	var dirt: Material = PBRMaterialLibrary.material("dirt")
	var wood: Material = PBRMaterialLibrary.material("wood", Color("8a7763"))
	batch.block(Vector3(3.3, FLOOR - 0.2, NORTH), Vector3(19.2, FLOOR, SOUTH), dirt, "dirt", 0.0)
	batch.block(Vector3(WEST - 0.2, FLOOR, NORTH), Vector3(WEST, LID, SOUTH), wood, "wood", 0.0)
	for joist: Array in JOISTS:
		var x: float = joist[0]
		batch.block(Vector3(x - 0.07, FLOOR, NORTH + (0.0 if joist[1] else GAP)), Vector3(x + 0.07, LID, SOUTH - (GAP if joist[1] else 0.0)), wood, "wood", 0.01)
	# Brick piers to go round, and pipes to go under.
	for pier: Vector2 in [Vector2(17.3, 26.4), Vector2(18.3, 32.6), Vector2(15.5, 27.4), Vector2(14.3, 32.6), Vector2(12.6, 28.4), Vector2(11.3, 22.8), Vector2(9.6, 24.0), Vector2(8.3, 28.4), Vector2(9.4, 32.4)]:
		batch.block(Vector3(pier.x - 0.2, FLOOR, pier.y - 0.2), Vector3(pier.x + 0.2, LID, pier.y + 0.2), PBRMaterialLibrary.material("brick_red"), "concrete", 0.01)
	for z: float in [25.6, 29.4, 33.0]:
		batch.bar(Vector3(WEST, LID - 0.07, z), Vector3(19.2, LID - 0.07, z), 0.035, PBRMaterialLibrary.material("copper"))
	# From the hole in the wall, down a ramp of rubble.
	var ramp: PrismMesh = PrismMesh.new()
	ramp.left_to_right = 1.0
	ramp.size = Vector3(0.9, 0.6, 0.42)
	var at: Transform3D = Transform3D(Basis.IDENTITY, Vector3(18.76, FLOOR + 0.3, MOUTH.z))
	batch.add(ramp, dirt, at)
	batch.solid_shape(ramp.create_convex_shape(), at, "dirt")
	var glow: Material = PBRMaterialLibrary.glow(Color("ffb868"), 1.5)
	var x: float = 7.9
	while x < 19.0:
		batch.box(Vector3(x, LID - 0.004, NORTH + 0.3), Vector3(x + 0.012, LID, SOUTH - 0.3), glow, 0.0)
		x += 0.62
	for lamp: Vector3 in [Vector3(17.9, -0.3, 23.0), Vector3(17.9, -0.3, 33.0), Vector3(14.9, -0.3, 27.4), Vector3(11.9, -0.3, 27.4), Vector3(8.9, -0.3, 23.0), Vector3(8.9, -0.3, 31.0)]:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color("ffb060")
		light.light_energy = 0.5
		light.omni_range = 4.6
		light.position = lamp
		add_child(light)


## A gray box, a colored lamp and a colored wire that somebody ran in a hurry.
func _junction(i: int) -> Node3D:
	var out: Node3D = Node3D.new()
	out.name = str(WIRES[i][2])
	out.position = WIRES[i][0]
	add_child(out)
	var color: Color = WIRES[i][1]
	out.add_child(MeshKit.instance(MeshKit.box(Vector3(0.2, 0.2, 0.12), 0.01), PBRMaterialLibrary.worn(Color("4a4e52"), 0.5, 0.5), Vector3(0, 0.34, 0)))
	var bulb: MeshInstance3D = MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.02), Vector2(0.022, -0.012), Vector2(0.022, 0.012), Vector2(0, 0.02)]), 12), PBRMaterialLibrary.glow(color, 5.0), Vector3(0, 0.37, 0.07))
	bulb.name = "Bulb"
	out.add_child(bulb)
	var wire: Node3D = Node3D.new()
	wire.name = "Wire"
	out.add_child(wire)
	var rubber: Material = PBRMaterialLibrary.plain(color.darkened(0.35), 0.45)
	for piece: Array in [[Vector3(0, 0.25, 0), Vector3(0.02, 0.06, 0.03)], [Vector3(0.02, 0.06, 0.03), Vector3(0.1, 0.015, 0.05)], [Vector3(0.1, 0.015, 0.05), Vector3(-0.5, 0.015, 0.02)]]:
		wire.add_child(MeshKit.instance(MeshKit.bar(piece[0], piece[1], 0.011, 8), rubber))
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "Light"
	light.light_color = color
	light.light_energy = 1.1
	light.omni_range = 1.9
	light.position = Vector3(0, 0.3, 0.2)
	out.add_child(light)
	return out


func is_cut(i: int) -> bool:
	return bites[i] >= BITES


func _offered(by: Howard) -> void:
	if not CaseState.gus_in_pocket:
		CaseState.mark("lockup_seen")
		CaseState.say("vent_no_gus")
		return
	send_in(by)


## Down on one knee, the grate comes off, and off he goes.
func send_in(by: Howard) -> void:
	if player != null or CaseState.marks.has("wires"):
		return
	_howard = by
	by.hold(true)
	_reach.enabled = false
	CaseState.say("vent_in")
	SoundBank.play_at("clang", MOUTH, -16.0, 1.8)
	create_tween().tween_property(_grate, "rotation:x", -1.2, 0.3)
	player = GusPlayer.new()
	player.crawl = self
	add_child(player)
	player.global_position = Vector3(18.7, FLOOR + 0.3, MOUTH.z)
	player.take_over()
	_tell()


## A bite at whichever wire he's beside. True if there was one.
func bite(at: Vector3) -> bool:
	for i: int in WIRES.size():
		var wire: Vector3 = WIRES[i][0]
		if is_cut(i) or Vector2(at.x - wire.x, at.z - wire.z).length() > 0.5:
			continue
		bites[i] += 1
		SoundBank.play_at("nibble", wire, -2.0, randf_range(0.9, 1.15))
		if is_cut(i):
			_snap(i)
		_tell()
		return true
	return false


func _snap(i: int) -> void:
	var box: Node3D = _boxes[i]
	SoundBank.play_at("weld", box.global_position, -8.0, 1.6)
	(box.get_node("Bulb") as MeshInstance3D).material_override = PBRMaterialLibrary.plain(Color("1a1a1a"), 0.3)
	(box.get_node("Wire") as Node3D).rotation.x = 0.35
	var light: OmniLight3D = box.get_node("Light") as OmniLight3D
	light.light_energy = 9.0
	light.create_tween().tween_property(light, "light_energy", 0.0, 0.5)
	if range(WIRES.size()).all(func(k: int) -> bool: return is_cut(k)):
		_done()


func _done() -> void:
	player.set_physics_process(false)
	await get_tree().create_timer(0.9, false).timeout
	if player == null:
		return
	_come_back()
	CaseState.mark("wires")
	CaseState.say("vent_done")
	finished.emit()


## Two notes of a whistle, and he's back at the vent.
func call_back() -> void:
	if player == null or CaseState.marks.has("wires"):
		return
	_come_back()
	_reach.enabled = true


func _come_back() -> void:
	player.queue_free()
	player = null
	SoundBank.play_at("squeak", MOUTH, -8.0)
	(get_tree().get_first_node_in_group(&"hud") as Hud).show_card("", PackedStringArray())
	_howard.camera().make_current()
	_howard.hold(false)


func _tell() -> void:
	var words: PackedStringArray = PackedStringArray()
	for i: int in WIRES.size():
		words.append("%s %s" % [WIRES[i][2], "cut" if is_cut(i) else ("·".repeat(BITES - bites[i]))])
	(get_tree().get_first_node_in_group(&"hud") as Hud).show_card("GUS", PackedStringArray(["   ".join(words), "[W A S D] Scamper    [E] Chew", "[SPACE] Whistle him back"]))
