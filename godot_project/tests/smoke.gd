extends Node
## Plays the hub with real input and real physics, headless. Each part starts from a fresh scene and needs none of the others, so they can run side by side:
## godot --headless --fixed-fps 60 --path godot_project res://tests/smoke.tscn -- movement
## Parts: movement, climbing, wires, tapes, kick, gate, clutter, goon, chase, gunfire, voices, foley, own_business, opening, precinct_and_heat, health_and_tools, falls_and_pipe, town_life, outer_districts, syndicate, clinic, locals, hints, arm, save, detective_kit, weather, table, dice, bench, favors, menus, art, spine_and_gus, stamina_and_physics, grip_and_coffee, bricks_and_glass, visions, tiers_and_ledgers, bar_and_locks, and out at the creek: travel, camp_walk, camp_tapes, camp_favors, camp_crew, camp_bench, poker. No name runs them all.

const PARTS: Array[String] = ["movement", "climbing", "wires", "tapes", "kick", "gate", "clutter", "goon", "chase", "gunfire", "voices", "foley", "own_business", "opening", "precinct_and_heat", "health_and_tools", "falls_and_pipe", "town_life", "outer_districts", "syndicate", "clinic", "locals", "hints", "arm", "save", "detective_kit", "weather", "table", "dice", "bench", "favors", "menus", "art", "spine_and_gus", "stamina_and_physics", "grip_and_coffee", "bricks_and_glass", "visions", "tiers_and_ledgers", "bar_and_locks", "travel", "camp_walk", "camp_tapes", "camp_favors", "camp_crew", "camp_bench", "poker"]

## Coal Street, or the camp: whichever is up. `place` is always one of them.
var hub: MarrowCreekHub
var camp: NewMarrowCreek
var place: Zone
var howard: Howard
var _fails: int = 0
var _checks: int = 0


func _ready() -> void:
	# Whatever happens in here, nobody's own case is touched.
	SaveManager.automatic = false
	SaveManager.path = "user://smoke_%d.json" % OS.get_process_id()
	var wanted: Array[String] = []
	for arg: String in OS.get_cmdline_user_args():
		if PARTS.has(arg):
			wanted.append(arg)
	if wanted.is_empty():
		wanted = PARTS
	for part: String in wanted:
		await _fresh(true, "new_marrow_creek" if part.begins_with("camp_") or part == "poker" else ("precinct" if part == "precinct_and_heat" else "marrow_creek"))
		await call("_part_" + part)
		_let_go_of_everything()
		_quiet_down()
		await _frames(2)
		place.queue_free()
		await _frames(3)
		# Again, now there's nobody left to start anything: a raven once called in between.
		_quiet_down()
	_forget_saves()
	# The sound card lets go of what was playing in its own time, and not in frames.
	for i: int in 6:
		OS.delay_msec(90)
		await _frames(2)
	print("smoke [%s]: %d checks, %d failed" % [", ".join(PackedStringArray(wanted)), _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## Nobody is cut off in the middle of a groan: what is still playing when the scene goes is still in use when the game does.
func _quiet_down() -> void:
	VoiceBank.hush()
	for kind: String in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for node: Node in get_tree().root.find_children("*", kind, true, false):
			node.call(&"stop")


## `talked_out` means everybody has had their long conversation already, which is what most parts want.
func _fresh(talked_out: bool = true, where: String = "marrow_creek") -> void:
	CaseState.reset()
	# Some parts turn saving on, and a new case with saving on would start with the opening.
	CaseState.seen_intro = true
	# He has been to the station and signed for the file, unless that's what is being played.
	if where != "precinct":
		CaseState.marks.assign(["briefed", "dossier", "signed_out"])
	if talked_out:
		for person: String in LoreDB.talks:
			CaseState.talks[person] = {"at": ""}
	get_tree().paused = false
	# SoundBank and the cutscene look for the scene the player is in.
	_open(SceneTravel.SCENES[where])
	await _frames(20)


func _open(path: String) -> void:
	place = (load(path) as PackedScene).instantiate() as Zone
	hub = place as MarrowCreekHub
	camp = place as NewMarrowCreek
	add_child(place)
	howard = place.howard
	# The Captain minds about the noise in one part, and lets the rest get on with it.
	place.peace.set_process(false)


# ------------------------------------------------------------------- parts
func _part_movement() -> void:
	check(howard.is_on_floor(), "he stands on the street at the start")
	var from: Vector3 = howard.global_position
	Input.action_press("move_forward")
	await _frames(6)
	var early: float = _speed()
	await _frames(54)
	check(early > 0.3 and early < Howard.WALK, "he takes a moment to get going (%.2f)" % early)
	check(absf(_speed() - Howard.WALK) < 0.35, "walks at walking pace (%.2f)" % _speed())
	check(howard.global_position.x > from.x + 2.0, "and goes the way he faces, east")
	Input.action_press("run")
	await _frames(40)
	check(_speed() > Howard.WALK + 1.0, "runs faster (%.2f)" % _speed())
	Input.action_release("run")
	Input.action_release("move_forward")
	await _frames(30)
	check(_speed() < 0.05, "stops when told")

	await _walk(Vector3(-24, 0.02, -3.6), Vector3(0, 0, -1), 60)
	check(howard.global_position.z < -5.3 and absf(howard.global_position.y - 0.15) < 0.06, "steps up the curb (y %.2f, z %.2f)" % [howard.global_position.y, howard.global_position.z])
	check(howard.surface_below() in ["concrete", "snow"], "and hears a sidewalk")
	for spot: Array in [[Vector3(-30, 0.1, 0), "asphalt"], [Vector3(23, 0.1, 16), "dirt"], [Vector3(11, 0.3, 9.3), "tile"], [Vector3(-34, 0.4, -7), "snow"], [Vector3(-6.5, 4.1, -20.7), "metal"]]:
		await _stand(spot[0])
		check(howard.surface_below() == spot[1], "%s sounds like %s (%s)" % [spot[0], spot[1], howard.surface_below()])

	await _walk(Vector3(-15.6, 0.05, -20.5), Vector3(0, 0, -1), 200)
	check(howard.global_position.y < -2.8 and howard.global_position.z < -26.6, "walks down to the cellar (y %.2f, z %.2f)" % [howard.global_position.y, howard.global_position.z])
	await _walk(Vector3(-15.6, -2.98, -27.5), Vector3(0, 0, 1), 260)
	check(howard.global_position.y > -0.1 and howard.global_position.z > -21.0, "and back up (y %.2f, z %.2f)" % [howard.global_position.y, howard.global_position.z])

	await _stand(Vector3(-30, 0.05, 0))
	await _tap("crouch_toggle")
	check(howard.crouching, "crouches")
	Input.action_press("move_forward")
	await _frames(50)
	check(_speed() < Howard.CROUCH + 0.2, "and creeps (%.2f)" % _speed())
	Input.action_release("move_forward")
	await _tap("crouch_toggle")
	check(not howard.crouching, "and stands")
	await _stand(Vector3(-30, 0.05, 0))
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	var top: float = 0.0
	for i: int in 60:
		await _frames(1)
		top = maxf(top, howard.global_position.y)
	check(top > 0.6 and top < 1.1 and howard.is_on_floor(), "one honest jump (%.2f m)" % top)


func _part_climbing() -> void:
	var pipe: Climbable = hub.get_node("UnionHallStandpipe") as Climbable
	await _stand(pipe.foot() + Vector3.UP * 0.05)
	howard.look_at_point(pipe.global_position + Vector3.UP * 3.0)
	await _tap("interact")
	check(howard.climbing == null, "bare hands don't hold a frozen pipe")
	CaseState.gloves = true
	check(howard.high.offer() == "[E] Climb Pipe", "the line under the dot says what E does (%s)" % howard.high.offer())
	await _tap("interact")
	check(howard.climbing == pipe, "one tap takes hold")
	await _frames(40)
	check(absf(howard.global_position.y - pipe.foot().y) < 0.4, "and he stays put until he is told")
	Input.action_press("move_forward")
	await _until(func() -> bool: return howard.global_position.y > 3.0, 300)
	Input.action_release("move_forward")
	await _frames(12)
	var high: float = howard.global_position.y
	var facing: float = howard.rotation.y
	howard.look_at_point(howard.eye_position() + Vector3(-1, 0.2, 0.4))
	await _frames(40)
	check(absf(howard.global_position.y - high) < 0.05 and howard.climbing == pipe, "letting go of W holds him there (%.2f)" % (howard.global_position.y - high))
	check(absf(angle_difference(facing, howard.rotation.y)) > 1.0, "and he can look behind him")
	Input.action_press("move_back")
	await _frames(40)
	Input.action_release("move_back")
	check(howard.global_position.y < high - 0.5, "S goes down")
	howard.look_at_point(howard.eye_position() + Vector3(-1, 0.0, 0.0))
	await _tap("jump")
	check(howard.climbing == null and howard.velocity.x < -3.0, "Space leaps the way he looks (%s)" % howard.velocity)
	await _frames(12)
	howard.global_position = pipe.point(2.0) + Vector3(-0.2, 0, 0)
	howard.velocity = Vector3(0, -1, 0)
	await _tap("interact")
	check(howard.climbing == pipe and howard.global_position.y > 1.2, "a tap in the middle of a jump catches the pipe")
	await _tap("interact")
	check(howard.climbing == null, "and another lets go")
	await _stand(pipe.foot() + Vector3.UP * 0.05)
	await _tap("interact")
	Input.action_press("move_forward")
	var steepest: float = 0.0
	var last: Vector3 = howard.global_position
	for i: int in 500:
		await _frames(1)
		steepest = maxf(steepest, howard.global_position.distance_to(last))
		last = howard.global_position
		if howard.high.mode == HighMoves.Mode.NONE:
			break
	Input.action_release("move_forward")
	await _frames(20)
	check(howard.global_position.y > 8.0 and howard.is_on_floor(), "W over the top puts him on the roof (%s)" % howard.global_position)
	check(steepest < 0.16, "in one arc, with no jump in it (%.3f m a frame at most)" % steepest)
	await _tap("interact")
	await _until(func() -> bool: return howard.climbing == pipe, 80)
	check(howard.climbing == pipe, "a tap at the edge takes him back over")
	Input.action_press("move_back")
	await _until(func() -> bool: return howard.high.mode == HighMoves.Mode.NONE, 500)
	Input.action_release("move_back")
	await _frames(12)
	check(howard.is_on_floor() and howard.global_position.y < 0.3, "S at the bottom steps off")

	CaseState.gloves = false
	var ladder: Climbable = hub.get_node("FireEscape") as Climbable
	await _stand(ladder.foot() + Vector3.UP * 0.05)
	await _tap("interact")
	Input.action_press("move_forward")
	await _until(func() -> bool: return howard.global_position.y > 3.9 and howard.high.mode == HighMoves.Mode.NONE, 500)
	Input.action_release("move_forward")
	await _frames(20)
	check(howard.global_position.y > 3.9 and howard.is_on_floor(), "a ladder needs no gloves (%s)" % howard.global_position)
	await _walk(howard.global_position, Vector3(0, 0, -1), 130)
	await _walk(howard.global_position, Vector3(-1, 0, 0), 60)
	check(howard.global_position.y > 3.9 and howard.global_position.x < -4.6, "the catwalk joins up (%s)" % howard.global_position)

	# Chest-high things.
	await _mantle(Vector3(12.0, 0.05, -33.3), Vector3(1, 0, 0))
	check(howard.global_position.y > 0.95 and howard.is_on_floor(), "Space into the crates puts him on top (%s)" % howard.global_position)
	await _mantle(Vector3(-2.75, 0.05, -13.4), Vector3(1, 0, 0))
	check(howard.global_position.x > -1.9 and howard.global_position.y < 0.7, "and into the dumpster (%s)" % howard.global_position)
	await _mantle(howard.global_position, Vector3(-1, 0, 0))
	check(howard.global_position.x < -2.1, "and out of it again (%s)" % howard.global_position)
	await _mantle(Vector3(-13.6, 0.05, -25.0), Vector3(1, 0, 0))
	check(howard.global_position.x < -13.0, "but not over the cage")


## The whole way round, off the ground: hall, pole, bank, pole, pole, picture house.
func _part_wires() -> void:
	CaseState.gloves = true
	var line: Highline = hub.get_node("Highline") as Highline
	check(line.perches.size() == StreetLayout.POLES.size() and line.wires.size() == StreetLayout.CABLES.size(), "a perch on every pole")
	await _stand(StreetLayout.ANCHORS["union"][1])
	check(howard.is_on_floor() and howard.high.offer() == "[E] Walk the Wire", "the hall roof has a wire on it")
	await _tap("interact")
	await _follow(line.perches[3], Vector3(0, 0, -1))
	check(howard.high.perch == line.perches[3], "it goes to the pole by the hall")
	await _frames(60)
	check(howard.global_position.distance_to(line.perches[3].spot()) < 0.05, "where he stands and doesn't slip")
	await _follow(line.perches[2], Vector3(-1, 0, 0))
	check(howard.high.perch == line.perches[2], "then the long one, over the street (%s)" % howard.global_position)
	await _hold_toward(Vector3(0, 0, -1), func() -> bool: return howard.high.mode == HighMoves.Mode.NONE and howard.is_on_floor(), 700)
	check(howard.global_position.z < -8.4 and howard.global_position.y > 8.4, "then the bank's roof (%s)" % howard.global_position)
	await _tap("interact")
	await _follow(line.perches[2], Vector3(0, 0, 1))
	await _follow(line.perches[1], Vector3(-1, 0, 0))
	await _hold_toward(Vector3(0.1, 0, -1), func() -> bool: return howard.high.mode == HighMoves.Mode.NONE and howard.is_on_floor(), 700)
	check(howard.global_position.z < -8.4 and howard.global_position.y > 9.9, "and the picture house, ten meters up (%s)" % howard.global_position)

	# Forgiveness.
	var perch: SpirePerch = line.perches[2]
	howard.global_position = perch.spot() + Vector3(0.75, 0.9, 0.5)
	howard.velocity = Vector3(0, -2, 0)
	await _frames(40)
	check(howard.high.perch == perch, "a jump that lands near a perch lands on it")
	howard.look_at_point(howard.eye_position() + Vector3(0, 0, 1))
	await _tap("jump")
	check(howard.high.mode == HighMoves.Mode.NONE and howard.velocity.z > 3.0, "Space leaves it, the way he looks")
	await _frames(90)
	howard.global_position = perch.spot() + Vector3(-1.5, 0.3, 0.4)
	howard.velocity = Vector3(0, 2, 0)
	await _tap("interact")
	await _frames(45)
	check(howard.high.perch == perch, "and a tap in the air reaches it from further off")
	await _tap("interact")
	await _until(func() -> bool: return howard.climbing != null, 90)
	check(howard.climbing != null and howard.climbing.perch == perch, "E climbs down the pole")
	await _tap("interact")
	await _frames(40)
	var wire: WalkWire = line.wires[3]
	howard.global_position = wire.at(wire.length * 0.5) + Vector3(0, 0.6, 0.5)
	howard.velocity = Vector3(0, -2, 0)
	await _frames(30)
	check(howard.high.wire == wire, "a wire under him takes him in too")
	await _tap("interact")
	await _frames(80)
	check(howard.is_on_floor() and howard.global_position.y < 0.4, "E lets go of it, and the street is still there")

	# Roof to roof, over the alley.
	await _stand(Vector3(-6.0, 10.1, -12.8))
	howard.look_at_point(howard.eye_position() + Vector3(1, 0, 0))
	Input.action_press("move_forward")
	Input.action_press("run")
	await _until(func() -> bool: return howard.global_position.x > -3.35, 120)
	Input.action_press("jump")
	await _frames(60)
	_let_go_of_everything()
	await _frames(20)
	check(howard.global_position.x > -1.6 and howard.global_position.y > 8.3, "the plank makes the jump to the bank (%s)" % howard.global_position)
	howard.global_position = Vector3(5, -8, -50)
	await _frames(20)
	check(howard.global_position.y > 0.0, "and falling off the edge of town puts him back (%s)" % howard.global_position)


## Out of the cellar, lock shot off at arm's length, gate open, and nothing holds him. Then the same from the inside.
func _part_gate() -> void:
	var gate: PadlockedGate = hub.get_node("BreakerGate") as PadlockedGate
	CaseState.evolve("revolver")
	await _walk(Vector3(-15.6, -2.98, -27.5), Vector3(0, 0, 1), 260)
	check(howard.global_position.y > -0.1, "up the cellar steps (%s)" % howard.global_position)
	await _walk(howard.global_position, Vector3(1, 0, -0.15), 45)
	await _walk(howard.global_position, Vector3(0, 0, -1), 40)
	await _shoot_open(gate, Vector3(-13.36, 0.05, -23.0), "from the stairs")
	await _free_to_go("on the stair side", [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)])
	await _walk(Vector3(-13.9, 0.05, -23.0), Vector3(1, 0, 0), 90)
	check(howard.global_position.x > -12.0, "and the way into the cage is clear (%s)" % howard.global_position)
	await _walk(howard.global_position, Vector3(-1, 0, 0), 90)
	check(howard.global_position.x < -13.5, "and out again (%s)" % howard.global_position)

	hub.queue_free()
	await _frames(3)
	await _fresh()
	CaseState.evolve("revolver")
	gate = hub.get_node("BreakerGate") as PadlockedGate
	await _shoot_open(gate, Vector3(-12.62, 0.05, -23.2), "from inside the cage")
	await _free_to_go("on the cage side", [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)])
	await _walk(Vector3(-12.0, 0.05, -23.0), Vector3(-1, 0, 0), 100)
	check(howard.global_position.x < -13.4, "and he can leave (%s)" % howard.global_position)


func _shoot_open(gate: PadlockedGate, from: Vector3, what: String) -> void:
	await _stand(from)
	var side: float = signf((gate.global_transform.affine_inverse() * howard.global_position).z)
	howard.look_at_point(gate.global_transform * Vector3(gate.width - 0.04, 1.05, 0.0))
	howard.draw_revolver()
	await _tap("fire")
	check(gate.open, "the lock goes, %s" % what)
	var before: Vector3 = howard.global_position
	await _frames(120)
	var free_end: Vector3 = gate.global_transform * Vector3(gate.width, 0, 0)
	check(signf(free_end.x - (-13.0)) == side * -1.0 or absf(free_end.x + 13.0) < 0.1, "the gate goes away from him, %s (%s)" % [what, free_end])
	check(howard.global_position.distance_to(before) < 0.6, "and doesn't carry him off (%.2f)" % howard.global_position.distance_to(before))
	check(not howard.get_collision_exceptions().has(gate), "and is solid again once he is clear")


func _free_to_go(what: String, ways: Array[Vector3]) -> void:
	var home: Vector3 = howard.global_position
	for way: Vector3 in ways:
		await _walk(home, way, 30)
		check(howard.global_position.distance_to(home) > 0.35, "he can walk %s, %s (%.2f m)" % [way, what, howard.global_position.distance_to(home)])


func _part_clutter() -> void:
	var all: Array[Node] = hub.get_node("Clutter").get_children()
	check(all.size() >= 18, "%d loose things in the alleys" % all.size())
	await _frames(120)
	var heard: Array[float] = []
	CaseState.noise_made.connect(func(_at: Vector3, radius: float) -> void: heard.append(radius))
	await _frames(60)
	check(heard.is_empty(), "and they lie quiet until somebody touches them (%d)" % heard.size())
	check(all.all(func(n: Node) -> bool: return (n as Node3D).global_position.y > -0.05 and (n as RigidBody3D).linear_velocity.length() < 0.2), "all of them on the ground")
	CaseState.moves.append("kick")
	var crate: StreetClutter = hub.get_node("Clutter/Crate4") as StreetClutter
	await _stand(crate.global_position + Vector3(0, -0.2, 1.35))
	howard.look_at_point(crate.global_position)
	var was: Vector3 = crate.global_position
	await _tap("kick")
	await _frames(70)
	var plain: float = crate.global_position.distance_to(was)
	check(plain > 0.5, "a boot moves a crate (%.2f m)" % plain)
	check(heard.any(func(radius: float) -> bool: return radius > 5.0 and radius < 20.0), "and the crate says so")
	CaseState.evolve("breaching_sole")
	await _stand(crate.global_position + Vector3(0, -0.2, 1.35))
	howard.look_at_point(crate.global_position)
	was = crate.global_position
	await _tap("kick")
	await _frames(70)
	check(crate.global_position.distance_to(was) > plain * 1.15, "a steel shank moves it further (%.2f m)" % crate.global_position.distance_to(was))
	var can: StreetClutter = hub.get_node("Clutter/Can2") as StreetClutter
	was = can.global_position
	await _walk(was + Vector3(0, 0.0, 1.0), Vector3(0, 0, -1), 40)
	check(can.global_position.distance_to(was) > 0.2, "a can goes off his shoe (%.2f m)" % can.global_position.distance_to(was))
	check(howard.global_position.z < was.z - 0.3, "and doesn't stop him")
	var bottle: StreetClutter = hub.get_node("Clutter/Bottle6") as StreetClutter
	await _stand(bottle.global_position + Vector3(-2.5, 0, 0))
	howard.look_at_point(bottle.global_position)
	howard.draw_revolver()
	was = bottle.global_position
	await _tap("fire")
	await _frames(50)
	check(bottle.global_position.distance_to(was) > 0.3, "and a bottle jumps when it's shot (%.2f m)" % bottle.global_position.distance_to(was))


## Where he stands for each tape: found by hand, reached with E, and none of them needs a move or the gloves.
func _part_tapes() -> void:
	var stands: Dictionary[String, Vector3] = {
		"TapeBus": Vector3(12.9, 0.2, -6.3), "TapeRexall": Vector3(8.9, 0.2, 9.7), "TapeLamp": Vector3(29.1, 0.2, 6.9),
		"TapeSideroad": Vector3(21.5, 0.1, 30.6), "TapeDumpster": Vector3(-2.45, 0.05, -13.0), "TapeLanding": Vector3(-7.5, 4.05, -20.7),
	}
	var ids: Array[String] = []
	for entry: Dictionary in LoreDB.level_tapes("street"):
		ids.append(entry["id"])
	check(ids.size() == 6 and hub.get_node("Tapes").get_child_count() == 6, "six tapes in the vault, six on the street")
	var count: int = 0
	for label: String in stands:
		var tape: Pickup = hub.get_node("Tapes/" + label) as Pickup
		check(ids.has(tape.tape_id), "%s is a Coal Street tape" % label)
		await _stand(stands[label])
		howard.look_at_point(tape.global_position)
		await _frames(3)
		check(howard.in_reach() != null, "%s is in reach" % label)
		await _tap("interact")
		await _frames(3)
		count += 1
		check(CaseState.tapes.size() == count, "%s picked up, %d/6" % [label, count])
		check(CaseState.moves.has("kick") == (count == 6), "the boot is learned at six and not before")
		if count == 3:
			var trunk: TrunkLockbox = hub.get_node("TrunkLockbox") as TrunkLockbox
			await _stand(Vector3(-35.2, 0.05, 3.6))
			howard.look_at_point(trunk.global_position)
			await _frames(3)
			await _tap("interact")
			check(CaseState.gloves, "three tapes open the first drawer")
	await _until(func() -> bool: return hub.cutscene != null and is_instance_valid(hub.cutscene), 200)
	check(is_instance_valid(hub.cutscene) and howard.is_busy(), "the sixth plays the boot's cutscene")
	await _tap("walk_away")
	await _frames(3)
	check(not howard.is_busy() and hub.hud.visible, "Space skips it and gives him back")


func _part_kick() -> void:
	var door: BreakableDoor = hub.get_node("StockroomDoor") as BreakableDoor
	await _stand(Vector3(13.1, 0.2, 10.9))
	howard.look_at_point(door.global_position + Vector3.UP)
	await _tap("kick")
	await _frames(30)
	check(is_instance_valid(door) and not door.broken, "no kick before six tapes")
	await _walk(howard.global_position, Vector3(0, 0, 1), 50)
	check(howard.global_position.z < 12.0, "and the door holds")
	CaseState.moves.append("kick")
	await _stand(Vector3(13.1, 0.2, 10.9))
	howard.look_at_point(door.global_position + Vector3.UP)
	await _tap("kick")
	await _frames(25)
	check(not is_instance_valid(door), "a boot takes it down")
	var boards: Array[RigidBody3D] = []
	for node: Node in hub.get_children():
		if node is RigidBody3D:
			boards.append(node as RigidBody3D)
	check(boards.size() >= 15, "into %d boards" % boards.size())
	check(boards.any(func(b: RigidBody3D) -> bool: return b.linear_velocity.length() > 1.0 or b.global_position.z > 12.6), "and they fly inward")
	await _frames(90)
	check(boards.all(func(b: RigidBody3D) -> bool: return b.global_position.y > -0.5), "and none falls through the floor")
	await _walk(howard.global_position, Vector3(0, 0, 1), 90)
	check(howard.global_position.z > 12.6, "the stockroom is open (z %.2f)" % howard.global_position.z)

	var gate: PadlockedGate = hub.get_node("BreakerGate") as PadlockedGate
	await _stand(Vector3(-14.3, 0.05, -23.0))
	var lock: Vector3 = gate.global_transform * Vector3(gate.width - 0.04, 1.05, 0.0)
	howard.look_at_point(lock)
	howard.draw_revolver()
	await _tap("fire")
	await _frames(5)
	check(howard.rounds == 5 and not gate.open, "the .357 as issued only introduces itself")
	CaseState.evolve("revolver")
	await _frames(40)
	await _tap("fire")
	await _frames(100)
	check(gate.open, "the V2 opens the gate")


## Personal space: two warnings, then patience runs out. Then what a flash, a boot and a decoy do to him.
func _part_goon() -> void:
	var goon: StreetGoon = hub.get_node("People/Lookout") as StreetGoon
	await _frames(30)
	check(goon.state == StreetGoon.State.IDLE and absf(goon.global_position.y) < 0.1, "he stands by his barrel")
	await _stand(Vector3(-3.0, 0.05, -15.8))
	howard.look_at_point(goon.global_position)
	await _frames(20)
	check(goon.state == StreetGoon.State.IDLE, "and doesn't see what is behind him")
	CaseState.make_noise(howard.global_position, 12.0)
	check(goon.state == StreetGoon.State.SUSPICIOUS, "but he hears it")
	await _until(func() -> bool: return goon.can_see(howard), 240)
	check(goon.can_see(howard) and goon.strikes == 0, "and looks, and being looked at isn't trespassing")

	var said: Array[String] = []
	CaseState.line_spoken.connect(func(_who: String, text: String) -> void: said.append(text))
	await _until(func() -> bool: return goon.state == StreetGoon.State.IDLE, 500)
	await _crowd(goon)
	check(goon.strikes == 1 and goon.state == StreetGoon.State.WARNING, "one step into his space is one warning (%d)" % goon.strikes)
	check(_was_said(said, ["lookout_sight", "grunt_lookout_warn1"]), "said out loud")
	await _back_off(goon)
	await _frames(40)
	check(goon.strikes == 1, "stepping out again costs nothing")
	await _crowd(goon)
	check(goon.strikes == 2 and goon.state == StreetGoon.State.WARNING, "coming straight back is two")
	await _frames(4)
	check(goon._visual.pose == "tense" and _was_said(said, ["grunt_lookout_warn2"]), "and he's got a hand in his coat (%s)" % goon._visual.pose)
	await _frames(int(StreetGoon.LINGER * 60.0) - 60)
	check(goon.state == StreetGoon.State.WARNING, "he gives it a moment")
	await _until(func() -> bool: return goon.state == StreetGoon.State.AGGRO, 120)
	check(goon.state == StreetGoon.State.AGGRO and _was_said(said, ["grunt_lookout_aggro"]), "standing there is the third")
	var was: Vector3 = howard.global_position
	await _until(func() -> bool: return howard.global_position.distance_to(was) > 0.6, 200)
	check(howard.global_position.distance_to(was) > 0.6, "and he puts his hands on him")

	check(not howard.arc_flash(), "no flash without the ballast")
	CaseState.gear["lamp"] = 2
	CaseState.gear["arc_flash"] = 1
	howard.look_at_point(goon.global_position + Vector3.UP * 1.5)
	await _tap("arc_flash")
	check(goon.state == StreetGoon.State.DAZZLED, "the flash blinds him")
	await _frames(20)
	var stuck: Vector3 = goon.global_position
	await _frames(200)
	check(goon.global_position.distance_to(stuck) < 0.4, "and he stays where he is")
	await _until(func() -> bool: return goon.is_angry(), 500)
	check(goon.is_angry(), "and he hasn't forgotten")
	CaseState.moves.append("kick")
	goon._shove_wait = 3.0
	await _stand(goon.global_position + Vector3(0, 0.05, -1.3))
	howard.look_at_point(goon.global_position + Vector3.UP)
	var stood: Vector3 = goon.global_position
	await _tap("kick")
	await _frames(14)
	check(goon.state == StreetGoon.State.STAGGERED and goon.linear_velocity.length() > 2.0, "a boot sends him back (%.1f m/s)" % goon.linear_velocity.length())
	await _frames(50)
	check(goon.global_position.distance_to(stood) > 0.8, "%.1f m of him" % goon.global_position.distance_to(stood))
	await _until(func() -> bool: return goon.state == StreetGoon.State.AGGRO, 500)
	check(goon.state == StreetGoon.State.AGGRO, "and he gets up angry")

	# Left alone long enough, he counts from one again.
	hub.queue_free()
	await _frames(3)
	await _fresh()
	goon = hub.get_node("People/Lookout") as StreetGoon
	await _crowd(goon)
	await _stand(Vector3(14, 0.1, 1.0))
	await _frames(int(StreetGoon.FORGIVES * 60.0) + 60)
	check(goon.strikes == 0 and goon.state == StreetGoon.State.IDLE, "patience comes back")

	# A decoy, from the street. He goes to it and not to Howard.
	hub.queue_free()
	await _frames(3)
	await _fresh()
	goon = hub.get_node("People/Lookout") as StreetGoon
	await _stand(Vector3(3.0, 0.2, -6.5))
	check(not howard.toss_decoy(), "nothing to throw yet")
	CaseState.decoys = 3
	howard.look_at_point(Vector3(-4.5, 1.6, -5.5))
	await _tap("decoy")
	check(CaseState.decoys == 2, "G throws one")
	await _until(func() -> bool: return goon.state == StreetGoon.State.SUSPICIOUS, 120)
	check(goon.state == StreetGoon.State.SUSPICIOUS, "it rings, and he hears it")
	var post: Vector3 = goon.global_position
	await _frames(240)
	check(goon.global_position.distance_to(post) > 1.5, "and he walks over to look (%.1f m)" % goon.global_position.distance_to(post))
	await _until(func() -> bool: return goon.state == StreetGoon.State.IDLE and goon.global_position.distance_to(post) < 0.6, 900)
	check(goon.global_position.distance_to(post) < 0.6, "then goes back to being cold")
	var slug: DecoyToken = null
	for node: Node in hub.get_children():
		if node is DecoyToken:
			slug = node as DecoyToken
	await _stand(slug.global_position + Vector3(0.5, 0.1, 0.9))
	howard.look_at_point(slug.global_position)
	await _frames(3)
	await _tap("interact")
	check(CaseState.decoys == 3, "and it can be picked up again")


## Somewhere right in front of him, looking at him.
func _crowd(goon: StreetGoon) -> void:
	var front: Vector3 = Vector3(goon._facing.x, 0, goon._facing.z).normalized()
	await _stand(goon.global_position + front * 1.9 + Vector3.UP * 0.05)
	howard.look_at_point(goon.global_position + Vector3.UP * 1.5)


func _back_off(goon: StreetGoon) -> void:
	var front: Vector3 = Vector3(goon._facing.x, 0, goon._facing.z).normalized()
	await _stand(goon.global_position + front * 4.2 + Vector3.UP * 0.05)


func _was_said(said: Array[String], loops: Array[String]) -> bool:
	return loops.any(func(loop: String) -> bool: return LoreDB.all_lines(loop).any(func(line: Dictionary) -> bool: return said.has(line["text"])))


## The third strike, on foot. Out of the side road, round the corner of Gable's, and home again once Howard is gone.
func _part_chase() -> void:
	await _until(hub.nav.is_ready, 6000)
	check(hub.nav.is_ready(), "the street has been measured for walking")
	# This is about being followed. Part `hints` is about being caught.
	howard.knocked_out.disconnect(hub._on_knocked_out)
	await _frames(5)
	var goon: StreetGoon = hub.get_node("People/Enforcer") as StreetGoon
	var way: PackedVector3Array = StreetNav.way(goon, Vector3(11.0, 0.2, 9.5))
	check(way.size() > 3 and way[-1].distance_to(Vector3(11.0, 0.2, 9.5)) < 0.7, "there is a way from the side road into Gable's (%d corners)" % way.size())
	var from: Vector3 = goon.global_position
	await _frames(500)
	check(goon.state == StreetGoon.State.IDLE and goon.global_position.distance_to(from) > 3.0, "the second man walks his road (%.1f m)" % goon.global_position.distance_to(from))

	# A gun held on him is worth all three.
	await _stand(goon.global_position + goon._facing * 6.0 + Vector3.UP * 0.05)
	howard.look_at_point(goon.global_position + Vector3.UP * 1.25)
	await _frames(60)
	check(goon.state == StreetGoon.State.IDLE and goon.strikes == 0, "six meters off is nobody's business")
	howard.draw_revolver()
	for i: int in 60:
		howard.look_at_point(goon.global_position + Vector3.UP * 1.25)
		await _frames(1)
		if goon.state == StreetGoon.State.AGGRO:
			break
	check(goon.state == StreetGoon.State.AGGRO, "pointing a .357 at him is")

	# He runs. So does Howard: across the street, and in behind the bus.
	goon.global_position = Vector3(23.4, 0.05, 14.0)
	await _stand(Vector3(23.0, 0.1, 7.0))
	await _frames(20)
	var post: Vector3 = Vector3(23.4, 0, 14.0)
	await _until(func() -> bool: return goon.global_position.distance_to(post) > 4.0, 200)
	check(goon.global_position.distance_to(post) > 4.0, "he comes off his post (%.1f m)" % goon.global_position.distance_to(post))
	await _until(func() -> bool: return goon.linear_velocity.length() > Howard.WALK, 60)
	check(goon.linear_velocity.length() > Howard.WALK and StreetGoon.CHASE < Howard.RUN, "faster than a walk, and slower than a run (%.1f)" % goon.linear_velocity.length())
	goon.global_position = Vector3(23.0, 0.05, 8.6)
	await _stand(Vector3(17.6, 0.2, 6.6))
	await _until(func() -> bool: return goon.can_see(howard), 200)
	check(goon.state == StreetGoon.State.AGGRO, "he sees him go west along the walk")
	# Into Gable's: a corner, and a doorway.
	await _stand(Vector3(8.4, 0.2, 9.4))
	howard._set_crouch(true)
	await _until(func() -> bool: return goon.state == StreetGoon.State.HUNTING, 240)
	check(goon.state == StreetGoon.State.HUNTING, "out of sight, he hunts (%s)" % StreetGoon.State.keys()[goon.state])
	check(goon.last_seen.distance_to(howard.global_position) < 4.0, "toward the last place he saw him")
	await _until(func() -> bool: return goon.global_position.x < 13.5, 600)
	check(goon.global_position.x < 13.5, "round the corner and up a curb (%s)" % goon.global_position)
	await _frames(300)
	check(goon.is_angry(), "hiding isn't the same as leaving")
	howard._set_crouch(false)
	# Put at the other end of town, he hasn't been followed there.
	await _stand(Vector3(-32.0, 0.2, -13.0))
	await _frames(60)
	goon._send_hunting(goon.global_position)
	await _until(func() -> bool: return goon.state == StreetGoon.State.COOLDOWN, 1500)
	check(goon.state == StreetGoon.State.COOLDOWN, "out of sight and a long way off is (%s)" % StreetGoon.State.keys()[goon.state])
	await _until(func() -> bool: return goon.state == StreetGoon.State.IDLE, 2400)
	check(goon.state == StreetGoon.State.IDLE and goon.global_position.z > 9.0, "and he walks home (%s)" % goon.global_position)

	# Cornered, he can still get out.
	hub.queue_free()
	await _frames(3)
	await _fresh()
	goon = hub.get_node("People/Enforcer") as StreetGoon
	await _stand(Vector3(26.6, 0.05, 35.4))
	goon.global_position = Vector3(25.8, 0.05, 34.4)
	goon._lose_patience()
	await _frames(30)
	howard.look_at_point(howard.eye_position() + Vector3(-0.8, 0, -1.0))
	Input.action_press("move_forward")
	Input.action_press("run")
	await _until(func() -> bool: return howard.global_position.z < 31.0, 500)
	_let_go_of_everything()
	check(howard.global_position.z < 31.0, "nobody is held in a corner (%s)" % howard.global_position)


