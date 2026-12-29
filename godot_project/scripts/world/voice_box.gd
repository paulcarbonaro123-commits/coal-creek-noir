class_name VoiceBox
extends AudioStreamPlayer3D
## Somebody's voice, coming from where they are standing. No words yet, only the cadence of the line on screen, until there are recordings.
## It thins out with distance, highs first, and the subtitle fades with it: see `carries` and Hud.

## Past this nobody can make him out.
const REACH: float = 24.0
## Up to here, every word.
const CLEAR: float = 5.0
const SYLLABLE: float = 0.165
const BREATH: float = 0.3
## How high they talk. Anybody else gets one from their name.
const PITCHES: Dictionary[String, float] = {"luther_gaines": 0.84, "enforcer": 0.72, "lookout": 1.16, "wes_trimble": 1.2, "denny_rourke": 0.9, "stan_wojcik": 0.97,
	"alexandra_suarez": 1.42, "maya_roarke": 1.85, "miles_novak": 1.15, "jess_oconnell": 1.34, "maeve_callahan": 1.3, "vera": 1.22, "foreman": 0.8, "bruiser": 0.6, "spotter": 1.2}

var character_id: String = ""
## Shouting.
var loud: bool = false:
	set(now):
		loud = now
		volume_db = 1.0 if now else -7.0

var _beats: Array[float] = []
var _pitch: float = 1.0
static var _murmurs: AudioStreamRandomizer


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
		if not box.character_id.contains(who.to_lower()) or not box.is_visible_in_tree():
			continue
		if best == null or (howard != null and box.global_position.distance_squared_to(howard.global_position) < best.global_position.distance_squared_to(howard.global_position)):
			best = box
	return best


## How much of a voice is left at a distance: 1 close by, 0 at REACH, falling off the way ears work.
static func carries(distance: float) -> float:
	return clampf(1.0 - log(maxf(distance, CLEAR) / CLEAR) / log(REACH / CLEAR), 0.0, 1.0)


func _ready() -> void:
	if _murmurs == null:
		_murmurs = AudioStreamRandomizer.new()
		_murmurs.random_pitch = 1.09
		for sound: String in SoundBank.MURMURS:
			_murmurs.add_stream(-1, SoundBank.stream(sound))
	stream = _murmurs
	bus = &"Street"
	max_polyphony = 2
	attenuation_model = AudioStreamPlayer3D.ATTENUATION_LOGARITHMIC
	unit_size = CLEAR
	max_distance = REACH
	attenuation_filter_cutoff_hz = 2600.0
	attenuation_filter_db = -30.0
	loud = false
	_pitch = PITCHES.get(character_id, 0.88 + (hash(character_id) % 25) * 0.01)
	add_to_group(&"voices")
	CaseState.line_spoken.connect(_on_line)


func is_talking() -> bool:
	return not _beats.is_empty()


func hush() -> void:
	_beats.clear()


func _on_line(who: String, text: String) -> void:
	_beats.clear()
	if CaseState.on_tape or who.is_empty() or not character_id.contains(who.to_lower()):
		return
	var in_vowel: bool = false
	var wait: float = 0.02
	for letter: String in text.to_lower():
		var vowel: bool = "aeiouy".contains(letter)
		if vowel and not in_vowel:
			_beats.append(wait)
			wait = SYLLABLE * (0.8 if loud else 1.0)
		elif ".,!?".contains(letter):
			wait += BREATH
		in_vowel = vowel


func _process(delta: float) -> void:
	if _beats.is_empty():
		return
	_beats[0] -= delta
	if _beats[0] <= 0.0:
		_beats.pop_front()
		# The last word of anything comes down a little.
		pitch_scale = _pitch * randf_range(0.94, 1.08) * (0.9 if _beats.size() < 2 else 1.0) * (1.12 if loud else 1.0)
		play()
