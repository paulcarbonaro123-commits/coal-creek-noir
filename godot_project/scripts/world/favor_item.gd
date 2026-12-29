class_name FavorItem
extends Node3D
## Something a favor is about, lying where it was left. It can be found before anybody has asked for it.

@export var favor: String = ""
## A prop slot: carburetor, clipboard or grease_trap.
@export var slot: String = ""
## Something with a lid, that stays where it is and is emptied. Everything else goes in his pocket.
@export var is_box: bool = false

var _lid: Node3D
var _reach: Interactable


func _ready() -> void:
	if CaseState.is_used_up(self) and not is_box:
		queue_free()
		return
	var builders: Dictionary[String, Callable] = {"carburetor": GearModels.carburetor, "clipboard": GearModels.clipboard, "grease_trap": GearModels.grease_trap, "toolbox": GearModels.grease_trap, "county_history": ToolModels.county_history, "hubcap": ToolModels.hubcap}
	PropLoader.spawn(slot, self, builders.get(slot, StandIns.nothing))
	if slot == "clipboard" and not AssetManifest.find_model(AssetManifest.PROPS, slot).is_empty():
		var sheet: Node3D = Node3D.new()
		sheet.scale = Vector3(0.68, 1.0, 0.72)
		add_child(sheet)
		sheet.add_child(MeshKit.instance(MeshKit.box(Vector3(0.2, 0.002, 0.27), 0.0), PBRMaterialLibrary.worn(Color("cfc6ac"), 0.9), Vector3(0, 0.0075, 0.015)))
		GearModels.last_run(sheet)
	if is_box:
		_lid = Node3D.new()
		_lid.visible = slot == "grease_trap"
		_lid.position = Vector3(0, 0.4, -0.3)
		add_child(_lid)
		_lid.add_child(MeshKit.instance(MeshKit.box(Vector3(0.94, 0.02, 0.64), 0.006), PBRMaterialLibrary.material("metal", Color("9a9c98")), Vector3(0, 0.012, 0.3)))
		var body: StaticBody3D = StaticBody3D.new()
		body.set_meta(&"surface", "metal")
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = Vector3(0.92, 0.42, 0.62) if slot == "grease_trap" else Vector3(0.52, 0.45, 0.38)
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 0.21
		body.add_child(collider)
		add_child(body)
	_reach = Interactable.ball(self, 0.45 if is_box else 0.24, Vector3(0, 0.35 if is_box else 0.05, 0))
	_reach.used.connect(_found)
	if CaseState.is_used_up(self):
		_reach.enabled = false
		_lid.rotation.x = -1.9


func _found(_by: Howard) -> void:
	_reach.enabled = false
	CaseState.use_up(self)
	CaseState.say("found_" + favor)
	CaseState.deliver(favor)
	if not is_box:
		SoundBank.play_at("cassette", global_position, -2.0, 0.8)
		queue_free()
		return
	SoundBank.play_at("clang", global_position, -8.0, 1.2)
	var tween: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_lid, "rotation:x", -1.9, 0.5)
	if slot == "grease_trap":
		tween.tween_callback(func() -> void: SoundBank.play_at("drip", global_position, 0.0, 0.6)).set_delay(0.5)
