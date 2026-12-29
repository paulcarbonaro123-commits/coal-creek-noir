extends Node
## Everybody's recorded lines, and who gets to say one now. Autoload: VoiceBank.
##
## `npm run godot:voices` speaks every line in the vault into assets/audio/vo/, each under a name worked out from who says it and what it is. Those files aren't in git. Where
## there's no recording there is only the subtitle: nothing hums, mumbles or beeps in its place.
## One voice at a time, wherever it comes from. Somebody standing somewhere says it from there (VoiceBox). Howard's own thoughts, tapes and the opening are flat.

const FOLDER: String = "res://assets/audio/vo/"
## After the last word, before the next line may start.
const BREATH: float = 0.45
## How long a line with no recording stays up.
const AT_LEAST: float = 2.0
const PER_LETTER: float = 0.045
const HOWARD_DB: float = 0.0
const TAPE_DB: float = -1.0

var _clips: Dictionary[String, AudioStream] = {}
var _own: AudioStreamPlayer
var _speaking: VoiceBox = null
## Seconds until the floor is free, by the game's clock.
var _left: float = 0.0


func _ready() -> void:
	_bus(&"Voice", [])
	var cassette: AudioEffectBandPassFilter = AudioEffectBandPassFilter.new()
	cassette.cutoff_hz = 1500.0
	cassette.resonance = 0.18
	_bus(&"Tape", [cassette])
	var line: AudioEffectBandPassFilter = AudioEffectBandPassFilter.new()
	line.cutoff_hz = 1750.0
	line.resonance = 0.3
	_bus(&"Phone", [line])
	_own = AudioStreamPlayer.new()
	_own.bus = &"Voice"
	add_child(_own)
	CaseState.line_spoken.connect(_on_line)


func _bus(called: StringName, effects: Array[AudioEffect]) -> void:
	var bus: int = AudioServer.bus_count
	AudioServer.add_bus(bus)
	AudioServer.set_bus_name(bus, called)
	AudioServer.set_bus_send(bus, &"Master")
	for effect: AudioEffect in effects:
		AudioServer.add_bus_effect(bus, effect)


## The same sixteen letters as key() in scripts/godot-voices.mjs.
static func key(who: String, text: String) -> String:
	return ("%s|%s" % [who, text]).sha1_text().left(16)


## The recording of a line, or null.
func clip(who: String, text: String) -> AudioStream:
	var id: String = key(who, text)
	if not _clips.has(id):
		var path: String = FOLDER + id + ".ogg"
		_clips[id] = load(path) as AudioStream if ResourceLoader.exists(path) else null
	return _clips[id]


## How long a line takes to say, or to read if nobody has recorded it.
func seconds(who: String, text: String) -> float:
	var said: AudioStream = clip(who, text)
	return said.get_length() + BREATH if said != null else AT_LEAST + text.length() * PER_LETTER


## Said from nowhere in particular: the opening.
func say_flat(who: String, text: String) -> void:
	hush()
	_play(clip(who, text), &"Voice", HOWARD_DB)


func hush() -> void:
	_own.stop()
	_own.stream = null
	if is_instance_valid(_speaking):
		_speaking.hush()
	_speaking = null
	_left = 0.0


func is_speaking() -> bool:
	return _left > 0.0


func _process(delta: float) -> void:
	_left = maxf(0.0, _left - delta)


func _on_line(who: String, text: String) -> void:
	hush()
	var said: AudioStream = clip(who, text)
	_left = seconds(who, text)
	_speaking = null if CaseState.on_tape else VoiceBox.of(get_tree(), who)
	if _speaking != null:
		_speaking.speak(said, seconds(who, text))
	elif CaseState.on_tape:
		_play(said, &"Tape", TAPE_DB)
	else:
		_play(said, &"Voice", HOWARD_DB)


func _play(said: AudioStream, bus: StringName, volume_db: float) -> void:
	if said == null:
		return
	_own.stream = said
	_own.bus = bus
	_own.volume_db = volume_db
	_own.play()
