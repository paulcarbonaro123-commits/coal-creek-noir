class_name PropLoader
extends RefCounted
## Puts a dropped-in model in a slot, or the stand-in that `fallback` builds.

## Stand-ins made of a lot of small pieces that never move by themselves. They're gathered into one mesh for each material, and every one of them in the scene shares it.
const GATHERED: Array[String] = ["brass_scrip", "gus_cage", "coffee_trolley", "coffee_cup", "coffee_flask", "medkit", "insoles", "vest", "precinct_desk", "brick"]

static var _painted: Dictionary[String, BaseMaterial3D] = {}
static var _melts: Dictionary[String, ArrayMesh] = {}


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
				node = _fitted(node, AssetManifest.FITS[path.get_file()], slot)
	if node == null:
		node = Node3D.new()
		fallback.call(node)
		if slot in GATHERED:
			_gather(node, slot)
	node.name = slot.to_pascal_case()
	node.set_meta(&"slot", slot)
	node.transform = at
	parent.add_child(node, true)
	return node


static var _gathered: Dictionary[String, WeakRef] = {}


static func _gather(node: Node3D, slot: String) -> void:
	var before: Mesh = (_gathered[slot] as WeakRef).get_ref() as Mesh if _gathered.has(slot) else null
	var materials: Array[Material] = []
	var whole: ArrayMesh = ArrayMesh.new()
	var heaps: Dictionary[Material, StaticBatch.Heap] = {}
	var batch: StaticBatch = StaticBatch.new()
	for each: Node in node.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = each as MeshInstance3D
		var at: Transform3D = part.transform
		var up: Node3D = part.get_parent() as Node3D
		while up != node:
			at = up.transform * at
			up = up.get_parent() as Node3D
		if not materials.has(part.material_override):
			materials.append(part.material_override)
		if before == null:
			batch.add(part.mesh, part.material_override, at)
	heaps = batch.heaps()
	if before == null:
		for material: Material in materials:
			whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, heaps[material].arrays())
			whole.surface_set_material(whole.get_surface_count() - 1, material)
		_gathered[slot] = weakref(whole)
	batch.free()
	for each: Node in node.get_children():
		if each is MeshInstance3D or not each.find_children("*", "MeshInstance3D", true, false).is_empty():
			node.remove_child(each)
			each.free()
	var out: MeshInstance3D = MeshInstance3D.new()
	out.name = "Whole"
	out.mesh = before if before != null else whole
	node.add_child(out)


## Stands somebody else's model in a slot: at the slot's angle, on the slot's origin.
static func _fitted(model: Node3D, fit: Dictionary, slot: String) -> Node3D:
	_unskin(model)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		if fit.has("drop") and (node as MeshInstance3D).mesh.surface_get_material(0).resource_name.contains(str(fit["drop"])):
			node.free()
	if fit.has("paint"):
		_repaint(model, fit["paint"])
	var holder: Node3D = Node3D.new()
	holder.add_child(model)
	model.transform = Transform3D(Basis.from_euler(fit["turn"]), Vector3.ZERO) * model.transform
	# To size: so many meters along one axis, or a plain multiple.
	if fit.has("long"):
		var wanted: Vector3 = fit["long"]
		var now: Vector3 = bounds_of(model).size
		var axis: int = wanted.max_axis_index()
		model.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * wanted[axis] / now[axis]), Vector3.ZERO) * model.transform
	if fit.has("box"):
		model.transform = Transform3D(Basis.IDENTITY.scaled((fit["box"] as Vector3) / bounds_of(model).size), Vector3.ZERO) * model.transform
	var away: Vector3 = fit.get("origin", Vector3.ZERO)
	if fit.get("rest", false):
		var box: AABB = bounds_of(model)
		away = Vector3(box.get_center().x, box.position.y, box.get_center().z)
	model.position -= away
	if not fit.get("melt", false):
		return holder
	var whole: Node3D = _melted(holder, slot)
	var body: Node3D = whole.get_node_or_null("Body") as Node3D
	if body != null and fit.get("rest", false):
		# A tilted part's box is bigger than the part is. Now that it's all one mesh, the floor can be found properly.
		body.position.y -= bounds_of(whole).position.y
	return whole


## Many of one thing, drawn as one: a wood. Only for a slot whose model is melted. False if there is no such model, and then nothing is drawn.
static func scatter(slot: String, parent: Node3D, spots: Array[Transform3D]) -> bool:
	var path: String = AssetManifest.find_model(AssetManifest.PROPS, slot)
	if path.is_empty() or spots.is_empty():
		return false
	var one: Node3D = spawn(slot, parent, StandIns.nothing)
	var body: MeshInstance3D = one.get_node_or_null("Body") as MeshInstance3D
	if body == null:
		one.queue_free()
		return false
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = body.mesh
	many.instance_count = spots.size()
	for i: int in spots.size():
		many.set_instance_transform(i, spots[i] * body.transform)
	var out: MultiMeshInstance3D = MultiMeshInstance3D.new()
	out.name = slot.to_pascal_case() + "s"
	out.multimesh = many
	parent.add_child(out)
	one.queue_free()
	return true


## Another color for a named material: a car isn't always the one in the brochure. The rest of it is as it came.
static func _repaint(model: Node3D, paints: Dictionary) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		for i: int in part.mesh.get_surface_count():
			var skin: BaseMaterial3D = part.mesh.surface_get_material(i) as BaseMaterial3D
			if skin == null or not paints.has(skin.resource_name):
				continue
			var key: String = "%s/%s" % [part.mesh.resource_path, skin.resource_name]
			if not _painted.has(key):
				var coat: Array = paints[skin.resource_name]
				var fresh: BaseMaterial3D = skin.duplicate() as BaseMaterial3D
				fresh.albedo_color = coat[0]
				fresh.metallic = coat[1]
				fresh.roughness = coat[2]
				if fresh.albedo_color.a < 1.0:
					fresh.albedo_texture = null
					fresh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				_painted[key] = fresh
			part.set_surface_override_material(i, _painted[key])


## A tree that comes as sixty branches, or a car in fifty pieces, made into one mesh with a surface for each material. Every copy shares it.
static func _melted(holder: Node3D, slot: String) -> Node3D:
	if not _melts.has(slot):
		var tools: Dictionary[Material, SurfaceTool] = {}
		for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
			var part: MeshInstance3D = node as MeshInstance3D
			var at: Transform3D = Transform3D.IDENTITY
			var step: Node = part
			while step != holder:
				if step is Node3D:
					at = (step as Node3D).transform * at
				step = step.get_parent()
			for i: int in part.mesh.get_surface_count():
				var skin: Material = part.get_active_material(i) if part.is_inside_tree() else (part.get_surface_override_material(i) if part.get_surface_override_material(i) != null else part.mesh.surface_get_material(i))
				if not tools.has(skin):
					tools[skin] = SurfaceTool.new()
				tools[skin].append_from(part.mesh, i, at)
		var whole: ArrayMesh = ArrayMesh.new()
		for skin: Material in tools:
			tools[skin].set_material(skin)
			tools[skin].commit(whole)
		_melts[slot] = whole
	holder.free()
	var out: Node3D = Node3D.new()
	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _melts[slot]
	out.add_child(body)
	return out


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
