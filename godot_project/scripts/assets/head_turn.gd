class_name HeadTurn
extends SkeletonModifier3D
## A neck. Turns one bone about the upright, after whatever clip is playing has had its say. The shoulders, the hips and the feet stay where they were.

var bone: int = -1
## Radians, to his left.
var turn: float = 0.0


func _process_modification_with_delta(_delta: float) -> void:
	var bones: Skeleton3D = get_skeleton()
	if bones == null or bone < 0 or absf(turn) < 0.002:
		return
	var up: Vector3 = (bones.global_basis.inverse() * Vector3.UP).normalized()
	var pose: Transform3D = bones.get_bone_global_pose(bone)
	bones.set_bone_global_pose(bone, Transform3D(Basis(up, turn) * pose.basis, pose.origin))
