class_name VoiceBox
extends AudioStreamPlayer3D
## Somebody's mouth: where a recorded line comes out of. VoiceBank picks who is speaking and hands over the recording. Without one, only the subtitle knows.
## It thins out with distance, highs first, and the subtitle fades with it: see `carries` and Hud. Groans come out of the same place, over the top of anything.

## Past this nobody can make him out.
const REACH: float = 24.0
## Up to here, every word.
const CLEAR: float = 5.0

var character_id: String = ""
## False for somebody on the other end of a phone that's shut.
var on: bool = true
## Shouting.
var loud: bool = false:
	set(now):
		loud = now
		volume_db = 5.0 if now else 0.0
## Seconds before the next line starts: he has to get his breath back first.
var winded: float = 0.0

## Whose mouth it is, if he has a head to move about. Without one the voice stays where it was put.
var face: CharacterVisualLoader = null

var _left: float = 0.0
var _next: AudioStream = null


static func give(parent: Node3D, id: String, mouth: float = 1.6) -> VoiceBox:
	var out: VoiceBox = VoiceBox.new()
	out.character_id = id
	out.position.y = mouth
	parent.add_child(out)
	return out


## Whoever on the street goes by the name on the subtitle, or null: Howard, and anybody on a tape.
static func of(tree: SceneTree, who: String) -> VoiceBox:
	if who.is_empty():
		return null
	# Two men can answer to the same word. It's whichever is nearer.
	var howard: Node3D = tree.get_first_node_in_group(&"howard") as Node3D
	var best: VoiceBox = null
	for node: Node in tree.get_nodes_in_group(&"voices"):
		var box: VoiceBox = node as VoiceBox
		if not box.on or not box.character_id.contains(who.to_lower()) or not box.is_visible_in_tree():
			continue
		if best == null or (howard != null and box.global_position.distance_squared_to(howard.global_position) < best.global_position.distance_squared_to(howard.global_position)):
			best = box
	return best


## How much of a voice is left at a distance: 1 close by, 0 at REACH, falling off the way ears work.
static func carries(distance: float) -> float:
	return clampf(1.0 - log(maxf(distance, CLEAR) / CLEAR) / log(REACH / CLEAR), 0.0, 1.0)


func _ready() -> void:
	if bus == &"Master":
		bus = &"Street"
	attenuation_model = AudioStreamPlayer3D.ATTENUATION_LOGARITHMIC
	unit_size = CLEAR
	max_distance = REACH
	attenuation_filter_cutoff_hz = 2600.0
	attenuation_filter_db = -30.0
	loud = false
	add_to_group(&"voices")


## Held up to Howard's ear: the same on both sides, whichever way he turns, and as clear as the line is.
func at_the_ear() -> void:
	attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	attenuation_filter_db = 0.0
	panning_strength = 0.0


func _to_the_mouth() -> void:
	if face != null:
		global_position = face.mouth()


func is_talking() -> bool:
	return _left > 0.0


func hush() -> void:
	_left = 0.0
	_next = null
	stop()
	stream = null


## `said` may be null: then it's only the subtitle, for as long as that takes to read.
func speak(said: AudioStream, seconds: float) -> void:
	hush()
	_to_the_mouth()
	_left = seconds + winded
	_next = said
	if winded <= 0.0:
		_start()


## No words in it.
func groan(sound: String, pitch: float, volume: float = 2.0) -> void:
	_to_the_mouth()
	SoundBank.play_at(sound, global_position, volume, pitch * randf_range(0.95, 1.05))


func _start() -> void:
	if _next != null:
		stream = _next
		_next = null
		play()


func _process(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	if _left > 0.0:
		_to_the_mouth()
	if winded > 0.0:
		winded -= delta
		if winded <= 0.0:
			_start()
