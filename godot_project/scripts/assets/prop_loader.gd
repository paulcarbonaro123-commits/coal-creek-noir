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
	if node == null:
		node = Node3D.new()
		fallback.call(node)
	node.name = slot.to_pascal_case()
	node.transform = at
	parent.add_child(node, true)
	return node