## A loud gun and a quiet one.
func _part_gunfire() -> void:
	for version: int in [1, 2, 3]:
		CaseState.gear["revolver"] = version
		howard._hold_revolver()
		var parts: Array[Node] = howard._held.find_children("*", "GeometryInstance3D", true, false)
		check(parts.size() > 0 and parts.all(func(part: Node) -> bool: return (part as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "V%d throws no shadow (%d parts)" % [version, parts.size()])
	var long: float = PropLoader.bounds_of(howard._held).size.z
	CaseState.gear["revolver"] = 2
	howard._hold_revolver()
	check(long > PropLoader.bounds_of(howard._held).size.z + 0.12, "the suppressor is on the end of it (%.2f m)" % long)

	var said: Array[String] = []
	CaseState.line_spoken.connect(func(who: String, _text: String) -> void: said.append(who))
	var sounds: Array[String] = []
	var ear: Callable = func(sound: String, _at: Vector3) -> void: sounds.append(sound)
	SoundBank.played.connect(ear)
	var stan: StreetNPC = hub.get_node("People/Stan") as StreetNPC
	var goon: StreetGoon = hub.get_node("People/Lookout") as StreetGoon
	var here: Vector3 = Vector3(-14.0, 0.2, 6.6)

	# Quiet first.
	CaseState.gear["revolver"] = 3
	howard._hold_revolver()
	await _stand(here)
	howard.look_at_point(howard.eye_position() + Vector3(-1, 0.6, 0))
	howard.draw_revolver()
	await _frames(200)
	said.clear()
	sounds.clear()
	check(howard.fire(), "a shot through the suppressor")
	await _frames(2)
	check(howard._muzzle.light_energy < 0.1 and not howard._flare.visible, "with no flash to speak of")
	check(sounds.has("shot_silenced") and not sounds.has("shot"), "and no bang")
	await _frames(40)
	check(not stan.is_rattled() and not hub.shell_game.is_shut() and goon.state == StreetGoon.State.IDLE, "nobody on the street turns round")
	check(float(Howard.SHOTS[3][0]) <= 3.5, "past three and a half meters it isn't there")

	# Then not.
	CaseState.gear["revolver"] = 1
	howard._hold_revolver()
	said.clear()
	check(howard.fire(), "and one without")
	await _frames(3)
	check(stan.is_rattled() and hub.shell_game.is_shut() and hub.dice.is_shut(), "everybody hears that")
	check(stan._visual.pose == "flinch" and stan._visual.position.length() > 0.05, "Stan ducks away from it (%s)" % stan._visual.position)
	check(not (hub.get_node("People/Machinist") as StreetNPC).is_rattled(), "it doesn't reach the cellar")
	await _frames(60)
	check(said.any(func(who: String) -> bool: return who in ["STAN", "DENNY", "HUSTLER", "LOOKOUT"]), "and somebody has a word to say (%s)" % str(said))
	check(goon.state == StreetGoon.State.SUSPICIOUS, "the lookout would like it to be a truck")
	await _stand(hub.shell_game.global_position + Vector3(0, 0.05, -1.05))
	howard.look_at_point(hub.shell_game.global_position + Vector3.UP * 0.95)
	await _frames(3)
	said.clear()
	await _tap("interact")
	check(hub.shell_game.phase == ShellGame.Phase.AWAY and said.has("HUSTLER"), "the drum is closed")
	await _speak("Stan")
	check(CaseState.favor("snowblower") == CaseState.Favor.NONE and said.has("STAN"), "and so is Stan")
	await _frames(int(StreetHeat.COOLS * 60.0))
	check(not stan.is_rattled() and stan._visual.position.length() < 0.01, "it passes")
	await _speak("Stan")
	check(CaseState.favor("snowblower") == CaseState.Favor.ASKED, "and business is business")

	# Close to somebody who is paid to mind, it's a declaration.
	await _stand(Vector3(-2.6, 0.1, -5.0))
	howard.look_at_point(howard.eye_position() + Vector3(1, 0.5, 1))
	await _until(func() -> bool: return goon.state == StreetGoon.State.IDLE, 600)
	howard.fire()
	check(goon.state == StreetGoon.State.AGGRO, "fired under the lookout's nose, it's war (%s)" % StreetGoon.State.keys()[goon.state])

	# Climbing makes no sound.
	hub.queue_free()
	await _frames(3)
	await _fresh()
	CaseState.gloves = true
	var pipe: Climbable = hub.get_node("UnionHallStandpipe") as Climbable
	await _stand(pipe.foot() + Vector3.UP * 0.05)
	await _frames(20)
	sounds.clear()
	var noise: Array[Vector3] = []
	CaseState.noise_made.connect(func(at: Vector3, _radius: float) -> void: noise.append(at))
	await _tap("interact")
	Input.action_press("move_forward")
	await _until(func() -> bool: return howard.global_position.y > 7.0, 500)
	check(howard.high.mode == HighMoves.Mode.PIPE and not sounds.has("step_metal") and not sounds.has("land") and noise.is_empty(), "seven meters of pipe, and not a sound (%s)" % str(sounds))
	await _until(func() -> bool: return howard.high.mode == HighMoves.Mode.NONE, 300)
	Input.action_release("move_forward")
	check(sounds.count("land") == 1, "then his boots settle, once")
	check(hub.find_children("Sparkle*", "GPUParticles3D", true, false).is_empty(), "and nothing glitters")
	var plain: Array[Node] = pipe.find_children("*", "MeshInstance3D", true, false)
	check(plain.size() > 0 and plain.all(func(part: Node) -> bool: return (part as MeshInstance3D).material_overlay == PBRMaterialLibrary.climb_sheen()), "there is only the chalk")
	SoundBank.played.disconnect(ear)


## Voices and radios: how much is left of them, and from where.
func _part_voices() -> void:
	check(is_equal_approx(VoiceBox.carries(3.0), 1.0) and is_zero_approx(VoiceBox.carries(24.0)), "all of it close by, none of it at twenty-four meters")
	var last: float = 1.0
	var falls: bool = true
	for meters: int in range(6, 25):
		falls = falls and VoiceBox.carries(meters) < last
		last = VoiceBox.carries(meters)
	check(falls, "and less with every step between")
	var stan: Node3D = hub.get_node("People/Stan") as Node3D
	var voice: VoiceBox = VoiceBox.of(get_tree(), "STAN")
	check(voice != null and voice.get_parent() == stan and voice.max_distance == 24.0 and voice.attenuation_model == AudioStreamPlayer3D.ATTENUATION_LOGARITHMIC, "Stan's voice is where Stan is")
	check(voice.attenuation_filter_cutoff_hz < 5000.0 and voice.attenuation_filter_db < -20.0, "and loses its top as it goes")
	CaseState.think_once("start")
	await _until(func() -> bool: return hub.hud._speech_left <= 0.0, 600)
	await _stand(stan.global_position + Vector3(-1.5, 0.05, 0.75))
	CaseState.say("favor_snowblower_wait")
	await _frames(4)
	var near: float = hub.hud._speech.modulate.a
	var type: int = hub.hud._speech.get_theme_font_size("normal_font_size")
	check(near > 0.95 and voice.is_talking() and VoiceBank.is_speaking(), "beside him, every word (%.2f)" % near)
	howard.look_at_point(howard.eye_position() + Vector3(-1, 0, 0))
	Input.action_press("move_forward")
	Input.action_press("run")
	# Whoever recorded it may have said it quickly.
	hub.hud._speech_left = 9.0
	var before: float = near
	var smooth: bool = true
	for i: int in 170:
		await _frames(1)
		var now: float = hub.hud._speech.modulate.a
		smooth = smooth and now <= before + 0.001 and before - now < 0.05
		before = now
	_let_go_of_everything()
	check(before < 0.6 and before > 0.02, "running off in the middle of it, it thins (%.2f at %.1f m)" % [before, howard.global_position.distance_to(stan.global_position)])
	check(smooth, "without ever jumping")
	check(hub.hud._speech.get_theme_font_size("normal_font_size") < type, "and gets smaller")
	CaseState.say("scrip_first")
	await _frames(3)
	check(hub.hud._speech.modulate.a > 0.95, "what he says to himself comes with him")

	# The set in Gable's.
	var radio: StoreRadio = hub.get_node("Radios/RexallRadio") as StoreRadio
	check(hub.get_node("Radios").get_child_count() >= 9, "nine radios left on")
	for node: Node in hub.get_node("Radios").get_children():
		var tune: AudioStreamWAV = SoundBank.stream((node as StoreRadio).tune) as AudioStreamWAV
		check(tune.get_length() > 10.0 and tune.loop_mode == AudioStreamWAV.LOOP_FORWARD and (node as StoreRadio)._player.playing, "%s is playing, round and round (%.0f s)" % [node.name, tune.get_length()])
	await _stand(Vector3(21.0, 0.1, 13.0))
	await _frames(200)
	var wall: float = radio.cutoff()
	var wind: float = hub.wind.volume_db
	await _stand(Vector3(11.0, 0.2, 6.6))
	await _frames(200)
	var door: float = radio.cutoff()
	await _stand(Vector3(11.0, 0.3, 9.2))
	await _frames(1)
	check(radio.cutoff() < 5000.0, "it doesn't snap")
	await _frames(200)
	var room: float = radio.cutoff()
	check(wall < 700.0 and door > wall * 2.0 and room > door * 2.0 and room > 6000.0, "a murmur through the wall, a tune at the door, and warm inside (%d, %d, %d Hz)" % [wall, door, room])
	check(hub.wind.volume_db < wind - 8.0, "and the wind drops (%.0f to %.0f dB)" % [wind, hub.wind.volume_db])
	await _stand(Vector3(21.0, 0.1, 13.0))
	await _frames(260)
	check(radio.cutoff() < 700.0 and hub.wind.volume_db > -19.5, "and it closes behind him")


## Everything with a throat, a beak, a fist or a mouthful in it, and the silence where the beeps used to be.
func _part_foley() -> void:
	for sound: String in SoundBank.recordings():
		var clip: AudioStream = SoundBank._streams[sound]
		check(clip is AudioStreamOggVorbis and clip.get_length() > 0.1 and clip.get_length() < 5.0, "%s is a recording (%.2f s)" % [sound, clip.get_length()])
	var twice: bool = false
	var before: AudioStream = null
	for i: int in 40:
		var take: AudioStream = SoundBank.stream("punch")
		twice = twice or take == before
		before = take
	check(not twice, "no punch sounds like the last one")

	var sounds: Array[String] = []
	var places: Array[Vector3] = []
	var ear: Callable = func(sound: String, at: Vector3) -> void:
		sounds.append(sound)
		places.append(at)
	SoundBank.played.connect(ear)

	# A line nobody has recorded.
	hub.process_mode = Node.PROCESS_MODE_DISABLED
	VoiceBank.hush()
	_quiet_down()
	await _frames(3)
	sounds.clear()
	for who: String in ["STAN", "HOWARD", "NOBODY"]:
		CaseState.line_spoken.emit(who, "This one was never written down.")
		var talking: int = 0
		for kind: String in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
			for node: Node in get_tree().root.find_children("*", kind, true, false):
				talking += 1 if bool(node.get(&"playing")) else 0
		check(talking == 0 and sounds.is_empty() and VoiceBank.is_speaking(), "%s, without a recording: a subtitle, and not a sound" % who)
	hub.process_mode = Node.PROCESS_MODE_INHERIT
	VoiceBank.hush()

	# Where a voice comes from.
	var luther: StreetNPC = hub.get_node("People/Luther") as StreetNPC
	var mouth: Vector3 = luther._visual.mouth() - luther.global_position
	check(mouth.y > 1.3 and mouth.y < 1.95, "Luther's is where his head is (%.2f m)" % mouth.y)
	luther._voice.speak(null, 1.0)
	check(luther._voice.global_position.distance_to(luther._visual.mouth()) < 0.05, "and that's where he talks from")
	luther._voice.hush()
	check(hub.phone._mouths.all(func(box: VoiceBox) -> bool: return is_zero_approx(box.panning_strength) and box.attenuation_model == AudioStreamPlayer3D.ATTENUATION_DISABLED and box.bus == &"Phone"), "the phone is at his ear, whichever way he turns")

	# What a man sounds like, by what he was hit with.
	var goon: StreetGoon = hub.get_node("People/Lookout") as StreetGoon
	await _stand(goon.global_position + Vector3(0, 0.05, 2.0))
	var full: float = goon.hp
	for blow: Array in [["a boot", "punch", "groan_winded", func() -> void: goon.take_kick(Vector3.FORWARD, Howard.KICK_SHOVE)], ["a brick", "thunk", "groan_sigh", func() -> void: goon.take_brick(Vector3.FORWARD)], ["a round", "", "groan_hurt", func() -> void: goon.take_shot(3, Vector3.FORWARD)]]:
		goon.hp = 50.0
		sounds.clear()
		var puffs: int = _puffs(goon)
		(blow[3] as Callable).call()
		check(sounds.any(func(s: String) -> bool: return s.begins_with(blow[2])) and (str(blow[1]).is_empty() or sounds.has(blow[1])) and _puffs(goon) > puffs and goon._visual.pose == "stagger", "%s: %s" % [blow[0], ", ".join(PackedStringArray(sounds))])
		await _frames(20)
	goon.hp = 0.1
	goon.tier = maxi(goon.tier, 1)
	sounds.clear()
	var dust: int = _puffs(goon)
	var standing: float = goon._visual.mouth().y - goon.global_position.y
	goon.take_kick(Vector3.FORWARD, Howard.KICK_SHOVE)
	check(goon.state == StreetGoon.State.DOWN and sounds.has("punch") and _puffs(goon) > dust and sounds.any(func(s: String) -> bool: return s.begins_with("groan_out")), "the last one lands like the others, and then it all goes out of him")
	check(goon._visual.has_model() or goon._visual.mouth().y - goon.global_position.y < standing * 0.5, "what he says after that, he says from the ground")
	await _frames(45)
	check(sounds.has("land"), "and the street gets him")
	goon.hp = full

	# The sky.
	var far: Array[Node] = hub.find_children("*", "ValleyRavens", true, false)
	check(far.size() == 1 and AudioServer.get_bus_index(&"Valley") > 0 and AudioServer.get_bus_effect_count(AudioServer.get_bus_index(&"Valley")) == 2, "there's a valley, and it answers")
	await _stand(Vector3(-20, 0.1, 0))
	sounds.clear()
	places.clear()
	(far[0] as ValleyRavens).call_over(0.4, true)
	check(sounds.has("raven") and places[sounds.find("raven")].distance_to(howard.global_position) > 30.0, "a raven, a long way off")
	check(get_tree().current_scene.get_children().any(func(n: Node) -> bool: return n is AudioStreamPlayer3D and (n as AudioStreamPlayer3D).bus == &"Valley"), "with the ridges in it")
	await _frames(220)
	check(sounds.count("raven") >= 2, "and another one disagrees")
	var birds: Array[Node] = get_tree().get_nodes_in_group(&"songbirds")
	check(birds.size() >= 4, "songbirds, on Mulberry Row and under the ridge")
	var tree: Songbirds = birds[0] as Songbirds
	hub.rig.set_weather(EnvironmentRig.Weather.FOG, true)
	await _frames(5)
	await _stand(Vector3(tree.global_position.x, 0.3, tree.global_position.z - 9.0))
	tree.hushed = 0.0
	tree._wait = 0.0
	sounds.clear()
	await _frames(3)
	check(sounds.has("songbird"), "they sing, under a lamp, at night")
	CaseState.make_gunfire(tree.global_position + Vector3(5, -4, 0), 50.0, true)
	check(tree.can_sing(), "a quiet round is nothing to them")
	CaseState.make_gunfire(tree.global_position + Vector3(5, -4, 0), 50.0, false)
	check(not tree.can_sing() and tree.hushed > 30.0, "a loud one is")
	tree.hushed = 0.0
	hub.rig.set_weather(EnvironmentRig.Weather.SLEET, true)
	await _frames(5)
	check(not tree.can_sing(), "and nobody sings in sleet")
	hub.rig.set_weather(EnvironmentRig.Weather.FOG, true)

	# Supper.
	sounds.clear()
	howard.eat(10.0)
	await _frames(190)
	check(sounds.count("bite") == 2 and sounds.count("chew") >= 2, "a slice, standing up")
	howard.drink_coffee(10.0)
	await _frames(200)
	check(sounds.count("slurp") == 1 and sounds.rfind("warm_sigh") > sounds.find("slurp"), "and a coffee, too hot, and then what he thinks of it")
	SoundBank.played.disconnect(ear)


func _puffs(near: Node) -> int:
	var out: int = 0
	for node: Node in near.get_parent().get_children():
		out += 1 if node is HitPuff and not node.is_queued_for_deletion() else 0
	return out


## Everybody has something else to look at. Being spoken to gets a head, and never a pair of shoulders. The one model has a neck, and it works.
func _part_own_business() -> void:
	var people: Array[StreetNPC] = []
	for node: Node in hub.get_node("People").get_children():
		if node is StreetNPC:
			people.append(node as StreetNPC)
	check(people.size() > 20, "a street full (%d)" % people.size())
	# Nobody behind a counter is waiting at the door for him.
	var minded: int = 0
	for shop: String in TownLayout.SHOPS:
		var room: Dictionary = TownLayout.room(shop)
		var space: AABB = TownLayout.space(shop)
		var north: bool = shop != "byte" and shop != "diner"
		var door: Vector3 = Vector3((float(room["door0"]) + float(room["door1"])) * 0.5, 0.0, space.end.z if north else space.position.z)
		for who: StreetNPC in people:
			if not space.grow(0.3).has_point(who.global_position + Vector3.UP):
				continue
			minded += 1
			check(absf(rad_to_deg(who._visual.bearing(door))) > 45.0, "%s isn't watching the door (%d degrees)" % [who.name, roundi(rad_to_deg(who._visual.bearing(door)))])
	check(minded >= 6, "in %d places" % minded)

	# Spoken to, and then left alone.
	for path: String in ["People/Shopper", "People/Regular", "People/Luther"]:
		var who: StreetNPC = hub.get_node(path) as StreetNPC
		var was: Transform3D = who._visual.global_transform
		howard.global_position = who.global_transform * Vector3(1.3, 0.05, -0.6)
		await _frames(30)
		check(who._visual.head_turn == 0.0, "%s doesn't look up because somebody's there" % who.name)
		who._spoken_to(howard)
		await _frames(100)
		check(who._visual.head_turn > 0.8 and who._visual.head_turn <= StreetNPC.GLANCE + 0.001, "%s turns his head when he's spoken to (%.2f)" % [who.name, who._visual.head_turn])
		check(who._visual.global_transform.is_equal_approx(was), "and nothing else")
		if who._visual.has_model():
			var bones: Skeleton3D = who._visual._skeleton
			var seen: Array[float] = [0.0]
			var look: Callable = func() -> void: seen[0] = (bones.global_transform * bones.get_bone_global_pose(who._visual._head)).basis.get_euler().y
			bones.skeleton_updated.connect(look)
			await _frames(3)
			var turned: float = seen[0]
			who._visual._neck.turn = 0.0
			who._visual.set_process(false)
			await _frames(3)
			bones.skeleton_updated.disconnect(look)
			check(absf(angle_difference(seen[0], turned)) > 0.6, "and there's a neck in the model that does it (%.2f)" % angle_difference(seen[0], turned))
			who._visual.set_process(true)
		else:
			check(absf(float((who._visual._marker.material_override as ShaderMaterial).get_shader_parameter("head_turn")) - who._visual.head_turn) < 0.01, "on the silhouette too")
		CaseState.lines_queued.emit([] as Array[Dictionary])
		await _until(func() -> bool: return who._visual.head_turn == 0.0, 700)
		check(who._visual.head_turn == 0.0, "and goes back to it")
	check(not CaseState.nightmare_stare_mode, "nobody is dreaming")


## New Case, from the film to the street: the station, the card when he gets there, once, and the film again from somewhere else.
func _part_opening() -> void:
	check(not is_instance_valid(hub.card), "nobody's owed a card who hasn't been to the station")
	place.queue_free()
	await _frames(3)
	CaseState.marks.assign(["dossier", "signed_out", "card_due_1"])
	_open(SceneTravel.SCENES["marrow_creek"])
	await _until(func() -> bool: return is_instance_valid(hub.card), 200)
	check(is_instance_valid(hub.card) and howard.is_busy() and CaseState.marks.has("card_1"), "out of the car, and the street stops")
	await _tap("walk_away")
	await _frames(30)
	await _tap("walk_away")
	await _frames(4)
	await _tap("walk_away")
	await _frames(20)
	check(not howard.is_busy() and hub.hud.visible and not is_instance_valid(hub.card), "Space, and it starts again")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(CaseState.to_save()))
	check((kept["marks"] as Array).has("card_1"), "he's only shown it the once")

	# The line at the top.
	var strip: SpineStrip = hub.strip
	await _until(func() -> bool: return strip.showing() >= 1.0, 200)
	check(strip.showing() >= 1.0 and not SpineStrip.words().contains("\n"), "one line: %s" % SpineStrip.words())
	await _until(func() -> bool: return strip.showing() <= 0.0, 1000)
	check(strip.showing() <= 0.0 and strip.is_up(), "it goes when he's read it")
	await _frames(60)
	check(strip.showing() <= 0.0, "and stays gone")
	await _tap("notepad")
	await _frames(40)
	check(hub.notepad.opened and strip.showing() >= 1.0, "N brings it back")
	await _tap("notepad")
	await _until(func() -> bool: return strip.showing() <= 0.0, 400)
	check(strip.showing() <= 0.0, "and it goes again")
	hub.menu.toggle()
	check(hub.menu.objective.visible and hub.menu.objective.text == SpineStrip.words(), "Esc has it too")
	hub.menu.toggle()
	CaseState.mark("coffee")
	for who: String in ["shopper", "regular"]:
		CaseState.meet(who)
	await _until(func() -> bool: return strip.showing() >= 1.0, 120)
	check(strip.showing() >= 1.0, "and a new one comes up by itself")
	for node: Node in hub.find_children("*", "", true, false):
		var called: String = str(node.name).to_lower()
		if called.begins_with("arrow") or called.contains("bumper") or called.contains("waypoint"):
			check(false, "%s points at something" % node.name)

	# From the station, and back to it.
	place.queue_free()
	await _frames(3)
	await _fresh(true, "precinct")
	await _stand(Vector3(0.4, 0.05, 1.2))
	await _frames(10)
	var went: Array[String] = []
	SceneTravel.put_up = func(path: String) -> void: went.append(path)
	howard.last_safe()
	place.menu.toggle()
	check(place.menu.opening_button.visible, "the film can be asked for anywhere")
	place.menu.opening_button.pressed.emit()
	check(went == [SceneTravel.SCENES["marrow_creek"]] and SceneTravel.opening_for == "precinct" and not SaveManager.save_case(), "it's shown on Coal Street, and that isn't written down as somewhere he went")
	place.queue_free()
	await _frames(3)
	_open(SceneTravel.SCENES["marrow_creek"])
	await _frames(6)
	check(is_instance_valid(hub.broll) and howard.is_busy(), "there it is")
	await _tap("walk_away")
	await _frames(6)
	check(went.size() == 2 and went[1] == SceneTravel.SCENES["precinct"] and CaseState.zone == "precinct" and SceneTravel.opening_for.is_empty(), "and back he goes")
	place.queue_free()
	await _frames(3)
	_open(SceneTravel.SCENES["precinct"])
	await _frames(5)
	check(Vector2(howard.global_position.x - 0.4, howard.global_position.z - 1.2).length() < 0.3, "to the same spot")
	SceneTravel.put_up = Callable()


## The station, from the thought at the door to the car, and then what the Captain has to say about a loud night.
func _part_precinct_and_heat() -> void:
	var station: Precinct = place as Precinct
	var said: Array[String] = []
	var note: Callable = func(_who: String, text: String) -> void: said.append(text)
	CaseState.line_spoken.connect(note)
	var flask: CoffeePickup = station.get_node("Coffee") as CoffeePickup
	check(flask.flask and flask.line == "coffee_precinct" and LoreDB.has_loop(flask.line) and flask.price == 0, "Miles has a thermos")
	check(howard.is_on_floor() and station.spine.step["id"] == "dossier" and station.strip.is_up() and SpineStrip.words().contains("maroon"), "he starts in the coat-check, and the line at the top is about a maroon file")
	check(station.get_node("People").get_child_count() == 2 and station.get_node_or_null("People/Captain") != null and station.get_node_or_null("People/Miles") != null, "the Captain, and one man at a desk. Nobody else to remember")
	await _until(func() -> bool: return _was_said(said, ["captain_desk"]), 1400)
	check(_was_said(said, ["precinct_start"]) and _was_said(said, ["captain_desk"]), "she tells him which file is his, without being asked")
	howard.draw_revolver()
	check(not howard.fire(), "nobody draws in here")
	await _reach_for(flask.global_position + Vector3.UP * 0.05, Vector3(-3.6, 0.05, -0.4))
	await _tap("interact")
	check(howard.high.warm > 58.0 and not CaseState.marks.has("coffee"), "he can have a cup of it, and it isn't the one outside Dottie's")
	await _stand(Vector3(4.6, 0.05, 3.4))
	howard.look_at_point(Vector3(4.6, 1.15, 4.2))
	await _frames(3)
	await _tap("interact")
	check(_was_said(said, ["precinct_not_yet"]) and not howard.is_busy(), "and he doesn't leave without the file")
	CaseState.talks.erase("captain")
	await _stand(Vector3(-1.9, 0.05, -1.95))
	howard.look_at_point(Vector3(-1.9, 1.35, -3.35))
	await _frames(3)
	await _tap("interact")
	check(station.director.is_talking() and station.director.talking_to == "captain", "the Captain has a word")
	await _until(func() -> bool: return station.director._talk == null or station.director._talk.phase == Conversation.Phase.ASKING, 900)
	await _tap("choice_1")
	await _until(func() -> bool: return station.director._talk.phase == Conversation.Phase.ASKING, 2400)
	check(CaseState.clues.has("captain_file"), "one name, and an hour")
	await _tap("walk_away")
	await _frames(20)
	check(CaseState.marks.has("briefed") and station.spine.step["id"] == "dossier", "which is all of it, and he still hasn't got the file")
	check(CaseSpine.PLACES.keys().all(func(id: String) -> bool: return id not in ["dossier", "signed_out"] or station.get_node_or_null(CaseSpine.PLACES[id]) != null), "everything it points at is there")
	await _stand(Vector3(1.2, 0.05, 0.2))
	howard.look_at_point(station.file.global_position)
	await _frames(3)
	await _tap("interact")
	check(CaseState.marks.has("dossier") and _was_said(said, ["dossier"]), "he picks up the file, and reads out the name on it")
	check(CaseState.clues.has("captain_file"), "and the hours are in it, whoever he talked to")
	await _until(func() -> bool: return _was_said(said, ["captain_rules"]), 900)
	check(_was_said(said, ["captain_rules"]), "she tells him what noise costs, before it does")
	await _until(func() -> bool: return station.spine.step["id"] == "signed_out", 60)
	check(not howard.is_busy() and station.spine.step["id"] == "signed_out", "then there's only the door")
	SceneTravel.put_up = func(_path: String) -> void: pass
	await _stand(Vector3(4.6, 0.05, 3.4))
	howard.look_at_point(Vector3(4.6, 1.15, 4.2))
	await _frames(3)
	await _tap("interact")
	await _until(func() -> bool: return CaseState.zone == "marrow_creek", 200)
	check(CaseState.zone == "marrow_creek" and CaseState.marks.has("signed_out") and CaseState.marks.has("card_due_1") and SceneTravel.by_car, "and Coal Street, with a card owing")
	SceneTravel.by_car = false
	SceneTravel.put_up = Callable()

	# On the street.
	place.queue_free()
	await _frames(3)
	await _fresh()
	hub.peace.set_process(true)
	CaseState.public_shots_fired = 0
	var devin: StreetNPC = hub.get_node("People/Devin") as StreetNPC
	CaseState.scrip = 40
	var phone: FlipPhone = hub.phone
	phone._quiet = 9999.0
	await _stand(Vector3(-30, 0.05, 0))
	howard.look_at_point(Vector3(-30, 3.0, -30))
	howard.draw_revolver()
	await _tap("fire")
	check(hub.peace.shots == 1 and phone.mode == FlipPhone.Mode.SHUT, "one loud one, and she lets him finish")
	await _until(func() -> bool: return phone.mode == FlipPhone.Mode.RINGING, 400)
	check(phone.call_id == "reprimand_1" and CaseState.scrip == 40 - PublicPeace.FINE and CaseState.public_shots_fired == 1 and CaseState.precinct_heat == 1, "then she rings, and it's come off his scrip (%d)" % CaseState.scrip)
	said.clear()
	await _tap("phone")
	await _frames(6)
	check(phone.mode == FlipPhone.Mode.CALL and _was_said(said, ["call_reprimand_1"]) and VoiceBox.of(get_tree(), "CAPTAIN") != null, "she isn't running a shooting gallery")
	await _tap("phone")
	await _frames(4)
	check(phone.mode == FlipPhone.Mode.SHUT and VoiceBox.of(get_tree(), "CAPTAIN") == null and not VoiceBank.is_speaking(), "hung up is hung up")
	CaseState.make_gunfire(howard.global_position, 50.0, false)
	CaseState.make_gunfire(howard.global_position, 50.0, false)
	await _until(func() -> bool: return phone.mode == FlipPhone.Mode.RINGING, 400)
	check(phone.call_id == "reprimand_2" and CaseState.scrip == 20 and CaseState.public_shots_fired == 3, "two together are one call, and another ten (%d)" % CaseState.scrip)
	await _until(func() -> bool: return phone.mode == FlipPhone.Mode.SHUT, 1300)
	check(CaseState.scrip == 20 and not phone.missed(3), "not answering doesn't make it cheaper, or dearer")
	CaseState.make_gunfire(howard.global_position, 3.5, true)
	CaseState.make_gunfire(Vector3(11, 1, 28), 50.0, false)
	CaseState.make_gunfire(Vector3(-12, -2, -30), 50.0, false)
	await _frames(300)
	check(hub.peace.shots == 0 and CaseState.precinct_heat == 2 and CaseState.public_shots_fired == 3 and CaseState.scrip == 20, "a quiet one, the lockup and the cellar are nobody's business")
	check(hub.is_public(TownLayout.space("pizza").get_center()) and hub.is_public(TownLayout.space("library").get_center()), "a shop is as public as a street")
	CaseState.scrip = 4
	CaseState.make_gunfire(devin.global_position + Vector3(2, 0, 0), 50.0, false)
	await _frames(3)
	check(devin.is_rattled() and devin._visual.pose == "flinch", "whoever is near it ducks")
	await _until(func() -> bool: return phone.mode == FlipPhone.Mode.RINGING, 3200)
	check(phone.call_id == "reprimand_3" and CaseState.scrip == 0, "she takes what he has, and never more than that")
	CaseState.precinct_heat = 2
	hub.peace._calm = PublicPeace.COOLS
	await _frames(3)
	check(CaseState.precinct_heat == 1, "and she cools off")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(CaseState.to_save()))
	CaseState.reset()
	CaseState.from_save(kept)
	check(CaseState.precinct_heat == 1 and CaseState.fined == 24 and CaseState.public_shots_fired == 4, "all of it goes in the save")
	kept.erase("precinct_heat")
	kept["marks"] = []
	CaseState.from_save(kept)
	check(CaseState.marks.has("dossier"), "and a case from before there was a station doesn't have to go back for the file")

	# What a man sounds like.
	var goon: StreetGoon = hub.get_node("People/Lookout") as StreetGoon
	var sounds: Array[String] = []
	var ear: Callable = func(sound: String, _at: Vector3) -> void: sounds.append(sound)
	SoundBank.played.connect(ear)
	await _stand(goon.global_position + Vector3(0, 0.05, 2.0))
	goon.take_kick(Vector3(0, 0, -1), Howard.KICK_SHOVE)
	await _frames(2)
	var puffs: int = 0
	for node: Node in goon.get_parent().get_children():
		puffs += 1 if node is HitPuff else 0
	check(sounds.any(func(s: String) -> bool: return s.begins_with("groan_")) and puffs > 0 and goon._visual.pose == "stagger", "a boot gets a groan out of him, and dust out of his coat")
	for kind: String in SoundBank.GROANS:
		check((SoundBank.GROANS[kind] as Array).all(func(s: String) -> bool: return SoundBank.stream(s) is AudioStreamOggVorbis), "every %s is a recording of somebody" % kind)
	SoundBank.played.disconnect(ear)
	CaseState.line_spoken.disconnect(note)


