class_name CharacterVisualLoader
extends Node3D
## How a person looks. Loads `res://assets/models/characters/<character_id>.glb` (or .gltf, .fbx, .tscn) with its AnimationPlayer or
## AnimationTree. While the slot is empty it shows one flat silhouette at the right height, and says so once in the output.
## Nobody is ever built out of boxes, capsules or spheres.

const BLEND: float = 0.25
## Mixamo files often carry their T-pose along as a clip one frame long. Nothing this short is a performance.
const SHORTEST_CLIP: float = 0.2
## Words to look for in a clip's name, best first. Every pose falls back to idle.
const CLIP_WORDS: Dictionary[String, Array] = {
	"idle": ["idle", "breath", "stand", "mixamo_com", "mixamo.com", "take"],
	"talk": ["talk", "gesture", "speak", "argu"],
	"walk": ["walk"],
	"run": ["run", "jog", "walk"],
	"tense": ["tense", "ready", "guard", "aim"],
	"flinch": ["flinch", "duck", "cower", "crouch"],
	"stagger": ["stagger", "hit", "react", "stumble"],
	"down": ["down", "fall", "death", "knock"],
}

## How Tunn dresses people. On a silhouette it's the shader's numbers. On a real model, anything whose material sounds like a coat is dyed.
const MAROON: Color = Color("6a1822")
const OUTFITS: Dictionary[String, Dictionary] = {
	"lookout": {"jacket": 0.75, "build": 1.0},
	"spotter": {"jacket": 1.0, "build": 1.02, "fedora": 1.0},
	"enforcer": {"jacket": 1.0, "build": 1.24, "fedora": 1.0, "mustache": 1.0},
	"bruiser": {"jacket": 1.0, "build": 1.42, "mustache": 1.0},
	"foreman": {"jacket": 1.0, "build": 1.32, "fedora": 1.0, "mustache": 1.0},
}
const COAT_WORDS: Array[String] = ["coat", "jacket", "suit", "blazer", "tux", "top", "torso"]
const TALL: Dictionary[String, float] = {"spotter": 1.74, "enforcer": 1.88, "bruiser": 2.0, "foreman": 1.86, "vera": 1.66, "captain": 1.68, "dr_squip": 1.64, "miss_ansel": 1.66, "gamer": 1.7, "teen": 1.64, "skater": 1.52, "kid": 1.36, "pizza_sal": 1.72, "madame_zora": 1.6, "scooper": 1.7, "barista": 1.68, "porch_neighbor": 1.58, "yardman": 1.8}

## How much of his height a silhouette's mouth is at, when he isn't standing up straight.
const STANDS: Dictionary[String, float] = {"stagger": 0.82, "flinch": 0.66, "down": 0.3}

## As far as a neck goes, and how quickly.
const NECK: float = 1.4
const NECK_SPEED: float = 3.0

const LOOPED: Array[String] = ["idle", "talk", "walk", "run", "tense"]

@export var character_id: String = ""
## Used when the vault has no height for them.
@export var fallback_height: float = 1.75

var pose: String = ""
## Which way he would like his head, from straight in front of him, in radians. Whoever he belongs to sets it. The rest of him never follows.
var glance: float = 0.0
## Which way it is.
var head_turn: float = 0.0

var _player: AnimationPlayer
var _tree: AnimationTree
var _marker: MeshInstance3D
var _skeleton: Skeleton3D
var _head: int = -1
var _neck: HeadTurn
var _lean: float = 0.0
static var _announced: Array[String] = []


func _ready() -> void:
	fallback_height = TALL.get(character_id, fallback_height)
	var path: String = AssetManifest.find_model(AssetManifest.CHARACTERS, character_id)
	if not path.is_empty() and _load_model(path):
		set_pose("idle")
		return
	_show_marker()
	if not _announced.has(character_id):
		_announced.append(character_id)
		print("[asset slot empty] %s%s.glb : %s" % [AssetManifest.CHARACTERS, character_id, AssetManifest.CHARACTER_SLOTS.get(character_id, "")])


func has_model() -> bool:
	return _marker == null


## Where the words come out, in the world. On a model it's wherever the head has got to. On a silhouette it's as high as he's standing.
func mouth() -> Vector3:
	if _skeleton != null:
		return _skeleton.global_transform * _skeleton.get_bone_global_pose(_head).origin
	return global_position + Vector3.UP * LoreDB.height_of(character_id, fallback_height) * float(STANDS.get(pose, 0.9))


