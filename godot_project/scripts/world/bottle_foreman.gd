class_name BottleForeman
extends StreetGoon
## Ambrose Tunn. He talks first. Then he comes, then he throws what's on the shelves and shouts for a boy with a whistle, and then he stops being careful. If the tables have been
## paying Howard all night, Tunn has been paying himself, and there's more of him.

enum Stage { TALK, FISTS, BOTTLES, LAST }

const FED: float = 1.4
const FED_PACE: float = 0.72
const SECOND: float = 0.66
const THIRD: float = 0.33
const THROWS_EVERY: float = 2.6
const THROWS_FROM: float = 3.2
const PAYS: int = 30

var stage: Stage = Stage.TALK

var _throw: float = 0.0
var _backup: Array[StreetGoon] = []


func _ready() -> void:
	character_id = "foreman"
	tier = 4
	super()
	CaseState.ledger_moved.connect(func(which: String) -> void:
		if which == "gluttony" and stage == Stage.TALK:
			hp = most_hp())


func most_hp() -> float:
	return super() * (FED if CaseState.feeds_gluttony() else 1.0)


func _chases_at() -> float:
	return super() + (0.6 if stage == Stage.LAST else 0.0)


func _hits_every() -> float:
	return super() * (FED_PACE if CaseState.feeds_gluttony() else 1.0) * (0.8 if stage == Stage.LAST else 1.0)


func _physics_process(delta: float) -> void:
	super(delta)
	var hud: Hud = get_tree().get_first_node_in_group(&"hud") as Hud
	if state == State.DOWN:
		return
	var fighting: bool = is_angry() or state in [State.STAGGERED, State.DAZZLED]
	if hud != null:
		hud.show_boss("AMBROSE TUNN" if fighting else "", hp / most_hp())
	if not fighting:
		return
	if stage == Stage.TALK:
		_enter(Stage.FISTS)
	elif stage == Stage.FISTS and hp < most_hp() * SECOND:
		_enter(Stage.BOTTLES)
	elif stage == Stage.BOTTLES and hp < most_hp() * THIRD:
		_enter(Stage.LAST)
	_throw -= delta
	var howard: Howard = _howard()
	if stage >= Stage.BOTTLES and state == State.AGGRO and _throw <= 0.0 and not howard.is_busy() and howard.global_position.distance_to(global_position) > THROWS_FROM and can_see(howard):
		_throw = THROWS_EVERY * (FED_PACE if CaseState.feeds_gluttony() else 1.0)
		_lob(howard)


func _enter(next: Stage) -> void:
	stage = next
	match next:
		Stage.FISTS:
			if CaseState.feeds_gluttony():
				CaseState.say("foreman_fed")
				_call(1)
		Stage.BOTTLES:
			CaseState.say("foreman_bottles")
			_call(1)
		Stage.LAST:
			CaseState.say("foreman_last")
			if CaseState.feeds_gluttony():
				_call(1)


## Boys from the back, with whistles.
func _call(how_many: int) -> void:
	for i: int in how_many:
		var boy: StreetGoon = StreetGoon.new()
		boy.character_id = "spotter"
		boy.tier = 1
		boy.territory = territory
		get_parent().add_child(boy)
		boy.global_position = _home + Vector3(-1.4 + _backup.size() * 1.3, 0.05, 1.6)
		boy._home = boy.global_position
		boy._lose_patience()
		_backup.append(boy)


func _lob(howard: Howard) -> void:
	_swing()
	var bottle: ThrownBottle = ThrownBottle.new()
	get_parent().add_child(bottle)
	add_collision_exception_with(bottle)
	bottle.global_position = global_position + Vector3.UP * 1.7 + _facing * 0.5
	var to: Vector3 = howard.eye_position() + Vector3.DOWN * 0.35 - bottle.global_position
	var time: float = clampf(to.length() / 11.0, 0.3, 1.1)
	bottle.linear_velocity = to / time + Vector3.UP * 9.8 * time * 0.5
	bottle.angular_velocity = Vector3(8, 2, 5)


func stand_down() -> void:
	super()
	stage = Stage.TALK
	for boy: StreetGoon in _backup:
		if is_instance_valid(boy):
			boy.queue_free()
	_backup.clear()


func _become(next: State) -> void:
	super(next)
	if next != State.DOWN or stage == Stage.TALK and CaseState.marks.has("foreman"):
		return
	var hud: Hud = get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null:
		hud.show_boss("", 0.0)
	for boy: StreetGoon in _backup:
		if is_instance_valid(boy) and boy.state != State.DOWN:
			boy.stand_down()
	CaseState.mark("foreman")
	CaseState.earn(PAYS)
	get_tree().create_timer(3.5, false).timeout.connect(func() -> void: CaseState.say("foreman_after"))