## What a fall sounds like, going down with something to look at, H, and a bar for every four and a half seconds of nothing in particular.
func _part_falls_and_pipe() -> void:
	var sounds: Array[String] = []
	var ear: Callable = func(sound: String, _at: Vector3) -> void: sounds.append(sound)
	SoundBank.played.connect(ear)
	check(CaseState.MAX_HEALTH_BARS == 3 and CaseState.health_bars() == 3, "three bars")
	check(hub.hud._bars.pulse(2) == 0.0, "and none of them does anything while he's whole")

	# A wall, and a roof.
	for fall: Array in [[5.2, 1], [8.0, 2]]:
		CaseState.health = 100.0
		sounds.clear()
		howard.velocity = Vector3.ZERO
		howard.global_position = Vector3(-26, fall[0], 0)
		await _frames(2)
		await _until(func() -> bool: return howard.is_on_floor(), 200)
		await _frames(1)
		var lowest: Array[float] = [0.0]
		for i: int in 20:
			lowest[0] = minf(lowest[0], howard._dip)
			await _frames(1)
		check(absf(100.0 - CaseState.health - CaseState.BAR * int(fall[1])) < 0.5, "%.1f m is %d (%.0f left)" % [fall[0], fall[1], CaseState.health])
		check(sounds.has("crunch") and sounds.has("bone_thud") and sounds.any(func(s: String) -> bool: return s.begins_with("groan_winded")) and lowest[0] < -0.1, "boots, knees, and the wind going out of him (%.2f)" % lowest[0])
		await _frames(90)
	var bars: Array[float] = []
	for i: int in 90:
		bars.append(hub.hud._bars.pulse(0))
		await _frames(1)
	check(bars.max() > 0.8 and bars.min() < 0.2 and hub.hud._bars.pulse(1) == 0.0, "the bar he's on has a pulse in it")
	CaseState.gear["insoles"] = 1
	CaseState.health = 100.0
	sounds.clear()
	howard.global_position = Vector3(-26, 10.0, 0)
	await _frames(2)
	await _until(func() -> bool: return howard.is_on_floor(), 200)
	await _frames(3)
	check(CaseState.health == 100.0 and sounds.has("rubber_thump") and not sounds.has("bone_thud"), "on gel, it's a thump and no bill")
	CaseState.gear.erase("insoles")

	# Down, by the liquor store, and then somewhere with no sign to look at.
	var street: int = AudioServer.get_bus_index(&"Street")
	var plain: int = AudioServer.get_bus_effect_count(street)
	for spot: Array in [[Vector3(-5, 0.05, -1), true], [Vector3(-36, 0.05, 52), false]]:
		await _stand(spot[0])
		howard.look_at_point(howard.eye_position() + Vector3(1, 0, 0.3))
		await _frames(2)
		sounds.clear()
		var downs: int = CaseState.knockouts
		CaseState.health = 10.0
		howard.hurt(50.0, false)
		check(CaseState.knockouts == downs + 1 and howard.knockout.going and howard.is_busy(), "that's him")
		await _frames(int(KnockoutRig.DARKENS * 60.0) - 6)
		var rig: KnockoutRig = howard.knockout
		check(hub.hud._dark.color.a < 0.02 and howard._hook_hand.visible and rig._glow.light_energy > 0.8, "there's a hand up, with some light on it, and nothing's dark yet")
		check(howard._head.rotation.x > 0.6 and rig.sunk > 0.9 and howard._hook_hand.position.y > -0.05, "he's on his back, looking up (%.2f, %.2f)" % [howard._head.rotation.x, howard._hook_hand.position.y])
		check(rig._glow.light_color.is_equal_approx(KnockoutRig.MOONLIGHT) != bool(spot[1]), "at the neon" if spot[1] else "at the moon")
		check(sounds.any(func(s: String) -> bool: return s.begins_with("raven")) and AudioServer.get_bus_effect_count(street) == plain + 1, "the street's a long way off, and there's a raven in it")
		await _frames(int((KnockoutRig.TAKES - KnockoutRig.DARKENS) * 60.0) + 14)
		check(hub.hud._dark.color.a > 0.98, "then it's dark")
		await _until(func() -> bool: return not howard.is_busy(), 300)
		check(howard.global_position.distance_to(MarrowCreekHub.BESIDE_CAR) < 0.6 and CaseState.health == 100.0 and rig.tip == 0.0 and AudioServer.get_bus_effect_count(street) == plain, "and then it's the car, and he can hear")
		await _until(func() -> bool: return hub.hud._dark.color.a <= 0.01, 200)

	# Keys.
	var keys: Callable = func(action: String) -> Array: return InputMap.action_get_events(action).map(func(e: InputEvent) -> int: return (e as InputEventKey).physical_keycode)
	check((keys.call("medkit") as Array).has(KEY_H) and keys.call("hint") == [KEY_T], "H is for gauze, and T is for the telephone")
	CaseState.medkits = 1
	CaseState.health = 30.0
	howard._sore = 99.0
	sounds.clear()
	await _tap("medkit")
	await _until(func() -> bool: return howard._patching <= 0.0, 120)
	check(sounds.has("cloth_tear") and absf(CaseState.health - 30.0 - CaseState.BAR * 2.0) < 1.0 and CaseState.medkits == 0, "off the roll, and two bars")
	CaseState.medkits = 2
	var old: Dictionary = JSON.parse_string(JSON.stringify(CaseState.to_save()))
	old["medkits"] = 3
	CaseState.from_save(old)
	check(CaseState.medkits == CaseState.KITS, "a coat that had three in it has two")

	# The pipe.
	await _stand(Vector3(-20, 0.05, 0))
	var from: float = 10.0
	CaseState.health = from
	howard._sore = 99.0
	await _tap("smoke_pipe")
	check(howard.smoking, "a match")
	await _frames(int(Howard.PIPE_BAR * 60.0) - 4)
	check(absf(CaseState.health - from - CaseState.BAR) < 1.2, "a bar, for four and a half seconds of nothing in particular (%.1f)" % (CaseState.health - from))
	var looked: Array[float] = []
	for i: int in 200:
		looked.append(howard._camera.rotation.y)
		await _frames(1)
	check(absf(float(looked.max()) - float(looked.min())) > 0.01 and howard._briar._smoke.visible, "his eyes don't stay where he put them")
	howard.draw_revolver()
	check(not howard.smoking, "the gun puts it away")
	howard._drawn = false
	await _tap("smoke_pipe")
	howard.take_shove(Vector3.ZERO, 5.0)
	check(not howard.smoking, "so does being hit")
	await _frames(90)
	await _tap("smoke_pipe")
	check(howard.smoking, "it'll light again")
	Input.action_press("move_left")
	await _frames(2)
	Input.action_release("move_left")
	check(not howard.smoking, "and one step is enough")
	await _until(func() -> bool: return absf(howard._camera.rotation.y) < 0.0001, 240)
	check(absf(howard._camera.rotation.y) < 0.0001, "his eyes come back")
	SoundBank.played.disconnect(ear)


## Three bars and a vest, what a roof costs, the doctor, what's left in the other man, and the three tools.
func _part_health_and_tools() -> void:
	var said: Array[String] = []
	var note: Callable = func(_who: String, text: String) -> void: said.append(text)
	CaseState.line_spoken.connect(note)
	check(hub.hud._bars.visible and is_equal_approx(HealthBars.part(100.0, 2), 1.0) and is_equal_approx(HealthBars.part(50.0, 1), 0.5) and HealthBars.part(50.0, 2) == 0.0, "three bars, and they empty from the right")
	check([3.7, 3.9, 6.4, 6.5, 10.0, 14.0].map(func(high: float) -> int: return Howard.falling_costs(high)) == [0, 1, 1, 2, 2, 3], "a step, two walls, two roofs and a water tank")

	# Off the liquor store.
	await _stand(Vector3(-5.0, 6.1, 9.4))
	CaseState.health = 100.0
	howard.look_at_point(howard.eye_position() + Vector3(0, 0, -1))
	Input.action_press("move_forward")
	Input.action_press("run")
	for i: int in 80:
		Input.action_press("jump")
		await _frames(2)
		Input.action_release("jump")
		await _frames(2)
		if howard.global_position.y < 5.0:
			break
	_let_go_of_everything()
	await _until(func() -> bool: return howard.is_on_floor(), 200)
	await _frames(3)
	check(absf(CaseState.health - CaseState.BAR) < 0.6 and howard._dip_speed != 0.0, "off a roof onto the street is two bars (%.1f left)" % CaseState.health)
	howard._sore = 0.0
	await _frames(120)
	check(CaseState.health < CaseState.BAR + 0.6, "and standing about doesn't bring back a whole one")
	CaseState.health = 45.0
	howard._sore = 0.0
	await _frames(500)
	check(absf(CaseState.health - CaseState.BAR * 2.0) < 0.6, "only the rest of the one he's in (%.1f)" % CaseState.health)

	# The doctor.
	var shop: DoctorShop = hub.get_node("DoctorShop") as DoctorShop
	CaseState.scrip = 100
	await _stand(shop.global_position + Vector3(0.0, 0.05, 1.5))
	howard.look_at_point(shop.global_position + Vector3.UP * 1.1)
	await _frames(3)
	await _tap("interact")
	check(shop.panel.visible and _was_said(said, ["squip"]) and shop.panel._tabs.size() == 3, "the doctor will see him now")
	check(MachinistBench.OFFERS.filter(func(o: Dictionary) -> bool: return MachinistBench.is_here(o, "doctor")).size() == 3 and not MachinistBench.is_here(MachinistBench.OFFERS[0], "doctor"), "three things on the tray, and none of them a gun barrel")
	for i: int in 4:
		await _buy("medkit", shop)
	check(CaseState.medkits == CaseState.KITS and CaseState.scrip == 84 and not CaseState.gear.has("medkit"), "two packets in the pocket, and there's no room for a third (%d, %d)" % [CaseState.medkits, CaseState.scrip])
	await _buy("vest", shop)
	check(CaseState.has_mod("vest") and is_equal_approx(CaseState.armor, CaseState.BAR), "a vest, and it's a whole bar")
	await _buy("insoles", shop)
	check(CaseState.has_mod("insoles") and CaseState.scrip == 19, "and the insoles")
	await _tap("walk_away")
	await _frames(4)
	check(not howard.is_busy(), "and he can go")

	# The vest, then him.
	CaseState.health = 100.0
	howard.hurt(20.0)
	check(CaseState.health == 100.0 and CaseState.armor < 14.0, "the vest goes first")
	howard.hurt(40.0)
	check(is_zero_approx(CaseState.armor) and absf(CaseState.health - 73.3) < 0.5, "and then he does (%.1f)" % CaseState.health)
	CaseState.health = 20.0
	howard._sore = 99.0
	var goon: StreetGoon = hub.get_node("People/Lookout") as StreetGoon
	await _stand(Vector3(-2.6, 0.05, -1.0))
	goon._lose_patience()
	await _tap("medkit")
	check(howard._patching > 0.0 and howard._tool_hand.visible and not howard.fire(), "H, with somebody after him, and both hands full")
	goon.stand_down()
	await _until(func() -> bool: return howard._patching <= 0.0, 120)
	check(CaseState.medkits == 1 and absf(CaseState.health - 20.0 - CaseState.BAR * 2.0) < 1.0 and is_equal_approx(CaseState.armor, CaseState.BAR), "two bars and the vest, for one kit (%.0f)" % CaseState.health)

	# Fall better.
	CaseState.health = 100.0
	howard.velocity = Vector3.ZERO
	howard.global_position = Vector3(-26, 16.0, 0)
	await _frames(2)
	await _until(func() -> bool: return howard.is_on_floor(), 200)
	await _frames(3)
	check(CaseState.health == 100.0 and not howard.is_busy() and _was_said(said, ["insoles_land"]), "sixteen meters, on gel, and nothing at all")

	# What's left in the other fellow.
	await _stand(Vector3(-3.0, 0.05, -6.5))
	await _until(func() -> bool: return goon.state == StreetGoon.State.IDLE, 900)
	check(not goon.bar.is_up(), "a man standing by a barrel has nothing over his head")
	goon.take_shot(1, Vector3(0, 0, -1), goon.global_position + Vector3.UP * 1.1)
	await _frames(20)
	check(goon.bar.is_up() and goon.hp < goon.most_hp() and is_equal_approx(goon.bar._look.get_shader_parameter("full"), goon.hp / goon.most_hp()), "one with a hole in his coat has a bar, half empty (%.1f)" % goon.hp)
	goon.take_shot(2, Vector3(0, 0, -1), goon.global_position + Vector3.UP * 1.1)
	await _frames(40)
	check(goon.state == StreetGoon.State.DOWN and not goon.bar.is_up(), "and one who's sitting down hasn't")

	# The prybar.
	var crate: StuckCrate = hub.get_node("Tools/CrateLot") as StuckCrate
	await _reach_for(crate.global_position + Vector3.UP * 0.55, crate.global_transform * Vector3(0, 0.05, 1.1))
	said.clear()
	await _tap("interact")
	check(_was_said(said, ["needs_prybar_crate"]) and not crate.lock.is_open, "fingers won't do it")
	CaseState.gear["prybar"] = 1
	var purse: int = CaseState.scrip
	await _tap("interact")
	check(howard.is_busy() and howard._tool_hand.visible, "the bar will")
	await _frames(90)
	check(crate.lock.is_open and CaseState.scrip == purse + 10 and not howard.is_busy() and crate.lid.rotation.x < -1.0, "and there's ten in it")
	var near_grate: StormGrate = hub.get_node("Tools/GrateAlley") as StormGrate
	var far_grate: StormGrate = hub.get_node("Tools/GrateRoad") as StormGrate
	await _reach_for(near_grate.global_position + Vector3.UP * 0.1, near_grate.global_position + Vector3(0, 0.05, 0.95))
	await _tap("interact")
	await _frames(100)
	check(near_grate.lock.is_open and far_grate.lock.is_open and near_grate.down.enabled, "a grate comes up, and the other end with it")
	await _tap("interact")
	await _until(func() -> bool: return howard.global_position.x > 10.0, 200)
	await _until(func() -> bool: return not howard.is_busy(), 200)
	await _frames(30)
	check(howard.global_position.distance_to(far_grate.global_position) < 1.2 and howard.is_on_floor(), "in at the alley and out on the side road (%s)" % howard.global_position)

	# The cutters.
	var gate: PadlockedGate = hub.get_node("BreakerGate") as PadlockedGate
	CaseState.gear["bolt_cutters"] = 1
	var loud: Array[float] = []
	var ear: Callable = func(_at: Vector3, radius: float) -> void: loud.append(radius)
	var rounds: int = howard.rounds
	await _reach_for(gate.global_transform * Vector3(1.3, 1.1, 0), gate.global_transform * Vector3(1.0, 0.05, 1.2))
	if howard.in_reach() == null:
		await _reach_for(gate.global_transform * Vector3(1.3, 1.1, 0), gate.global_transform * Vector3(1.0, 0.05, -1.2))
	CaseState.noise_made.connect(ear)
	await _tap("interact")
	await _frames(150)
	CaseState.noise_made.disconnect(ear)
	check(gate.open and howard.rounds == rounds and not loud.is_empty() and loud.max() < 10.0, "a chain, a snip, and not a round spent")

	# The pick, on a door made for the occasion, and what the save makes of it.
	var door: PickedDoor = PickedDoor.new()
	door.name = "TestDoor"
	hub.add_child(door)
	door.global_position = Vector3(-8.5, 0.0, 0.0)
	await _reach_for(door.global_position + Vector3(0.88, 1.1, 0.08), door.global_position + Vector3(0.7, 0.05, 1.3))
	said.clear()
	await _tap("interact")
	check(_was_said(said, ["needs_bypass_pick"]) and not door.lock.is_open, "a deadbolt is a deadbolt")
	CaseState.gear["bypass_pick"] = 1
	CaseState.noise_made.connect(ear)
	loud.clear()
	await _tap("interact")
	await _frames(150)
	CaseState.noise_made.disconnect(ear)
	check(door.lock.is_open and absf(door.rotation.y) > 1.5 and (loud.is_empty() or loud.max() <= 1.0), "until it's picked, and nobody hears it")
	var boards: PriedDoor = PriedDoor.new()
	boards.name = "TestBoards"
	hub.add_child(boards)
	boards.global_position = Vector3(-8.0, 0.0, 3.0)
	boards.take_kick(Vector3(0, 0, -1), 9.0)
	check(not boards.broken, "a boot doesn't have proper boards off")
	boards.lock.give()
	await _frames(3)
	check(not is_instance_valid(boards) or boards.broken, "the prybar does")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(CaseState.to_save()))
	hub.queue_free()
	await _frames(3)
	CaseState.reset()
	CaseState.from_save(kept)
	_open(SceneTravel.SCENES["marrow_creek"])
	await _frames(20)
	check(CaseState.medkits == 1 and CaseState.has_mod("insoles") and CaseState.armor > 30.0 and (hub.get_node("Tools/CrateLot") as StuckCrate).lid.rotation.x < -1.0 and (hub.get_node("Tools/GrateRoad") as StormGrate).down.enabled, "and all of it is still so the next night")
	CaseState.line_spoken.disconnect(note)


