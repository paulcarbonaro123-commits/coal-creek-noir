class_name PokerDice
extends DiceCrate
## Poker dice on a crate behind somebody's truck, by the footbridge. Five dice, three brass and two bone. One throw, keep what you like, throw the rest again, and it
## pays off the card.

enum Phase { AWAY, WAGER, ROLL, HOLD, PAY }

var phase: Phase = Phase.AWAY
var stake_at: int = 0
var held: Array[bool] = [false, false, false, false, false]

var _marks: Array[MeshInstance3D] = []


func _ready() -> void:
	_build([GearModels.brass_die, GearModels.bone_die, GearModels.brass_die, GearModels.bone_die, GearModels.brass_die])
	for i: int in _dice.size():
		var mark: MeshInstance3D = MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0.034, 0), Vector2(0.038, 0.0008), Vector2(0.034, 0.0016)]), 26), PBRMaterialLibrary.glow(Color("e0a44a"), 0.9))
		mark.visible = false
		add_child(mark)
		_marks.append(mark)
	Interactable.ball(self, 0.5, Vector3(0, TOP + 0.1, 0)).used.connect(sit)


func _is_rolling() -> bool:
	return phase == Phase.ROLL


func table_view() -> Transform3D:
	var eye: Vector3 = global_transform * Vector3(0, TOP + 0.8, 0.6)
	return Transform3D(Basis.IDENTITY, eye).looking_at(global_transform * Vector3(0, TOP, -0.01), Vector3.UP)


func sit(howard: Howard) -> void:
	if phase != Phase.AWAY:
		return
	if is_shut():
		CaseState.say("heat_dealer")
		return
	if CaseState.scrip < PokerDiceLogic.STAKES[0]:
		CaseState.say("tailgate_broke")
		return
	phase = Phase.WAGER
	CaseState.say("tailgate")
	_sit_down(howard)
	change_stake(0)


func leave() -> void:
	if phase == Phase.AWAY:
		return
	phase = Phase.AWAY
	_cup.position = _cup_rest()
	_let_go()
	_get_up()


func stake() -> int:
	return PokerDiceLogic.STAKES[stake_at]


func change_stake(by: int) -> void:
	stake_at = clampi(stake_at + by, 0, PokerDiceLogic.STAKES.size() - 1)
	while stake_at > 0 and stake() > CaseState.scrip:
		stake_at -= 1
	SoundBank.play_at("coin", global_position + Vector3.UP * TOP, -14.0, 1.2)
	var card: PackedStringArray = PackedStringArray()
	for hand: int in range(PokerDiceLogic.Hand.FIVE, PokerDiceLogic.Hand.NOTHING, -1):
		card.append("%s   %d" % [PokerDiceLogic.NAMES[hand].to_lower(), PokerDiceLogic.pays(stake(), hand as PokerDiceLogic.Hand)])
	card.append_array(PackedStringArray(["", "[A] [D] Five, ten or twenty", "[E] Throw", "[SPACE] Walk away"]))
	card_changed.emit("WAGER: %d" % stake(), card)


func roll() -> void:
	if phase != Phase.WAGER or not CaseState.spend_scrip(stake()):
		return
	phase = Phase.ROLL
	var sitting: int = _sitting
	_let_go()
	SoundBank.play_at("coin", global_position + Vector3.UP * TOP, -4.0)
	card_changed.emit("ON THE CRATE: %d" % stake(), PackedStringArray(["[SPACE] Walk away, and leave it"]))
	await _shake(1.0)
	if sitting != _sitting:
		return
	await _tumble(1.0)
	if sitting != _sitting:
		return
	last_throw = values()
	phase = Phase.HOLD
	CaseState.say_if_quiet("tailgate_hold")
	_show_hold()


## 1 to 5, or a click: that one stays where it is.
func hold_die(i: int) -> void:
	if phase != Phase.HOLD or i < 0 or i >= _dice.size():
		return
	held[i] = not held[i]
	SoundBank.play_at("dice_wood", _dice[i].global_position, -10.0, 1.1)
	_show_hold()


## The rest go back in the cup. Keeping all five is a throw too.
func throw_again() -> void:
	if phase != Phase.HOLD:
		return
	phase = Phase.ROLL
	var sitting: int = _sitting
	var again: Array[RigidBody3D] = []
	for i: int in _dice.size():
		if held[i]:
			_dice[i].freeze = true
		else:
			again.append(_dice[i])
	card_changed.emit("ON THE CRATE: %d" % stake(), PackedStringArray(["[SPACE] Walk away, and leave it"]))
	if not again.is_empty():
		await _shake(1.0, again)
		if sitting != _sitting:
			return
		await _tumble(1.0, again)
		if sitting != _sitting:
			return
	last_throw = values()
	_settle()
	await _pause(2.4)
	if sitting != _sitting:
		return
	_let_go()
	if CaseState.scrip < PokerDiceLogic.STAKES[0]:
		leave()
		return
	phase = Phase.WAGER
	change_stake(0)


func _settle() -> void:
	phase = Phase.PAY
	var hand: PokerDiceLogic.Hand = PokerDiceLogic.read(last_throw)
	var back: int = PokerDiceLogic.pays(stake(), hand)
	if back > 0:
		CaseState.win(back, stake())
		SoundBank.play_at("coin", global_position + Vector3.UP * TOP, 0.0)
	else:
		CaseState.lose(stake())
	CaseState.say("tailgate_" + PokerDiceLogic.LINES[hand])
	card_changed.emit(PokerDiceLogic.NAMES[hand], PackedStringArray([_faces(), "PAID: %d" % back if back > 0 else "GONE"]))


func _show_hold() -> void:
	for i: int in _dice.size():
		_marks[i].visible = held[i]
		_marks[i].global_position = _dice[i].global_position - global_basis.y * (DIE * 0.5 - 0.001)
	card_changed.emit(PokerDiceLogic.NAMES[PokerDiceLogic.read(last_throw)], PackedStringArray([_faces(), "[1] to [5], or a click: keep that one", "[E] Throw the rest", "[SPACE] Walk away, and leave it"]))


## Left to right as they were counted, with the kept ones in brackets.
func _faces() -> String:
	var out: PackedStringArray = PackedStringArray()
	for i: int in last_throw.size():
		out.append("[ %d ]" % last_throw[i] if held[i] else "  %d  " % last_throw[i])
	return " ".join(out)


func _let_go() -> void:
	held.fill(false)
	for i: int in _dice.size():
		_dice[i].freeze = false
		_marks[i].visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("walk_away") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		leave()
	elif phase == Phase.WAGER:
		if event.is_action_pressed("move_right") or event.is_action_pressed("wager_up"):
			change_stake(1)
		elif event.is_action_pressed("move_left") or event.is_action_pressed("wager_down"):
			change_stake(-1)
		elif event.is_action_pressed("interact") or event.is_action_pressed("fire"):
			roll()
	elif phase == Phase.HOLD:
		for i: int in _dice.size():
			if event.is_action_pressed("choice_%d" % (i + 1)):
				hold_die(i)
				return
		if event.is_action_pressed("interact"):
			throw_again()
		elif event.is_action_pressed("fire") and event is InputEventMouseButton:
			hold_die(_die_under((event as InputEventMouseButton).position))


func _die_under(point: Vector2) -> int:
	var best: int = -1
	var closest: float = 46.0
	for i: int in _dice.size():
		var off: float = _camera.unproject_position(_dice[i].global_position).distance_to(point)
		if off < closest:
			closest = off
			best = i
	return best
