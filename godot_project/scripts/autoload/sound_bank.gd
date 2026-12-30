extends Node
## Every sound in the slice. Autoload: SoundBank.
##
## Drop `res://assets/audio/<name>.ogg` (or .wav) in and it wins. Until then the sound is worked out here, sample by sample.
## Anything with a throat, a beak, a fist or a mouthful in it is a recording, in FOLEY, and is never worked out: without the file there is nothing at all. Nothing in here makes a
## noise because somebody spoke.

const RATE: int = 22050
const FOLDER: String = "res://assets/audio/"
## Cut by `npm run godot:foley`. CC0, all of it: see assets/CREDITS_OTHERS.md.
const FOLEY: String = "res://assets/audio/foley/"
const LOOPS: Array[String] = ["fire", "radiator", "neon", "hiss", "wind", "sleet", "creek", "tape_hum", "muzak_rexall", "muzak_liquor", "muzak_hall", "muzak_doctor", "muzak_diner", "muzak_pizza", "muzak_cone", "muzak_byte", "muzak_zora", "muzak_gas", "muzak_sealed"]
## Real ones, out of real people. A short one for lead, the wind going out of him for a boot, what's left in him when he's pushed, a long one for the last, and what a man says who has been
## put down without being shot.
const GROANS: Dictionary[String, Array] = {
	"hurt": ["groan_hurt_1", "groan_hurt_2", "groan_hurt_3", "groan_hurt_4", "groan_hurt_5", "groan_hurt_6", "groan_hurt_7", "groan_hurt_8"],
	"winded": ["groan_winded_1", "groan_winded_2", "groan_winded_3", "groan_winded_4"],
	"sigh": ["groan_sigh_1", "groan_sigh_2", "groan_sigh_3"],
	"down": ["groan_down_1", "groan_down_2", "groan_down_3"],
	"out": ["groan_out_1", "groan_out_2"],
}
## One name, several recordings: "punch" is any of punch_1 to punch_5, and never the same one twice running.
const TAKES: Dictionary[String, int] = {
	"punch": 5, "thunk": 2, "raven": 4, "songbird": 6, "bite": 3, "chew": 3, "nibble": 4, "sip": 3, "cutlery": 3, "cup_down": 1,
	"breath": 4, "pant": 3, "gasp": 1, "slurp": 1, "warm_sigh": 1,
}
const NAMES: Array[String] = [
	"step_asphalt", "step_concrete", "step_dirt", "step_snow", "step_tile", "step_metal", "step_wood",
	"rubber_thump", "cloth_tear", "fire", "radiator", "neon", "hiss", "wind", "tape_hum", "drip", "knock", "coin", "cup", "cassette", "learn",
	"kick", "splinter", "land", "shot", "dry_fire", "lock_break", "clang", "lathe", "paper",
	"wire_creak", "wood_clatter", "glass_clink", "tin", "dice_shake", "dice_wood", "shot_silenced", "phone_ring", "phone_buzz", "sleet", "creek", "weld",
	"door_rattle", "door_clunk", "crunch", "squeak", "steam_puff", "pour",
	"grip", "bone_thud", "sinking", "heartbeat", "match", "stone_crack", "stone_fall", "stone_grind", "door_double", "glass_break",
	"whistle", "evolve_jingle", "laser_sweep",
	"coo", "flutter", "page",
	"muzak_diner", "muzak_pizza", "muzak_cone", "muzak_byte", "muzak_zora", "muzak_gas", "muzak_sealed",
	"dial_tick", "tumbler", "slit", "needle",
	"record_cellar", "record_tram", "record_snow", "record_stools", "jingle_wmcp", "jingle_savings", "jingle_weather",
	"muzak_rexall", "muzak_liquor", "muzak_hall", "muzak_doctor",
]

## Anything heard in the world, by name.
signal played(sound: String, at: Vector3)

var _streams: Dictionary[String, AudioStream] = {}
var _last: Dictionary[String, int] = {}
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
	_make_valley()
	for sound: String in NAMES:
		_streams[sound] = _load_or_make(sound)
	for sound: String in recordings():
		_streams[sound] = _recorded(sound)


## Every file there ought to be in FOLEY.
static func recordings() -> Array[String]:
	var out: Array[String] = []
	for kind: String in GROANS:
		out.append_array(GROANS[kind])
	for sound: String in TAKES:
		for i: int in TAKES[sound]:
			out.append("%s_%d" % [sound, i + 1])
	return out