## The bone called the head, and not the one at the top of it.
func _find_head(model: Node3D) -> void:
	for node: Node in model.find_children("*", "Skeleton3D", true, false):
		var bones: Skeleton3D = node as Skeleton3D
		for i: int in bones.get_bone_count():
			var called: String = bones.get_bone_name(i).to_lower()
			if called.ends_with("head"):
				_skeleton = bones
				_head = i
				_neck = HeadTurn.new()
				_neck.bone = i
				bones.add_child(_neck)
				return


func set_pose(wanted: String) -> void:
	if pose == wanted:
		return
	pose = wanted
	if _marker != null:
		_move_marker()
	elif _tree != null and _tree.tree_root is AnimationNodeStateMachine:
		var states: AnimationNodeStateMachine = _tree.tree_root as AnimationNodeStateMachine
		if states.has_node(wanted):
			var playback: AnimationNodeStateMachinePlayback = _tree.get("parameters/playback")
			playback.travel(wanted)
	elif _player != null:
		var clip: String = _clip_for(wanted)
		if not clip.is_empty():
			# Clips come out of a .glb set to play once. Standing, talking and walking don't stop.
			if wanted in LOOPED:
				_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			_player.play(clip, BLEND)


## A head goes where it's asked to and no further. Only in a dream does it go looking for Howard by itself, and then it doesn't let go of him.
func _process(delta: float) -> void:
	var wanted: float = glance
	if CaseState.nightmare_stare_mode:
		var howard: Node3D = get_tree().get_first_node_in_group(&"howard") as Node3D
		wanted = bearing(howard.global_position) if howard != null else 0.0
	wanted = clampf(wanted, -NECK, NECK)
	if is_equal_approx(head_turn, wanted):
		return
	head_turn = lerpf(head_turn, wanted, 1.0 - exp(-NECK_SPEED * delta))
	if absf(head_turn - wanted) < 0.002:
		head_turn = wanted
	if _neck != null:
		_neck.turn = head_turn
	elif _marker != null:
		(_marker.material_override as ShaderMaterial).set_shader_parameter("head_turn", head_turn)


## How far round from the way he's standing a spot is.
func bearing(spot: Vector3) -> float:
	var to: Vector3 = global_transform.affine_inverse() * spot
	return atan2(to.x, to.z)


## Turns all of him toward a spot, on the level, over time. For a man who is walking, or guarding something. Nobody on the street is ever asked to.
func face(target: Vector3, delta: float) -> void:
	if CaseState.nightmare_stare_mode:
		return
	var to: Vector3 = target - global_position
	if Vector2(to.x, to.z).length() < 0.05:
		return
	global_rotation.y = lerp_angle(global_rotation.y, atan2(to.x, to.z), 1.0 - exp(-5.0 * delta))


func _load_model(path: String) -> bool:
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		push_warning("CharacterVisualLoader: %s did not load as a scene" % path)
		return false
	var model: Node3D = scene.instantiate() as Node3D
	if model == null:
		return false
	add_child(model)
	_find_head(model)
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	var trees: Array[Node] = model.find_children("*", "AnimationTree", true, false)
	_player = players[0] as AnimationPlayer if players.size() > 0 else null
	_tree = trees[0] as AnimationTree if trees.size() > 0 else null
	if _tree != null:
		_tree.active = true
	_borrow_clips(model)
	_fit_height(model)
	if OUTFITS.has(character_id):
		_dye(model)
	return true


func _dye(model: Node3D) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		for i: int in part.mesh.get_surface_count():
			var skin: BaseMaterial3D = part.get_active_material(i) as BaseMaterial3D
			if skin == null or not COAT_WORDS.any(func(word: String) -> bool: return (skin.resource_name + part.name).to_lower().contains(word)):
				continue
			var dyed: BaseMaterial3D = skin.duplicate() as BaseMaterial3D
			dyed.albedo_color = MAROON
			part.set_surface_override_material(i, dyed)