## Breaker Street: who's on it, what's in the shops, what each one plays, and that no child is ever anywhere near a gun.
func _part_town_life() -> void:
	var said: Array[String] = []
	var note: Callable = func(_who: String, text: String) -> void: said.append(text)
	CaseState.line_spoken.connect(note)
	# It's all one street, on foot, from the other one.
	await _walk(Vector3(23.2, 0.05, 34.5), Vector3(0, 0, 1), 420)
	check(howard.global_position.z > 50.0 and absf(howard.global_position.y) < 0.2, "the side road goes on down to Breaker Street (%s)" % howard.global_position)
	for spot: Array in [[Vector3(23, 0.1, 41), "dirt"], [Vector3(5, 0.1, 53), "asphalt"], [Vector3(41, 0.3, 48.4), "concrete"], [Vector3(4, 0.3, 43.2), "tile"], [Vector3(36.6, 0.3, 42), "wood"]]:
		await _stand(spot[0])
		check(howard.surface_below() == spot[1], "%s sounds like %s (%s)" % [spot[0], spot[1], howard.surface_below()])

	# Every shop: he can walk in off the street, it's roofed, and it's only drawn when he's near.
	var rooms: Dictionary[String, ShopRoom] = {}
	for node: Node in hub.get_node("Shops").get_children():
		rooms[(node as ShopRoom).shop] = node as ShopRoom
	check(rooms.size() == 8 and TownLayout.SHOPS.all(func(s: String) -> bool: return rooms.has(s)), "eight rooms behind eight fronts")
	for shop: String in TownLayout.SHOPS:
		var r: Dictionary = TownLayout.room(shop)
		var space: AABB = TownLayout.space(shop)
		var middle: float = (float(r["door0"]) + float(r["door1"])) * 0.5
		var south: bool = shop in ["diner", "byte"]
		var face: float = space.position.z - 0.1 if south else space.end.z
		var inward: float = 1.0 if south else -1.0
		if shop == "diner":
			(hub.get_node("DinerBoards") as PriedDoor).lock.give()
			await _frames(200)
		await _walk(Vector3(middle, 0.2, face - inward * 1.3), Vector3(0, 0, inward), 75)
		check(space.grow(0.05).has_point(howard.global_position + Vector3.UP * 0.5), "he walks into the %s (%s)" % [shop, howard.global_position])
		await _frames(16)
		check(rooms[shop].open and hub.indoors().any(func(room: AABB) -> bool: return room.has_point(howard.eye_position())), "and it's lit, with a roof on")
		check(rooms.values().all(func(s: ShopRoom) -> bool: return s.open == (s.distance_from(howard.eye_position()) < ShopRoom.OPENS)) and rooms.values().filter(func(s: ShopRoom) -> bool: return s.open).size() <= 4, "and the ones he can't see into aren't drawn")

	# Nobody plays what the shop next door plays, and the library plays nothing.
	var tunes: Array[String] = []
	var book_room: AABB = TownLayout.space("library")
	for node: Node in hub.get_node("Radios").get_children():
		var set_on: StoreRadio = node as StoreRadio
		tunes.append(set_on.tune)
		check(not book_room.has_point(set_on.global_position) and not set_on.room.intersects(book_room), "%s isn't in the library" % node.name)
		check(set_on._player.playing and (SoundBank.stream(set_on.tune) as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s is on" % node.name)
	var each: Dictionary = {}
	for tune: String in tunes:
		each[tune] = true
	check(each.size() == tunes.size(), "every set in town has its own tune (%d)" % tunes.size())
	var hush: LibraryHush = hub.get_node("Hush") as LibraryHush
	await _stand(Vector3(37, 0.2, 43))
	await _frames(200)
	check(hush.is_heard(), "in there it's a clock and the weather")
	check(hub.get_node("Radios").get_children().all(func(n: Node) -> bool: return (n as StoreRadio).openness < 0.05), "and every radio in town is somebody else's wall")

	# Volume Two.
	var ansel: StreetNPC = hub.get_node("People/Ansel") as StreetNPC
	await _bother(ansel)
	check(CaseState.favor("book") == CaseState.Favor.ASKED and _was_said(said, ["favor_book_ask"]), "Miss Ansel has a volume missing")
	var book: Node3D = hub.get_node("Favors/CountyHistory") as Node3D
	await _reach_for(book.global_position + Vector3.UP * 0.05, Vector3(15.9, 0.2, 44.3))
	await _tap("interact")
	check(CaseState.favor("book") == CaseState.Favor.READY and _was_said(said, ["found_book"]), "it was holding up a crystal ball")
	var purse: int = CaseState.scrip
	await _bother(ansel)
	check(CaseState.favor("book") == CaseState.Favor.DONE and CaseState.scrip == purse + 14 and CaseState.has_mod("bypass_pick"), "and she's grateful, in brass and in burglary")
	var archive: PickedDoor = hub.get_node("ArchiveDoor") as PickedDoor
	await _reach_for(archive.global_position + Vector3(0.86, 1.1, 0.08), archive.global_position + Vector3(0.7, 0.05, 1.2))
	await _tap("interact")
	await _frames(150)
	check(archive.lock.is_open, "which opens the door behind her")
	await _walk(archive.global_position + Vector3(0.5, 0.05, 1.0), Vector3(0, 0, -1), 60)
	check(howard.global_position.z < 40.4, "and he can go in (%s)" % howard.global_position)

	# The boy at the back.
	CaseState.talks.erase("gamer")
	var boy: StreetNPC = hub.get_node("People/Gamer") as StreetNPC
	await _stand(boy.global_position + Vector3(0.9, 0.05, -1.0))
	howard.look_at_point(boy.global_position + Vector3.UP * 1.35)
	await _frames(3)
	await _tap("interact")
	check(hub.director.is_talking() and hub.director.talking_to == "gamer", "there's a boy who'd rather be asked")
	for question: int in 2:
		await _until(func() -> bool: return hub.director._talk == null or hub.director._talk.phase == Conversation.Phase.ASKING, 2400)
		var at: int = 0
		var words: Array = hub.director._talk.options().map(func(o: Dictionary) -> String: return str(o["to"]))
		at = words.find("friend" if question == 0 else "chat")
		await _tap("choice_%d" % (at + 1))
	await _until(func() -> bool: return hub.director._talk == null or hub.director._talk.phase == Conversation.Phase.ASKING, 3600)
	await _tap("walk_away")
	await _frames(6)
	check(CaseState.clues.has("gamer_chat") and CaseState.marks.has("chat"), "8:41, a van, and it never clinks")

	# Sal's.
	var logic: PizzaLogic = PizzaLogic.new(7)
	for i: int in PizzaLogic.TOSSES:
		logic.swing = 0.5
		logic.toss()
	logic.sauce = 0.75
	logic.done_pouring()
	for topping: int in logic.ticket:
		logic.top_with(topping)
	logic.baked = 6.0
	logic.take_out()
	check(logic.step == PizzaLogic.Step.DONE and logic.pay() == PizzaLogic.MOST and logic.verdict() == "pizza_good", "a perfect one pays twelve")
	logic.baked = 9.9
	check(logic.verdict() == "pizza_burnt" and logic.pay() < 9, "a roof pays less")
	var counter: PizzaCounter = hub.get_node("Counters/PizzaCounter") as PizzaCounter
	await _reach_for(counter.global_position, Vector3(5.0, 0.2, 42.6))
	await _tap("interact")
	check(counter.logic != null and howard.is_busy(), "Sal lets him behind the counter")
	purse = CaseState.scrip
	for i: int in PizzaLogic.TOSSES:
		await _until(func() -> bool: return absf(counter.logic.swing - 0.5) < 0.06, 200)
		await _tap("interact")
	check(counter.logic.step == PizzaLogic.Step.SAUCE, "three good throws")
	Input.action_press("interact")
	await _until(func() -> bool: return counter.logic.sauce > 0.7, 300)
	Input.action_release("interact")
	var up: InputEventAction = InputEventAction.new()
	up.action = "interact"
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(3)
	check(counter.logic.step == PizzaLogic.Step.TOPPINGS, "a ladle, and stop")
	for topping: int in counter.logic.ticket.duplicate():
		await _tap("choice_%d" % (topping + 1))
	await _until(func() -> bool: return counter.logic.baked > 5.8, 600)
	await _tap("interact")
	await _frames(4)
	var paid: int = CaseState.scrip - purse
	check(paid >= 9 and CaseState.pizzas == 1, "gold, and it's honest money (%d)" % paid)
	await _until(func() -> bool: return counter.logic == null, 240)
	check(not howard.is_busy() and howard.high.warm > 60.0, "and there's a slice in it, and he could climb something (%.0f s)" % howard.high.warm)

	# Zora.
	CaseState.scrip = 30
	var table: FortuneTable = hub.get_node("Counters/FortuneTable") as FortuneTable
	check(FortuneTable.ready_again(), "the cards are fresh")
	await _reach_for(table.global_position, Vector3(14.6, 0.2, 44.5))
	await _tap("interact")
	check(CaseState.scrip == 25 and CaseState.luck in FortuneTable.CARDS and not FortuneTable.ready_again(), "five scrip, and a card (%s)" % CaseState.luck)
	await _tap("interact")
	check(CaseState.scrip == 25 and _was_said(said, ["zora_again"]), "and only the one")
	CaseState.luck = "wheel"
	CaseState.lose(6)
	CaseState.lose(6)
	check(CaseState.scrip == 31 and CaseState.luck.is_empty(), "the Wheel gives one back, once")
	CaseState.luck = "moon"
	CaseState.win(10, 5)
	CaseState.win(10, 5)
	check(CaseState.scrip == 31 + 13 + 10, "the Moon pays over, once")
	CaseState.luck = "tower"
	CaseState.win(5, 5)
	CaseState.win(10, 5)
	check(CaseState.scrip == 54 + 5 + 7 and CaseState.luck.is_empty(), "the Tower pays under, and getting a stake back doesn't use it up (%d)" % CaseState.scrip)

	# The rest of it.
	CaseState.scrip = 20
	howard.high.warm = 0.0
	var marrow: Node3D = hub.get_node("Counters/Marrow") as Node3D
	await _reach_for(marrow.global_position, Vector3(22.4, 0.2, 62.5))
	await _tap("interact")
	check(CaseState.scrip == 17 and howard.high.warm > 55.0 and CaseState.surge == "caffeinated", "it's coffee, for a dollar more")
	for look: String in ["Checkout", "Tunnels", "Shelves", "Screen", "Oven", "Flavors", "Pulp1", "Pulp2", "Pulp3", "Palm", "Jukebox", "Pie"]:
		check(LoreDB.has_loop((hub.get_node("Look" + look) as CloseLook).line), "he has something to say about the %s" % look.to_lower())
	check(get_tree().get_nodes_in_group(&"upstairs").size() >= 14, "somebody's home upstairs (%d windows)" % get_tree().get_nodes_in_group(&"upstairs").size())
	check(hub.find_children("*", "StoreFlag", true, false).size() >= 5 and get_tree().get_nodes_in_group(&"occluders").size() >= 20, "flags, and walls that hide what's behind them")

	# Pigeons.
	var coop: PigeonCoop = hub.get_node("PigeonCoop") as PigeonCoop
	await _stand(coop.global_position + Vector3(-0.6, 0.05, 2.4))
	var nods: Array[float] = []
	for i: int in 60:
		await _frames(1)
		nods.append((coop.birds[0].get_node("Head") as Node3D).position.z)
	check(coop.birds.size() == PigeonCoop.BIRDS and nods.max() - nods.min() > 0.01, "eleven of them, nodding")
	howard.look_at_point(coop.global_position + Vector3(-0.6, 1.1, 0.7))
	await _frames(3)
	await _tap("interact")
	await _frames(150)
	check(coop.eating > 0.0 and coop.birds.filter(func(b: Node3D) -> bool: return b.position.z > 0.9).size() >= 6, "a crust, and most of them come down for it")
	coop.startle()
	await _frames(90)
	check(coop.birds.all(func(b: Node3D) -> bool: return b.position.y > 1.6), "and all of them go up")
	await _frames(360)
	check(coop.birds.all(func(b: Node3D) -> bool: return b.position.y < 1.5), "and come back")

	# Children, and what isn't allowed near them.
	var packs: Array[Node] = get_tree().get_nodes_in_group(&"children")
	check(packs.size() == 3 and packs.all(func(p: Node) -> bool: return (p as KidPack).kids.size() in [2, 3]), "three lots of kids")
	for node: Node in packs:
		var pack: KidPack = node as KidPack
		check(get_tree().get_nodes_in_group(&"lookouts").all(func(g: Node) -> bool: return (g as Node3D).global_position.distance_to(pack.global_position) > 10.0), "%s aren't near anybody in a maroon jacket" % pack.name)
	var cone: KidPack = hub.get_node("Children/KidsCone") as KidPack
	var turned: float = cone.kids[0]._visual.global_rotation.y
	await _stand(cone.global_position + Vector3(0.4, 0.05, 2.4))
	await _frames(60)
	check(absf(angle_difference(turned, cone.kids[0]._visual.global_rotation.y)) < 0.01, "they've got their own business")
	howard._drawn = true
	await _frames(3)
	check(not howard._drawn and not howard.fire(), "the gun goes back in the coat")
	howard.draw_revolver()
	check(not howard._drawn, "and stays there")
	await _stand(Vector3(-6.0, 0.05, 53.0))
	howard.draw_revolver()
	howard.rounds = 6
	howard._fire_wait = 0.0
	check(not howard.children_about() and howard.fire(), "down the road he could")
	await _until(func() -> bool: return cone.hiding, 30)
	await _frames(200)
	check([cone, hub.get_node("Children/KidsLab")].all(func(p: Node) -> bool: return (p as KidPack).hiding and (p as KidPack).kids.all(func(k: StreetNPC) -> bool: return not k.visible)) and _was_said(said, ["kids_run"]), "and at the sound of it everybody on the street under twenty is indoors")
	cone._quiet = 0.05
	await _frames(8)
	check(not cone.hiding and cone.kids.all(func(k: StreetNPC) -> bool: return k.visible), "till it's been quiet a good while")
	CaseState.line_spoken.disconnect(note)


## Past both ends of Breaker Street, on foot: what shuts each way, what opens it, and that none of it costs anything from somewhere else.
func _part_outer_districts() -> void:
	var said: Array[String] = []
	var note: Callable = func(_who: String, text: String) -> void: said.append(text)
	CaseState.line_spoken.connect(note)
	var sectors: Dictionary[String, TownSector] = {}
	for node: Node in get_tree().get_nodes_in_group(&"sectors"):
		sectors[(node as TownSector).sector] = node as TownSector
	await _stand(Vector3(-31, 0.05, 1.9))
	await _frames(20)
	check(sectors.size() == 3 and sectors.values().all(func(s: TownSector) -> bool: return not s.visible), "from Coal Street, none of the three is drawn")

	# Mulberry Row.
	var horses: RoadBarrier = hub.get_node("Gates/MulberryBarrier") as RoadBarrier
	await _walk(Vector3(-7.0, 0.05, 53.5), Vector3(-1, 0, 0), 150)
	check(howard.global_position.x > -10.0 and sectors["mulberry"].visible and not sectors["river"].visible, "the sawhorses stop him, and he can see past them (%s)" % howard.global_position)
	howard.look_at_point(horses.global_position + Vector3.UP * 1.3)
	await _frames(3)
	await _tap("interact")
	check(_was_said(said, ["road_closed"]), "till further road")
	CaseState.mark("chat")
	await _frames(6)
	await _walk(Vector3(-7.0, 0.05, 53.5), Vector3(-1, 0, 0), 240)
	check(howard.global_position.x < -13.0, "after the boy at the lab, somebody has moved them (%s)" % howard.global_position)
	for look: Array in [["House1", 1.0], ["House414", 1.0], ["House6", 1.0], ["House2", -1.0], ["House3", -1.0], ["House5", -1.0], ["House7", -1.0]]:
		var door: CloseLook = hub.get_node("Look" + str(look[0])) as CloseLook
		await _stand(Vector3(door.global_position.x, 0.65, door.global_position.z + float(look[1]) * 1.0))
		howard.look_at_point(door.global_position)
		await _frames(3)
		check(howard.is_on_floor() and howard.in_reach() == door and LoreDB.has_loop(door.line), "from the porch he can see into %s" % door.line)
	# Up the steps from the street, on his own feet.
	await _walk(Vector3(-44, 0.2, 47.6), Vector3(0, 0, -1), 80)
	check(howard.global_position.y > 0.55 and howard.global_position.z < 45.2, "two steps up to 414 (%s)" % howard.global_position)
	CaseState.gear["bypass_pick"] = 1
	var vacant: PickedDoor = hub.get_node("VacantDoor") as PickedDoor
	await _reach_for(vacant.global_position + Vector3(0.92, 1.1, 0.08), vacant.global_position + Vector3(0.7, 0.05, 1.2))
	await _tap("interact")
	await _frames(150)
	await _walk(vacant.global_position + Vector3(0.52, 0.05, 1.0), Vector3(0, 0, -1), 110)
	check(vacant.lock.is_open and howard.global_position.z < 41.8, "the pick, and an empty front room (%s)" % howard.global_position)
	var cap: Node3D = hub.get_node("Favors/Hubcap") as Node3D
	await _reach_for(cap.global_position + Vector3.UP * 0.1, Vector3(-71.7, 0.2, 60.0))
	check(howard.in_reach() != null, "a hubcap on a porch rail, from the sidewalk")
	await _tap("interact")
	check(_was_said(said, ["found_hubcap"]) and CaseState.found.has("hubcap"), "with a key on it")
	var brick: StreetClutter = hub.get_node("Clutter/MulberryBrick2") as StreetClutter
	await _reach_for(brick.global_position + Vector3.UP * 0.03, brick.global_position + Vector3(0.4, 0.05, 0.8))
	await _tap("interact")
	check(howard.carrying >= 0 and howard.throw_it(), "and there are bricks to throw")

	# The Keystone.
	var arm: CrossingArm = hub.get_node("Gates/CrossingArm") as CrossingArm
	await _walk(Vector3(61.0, 0.05, 53.5), Vector3(1, 0, 0), 150)
	check(howard.global_position.x < 64.0, "the arm's down across the road (%s)" % howard.global_position)
	await _reach_for(arm.lock.global_position, Vector3(62.8, 0.05, 50.4))
	said.clear()
	await _tap("interact")
	check(_was_said(said, ["needs_prybar_arm"]), "and it wants leaning on")
	CaseState.gear["prybar"] = 1
	await _tap("interact")
	await _frames(150)
	await _walk(Vector3(61.0, 0.05, 53.5), Vector3(1, 0, 0), 200)
	check(arm.lock.is_open and howard.global_position.x > 66.0 and sectors["keystone"].visible, "the prybar has it up (%s)" % howard.global_position)
	var clerk: StreetNPC = hub.get_node("People/Clerk") as StreetNPC
	await _bother(clerk)
	check(CaseState.favor("hubcap") == CaseState.Favor.READY, "Dale's missing a key, and he's got it on him")
	await _bother(clerk)
	check(CaseState.favor("hubcap") == CaseState.Favor.DONE and CaseState.has_mod("bolt_cutters"), "and that's a pair of bolt cutters")

	# Over the river.
	var gate: PadlockedGate = hub.get_node("Gates/BridgeGate") as PadlockedGate
	await _walk(Vector3(97.0, 0.05, 53.5), Vector3(1, 0, 0), 120)
	check(howard.global_position.x < 99.6, "the bridge is chained (%s)" % howard.global_position)
	await _reach_for(gate.global_transform * Vector3(2.5, 1.1, 0), Vector3(98.4, 0.05, 54.4))
	await _tap("interact")
	await _frames(170)
	check(gate.open, "one snip")
	await _walk(Vector3(97.6, 0.05, 53.5), Vector3(1, 0, 0), 640)
	check(howard.global_position.x > 115.0 and absf(howard.global_position.y) < 0.1, "and he can walk out over it (%s)" % howard.global_position)
	check(sectors["river"].visible and not sectors["mulberry"].visible and sectors["river"]._hums.any(func(s: AudioStreamPlayer3D) -> bool: return s.playing), "it's loud, and the other end of town has gone dark")
	var yard: PadlockedGate = hub.get_node("Gates/YardGate") as PadlockedGate
	await _reach_for(yard.global_transform * Vector3(2.5, 1.1, 0), Vector3(128.5, 0.05, 54.2))
	await _tap("interact")
	await _frames(170)
	await _walk(Vector3(128.0, 0.05, 53.5), Vector3(1, 0, 0), 270)
	check(yard.open and howard.global_position.x > 138.0 and howard.global_position.y > 0.9, "through the yard and up onto the siding (%s)" % howard.global_position)
	for look: String in ["Truck", "Air", "Pumps", "River", "Plaque", "Boxcar", "Timetable", "Signal", "Vacant", "Deed"]:
		check(LoreDB.has_loop((hub.get_node("Look" + look) as CloseLook).line), "he has something to say about the %s" % look.to_lower())
	# In the water he's only put back where he was standing.
	var stood: Vector3 = Vector3(112, 0.05, 53.5)
	await _stand(stood)
	await _frames(40)
	howard.global_position = Vector3(113, -3.0, 70)
	await _until(func() -> bool: return howard.global_position.y > -0.5, 200)
	check(howard.global_position.distance_to(stood) < 1.5, "nobody drowns in it (%s)" % howard.global_position)

	# All of it stays open.
	var kept: Dictionary = JSON.parse_string(JSON.stringify(CaseState.to_save()))
	hub.queue_free()
	await _frames(3)
	CaseState.reset()
	CaseState.from_save(kept)
	_open(SceneTravel.SCENES["marrow_creek"])
	await _frames(20)
	check((hub.get_node("Gates/MulberryBarrier") as RoadBarrier).open and (hub.get_node("Gates/CrossingArm") as CrossingArm).lock.is_open and (hub.get_node("Gates/BridgeGate") as PadlockedGate).open and (hub.get_node("Gates/YardGate") as PadlockedGate).open, "and it's all open the next night")
	CaseState.line_spoken.disconnect(note)


## The ladder, the cards, the briefing and the numbers the ledgers turn on: that the game has the vault's, and does what they say.
func _part_syndicate() -> void:
	# The men on the street are the men in the note.
	var found: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"lookouts"):
		var man: StreetGoon = node as StreetGoon
		var entry: Dictionary = LoreDB.villain(man.character_id)
		check(not entry.is_empty() and int(entry["tier"]) == man.tier and int(entry["world"]) == 1, "%s is on the ladder, at tier %d" % [man.name, man.tier])
		found += 1
	check(found >= 6, "all of them (%d)" % found)
	for i: int in LoreDB.villains.size() - 1:
		check(int(LoreDB.villains[i]["rung"]) <= int(LoreDB.villains[i + 1]["rung"]), "the ladder goes up at %s" % LoreDB.villains[i]["id"])
	check(LoreDB.villain("nobody").is_empty() and LoreDB.territory_of(8).is_empty(), "and nobody is nobody")

	# Seven cards, one of them built, and it's the one on the wall.
	check(LoreDB.territories.size() == 7 and LoreDB.territories.filter(func(t: Dictionary) -> bool: return t["built"]).size() == 1, "seven towns, and one to walk about in")
	var first: Dictionary = LoreDB.territory_of(1)
	for key: String in ["boss", "alias", "trade", "habit"]:
		check(first[key] == LoreDB.territory[key], "both notes agree about his %s" % key)
	var card: TerritoryCard = TerritoryCard.play(hub, howard)
	await _frames(int(TerritoryCard.TYPES * 60.0) + 10)
	check(howard.is_busy() and card._sheet.typed >= 1.0 and not hub.hud.visible, "the card types itself out")
	check(LoreDB.all_lines("territory_1").any(func(l: Dictionary) -> bool: return l["text"] == card._words.text), "and he reads it to himself")
	await _until(func() -> bool: return card._lines.is_empty() and card._words.text.is_empty(), 1500)
	check(card._words.text.is_empty(), "to the end of it")
	await _tap("walk_away")
	await _frames(4)
	check(not howard.is_busy() and hub.hud.visible, "and goes away")

	# The job, at the top of the leads.
	hub.notepad.toggle()
	hub.notepad.turn_to(CaseNotepad.Page.LEADS)
	var job: Array[Dictionary] = hub.notepad.rows.filter(func(r: Dictionary) -> bool: return r["id"] == "job")
	check(job.size() == 1 and str(job[0]["note"]).contains(str(LoreDB.briefing["who"])) and str(job[0]["note"]).contains("Tuesdays"), "one job, one man, one hour, written down")
	hub.notepad.row = hub.notepad.rows.find(job[0])
	hub.notepad.pick()
	check(hub.notepad._note.text == job[0]["note"], "and he can read it back")
	CaseState.marks.append("world_1")
	hub.notepad.turn_to(CaseNotepad.Page.LEADS)
	check(not hub.notepad.rows.any(func(r: Dictionary) -> bool: return r["id"] == "job"), "until it's done")
	hub.notepad.toggle()

	# Each ledger turns where the vault says, and not a scrip before.
	var at: int = int(LoreDB.ledger("gluttony_at"))
	CaseState.honest_scrip_earned = 0
	CaseState.gambling_scrip_earned = at - 1
	check(not CaseState.feeds_gluttony(), "%d off the tables is a hobby" % (at - 1))
	CaseState.gambling_scrip_earned = at
	check(CaseState.feeds_gluttony(), "%d is a supplier" % at)
	CaseState.reset()
	check(CaseState.home_is().is_empty() and is_equal_approx(CaseState.family_loyalty, LoreDB.ledger("family_start")), "home starts in the middle")
	for step: Array in [[LoreDB.ledger("family_cold") - 0.1, "_cold"], [LoreDB.ledger("family_cold"), ""], [LoreDB.ledger("family_warm") - 0.1, ""], [LoreDB.ledger("family_warm"), "_warm"]]:
		CaseState.family_loyalty = step[0]
		check(CaseState.home_is() == step[1], "at %.1f, home is '%s'" % step)
	CaseState.precinct_heat = int(LoreDB.ledger("heat_most"))
	hub.peace.shots = 1
	hub.peace.ring()
	check(CaseState.precinct_heat == int(LoreDB.ledger("heat_most")), "and the Captain only gets so angry")


## The doctor's shelves and the painted walls. Everything is found by eye, from standing height, with E.
func _part_clinic() -> void:
	var looked: Array[String] = []
	var shelf: DoctorsBookshelf = hub.get_node("DoctorsBookshelf") as DoctorsBookshelf
	check(shelf.books.size() == 4, "four books that somebody reads")
	await _walk(Vector3(-31.75, 0.2, -6.4), Vector3(0, 0, -1), 170)
	check(howard.global_position.z < -9.0, "the door is on the latch (%s)" % howard.global_position)
	await _walk(Vector3(-31.1, 0.2, -10.0), Vector3(0, 0, -1), 100)
	check(howard.global_position.z < -12.0, "and the surgery is through the back (%s)" % howard.global_position)
	check(howard.surface_below() == "tile", "on tile")
	var things: Dictionary[String, CloseLook] = {}
	for line: String in shelf.books:
		things[line] = shelf.books[line]
	for node: Node in hub.get_node("Walls").get_children():
		if node is WallArt:
			things[(node as WallArt).line] = (node as WallArt).look
	things["look_plates"] = hub.find_children("LookPlates", "Area3D", true, false)[0] as CloseLook
	check(things.size() == 11, "eleven things worth a second look (%d)" % things.size())
	var said: Array[String] = []
	CaseState.line_spoken.connect(func(who: String, text: String) -> void:
		if who == "HOWARD":
			said.append(text))
	for line: String in things:
		var thing: CloseLook = things[line]
		thing.looked_at.connect(func(what: String) -> void: looked.append(what))
		var out: Vector3 = (thing.get_parent() as Node3D).global_basis.z if line != "look_plates" else Vector3.RIGHT
		var feet: Vector3 = thing.global_position + out * (1.35 if line != "look_plates" else 1.6)
		feet.y = 0.2 if line.begins_with("book") or line == "look_plates" else 0.05
		await _stand(feet)
		howard.look_at_point(thing.global_position)
		await _frames(3)
		check(howard.in_reach() == thing, "%s is under the dot from %s (%s)" % [line, howard.global_position, howard.in_reach()])
		said.clear()
		await _tap("interact")
		check(looked.has(line) and _was_said(said, [line]), "and Howard has something to say about it")


## People mind their own business, say the same four things, and one time in twenty say something else.
func _part_locals() -> void:
	var tags: Array[String] = []
	for node: Node in hub.get_node("People").get_children():
		if node is StreetNPC:
			check((node as StreetNPC)._glance_at(howard) <= StreetNPC.GLANCE and absf((node as StreetNPC)._visual.rotation.y) < 0.02, "%s is minding his own business" % node.name)
			tags.append((node as StreetNPC).tag())
			check(VoiceBox.of(get_tree(), (node as StreetNPC).tag()).get_parent() == node, "%s answers to %s" % [node.name, (node as StreetNPC).tag()])
	for who: String in ["REGULAR", "SMOKER", "COMMUTER", "SWEEPER", "SHOPPER", "CARETAKER"]:
		check(tags.has(who) and LoreDB.all_lines("local_" + who.to_lower()).size() >= 3, "%s is out, with a few things to say" % who)
	check(LoreDB.all_lines("rare_bother").size() >= 10, "%d odd things" % LoreDB.all_lines("rare_bother").size())
	var shopper: StreetNPC = hub.get_node("People/Shopper") as StreetNPC
	await _stand(shopper.global_position + Vector3(1.6, 0.05, 1.4))
	var facing: float = shopper._visual.global_rotation.y
	for i: int in 90:
		howard.global_position.x -= 0.03
		await _frames(1)
	check(absf(angle_difference(facing, shopper._visual.global_rotation.y)) < 0.02, "he walks past, and the window is still more interesting")

	var said: Array[String] = []
	CaseState.line_spoken.connect(func(who: String, text: String) -> void:
		if who == "SHOPPER":
			said.append(text))
	StreetNPC.luck = func() -> float: return 0.5
	await _bother(shopper)
	check(_was_said(said, ["local_shopper"]), "bothered, he says something dull")
	check(absf(angle_difference(facing, shopper._visual.global_rotation.y)) > 0.3 or shopper._attending > 0.0, "and looks round, since he was asked")
	said.clear()
	StreetNPC.luck = func() -> float: return 0.049
	await _bother(shopper)
	check(_was_said(said, ["rare_bother"]), "one time in twenty it's something else (%s)" % str(said))
	said.clear()
	await _bother(shopper)
	check(_was_said(said, ["local_shopper"]) and not _was_said(said, ["rare_bother"]), "and the next time it's hinges again")
	StreetNPC.luck = func() -> float: return 0.05
	await _bother(shopper)
	said.clear()
	await _bother(shopper)
	check(not _was_said(said, ["rare_bother"]), "a twentieth is a twentieth")
	await _frames(430)
	check(absf(angle_difference(facing, shopper._visual.global_rotation.y)) < 0.1, "and he goes back to the glass")
	var odd: int = 0
	for i: int in 40000:
		odd += 1 if randf() < StreetNPC.RARE else 0
	check(absf(odd / 40000.0 - 0.05) < 0.006, "on real dice too (%.3f)" % (odd / 40000.0))

	# Nobody jokes over business.
	StreetNPC.luck = func() -> float: return 0.0
	await _speak("Stan")
	check(CaseState.favor("snowblower") == CaseState.Favor.ASKED, "a favor gets asked, whatever the dice say")
	await _speak("Stan")
	CaseState.deliver("snowblower")
	await _speak("Stan")
	check(CaseState.favor("snowblower") == CaseState.Favor.DONE, "and paid")
	StreetNPC.luck = randf


func _bother(who: StreetNPC) -> void:
	await _stand(who.global_position + Vector3(0.75, 0.05, 0.75))
	howard.look_at_point(who.global_position + Vector3.UP * 1.35)
	await _frames(3)
	await _tap("interact")
	await _frames(3)


## Three blows and he's down. Four times down, or three and a half minutes stuck, and somebody rings.
func _part_hints() -> void:
	var guide: HintGuide = hub.guide
	var phone: Payphone = hub.get_node("Payphone") as Payphone
	await _frames(5)
	check(not guide.lit and not phone.ringing and guide.objective() == "tape_bus" or guide.objective().begins_with("tape_"), "nobody rings at the start (%s)" % guide.objective())
	await _tap("hint")
	check(CaseState.circled == Vector3.INF, "H does nothing until then")

	var goon: StreetGoon = hub.get_node("People/Lookout") as StreetGoon
	CaseState.scrip = 33
	CaseState.evolve("revolver")
	await _stand(Vector3(-2.6, 0.05, -8.4))
	goon._lose_patience()
	await _until(func() -> bool: return CaseState.knockouts == 1, 900)
	check(CaseState.knockouts == 1, "three good shoves put him on the ground")
	await _until(func() -> bool: return not howard.is_busy(), 300)
	check(howard.global_position.distance_to(MarrowCreekHub.BESIDE_CAR) < 0.5 and howard.is_on_floor(), "and he wakes up by his car (%s)" % howard.global_position)
	check(CaseState.scrip == 33 and CaseState.gear["revolver"] == 2 and not howard.is_busy(), "with everything he had")
	check(not goon.is_angry(), "and nobody follows him there")
	await _until(func() -> bool: return hub.hud._dark.color.a <= 0.01, 200)
	check(hub.hud._dark.color.a <= 0.01, "the lights come back up")

	CaseState.knockouts = 3
	await _frames(5)
	check(not guide.lit, "three isn't enough for anybody to notice")
	CaseState.knockouts = 4
	await _frames(5)
	check(guide.lit and phone.ringing and phone._reach.enabled, "four is: the payphone rings")
	await _frames(90)
	check(phone._light.light_energy > 0.2 and hub.hud._matchbook.modulate.a > 0.5, "with a light in the hood, and a matchbook in the corner (%.2f, %.2f)" % [phone._light.light_energy, hub.hud._matchbook.modulate.a])
	var said: Array[String] = []
	CaseState.line_spoken.connect(func(who: String, text: String) -> void:
		if who == "OPERATOR":
			said.append(text))
	var stuck_on: String = guide.objective()
	await _stand(phone.global_position + Vector3(0, 0.05, -1.2))
	howard.look_at_point(phone.global_position + Vector3.UP * 1.3)
	await _frames(3)
	check(howard.in_reach() != null, "it can be reached")
	await _tap("interact")
	check(_was_said(said, ["hint_" + stuck_on]), "the operator knows about %s" % stuck_on)
	check(not guide.lit and not phone.ringing and not phone._reach.enabled, "and rings off")
	check(CaseState.circled.distance_to(guide.where(stuck_on)) < 0.01, "and it's pencilled on the map (%s)" % CaseState.circled)
	await _tap("map")
	await _frames(60)
	check(Rect2(Vector2.ZERO, RegionMap.Sheet.CHECK).has_point(RegionMap.Sheet.on_check(CaseState.circled)), "on the paper, and not off the edge of it")
	await _tap("map")
	await _frames(30)

	# Getting nowhere.
	guide.stall_seconds = HintGuide.STALL - 1.0
	await _frames(30)
	check(not guide.lit, "three and a half minutes, and not before")
	CaseState.set_favor("snowblower", CaseState.Favor.ASKED)
	await _frames(3)
	check(guide.stall_seconds < 1.0 and CaseState.circled == Vector3.INF, "getting somewhere starts the clock again, and rubs out the pencil")
	guide.stall_seconds = HintGuide.STALL - 0.5
	await _frames(60)
	check(guide.lit, "then she rings")
	said.clear()
	await _tap("hint")
	check(_was_said(said, ["hint_snowblower_asked"]) and not guide.lit, "H answers from anywhere, about the thing in hand")

	# Every hint there is has words, and somewhere to point.
	var all: Array[String] = ["trunk"]
	for id: String in FavorBook.PAY:
		if LoreDB.favors[id]["zone"] != "marrow_creek":
			continue
		all.append(id + "_ready")
		if id != "riddles":
			all.append(id + "_asked")
	for i: int in range(1, 4):
		all.append("riddle_%d" % i)
	for entry: Dictionary in LoreDB.level_tapes("street"):
		all.append(entry["id"])
	for id: String in all:
		var spot: Vector3 = guide.where(id)
		check(LoreDB.has_loop("hint_" + id) and spot != Vector3.INF and Rect2(Vector2.ZERO, RegionMap.Sheet.CHECK).has_point(RegionMap.Sheet.on_check(spot, RegionMap.Sheet.middle_for(spot))), "%s has a hint and a place" % id)
	CaseState.favors.clear()
	for entry: Dictionary in LoreDB.level_tapes("street"):
		CaseState.tapes.append(entry["id"])
	CaseState.gloves = true
	guide.stall_seconds = 500.0
	await _frames(3)
	check(guide.objective().is_empty() and not guide.lit, "with nothing left to do, nobody rings")


## His arm is on the end of the gun.
func _part_arm() -> void:
	check(not howard._hand.visible and not howard._lamp_hand.visible, "his hands are in his pockets")
	var arm: FirstPersonArm = howard._arm
	check(arm.is_there() and arm.get_parent() == howard._hand and howard._held.get_parent() == howard._hand, "the arm and the gun move as one")
	howard.draw_revolver()
	await _frames(6)
	var halfway: Vector3 = howard._hand.position
	check(howard._hand.visible and halfway.y < Howard.GUN_AT.y - 0.03, "it comes up from below (%.2f)" % halfway.y)
	await _frames(30)
	check(howard._hand.position.distance_to(Howard.GUN_AT) < 0.03, "to where he holds it")
	var glove: Vector3 = howard._hand.global_transform.affine_inverse() * (arm.skeleton.global_transform * arm.skeleton.get_bone_global_pose(arm.skeleton.find_bone("R_middle1_035")).origin)
	check(glove.length() < 0.08, "the glove is on the grip (%.3f m off)" % glove.length())
	var elbow: Vector3 = howard._hand.global_transform.affine_inverse() * (arm.skeleton.global_transform * arm.skeleton.get_bone_global_pose(arm.skeleton.find_bone("R_elbow_025")).origin)
	check(elbow.x > 0.04 and elbow.z > 0.15 and elbow.y < 0.0, "and the sleeve goes back to his right shoulder (%s)" % elbow)
	check(arm.has_node("Cuff"), "with some shirt showing")
	var parts: Array[Node] = howard._hand.find_children("*", "MeshInstance3D", true, false)
	var close: bool = parts.size() > 3
	for node: Node in parts:
		var part: MeshInstance3D = node as MeshInstance3D
		if part == howard._flare:
			continue
		close = close and part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i: int in part.mesh.get_surface_count():
			var skin: BaseMaterial3D = part.get_active_material(i) as BaseMaterial3D
			close = close and skin != null and skin.use_z_clip_scale and skin.use_fov_override
	check(close, "none of it throws a shadow or goes through a wall (%d parts)" % parts.size())
	var low: float = INF
	var high: float = -INF
	for i: int in 300:
		await _frames(1)
		low = minf(low, howard._hand.position.y)
		high = maxf(high, howard._hand.position.y)
	check(high - low > 0.003 and high - low < 0.02, "standing still, he breathes (%.4f m)" % (high - low))
	howard.fire()
	await _frames(4)
	check(howard._hand.rotation.x > 0.05, "the kick goes up the arm (%.2f)" % howard._hand.rotation.x)
	await _frames(40)
	await _tap("draw_revolver")
	await _frames(40)
	check(not howard._hand.visible, "and it goes away again")
	await _tap("lamp")
	await _frames(40)
	check(howard._lamp_hand.visible and howard._lamp_held.get_parent() == howard._lamp_hand, "the lamp has a hand on it too")
	await _tap("lamp")
	await _frames(40)
	check(not howard._lamp_hand.visible, "until it's off")


func _forget_saves() -> void:
	var folder: DirAccess = DirAccess.open("user://")
	for ending: String in ["", ".bak", ".new"]:
		if FileAccess.file_exists(SaveManager.path + ending):
			folder.remove(SaveManager.path + ending)


## Puts a scene up the way SceneTravel would, with this node as the top of the tree.
func _put_up(path: String) -> void:
	if is_instance_valid(place):
		place.queue_free()
	await _frames(3)
	_open(path)
	await _frames(20)


## Everything he has done is there in the morning, and nothing he has taken is.
func _part_save() -> void:
	SceneTravel.put_up = _put_up
	check(not SaveManager.has_save() and not SaveManager.load_case(), "there is nothing to begin with")
	SaveManager.automatic = true
	var pages: Array[int] = [0]
	SaveManager.saved.connect(func() -> void: pages[0] += 1)
	await _stand(Vector3(12.9, 0.2, -6.3))
	howard.look_at_point((hub.get_node("Tapes/TapeBus") as Node3D).global_position)
	await _frames(3)
	await _tap("interact")
	await _frames(3)
	check(CaseState.tapes == ["tape_bus"] and pages[0] == 1 and SaveManager.has_save(), "a tape saves itself (%d)" % pages[0])
	check(hub.hud._notebook.visible, "and he writes it down in the corner")
	await _frames(110)
	check(not hub.hud._notebook.visible, "for a second and a half")
	await _speak("Luther")
	await _frames(3)
	check(pages[0] >= 2, "a favor does too")
	var written: int = pages[0]
	CaseState.scrip = 200
	await _at_the_bench()
	await _tap("interact")
	await _buy("speedloader")
	await _frames(3)
	await _tap("walk_away")
	check(pages[0] > written, "and so does anything off the bench")

	# A long night, by hand.
	CaseState.evolve("revolver")
	CaseState.gloves = true
	CaseState.decoys = 2
	CaseState.knockouts = 3
	CaseState.riddle = 2
	CaseState.set_favor("riddles", CaseState.Favor.ASKED)
	CaseState.deliver("drop")
	CaseState.learn_move("kick")
	CaseState.think_once("barrel")
	CaseState.weather = "sleet"
	var gate: PadlockedGate = hub.get_node("BreakerGate") as PadlockedGate
	gate.take_shot(2, Vector3.FORWARD)
	(hub.get_node("StockroomDoor") as BreakableDoor).take_kick(Vector3(0, 0, 1), 7.0)
	await _stand(Vector3(-24.6, 0.2, -7.0))
	howard.look_at_point((hub.get_node("Scrip/Scrip2") as Node3D).global_position)
	await _frames(3)
	await _tap("interact")
	await _until(func() -> bool: return is_instance_valid(hub.cutscene), 300)
	await _tap("walk_away")
	await _stand(Vector3(3.0, 0.1, 1.0))
	howard.rotation.y = 0.7
	await _frames(40)
	await _tap("pause")
	hub.menu.save_button.pressed.emit()
	check(hub.menu.save_button.text == "Saved", "Save Case says so")
	await _tap("pause")
	var before: Dictionary = CaseState.to_save()
	var purse: int = CaseState.scrip

	CaseState.reset()
	check(CaseState.tapes.is_empty() and CaseState.gear["revolver"] == 1, "wiped")
	check(SaveManager.load_case(), "read back")
	before.erase("gus_hunger")
	for key: String in before:
		check(JSON.stringify(CaseState.to_save()[key]) == JSON.stringify(before[key]), "%s, word for word" % key)
	check(CaseState.scrip == purse and typeof(CaseState.scrip) == TYPE_INT and CaseState.gear["revolver"] == 2 and CaseState.has_mod("speedloader") and CaseState.gloves and CaseState.decoys == 2 and CaseState.knockouts == 3, "his things")
	check(CaseState.favor("manifest") == CaseState.Favor.ASKED and CaseState.riddle == 2 and CaseState.found.has("drop") and CaseState.moves.has("kick") and CaseState.weather == "sleet", "and what he has promised, and the weather")

	await _tap("pause")
	hub.menu.load_button.pressed.emit()
	await _frames(40)
	check(not get_tree().paused and not hub.menu.visible, "Load Last Save puts the street back up")
	check(Vector2(howard.global_position.x - 3.0, howard.global_position.z - 1.0).length() < 0.4 and absf(angle_difference(howard.rotation.y, 0.7)) < 0.05, "with him where he stood (%s)" % howard.global_position)
	check(not hub.has_node("Tapes/TapeBus") and hub.has_node("Tapes/TapeLamp"), "the tape he took isn't there twice")
	check(not hub.has_node("Scrip/Scrip2") and hub.has_node("Scrip/Scrip1"), "nor the scrip")
	check(not hub.has_node("StockroomDoor"), "the door is still in pieces")
	gate = hub.get_node("BreakerGate") as PadlockedGate
	check(gate.open and absf(gate.rotation_degrees.y - 90.0) > 40.0, "and the gate still open (%.0f)" % gate.rotation_degrees.y)
	check(howard._held != null and PropLoader.bounds_of(howard._held).size.z > 0.2, "with the right gun in his hand")
	CaseState.think_once("barrel")
	check(CaseState._thoughts_had.count("barrel") == 1, "and he doesn't think the same thing twice")

	# Bad luck.
	SaveManager.save_case()
	var file: FileAccess = FileAccess.open(SaveManager.path, FileAccess.WRITE)
	file.store_string("{ half a sa")
	file.close()
	CaseState.reset()
	check(SaveManager.load_case() and CaseState.scrip == purse, "a torn page, and the one before it does")
	CaseState.from_save({"scrip": 4.0})
	check(CaseState.scrip == 4 and CaseState.gear["revolver"] == 2, "a save that has never heard of something leaves it alone")

	await _tap("pause")
	hub.menu.new_button.pressed.emit()
	check(CaseState.gloves, "New Case asks first")
	hub.menu.new_button.pressed.emit()
	await _frames(40)
	check(not CaseState.gloves and CaseState.tapes.is_empty() and hub.has_node("Tapes/TapeBus") and hub.has_node("StockroomDoor"), "then it's Tuesday again")
	SaveManager.automatic = false
	SceneTravel.put_up = Callable()


## Lets whoever is talking finish, by hurrying them. Stops when Howard has something to choose, or it's over.
func _hear_them_out() -> void:
	for i: int in 60:
		if not hub.director.is_talking() or not _box().rows.is_empty():
			return
		await _tap("interact")
		await _frames(4)


func _box() -> ConversationBox:
	return hub.director._box


func _say_it(words: String) -> void:
	var at: int = -1
	for i: int in _box().rows.size():
		if _box().rows[i].text.contains(words):
			at = i
	check(at >= 0, "he can say '%s'" % words)
	await _tap("choice_%d" % (at + 1))
	await _frames(2)


## Talking, reading and ringing.
func _part_detective_kit() -> void:
	hub.queue_free()
	await _frames(3)
	await _fresh(false)
	var said: Array[String] = []
	CaseState.line_spoken.connect(func(_who: String, text: String) -> void: said.append(text))
	# Every tree hangs together, and every need is something that can be known.
	for person: String in LoreDB.talks:
		var beats: Dictionary = LoreDB.talks[person]["beats"]
		for id: String in beats:
			var beat: Dictionary = beats[id]
			var ends: Array = [beat.get("next", ""), beat.get("then", "")]
			for reply: Dictionary in beat.get("replies", []):
				ends.append(reply.get("to", ""))
			check(ends.all(func(to: String) -> bool: return to.is_empty() or beats.has(to)), "%s: %s leads somewhere" % [person, id])
	for person: String in LoreDB.evidence:
		for question: Dictionary in LoreDB.evidence[person]:
			for need: String in question["needs"]:
				check(not CaseState.knows(need), "%s %s waits for %s" % [person, question["id"], need])

	# Luther, all the way through, then his favor, as if it were one thing.
	await _speak("Luther")
	check(hub.director.is_talking() and howard.is_busy(), "E starts a conversation")
	check(said.has("Luther Gaines, Route 17. Thirty-one years, and I write down every mile in golf pencil, because ink freezes."), "with the vault's own words")
	check(_box().rows.is_empty(), "and he's let finish")
	await _hear_them_out()
	check(_box().rows.size() == 4 and CaseState.memories.has("luther_miles"), "then there are four things to say")
	await _say_it("You drove the Kowalski girl")
	await _hear_them_out()
	await _say_it("One. She's eleven")
	check(CaseState.memories.has("luther_daughter"), "he remembers what he's told")
	await _hear_them_out()
	check(CaseState.items.has("thermos"), "and hands over his coffee")
	check(_box().rows.size() == 3, "what's been said is off the list (%d)" % _box().rows.size())
	await _tap("walk_away")
	check(not hub.director.is_talking() and not howard.is_busy() and said.has("Bench is for passengers."), "Space walks away, from anybody")
	check(CaseState.favor("manifest") == CaseState.Favor.NONE, "and nobody asks a man's back for a favor")
	await _speak("Luther")
	check(said.has("Still here, Detective. So is the arithmetic."), "he picks up where they were")
	await _hear_them_out()
	await _say_it("That's what I needed")
	await _hear_them_out()
	await _say_it("If I find her")
	await _hear_them_out()
	await _frames(60)
	check(not hub.director.is_talking() and CaseState.favor("manifest") == CaseState.Favor.ASKED, "and at the end of it there's one more thing")
	await _frames(500)
	var before: int = said.size()
	StreetNPC.luck = func() -> float: return 1.0
	await _speak("Luther")
	check(not hub.director.is_talking() and said.size() > before, "after that it's small talk")

	# What he knows opens what he can ask.
	CaseState.collect_tape("tape_bus")
	await _frames(5)
	await _speak("Wes")
	await _hear_them_out()
	check(_box().rows.size() == 4, "Wes has a conversation too")
	await _say_it("cameras go dark")
	await _hear_them_out()
	check(CaseState.clues.has("wes_drive"), "and Howard writes something down")
	await _say_it("Get something hot")
	await _hear_them_out()
	await _frames(60)
	await _frames(300)
	await _speak("Wes")
	check(hub.director.is_talking() and _box().rows.size() == 1, "a tape on the bus gives him one more question")
	await _say_it("bus barn")
	await _hear_them_out()
	await _frames(10)
	check(CaseState.items.has("mitten") and not hub.director.is_talking(), "and a mitten to look after")
	await _speak("Luther")
	check(hub.director.is_talking(), "which Luther would want to know about")
	await _hear_them_out()
	await _say_it("came out of a ditch")
	await _hear_them_out()
	check(CaseState.clues.has("luther_mitten"), "he does")
	await _tap("walk_away")
	await _speak("Devin")
	await _hear_them_out()
	await _say_it("burgundy coupe")
	await _hear_them_out()
	await _frames(5)
	check(CaseState.clues.has("harlan_devin") and CaseState.stage_of("harlan") == 1 and CaseState.stage_of("hutch") == 0, "being short with Devin gets one name, and not two")
	var door: VoiceThroughDoor = hub.get_node("PubDoor") as VoiceThroughDoor
	await _stand(door.global_position + Vector3(0, -1.25, -1.2))
	howard.look_at_point(door.global_position)
	await _frames(3)
	await _tap("interact")
	check(hub.director.talking_to == "maeve", "somebody's behind the pub door")
	await _hear_them_out()
	await _say_it("Not since New Jersey")
	await _tap("walk_away")

	# The pad.
	CaseState.collect_tape("tape_rexall")
	await _frames(400)
	hub.hud.stop_lines()
	await _tap("notepad")
	await _frames(15)
	var pad: CaseNotepad = hub.notepad
	check(pad.opened and pad.visible and howard.is_busy() and pad.page == CaseNotepad.Page.TAPES, "N opens the pad, at the tapes")
	check(pad.rows.size() == 19 and pad.rows.filter(func(row: Dictionary) -> bool: return not str(row["id"]).is_empty()).size() == 2, "eighteen places, and two of them filled")
	check(pad.rows[pad.row]["id"] == "tape_rexall", "it starts on one he has (%s)" % pad.rows[pad.row]["id"])
	said.clear()
	await _tap("interact")
	await _frames(20)
	check(pad._deck.is_running() and hub.hud.playing == "tape_rexall" and said.has(LoreDB.tape("tape_rexall")["lines"][0]["text"]), "E plays it, from the first line")
	var turned: float = pad._deck.spin
	await _frames(30)
	check(pad._deck.spin > turned + 0.5, "and the reels go round")
	await _until(func() -> bool: return hub.hud.playing.is_empty(), 1500)
	check(said.size() == (LoreDB.tape("tape_rexall")["lines"] as Array).size() and not pad._deck.is_running(), "to the last, and then it stops (%d lines)" % said.size())
	await _tap("interact")
	await _frames(10)
	await _tap("interact")
	await _frames(20)
	check(hub.hud.playing.is_empty(), "or he stops it")
	await _tap("choice_2")
	check(pad.page == CaseNotepad.Page.PEOPLE and pad.rows.any(func(row: Dictionary) -> bool: return str(row["title"]).contains("ACTIVE SUSPECT")), "2 is people, with a name on the board")
	check(pad.rows.any(func(row: Dictionary) -> bool: return row["id"] == "luther_gaines") and not pad.rows.any(func(row: Dictionary) -> bool: return row["id"] == "jess_oconnell"), "and nobody he hasn't met")
	await _tap("move_right")
	check(pad.page == CaseNotepad.Page.LEADS and pad.rows.any(func(row: Dictionary) -> bool: return row["id"] == "wes_drive") and pad.rows.any(func(row: Dictionary) -> bool: return row["id"] == "Last Run Manifest"), "then leads, and what he owes")
	await _tap("choice_4")
	var things: Array = pad.rows.map(func(row: Dictionary) -> String: return row["id"])
	check(things.has("token") and things.has("medal") and things.has("mitten") and things.has("thermos") and not things.has("die"), "then his pockets (%s)" % ", ".join(PackedStringArray(things)))
	said.clear()
	await _tap("move_back")
	await _tap("interact")
	check(said.size() == 1 and said[0] == pad.rows[pad.row]["note"], "and what he thinks of each")
	await _tap("notepad")
	await _frames(5)
	check(not pad.visible and not howard.is_busy(), "N puts it away")

	# The phone.
	var phone: FlipPhone = hub.phone
	hub.hud.stop_lines()
	phone._shut()
	CaseState.calls.clear()
	phone._quiet = 0.1
	await _until(func() -> bool: return phone.mode == FlipPhone.Mode.RINGING, 120)
	check(phone.mode == FlipPhone.Mode.RINGING and phone.call_id == "canberra", "New Jersey rings")
	said.clear()
	await _tap("phone")
	await _frames(20)
	check(phone.mode == FlipPhone.Mode.CALL and not howard.is_busy(), "C answers, and he can walk while he talks")
	await _until(func() -> bool: return phone.mode == FlipPhone.Mode.SHUT, 6000)
	check(said.has("Wrong. It's Canberra, and you have not.") and said.size() == 15, "all of it, word for word (%d)" % said.size())
	check(CaseState.calls["canberra"] == "taken" and CaseState.met.has("maya"), "and that's a call he took")
	phone._quiet = 0.1
	await _until(func() -> bool: return phone.mode == FlipPhone.Mode.RINGING, 120)
	check(phone.call_id == "ledger", "two tapes, and Miles has noticed something")
	await _until(func() -> bool: return phone.mode == FlipPhone.Mode.SHUT, 1300)
	check(CaseState.calls["ledger"] == "missed", "a call can be missed")
	await _tap("phone")
	check(phone.mode == FlipPhone.Mode.MENU and phone.missed(1), "C opens the phone, with a mark by his name")
	said.clear()
	await _tap("choice_2")
	await _frames(20)
	check(CaseState.calls["ledger"] == "taken" and said.has(LoreDB.all_lines("call_ledger")[0]["text"]), "2 rings him back, and it keeps")
	await _tap("phone")
	await _frames(20)
	check(phone.mode == FlipPhone.Mode.SHUT and not hub.hud.has_lines(), "C hangs up")
	for contact: int in 3:
		await _tap("phone")
		said.clear()
		await _tap("choice_%d" % (contact + 1))
		await _frames(20)
		check(phone.mode == FlipPhone.Mode.CALL and said.size() >= 1, "%s picks up" % FlipPhone.NAMES[contact])
		await _tap("phone")
		await _frames(20)
	check(not howard._drawn, "and the 1 key was the phone's")
	StreetNPC.luck = randf


## Four kinds of night, and what each one does.
func _part_weather() -> void:
	var rig: EnvironmentRig = hub.rig
	check(rig.weather == EnvironmentRig.Weather.FOG and EnvironmentRig.KINDS.size() == 4 and EnvironmentRig.NAMES.size() == 4, "it starts in the fog")
	# How far a step carries, by ear.
	var steps: Array[float] = []
	var ear: Callable = func(_at: Vector3, radius: float) -> void: steps.append(radius)
	CaseState.noise_made.connect(ear)
	await _walk(Vector3(-28, 0.05, 0), Vector3(1, 0, 0), 120)
	var still: float = steps.max()
	var env: Environment = rig.environment
	var mist: float = env.volumetric_fog_density
	var wind: float = hub.wind.volume_db
	rig.set_weather(EnvironmentRig.Weather.SLEET)
	await _frames(4)
	check(absf(env.volumetric_fog_density - mist) < 0.0005, "it doesn't jump")
	var last: float = EnvironmentRig.value("damp")
	var smooth: bool = true
	for i: int in int(EnvironmentRig.TURNS_IN * 60.0) + 10:
		await _frames(1)
		var now: float = EnvironmentRig.value("damp")
		smooth = smooth and now >= last - 0.0001 and now - last < 0.01
		last = now
	check(smooth and is_equal_approx(last, 0.9), "it comes in over nine seconds")
	steps.clear()
	await _walk(Vector3(-28, 0.05, 0), Vector3(1, 0, 0), 120)
	check(absf(steps.max() / still - 0.65) < 0.02, "needles cover a third of every footstep (%.1f m, from %.1f)" % [steps.max(), still])
	check(hub.wind.volume_db > wind + 4.0 and hub.needles.volume_db > -30.0, "the wind gets up (%.0f dB, from %.0f)" % [hub.wind.volume_db, wind])
	check(CaseState.weather == "sleet", "and the save knows")
	var air: WeatherAir = rig._air
	check(air.falls[EnvironmentRig.Weather.SLEET].emitting and not air.falls[EnvironmentRig.Weather.FOG].emitting, "it's sleet that's falling")
	check(Vector2(air.falls[1].global_position.x - howard.global_position.x, air.falls[1].global_position.z - howard.global_position.z).length() < 10.0, "on him")

	# A lookout who would have heard that on a still night.
	var goon: StreetGoon = hub.get_node("People/Lookout") as StreetGoon
	await _until(func() -> bool: return goon.state == StreetGoon.State.IDLE, 600)
	var off: float = still * 0.8
	CaseState.make_noise(goon.global_position + Vector3(0, 0, -off), still * EnvironmentRig.value("steps"))
	check(goon.state == StreetGoon.State.IDLE, "a step at %.1f m gets by him" % off)
	CaseState.make_noise(goon.global_position + Vector3(0, 0, -off), still)
	check(goon.state == StreetGoon.State.SUSPICIOUS, "and on a still night it wouldn't")
	CaseState.noise_made.disconnect(ear)

	rig.set_weather(EnvironmentRig.Weather.THAW, true)
	var road: ShaderMaterial = PBRMaterialLibrary.wet("asphalt", 0.76)
	check(float(road.get_shader_parameter("more_puddles")) > 0.3 and is_equal_approx(road.get_shader_parameter("dampness"), 1.0), "a thaw is all puddles")
	await _frames(5)
	var eave: EavesDrip = hub.get_node("Eaves/Rexall") as EavesDrip
	var running: float = eave.amount_ratio
	rig.set_weather(EnvironmentRig.Weather.FLURRY, true)
	await _frames(5)
	check(running > eave.amount_ratio * 3.0, "and the eaves run (%.2f, and %.2f in the cold)" % [running, eave.amount_ratio])
	var moon: DirectionalLight3D = hub.get_node("Moon") as DirectionalLight3D
	check(moon.light_color.b - moon.light_color.r > 0.35 and moon.light_energy > 0.45 and float(road.get_shader_parameter("dust")) > 0.5, "the ridge brings blue light and new snow")

	# The menu, and the valley's own mind.
	await _tap("pause")
	check(hub.menu.weather_choice.item_count == 5 and hub.menu.weather_choice.selected == 0, "the menu leaves it to the valley")
	hub.menu.weather_choice.item_selected.emit(2)
	check(rig.weather == EnvironmentRig.Weather.SLEET and rig.pinned, "or picks one")
	await _tap("pause")
	rig._age = EnvironmentRig.LASTS + 1.0
	await _frames(3)
	check(rig.weather == EnvironmentRig.Weather.SLEET, "which stays")
	rig.pinned = false
	await _frames(3)
	check(rig.weather == EnvironmentRig.Weather.THAW, "and left alone it moves on")
	var before: GraphicsSettings.Preset = GraphicsSettings.preset
	var share: Array[float] = []
	for preset: GraphicsSettings.Preset in [GraphicsSettings.Preset.LOW, GraphicsSettings.Preset.MEDIUM, GraphicsSettings.Preset.HIGH]:
		GraphicsSettings.preset = preset
		GraphicsSettings.apply(env)
		share.append(air.falls[1].amount_ratio)
	check(share[0] < share[1] and share[1] < share[2], "less of it on Low (%s)" % str(share))
	GraphicsSettings.preset = GraphicsSettings.Preset.LOW
	rig.set_weather(EnvironmentRig.Weather.SLEET, true)
	check(is_equal_approx(env.fog_density, 0.022 * 1.35), "and plain fog has the weather in it too")
	GraphicsSettings.preset = before
	GraphicsSettings.apply(env)
	rig.set_weather(EnvironmentRig.Weather.FOG, true)


func _part_table() -> void:
	# On paper first. A thousand hands, followed honestly.
	var paper: ShellGameLogic = ShellGameLogic.new(7)
	var honest: bool = true
	var seen: Array[int] = [0, 0, 0]
	for i: int in 1000:
		paper.tier = i % 3
		var moves: Array[Dictionary] = paper.deal(2)
		var feints: int = 0
		for move: Dictionary in moves:
			honest = honest and move["a"] != move["b"]
			if move["feint"]:
				feints += 1
			else:
				paper.swap(move["a"], move["b"])
		honest = honest and feints == ShellGameLogic.TIERS[i % 3]["feints"] and moves.size() - feints == ShellGameLogic.TIERS[i % 3]["swaps"]
		var sorted: Array[int] = paper.places.duplicate()
		sorted.sort()
		honest = honest and sorted == [0, 1, 2]
		seen[paper.places[paper.pea_cup]] += 1
		honest = honest and paper.pick(paper.pea_cup) == 4
	check(honest, "three cups in three places, and the right one pays double")
	check(seen.min() > 250, "no favorite spot %s" % str(seen))
	check(ShellGameLogic.new(1).pick(9) == 0, "a wrong cup pays nothing")

	var game: ShellGame = hub.shell_game
	CaseState.scrip = 6
	await _stand(game.global_position + Vector3(0, 0.05, -1.05))
	howard.look_at_point(game.global_position + Vector3.UP * 0.95)
	await _frames(3)
	await _tap("interact")
	check(game.phase == ShellGame.Phase.WAGER and howard.is_busy(), "E sits him down")
	await _frames(80)
	check(get_viewport().get_camera_3d() != howard.camera() and get_viewport().get_camera_3d().global_position.distance_to(game.table_view().origin) < 0.02, "the camera swoops to the table")
	for i: int in 9:
		await _tap("move_right")
	check(game.stake == 5, "the first table stops at five (%d)" % game.stake)
	await _tap("interact")
	check(CaseState.scrip == 1, "the wager is on the drum")
	await _until(func() -> bool: return game.phase == ShellGame.Phase.PICK, 900)
	var spot: int = game.logic.places[game.logic.pea_cup]
	check(absf(game._cups[game.logic.pea_cup].position.x - (spot - 1) * ShellGame.SPREAD) < 0.001, "the cups on the table are where the paper says")
	await _tap("choice_%d" % (spot + 1))
	check(CaseState.scrip == 11, "and the right one pays 2x (%d)" % CaseState.scrip)
	await _until(func() -> bool: return game.phase == ShellGame.Phase.WAGER, 400)
	await _tap("interact")
	await _frames(10)
	await _tap("walk_away")
	var left_with: int = CaseState.scrip
	await _frames(100)
	check(not howard.is_busy() and get_viewport().get_camera_3d() == howard.camera(), "he can walk away in the middle")
	check(left_with == 6 and CaseState.scrip == 6 and game.phase == ShellGame.Phase.AWAY, "and what was on the drum stays there")
	CaseState.scrip = 0
	await _tap("interact")
	check(CaseState.scrip == 2, "nobody is stuck at nothing")
	await _tap("walk_away")
	await _frames(90)


## The rules on paper, then the brass itself.
func _part_dice() -> void:
	for hand: Array in [[[4, 5, 6], 100], [[6, 4, 5], 100], [[1, 2, 3], -1], [[3, 1, 2], -1], [[6, 6, 6], 26], [[1, 1, 1], 21], [[2, 2, 5], 5], [[5, 2, 5], 2], [[1, 4, 4], 1], [[1, 2, 5], 0], [[2, 3, 4], 0]]:
		var dice: Array[int] = []
		dice.assign(hand[0])
		check(BrassDiceLogic.worth(dice) == hand[1], "%s is worth %d (%d)" % [dice, hand[1], BrassDiceLogic.worth(dice)])
	check(BrassDiceLogic.settle(100, 26) == BrassDiceLogic.Result.WIN and BrassDiceLogic.settle(21, 6) == BrassDiceLogic.Result.WIN and BrassDiceLogic.settle(3, 5) == BrassDiceLogic.Result.LOSE and BrassDiceLogic.settle(3, -1) == BrassDiceLogic.Result.WIN, "the better throw takes it")
	check(BrassDiceLogic.pays(15, BrassDiceLogic.Result.WIN, false) == 30 and BrassDiceLogic.pays(15, BrassDiceLogic.Result.TIE, false) == 15 and BrassDiceLogic.pays(15, BrassDiceLogic.Result.TIE, true) == 30 and BrassDiceLogic.pays(15, BrassDiceLogic.Result.LOSE, true) == 0, "double, back, double if he knows, or gone")
	for i: int in 6:
		check(int(BrassDiceLogic.read(Basis(Quaternion(BrassDiceLogic.FACES[i], Vector3.UP) if i != 5 else Quaternion(Vector3.RIGHT, PI))).x) == i + 1, "%d on top reads %d" % [i + 1, i + 1])

	var game: BrassDice = hub.dice
	CaseState.scrip = 4
	await _stand(game.global_transform * Vector3(0, 0.05, 1.35))
	howard.look_at_point(game.global_position + Vector3.UP * 0.75)
	await _frames(3)
	await _tap("interact")
	check(game.phase == BrassDice.Phase.AWAY and not howard.is_busy(), "five to sit down")
	CaseState.scrip = 40
	await _tap("interact")
	check(game.phase == BrassDice.Phase.WAGER and howard.is_busy(), "E sits him down")
	await _frames(80)
	check(get_viewport().get_camera_3d().global_position.distance_to(game.table_view().origin) < 0.02, "the camera swoops to the crate")
	await _tap("move_right")
	check(game.stake() == 15, "five, fifteen")
	await _tap("move_right")
	check(game.stake() == 30, "or thirty")
	await _tap("move_left")
	await _tap("move_left")
	# A fair number of throws, each one real.
	var seen: Dictionary[int, bool] = {}
	var flat: bool = true
	for throw: int in 12:
		await game._tumble(1.0 if throw % 2 == 0 else -1.0)
		for die: RigidBody3D in game._dice:
			var face: Vector2 = BrassDiceLogic.read(game.global_basis.inverse() * die.global_basis)
			var spot: Vector3 = game.global_transform.affine_inverse() * die.global_position
			seen[int(face.x)] = true
			flat = flat and face.y >= BrassDice.FLAT and spot.y > BrassDice.TOP and absf(spot.x) < 0.42 and absf(spot.z) < 0.42
	check(flat, "every die comes to rest flat, on the crate")
	check(seen.size() == 6, "and all six faces turn up in thirty-six")
	var purse: int = CaseState.scrip
	await _tap("interact")
	check(CaseState.scrip == purse - 5 and game.phase == BrassDice.Phase.ROLL, "five on the crate")
	var ends: Array[int] = []
	await _until(func() -> bool:
		if game.phase == BrassDice.Phase.PAY and ends.is_empty():
			ends.append(CaseState.scrip - purse)
		return not ends.is_empty(), 6000)
	check(not ends.is_empty() and ends[0] in [-5, 0, 5], "and it is settled one way or another (%s)" % str(ends))
	await _until(func() -> bool: return game.phase == BrassDice.Phase.WAGER, 300)
	purse = CaseState.scrip
	await _tap("interact")
	await _frames(20)
	await _tap("walk_away")
	await _frames(100)
	check(not howard.is_busy() and CaseState.scrip == purse - 5 and game.phase == BrassDice.Phase.AWAY, "he can walk away, and leave it")


func _offer(model: String) -> int:
	for i: int in MachinistBench.OFFERS.size():
		if MachinistBench.OFFERS[i]["model"] == model:
			return i
	return -1


## Opens the right tray, moves down to the piece, and presses E.
func _buy(model: String, bench: MachinistBench = null) -> void:
	var panel: WorkbenchPanel = (bench if bench != null else hub.bench).panel
	var at: int = _offer(model)
	await _tap("choice_%d" % (int(MachinistBench.OFFERS[at]["tab"]) + 1))
	for i: int in 4:
		if panel.chosen != at:
			await _tap("move_back")
	check(panel.chosen == at, "%s is on the bench" % model)
	await _tap("interact")


func _part_bench() -> void:
	check(CaseState.gear["revolver"] == 1 and CaseState.gear["lamp"] == 1, "he starts with the gun and a pocket lamp")
	howard.draw_revolver()
	check(howard.fire(), "and the gun works")
	await _frames(2)
	check(howard._muzzle.light_energy > 0.5, "with a flash (%.1f)" % howard._muzzle.light_energy)
	var kicked: float = howard._recoil.y
	await _frames(3)
	kicked = maxf(kicked, howard._recoil.y)
	check(kicked > 0.08, "and a kick (%.2f)" % kicked)
	await _frames(60)
	check(howard._recoil.length() < 0.01 and is_zero_approx(howard._muzzle.light_energy), "that settles")
	check(MachinistBench.OFFERS.size() >= 8 and MachinistBench.TABS.size() == 5, "five trays, %d pieces" % MachinistBench.OFFERS.size())
	await _at_the_bench()
	CaseState.scrip = 10
	await _tap("interact")
	check(howard.is_busy() and hub.bench.panel.visible, "the bench opens")
	await _buy("revolver_v2")
	check(CaseState.gear["revolver"] == 1 and CaseState.scrip == 10, "ten isn't enough")
	CaseState.scrip = 200
	await _buy("revolver_v3")
	await _buy("lamp_v2")
	await _buy("uv_ballast")
	await _buy("copper_coil")
	await _buy("breaching_sole")
	await _buy("grip_liners")
	check(CaseState.scrip == 200, "nothing for a gun, a lamp, a boot or gloves he hasn't got")
	await _buy("revolver_v2")
	check(CaseState.gear["revolver"] == 2 and CaseState.scrip == 170, "thirty buys the V2")
	await _frames(5)
	check(is_instance_valid(hub.cutscene) and howard.is_busy() and not hub.bench.panel.visible, "and plays its cutscene")
	await _tap("walk_away")
	await _frames(4)
	check(not is_instance_valid(hub.cutscene) and not howard.is_busy() and CaseState.gear["revolver"] == 2, "Space skips it and changes nothing")
	await _tap("interact")
	await _buy("revolver_v2")
	check(CaseState.scrip == 170, "it can't be bought twice")
	await _buy("revolver_v3")
	check(CaseState.gear["revolver"] == 3 and CaseState.scrip == 125, "then forty-five buys the V3")
	await _frames(5)
	await _tap("walk_away")
	await _frames(4)
	var loud: Array[float] = []
	var ear: Callable = func(_at: Vector3, radius: float) -> void: loud.append(radius)
	CaseState.noise_made.connect(ear)
	await _frames(40)
	loud.clear()
	howard.fire()
	CaseState.noise_made.disconnect(ear)
	check(loud.size() == 1 and loud[0] <= 3.5, "and nobody across the street hears it")

	await _at_the_bench()
	await _tap("interact")
	await _buy("speedloader")
	check(CaseState.has_mod("speedloader") and CaseState.scrip == 110 and hub.bench.panel.visible, "the small work is done while he waits")
	await _buy("decoy_token")
	check(CaseState.decoys == 3 and CaseState.scrip == 100, "three tokens for ten")
	await _buy("decoy_token")
	check(CaseState.scrip == 100, "and no more until he's thrown one")
	await _tap("walk_away")
	check(not howard.is_busy() and not hub.bench.panel.visible, "Space walks away")
	howard.rounds = 1
	await _tap("reload")
	await _frames(55)
	check(howard.rounds == Howard.ROUNDS, "six rounds in under a second")

	var lamp: Pickup = hub.get_node("ArcLamp") as Pickup
	await _stand(lamp.global_position + Vector3(0, -0.95, 1.3))
	howard.look_at_point(lamp.global_position)
	await _frames(3)
	await _tap("interact")
	check(CaseState.gear["lamp"] == 2, "the arc lamp is found, not bought")
	await _until(func() -> bool: return not is_instance_valid(hub.cutscene) and not howard.is_busy(), 700)
	check(not howard.is_busy(), "left alone, its cutscene ends by itself")
	await _tap("lamp")
	check(howard.lamp_reads_ink(), "and it reads ink")
	await _at_the_bench()
	await _tap("interact")
	await _buy("uv_ballast")
	check(howard.ink_cone() > 0.8 and howard._lamp.spot_angle > 40.0 and CaseState.scrip == 80, "the wide ballast widens it")
	await _buy("lamp_v2")
	check(CaseState.gear["arc_flash"] == 1 and CaseState.scrip == 60, "twenty fits the capacitor")
	await _frames(5)
	await _tap("walk_away")
	await _frames(4)
	var street_lamp: StreetLamp = hub.get_node("Lamps/StreetLamp3") as StreetLamp
	await _stand(Vector3(8.5, 0.1, 1.0))
	howard.look_at_point(street_lamp.flash_point())
	await _tap("arc_flash")
	check(is_zero_approx(street_lamp._light.light_energy), "the flash puts a street lamp out")
	await _frames(80)
	check(not howard.arc_flash(), "and takes a while to come back")
	CaseState.evolve("copper_coil")
	await _frames(70)
	check(howard.arc_flash(), "but not so long with the coil")
	await _frames(1000)
	check(street_lamp._light.light_energy > 1.0, "and the lamp comes back")


## Everybody asks, waits, gets what they asked for, and pays, once.
func _part_favors() -> void:
	check(LoreDB.favors.size() == FavorBook.PAY.size() and LoreDB.favors.size() >= 9, "nine favors in the vault or more, and a price for each")
	for id: String in FavorBook.PAY:
		check(LoreDB.favors.has(id), "%s has its words" % id)
	# Stan and Denny, in the order anybody would do it. Denny can be the one who takes it.
	await _speak("Stan")
	check(CaseState.favor("snowblower") == CaseState.Favor.ASKED and FavorBook.margin().size() == 1, "Stan asks, and it goes in the margin")
	await _speak("Stan")
	check(CaseState.favor("snowblower") == CaseState.Favor.ASKED, "asking again changes nothing")
	await _pick_up("Carburetor", Vector3(-1.1, -0.95, 0.2))
	check(CaseState.favor("snowblower") == CaseState.Favor.READY, "the carburetor is found")
	var purse: int = CaseState.scrip
	check(CaseState.price_of(30) == 30, "no favors at the bench yet")
	await _speak("Denny")
	check(CaseState.favor("snowblower") == CaseState.Favor.DONE and CaseState.scrip == purse + FavorBook.PAY["snowblower"], "and paid for")
	check(CaseState.price_of(30) == 25, "and Stan has had a word downstairs")
	await _speak("Stan")
	check(CaseState.scrip == purse + FavorBook.PAY["snowblower"], "once")

	# Luther's was found before he asked.
	await _pick_up("Clipboard", Vector3(0.2, 0.03, 1.0))
	check(CaseState.favor("manifest") == CaseState.Favor.NONE and CaseState.found.has("manifest"), "a thing can be found first")
	await _speak("Luther")
	check(CaseState.favor("manifest") == CaseState.Favor.READY, "and then it's already in his pocket")
	await _speak("Luther")
	check(CaseState.favor("manifest") == CaseState.Favor.DONE, "Luther has his sheet back")

	await _speak("Devin")
	await _pick_up("GreaseTrap", Vector3(1.2, 0.05, 0.0))
	check(CaseState.favor("drop") == CaseState.Favor.READY and hub.has_node("Favors/GreaseTrap"), "the trap is emptied, and stays where it is")
	await _speak("Devin")
	check(CaseState.favor("drop") == CaseState.Favor.DONE, "Devin has a tip about the dice")

	await _speak("Wes")
	var wes: StreetStreamer = hub.get_node("People/Wes") as StreetStreamer
	check(not wes.set_up, "Wes doesn't vanish while he's being looked at")
	await _stand(Vector3(14.0, 0.1, 2.0))
	howard.look_at_point(howard.eye_position() + Vector3(0.2, 0, 1))
	await _until(func() -> bool: return wes.set_up, 120)
	check(wes.set_up and wes.global_position.distance_to(wes.film_spot) < 0.1, "he goes and sets up")
	CaseState.spectacle.emit(Vector3(31, 0, -5), "lamp")
	check(CaseState.favor("live") == CaseState.Favor.ASKED, "what isn't in the frame doesn't count")
	CaseState.gear["lamp"] = 2
	CaseState.gear["arc_flash"] = 1
	var lamp: StreetLamp = hub.get_node("Lamps/StreetLamp2") as StreetLamp
	await _stand(Vector3(-8.5, 0.1, -1.5))
	howard.look_at_point(lamp.flash_point())
	await _tap("arc_flash")
	check(CaseState.favor("live") == CaseState.Favor.READY, "a lamp going out is live enough")
	await _speak("Wes")
	check(CaseState.has_mod("battery"), "and he hands over a battery")
	await _frames(330)
	check(howard._flashes > 1.9, "so the lamp holds two")

	# Three riddles.
	await _speak("Watcher")
	check(CaseState.riddle == 1 and FavorBook.margin().size() == 1, "the watcher has a riddle")
	var spots: Dictionary[String, Vector3] = {"StashUnderpass": Vector3(1.1, 0.0, 0.1), "StashBank": Vector3(0.2, 0.0, 1.1), "StashHopper": Vector3(-1.1, 0.0, 0.0)}
	await _pick_up("StashHopper", spots["StashHopper"])
	check(CaseState.riddle == 1, "the third place gives nothing to somebody on the first")
	var count: int = 0
	for label: String in spots:
		count += 1
		await _pick_up(label, spots[label])
		check(CaseState.riddle == mini(count + 1, 3), "%s, and on to the next (%d)" % [label, CaseState.riddle])
	check(CaseState.favor("riddles") == CaseState.Favor.READY, "that's all three")
	await _speak("Watcher")
	check(CaseState.favor("riddles") == CaseState.Favor.DONE and CaseState.has_mod("loupe"), "and the loupe is his")
	await _until(func() -> bool: return is_instance_valid(hub.cutscene), 700)
	check(is_instance_valid(hub.cutscene), "with a look at it")
	await _tap("walk_away")


func _speak(who: String) -> void:
	var person: Node3D = place.get_node("People/" + who) as Node3D
	var side: Vector3 = {"Stan": Vector3(-0.9, 0, -0.9), "Denny": Vector3(0.9, 0, -0.9), "Luther": Vector3(0.9, 0, -0.5), "Devin": Vector3(0, 0, -1.2), "Wes": Vector3(0.6, 0, -1.0), "Watcher": Vector3(0, 0, -1.2),
		"Nana": Vector3(1.0, 0, -0.4), "Sawyer": Vector3(0.6, 0, 1.0), "Ham": Vector3(0.9, 0, 0.5)}[who]
	if who == "Wes" and (person as StreetStreamer).set_up:
		side = Vector3(0.9, 0, 0.9)
	await _stand(person.global_position + side + Vector3.UP * 0.05)
	howard.look_at_point(person.global_position + Vector3.UP * 1.35)
	await _frames(3)
	check(howard.in_reach() != null, "%s is in reach" % who)
	await _tap("interact")


func _pick_up(label: String, from: Vector3) -> void:
	var thing: Node3D = place.get_node("Favors/" + label) as Node3D
	var spot: Vector3 = thing.global_position
	var feet: Vector3 = spot + from
	if label.begins_with("Stash"):
		feet.y = 0.2
	await _stand(feet)
	howard.look_at_point(spot + Vector3.UP * (0.3 if label == "GreaseTrap" else 0.04))
	await _frames(3)
	await _tap("interact")
	await _frames(3)


func _at_the_bench() -> void:
	await _stand(hub.bench.global_position + Vector3(0, 0.05, 1.3))
	howard.look_at_point(hub.bench.global_position + Vector3.UP * 1.05)
	await _frames(3)


## Everything that has been dropped in is found, wired and the right size.
func _part_art() -> void:
	for pair: Array in [["rusty_metal_04_diff_1k.jpg", "albedo"], ["rough_plaster_03_nor_gl_1k.jpg", "normal"], ["Asphalt012_1K-JPG_NormalDX.jpg", "skip"], ["Asphalt012_1K-JPG_Roughness.jpg", "roughness"],
			["Metal032_1K-JPG_Metalness.png", "metal"], ["Bricks_Color.png", "albedo"], ["barrel_arm_1k.jpg", "arm"], ["notes.jpg", ""]]:
		check(PBRMaterialLibrary.kind_of_map(pair[0]) == pair[1], "%s is %s (%s)" % [pair[0], pair[1], PBRMaterialLibrary.kind_of_map(pair[0])])
	for slot: String in PBRMaterialLibrary.SLOTS:
		if not PBRMaterialLibrary.has_textures(slot):
			continue
		var maps: Dictionary = PBRMaterialLibrary.maps_for(slot)
		check(maps.has("normal") and (maps.has("roughness") or maps.has("arm")), "%s has its normals and roughness" % slot)
		for kind: String in maps:
			check(maps[kind] is StreamedTexture2D, "%s %s goes through the streaming budget (%s)" % [slot, kind, (maps[kind] as Object).get_class()])
	if not EnvironmentRig.find_skies().is_empty():
		var sky: PanoramaSkyMaterial = hub.rig.environment.sky.sky_material as PanoramaSkyMaterial
		check(sky != null and sky.panorama != null and sky.panorama.get_width() >= 1024, "the .hdr is the sky")
	for slot: String in AssetManifest.PROP_SLOTS:
		# The arms are two and a half meters of somebody else's units, and FirstPersonArm sizes them.
		if slot == "howard_arm" or AssetManifest.find_model(AssetManifest.PROPS, slot).is_empty():
			continue
		var holder: Node3D = Node3D.new()
		hub.add_child(holder)
		var prop: Node3D = PropLoader.spawn(slot, holder, StandIns.nothing)
		var box: AABB = AABB()
		var first: bool = true
		for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
			var part: MeshInstance3D = node as MeshInstance3D
			var bounds: AABB = part.global_transform * part.get_aabb()
			box = bounds if first else box.merge(bounds)
			first = false
		check(not first and box.size.length() > 0.05 and box.size.length() < 12.0, "%s loads at a sane size (%s)" % [slot, box.size])
		var held: bool = slot.begins_with("revolver") and box.has_point(Vector3.ZERO) and box.position.z < -0.15
		check(held or absf(box.position.y) < 0.02 or box.get_center().length() < 0.02, "%s stands on its origin (%s)" % [slot, box.position])
		holder.queue_free()

	# Everything with a line in FITS is in the scene at the size it says, and stands on something.
	var sizes: Dictionary[String, Array] = {"sedan_howard": [4.9, 5.2, 1.3, 1.7], "sedan": [4.6, 5.0, 1.3, 1.9], "sedan_b": [4.6, 5.0, 1.3, 1.7], "dumpster": [1.6, 1.9, 1.2, 1.5], "payphone": [0.3, 0.7, 1.6, 1.9],
		"machinist_bench": [1.7, 2.1, 1.2, 1.7], "lathe": [1.7, 2.1, 0.9, 1.6], "pine": [4.0, 8.0, 6.5, 7.5], "brazier": [0.4, 0.8, 0.5, 0.6], "snowblower": [0.7, 1.4, 0.9, 1.1], "cassette": [0.14, 0.16, 0.015, 0.05],
		"radio": [0.3, 0.38, 0.15, 0.3], "cinderblock": [0.38, 0.42, 0.18, 0.22]}
	for slot: String in sizes:
		var bench: Node3D = Node3D.new()
		hub.add_child(bench)
		var model: Node3D = PropLoader.spawn(slot, bench, StandIns.nothing)
		var bounds: AABB = PropLoader.bounds_of(model)
		var want: Array = sizes[slot]
		check(bounds.size.x >= want[0] and bounds.size.x <= want[1] and bounds.size.y >= want[2] and bounds.size.y <= want[3], "%s is the size of one (%s)" % [slot, bounds.size.snappedf(0.01)])
		check(absf(bounds.position.y) < 0.005 and absf(bounds.get_center().x) < 0.3 and absf(bounds.get_center().z) < 0.3, "%s stands flat, over its mark (%s)" % [slot, bounds.position.snappedf(0.001)])
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var part: MeshInstance3D = node as MeshInstance3D
			for i: int in part.mesh.get_surface_count():
				var skin: BaseMaterial3D = part.get_active_material(i) as BaseMaterial3D
				if skin != null and skin.albedo_texture != null:
					# One that Godot had to mix from two pictures stays inside the .glb.
					check(skin.albedo_texture is StreamedTexture2D or skin.albedo_texture.resource_path.contains("::"), "%s goes through the streaming budget" % slot)
		bench.queue_free()


func _part_menus() -> void:
	await _tap("map")
	await _frames(60)
	check(hub.map.opened and hub.map.visible and howard.is_busy(), "M unfolds the map")
	check(LoreDB.regions.size() == 4 and LoreDB.regions.all(func(r: Dictionary) -> bool: return RegionMap.SPOTS.has(r["id"])), "with all four places on it")
	await _tap("map")
	await _frames(30)
	check(not hub.map.visible and not howard.is_busy(), "and folds it away")
	await _tap("pause")
	check(hub.menu.visible and get_tree().paused, "Esc pauses")
	var env: Environment = hub.rig.environment
	var before: GraphicsSettings.Preset = GraphicsSettings.preset
	GraphicsSettings.preset = GraphicsSettings.Preset.LOW
	GraphicsSettings.apply(env)
	check(not env.volumetric_fog_enabled and not env.ssao_enabled and not env.ssr_enabled, "Low drops the dear things")
	GraphicsSettings.preset = GraphicsSettings.Preset.HIGH
	GraphicsSettings.apply(env)
	check(env.volumetric_fog_enabled and env.ssao_enabled and env.ssr_enabled and get_viewport().msaa_3d == Viewport.MSAA_2X, "High has them all")
	check(env.tonemap_mode == Environment.TONE_MAPPER_AGX and env.glow_enabled, "AgX and glow")
	GraphicsSettings.preset = before
	GraphicsSettings.apply(env)
	await _tap("pause")
	check(not hub.menu.visible and not get_tree().paused, "and Esc again goes back")
	check(LoreDB.character("wes_trimble")["status"] == "canon" and LoreDB.characters.size() >= 17, "the cast came over from the vault")
	check(LoreDB.suspects.size() == 4 and LoreDB.pocket_items.size() == 3 and LoreDB.tapes.size() == 18, "and the suspects, the pockets and the tapes")
	check(absf(LoreDB.height_of("howard_roarke") - 1.85) < 0.01, "Howard is six foot one")
	for npc: Node in hub.get_node("People").get_children():
		if npc is StreetNPC and not (npc as StreetNPC).loop.is_empty():
			check(LoreDB.has_loop((npc as StreetNPC).loop), "%s has something to say" % npc.name)


# ------------------------------------------------------------------- out at the creek
## Shut until there's a reason, then there and back, with everything he had.
func _part_travel() -> void:
	SceneTravel.put_up = _put_up
	SaveManager.automatic = true
	check(not SceneTravel.can_go("new_marrow_creek") and SceneTravel.can_go("marrow_creek"), "nowhere to drive to yet")
	await _tap("map")
	await _frames(40)
	await _tap("choice_2")
	await _frames(20)
	check(CaseState.zone == "marrow_creek" and hub.map.opened, "the map knows it")
	await _tap("map")
	await _frames(30)
	var said: Array[String] = []
	CaseState.line_spoken.connect(func(_who: String, text: String) -> void: said.append(text))
	var door: Node3D = hub.get_node("WaysOut/CarDoor") as Node3D
	await _stand(door.global_position + Vector3(0, -0.95, -0.9))
	howard.look_at_point(door.global_position)
	await _frames(3)
	await _tap("interact")
	check(not hub.map.opened and _was_said(said, ["car_shut"]), "and so does he, at the car")
	CaseState.tapes.append("tape_bus")
	check(not CaseState.road_is_open(), "one tape isn't a reason")
	CaseState.set_favor("snowblower", CaseState.Favor.DONE)
	check(CaseState.road_is_open(), "a favor is")
	CaseState.set_favor("snowblower", CaseState.Favor.ASKED)
	CaseState.tapes.append("tape_lamp")
	check(CaseState.road_is_open(), "and so are two tapes")
	CaseState.scrip = 77
	CaseState.evolve("revolver")
	CaseState.gloves = true
	var gate: PadlockedGate = hub.get_node("BreakerGate") as PadlockedGate
	gate.take_shot(2, Vector3.FORWARD)
	await _stand(door.global_position + Vector3(0, -0.95, -0.9))
	howard.look_at_point(door.global_position)
	await _frames(3)
	await _tap("interact")
	await _frames(40)
	check(hub.map.opened, "the car door opens the map")
	await _tap("choice_2")
	await _until(func() -> bool: return camp != null and is_instance_valid(camp), 200)
	await _frames(40)
	check(CaseState.zone == "new_marrow_creek" and camp != null, "and he drives out to the creek")
	check(howard.global_position.distance_to(camp.beside_car()) < 0.6 and howard.is_on_floor() and not howard.is_busy(), "and gets out beside the car (%s)" % howard.global_position)
	check(CaseState.scrip == 77 and CaseState.gear["revolver"] == 2 and CaseState.tapes.size() == 2 and CaseState.favor("snowblower") == CaseState.Favor.ASKED, "with all of it")
	await _stand(Vector3(-14.0, 0.1, 0.0))
	await _frames(60)
	SaveManager.save_case()
	CaseState.reset()
	check(SaveManager.load_case() and CaseState.zone == "new_marrow_creek" and CaseState.scrip == 77, "a save made out there")
	SceneTravel.arrive(get_tree())
	await _frames(40)
	check(camp != null and absf(howard.global_position.x + 14.0) < 0.5, "is picked up out there (%s)" % howard.global_position)
	# Back, by clicking on the paper.
	await _tap("map")
	await _frames(40)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = camp.map._root.get_global_transform() * (RegionMap.SPOTS["marrow_creek"] - RegionMap.PAPER * 0.5)
	check(camp.map._place_under(click.position) == "marrow_creek", "Coal Street is under the pointer")
	get_viewport().push_input(click, true)
	await _until(func() -> bool: return hub != null and is_instance_valid(hub), 200)
	await _frames(40)
	check(CaseState.zone == "marrow_creek" and hub != null, "a click drives him home")
	check(howard.global_position.distance_to(hub.beside_car()) < 0.6, "to his own car (%s)" % howard.global_position)
	check((hub.get_node("BreakerGate") as PadlockedGate).open and CaseState.gloves, "and the gate he shot is still open")
	# The menu's way.
	CaseState.reset()
	await _tap("pause")
	hub.menu.travel_button.pressed.emit()
	await _until(func() -> bool: return camp != null and is_instance_valid(camp), 200)
	await _frames(20)
	check(camp != null and CaseState.road_is_open(), "the menu's playtest row drives there at once")
	SaveManager.automatic = false
	SceneTravel.put_up = Callable()


## On his own feet: the road, the bridge, the boxcar, the creek bed and back out, the ladder, the wire.
func _part_camp_walk() -> void:
	await _walk(Vector3(-10.0, 0.1, 0.0), Vector3(1, 0, 0), 100)
	check(howard.global_position.x > -6.0 and howard.is_on_floor(), "the road is a road (%s)" % howard.global_position)
	howard.look_at_point(howard.eye_position() + Vector3(1, 0, 0))
	await _stand(Vector3(8.2, 0.1, 0.0))
	await _hold_toward(Vector3(1, 0, 0), func() -> bool: return howard.global_position.x > 23.2, 700)
	check(howard.global_position.x > 23.0 and howard.global_position.y > -0.2, "the bridge goes all the way over (%s)" % howard.global_position)
	await _stand(Vector3(24.6, 0.1, -7.0))
	await _hold_toward(Vector3(1, 0, 0), func() -> bool: return howard.global_position.x > 28.4, 400)
	check(howard.global_position.x > 28.0 and howard.global_position.y > 0.9, "two steps up, and he's in the boxcar (%s)" % howard.global_position)
	await _hold_toward(Vector3(-1, 0, 0), func() -> bool: return howard.global_position.x < 25.2, 400)
	check(howard.global_position.x < 25.4 and howard.global_position.y < 0.3, "and out again")
	for side: float in [-1.0, 1.0]:
		var middle: float = CampLayout.creek_x(6.0)
		await _stand(Vector3(middle, CampLayout.BED + 0.15, 6.0))
		await _hold_toward(Vector3(side, 0, 0), func() -> bool: return absf(howard.global_position.x - middle) > 6.0, 500)
		check(howard.global_position.y > -0.5, "he can climb out of the creek, %s (%s)" % ["east" if side > 0.0 else "west", howard.global_position])
	await _stand(Vector3(CampLayout.creek_x(4.5) - 5.2, 0.15, 4.5))
	await _hold_toward(Vector3(0.45, 0, -1), func() -> bool: return howard.global_position.z < 0.5, 400)
	check(howard.global_position.z < 1.0 and howard.global_position.y < -0.5, "and get under the bridge (%s)" % howard.global_position)

	var line: PineLine = camp.get_node("PineLine") as PineLine
	check(not CaseState.gloves, "no gloves")
	await _stand(line.perches[0].spot() * Vector3(1, 0, 1) + Vector3(0, 0.1, 0.45))
	howard.look_at_point(howard.eye_position() + Vector3(0, 0, -1))
	await _frames(3)
	await _tap("interact")
	check(howard.climbing != null, "a ladder is a ladder")
	Input.action_press("move_forward")
	await _until(func() -> bool: return howard.high.perch != null, 900)
	Input.action_release("move_forward")
	check(howard.high.perch == line.perches[0], "up the big pine (%s)" % howard.global_position)
	await _frames(30)
	await _follow(line.perches[1], line.perches[1].spot() - line.perches[0].spot())
	check(howard.high.perch == line.perches[1], "along the wire, over the water (%s)" % howard.global_position)
	var tape: Pickup = camp.get_node("Tapes/TapePine") as Pickup
	howard.look_at_point(tape.global_position)
	await _frames(4)
	check(howard.in_reach() != null, "and the tape is where he can reach it")
	await _tap("interact")
	await _frames(3)
	check(CaseState.tapes.has("tape_vans"), "and it's his")
	howard.look_at_point(howard.eye_position() + Vector3(0, 0, -1))
	await _tap("interact")
	await _until(func() -> bool: return howard.climbing != null, 90)
	Input.action_press("move_back")
	await _until(func() -> bool: return howard.climbing == null and howard.is_on_floor(), 900)
	Input.action_release("move_back")
	check(howard.global_position.y < 0.6, "and down the other tree (%s)" % howard.global_position)
	check(camp.nav.is_ready(), "the crew can find their way about")


func _part_camp_tapes() -> void:
	# Any reason to go anywhere has gone home for the night: this is about reaching them.
	get_tree().call_group(&"lookouts", &"set_physics_process", false)
	var ids: Array[String] = []
	for entry: Dictionary in LoreDB.level_tapes("depot"):
		ids.append(entry["id"])
	check(ids.size() == 6 and camp.get_node("Tapes").get_child_count() == 6, "six in the vault, six at the creek")
	for node: Node in camp.get_node("Tapes").get_children():
		check(ids.has((node as Pickup).tape_id), "%s is one of 07 to 12" % node.name)
	for entry: Dictionary in LoreDB.level_tapes("street"):
		CaseState.tapes.append(entry["id"])
	var gate: PadlockedGate = camp.get_node("RailGate") as PadlockedGate
	await _stand(Vector3(29.0, 1.0, -8.0))
	howard.look_at_point((camp.get_node("Tapes/TapeBoxcar") as Node3D).global_position)
	await _frames(3)
	check(howard.in_reach() == null, "the locked end is locked")
	gate.take_shot(1, Vector3.FORWARD)
	check(not gate.open, "and the gun as issued doesn't argue with it")
	gate.take_shot(2, Vector3(0, 0, -1))
	await _frames(60)
	check(gate.open, "the V2 does")
	await _hold_toward(Vector3(0, 0, -1), func() -> bool: return howard.global_position.z < -12.4, 300)
	check(howard.global_position.z < -12.0, "and he can walk in (%s)" % howard.global_position)
	var stands: Dictionary[String, Vector3] = {"TapeBoxcar": Vector3(29.2, 1.0, -12.7), "TapeRadio": Vector3(-4.7, 0.2, -12.0), "TapeTable": Vector3(-2.3, 0.1, 8.2),
		"TapeBridge": Vector3(CampLayout.creek_x(0.35) - 3.0, -0.75, 1.4), "TapePallets": Vector3(26.1, 0.1, 9.5), "TapePine": CampLayout.SEATS[1][0] + Vector3(0, 8.05, 0.62)}
	var count: int = 0
	for label: String in stands:
		var tape: Pickup = camp.get_node("Tapes/" + label) as Pickup
		await _stand(stands[label])
		await _frames(40)
		howard.look_at_point(tape.global_position)
		await _frames(3)
		check(howard.in_reach() != null, "%s is in reach from %s" % [label, howard.global_position])
		await _tap("interact")
		await _frames(3)
		count += 1
		check(CaseState.tapes_from("depot") == count, "%s picked up, %d/6" % [label, count])
		check(CaseState.moves.has("hook") == (count == 6), "the hook is learned at six out here, and not before")
	await _until(func() -> bool: return is_instance_valid(camp.cutscene), 200)
	check(is_instance_valid(camp.cutscene) and howard.is_busy(), "and it has a card")
	await _tap("walk_away")
	await _frames(3)
	check(not howard.is_busy(), "that Space skips")


func _part_camp_favors() -> void:
	get_tree().call_group(&"lookouts", &"set_physics_process", false)
	var guide: HintGuide = camp.guide
	for id: String in ["lantern_asked", "lantern_ready", "hatchet_asked", "hatchet_ready", "tube_asked", "tube_ready", "tape_newsstand", "tape_gym", "tape_boxcar", "tape_boiler", "tape_cruiser", "tape_vans"]:
		var spot: Vector3 = guide.where(id)
		check(LoreDB.has_loop("hint_" + id) and spot != Vector3.INF and Rect2(Vector2.ZERO, RegionMap.Sheet.CHECK).has_point(RegionMap.Sheet.on_check(spot)), "%s has a hint and a place" % id)
	check(guide.objective() == "tape_newsstand", "with nothing asked, it's the tapes out here (%s)" % guide.objective())
	CaseState.set_favor("manifest", CaseState.Favor.ASKED)
	check(guide.objective() == "tape_newsstand", "and not something back in town")
	CaseState.favors.clear()
	var lamp: BridgeLamp = camp.get_node("BridgeLamp") as BridgeLamp
	check(is_zero_approx(lamp._light.light_energy) and not lamp._lamp.visible, "the bridge is dark")
	var purse: int = CaseState.scrip
	for job: Array in [["Nana", "lantern", "Lantern", Vector3(-0.9, 0.05, -0.4)], ["Sawyer", "hatchet", "Hatchet", Vector3(-1.2, -0.6, 0.3)], ["Ham", "tube", "Toolbox", Vector3(0.1, 0.15, 1.1)]]:
		await _speak(job[0])
		check(CaseState.favor(job[1]) == CaseState.Favor.ASKED and guide.objective() == str(job[1]) + "_asked", "%s asks" % job[0])
		await _pick_up(job[2], job[3])
		check(CaseState.favor(job[1]) == CaseState.Favor.READY, "%s is found" % job[2])
		await _speak(job[0])
		purse += FavorBook.PAY[job[1]]
		check(CaseState.favor(job[1]) == CaseState.Favor.DONE and CaseState.scrip == purse, "and paid for, once")
	check(lamp._light.light_energy > 1.0 and lamp._lamp.visible, "and the third plank has its light")
	for npc: Node in camp.get_node("People").get_children():
		if npc is StreetNPC and not (npc as StreetNPC).loop.is_empty():
			check(LoreDB.has_loop((npc as StreetNPC).loop) and absf((npc as StreetNPC)._visual.rotation.y) < StreetNPC.GLANCE + 0.01, "%s has something to say, and doesn't stare" % npc.name)
	guide.stall_seconds = HintGuide.STALL - 0.5
	await _frames(60)
	check(guide.lit, "the radio takes calls from the night desk")


## The two over the water, and what Q does about them.
func _part_camp_crew() -> void:
	var hauler: StreetGoon = camp.get_node("People/Hauler") as StreetGoon
	var checker: StreetGoon = camp.get_node("People/Checker") as StreetGoon
	for man: StreetGoon in [hauler, checker]:
		for mood: String in ["mutter", "suspicious", "warn1", "warn2", "aggro", "hunt", "shot", "hush", "lost", "dark", "hit", "down"]:
			check(LoreDB.has_loop("grunt_%s_%s" % [man.character_id, mood]), "%s has words for %s" % [man.name, mood])
	var was: Array[Vector3] = [hauler.global_position, checker.global_position]
	await _frames(900)
	check(hauler.global_position.distance_to(was[0]) > 1.0 and checker.global_position.distance_to(was[1]) > 1.0, "they walk their rounds (%s, %s)" % [hauler.global_position, checker.global_position])
	check(hauler.state == StreetGoon.State.IDLE and checker.state == StreetGoon.State.IDLE and absf(hauler.global_position.y) < 0.6, "and bother nobody over here")

	var behind: Callable = func(man: StreetGoon) -> void:
		howard.velocity = Vector3.ZERO
		howard.global_position = man.global_position - man._facing * 1.15 + Vector3.UP * 0.05
		howard.look_at_point(man.global_position + Vector3.UP * 1.5)
	behind.call(checker)
	await _frames(2)
	check(not howard.collar_hook(), "no hook before he's learned it")
	CaseState.moves.append("hook")
	var heard: Array[float] = []
	var ear: Callable = func(_at: Vector3, radius: float) -> void: heard.append(radius)
	CaseState.noise_made.connect(ear)
	behind.call(checker)
	await _tap("disarm")
	CaseState.noise_made.disconnect(ear)
	check(checker.state == StreetGoon.State.SEATED, "Q sits him down (%d)" % checker.state)
	check(heard.all(func(radius: float) -> bool: return radius <= 3.0) and hauler.state == StreetGoon.State.IDLE, "and his friend hears nothing")
	var dropped: Array[Node] = camp.get_children().filter(func(node: Node) -> bool: return node is Pickup and (node as Pickup).loose)
	check(dropped.size() == 1, "something falls out of his pocket")
	var purse: int = CaseState.scrip
	if dropped.size() == 1:
		var coin: Pickup = dropped[0] as Pickup
		await _stand(coin.global_position + checker._facing * 0.9 + Vector3.UP * 0.05)
		howard.look_at_point(coin.global_position)
		await _frames(3)
		await _tap("interact")
		check(CaseState.scrip == purse + StreetGoon.DROPS and CaseState.gone.is_empty(), "and it spends like any other")
	howard.global_position = Vector3(-6, 0.1, 0)
	await _until(func() -> bool: return checker.state != StreetGoon.State.SEATED, 900)
	check(checker.state == StreetGoon.State.SUSPICIOUS, "he gets up in his own time, with questions")
	await _until(func() -> bool: return checker.state == StreetGoon.State.IDLE, 1500)
	behind.call(checker)
	await _frames(80)
	behind.call(checker)
	await _tap("disarm")
	check(camp.get_children().filter(func(node: Node) -> bool: return node is Pickup and (node as Pickup).loose).size() == 0, "and there's nothing left in there the second time")
	CaseState.gear["hook_cuff"] = 1
	await _frames(90)
	howard.velocity = Vector3.ZERO
	howard.global_position = hauler.global_position - hauler._facing * 2.05 + Vector3.UP * 0.05
	howard.look_at_point(hauler.global_position + Vector3.UP * 1.5)
	check(howard.collar_hook() and hauler._timer > Howard.HOOK_SITS + 2.0, "the cuff reaches further, and holds longer (%.1f)" % hauler._timer)
	hauler.flashed(3.0)
	check(hauler.state == StreetGoon.State.SEATED, "a man who's sitting down stays sitting down")


func _part_camp_bench() -> void:
	var there: Array = MachinistBench.OFFERS.filter(func(spec: Dictionary) -> bool: return MachinistBench.is_here(spec, "new_marrow_creek"))
	var town: Array = MachinistBench.OFFERS.filter(func(spec: Dictionary) -> bool: return MachinistBench.is_here(spec, "marrow_creek"))
	check(there.size() == MachinistBench.OFFERS.size() - 3 and town.size() == there.size() - 3, "the welder has everything but the doctor's, and three things more")
	var bench: FieldBench = camp.bench
	CaseState.scrip = 100
	var open: Callable = func() -> void:
		await _stand(bench.global_transform * Vector3(0, 0.05, 1.2))
		howard.look_at_point(bench.global_position + Vector3.UP * 1.0)
		await _frames(3)
		await _tap("interact")
	var buy: Callable = func(model: String) -> void:
		var at: int = _offer(model)
		await _tap("choice_%d" % (int(MachinistBench.OFFERS[at]["tab"]) + 1))
		for i: int in 6:
			if bench.panel.chosen != at:
				await _tap("move_back")
		check(bench.panel.chosen == at, "%s is on the plate" % model)
		await _tap("interact")
	await open.call()
	check(howard.is_busy() and bench.panel.visible, "it opens")
	await buy.call("battery_heater")
	await buy.call("hook_cuff")
	check(CaseState.scrip == 100, "nothing for a lamp or a move he hasn't got")
	await buy.call("lock_slug")
	check(CaseState.has_mod("lock_slug") and CaseState.scrip == 82, "eighteen for the slugs")
	await _tap("walk_away")
	var gate: PadlockedGate = camp.get_node("RailGate") as PadlockedGate
	gate.take_shot(1, Vector3(0, 0, -1))
	check(gate.open, "and the gun as issued takes the padlock off")
	CaseState.gear["lamp"] = 2
	CaseState.gear["arc_flash"] = 1
	CaseState.moves.append("hook")
	await open.call()
	await buy.call("battery_heater")
	await buy.call("hook_cuff")
	await _tap("walk_away")
	check(CaseState.has_mod("battery_heater") and CaseState.has_mod("hook_cuff") and CaseState.scrip == 40, "then both of the others (%d)" % CaseState.scrip)
	await _frames(400)
	check(howard._flashes > 1.9, "and the lamp holds two")
	check(not howard.is_busy(), "and he can leave")


## The card, the odds, and five real dice.
func _part_poker() -> void:
	for hand: Array in [[[1, 1, 1, 1, 1], 6], [[2, 6, 2, 2, 2], 5], [[3, 3, 5, 5, 5], 4], [[4, 1, 4, 2, 4], 3], [[6, 6, 1, 1, 3], 2], [[5, 1, 5, 2, 3], 1], [[1, 2, 3, 4, 5], 0], [[2, 3, 4, 5, 6], 0]]:
		var dice: Array[int] = []
		dice.assign(hand[0])
		check(PokerDiceLogic.read(dice) == hand[1], "%s is %s" % [dice, PokerDiceLogic.NAMES[hand[1]]])
	# Every throw there is, keeping pairs or better, and then every throw of the rest.
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 7
	var back: float = 0.0
	for i: int in 60000:
		var dice: Array[int] = []
		for d: int in 5:
			dice.append(random.randi_range(1, 6))
		var keep: Array[bool] = PokerDiceLogic.worth_keeping(dice)
		for d: int in 5:
			if not keep[d]:
				dice[d] = random.randi_range(1, 6)
		back += PokerDiceLogic.PAYS[PokerDiceLogic.read(dice)]
	check(back / 60000.0 > 0.93 and back / 60000.0 < 1.0, "the house wins, and not by much (%.3f)" % (back / 60000.0))
	for hand: String in PokerDiceLogic.LINES:
		check(LoreDB.has_loop("tailgate_" + hand), "words for %s" % hand)

	var game: PokerDice = camp.tailgate
	await _stand(game.global_transform * Vector3(0, 0.05, 1.35))
	howard.look_at_point(game.global_position + Vector3.UP * 0.75)
	await _frames(3)
	CaseState.scrip = 4
	await _tap("interact")
	check(game.phase == PokerDice.Phase.AWAY, "five to play")
	CaseState.scrip = 60
	await _tap("interact")
	check(game.phase == PokerDice.Phase.WAGER and howard.is_busy(), "E sits him down")
	await _frames(80)
	check(get_viewport().get_camera_3d().global_position.distance_to(game.table_view().origin) < 0.02, "the camera swoops to the crate")
	await _tap("move_right")
	check(game.stake() == 10, "five, ten or twenty")
	await _tap("interact")
	check(CaseState.scrip == 50 and game.phase == PokerDice.Phase.ROLL, "ten on the crate")
	await _until(func() -> bool: return game.phase == PokerDice.Phase.HOLD, 2500)
	check(game.phase == PokerDice.Phase.HOLD and game.last_throw.size() == 5, "five dice down (%s)" % str(game.last_throw))
	var on_top: bool = game._dice.all(func(die: RigidBody3D) -> bool: return (game.global_transform.affine_inverse() * die.global_position).y > DiceCrate.TOP)
	check(on_top, "all of them on the crate")
	await _tap("choice_1")
	await _tap("choice_4")
	await _tap("choice_5")
	await _tap("choice_5")
	check(game.held == ([true, false, false, true, false] as Array[bool]), "1 to 5 keep them, and let go again")
	var kept: Array[int] = [game.last_throw[0], game.last_throw[3]]
	await _tap("interact")
	await _until(func() -> bool: return game.phase == PokerDice.Phase.PAY, 2500)
	check(game.phase == PokerDice.Phase.PAY and [game.last_throw[0], game.last_throw[3]] == kept, "the kept ones stay as they were")
	check(CaseState.scrip == 50 + PokerDiceLogic.pays(10, PokerDiceLogic.read(game.last_throw)), "and it pays off the card")
	await _until(func() -> bool: return game.phase == PokerDice.Phase.WAGER, 300)
	check(not game._dice.any(func(die: RigidBody3D) -> bool: return die.freeze), "all five back for the next")
	# A dozen more, for the ones that lean on each other.
	var flat: bool = true
	for throw: int in 10:
		await game._tumble(1.0)
		for die: RigidBody3D in game._dice:
			flat = flat and BrassDiceLogic.read(game.global_basis.inverse() * die.global_basis).y >= DiceCrate.FLAT
	check(flat, "five at once still come to rest flat")
	await _tap("walk_away")
	await _frames(100)
	check(not howard.is_busy() and game.phase == PokerDice.Phase.AWAY, "Space walks away")


## Nobody stares, the opening plays with nobody in it, and Act One and Act Three can be walked from end to end. Gus does his own wiring.
func _part_spine_and_gus() -> void:
	# Round everybody on the street, and nobody's head goes with him.
	var facing: Dictionary[StreetNPC, float] = {}
	for node: Node in hub.get_node("People").get_children():
		if node is StreetNPC and is_equal_approx((node as StreetNPC)._visual.head_turn, 0.0):
			facing[node as StreetNPC] = (node as StreetNPC)._visual.global_rotation.y
	for who: StreetNPC in facing:
		if absf(who.global_position.y) > 1.0:
			continue
		for step: int in 10:
			howard.global_position = who.global_position + Vector3(cos(step * 0.63), 0.03, sin(step * 0.63)) * 1.6
			await _frames(1)
	check(facing.keys().all(func(who: StreetNPC) -> bool: return absf(angle_difference(facing[who], who._visual.global_rotation.y)) < 0.0005 and who._visual.head_turn == 0.0), "he walks round every one of them, and none of them turns")
	CaseState.nightmare_stare_mode = true
	await _stand(Vector3(-2, 0.05, 0))
	await _frames(240)
	var watching: int = 0
	for who: StreetNPC in facing:
		if absf(who._visual.head_turn - clampf(who._visual.bearing(howard.global_position), -CharacterVisualLoader.NECK, CharacterVisualLoader.NECK)) < 0.05 and absf(angle_difference(facing[who], who._visual.global_rotation.y)) < 0.0005:
			watching += 1
	check(watching == facing.size(), "in the dream every head does, and only the heads (%d of %d)" % [watching, facing.size()])
	var said: Array[String] = []
	CaseState.line_spoken.connect(func(_who: String, text: String) -> void: said.append(text))
	await _bother(hub.get_node("People/Shopper") as StreetNPC)
	check(said.is_empty(), "and nobody says a word")
	CaseState.nightmare_stare_mode = false
	await _frames(240)
	check(facing.keys().all(func(who: StreetNPC) -> bool: return absf(who._visual.head_turn) < 0.05), "then he wakes up, and they go back to it")

	# The opening.
	hub.play_opening()
	await _frames(4)
	check(is_instance_valid(hub.broll) and not (hub.get_node("People") as Node3D).visible and howard.is_busy() and not hub.hud.visible, "the opening has the street to itself")
	check(BrollIntro.running_time() >= 25.0 and BrollIntro.running_time() <= 35.0, "about half a minute of it (%.1f)" % BrollIntro.running_time())
	var cameras: int = 0
	for i: int in BrollIntro.SHOTS.size() - 1:
		var shot: int = hub.broll.shot
		await _until(func() -> bool: return hub.broll.shot != shot, 700)
		cameras += 1
	check(cameras == LoreDB.all_lines("intro").size() - 1, "one shot for every line (%d)" % (cameras + 1))
	await _tap("walk_away")
	await _frames(6)
	check((hub.get_node("People") as Node3D).visible and not howard.is_busy() and hub.hud.visible and get_viewport().get_camera_3d() == howard.camera(), "and then he's on the street")

	# Act One.
	await _stand(Vector3(-2, 0.05, 0))
	await _frames(30)
	check(hub.spine.step["id"] == "canvass" and hub.strip.is_up() and hub.spine.where() != Vector3.INF, "first, ask around")
	hub.menu.signposts.toggled.emit(false)
	await _frames(40)
	check(not hub.strip.is_up(), "the line along the top can be taken down")
	hub.menu.signposts.toggled.emit(true)
	await _bother(hub.get_node("People/Shopper") as StreetNPC)
	await _bother(hub.get_node("People/Regular") as StreetNPC)
	await _frames(30)
	check(hub.spine.step["id"] == "coffee", "two people will do")
	var urn: Node3D = hub.get_node("HonorBox") as Node3D
	await _reach_for(urn.global_transform * Vector3(-0.24, 1.15, 0.2), urn.global_transform * Vector3(-0.24, 0.05, 1.1))
	await _tap("interact")
	await _frames(30)
	check(CaseState.marks.has("coffee") and hub.spine.step["id"] == "gus_fed", "coffee, and somebody in the car")

	var sounds: Array[String] = []
	var ear: Callable = func(sound: String, _at: Vector3) -> void: sounds.append(sound)
	SoundBank.played.connect(ear)
	var sealed: SealedDoor = hub.get_node("SealedDoor") as SealedDoor
	await _reach_for(sealed.global_position + Vector3(0.25, 1.1, 0.1), sealed.global_position + Vector3(0.1, 0.1, 1.3))
	said.clear()
	await _tap("interact")
	check(sounds.count("door_double") == 1 and _was_said(said, ["sealed_door"]) and sealed.tries == 1, "the door with the light on rattles twice and stays shut")

	# Gus.
	var cage: GusHabitat = hub.get_node("GusHabitat") as GusHabitat
	var by_window: Vector3 = cage.global_position + Vector3(0.0, -0.6, 1.75)
	var into_cage: Vector3 = cage.global_position + Vector3(0, 0.12, 0.16)
	await _reach_for(into_cage, by_window)
	check(howard.in_reach() != null, "he can be reached through the window")
	await _tap("interact")
	check(CaseState.marks.has("gus_note"), "her note comes first")
	await _tap("interact")
	check(CaseState.gus_fed_count == 0, "nothing to give him")
	await _reach_for((hub.get_node("GusFood/Food1") as Node3D).global_position + Vector3.UP * 0.05, (hub.get_node("GusFood/Food1") as Node3D).global_position + Vector3(0.6, 0.05, -0.5))
	await _tap("interact")
	check(CaseState.gus_food.get("seeds", 0) == 1, "seeds on the sidewalk")
	CaseState.gus_hunger = 0.9
	check(CaseState.is_gus_hungry() and CaseState.composure_regen() < 0.5, "while he's hungry, Howard can't settle")
	sounds.clear()
	await _reach_for(into_cage, by_window)
	await _tap("interact")
	await _frames(60)
	check(CaseState.gus_fed_count == 1 and CaseState.gus_hunger < 0.5 and is_equal_approx(CaseState.composure_regen(), 1.0), "both cheeks")
	check(sounds.count("nibble") >= 3, "and you can hear it (%d)" % sounds.count("nibble"))
	check(hub.hud._cheeks.visible, "with his face in the corner")

	# The lockup, with nobody in it: that's another part.
	CaseState.mark("foreman")
	for step: String in ["chat", "password", "record", "safe"]:
		CaseState.mark(step)
	await _frames(30)
	check(hub.spine.step["id"] == "gus_pocket", "next, he's wanted (%s)" % hub.spine.step["id"])
	var crawl: GusCrawl = hub.lockup.crawl
	var by_vent: Vector3 = GusCrawl.MOUTH + Vector3(1.3, -0.15, 0)
	await _reach_for(GusCrawl.MOUTH + Vector3(0.1, 0.05, 0), by_vent)
	await _tap("interact")
	check(crawl.player == null, "nobody else fits")
	await _reach_for(into_cage, by_window)
	await _tap("interact")
	check(CaseState.gus_in_pocket and not cage.gus.visible, "inside pocket")
	hub.lockup.door.take_kick(Vector3.LEFT, 9.0)
	check(not hub.lockup.door.open, "a boot does nothing to the door")
	(hub.get_node("People/Enforcer") as StreetGoon).global_position = Vector3(23.6, 0.05, 11.5)
	await _reach_for(GusCrawl.MOUTH + Vector3(0.1, 0.05, 0), by_vent)
	await _tap("interact")
	await _frames(4)
	check(crawl.player != null and howard.is_busy() and get_viewport().get_camera_3d() == crawl.player._camera, "and down he goes")
	if crawl.player == null:
		return
	await _tap("walk_away")
	await _frames(4)
	check(crawl.player == null and not howard.is_busy(), "Space whistles him back")
	await _tap("interact")
	await _frames(20)
	var puff: SteamPuff = get_tree().get_nodes_in_group(&"steam_puffs")[1] as SteamPuff
	await _scamper(Vector2(17.4, 28.6))
	await _scamper(Vector2(17.4, 30.9))
	await _until(func() -> bool: return not puff.is_blowing(), 300)
	await _until(func() -> bool: return puff.is_blowing(), 300)
	crawl.player.look(PI)
	Input.action_press("move_forward")
	await _until(func() -> bool: return crawl.player._stunned > 0.0, 200)
	Input.action_release("move_forward")
	check(crawl.player._stunned > 0.0, "steam blows him back")
	await _frames(60)
	check(crawl.player.global_position.z < 31.3, "the way he came (%s)" % crawl.player.global_position)
	var took: int = Engine.get_physics_frames()
	for leg: Array in [[17.4, 33.4], [18.5, 34.0, 0], [17.4, 33.4], [18.35, 31.0], [18.35, 22.0], [17.4, 21.8], [15.0, 21.8], [14.4, 23.4], [13.98, 27.1, 1], [14.3, 30.8], [15.2, 32.2], [15.0, 34.2], [12.4, 34.2], [11.6, 30.0], [11.9, 24.0], [12.1, 21.9], [9.0, 21.8], [8.6, 24.4], [9.2, 28.2], [8.5, 31.4], [8.2, 33.8, 2]]:
		await _scamper(Vector2(leg[0], leg[1]))
		if leg.size() > 2:
			for i: int in GusCrawl.BITES:
				await _tap("interact")
			check(crawl.is_cut(leg[2]), "%s goes in four bites (%s)" % [GusCrawl.WIRES[leg[2]][2], crawl.player.global_position if crawl.player != null else Vector3.INF])
			if not crawl.is_cut(leg[2]):
				return
	var seconds: float = (Engine.get_physics_frames() - took) / 60.0
	check(seconds > 35.0 and seconds < 100.0, "about a minute's work (%.0f s)" % seconds)
	await _until(func() -> bool: return crawl.player == null, 200)
	check(CaseState.marks.has("wires") and hub.lockup.door.open and not howard.is_busy() and get_viewport().get_camera_3d() == howard.camera(), "and the bolts let go")
	await _frames(150)
	await _walk(Vector3(21.2, 0.05, 25.4), Vector3(-1, 0, 0), 150)
	check(howard.global_position.x < 17.5 and howard.surface_below() == "wood" and CaseState.marks.has("lockup"), "he walks in (%s)" % howard.global_position)
	var lock: LightLock = hub.lockup.get_node("CageLock") as LightLock
	await _reach_for(lock.global_position + Vector3(0.12, 0, 0), lock.global_position + Vector3(1.2, -1.25, 0))
	await _tap("interact")
	await _solve(lock)
	await _frames(70)
	check(CaseState.marks.has("cage") and not howard.is_busy(), "the cage lets go")
	await _walk(Vector3(7.2, 0.05, 32.4), Vector3(-1, 0, 0), 70)
	check(howard.global_position.x < 5.6, "and he can get to the desk (%s)" % howard.global_position)
	await _reach_for(Vector3(4.2, 0.86, 32.3), Vector3(5.2, 0.05, 32.35))
	await _tap("interact")
	await _frames(30)
	check(CaseState.marks.has("ledger") and hub.spine.step.is_empty(), "and reads the ledger")
	await _until(func() -> bool: return is_instance_valid(hub.card), 600)
	check(is_instance_valid(hub.card) and hub.card._closed, "the file gets closed")
	hub.card.end()
	SoundBank.played.disconnect(ear)

	# All of it is there the next night.
	var kept: Dictionary = CaseState.to_save()
	CaseState.reset()
	CaseState.from_save(JSON.parse_string(JSON.stringify(kept)))
	check(CaseState.marks.has("wires") and CaseState.gus_fed_count == 1 and CaseState.gus_in_pocket, "and it keeps")


## Arms, knees, a cup of coffee, his father's pipe, and things that break.
func _part_stamina_and_physics() -> void:
	CaseState.gloves = true
	var line: Highline = hub.get_node("Highline") as Highline
	var pipe: Climbable = hub.get_node("UnionHallStandpipe") as Climbable
	await _stand(pipe.foot() + Vector3.UP * 0.05)
	Input.action_press("move_forward")
	await _tap("interact")
	var held_at: float = howard.global_position.y
	await _frames(6)
	check(howard.climbing == pipe and howard.global_position.y - held_at < 0.12 and howard.hands.visible, "he gets hold of it before he goes up it")
	await _frames(30)
	check(howard.global_position.y - held_at > 0.4, "a quarter of a second later he does (%.2f)" % (howard.global_position.y - held_at))
	await _until(func() -> bool: return howard.high.mode == HighMoves.Mode.NONE, 500)
	Input.action_release("move_forward")
	var left: float = howard.high.stamina
	check(left < 0.85 and left > 0.4, "a whole pipe takes some of it out of him (%.2f left)" % left)
	await _frames(120)
	check(howard.high.stamina > 0.99, "and he gets it back on the roof")

	# The long wire, on nothing.
	var tank: Vector3 = StreetLayout.ANCHORS["tank"][1]
	var iced: WalkWire = line.wires[-1]
	check(iced.strain > 1.0 and iced.length > 33.0, "the wire to the tank is long, uphill and iced (%.0f m)" % iced.length)
	await _get_on_perch(line.perches[0])
	howard.look_at_point(tank)
	Input.action_press("move_forward")
	await _until(func() -> bool: return howard.high.mode == HighMoves.Mode.NONE, 1500)
	Input.action_release("move_forward")
	check(howard.high.stamina <= 0.01 and howard.global_position.x < -6.0, "on an empty stomach his hands go (%s)" % howard.global_position)
	await _until(func() -> bool: return howard.is_on_floor(), 200)
	await _frames(4)
	check(CaseState.health < 95.0 or howard.is_busy() or howard.global_position.y > 5.5, "and it's the street, or somebody's roof with no way off it but down (%.0f, %s)" % [CaseState.health, howard.global_position])
	await _until(func() -> bool: return not howard.is_busy(), 400)

	# On coffee.
	var urn: Node3D = hub.get_node("HonorBox") as Node3D
	await _reach_for(urn.global_transform * Vector3(-0.24, 1.15, 0.2), urn.global_transform * Vector3(-0.24, 0.05, 1.1))
	await _tap("interact")
	check(howard.high.warm > 55.0, "a minute of coffee")
	await _get_on_perch(line.perches[0])
	howard.high.warm = 30.0
	howard.look_at_point(tank)
	Input.action_press("move_forward")
	await _until(func() -> bool: return howard.high.mode == HighMoves.Mode.NONE, 1500)
	Input.action_release("move_forward")
	await _frames(20)
	check(howard.is_on_floor() and howard.global_position.y > 12.9, "gets him to the tank (%s, %.0f s of it left)" % [howard.global_position, howard.high.warm])
	CaseState.health = 100.0
	var ladder: Climbable = hub.get_node("Street/WaterTank").ladder
	await _stand(ladder.top() + Vector3.UP * 0.02)
	await _tap("interact")
	Input.action_press("move_back")
	await _until(func() -> bool: return howard.high.mode == HighMoves.Mode.NONE and howard.is_on_floor(), 700)
	Input.action_release("move_back")
	check(absf(howard.global_position.y - 6.0) < 0.3 and CaseState.health == 100.0, "and the ladder gets him down again in one piece (%s, %.0f)" % [howard.global_position, CaseState.health])

	# Falling.
	var hurts: Array[float] = []
	for high: float in [3.0, 8.0, 12.0]:
		CaseState.health = 100.0
		howard.velocity = Vector3.ZERO
		howard.global_position = Vector3(-26, high, 0)
		await _frames(2)
		await _until(func() -> bool: return howard.is_on_floor(), 200)
		await _frames(2)
		hurts.append(100.0 - CaseState.health)
	check(hurts[0] == 0.0 and absf(hurts[1] - CaseState.BAR * 2.0) < 0.5 and absf(hurts[2] - hurts[1]) < 0.5, "three meters is free, and a roof is two bars, whichever roof (%s)" % str(hurts))
	CaseState.health = 100.0
	howard.global_position = Vector3(-10, 18.0, 0)
	await _frames(2)
	await _until(func() -> bool: return CaseState.knockouts > 0 and howard.is_busy(), 200)
	await _frames(45)
	check(howard._hook_hand.visible and howard.knockout.sunk > 0.2, "eighteen, and there's a hand out (%.2f)" % howard.knockout.sunk)
	await _until(func() -> bool: return not howard.is_busy(), 400)
	check(howard.global_position.distance_to(MarrowCreekHub.BESIDE_CAR) < 0.6 and CaseState.health == 100.0 and is_zero_approx(howard.knockout.sunk), "then the car, and he's whole")

	# The pipe.
	await _until(func() -> bool: return hub.hud._dark.color.a <= 0.01, 200)
	CaseState.health = 40.0
	CaseState.composure = 30.0
	howard._sore = 99.0
	await _tap("smoke_pipe")
	check(howard.smoking and howard._briar.visible, "P gets the pipe out")
	await _frames(240)
	check(howard._briar.is_lit() and CaseState.health > 60.0 and CaseState.composure > 60.0, "and it puts him right (%.0f, %.0f)" % [CaseState.health, CaseState.composure])
	Input.action_press("move_forward")
	await _frames(20)
	Input.action_release("move_forward")
	check(not howard.smoking and not howard._briar.visible, "walking off puts it away")
	var goon: StreetGoon = hub.get_node("People/Lookout") as StreetGoon
	await _stand(Vector3(-2.6, 0.05, -4.0))
	goon._lose_patience()
	await _tap("smoke_pipe")
	check(not howard.smoking, "not with somebody after him")
	goon.stand_down()

	# Bricks, sticks and glass.
	var brick: StreetClutter = hub.get_node("Clutter/Brick1") as StreetClutter
	await _until(func() -> bool: return goon.state == StreetGoon.State.IDLE, 900)
	await _reach_for(brick.global_position + Vector3.UP * 0.03, brick.global_position + Vector3(0.4, 0.05, 0.7))
	await _tap("interact")
	check(howard.carrying == StreetClutter.Kind.BRICK and howard.throw_hand.visible, "a brick, in his left hand")
	goon.global_position = Vector3(-3, 0.05, -10.9)
	goon._facing = Vector3(0, 0, -1)
	await _stand(Vector3(-3.0, 0.05, -5.4))
	howard.look_at_point(goon.global_position + Vector3.UP * 1.5)
	await _tap("fire")
	check(howard.carrying < 0, "LMB throws it")
	await _until(func() -> bool: return goon.state == StreetGoon.State.STAGGERED, 60)
	check(goon.state == StreetGoon.State.STAGGERED, "and it takes a man off his feet (%s)" % StreetGoon.State.keys()[goon.state])
	var pane: BreakableWindow = hub.get_node("Windows/FiveTenCase") as BreakableWindow
	var stick: StreetClutter = hub.get_node("Clutter/Stick4") as StreetClutter
	await _reach_for(stick.global_position + Vector3.UP * 0.03, stick.global_position + Vector3(0.4, 0.05, -0.8))
	await _tap("interact")
	check(howard.carrying == StreetClutter.Kind.STICK, "a stick will do as well")
	var sounds: Array[String] = []
	var ear: Callable = func(sound: String, _at: Vector3) -> void: sounds.append(sound)
	SoundBank.played.connect(ear)
	await _stand(pane.global_position + Vector3(0, -1.4, 4.2))
	howard.look_at_point(pane.global_position + Vector3.UP * 0.1)
	await _tap("fire")
	await _until(func() -> bool: return pane.broken, 60)
	await _frames(4)
	check(pane.broken and sounds.has("glass_break") and CaseState.is_used_up(pane), "through the glass")
	await _reach_for((hub.get_node("Scrip/CaseScrip1") as Node3D).global_position + Vector3.UP * 0.03, pane.global_position + Vector3(-0.2, -1.25, 1.1))
	check(howard.in_reach() != null, "to what's behind it")

	# A ledge.
	var ledge: CrumblingLedge = hub.get_node("Ledges/LedgeNear") as CrumblingLedge
	await _stand(ledge.global_position + Vector3.UP * 0.03)
	await _frames(12)
	check(ledge.standing and sounds.has("stone_crack"), "the ledge cracks first")
	await _until(func() -> bool: return not ledge.standing, 90)
	check(not ledge.standing and ledge._collider.disabled, "and then it goes")
	await _frames(30)
	check(howard.global_position.y < ledge.global_position.y - 1.0, "and so does he")
	await _until(func() -> bool: return ledge.standing, 900)
	check(ledge.standing and not ledge._collider.disabled, "and it's there again for the next time")
	await _until(func() -> bool: return not howard.is_busy(), 400)
	# And they do go somewhere: the bank's roof, two hops, the picture house.
	CaseState.health = 100.0
	await _stand(Vector3(0.7, 8.55, -17.0))
	howard.look_at_point(howard.eye_position() + Vector3.LEFT)
	Input.action_press("move_forward")
	Input.action_press("run")
	for hop: int in 700:
		Input.action_press("jump")
		await _frames(2)
		Input.action_release("jump")
		await _frames(3)
		if howard.global_position.x < -5.2 or howard.global_position.y < 7.0:
			break
	_let_go_of_everything()
	await _frames(20)
	check(howard.global_position.x < -5.0 and howard.global_position.y > 9.8, "over the alley the hard way (%s)" % howard.global_position)

	# Out of sight.
	var tarp: HideSpot = hub.get_node("HideSpots/HideLot") as HideSpot
	goon.stand_down()
	goon.state = StreetGoon.State.IDLE
	goon.global_position = tarp.global_transform * Vector3(0, 0.05, 2.0)
	goon._facing = -tarp.global_basis.z
	howard._set_crouch(true)
	await _stand(tarp.global_position + Vector3.UP * 0.05)
	check(HideSpot.hides(howard) and not goon.can_see(howard), "under the tarp he isn't there")
	howard.global_position = tarp.global_transform * Vector3(1.6, 0.05, 0.5)
	await _frames(2)
	goon._facing = (howard.global_position - goon.global_position).normalized()
	check(goon.can_see(howard), "beside it he is")
	howard._set_crouch(false)

	# Clack-clack.
	sounds.clear()
	var said: Array[String] = []
	CaseState.line_spoken.connect(func(_who: String, text: String) -> void: said.append(text))
	await _frames(240)
	CaseState._last_line_at = -10.0
	await _reach_for(Vector3(-5.44, 1.17, 7.9), Vector3(-5.44, 0.2, 6.5))
	await _tap("interact")
	check(sounds.has("door_double") and _was_said(said, ["door_liquor"]), "the liquor store is locked, with the lights on")
	SoundBank.played.disconnect(ear)


## Four sizes of maroon jacket, a man who talks first, and what follows Howard home.
func _part_tiers_and_ledgers() -> void:
	CaseState.mark("wires")
	hub.lockup.door.let_go()
	var spotter: StreetGoon = hub.get_node("People/CellarSpotter") as StreetGoon
	var enforcer: StreetGoon = hub.get_node("People/Enforcer") as StreetGoon
	var bruiser: StreetGoon = hub.get_node("People/Bruiser") as StreetGoon
	var boss: BottleForeman = hub.get_node("People/Foreman") as BottleForeman
	check([spotter.tier, enforcer.tier, bruiser.tier, boss.tier] == [1, 2, 3, 4], "four sizes")
	check(spotter.most_hp() < enforcer.most_hp() and enforcer.most_hp() < bruiser.most_hp() and bruiser.most_hp() < boss.most_hp(), "each takes more putting down than the last")
	for man: StreetGoon in [spotter, enforcer, bruiser, boss]:
		check(man._weapon.get_child_count() > 0 and CharacterVisualLoader.OUTFITS.has(man.character_id) and man.here, "%s is dressed for it, and carrying" % man.name)
	check(StreetGoon.TIERS.all(func(t: Dictionary) -> bool: return float(t["chase"]) < Howard.RUN), "and all of them can be outrun")

	# A plain round, and a better one.
	var front: Callable = func(man: StreetGoon, version: int) -> float:
		var before: float = man.hp
		man.take_shot(version, Vector3.RIGHT, man.global_position + Vector3.UP * 1.1)
		return before - man.hp
	await _stand(Vector3(-30, 0.05, 0))
	check(is_equal_approx(front.call(enforcer, 1), 1.0) and enforcer.bar != null and enforcer.state == StreetGoon.State.AGGRO, "the enforcer shrugs one off")
	check(front.call(enforcer, 2) >= 2.5, "and doesn't shrug off a V2")
	bruiser._said_his_piece = true
	check(front.call(bruiser, 1) < 0.35 and bruiser.is_armored() and front.call(bruiser, 2) > 2.0, "a plain round is wasted on the bruiser")
	check(not bruiser.take_hook(9.0), "nobody hooks him")
	bruiser.take_brick(Vector3.RIGHT)
	check(bruiser.state == StreetGoon.State.STAGGERED, "a brick puts him off his stride")
	bruiser.stand_down()
	enforcer.hp = 4.0
	enforcer.state = StreetGoon.State.IDLE
	enforcer.flashed(5.0)
	check(is_equal_approx(front.call(enforcer, 1), 2.0), "dazzled, it counts double: that's the overload")
	enforcer.hp = 9.0
	enforcer.state = StreetGoon.State.IDLE
	check(front.call(enforcer, 3) > 6.0, "and a V3 he never heard counts for three")

	# The whistle.
	bruiser.state = StreetGoon.State.IDLE
	bruiser.hp = bruiser.most_hp()
	boss._said_his_piece = false
	bruiser._said_his_piece = true
	var sounds: Array[String] = []
	var ear: Callable = func(sound: String, _at: Vector3) -> void: sounds.append(sound)
	SoundBank.played.connect(ear)
	spotter._lose_patience()
	check(sounds.has("whistle") and bruiser.state == StreetGoon.State.HUNTING, "a spotter whistles, and the big one comes")
	check(boss.state == StreetGoon.State.IDLE, "the Foreman lets them get on with it")
	spotter.take_shot(1, Vector3.RIGHT, spotter.global_position)
	check(spotter.state != StreetGoon.State.DOWN and spotter.hp < spotter.most_hp(), "a plain round leaves the boy with the whistle standing")
	spotter.take_shot(1, Vector3.RIGHT, spotter.global_position)
	check(spotter.state == StreetGoon.State.DOWN, "and two don't")

	# Shot in the middle of a sentence.
	hub.queue_free()
	await _frames(3)
	await _fresh()
	CaseState.mark("wires")
	hub.lockup.door.let_go()
	boss = hub.get_node("People/Foreman") as BottleForeman
	(hub.get_node("People/Bruiser") as StreetGoon).queue_free()
	(hub.get_node("People/CellarSpotter") as StreetGoon).queue_free()
	await _stand(Vector3(11.4, 0.05, 28.4))
	howard.look_at_point(boss.global_position + Vector3.UP * 1.2)
	await _until(func() -> bool: return boss.state == StreetGoon.State.PARLEY, 60)
	check(boss.state == StreetGoon.State.PARLEY and hub.hud.line.get("who", "") in ["FOREMAN", "HOWARD", ""], "he'd like a word")
	await _frames(60)
	boss.take_shot(1, Vector3.LEFT, boss.global_position + Vector3.UP)
	check(CaseState.shot_first_ledger == 1 and boss.is_angry() and not CaseState.marks.has("tell_foreman"), "shot in the middle of it, he never finishes, and it's written down")
	boss.stand_down()
	check(is_equal_approx(boss.hp, boss.most_hp()), "and he has his breath back for next time")

	# Heard out.
	hub.queue_free()
	await _frames(3)
	await _fresh()
	CaseState.mark("wires")
	CaseState.moves.append("kick")
	hub.lockup.door.let_go()
	boss = hub.get_node("People/Foreman") as BottleForeman
	(hub.get_node("People/Bruiser") as StreetGoon).queue_free()
	(hub.get_node("People/CellarSpotter") as StreetGoon).queue_free()
	await _stand(Vector3(11.4, 0.05, 28.4))
	await _until(func() -> bool: return boss.state == StreetGoon.State.PARLEY, 60)
	await _until(func() -> bool: return CaseState.marks.has("tell_foreman"), 2400)
	check(CaseState.marks.has("tell_foreman") and CaseState.shot_first_ledger == 0 and boss.is_angry(), "let him finish, and Howard sees the knee")
	await _frames(20)
	check(boss.stage == BottleForeman.Stage.FISTS and hub.hud._boss.wanted, "then it starts")
	howard._sore = 999.0
	var before: float = boss.hp
	boss.take_kick(Vector3.LEFT, Howard.KICK_SHOVE)
	check(before - boss.hp > 2.0, "a boot to it is worth a good deal (%.1f)" % (before - boss.hp))
	boss.hp = boss.most_hp() * 0.6
	await _frames(4)
	check(boss.stage == BottleForeman.Stage.BOTTLES and boss._backup.size() == 1, "hurt, he shouts for help")
	boss._backup[0].take_shot(2, Vector3.LEFT)
	await _stand(Vector3(14.5, 0.05, 25.0))
	boss.global_position = Vector3(8.5, 0.05, 25.0)
	boss._become(StreetGoon.State.AGGRO)
	boss._throw = 0.0
	CaseState.health = 100.0
	await _until(func() -> bool: return CaseState.health < 100.0, 240)
	check(CaseState.health < 100.0 and sounds.has("glass_break"), "and throws the stock (%.0f)" % CaseState.health)
	boss.hp = boss.most_hp() * 0.2
	await _frames(4)
	check(boss.stage == BottleForeman.Stage.LAST, "and then he stops being careful")
	CaseState.health = 100.0
	var purse: int = CaseState.scrip
	boss.take_shot(2, Vector3.LEFT, boss.global_position + Vector3.UP * 1.7)
	boss.take_shot(2, Vector3.LEFT, boss.global_position + Vector3.UP * 1.7)
	await _frames(30)
	check(boss.state == StreetGoon.State.DOWN and CaseState.marks.has("foreman") and CaseState.scrip == purse + BottleForeman.PAYS, "and sits down")
	check(CaseState.honest_scrip_earned >= BottleForeman.PAYS and not hub.hud._boss.wanted, "that's honest money")

	# Fed at the tables.
	hub.queue_free()
	await _frames(3)
	await _fresh()
	boss = hub.get_node("People/Foreman") as BottleForeman
	var plain: float = boss.most_hp()
	var pace: float = boss._hits_every()
	CaseState.win(15, 15)
	check(CaseState.gambling_scrip_earned == 0, "getting his stake back isn't winning")
	CaseState.earn(20)
	for i: int in 6:
		CaseState.win(18, 6)
	check(CaseState.feeds_gluttony() and is_equal_approx(boss.most_hp(), plain * 1.4) and is_equal_approx(boss.hp, plain * 1.4) and boss._hits_every() < pace, "a night at the drum, and the Foreman has eaten well")
	CaseState.earn(200)
	check(not CaseState.feeds_gluttony(), "work it off, and he hasn't")
	CaseState.gambling_scrip_earned = 0
	hub.shell_game.stake = 1
	CaseState.set_favor("snowblower", CaseState.Favor.ASKED)
	var honest: int = CaseState.honest_scrip_earned
	FavorBook.settle("snowblower", "favor_snowblower_done")
	check(CaseState.honest_scrip_earned == honest + FavorBook.PAY["snowblower"], "favors are honest")

	# Vera.
	CaseState.talks.erase("vera")
	await _talk_to_vera(1)
	check(CaseState.family_loyalty < LoreDB.ledger("family_cold") and CaseState.lust_boss_advantage and CaseState.home_is() == "_cold", "flirting with Vera follows him home (%.0f)" % CaseState.family_loyalty)
	var said: Array[String] = []
	CaseState.line_spoken.connect(func(_who: String, text: String) -> void: said.append(text))
	await _ring_home()
	check(_was_said(said, ["dial_alexandra_cold"]), "where it's short")
	CaseState.family_loyalty = LoreDB.ledger("family_start")
	CaseState.lust_boss_advantage = false
	CaseState.talks.erase("vera")
	await _talk_to_vera(2)
	check(CaseState.home_is() == "_warm" and not CaseState.lust_boss_advantage, "being straight with her does too")
	said.clear()
	await _ring_home()
	check(_was_said(said, ["dial_alexandra_warm"]), "where it isn't")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(CaseState.to_save()))
	CaseState.reset()
	CaseState.from_save(kept)
	check(CaseState.family_loyalty > 75.0 and CaseState.honest_scrip_earned > 200, "and all of it is in the save")

	# The new cutscene.
	hub._play_evolution("revolver_v2")
	await _frames(40)
	check(hub.cutscene._beam.visible, "a beam goes over it")
	await _frames(int(EvolutionCutscene.FLASH * 60.0))
	check(not hub.cutscene._beam.visible and hub.cutscene._stats.size() == 3 and hub.cutscene._new.visible, "and it comes back with something to say for itself")
	await _tap("walk_away")
	check(not howard.is_busy(), "Space ends it")
	SoundBank.played.disconnect(ear)


