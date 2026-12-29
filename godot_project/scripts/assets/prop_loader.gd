class_name PropLoader
extends RefCounted
## Puts a dropped-in model in a slot, or the stand-in that `fallback` builds.


## The box round everything in a prop, as its parent sees it.
static func bounds_of(prop: Node3D) -> AABB:
	var out: AABB = AABB()
	var first: bool = true
	for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		var at: Transform3D = Transform3D.IDENTITY
		var step: Node = part
		while step != prop.get_parent() and step is Node3D:
			at = (step as Node3D).transform * at
			step = step.get_parent()
		var box: AABB = at * part.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


static func spawn(slot: String, parent: Node3D, fallback: Callable, at: Transform3D = Transform3D.IDENTITY) -> Node3D:
	var path: String = AssetManifest.find_model(AssetManifest.PROPS, slot)
	var node: Node3D = null
	if not path.is_empty():
		var scene: PackedScene = load(path) as PackedScene
		if scene != null:
			node = scene.instantiate() as Node3D
			if node != null and AssetManifest.FITS.has(path.get_file()):
				node = _fitted(node, AssetManifest.FITS[path.get_file()])
	if node == null:
		node = Node3D.new()
		fallback.call(node)
	node.name = slot.to_pascal_case()
	node.transform = at
	parent.add_child(node, true)
	return node


## Stands somebody else's model in a slot: at the slot's angle, on the slot's origin.
static func _fitted(model: Node3D, fit: Dictionary) -> Node3D:
	_unskin(model)
	var holder: Node3D = Node3D.new()
	holder.add_child(model)
	model.transform = Transform3D(Basis.from_euler(fit["turn"]), Vector3.ZERO) * model.transform
	var away: Vector3 = fit.get("origin", Vector3.ZERO)
	if fit.get("rest", false):
		var box: AABB = bounds_of(model)
		away = Vector3(box.get_center().x, box.position.y, box.get_center().z)
	model.position -= away
	return holder


## A gun exported with a skeleton says its box is somewhere it isn't. Nothing here bends, so every part is put where its bone holds it, and the skin comes off.
static func _unskin(model: Node3D) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		if part.skin == null:
			continue
		var bones: Skeleton3D = part.get_node_or_null(part.skeleton) as Skeleton3D
		if bones == null:
			continue
		var bone: int = part.skin.get_bind_bone(0)
		if not part.skin.get_bind_name(0).is_empty():
			bone = bones.find_bone(part.skin.get_bind_name(0))
		var held: Transform3D = bones.get_bone_global_rest(bone) * part.skin.get_bind_pose(0)
		part.skin = null
		part.skeleton = NodePath()
		part.get_parent().remove_child(part)
		part.owner = null
		bones.add_child(part)
		part.transform = held
