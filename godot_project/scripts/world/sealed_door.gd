class_name SealedDoor
extends Node3D
## Number 29. A door up one step, with a lamp on behind it, a radio going low, and somebody's coat on a hook on the other side of the glass. It is locked, it stays locked until the last act, and he can't say why he minds.
## The node is on the step, and +Z is the street. The radio is a StoreRadio in the scene. Whose door it is isn't written down anywhere in the game.

const WARM: Color = Color("ffc36a")
## A long coat on a hook, from behind: x is across, y is up from the bottom of the glass.
const COAT: PackedVector2Array = [Vector2(-0.17, 0.0), Vector2(0.18, 0.0), Vector2(0.15, 0.34), Vector2(0.2, 0.3), Vector2(0.22, 0.36), Vector2(0.15, 0.62), Vector2(0.05, 0.7), Vector2(0.02, 0.76), Vector2(-0.02, 0.76), Vector2(-0.05, 0.7), Vector2(-0.15, 0.62), Vector2(-0.22, 0.34), Vector2(-0.19, 0.29), Vector2(-0.14, 0.34)]

var tries: int = 0

var _leaf: Node3D
var _handle: Node3D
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
	for panel: Array in [[0.12, 0.16, 0.48, 0.86], [0.6, 0.16, 0.96, 0.86]]:
		leaf.box(Vector3(panel[0], panel[1], 0.02), Vector3(panel[2], panel[3], 0.04), green, 0.012)
	# Pebbled glass over that, with the lamp in it, and a shape he'd know anywhere.
	leaf.box(Vector3(0.14, 1.12, 0.022), Vector3(0.94, 1.98, 0.03), PBRMaterialLibrary.glow(WARM.darkened(0.25), 0.75), 0.0)
	for bar: Array in [[0.1, 1.06, 0.98, 1.13], [0.1, 1.96, 0.98, 2.03], [0.1, 1.06, 0.16, 2.03], [0.92, 1.06, 0.98, 2.03]]:
		leaf.box(Vector3(bar[0], bar[1], 0.02), Vector3(bar[2], bar[3], 0.045), green, 0.006)
	leaf.add(MeshKit.cutout(COAT, 0.002), PBRMaterialLibrary.plain(Color("3a2412"), 1.0), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.42, 1.13, 0.032)))
	var brass: Material = PBRMaterialLibrary.worn(Color("a07c3c"), 0.3, 0.9, 0.1)
	_handle = LockedDoor.handle()
	_handle.position = Vector3(0.99, 0.95, 0.032)
	_leaf.add_child(_handle)
	# The number, on the lintel, polished. Nobody's seen who does it.
	batch_number(brass)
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


## Two brass figures, cut out and screwed on. A 2 and a 9.
func batch_number(brass: Material) -> void:
	for figure: Array in [["2", -0.055], ["9", 0.055]]:
		var words: Label3D = RoomKit.words(self, figure[0], Vector3(figure[1], 2.795, 0.194), 0.0, 0.17, Color("d8a850"), true)
		words.name = "Number" + str(figure[0])
	add_child(MeshKit.instance(MeshKit.box(Vector3(0.3, 0.17, 0.008), 0.004), PBRMaterialLibrary.plain(Color("1a120c"), 0.5), Vector3(0, 2.8, 0.186)))
	for x: float in [-0.13, 0.13]:
		add_child(MeshKit.instance(MeshKit.box(Vector3(0.012, 0.012, 0.006), 0.003), brass, Vector3(x, 2.8, 0.193)))


## Twice: the knob, and then the shoulder.
func _tried(by: Howard) -> void:
	tries += 1
	LockedDoor.double_rattle(_handle, by)
	var tween: Tween = create_tween()
	for push: float in [0.012, 0.0, 0.016, 0.0]:
		tween.tween_property(_leaf, "rotation:y", push, 0.055)
		if push == 0.0:
			tween.tween_interval(LockedDoor.BEAT - 0.11)
	CaseState.mark("sealed_door")
	CaseState.say("sealed_door")
