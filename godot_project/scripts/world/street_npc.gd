class_name StreetNPC
extends Node3D
## Somebody on the street. They run their loop while Howard is near. If he speaks to them they ask a favor, once, then wait for it, then pay for it.
## A loud gun stops all of that: they duck, somebody says what they think of it, and nobody does business until they have calmed down.

## One time in this many, a person who is bothered says something else entirely.
const RARE: float = 0.05
const ATTENDS: float = 4.0
const DUCKS: float = 2.6
const FLINCH: float = 0.35
## The most of himself anybody turns toward Howard, and only while he is being spoken to: about forty degrees. They answer him over a shoulder.
const GLANCE: float = 0.7

@export var character_id: String = ""
## A set of lines in LoreDB. Whoever starts the loop carries it: the other half of an argument leaves this empty.
@export var loop: String = ""
## An id in FavorBook. Two people can share one.
@export var favor: String = ""
@export var hear_radius: float = 7.0
@export var gap: float = 6.5
## Whether they might say something odd, once in twenty. See LoreDB "rare_bother".
@export var odd: bool = true

## Where the luck comes from: 0 to 1. A test can hold the dice.
static var luck: Callable = randf

var _visual: CharacterVisualLoader
var _wait: float = 1.5
var _talking: float = 0.0
var _voice: VoiceBox
var _heat: StreetHeat
## The end of their lines about gunfire: shot_luther, heat_luther. "" for somebody who has none.
var _nerves: String = ""
var _ducking: float = 0.0
var _attending: float = 0.0
var _was_rare: bool = false


func _ready() -> void:
	_visual = CharacterVisualLoader.new()
	_visual.character_id = character_id
	add_child(_visual)
	_voice = VoiceBox.give(self, character_id)
	_voice.face = _visual
	for word: String in character_id.split("_"):
		if LoreDB.has_loop("shot_" + word):
			_nerves = word
	_heat = StreetHeat.watch(self)
	_heat.startled.connect(_on_startled)
	if not _nerves.is_empty():
		add_to_group(&"bystanders")
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 4
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.27
	shape.height = 1.8
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.9
	body.add_child(collider)
	add_child(body)
	if not loop.is_empty() or not favor.is_empty():
		Interactable.ball(self, 0.42, Vector3(0, 1.35, 0)).used.connect(_spoken_to)
	CaseState.line_spoken.connect(_on_line)


func _process(delta: float) -> void:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	if howard == null:
		return
	var near: bool = howard.global_position.distance_to(global_position) < hear_radius
	_attending = maxf(0.0, _attending - delta)
	if DialogueDirector.of(get_tree()) != null and DialogueDirector.of(get_tree()).is_talking() and DialogueDirector.filed_under(character_id) == DialogueDirector.of(get_tree()).talking_to:
		_attending = 1.0
	if CaseState.nightmare_stare_mode:
		_visual.set_pose("idle")
		return
	_visual.rotation.y = lerp_angle(_visual.rotation.y, _glance_at(howard) if _attending > 0.0 else 0.0, 1.0 - exp(-2.5 * delta))
	_talking = maxf(0.0, _talking - delta)
	_ducking = maxf(0.0, _ducking - delta)
	_visual.set_pose("flinch" if _ducking > 0.0 else ("talk" if _talking > 0.0 else "idle"))
	if _heat.is_hot():
		return
	if loop.is_empty() or not near or howard.is_busy():
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = gap if CaseState.say_if_quiet(loop) else 1.0


## Some of the way round to him, and no further. What they were doing is still what they are doing.
func _glance_at(howard: Howard) -> float:
	var to: Vector3 = global_transform.affine_inverse() * howard.global_position
	return clampf(atan2(to.x, to.z), -GLANCE, GLANCE)