## Two ridges with a town between them. Whatever goes out on this one comes back twice, a little later and a good deal duller.
func _make_valley() -> void:
	var bus: int = AudioServer.bus_count
	AudioServer.add_bus(bus)
	AudioServer.set_bus_name(bus, &"Valley")
	AudioServer.set_bus_send(bus, &"Master")
	var ridges: AudioEffectDelay = AudioEffectDelay.new()
	ridges.dry = 1.0
	ridges.tap1_active = true
	ridges.tap1_delay_ms = 390.0
	ridges.tap1_level_db = -13.0
	ridges.tap1_pan = 0.5
	ridges.tap2_active = true
	ridges.tap2_delay_ms = 860.0
	ridges.tap2_level_db = -20.0
	ridges.tap2_pan = -0.6
	AudioServer.add_bus_effect(bus, ridges)
	var air: AudioEffectReverb = AudioEffectReverb.new()
	air.room_size = 0.92
	air.damping = 0.8
	air.hipass = 0.2
	air.wet = 0.24
	air.dry = 0.9
	AudioServer.add_bus_effect(bus, air)


func stream(sound: String) -> AudioStream:
	if TAKES.has(sound):
		var take: int = randi_range(1, TAKES[sound])
		if take == _last.get(sound, 0):
			take = take % TAKES[sound] + 1
		_last[sound] = take
		sound = "%s_%d" % [sound, take]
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
	played.emit(sound, at)