## `reply` is which line on her card, from 0.
func _talk_to_vera(reply: int) -> void:
	var vera: StreetNPC = hub.get_node("People/Vera") as StreetNPC
	await _until(func() -> bool: return not howard.is_busy(), 300)
	await _stand(vera.global_position + Vector3(-0.9, 0.05, 0.5))
	howard.look_at_point(vera.global_position + Vector3.UP * 1.35)
	await _frames(3)
	await _tap("interact")
	check(hub.director.is_talking(), "she's happy to talk")
	for line: int in 3:
		await _tap("interact")
		await _frames(6)
	await _tap("choice_%d" % (reply + 1))
	await _frames(4)
	await _tap("walk_away")
	await _frames(4)


func _ring_home() -> void:
	hub.hud.stop_lines()
	hub.phone._shut()
	hub.phone._quiet = 999.0
	await _frames(20)
	CaseState.calls = {"canberra": "taken", "gus": "taken", "noise": "taken"}
	await _tap("phone")
	await _tap("choice_1")
	await _frames(40)


## The password, Vera's song, the safe and the mirrors.
func _part_bar_and_locks() -> void:
	# Every lock can be opened, and none of them starts open.
	for level: int in 2:
		var longest: int = 0
		for seeded: int in 12:
			var logic: LaserHackLogic = LaserHackLogic.new(level, seeded)
			var way: Array[Array] = logic.way_out()
			check(not logic.is_open() and not way.is_empty(), "lock %d, shuffle %d, has a way out (%d turns)" % [level, seeded, way.size()])
			longest = maxi(longest, way.size())
			for step: Array in way:
				logic.turn(step[0], step[1])
			check(logic.is_open(), "and that's it")
		check(longest <= 14, "in no more than %d turns" % longest)

	var said: Array[String] = []
	CaseState.line_spoken.connect(func(_who: String, text: String) -> void: said.append(text))
	await _reach_for(Vector3(32.41, 1.5, 7.76), Vector3(32.41, 0.2, 6.5))
	await _tap("interact")
	check(_was_said(said, ["plate_motto"]), "the words are on a plate round the front")
	var door: PeepholeDoor = hub.get_node("SnugDoor") as PeepholeDoor
	var knock_from: Vector3 = Vector3(25.8, 0.05, 18.0)
	await _reach_for(door.global_position + Vector3(0, 1.2, -0.1), knock_from)
	await _tap("interact")
	await _frames(110)
	check(door.asking and door._box.visible and door._box.rows.size() == 3 and _was_said(said, ["slot_ask"]), "somebody asks, and he can say three things")
	await _tap("choice_1")
	await _frames(100)
	check(not door.open and not howard.is_busy() and _was_said(said, ["slot_wrong"]), "Maeve didn't send him")
	await _tap("interact")
	await _frames(110)
	await _tap("choice_2")
	await _frames(150)
	check(door.open and CaseState.marks.has("password") and not howard.is_busy(), "no tag overnight")
	await _walk(Vector3(25.8, 0.05, 18.05), Vector3(1, 0, 0), 90)
	check(howard.global_position.x > 28.4 and howard.global_position.y > 0.1 and howard.surface_below() == "wood", "and he's in the warm (%s)" % howard.global_position)
	check(hub.indoors().any(func(room: AABB) -> bool: return room.has_point(howard.eye_position())), "out of the wind")

	# The shelf.
	var records: RecordPlayerPuzzle = hub.get_node("Records") as RecordPlayerPuzzle
	var vera: StreetNPC = hub.get_node("People/Vera") as StreetNPC
	check(vera.loop == "vera_riddle" and LoreDB.records.size() == 4, "four records, and she has one on her mind")
	check(LoreDB.records.filter(func(r: Dictionary) -> bool: return r["hers"]).size() == 1, "only one of them is hers")
	var tunes: Array[float] = []
	for record: Dictionary in LoreDB.records:
		tunes.append(SoundBank.stream(record["id"]).get_length())
	check(tunes.all(func(t: float) -> bool: return t > 6.0 and tunes.count(t) == 1), "and they're four different tunes (%s)" % str(tunes))
	var shelf: Vector3 = records.global_position + RecordPlayerPuzzle.SHELF + Vector3(0, 0.16, 0.05)
	var table: Vector3 = records.global_position + Vector3(0, 0.72, 0.12)
	var at_table: Vector3 = records.global_position + Vector3(0.0, 0.05, 1.15)
	await _reach_for(shelf + Vector3(RecordPlayerPuzzle.APART, 0, 0), shelf + Vector3(RecordPlayerPuzzle.APART, -1.25, 1.2))
	await _tap("interact")
	check(records.holding == 1, "he takes one down")
	await _reach_for(table, at_table)
	await _tap("interact")
	check(records.playing == 1 and records.holding < 0 and records._disc.visible and records._speaker.playing, "puts it on")
	var turned: float = records._disc.rotation.y
	await _frames(30)
	check(absf(records._disc.rotation.y - turned) > 1.0, "and round it goes")
	said.clear()
	await _frames(int(RecordPlayerPuzzle.LISTENS * 60.0))
	check(_was_said(said, ["vera_wrong"]) and not CaseState.marks.has("record"), "it isn't hers")
	await _reach_for(shelf, shelf + Vector3(0, -1.25, 1.2))
	await _tap("interact")
	await _reach_for(table, at_table)
	var purse: int = CaseState.scrip
	await _tap("interact")
	await _frames(int(RecordPlayerPuzzle.LISTENS * 60.0) + 20)
	check(CaseState.marks.has("record") and CaseState.scrip == purse + RecordPlayerPuzzle.PAYS and vera.loop == "vera", "the cellar stairs is")

	# The safe, by the numbers.
	var safe: FloorSafe = hub.get_node("LocalSafe") as FloorSafe
	await _reach_for(safe.global_position + Vector3(0, 0.62, 0.4), safe.global_position + Vector3(-0.2, 0.05, 1.25))
	await _tap("interact")
	check(safe.panel != null and howard.is_busy(), "he gets down on one knee")
	if safe.panel == null:
		return
	safe.panel.turn(1)
	await _tap("interact")
	check(safe.panel.pins == 0, "one isn't it")
	for number: int in FloorSafe.COMBINATION:
		while safe.panel.at != number:
			safe.panel.turn(1)
		await _tap("interact")
	check(safe.panel.pins == 3, "nineteen, nine, fourteen")
	purse = CaseState.scrip
	await _until(func() -> bool: return safe.panel == null, 120)
	check(CaseState.marks.has("safe") and CaseState.scrip == purse + FloorSafe.INSIDE and not howard.is_busy(), "and it opens")
	await _frames(30)
	check(not hub.spine.step.is_empty() and CaseSpine.is_done("safe"), "that's Act Two")

	# The night drop, which nobody has to do.
	var drop: LightLock = hub.get_node("NightDeposit") as LightLock
	await _reach_for(drop.global_position + Vector3(0, 0, 0.12), drop.global_position + Vector3(0, -1.05, 1.3))
	await _tap("interact")
	check(drop.hack != null and drop.hack.logic.beams.size() == 3, "the bank's has three beams")
	await _tap("walk_away")
	await _frames(3)
	check(drop.hack == null and not howard.is_busy() and not CaseState.is_used_up(drop), "Space leaves it")
	await _tap("interact")
	purse = CaseState.scrip
	await _solve(drop)
	await _until(func() -> bool: return drop.hack == null, 120)
	check(CaseState.is_used_up(drop) and CaseState.scrip == purse + 20, "and the light gets where it's going")

	# The air.
	var sounds: Array[String] = []
	var ear: Callable = func(sound: String, _at: Vector3) -> void: sounds.append(sound)
	SoundBank.played.connect(ear)
	await _stand(Vector3(-19.0, 0.2, 7.0))
	await _frames(1500)
	check(sounds.any(func(sound: String) -> bool: return sound in ["cutlery", "cup_down", "chew", "sip"]), "somebody is having supper")
	get_tree().call_group(&"ravens", &"caw")
	check(sounds.has("raven") and get_tree().get_nodes_in_group(&"ravens").size() >= 4, "and there are ravens")
	var radio: StoreRadio = hub.get_node("Radios/RexallRadio") as StoreRadio
	radio.station()
	await _frames(10)
	check(radio._station.playing and radio._player.stream_paused, "the station says who it is")
	SoundBank.played.disconnect(ear)


