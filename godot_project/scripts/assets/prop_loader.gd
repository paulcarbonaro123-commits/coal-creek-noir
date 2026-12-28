class_name PropLoader
extends RefCounted
## Puts a dropped-in model in a slot, or the stand-in that `fallback` builds.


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