## Something with wings, a good way off, and what the ridges make of it.
func call_out(sound: String, at: Vector3, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var speaker: AudioStreamPlayer3D = make_speaker(sound, volume_db, 110.0)
	speaker.unit_size = 9.0
	speaker.attenuation_filter_cutoff_hz = 3400.0
	speaker.bus = &"Valley"
	speaker.pitch_scale = pitch
	scene.add_child(speaker)
	speaker.global_position = at
	speaker.finished.connect(speaker.queue_free)
	speaker.play()
	played.emit(sound, at)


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


## A bus of its own with a low-pass on it, for something that is heard through a wall. Made once for each name.
func muffled_bus(called: StringName) -> int:
	var bus: int = AudioServer.get_bus_index(called)
	if bus >= 0:
		return bus
	bus = AudioServer.bus_count
	AudioServer.add_bus(bus)
	AudioServer.set_bus_name(bus, called)
	AudioServer.set_bus_send(bus, &"Street")
	AudioServer.add_bus_effect(bus, AudioEffectLowPassFilter.new())
	return bus


func _recorded(sound: String) -> AudioStream:
	var path: String = FOLEY + sound + ".ogg"
	if ResourceLoader.exists(path):
		return load(path)
	push_warning("SoundBank: %s is missing. Run npm run godot:foley" % path)
	return _pack(PackedFloat32Array([0.0]), false)


func _load_or_make(sound: String) -> AudioStream:
	for ending: String in [".ogg", ".wav", ".mp3"]:
		var path: String = FOLDER + sound + ending
		if ResourceLoader.exists(path):
			var recorded: AudioStream = load(path)
			if LOOPS.has(sound) and recorded is AudioStreamOggVorbis:
				(recorded as AudioStreamOggVorbis).loop = true
			elif LOOPS.has(sound) and recorded is AudioStreamWAV:
				var tape: AudioStreamWAV = recorded as AudioStreamWAV
				tape.loop_mode = AudioStreamWAV.LOOP_FORWARD
				tape.loop_begin = 0
				tape.loop_end = int(roundf(tape.get_length() * tape.mix_rate))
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
		"shot_silenced": return _thud()
		"phone_ring": return _bells()
		"phone_buzz": return _buzz()
		"sleet": return _needles()
		"creek": return _creek()
		"weld": return _weld()
		"door_rattle": return _twice(_rattled(), 0.27)
		"door_clunk": return _twice(_ring([92.0, 205.0, 610.0], 0.24, 15.0, 0.8, 0.8), 0.16)
		"crunch": return _burst(0.09, 0.75, 16.0, 260.0, 0.6)
		"squeak": return _squeak()
		"steam_puff": return _puff()
		"pour": return _pour()
		"grip": return _leather_on_iron()
		"bone_thud": return _bone()
		"sinking": return _sink()
		"heartbeat": return _twice(_step(0.2, 0.03, 48.0, 1.3, 0.0), 0.2)
		"match": return _strike()
		"stone_crack": return _burst(0.95, 0.4, 3.0, 26.0, 0.8)
		"stone_grind": return _grinding()
		"door_double": return _twice(_knob_and_bolt(), 0.25)
		"stone_fall": return _burst(1.5, 0.12, 2.0, 18.0, 1.6)
		"glass_break": return _smash()
		"whistle": return _pea_whistle()
		"evolve_jingle": return _jingle([392.0, 523.3, 659.3, 1046.5], 0.13, 1.7)
		"laser_sweep": return _laser()
		"dial_tick": return _ring([1850.0, 3300.0], 0.035, 120.0, 0.4, 0.8)
		"tumbler": return _ring([410.0, 1240.0, 2300.0], 0.13, 42.0, 0.75, 0.7)
		"coo": return _coo()
		"flutter": return _flutter()
		"page": return _burst(0.32, 0.7, 5.0, 24.0, 0.28)
		"slit": return _burst(0.16, 0.6, 7.0, 90.0, 0.7)
		"needle": return _burst(0.9, 0.7, 1.8, 34.0, 0.35)
		# The real ones are files, from `npm run godot:muzak`. Without them the set is on and nothing's playing.
		"muzak_rexall", "muzak_liquor", "muzak_hall", "muzak_doctor", "muzak_diner", "muzak_pizza", "muzak_cone", "muzak_byte", "muzak_zora", "muzak_gas", "muzak_sealed", "record_cellar", "record_tram", "record_snow", "record_stools", "jingle_wmcp", "jingle_savings", "jingle_weather": return _hum([110.0, 165.0], 0.03, 0.03)
		"fire": return _fire()
		"rubber_thump": return _rubber()
		"cloth_tear": return _tear()
		"radiator": return _hum([98.0, 147.0, 196.0], 0.12, 0.05)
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


## A .357 through a can full of baffles: a push of air, and then the works of the gun, which nobody ever hears over the bang.
func _thud() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(0.26)
	var low: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		low = lerpf(low, _rng.randf_range(-1.0, 1.0), 0.16)
		var puff: float = low * exp(-t * 48.0) * 1.5 + sin(TAU * 118.0 * t * (1.0 - t * 1.4)) * exp(-t * 40.0) * 0.6
		var works: float = 0.0
		if t > 0.045:
			var after: float = t - 0.045
			works = (sin(TAU * 1720.0 * after) + 0.6 * sin(TAU * 3140.0 * after)) * exp(-after * 95.0) * 0.32
		out[i] = puff + works
	return _pack(out, false)


## Fine ice on tin, slate and a good coat: a hiss made of a great many small clicks.
func _needles() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(3.0)
	var hit: float = 0.0
	var tone: float = 0.0
	var last: float = 0.0
	for i: int in out.size():
		if _rng.randf() < 420.0 / RATE:
			hit = maxf(hit, _rng.randf_range(0.15, 1.0))
			tone = _rng.randf_range(0.35, 1.0)
		hit *= 0.9935
		var noise: float = _rng.randf_range(-1.0, 1.0)
		out[i] = lerpf(noise - last, noise, 1.0 - tone) * (hit * 0.42 + 0.05)
		last = noise
	return _pack(out, true)


## Cold water in a hurry: a low push, and a great many small bubbles.
func _creek() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(4.0)
	var low: float = 0.0
	var mid: float = 0.0
	var bubble: float = 0.0
	var tone: float = 500.0
	var phase: float = 0.0
	for i: int in out.size():
		var noise: float = _rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.025)
		mid = lerpf(mid, noise, 0.16)
		if _rng.randf() < 38.0 / RATE:
			bubble = _rng.randf_range(0.2, 0.8)
			tone = _rng.randf_range(320.0, 980.0)
		bubble *= 0.9975
		tone *= 1.00006
		phase += tone / RATE
		out[i] = low * 1.3 + mid * 0.34 + sin(TAU * phase) * bubble * 0.085
	return _pack(out, true)


## The blue bit.
func _weld() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(1.6)
	var spit: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		if _rng.randf() < 95.0 / RATE:
			spit = _rng.randf_range(0.3, 1.0)
		spit *= 0.985
		out[i] = (_rng.randf_range(-1.0, 1.0) * (0.12 + spit * 0.5) + signf(sin(TAU * 120.0 * t)) * 0.12) * minf(1.0, t * 40.0) * minf(1.0, (1.6 - t) * 8.0)
	return _pack(out, false)


## The same thing twice, the second a little harder. Doors, mostly.
func _twice(once: AudioStreamWAV, apart: float) -> AudioStreamWAV:
	var first: PackedByteArray = once.data
	var gap: int = int(apart * RATE)
	var count: int = first.size() / 2
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(gap + count)
	for i: int in count:
		var v: float = first.decode_s16(i * 2) / 32000.0
		out[i] += v * 0.75
		out[i + gap] += v
	return _pack(out, false)