## Lends the clips in models/animations/ to this skeleton, under the file's own name.
func _borrow_clips(model: Node3D) -> void:
	if _tree != null or model.find_children("*", "Skeleton3D", true, false).is_empty():
		return
	for slot: String in AssetManifest.ANIMATION_SLOTS:
		var path: String = AssetManifest.find_model(AssetManifest.ANIMATIONS, slot)
		if path.is_empty():
			continue
		var source: Node = (load(path) as PackedScene).instantiate()
		var players: Array[Node] = source.find_children("*", "AnimationPlayer", true, false)
		if players.size() > 0:
			var from: AnimationPlayer = players[0] as AnimationPlayer
			var best: String = ""
			for clip_name: String in from.get_animation_list():
				if _moves(from.get_animation(clip_name)):
					best = clip_name
			if not best.is_empty():
				if _player == null:
					_player = AnimationPlayer.new()
					model.add_child(_player)
				var library: AnimationLibrary = AnimationLibrary.new()
				var clip: Animation = from.get_animation(best).duplicate() as Animation
				_drop_strange_bones(clip, model)
				clip.loop_mode = Animation.LOOP_LINEAR if slot in LOOPED else Animation.LOOP_NONE
				library.add_animation(slot, clip)
				_player.add_animation_library("shared_" + slot, library)
		source.free()


## A clip lent by somebody with more bones than this one brings along tracks with nothing to move.
func _drop_strange_bones(clip: Animation, model: Node3D) -> void:
	for track: int in range(clip.get_track_count() - 1, -1, -1):
		var path: NodePath = clip.track_get_path(track)
		var bones: Skeleton3D = model.get_node_or_null(NodePath(path.get_concatenated_names())) as Skeleton3D
		if bones == null or (path.get_subname_count() > 0 and bones.find_bone(path.get_subname(0)) < 0):
			clip.remove_track(track)


## Long enough to be a performance, and more than one pose in it. Mixamo's "Take 001" is nine seconds of standing still.
static func _moves(clip: Animation) -> bool:
	if clip.length < SHORTEST_CLIP:
		return false
	for track: int in clip.get_track_count():
		if clip.track_get_key_count(track) > 1:
			return true
	return false


func _clip_for(wanted: String) -> String:
	var clips: Array[String] = []
	for clip: String in _player.get_animation_list():
		if _moves(_player.get_animation(clip)):
			clips.append(clip)
	for word: String in CLIP_WORDS.get(wanted, [wanted]):
		for clip: String in clips:
			if clip.to_lower().contains(word):
				return clip
	if wanted != "idle":
		return _clip_for("idle")
	return clips[0] if clips.size() > 0 else ""


## Whatever units a model came in, he stands as tall as the vault says, with his feet on the floor.
func _fit_height(model: Node3D) -> void:
	var bounds: AABB = AABB()
	var first: bool = true
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		var box: AABB = _to_model(part, model) * part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	if first or bounds.size.y < 0.001:
		return
	var wanted: float = LoreDB.height_of(character_id, fallback_height)
	var grow: float = wanted / bounds.size.y
	model.scale *= grow
	# Some rigs keep their origin at the hips. The lowest point goes on the floor either way.
	model.position.y = (model.position.y - bounds.position.y) * grow


func _to_model(part: Node3D, model: Node3D) -> Transform3D:
	var out: Transform3D = Transform3D.IDENTITY
	var node: Node = part
	while node != null and node != self:
		if node is Node3D:
			out = (node as Node3D).transform * out
		if node == model:
			break
		node = node.get_parent()
	return out


func _show_marker() -> void:
	var tall: float = LoreDB.height_of(character_id, fallback_height)
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(tall, tall)
	card.center_offset = Vector3(0.0, tall * 0.5, 0.0)
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = load("res://shaders/silhouette_marker.gdshader")
	look.set_shader_parameter("breath_offset", float(hash(character_id) % 100) * 0.1)
	var outfit: Dictionary = OUTFITS.get(character_id, {})
	for key: String in outfit:
		look.set_shader_parameter(key, outfit[key])
	_marker = MeshInstance3D.new()
	_marker.name = "SilhouetteMarker"
	_marker.mesh = card
	_marker.material_override = look
	# Turned in the shader, so give the culler room.
	_marker.extra_cull_margin = tall
	add_child(_marker)


func _move_marker() -> void:
	var lean: float = 0.0
	var squash: float = 1.0
	match pose:
		"stagger":
			lean = -0.22
			squash = 0.93
		"down":
			lean = 0.16
			squash = 0.5
		"walk":
			lean = 0.05
		"run":
			lean = 0.14
		"tense":
			lean = 0.08
			squash = 0.97
		"flinch":
			lean = -0.14
			squash = 0.74
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var look: ShaderMaterial = _marker.material_override as ShaderMaterial
	tween.tween_method(func(v: float) -> void: look.set_shader_parameter("lean", v), _lean, lean, 0.18)
	_lean = lean
	tween.tween_property(_marker, "scale:y", squash, 0.3)