## Works out the way and turns the rings with the keys.
func _solve(lock: LightLock) -> void:
	await _frames(2)
	check(lock.hack != null, "the lock comes up close")
	if lock.hack == null:
		return
	for step: Array in lock.hack.logic.way_out():
		while lock.hack.ring != int(step[0]):
			await _tap("move_forward" if lock.hack.ring < int(step[0]) else "move_back")
		await _tap("move_right" if int(step[1]) > 0 else "move_left")


func _get_on_perch(perch: SpirePerch) -> void:
	howard.velocity = Vector3.ZERO
	howard.global_position = perch.spot() + Vector3(0, 0.5, 0)
	howard.velocity = Vector3(0, -1, 0)
	await _until(func() -> bool: return howard.high.perch == perch, 60)
	await _frames(70)


## Things to throw, things to go through, things that don't hold, places to get out of sight, and doors.
func _part_bricks_and_glass() -> void:
	var sounds: Array[String] = []
	var ear: Callable = func(sound: String, _at: Vector3) -> void: sounds.append(sound)
	SoundBank.played.connect(ear)
	var said: Array[String] = []
	CaseState.line_spoken.connect(func(_who: String, text: String) -> void: said.append(text))
	var kinds: Dictionary[int, int] = {}
	for node: Node in hub.get_node("Clutter").get_children():
		kinds[(node as StreetClutter).kind] = kinds.get((node as StreetClutter).kind, 0) + 1
	check(kinds[StreetClutter.Kind.BRICK] >= 9 and kinds[StreetClutter.Kind.STICK] >= 5 and kinds[StreetClutter.Kind.COBBLE] >= 7, "bricks, sticks and cobbles about the town (%s)" % str(kinds))

	# A cobble, with G.
	var goon: StreetGoon = hub.get_node("People/Lookout") as StreetGoon
	var cobble: StreetClutter = hub.get_node("Clutter/Cobble12") as StreetClutter
	await _reach_for(cobble.global_position, cobble.global_position + Vector3(0.4, 0.05, 0.8))
	await _tap("interact")
	check(howard.carrying == StreetClutter.Kind.COBBLE and howard.throw_hand.visible, "a cobble will do")
	CaseState.decoys = 2
	goon.global_position = goon._home
	await _stand(goon.global_position + Vector3(0.6, 0.1, 9.0))
	howard.look_at_point(goon.global_position + Vector3(3.0, 0.2, 2.4))
	await _frames(20)
	sounds.clear()
	var went: Vector3 = howard.eye_position()
	await _tap("decoy")
	check(howard.carrying < 0 and CaseState.decoys == 2, "G throws it, and leaves the slugs alone")
	check(howard.throw_hand.visible and howard.throw_hand.rotation.x < -0.05, "his arm goes after it")
	await _until(func() -> bool: return goon.state == StreetGoon.State.SUSPICIOUS, 120)
	check(goon.state == StreetGoon.State.SUSPICIOUS and goon._lured and goon._interest.distance_to(went) > 3.0, "and the lookout goes to see what that was (%s)" % StreetGoon.State.keys()[goon.state])
	check(sounds.has("step_concrete") and CaseState.public_shots_fired == 0 and CaseState.precinct_heat == 0, "nobody rings about a stone")
	await _frames(20)
	check(not howard.throw_hand.visible, "then the hand's put away")

	# A stick is good for one.
	var stick: StreetClutter = StreetClutter.new()
	stick.kind = StreetClutter.Kind.STICK
	hub.add_child(stick)
	howard.pick_up(stick)
	await _stand(Vector3(-22.0, 0.2, -4.0))
	howard.look_at_point(Vector3(-22.0, 1.4, -8.0))
	sounds.clear()
	howard.throw_it()
	await _frames(45)
	check(sounds.has("splinter") and get_tree().get_nodes_in_group(&"clutter").all(func(n: Node) -> bool: return not (n as StreetClutter).thrown), "a stick is two sticks")

	# A man on his way to hit him.
	var enforcer: StreetGoon = hub.get_node("People/Enforcer") as StreetGoon
	await _stand(enforcer.global_position + Vector3(0.0, 0.05, 3.2))
	enforcer._lose_patience()
	var hp: float = enforcer.hp
	var brick: StreetClutter = StreetClutter.new()
	brick.kind = StreetClutter.Kind.BRICK
	hub.add_child(brick)
	howard.pick_up(brick)
	howard.look_at_point(enforcer.global_position + Vector3.UP * 1.3)
	sounds.clear()
	howard.throw_it()
	await _until(func() -> bool: return enforcer.state == StreetGoon.State.STAGGERED, 40)
	check(enforcer.state == StreetGoon.State.STAGGERED and enforcer.hp < hp and enforcer.hp > hp - 1.0, "a brick stops a man halfway, and takes a little out of him (%.1f of %.1f)" % [enforcer.hp, hp])
	check(sounds.has("thunk") and sounds.any(func(s: String) -> bool: return s.begins_with("groan_")), "and he says so")
	enforcer.stand_down()
	CaseState.health = 100.0

	# The back of the bank: the window.
	var pane: BreakableWindow = hub.get_node("Windows/StockWindow") as BreakableWindow
	await _stand(Vector3(9.6, 0.05, -23.6))
	await _walk(Vector3(9.6, 0.05, -22.0), Vector3(0, 0, 1), 70)
	check(howard.global_position.z < -20.2, "the glass keeps him out (%.2f)" % howard.global_position.z)
	brick = StreetClutter.new()
	brick.kind = StreetClutter.Kind.BRICK
	hub.add_child(brick)
	howard.pick_up(brick)
	await _stand(Vector3(9.6, 0.05, -23.4))
	howard.look_at_point(pane.global_position)
	await _tap("fire")
	await _until(func() -> bool: return pane.broken, 60)
	check(pane.broken and pane._teeth.visible and sounds.has("glass_break") and CaseState.is_used_up(pane), "a brick doesn't stay out")
	check(hub.find_children("*", "RigidBody3D", true, false).size() > 20, "in pieces")
	await _frames(20)
	await _mantle(Vector3(9.6, 0.05, -21.2), Vector3(0, 0, 1))
	Input.action_press("move_forward")
	await _frames(35)
	_let_go_of_everything()
	await _frames(12)
	check(howard.global_position.z > -19.7 and absf(howard.global_position.y - 0.16) < 0.1 and howard.surface_below() == "wood", "and then nor does he (%s)" % howard.global_position)
	await _until(func() -> bool: return _was_said(said, ["window_in"]), 60)
	check(_was_said(said, ["window_in"]), "which he has a view on")
	var files: CloseLook = hub.get_node("LookForeclosures") as CloseLook
	await _reach_for(files.global_position, Vector3(10.3, 0.2, -16.8))
	await _tap("interact")
	check(_was_said(said, ["look_foreclosures"]), "boxes, by street")

	# The ladder, and the loft.
	var ladder: Climbable = hub.find_child("StockLadder", true, false) as Climbable
	await _stand(ladder.foot() + Vector3.UP * 0.05)
	howard.high.tap()
	Input.action_press("move_forward")
	await _until(func() -> bool: return howard.high.mode == HighMoves.Mode.NONE, 400)
	_let_go_of_everything()
	await _frames(20)
	check(absf(howard.global_position.y - 4.92) < 0.08 and howard.is_on_floor(), "up through the hatch (%s)" % howard.global_position)
	await _tap("interact")
	await _until(func() -> bool: return howard.climbing == ladder, 90)
	check(howard.climbing == ladder, "and back down it")
	await _tap("interact")
	await _until(func() -> bool: return howard.is_on_floor(), 200)
	CaseState.health = 100.0

	# The skylight.
	var light: BreakableWindow = hub.get_node("Windows/StockSkylight") as BreakableWindow
	await _stand(Vector3(9.4, 8.62, -17.3))
	await _frames(20)
	check(not light.broken and howard.global_position.y > 8.5, "it holds him while he stands there (%.2f)" % howard.global_position.y)
	await _tap("jump")
	await _until(func() -> bool: return light.broken, 90)
	await _until(func() -> bool: return howard.is_on_floor() and howard.global_position.y < 6.0, 120)
	check(light.broken and absf(howard.global_position.y - 4.92) < 0.1 and CaseState.health > 99.0, "and not when he jumps. The loft's not far down (%s, %.0f)" % [howard.global_position, CaseState.health])

	# The back door.
	var door: PickedDoor = hub.get_node("StockDoor") as PickedDoor
	await _reach_for(door.lock.global_position, Vector3(11.85, 0.1, -21.2))
	await _tap("interact")
	check(_was_said(said, ["needs_pick_bank"]) and not door.lock.is_open and sounds.has("door_double"), "a deadbolt, and an opinion")
	CaseState.gear["bypass_pick"] = 1
	await _tap("interact")
	await _until(func() -> bool: return door.lock.is_open, 90)
	await _frames(90)
	await _walk(Vector3(12.2, 0.1, -21.2), Vector3(0, 0, 1), 80)
	check(door.lock.is_open and howard.global_position.z > -19.2, "the lockpick has it (%s)" % howard.global_position)

	# What each tool looks like in his hands.
	var moved: Dictionary[String, Vector3] = {}
	for tool_name: String in Howard.WORKS:
		howard._show_tool(tool_name, 1.0)
		var from: Vector3 = howard._tool_hand.rotation
		var most: Vector3 = Vector3.ZERO
		for i: int in 40:
			await _frames(1)
			most = most.max((howard._tool_hand.rotation - from).abs())
		moved[tool_name] = most
		await _frames(30)
	check(moved["prybar"].max_axis_index() == 0 and moved["bolt_cutters"].max_axis_index() == 1 and moved["bypass_pick"].max_axis_index() == 2, "one's leaned on, one's squeezed and one's wound (%s)" % str(moved))
	check(not howard._tool_hand.visible, "and they go back in the coat")

	# Three slabs over the side road.
	var slabs: Array[CrumblingLedge] = []
	for i: int in 3:
		slabs.append(hub.get_node("Ledges/Bridge%d" % (i + 1)) as CrumblingLedge)
	await _stand(slabs[0].global_position + Vector3.UP * 0.03)
	await _until(func() -> bool: return slabs[0]._time > 0.0, 30)
	var early: float = slabs[0]._time * 60.0
	var stood: int = 0
	check(slabs[0]._grind.playing and slabs[0]._dust.emitting and sounds.has("stone_crack"), "it starts the moment he's on it")
	await _frames(40)
	var gap: float = (slabs[0]._whole.get_child(0) as Node3D).position.distance_to(slabs[0]._pieces[0].origin)
	check(gap > 0.012, "the joints open (%.0f mm)" % (gap * 1000.0))
	while slabs[0].standing and stood < 60:
		await _frames(1)
		stood += 1
	check(absf((early + stood + 40) / 60.0 - 0.9) < 0.06, "nine tenths of a second (%.2f)" % ((early + stood + 40) / 60.0))
	await _until(func() -> bool: return howard.is_on_floor() and not howard.is_busy(), 700)
	CaseState.health = 100.0
	var gone: int = 0
	while not slabs[0].standing and gone < 900:
		await _frames(1)
		gone += 1
	check(slabs[0].standing and gone > 300, "then it's back")
	# Whoever is on the road can have an opinion some other time.
	get_tree().call_group(&"lookouts", &"stand_down")
	await _stand(Vector3(30.6, 8.3, 10.0))
	CaseState.health = 100.0
	howard.look_at_point(howard.eye_position() + Vector3.LEFT)
	Input.action_press("move_forward")
	Input.action_press("run")
	for hop: int in 400:
		# From the roof, and then the moment he's down on each of them.
		if howard.is_on_floor() and howard.global_position.x < 28.9 and howard.global_position.x > 19.4:
			Input.action_press("jump")
			await _frames(2)
			Input.action_release("jump")
		await _frames(1)
		if howard.global_position.x < 18.6 or howard.global_position.y < 6.5:
			break
	_let_go_of_everything()
	await _frames(20)
	check(howard.global_position.x < 19.4 and howard.global_position.y > 8.5 and CaseState.health > 99.0, "at a run, over the road and onto the drug store (%s)" % howard.global_position)

	# Out of sight, with somebody looking for him.
	var nooks: Array[Node] = hub.get_node("HideSpots").get_children()
	var looks: Dictionary[int, bool] = {}
	goon.stand_down()
	goon.set_physics_process(false)
	for node: Node in nooks:
		var nook: HideSpot = node as HideSpot
		looks[nook.look] = true
		howard._set_crouch(true)
		await _stand(nook.global_transform * Vector3(0, 0.05, 0.1))
		goon.state = StreetGoon.State.HUNTING
		goon.here = true
		goon.global_position = nook.global_transform * Vector3(0, 0.05, 2.6)
		goon._facing = -nook.global_basis.z
		check(howard.crouching and HideSpot.hides(howard) and not goon.can_see(howard), "%s: he walks straight past" % nook.name)
		check(howard.global_position.distance_to(nook.global_transform * Vector3(0, 0.05, 0.1)) < 0.35, "%s: and there's room in it" % nook.name)
	check(looks.size() == HideSpot.Look.size(), "five sorts of low place")
	howard._set_crouch(false)
	goon.set_physics_process(true)

	# Doors.
	var doors: Array[Node] = hub.find_children("*", "LockedDoor", true, false)
	var known: int = 0
	for node: Node in doors:
		var one: LockedDoor = node as LockedDoor
		if not one.line.is_empty():
			known += 1
			check(one.lit and LoreDB.has_loop(one.line), "%s: there's a lamp on, and he knows whose" % one.line)
	check(doors.size() >= 15 and known >= 9, "%d doors, and he knows %d of them" % [doors.size(), known])
	check(doors.all(func(n: Node) -> bool: return (n as Node3D).global_position.distance_to(Vector3(-57.0, 1.6, 63.4)) > 2.0), "nobody rattles the one with salt on the step")
	var jess: LockedDoor = doors.filter(func(n: Node) -> bool: return (n as LockedDoor).line == "door_jess")[0] as LockedDoor
	await _reach_for(jess.global_position, jess.global_position + Vector3(0.1, -1.0, -1.1))
	check(howard.in_reach() != null and howard.in_reach().get_parent() == jess, "the handle's in reach from the mat")
	sounds.clear()
	await _tap("interact")
	await _frames(50)
	check(sounds.count("door_double") == 1, "one sound for it, with both knocks in")
	jess._tried(howard)
	var lever: Node3D = jess._handle.get_node("Lever") as Node3D
	var turns: int = 0
	var down: bool = false
	for i: int in 50:
		await _frames(1)
		var now: bool = lever.rotation.z > 0.3
		turns += 1 if now and not down else 0
		down = now
	check(turns == 2 and absf(lever.rotation.z) < 0.02, "clack, clack: the handle goes down twice (%d)" % turns)
	check(_was_said(said, ["door_jess"]), "and he knows whose lamp that is")

	# Number 29.
	var sealed: SealedDoor = hub.get_node("SealedDoor") as SealedDoor
	var radio: StoreRadio = hub.get_node("Radios/SealedRadio") as StoreRadio
	check((sealed.get_node("Number2") as Label3D).text + (sealed.get_node("Number9") as Label3D).text == "29", "it's number 29")
	await _stand(Vector3(-22.6, 0.2, -6.4))
	await _frames(220)
	check((radio._player.playing or radio._player.stream_paused) and radio.cutoff() < 900.0 and radio.cutoff() > StoreRadio.SHUT_HZ, "a radio, through a door (%.0f Hz)" % radio.cutoff())
	said.clear()
	for i: int in LoreDB.all_lines("sealed_door").size():
		sealed._tried(howard)
		await _frames(45)
	check(said.any(func(t: String) -> bool: return t.contains("coat")) and said.any(func(t: String) -> bool: return t.contains("my father's brand")), "he knows the coat, and the smoke")
	check(sealed.find_children("*", "ToolLock", true, false).is_empty() and not sealed.has_method(&"take_kick"), "and nothing he owns opens it")
	SoundBank.played.disconnect(ear)


