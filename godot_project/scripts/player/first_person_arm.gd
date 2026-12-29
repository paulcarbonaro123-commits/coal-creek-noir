class_name FirstPersonArm
extends Node3D
## One of Howard's arms, from the elbow down: coat sleeve, shirt cuff, glove. The model in the `howard_arm` slot is a pair of rigged arms holding somebody else's
## revolver. This takes the right one, closed the way it was closed on that grip, and leaves the rest behind. An empty slot shows no arm at all.
## Its origin is the middle of the grip, with the barrel along -Z, so whatever is held goes in at the origin.

## How big a unit of that model is, in meters, and where on it the grip is.
const UNIT: float = 0.0085
const GRIP: Vector3 = Vector3(0.0, -1.6, -3.4)
## The frame of its one long clip where he has hold of the gun and isn't doing anything else.
const HELD_AT: float = 0.0
const WOOL: Color = Color(1.55, 1.42, 1.36)
## Drawn with its own lens and pressed up close, so a wall he is standing against can't cut through it.
const LENS: float = 58.0
const DEPTH: float = 0.12
## His own lamp shines past these, not on them.
const LAYER: int = 2

static var _close: Dictionary[Material, BaseMaterial3D] = {}

var skeleton: Skeleton3D
var _shut: Dictionary[int, Quaternion] = {}


## The right arm, or with `left` its mirror image.
static func make(left: bool = false) -> FirstPersonArm:
	var out: FirstPersonArm = FirstPersonArm.new()
	out.name = "LeftArm" if left else "RightArm"
	if left:
		out.scale.x = -1.0
	return out


func _ready() -> void:
	var path: String = AssetManifest.find_model(AssetManifest.PROPS, "howard_arm")
	if path.is_empty():
		return
	var model: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	add_child(model)
	model.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * UNIT), Basis(Vector3.UP, PI) * -GRIP * UNIT)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.play(player.get_animation_list()[0])
	player.seek(HELD_AT, true)
	player.stop(true)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).skin == null:
			(node as MeshInstance3D).queue_free()
		else:
			(node as MeshInstance3D).extra_cull_margin = 1.0
	# The other arm goes where nobody will ever look for it.
	var other: int = skeleton.find_bone("L_arm_00")
	skeleton.set_bone_pose_scale(other, Vector3.ONE * 0.0001)
	skeleton.set_bone_pose_position(other, skeleton.get_bone_pose_position(skeleton.find_bone("R_arm_024")))
	if scale.x < 0.0:
		close_fist()
	_add_cuff()
	hold_close(self, WOOL)


func is_there() -> bool:
	return skeleton != null


## The finger that was on a trigger goes round with the others.
func close_fist() -> void:
	if skeleton == null:
		return
	for pair: Array in [["R_point1_031", "R_middle1_035"], ["R_point2_032", "R_middle2_036"], ["R_point3_033", "R_middle3_037"]]:
		skeleton.set_bone_pose_rotation(skeleton.find_bone(pair[0]), skeleton.get_bone_pose_rotation(skeleton.find_bone(pair[1])))


## Every finger straight, the way somebody reaches for a ledge, or some of the way there for something fat. Or as it was.
func open_hand(now: bool, how_far: float = 0.85) -> void:
	if skeleton == null:
		return
	for bone: int in skeleton.get_bone_count():
		var called: String = skeleton.get_bone_name(bone)
		if not called.begins_with("R_") or not ["point", "middle", "ring", "pink", "thumb"].any(func(word: String) -> bool: return called.to_lower().contains(word)):
			continue
		if now:
			_shut[bone] = skeleton.get_bone_pose_rotation(bone)
			skeleton.set_bone_pose_rotation(bone, _shut[bone].slerp(skeleton.get_bone_rest(bone).basis.get_rotation_quaternion(), how_far))
		elif _shut.has(bone):
			skeleton.set_bone_pose_rotation(bone, _shut[bone])


## A half inch of white shirt, between the coat and the glove.
func _add_cuff() -> void:
	var wrist: Vector3 = _at("R_wrist_026")
	var along: Vector3 = (_at("R_elbow_025") - wrist).normalized()
	var linen: StandardMaterial3D = PBRMaterialLibrary.worn(Color("c9c4b6"), 0.85, 0.0, 0.08)
	var cuff: MeshInstance3D = MeshKit.instance(MeshKit.lathe(PackedVector2Array([
		Vector2(0.0275, 0.0), Vector2(0.0315, 0.001), Vector2(0.0325, 0.006), Vector2(0.0335, 0.03), Vector2(0.029, 0.03), Vector2(0.0275, 0.0)]), 28), linen)
	cuff.name = "Cuff"
	cuff.transform = Transform3D(Basis(Quaternion(Vector3.UP, along)), wrist - along * 0.014)
	add_child(cuff)


## Where a bone is, in this node's own space.
func _at(bone: String) -> Vector3:
	var out: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	var step: Node = skeleton
	while step != self:
		if step is Node3D:
			out = (step as Node3D).transform * out
		step = step.get_parent()
	return out


## Puts everything under `held` on the close lens, and takes its shadow away. `tint` is for the arm's own cloth.
static func hold_close(held: Node3D, tint: Color = Color.WHITE) -> void:
	for node: Node in held.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(node as GeometryInstance3D).layers = LAYER
		var part: MeshInstance3D = node as MeshInstance3D
		if part == null or part.mesh == null:
			continue
		if part.material_override is BaseMaterial3D:
			part.material_override = _on_close_lens(part.material_override as BaseMaterial3D, Color.WHITE)
			continue
		for i: int in part.mesh.get_surface_count():
			var skin: BaseMaterial3D = part.get_active_material(i) as BaseMaterial3D
			if skin != null:
				part.set_surface_override_material(i, _on_close_lens(skin, tint))


static func _on_close_lens(skin: BaseMaterial3D, tint: Color) -> BaseMaterial3D:
	if skin.use_z_clip_scale:
		return skin
	if not _close.has(skin):
		var out: BaseMaterial3D = skin.duplicate() as BaseMaterial3D
		out.albedo_color *= tint
		out.use_z_clip_scale = true
		out.z_clip_scale = DEPTH
		out.use_fov_override = true
		out.fov_override = LENS
		_close[skin] = out
	return _close[skin]