## A knob that turns as far as it's allowed, and a deadbolt that was expecting it.
func _knob_and_bolt() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(0.24)
	for i: int in out.size():
		var t: float = float(i) / RATE
		# The bolt meets the plate, the plate meets the door, and the knob has some play in it.
		var v: float = (sin(TAU * 96.0 * t) * 0.9 + sin(TAU * 210.0 * t) * 0.5) * exp(-t * 24.0) + sin(TAU * 1180.0 * t) * exp(-t * 60.0) * 0.5 + _rng.randf_range(-1.0, 1.0) * exp(-t * 240.0) * 0.8
		if t > 0.05:
			v += (sin(TAU * 1730.0 * (t - 0.05)) * 0.35 + _rng.randf_range(-1.0, 1.0) * 0.3) * exp(-(t - 0.05) * 95.0)
		out[i] = v * 0.62
	return _pack(out, false)


## Sandstone, moving on sandstone, for as long as it's got.
func _grinding() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(1.05)
	var low: float = 0.0
	var deep: float = 0.0
	var catch_at: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		if _rng.randf() < 0.0016 + t * 0.002:
			catch_at = 1.0
		catch_at *= 0.9965
		var hiss: float = _rng.randf_range(-1.0, 1.0)
		low = lerpf(low, hiss, 0.2)
		deep = lerpf(deep, hiss, 0.02)
		out[i] = (deep * 4.2 * (0.7 + 0.3 * sin(TAU * 17.0 * t)) + low * (0.25 + catch_at * 0.9)) * (0.45 + 0.55 * t) * minf(1.0, t * 30.0)
	return _pack(out, false)


## A loose one.
func _rattled() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(0.22)
	for i: int in out.size():
		var t: float = float(i) / RATE
		var v: float = 0.0
		for hit: Array in [[0.0, 1.0], [0.035, 0.6], [0.075, 0.8]]:
			var after: float = t - float(hit[0])
			if after > 0.0:
				v += (sin(TAU * 240.0 * after) * exp(-after * 45.0) * 0.8 + sin(TAU * 1530.0 * after) * exp(-after * 80.0) * 0.4 + _rng.randf_range(-1.0, 1.0) * exp(-after * 190.0) * 0.6) * float(hit[1])
		out[i] = v * 0.6
	return _pack(out, false)


func _squeak() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(0.2)
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		phase += (3100.0 + 900.0 * sin(t * 60.0) - 2200.0 * t) / RATE
		out[i] = (sin(TAU * phase) + 0.3 * sin(TAU * phase * 2.0)) * 0.3 * sin(clampf(t / 0.2, 0.0, 1.0) * PI) * (0.4 if t > 0.09 and t < 0.12 else 1.0)
	return _pack(out, false)


## Gel, under a grown man: a fat low thump that comes back up a little, twice.
func _rubber() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(0.55)
	var phase: float = 0.0
	var low: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		phase += (74.0 + 46.0 * exp(-t * 9.0) * cos(t * 44.0)) / RATE
		low = lerpf(low, _rng.randf_range(-1.0, 1.0), 0.12)
		out[i] = (sin(TAU * phase) * 0.95 + sin(TAU * phase * 2.0) * 0.22) * exp(-t * 8.0) + low * exp(-t * 60.0) * 0.8
	return _pack(out, false)


## Gauze, off the roll and against the weave: threads going, faster and faster.
func _tear() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(0.42)
	var low: float = 0.0
	var snap: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		var hiss: float = _rng.randf_range(-1.0, 1.0)
		low = lerpf(low, hiss, 0.35)
		if _rng.randf() < (160.0 + 900.0 * t) / RATE:
			snap = 1.0
		snap *= 0.972
		out[i] = (hiss - low) * (0.12 + snap * 0.8) * minf(1.0, t * 30.0) * minf(1.0, (0.42 - t) * 14.0)
	return _pack(out, false)


## A pigeon, thinking: three soft notes from the back of the throat.
func _coo() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(1.15)
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		var loud: float = 0.0
		var f: float = 300.0
		for note: Array in [[0.0, 0.22, 290.0], [0.27, 0.42, 335.0], [0.74, 0.36, 285.0]]:
			var u: float = (t - float(note[0])) / float(note[1])
			if u > 0.0 and u < 1.0:
				loud = pow(sin(u * PI), 0.8)
				f = float(note[2]) * (1.0 + 0.09 * sin(u * PI))
		phase += f / RATE
		out[i] = (sin(TAU * phase) + 0.18 * sin(TAU * phase * 2.0)) * loud * (0.8 + 0.2 * sin(TAU * 24.0 * t)) * 0.42
	return _pack(out, false)


