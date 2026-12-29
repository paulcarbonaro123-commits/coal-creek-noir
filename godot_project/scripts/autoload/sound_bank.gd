extends Node
## Every sound in the slice. Autoload: SoundBank.
##
## Drop `res://assets/audio/<name>.ogg` (or .wav) in and it wins. Until then the sound is worked out here, sample by sample.

const RATE: int = 22050
const FOLDER: String = "res://assets/audio/"
const LOOPS: Array[String] = ["fire", "neon", "hiss", "wind", "tape_hum"]
const NAMES: Array[String] = [
	"step_asphalt", "step_concrete", "step_dirt", "step_snow", "step_tile", "step_metal", "step_wood",
	"fire", "neon", "hiss", "wind", "tape_hum", "drip", "knock", "coin", "cup", "cassette", "learn",
	"kick", "splinter", "land", "shot", "dry_fire", "lock_break", "clang", "lathe", "paper",
	"wire_creak", "wood_clatter", "glass_clink", "tin", "dice_shake", "dice_wood",
]

var _streams: Dictionary[String, AudioStream] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 214
	var bus: int = AudioServer.bus_count
	AudioServer.add_bus(bus)
	AudioServer.set_bus_name(bus, &"Street")
	AudioServer.set_bus_send(bus, &"Master")
	var echo: AudioEffectReverb = AudioEffectReverb.new()
	echo.room_size = 0.55
	echo.damping = 0.7
	echo.wet = 0.14
	echo.dry = 1.0
	AudioServer.add_bus_effect(bus, echo)
	for sound: String in NAMES:
		_streams[sound] = _load_or_make(sound)


func stream(sound: String) -> AudioStream:
	if not _streams.has(sound):
		push_warning("SoundBank: nothing called '%s'" % sound)
	return _streams.get(sound)