func _spoken_to(_by: Howard) -> void:
	if CaseState.nightmare_stare_mode or refuses():
		return
	_wait = gap
	_attending = ATTENDS
	if _has_a_talk() or _says_something_else():
		return
	match CaseState.favor(favor) if not favor.is_empty() else CaseState.Favor.DONE:
		CaseState.Favor.NONE: FavorBook.ask(favor, "favor_%s_ask" % favor)
		CaseState.Favor.ASKED: CaseState.say("favor_%s_wait" % favor)
		CaseState.Favor.READY: FavorBook.settle(favor, "favor_%s_done" % favor)
		_:
			if not loop.is_empty():
				CaseState.say(loop)


func _on_line(who: String, _text: String) -> void:
	if not CaseState.on_tape and not who.is_empty() and character_id.contains(who.to_lower()):
		_talking = 3.0


func is_rattled() -> bool:
	return _heat.is_hot()


## Says so, if they are in no mood.
func refuses() -> bool:
	if not _heat.is_hot():
		return false
	# Not everybody has a line for it. They keep their heads down either way.
	if not _nerves.is_empty():
		CaseState.say("heat_" + _nerves)
	return true


## Pay first. Then a proper conversation, if they have one in them. Then the favor. Then whatever he has found out since.
func _has_a_talk() -> bool:
	var person: String = DialogueDirector.filed_under(character_id)
	var director: DialogueDirector = DialogueDirector.of(get_tree())
	CaseState.meet(tag().to_lower())
	if person.is_empty() or director == null:
		return false
	var stage: CaseState.Favor = CaseState.favor(favor) if not favor.is_empty() else CaseState.Favor.DONE
	if stage == CaseState.Favor.READY:
		return false
	if director.begin(person):
		if not director.finished.is_connected(_on_talked):
			director.finished.connect(_on_talked, CONNECT_ONE_SHOT)
		return true
	return stage != CaseState.Favor.NONE and director.begin_evidence(person)


## They have said what they had to say, and there's one more thing.
func _on_talked(_person: String, walked: bool) -> void:
	_attending = ATTENDS
	_wait = gap
	if walked or favor.is_empty() or CaseState.favor(favor) != CaseState.Favor.NONE:
		return
	await get_tree().create_timer(0.5, false).timeout
	if CaseState.favor(favor) == CaseState.Favor.NONE:
		FavorBook.ask(favor, "favor_%s_ask" % favor)


## Whether being bothered now would get a favor asked, or paid for. Nobody jokes over that.
func has_business() -> bool:
	return not favor.is_empty() and CaseState.favor(favor) in [CaseState.Favor.NONE, CaseState.Favor.READY]


## What goes in front of their lines: the first name of somebody the vault knows, and what anybody else does.
func tag() -> String:
	var words: PackedStringArray = character_id.split("_")
	return (words[0] if LoreDB.characters.has(character_id) else words[-1]).to_upper()


## One time in twenty, and never twice running.
func _says_something_else() -> bool:
	if not odd or has_business() or _was_rare or float(luck.call()) >= RARE:
		_was_rare = false
		return false
	_was_rare = true
	CaseState.say_as("rare_bother", tag())
	return true


## Down and away from it. Whoever is nearest speaks for the street.
func _on_startled(at: Vector3, fresh: bool) -> void:
	_ducking = DUCKS
	_talking = 0.0
	_voice.hush()
	_wait = StreetHeat.COOLS * 0.5
	var away: Vector3 = global_position - at
	away.y = 0.0
	var tween: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_visual, "position", global_basis.inverse() * away.normalized() * FLINCH, 0.16)
	tween.tween_interval(DUCKS)
	tween.tween_property(_visual, "position", Vector3.ZERO, 0.7)
	if not fresh or not _is_nearest(at):
		return
	var heard_at: float = CaseState.now()
	await get_tree().create_timer(0.45, false).timeout
	# If a grunt has something to say about it, he goes first.
	if CaseState.last_line_at() < heard_at:
		CaseState.say("shot_" + _nerves)


func _is_nearest(at: Vector3) -> bool:
	var mine: float = global_position.distance_to(at)
	if _nerves.is_empty() or mine > VoiceBox.REACH:
		return false
	for node: Node in get_tree().get_nodes_in_group(&"bystanders"):
		if node != self and (node as Node3D).global_position.distance_to(at) < mine:
			return false
	return true