## What every mesh on the street is wearing, by node: enough to tell if anything didn't come back.
func _wardrobe() -> Dictionary[int, Array]:
	var out: Dictionary[int, Array] = {}
	for node: Node in hub.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		var worn: Array = [part.material_override, part.material_overlay, part.extra_cull_margin]
		for i: int in part.get_surface_override_material_count():
			worn.append(part.get_surface_override_material(i))
		for look: Variant in worn.duplicate():
			if look is ShaderMaterial:
				worn.append((look as ShaderMaterial).shader)
		out[part.get_instance_id()] = worn
	return out


## Somebody else's eyes, and then his own again, with nothing out of place.
func _part_visions() -> void:
	var out_of: Node = get_tree().root.get_node("VisionDirector")
	check(VisionDirector.current == VisionDirector.RAW and VisionDirector.is_raw() and VisionDirector._pen == null and VisionDirector._grade == null, "the street starts as it is")
	check(is_equal_approx(VisionDirector.lens(72.0), 72.0) and is_equal_approx(VisionDirector.lens(66.0), 66.0) and is_equal_approx(VisionDirector.mood("ambient"), 1.0), "through his own eyes")
	check(hub.find_children("*", "VisionMark", true, false).size() >= 4 and get_tree().get_nodes_in_group(&"vision_set").is_empty(), "with places marked, and nothing on them")
	hub.rig.set_weather(EnvironmentRig.Weather.FOG, true)
	hub.rig.pinned = true
	# The driver's coat, the flags and a man's bar come and go by themselves. Everything else should be where it was.
	var before: Dictionary[int, Array] = _wardrobe()
	var bright: float = hub.rig.environment.ambient_light_energy
	var exposed: float = hub.rig.environment.tonemap_exposure
	var signs: Array[Node] = hub.find_children("*", "Label3D", true, false)
	var places: Array[Vector3] = []
	for node: Node in signs:
		places.append((node as Node3D).global_position)

	for i: int in VisionDirector.names().size() - 1:
		await _tap("vision_next")
		var now: String = VisionDirector.current
		check(now == VisionDirector.names()[i + 1] and VisionDirector._label.text.contains(now.replace("_", " ")), "F9: %s" % now)
		await _frames(12)
		for key: String in VisionDirector.KNOBS:
			var span: Array = VisionDirector.KNOBS[key]
			check(VisionDirector.knob(key) >= float(span[0]) and VisionDirector.knob(key) <= float(span[1]), "%s: %s is in range" % [now, key])
		var dressed: int = 0
		var plain: int = 0
		for node: Node in hub.find_children("*", "MeshInstance3D", true, false):
			var part: MeshInstance3D = node as MeshInstance3D
			var worn: Material = part.material_override if part.material_override != null else (part.get_active_material(0) if part.mesh != null and part.mesh.get_surface_count() > 0 else null)
			if worn is ShaderMaterial and worn.has_meta(&"vision_was"):
				dressed += 1
			elif worn is StandardMaterial3D and (worn as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and (worn as StandardMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				plain += 1
		check(dressed > 1000 and plain == 0, "%s: all of it (%d, and %d missed)" % [now, dressed, plain])
		check(VisionDirector._surfaces.size() + VisionDirector._shared.size() < 380, "%s: in as few materials as it can (%d)" % [now, VisionDirector._surfaces.size() + VisionDirector._shared.size()])
		check(not VisionDirector._rewired.is_empty() and VisionDirector._pen != null, "%s: the road and the paint as well" % now)
	check(VisionDirector.current == VisionDirector.CUSTOM, "the last one's his own")

	# Somebody turning up in the middle of it.
	var late: MeshInstance3D = MeshKit.instance(MeshKit.box(Vector3.ONE, 0.0), PBRMaterialLibrary.material("wood"))
	hub.add_child(late)
	await _frames(3)
	check(late.material_override is ShaderMaterial, "whatever turns up late gets dressed too")
	late.queue_free()

	# And a place he's only just driven into: its skyline goes up, its signs go up their walls, and when it's gone nothing's still holding on to it.
	var spot: VisionMark = VisionMark.new()
	hub.add_child(spot)
	var words: Label3D = Label3D.new()
	words.position = Vector3(5, 8, -8)
	hub.add_child(words)
	await _frames(3)
	check(spot.get_child_count() == 1 and VisionDirector._put_up.has(spot.get_child(0)), "a skyline goes up in a place that loads late")
	check(words.global_position.is_equal_approx(VisionDirector.street_warp(Vector3(5, 8, -8), (VisionDirector.knob("arch_massing") - 1.0) * 8.0 / 2.4, VisionDirector.knob("arch_lean_skew"))) and words.position.y > 9.0, "and its signs with the walls (%.1f)" % words.position.y)
	var up: int = VisionDirector._put_up.size()
	hub.remove_child(words)
	check(words.position.is_equal_approx(Vector3(5, 8, -8)) and not VisionDirector._signs.has(words), "a sign that's taken down is where it was hung")
	words.free()
	spot.free()
	check(VisionDirector._put_up.size() == up - 1, "and nothing's kept of what's gone")
	var moon: DirectionalLight3D = hub.get_node("Moon") as DirectionalLight3D
	check(moon.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL, "one map for the moon, and no line across the road")

	# What he can climb is where it always was, and by the time he's up there it looks it.
	VisionDirector.show_as("1_CHADEISSON_MONOLITH")
	check(is_equal_approx(VisionDirector.knob("arch_massing"), 2.4) and is_equal_approx(VisionDirector.tall, 1.0), "from the road, two and a half times as high")
	check(absf(VisionDirector.street_warp(Vector3(5, 8, -8), 1.4 * 8.0 / 2.4, 0.0).y - 8.0 * 2.4) < 0.01, "to the meter")
	check(VisionDirector.street_warp(Vector3(5, 2.5, -8), 4.0, 0.2).is_equal_approx(Vector3(5, 2.5, -8)), "and nothing moves under head height")
	await _stand(Vector3(10.6, 8.6, -10.0))
	await _frames(90)
	check(howard.is_on_floor() and VisionDirector.tall < 0.01, "on the roof, the roof is where his feet are (%.2f)" % VisionDirector.tall)
	await _stand(Vector3(-24, 0.1, 0))
	await _frames(90)
	check(VisionDirector.tall > 0.99, "and back down, it isn't")
	await _frames(200)
	check(absf(howard._camera.fov - 44.0) < 1.5, "a long lens (%.1f)" % howard._camera.fov)
	check(get_tree().get_nodes_in_group(&"vision_set").size() >= 2, "and something behind the street")
	check(is_equal_approx(howard._camera.far, 240.0), "and he can see as far as it")

	# Whoever's in front stays the size he was.
	for fov: float in [44.0, 56.0, 68.0]:
		var away: float = VisionDirector.stand_off(6.0, 56.0, fov)
		check(is_equal_approx(1.8 / (away * tan(deg_to_rad(fov * 0.5))), 1.8 / (6.0 * tan(deg_to_rad(28.0)))), "the same size at %d degrees" % fov)

	# The file.
	var file: String = "user://smoke_recipe_%d.json" % OS.get_process_id()
	var write: Callable = func(words: String) -> void:
		var to: FileAccess = FileAccess.open(file, FileAccess.WRITE)
		to.store_string(words)
		to.close()
		VisionDirector._read_at = 0
	VisionDirector.recipe_path = file
	write.call('{"planar_faceting": 0.33, "lens_fov": 500, "mood": {"cut": 0.25, "edge": "ff0000"}}')
	VisionDirector.show_as(VisionDirector.CUSTOM)
	check(is_equal_approx(VisionDirector.knob("planar_faceting"), 0.33) and is_equal_approx(VisionDirector.knob("lens_fov"), 90.0) and is_equal_approx(VisionDirector.mood("cut"), 0.25), "his numbers, and as far as they go")
	write.call('{"planar_faceting": 0.77}')
	await _frames(50)
	check(is_equal_approx(VisionDirector.knob("planar_faceting"), 0.77), "saved, and there it is, with the game still going")
	for wrong: Array in [['{"planar_faceting": 0.1,,}', "line"], ['{"planar_facetting": 0.1}', "planar_facetting"], ['{"planar_faceting": "lots"}', "number"], ['{"mood": {"edge": "blueish"}}', "color"]]:
		VisionDirector.recipe_path = file
		var kept: Dictionary = VisionDirector.VISIONS[VisionDirector.CUSTOM].duplicate(true)
		var parser: JSON = JSON.new()
		var said: String = "line" if parser.parse(wrong[0]) != OK else VisionDirector._mix_in(kept, parser.data)
		check(said.contains(wrong[1]), "a mistake in it is said out loud: %s" % said)
	VisionDirector.recipe_path = VisionDirector.RECIPE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	check(VisionDirector._read_recipe() and VisionDirector.complaint.is_empty(), "and the one that comes with the game is a good one")

	# And back.
	VisionDirector.show_as(VisionDirector.CUSTOM)
	await _tap("vision_next")
	check(VisionDirector.is_raw(), "once more, and it's the street")
	check(moon.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "with the moon's own two maps")
	await _frames(2)
	check(is_equal_approx(howard._camera.far, 160.0), "and he sees as far as he did")
	await _frames(4)
	var after: Dictionary[int, Array] = _wardrobe()
	var changed: Array[String] = []
	for id: int in before:
		if after.has(id) and str(after[id]) != str(before[id]):
			changed.append(str((instance_from_id(id) as Node).get_path()))
	check(changed.is_empty(), "every surface has its own back on (%s)" % str(changed.slice(0, 4)))
	check(VisionDirector._pen == null and VisionDirector._grade == null and VisionDirector._surfaces.is_empty() and VisionDirector._shared.is_empty() and get_tree().get_nodes_in_group(&"vision_set").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "nothing's left up")
	check(is_equal_approx(hub.rig.environment.ambient_light_energy, bright) and is_equal_approx(hub.rig.environment.tonemap_exposure, exposed), "and the night's as dark as it was")
	var moved: int = 0
	for i: int in signs.size():
		if is_instance_valid(signs[i]) and (signs[i] as Node3D).global_position.distance_to(places[i]) > 0.001:
			moved += 1
	check(moved == 0, "every sign's back over its shop (%d)" % moved)
	check(out_of.process_mode == Node.PROCESS_MODE_ALWAYS and not CaseState.to_save().has("vision"), "and none of it goes in the save")


## Whether the last thing SoundBank put in his own ears was one of those.
func _hears(sound: String) -> bool:
	var takes: Array[AudioStream] = [SoundBank._streams.get(sound) as AudioStream]
	for i: int in SoundBank.TAKES.get(sound, 0):
		takes.append(SoundBank._streams["%s_%d" % [sound, i + 1]])
	for node: Node in SoundBank.get_children():
		if node is AudioStreamPlayer and (node as AudioStreamPlayer).stream != null and takes.has((node as AudioStreamPlayer).stream):
			return true
	return false


## Out along the iced wire, until his hands go or he's there.
func _try_the_tank(line: Highline) -> void:
	await _get_on_perch(line.perches[0])
	howard.look_at_point(StreetLayout.ANCHORS["tank"][1])
	Input.action_press("move_forward")
	await _until(func() -> bool: return howard.high.mode == HighMoves.Mode.NONE, 1500)
	Input.action_release("move_forward")


## A hand on the iron, what it takes out of him, how it sounds, and the one wire in town that wants a coffee first.
func _part_grip_and_coffee() -> void:
	CaseState.gloves = true
	var arms: StaminaBar = hub.hud.arms
	var line: Highline = hub.get_node("Highline") as Highline
	var pipe: Climbable = hub.get_node("UnionHallStandpipe") as Climbable
	await _stand(pipe.foot() + pipe.global_basis.z * 0.35 + Vector3.UP * 0.05)
	await _frames(40)
	check(not arms.is_up() and not arms.visible and arms.size.x > 100.0, "on the sidewalk there's no bar")

	# Taking hold.
	howard.look_at_point(howard.eye_position() + pipe.global_basis.x)
	var turned: float = howard.rotation.y
	Input.action_press("move_forward")
	howard.high.tap()
	var from: float = howard.global_position.y
	var took: int = 0
	var biggest: float = 0.0
	var turns: float = 0.0
	var last: Vector3 = howard.eye_position()
	var climbed: float = 0.0
	while not howard.high.has_hold() and took < 60:
		await _frames(1)
		took += 1
		biggest = maxf(biggest, howard.eye_position().distance_to(last))
		turns = maxf(turns, absf(angle_difference(turned, howard.rotation.y)))
		last = howard.eye_position()
		turned = howard.rotation.y
		climbed = maxf(climbed, howard.global_position.y - from)
	check(absf(took / 60.0 - HighMoves.LATCH) < 0.035, "it takes him 0.28 seconds to get hold of it (%.2f)" % (took / 60.0))
	check(climbed < 0.12, "and W waits until he has (%.2f m)" % climbed)
	check(biggest < 0.08 and turns < 0.25, "his eyes go round in one arc, and nothing snaps (%.3f m, %.2f rad)" % [biggest, turns])
	check(absf(angle_difference(howard.rotation.y, atan2(pipe.global_basis.z.x, pipe.global_basis.z.z))) < 0.05, "and end up on the pipe")
	check(_hears("grip"), "leather, on iron")
	await _frames(1)
	check(howard.hands.visible, "in two gloves")
	await _frames(30)
	check(howard.global_position.y - from > 0.4, "then W goes up")
	check(arms.is_up(), "and there's a bar")
	Input.action_release("move_forward")
	await _until(func() -> bool: return howard.hands.has_grip(), 60)
	var gloves: Array[Vector3] = howard.hands._hold
	check(gloves.all(func(at: Vector3) -> bool: return Vector2(at.x - pipe.global_position.x, at.z - pipe.global_position.z).length() < 0.2 and at.y > howard.global_position.y + 1.2), "both gloves are on the pipe itself (%s)" % str(gloves))

	# What it takes out of him.
	var spent: Array[float] = []
	for how: Array in [["", ""], ["move_forward", ""], ["move_forward", "grip_liners"]]:
		if not str(how[1]).is_empty():
			CaseState.gear[how[1]] = 1
		howard.high._climbed = 1.0
		howard.high.stamina = 1.0
		if not str(how[0]).is_empty():
			Input.action_press(how[0])
		await _frames(20)
		var before: float = howard.high.stamina
		await _frames(30)
		spent.append((before - howard.high.stamina) * 2.0)
		_let_go_of_everything()
	check(spent[0] > 0.0 and spent[1] > spent[0] * 3.0, "hanging on costs a little, and going up costs a lot (%s)" % str(spent))
	check(absf(spent[2] / spent[1] - 0.75) < 0.03, "a quarter less with resin on his gloves (%.2f)" % (spent[2] / spent[1]))
	CaseState.gear.erase("grip_liners")

	# How it sounds.
	howard.high._climbed = 1.0
	for left: Array in [[0.7, ""], [0.4, "breath"], [0.12, "pant"]]:
		_quiet_down()
		for node: Node in SoundBank.get_children():
			if node is AudioStreamPlayer:
				node.queue_free()
		await _frames(2)
		howard.high.stamina = left[0]
		howard.high._pant = 0.0
		await _frames(3)
		check(_hears("breath") == (left[1] == "breath") and _hears("pant") == (left[1] == "pant"), "at %d%%: %s" % [roundi(float(left[0]) * 100.0), "nothing" if str(left[1]).is_empty() else left[1]])
		check((howard.high.tremor() > 0.2) == (left[1] == "pant"), "and his hands %s" % ("shake" if left[1] == "pant" else "don't shake"))

	# Nothing left, near the top.
	for shoes: bool in [false, true]:
		if shoes:
			CaseState.gear["insoles"] = 1
		CaseState.health = 100.0
		howard._sore = 99.0
		howard.high.let_go(Vector3.ZERO)
		howard.global_position = pipe.point(7.2)
		howard.high.take_pipe(pipe, 7.2)
		await _frames(24)
		howard.high.stamina = 0.004
		await _until(func() -> bool: return howard.high.mode == HighMoves.Mode.NONE, 60)
		check(_hears("gasp") and not howard.hands.visible, "at nothing, a gasp, and both hands open")
		if not shoes:
			howard.high.take_pipe(pipe, howard.global_position.y - pipe.foot().y)
			await _frames(3)
			check(howard.high.mode == HighMoves.Mode.NONE and not howard.hands.visible, "and there's no catching it again on the way past")
		await _until(func() -> bool: return howard.is_on_floor(), 200)
		await _frames(3)
		var lost: float = 100.0 - CaseState.health
		check(absf(lost - (0.0 if shoes else CaseState.BAR * 2.0)) < 1.0, "seven meters of nothing: %s (%.0f)" % ["gel" if shoes else "two bars", lost])
	CaseState.gear.erase("insoles")
	CaseState.health = 100.0
	await _until(func() -> bool: return howard.high.stamina >= 1.0, 160)
	check(howard.high.stamina >= 1.0, "it comes back in a couple of seconds, with his feet on something")
	await _frames(70)
	check(not arms.is_up(), "and the bar goes")

	# The iced wire, dry. Then with resin. Then thinking better of it.
	var iced: WalkWire = line.wires[-1]
	await _try_the_tank(line)
	var far: float = iced.nearest(howard.global_position) / iced.length
	check(howard.high.stamina <= 0.01 and far > 0.5 and far < 0.8, "on nothing, he's done %d%% of the way" % roundi(far * 100.0))
	check(CaseState.thought("wire_long"), "and he'd heard it coming")
	await _until(func() -> bool: return howard.is_on_floor() and not howard.is_busy(), 700)
	CaseState.health = 100.0
	CaseState.gear["grip_liners"] = 1
	await _try_the_tank(line)
	check(howard.high.stamina <= 0.01 and iced.nearest(howard.global_position) < iced.length - 1.5, "resin gets him further, and not there (%.1f of %.1f m)" % [iced.nearest(howard.global_position), iced.length])
	CaseState.gear.erase("grip_liners")
	await _until(func() -> bool: return howard.is_on_floor() and not howard.is_busy(), 700)
	CaseState.health = 100.0
	await _get_on_perch(line.perches[0])
	howard.look_at_point(StreetLayout.ANCHORS["tank"][1])
	Input.action_press("move_forward")
	await _until(func() -> bool: return howard.high.stamina < HighMoves.WINDED, 900)
	Input.action_release("move_forward")
	Input.action_press("move_back")
	await _until(func() -> bool: return howard.high.mode != HighMoves.Mode.WIRE, 900)
	_let_go_of_everything()
	check(howard.high.perch == line.perches[0], "turning round when he's first out of breath gets him back to the pole")

	# From the cup to the tank, the whole way, on one coffee.
	howard.high.let_go(Vector3.ZERO)
	Input.action_release("move_back")
	var box: HonorBox = hub.get_node("HonorBox") as HonorBox
	await _reach_for(box.cup.global_position + Vector3.UP * 0.05, box.global_transform * Vector3(-0.24, 0.05, 1.1))
	check(howard.in_reach() == box.cup and box.cup._cup.visible, "there's a cup under the tap")
	await _tap("interact")
	check(not box.cup._cup.visible and howard._tool_hand.visible, "and then it's in his hand")
	check(arms.surge_line() == "CAFFEINATED" and is_equal_approx(howard.high.pool(), 1.75) and howard.high.warm > 59.0, "a minute of it, and three quarters as much again (%.0f s)" % howard.high.warm)
	howard.hold(true)
	var paused: float = howard.high.warm
	await _frames(60)
	howard.hold(false)
	check(is_equal_approx(howard.high.warm, paused), "it keeps while somebody has him talking")
	check(CaseState.marks.has("coffee"), "the case knows")
	await _frames(300)
	check(box.cup._cup.visible and box.cup.enabled, "somebody pours another")
	var pole: Climbable = null
	for node: Node in get_tree().get_nodes_in_group(&"climbable"):
		if (node as Climbable).perch == line.perches[0]:
			pole = node as Climbable
	await _stand(pole.foot() + Vector3.UP * 0.05)
	howard.high.tap()
	Input.action_press("move_forward")
	await _until(func() -> bool: return howard.high.mode == HighMoves.Mode.PERCH, 600)
	_let_go_of_everything()
	await _frames(50)
	howard.look_at_point(StreetLayout.ANCHORS["tank"][1])
	Input.action_press("move_forward")
	await _until(func() -> bool: return howard.high.mode == HighMoves.Mode.NONE, 1500)
	_let_go_of_everything()
	var over: float = howard.high.stamina
	await _frames(20)
	check(howard.is_on_floor() and howard.global_position.y > 12.9 and over > 0.1, "that's the tank, with some to spare (%.2f, %.0f s of coffee)" % [over, howard.high.warm])
	howard.high.warm = 0.02
	await _frames(4)
	check(howard.high.stamina <= 1.0 and arms.surge_line().is_empty(), "then it wears off")
	howard.eat(5.0)
	check(arms.surge_line() == "WELL FED", "a slice does the same, and isn't coffee")
	check(not CaseState.to_save().has("surge_left"), "nobody keeps a cup overnight")


## Gus, that way, waiting for the steam.
func _scamper(to: Vector2) -> void:
	var crawl: GusCrawl = hub.lockup.crawl
	for i: int in 1500:
		if crawl.player == null:
			break
		var at: Vector3 = crawl.player.global_position
		var left: Vector2 = to - Vector2(at.x, at.z)
		if left.length() < 0.14:
			break
		crawl.player.look(atan2(-left.x, -left.y))
		var held: bool = false
		for node: Node in get_tree().get_nodes_in_group(&"steam_puffs"):
			var puff: SteamPuff = node as SteamPuff
			var ahead: float = (puff.global_position.z - at.z) * signf(left.y)
			var t: float = fmod(puff._time, SteamPuff.EVERY)
			if absf(puff.global_position.x - at.x) < 1.45 and absf(left.y) > ahead and ahead > 0.3 and ahead < 0.55 and (t < SteamPuff.WARNS + SteamPuff.BLOWS or t > SteamPuff.EVERY - 1.0):
				held = true
		if held:
			Input.action_release("move_forward")
		else:
			Input.action_press("move_forward")
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _frames(4)


## Stands him at `from` with whatever is at `thing` under the dot.
func _reach_for(thing: Vector3, from: Vector3) -> void:
	await _stand(from)
	howard.look_at_point(thing)
	await _frames(3)


# ------------------------------------------------------------------- helpers
func check(good: bool, what: String) -> void:
	_checks += 1
	if not good:
		_fails += 1
		printerr("FAIL  ", what)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _until(done: Callable, most: int) -> void:
	for i: int in most:
		if done.call():
			return
		await get_tree().physics_frame


func _stand(at: Vector3) -> void:
	howard.velocity = Vector3.ZERO
	howard.global_position = at
	await _frames(12)


func _walk(from: Vector3, toward: Vector3, frames: int) -> void:
	await _stand(from)
	howard.look_at_point(howard.eye_position() + toward)
	Input.action_press("move_forward")
	await _frames(frames)
	Input.action_release("move_forward")
	await _frames(8)


func _tap(action: String) -> void:
	for down: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _mantle(from: Vector3, toward: Vector3) -> void:
	await _stand(from)
	howard.look_at_point(howard.eye_position() + toward)
	Input.action_press("move_forward")
	await _frames(14)
	Input.action_press("jump")
	await _frames(3)
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(60)


func _hold_toward(toward: Vector3, done: Callable, most: int) -> void:
	howard.look_at_point(howard.eye_position() + toward)
	Input.action_press("move_forward")
	await _frames(20)
	await _until(done, most)
	Input.action_release("move_forward")
	await _frames(10)


func _follow(to: SpirePerch, toward: Vector3) -> void:
	await _hold_toward(toward, func() -> bool: return howard.high.perch == to, 1100)


func _speed() -> float:
	return Vector2(howard.velocity.x, howard.velocity.z).length()


func _let_go_of_everything() -> void:
	for action: String in ["move_forward", "run", "interact", "jump"]:
		Input.action_release(action)