## A one-off in the world. The player node frees itself.
func play_at(sound: String, at: Vector3, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var speaker: AudioStreamPlayer3D = make_speaker(sound, volume_db)
	speaker.pitch_scale = pitch
	var scene: Node = get_tree().current_scene
	if scene == null:
		speaker.free()
		return
	scene.add_child(speaker)
	speaker.global_position = at
	speaker.finished.connect(speaker.queue_free)
	speaker.play()


## For cards, maps and cutscenes, which aren't anywhere.
func play_flat(sound: String, volume_db: float = -6.0, pitch: float = 1.0) -> AudioStreamPlayer:
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.stream = stream(sound)
	speaker.volume_db = volume_db
	speaker.pitch_scale = pitch
	speaker.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(speaker)
	speaker.finished.connect(speaker.queue_free)
	speaker.play()
	return speaker


func make_speaker(sound: String, volume_db: float = 0.0, reach: float = 32.0) -> AudioStreamPlayer3D:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = stream(sound)
	speaker.volume_db = volume_db
	speaker.max_distance = reach
	speaker.unit_size = 4.0
	speaker.attenuation_filter_cutoff_hz = 6000.0
	speaker.bus = &"Street"
	return speaker


func _load_or_make(sound: String) -> AudioStream:
	for ending: String in [".ogg", ".wav", ".mp3"]:
		var path: String = FOLDER + sound + ending
		if ResourceLoader.exists(path):
			var recorded: AudioStream = load(path)
			if LOOPS.has(sound) and recorded is AudioStreamOggVorbis:
				(recorded as AudioStreamOggVorbis).loop = true
			return recorded
	return _make(sound)


func _make(sound: String) -> AudioStreamWAV:
	match sound:
		"step_asphalt": return _step(0.16, 0.34, 150.0, 0.5, 0.25)
		"step_concrete": return _step(0.14, 0.42, 190.0, 0.5, 0.0)
		"step_dirt": return _step(0.2, 0.14, 95.0, 0.7, 0.15)
		"step_snow": return _step(0.3, 0.5, 70.0, 0.2, 0.75)
		"step_tile": return _step(0.12, 0.7, 320.0, 0.55, 0.0)
		"step_wood": return _step(0.16, 0.2, 130.0, 0.9, 0.0)
		"step_metal": return _ring([310.0, 742.0, 1180.0, 2210.0], 0.45, 9.0, 0.5, 0.3)
		"coin": return _ring([2950.0, 4410.0, 6120.0], 0.4, 11.0, 0.45, 0.05)
		"cup": return _ring([1450.0, 2280.0], 0.12, 34.0, 0.4, 0.4)
		"cassette": return _ring([520.0, 1310.0], 0.1, 40.0, 0.5, 0.7)
		"dry_fire": return _ring([900.0, 2400.0], 0.07, 60.0, 0.4, 0.5)
		"clang": return _ring([180.0, 433.0, 911.0, 1530.0], 1.0, 4.0, 0.6, 0.25)
		"lock_break": return _ring([640.0, 1710.0, 3020.0], 0.5, 9.0, 0.7, 0.6)
		"knock": return _ring([210.0, 527.0, 980.0], 0.55, 7.0, 0.55, 0.15)
		"learn": return _ring([146.8, 220.0, 293.7, 440.0], 2.4, 1.7, 0.4, 0.0)
		"drip": return _drip()
		"kick": return _step(0.28, 0.25, 62.0, 1.4, 0.0)
		"land": return _step(0.22, 0.2, 75.0, 1.0, 0.1)
		"splinter": return _burst(0.7, 0.55, 5.5, 60.0)
		"shot": return _burst(0.8, 0.35, 7.0, 0.0)
		"paper": return _burst(0.4, 0.8, 4.0, 45.0, 0.3)
		"wire_creak": return _creak()
		"wood_clatter": return _step(0.24, 0.3, 165.0, 1.1, 0.2)
		"glass_clink": return _ring([2150.0, 3480.0, 5210.0], 0.32, 13.0, 0.4, 0.15)
		"tin": return _ring([870.0, 1390.0, 2650.0, 3900.0], 0.3, 15.0, 0.4, 0.5)
		"dice_wood": return _ring([1180.0, 2050.0], 0.07, 70.0, 0.5, 0.7)
		"dice_shake": return _rattle()
		"fire": return _fire()
		"neon": return _hum([120.0, 240.0, 360.0, 600.0], 0.1, 0.02)
		"tape_hum": return _hum([98.0, 196.0], 0.16, 0.01)
		"lathe": return _hum([58.0, 87.0, 174.0, 410.0], 0.2, 0.12)
		"hiss": return _air(1.6, 0.85, 0.24, 0.0)
		"wind": return _air(4.0, 0.035, 1.1, 0.45)
	push_error("SoundBank: no recipe for '%s'" % sound)
	return _pack(PackedFloat32Array([0.0]), false)


## A boot: a low thump, a scuff of noise (`bright` 0 to 1), and crunch for snow.
func _step(length: float, bright: float, thump: float, weight: float, crunch: float) -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(length)
	var low: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		low = lerpf(low, _rng.randf_range(-1.0, 1.0), bright)
		var grit: float = low * exp(-t * 26.0) * 0.55
		if crunch > 0.0 and _rng.randf() < 0.18:
			grit += low * crunch * exp(-t * 9.0) * 0.9
		out[i] = grit + sin(TAU * thump * t * (1.0 - t)) * exp(-t * 32.0) * weight
	return _pack(out, false)


func _ring(tones: Array[float], length: float, decay: float, level: float, strike: float) -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(length)
	for i: int in out.size():
		var t: float = float(i) / RATE
		var v: float = _rng.randf_range(-1.0, 1.0) * strike * exp(-t * 90.0)
		for k: int in tones.size():
			v += sin(TAU * tones[k] * t) * exp(-t * decay * (1.0 + k * 0.45)) / float(k + 1)
		out[i] = v * level * minf(1.0, (length - t) * 40.0)
	return _pack(out, false)


func _drip() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(0.22)
	for i: int in out.size():
		var t: float = float(i) / RATE
		out[i] = sin(TAU * (780.0 * t + 2600.0 * t * t)) * exp(-t * 24.0) * 0.6
	return _pack(out, false)


## Steel rope taking a weight: a low groan that slips in little steps.
func _creak() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(0.7)
	var phase: float = 0.0
	var slip: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		if _rng.randf() < 90.0 / RATE:
			slip = _rng.randf_range(0.4, 1.0)
		slip *= 0.996
		phase += (92.0 + 40.0 * sin(t * 5.0) + slip * 30.0) / RATE
		var saw: float = fmod(phase, 1.0) * 2.0 - 1.0
		out[i] = (saw * 0.25 * slip + sin(TAU * 410.0 * t) * 0.12 * slip) * sin(t / 0.7 * PI)
	return _pack(out, false)


## Three dice in a leather cup.
func _rattle() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(0.9)
	var knock: float = 0.0
	var tone: float = 900.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		if _rng.randf() < (22.0 + 16.0 * sin(t * 21.0)) / RATE:
			knock = _rng.randf_range(0.4, 1.0)
			tone = _rng.randf_range(700.0, 1500.0)
		knock *= 0.992
		out[i] = (sin(TAU * tone * t) * 0.35 + _rng.randf_range(-0.4, 0.4)) * knock * minf(1.0, (0.9 - t) * 12.0)
	return _pack(out, false)


func _burst(length: float, bright: float, decay: float, cracks: float, level: float = 0.95) -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(length)
	var low: float = 0.0
	var crack: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		low = lerpf(low, _rng.randf_range(-1.0, 1.0), bright)
		if cracks > 0.0 and _rng.randf() < cracks / RATE:
			crack = 1.0
		crack *= 0.985
		out[i] = low * (exp(-t * decay * 2.0) + crack * exp(-t * 3.0)) * level * minf(1.0, (length - t) * 30.0)
	return _pack(out, false)


func _fire() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(3.0)
	var rumble: float = 0.0
	var snap: float = 0.0
	for i: int in out.size():
		var noise: float = _rng.randf_range(-1.0, 1.0)
		rumble = lerpf(rumble, noise, 0.02)
		if _rng.randf() < 0.0007:
			snap = _rng.randf_range(0.3, 1.0)
		snap *= 0.988
		out[i] = rumble * 1.1 + noise * snap * 0.6
	return _pack(out, true)


## Steady tones. Every tone fits the length a whole number of times, so the loop has no seam.
func _hum(tones: Array[float], level: float, grit: float) -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(1.0)
	for i: int in out.size():
		var t: float = float(i) / RATE
		var v: float = _rng.randf_range(-1.0, 1.0) * grit
		for k: int in tones.size():
			v += sin(TAU * roundf(tones[k]) * t) * level / float(k + 1)
		out[i] = v
	return _pack(out, true)


func _air(length: float, bright: float, level: float, sway: float) -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(length)
	var low: float = 0.0
	for i: int in out.size():
		low = lerpf(low, _rng.randf_range(-1.0, 1.0), bright)
		out[i] = low * level * (1.0 - sway * (0.5 + 0.5 * cos(TAU * float(i) / out.size())))
	return _pack(out, true)


func _silence(length: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int(length * RATE))
	return out


func _pack(samples: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var count: int = samples.size()
	if looped:
		# Fold the tail over the head, so the end runs into the beginning.
		var fold: int = mini(1500, count / 4)
		for i: int in fold:
			var k: float = float(i) / fold
			samples[i] = samples[i] * k + samples[count - fold + i] * (1.0 - k)
		count -= fold
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for i: int in count:
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = count
	return wav