## A dozen pairs of wings deciding at once.
func _flutter() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(1.9)
	var low: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		low = lerpf(low, _rng.randf_range(-1.0, 1.0), 0.22)
		var beats: float = pow(absf(sin(PI * 12.5 * t * (1.0 - t * 0.12))), 5.0) + 0.6 * pow(absf(sin(PI * 10.7 * t + 0.8)), 6.0) + 0.4 * pow(absf(sin(PI * 14.1 * t + 1.9)), 6.0)
		out[i] = low * beats * minf(1.0, t * 30.0) * exp(-t * 1.5) * 1.1
	return _pack(out, false)


## A tick of the valve, and then the breath.
func _puff() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(1.9)
	var low: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		low = lerpf(low, _rng.randf_range(-1.0, 1.0), 0.72)
		var breath: float = smoothstep(0.42, 0.52, t) * (1.0 - smoothstep(1.5, 1.9, t))
		out[i] = low * breath * 0.42 + sin(TAU * 1900.0 * t) * exp(-t * 70.0) * 0.35
	return _pack(out, false)


## A glove going round cold pipe: it takes up, creaks once, and the pipe gives back a very little of it.
func _leather_on_iron() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(0.34)
	var low: float = 0.0
	var slow: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		var hiss: float = _rng.randf_range(-1.0, 1.0)
		low = lerpf(low, hiss, 0.12)
		slow = lerpf(slow, hiss, 0.03)
		var palm: float = low * exp(-t * 34.0) * 0.9 + slow * exp(-t * 12.0) * 1.6
		var creak: float = low * maxf(0.0, sin(TAU * (46.0 + 70.0 * t) * t)) * exp(-pow((t - 0.13) / 0.05, 2.0)) * 0.7
		var iron: float = (sin(TAU * 412.0 * t) + 0.5 * sin(TAU * 1093.0 * t)) * exp(-t * 30.0) * 0.07
		out[i] = palm + creak + iron + sin(TAU * 92.0 * t) * exp(-t * 36.0) * 0.35
	return _pack(out, false)


## A knee and a street.
func _bone() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(0.5)
	var low: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		low = lerpf(low, _rng.randf_range(-1.0, 1.0), 0.09)
		var crack: float = 0.0
		if t > 0.018:
			crack = (sin(TAU * 890.0 * (t - 0.018)) + 0.6 * sin(TAU * 1470.0 * (t - 0.018))) * exp(-(t - 0.018) * 95.0) * 0.5
		out[i] = low * exp(-t * 13.0) * 1.6 + sin(TAU * 58.0 * t * (1.0 - t * 0.5)) * exp(-t * 11.0) * 0.9 + crack
	return _pack(out, false)


## Everything going a long way off: a low chord coming down, with a bell in it.
func _sink() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(3.2)
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		phase += (92.0 - 15.0 * t) / RATE
		var v: float = sin(TAU * phase) * 0.45 + sin(TAU * phase * 1.5) * 0.25 + sin(TAU * phase * 2.02) * 0.16
		v += (sin(TAU * 523.0 * t) + 0.5 * sin(TAU * 1318.0 * t)) * exp(-t * 1.6) * 0.14
		out[i] = v * minf(1.0, t * 7.0) * minf(1.0, (3.2 - t) * 0.7)
	return _pack(out, false)


## A match along a box, and what it does next.
func _strike() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(1.2)
	var low: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		var noise: float = _rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.3)
		out[i] = noise * smoothstep(0.0, 0.05, t) * exp(-maxf(0.0, t - 0.14) * 24.0) * 0.32 + low * smoothstep(0.16, 0.24, t) * exp(-(t - 0.16) * 2.6) * 0.7
	return _pack(out, false)


## Plate glass: one bang, and then a good deal of small change.
func _smash() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(1.5)
	var pieces: Array[Vector3] = []
	for i: int in 26:
		pieces.append(Vector3(0.02 + pow(_rng.randf(), 1.6) * 1.0, _rng.randf_range(1900.0, 7200.0), _rng.randf_range(0.1, 0.42)))
	for i: int in out.size():
		var t: float = float(i) / RATE
		var v: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 22.0) * 0.8
		for piece: Vector3 in pieces:
			var after: float = t - piece.x
			if after > 0.0 and after < 0.3:
				v += sin(TAU * piece.y * after) * exp(-after * 26.0) * piece.z
		out[i] = v * 0.7 * minf(1.0, (1.5 - t) * 10.0)
	return _pack(out, false)


