class_name StormGrate
extends Node3D
## An iron grate in the road, over a storm drain that comes up somewhere else. Pry one end up and both are open: E, and he goes along on his hands and knees and out of the other one. Nobody
## follows. The node is on the ground in the middle.

## The other end.
@export var other: NodePath

var lock: ToolLock
var down: Interactable

var _iron: Node3D


func _ready() -> void:
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	batch.box(Vector3(-0.42, 0.001, -0.42), Vector3(0.42, 0.006, 0.42), PBRMaterialLibrary.plain(Color("020203"), 1.0), 0.0)
	for side: float in [-0.44, 0.44]:
		batch.box(Vector3(side - 0.035, 0, -0.475), Vector3(side + 0.035, 0.02, 0.475), PBRMaterialLibrary.material("rust"), 0.004)
		batch.box(Vector3(-0.475, 0, side - 0.035), Vector3(0.475, 0.02, side + 0.035), PBRMaterialLibrary.material("rust"), 0.004)
	batch.commit("drain")
	_iron = Node3D.new()
	add_child(_iron)
	for i: int in 8:
		_iron.add_child(MeshKit.instance(MeshKit.box(Vector3(0.035, 0.022, 0.8), 0.004), PBRMaterialLibrary.material("metal"), Vector3(-0.36 + i * 0.103, 0.014, 0)))
	down = Interactable.ball(self, 0.42, Vector3(0, 0.12, 0))
	down.enabled = false
	down.used.connect(_go_along)
	lock = ToolLock.on(self, "prybar", Vector3(0, 0.12, 0), 0.42, "needs_prybar_grate")
	lock.opened.connect(_up)


func _up(at_once: bool) -> void:
	down.enabled = true
	var aside: Vector3 = Vector3(0.78, 0.03, 0.1)
	if at_once:
		_iron.position = aside
		return
	SoundBank.play_at("clang", global_position, -4.0, 0.7)
	var tween: Tween = create_tween().set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(_iron, "position", aside, 0.45)
	tween.parallel().tween_property(_iron, "rotation:y", 0.25, 0.45)
	CaseState.think_once("grate_open")
	var far: StormGrate = get_node_or_null(other) as StormGrate
	if far != null and not far.lock.is_open:
		# From underneath it's only heavy.
		far.lock.is_open = true
		far.lock.enabled = false
		CaseState.use_up(far)
		far._up(true)


func _go_along(by: Howard) -> void:
	var far: StormGrate = get_node_or_null(other) as StormGrate
	if far == null or by.is_busy():
		return
	var zone: Zone = Zone.of(self)
	by.hold(true)
	SoundBank.play_at("drip", global_position, 0.0, 0.7)
	await zone.hud.fade_out(0.35)
	SoundBank.play_flat("step_dirt", -8.0, 0.7)
	by.put_at(far.global_position + far.global_basis.z * 0.75 + Vector3.UP * 0.06, far.global_rotation.y + PI)
	await get_tree().create_timer(0.5, false).timeout
	by.hold(false)
	await zone.hud.fade_in(0.45)
