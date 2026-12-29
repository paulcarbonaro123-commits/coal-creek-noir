class_name BrassDice
extends DiceCrate
## Four-five-six on a chalked crate, by the side road fence. Three Jolt dice, a leather cup, and whatever comes up is what is paid on.
## The node's +Z is the side Howard sits on.

enum Phase { AWAY, WAGER, ROLL, PAY }

const MOST_THROWS: int = 9

var phase: Phase = Phase.AWAY
var stake_at: int = 0


func _ready() -> void:
	_build([GearModels.brass_die, GearModels.brass_die, GearModels.brass_die])
	Interactable.ball(self, 0.5, Vector3(0, TOP + 0.1, 0)).used.connect(sit)


func _is_rolling() -> bool:
	return phase == Phase.ROLL


func table_view() -> Transform3D:
	var eye: Vector3 = global_transform * Vector3(0, TOP + 0.78, 0.62)
	return Transform3D(Basis.IDENTITY, eye).looking_at(global_transform * Vector3(0, TOP, -0.02), Vector3.UP)


func sit(howard: Howard) -> void:
	if phase != Phase.AWAY:
		return
	if is_shut():
		CaseState.say("heat_shooter")
		return
	if CaseState.scrip < BrassDiceLogic.STAKES[0]:
		CaseState.say("dice_broke")
		return
	phase = Phase.WAGER
	CaseState.say("dice")
	_sit_down(howard)
	_show_wager()


func leave() -> void:
	if phase == Phase.AWAY:
		return
	phase = Phase.AWAY
	_cup.position = _cup_rest()
	_get_up()


func stake() -> int:
	return BrassDiceLogic.STAKES[stake_at]


func change_stake(by: int) -> void:
	stake_at = clampi(stake_at + by, 0, BrassDiceLogic.STAKES.size() - 1)
	while stake_at > 0 and stake() > CaseState.scrip:
		stake_at -= 1
	SoundBank.play_at("coin", global_position + Vector3.UP * TOP, -14.0, 1.2)
	_show_wager()


func roll() -> void:
	if phase != Phase.WAGER or not CaseState.spend_scrip(stake()):
		return
	phase = Phase.ROLL
	var sitting: int = _sitting
	var bet: int = stake()
	SoundBank.play_at("coin", global_position + Vector3.UP * TOP, -4.0)
	CaseState.say("dice_roll")
	var his: int = await _throw_until_it_counts(1.0, "YOURS", bet)
	if sitting != _sitting:
		return
	var result: BrassDiceLogic.Result = BrassDiceLogic.Result.LOSE
	var line: String = "dice_123"
	if his == BrassDiceLogic.FOUR_FIVE_SIX:
		result = BrassDiceLogic.Result.WIN
		line = "dice_456"
	elif not BrassDiceLogic.is_over(his):
		CaseState.say("dice_point")
		await _pause(0.9)
		if sitting != _sitting:
			return
		var shooters: int = await _throw_until_it_counts(-1.0, "HIS", bet)
		if sitting != _sitting:
			return
		result = BrassDiceLogic.settle(his, shooters)
		line = ["dice_win", "dice_lose", "dice_tie"][result]
	pay(bet, result, line)
	await _pause(1.8)
	if sitting != _sitting:
		return
	if CaseState.scrip < BrassDiceLogic.STAKES[0]:
		leave()
		return
	phase = Phase.WAGER
	change_stake(0)


## Settles up, out loud.
func pay(bet: int, result: BrassDiceLogic.Result, line: String) -> void:
	phase = Phase.PAY
	var knows: bool = CaseState.favor("drop") == CaseState.Favor.DONE
	var back: int = BrassDiceLogic.pays(bet, result, knows)
	if back > 0:
		CaseState.win(back, bet)
		SoundBank.play_at("coin", global_position + Vector3.UP * TOP, 0.0)
	else:
		CaseState.lose(bet)
	CaseState.say("dice_tie_paid" if result == BrassDiceLogic.Result.TIE and knows else line)
	card_changed.emit("PAID: %d" % back if back > 0 else "GONE", PackedStringArray())


## Throws, and throws again while it comes to nothing. `side` is +1 from Howard's side of the crate and -1 from the other.
func _throw_until_it_counts(side: float, whose: String, bet: int) -> int:
	var sitting: int = _sitting
	for throw: int in MOST_THROWS:
		card_changed.emit("ON THE CRATE: %d" % bet, PackedStringArray(["%s ..." % whose, "[SPACE] Walk away, and leave it"]))
		await _shake(side)
		if sitting != _sitting:
			return 0
		await _tumble(side)
		if sitting != _sitting:
			return 0
		var value: int = BrassDiceLogic.worth(last_throw)
		card_changed.emit("ON THE CRATE: %d" % bet, PackedStringArray(["%s   %d  %d  %d" % [whose, last_throw[0], last_throw[1], last_throw[2]], "[SPACE] Walk away, and leave it"]))
		if value != BrassDiceLogic.NOTHING:
			return value
		if side > 0.0:
			CaseState.say_if_quiet("dice_nothing")
		await _pause(0.7)
		if sitting != _sitting:
			return 0
	return 1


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


func _show_wager() -> void:
	card_changed.emit("WAGER: %d    PAYS: %d" % [stake(), stake() * BrassDiceLogic.PAYOUT], PackedStringArray([
		"4-5-6 takes it. Then triples, then a pair and a point.", "1-2-3 loses it.", "[A] [D] Five, fifteen or thirty", "[E] Roll", "[SPACE] Walk away"]))