## Two notes, with a pea in them.
func _pea_whistle() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(0.95)
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		phase += (2350.0 + 90.0 * signf(sin(TAU * 34.0 * t)) + (0.0 if t < 0.4 else 260.0)) / RATE
		var blown: float = (smoothstep(0.0, 0.02, t) - smoothstep(0.3, 0.34, t)) + (smoothstep(0.42, 0.44, t) - smoothstep(0.85, 0.95, t))
		out[i] = (sin(TAU * phase) * 0.4 + sin(TAU * phase * 2.0) * 0.12 + _rng.randf_range(-0.07, 0.07)) * blown * (0.75 + 0.25 * sin(TAU * 34.0 * t))
	return _pack(out, false)


## A few notes going up on a cheap, cheerful synth, and the last one held.
func _jingle(notes: Array[float], each: float, held: float) -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(each * (notes.size() - 1) + held)
	for i: int in out.size():
		var t: float = float(i) / RATE
		var v: float = 0.0
		for k: int in notes.size():
			var after: float = t - k * each
			if after < 0.0:
				continue
			var last: bool = k == notes.size() - 1
			var body: float = signf(sin(TAU * notes[k] * after)) * 0.16 + sin(TAU * notes[k] * 2.0 * after) * 0.1 + sin(TAU * notes[k] * 1.005 * after) * 0.2
			if last:
				body += sin(TAU * notes[0] * 2.0 * after) * 0.12 + sin(TAU * notes[2] * after) * 0.12
			v += body * minf(1.0, after * 200.0) * exp(-after * (2.2 if last else 9.0))
		out[i] = v * minf(1.0, (float(out.size()) / RATE - t) * 6.0)
	return _pack(out, false)


## A beam going back and forth over something it's measuring.
func _laser() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(3.6)
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		phase += (260.0 + 190.0 * sin(t * (2.2 + t * 1.8)) + t * 120.0) / RATE
		out[i] = (fmod(phase, 1.0) * 0.3 - 0.15 + sin(TAU * phase * 3.0) * 0.07 + _rng.randf_range(-0.03, 0.03)) * minf(1.0, t * 5.0) * minf(1.0, (3.6 - t) * 4.0)
	return _pack(out, false)


## Coffee, from a height, into paper. The sip is Howard's: see Howard.drink_coffee().
func _pour() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(1.45)
	var low: float = 0.0
	var tone: float = 0.0
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		var noise: float = _rng.randf_range(-1.0, 1.0)
		if _rng.randf() < 60.0 / RATE:
			tone = _rng.randf_range(0.3, 1.0)
		tone *= 0.996
		phase += (420.0 + 520.0 * t) / RATE
		var stream_of_it: float = (smoothstep(0.0, 0.1, t) - smoothstep(1.25, 1.4, t))
		low = lerpf(low, noise, 0.2)
		out[i] = (low * 0.5 + sin(TAU * phase) * tone * 0.18) * stream_of_it
	return _pack(out, false)


## A phone on silent, in a wool pocket.
func _buzz() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(1.1)
	for i: int in out.size():
		var t: float = float(i) / RATE
		var on: float = 1.0 if fmod(t, 0.55) < 0.36 else 0.0
		out[i] = (sin(TAU * 155.0 * t) + 0.5 * sin(TAU * 310.0 * t + sin(t * 40.0))) * 0.34 * on * minf(1.0, (1.1 - t) * 20.0)
	return _pack(out, false)


## Two brass bells and a clapper that is in no hurry.
func _bells() -> AudioStreamWAV:
	var out: PackedFloat32Array = _silence(1.9)
	for i: int in out.size():
		var t: float = float(i) / RATE
		var swing: float = fmod(t, 0.05)
		var struck: float = exp(-swing * 26.0) if t < 1.5 else exp(-(t - 1.45) * 7.0)
		var tone: float = 1180.0 if int(t / 0.05) % 2 == 0 else 1410.0
		out[i] = (sin(TAU * tone * t) + 0.4 * sin(TAU * tone * 2.76 * t)) * struck * 0.3 * minf(1.0, t * 60.0) * minf(1.0, (1.9 - t) * 12.0)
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
