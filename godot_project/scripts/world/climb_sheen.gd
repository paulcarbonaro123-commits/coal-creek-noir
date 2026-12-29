class_name ClimbSheen
extends RefCounted
## What marks a thing that can be climbed: the edges of it take a little moonlight, and there is chalk and salt where other gloves have been. Nothing floats and
## nothing blinks. It comes up as Howard gets close, or as he looks along it, and at any other time it is a pipe.


## Goes over everything a finished batch is made of.
static func on(batch: Node3D) -> void:
	for node: Node in batch.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = PBRMaterialLibrary.climb_sheen()
