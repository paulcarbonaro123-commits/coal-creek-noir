extends Node
## Plays the hub with real input and real physics, headless. Each part starts from a fresh scene and needs none of the others, so they can run side by side:
## godot --headless --fixed-fps 60 --path godot_project res://tests/smoke.tscn -- movement
## Parts: movement, climbing, tapes, kick, goon, table, bench, menus, art. No name runs them all.

const PARTS: Array[String] = ["movement", "climbing", "tapes", "kick", "goon", "table", "bench", "menus", "art"]

var hub: MarrowCreekHub
var howard: Howard
var _fails: int = 0
var _checks: int = 0


func _ready() -> void:
	var wanted: Array[String] = []
	for arg: String in OS.get_cmdline_user_args():
		if PARTS.has(arg):
			wanted.append(arg)
	if wanted.is_empty():
		wanted = PARTS
	for part: String in wanted:
		await _fresh()
		await call("_part_" + part)
		_let_go_of_everything()
		hub.queue_free()
		await _frames(3)
	print("smoke [%s]: %d checks, %d failed" % [", ".join(PackedStringArray(wanted)), _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _fresh() -> void:
	CaseState.reset()
	get_tree().paused = false
	hub = (load("res://scenes/marrow_creek_hub.tscn") as PackedScene).instantiate() as MarrowCreekHub
	add_child(hub)
	# SoundBank and the cutscene look for the scene the player is in.
	howard = hub.howard
	await _frames(20)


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
	Input.action_press("interact")
	await _frames(40)
	check(howard.climbing == null, "bare hands don't hold a frozen pipe")
	Input.action_release("interact")
	await _frames(5)
	CaseState.gloves = true
	Input.action_press("interact")
	await _frames(4)
	check(howard.climbing == null, "he has to hold it")
	await _frames(20)
	check(howard.climbing == pipe, "with the gloves he takes hold")
	await _until(func() -> bool: return howard.global_position.y > 3.0, 300)
	Input.action_release("interact")
	var high: float = howard.global_position.y
	await _frames(20)
	check(howard.global_position.y < high - 0.4, "letting go slides him down")
	Input.action_press("interact")
	await _until(func() -> bool: return howard.climbing == null and not howard.is_busy(), 700)
	Input.action_release("interact")
	await _frames(30)
	check(howard.global_position.y > 8.0 and howard.is_on_floor(), "and he gets to the roof (%s)" % howard.global_position)

	CaseState.gloves = false
	var ladder: Climbable = hub.get_node("FireEscape") as Climbable
	await _stand(ladder.foot() + Vector3.UP * 0.05)
	howard.look_at_point(ladder.global_position + Vector3.UP * 3.0)
	Input.action_press("interact")
	await _until(func() -> bool: return howard.global_position.y > 3.9 and howard.climbing == null and not howard.is_busy(), 500)
	Input.action_release("interact")
	await _frames(20)
	check(howard.global_position.y > 3.9 and howard.is_on_floor(), "a ladder needs no gloves (%s)" % howard.global_position)
	await _walk(howard.global_position, Vector3(0, 0, -1), 130)
	await _walk(howard.global_position, Vector3(-1, 0, 0), 60)
	check(howard.global_position.y > 3.9 and howard.global_position.x < -4.6, "the catwalk joins up (%s)" % howard.global_position)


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


func _part_goon() -> void:
	var goon: StreetGoon = hub.get_node("People/Lookout") as StreetGoon
	await _frames(30)
	check(goon.state == StreetGoon.State.IDLE and absf(goon.global_position.y) < 0.1, "he stands by his barrel")
	await _stand(Vector3(-3.0, 0.05, -15.5))
	howard.look_at_point(goon.global_position)
	await _frames(20)
	check(goon.state == StreetGoon.State.IDLE, "and doesn't see what is behind him")
	CaseState.make_noise(howard.global_position, 12.0)
	check(goon.state == StreetGoon.State.SUSPICIOUS, "but he hears it")
	await _until(func() -> bool: return goon.state == StreetGoon.State.ALERT, 240)
	check(goon.state == StreetGoon.State.ALERT, "turns round, and there's Howard")
	check(not howard.arc_flash(), "no flash without the ballast")
	CaseState.gear["lamp"] = 2
	CaseState.gear["arc_flash"] = 1
	howard.look_at_point(goon.global_position + Vector3.UP * 1.5)
	await _tap("arc_flash")
	check(goon.state == StreetGoon.State.DAZZLED, "the flash blinds him")
	var stuck: Vector3 = goon.global_position
	await _frames(200)
	check(goon.global_position.distance_to(stuck) < 0.4, "and he stays where he is")
	await _until(func() -> bool: return goon.state == StreetGoon.State.ALERT, 500)
	var was: Vector3 = howard.global_position
	await _until(func() -> bool: return howard.global_position.distance_to(was) > 0.5, 400)
	check(howard.global_position.distance_to(was) > 0.5, "and gets shoved")
	CaseState.moves.append("kick")
	await _stand(goon.global_position + Vector3(0, 0.05, -1.3))
	howard.look_at_point(goon.global_position + Vector3.UP)
	var stood: Vector3 = goon.global_position
	await _tap("kick")
	await _frames(14)
	check(goon.state == StreetGoon.State.STAGGERED and goon.linear_velocity.length() > 2.0, "a boot sends him back (%.1f m/s)" % goon.linear_velocity.length())
	await _frames(50)
	check(goon.global_position.distance_to(stood) > 0.8, "%.1f m of him" % goon.global_position.distance_to(stood))
	await _until(func() -> bool: return goon.state != StreetGoon.State.STAGGERED, 500)
	check(goon.state != StreetGoon.State.STAGGERED, "and he gets up")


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


func _part_bench() -> void:
	var bench: MachinistBench = hub.bench
	check(CaseState.gear["revolver"] == 1 and CaseState.gear["lamp"] == 1, "he starts with the gun and a pocket lamp")
	howard.draw_revolver()
	check(howard.fire(), "and the gun works")
	await _at_the_bench()
	CaseState.scrip = 10
	await _tap("interact")
	check(howard.is_busy(), "the bench has a card")
	await _tap("choice_1")
	check(CaseState.gear["revolver"] == 1 and CaseState.scrip == 10, "ten isn't enough")
	CaseState.scrip = 200
	await _tap("choice_2")
	await _tap("choice_3")
	check(CaseState.scrip == 200, "no V3 before V2, and no mod for a lamp he hasn't found")
	await _tap("choice_1")
	check(CaseState.gear["revolver"] == 2 and CaseState.scrip == 170, "thirty buys the V2")
	await _frames(5)
	check(is_instance_valid(hub.cutscene) and howard.is_busy(), "and plays its cutscene")
	await _tap("walk_away")
	await _frames(4)
	check(not is_instance_valid(hub.cutscene) and not howard.is_busy() and CaseState.gear["revolver"] == 2, "Space skips it and changes nothing")
	await _tap("interact")
	await _tap("choice_1")
	check(CaseState.scrip == 170, "it can't be bought twice")
	await _tap("choice_2")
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
	check(loud.size() == 1 and loud[0] < 15.0, "and nobody across the street hears it")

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
	await _tap("choice_3")
	check(CaseState.gear["arc_flash"] == 1 and CaseState.scrip == 105, "twenty fits the ballast")
	await _frames(5)
	await _tap("walk_away")
	await _frames(4)
	var street_lamp: StreetLamp = hub.get_node("Lamps/StreetLamp3") as StreetLamp
	await _stand(Vector3(8.5, 0.1, 1.0))
	howard.look_at_point(street_lamp.flash_point())
	await _tap("arc_flash")
	check(is_zero_approx(street_lamp._light.light_energy), "the flash puts a street lamp out")
	await _frames(900)
	check(street_lamp._light.light_energy > 1.0, "and it comes back")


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
		if AssetManifest.find_model(AssetManifest.PROPS, slot).is_empty():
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
		check(absf(box.position.y) < 0.02 or box.get_center().length() < 0.02, "%s stands on its origin (%s)" % [slot, box.position])
		holder.queue_free()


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


func _speed() -> float:
	return Vector2(howard.velocity.x, howard.velocity.z).length()


func _let_go_of_everything() -> void:
	for action: String in ["move_forward", "run", "interact", "jump"]:
		Input.action_release(action)
