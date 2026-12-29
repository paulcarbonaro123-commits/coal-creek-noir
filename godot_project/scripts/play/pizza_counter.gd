class_name PizzaCounter
extends Interactable
## The floured end of Sal's counter. E, wash your hands, and there's a ticket. Five tickets and Sal says that's enough. The pay is honest, and there's a slice at the end of every one.

signal closed

const TICKETS: int = 5
## A slice is as good as two cups of coffee.
const SLICE_WARMS: float = 90.0

var logic: PizzaLogic = null

var _howard: Howard
var _layer: CanvasLayer
var _card: Control
var _over: float = -1.0
var _flash: float = 0.0


func _ready() -> void:
	super()
	used.connect(open_ticket)
	set_process(false)
	set_process_unhandled_input(false)


func open_ticket(by: Howard) -> void:
	if logic != null:
		return
	if CaseState.pizzas >= TICKETS:
		CaseState.say("pizza_enough")
		by.drink_coffee(SLICE_WARMS)
		return
	_howard = by
	by.hold(true)
	logic = PizzaLogic.new(CaseState.pizzas * 5 + 2)
	_over = -1.0
	CaseState.say("pizza_ticket")
	_layer = CanvasLayer.new()
	_layer.layer = 9
	add_child(_layer)
	_card = Control.new()
	_card.set_anchors_preset(Control.PRESET_CENTER)
	_card.draw.connect(_draw_it)
	_layer.add_child(_card)
	set_process(true)
	set_process_unhandled_input(true)


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 2.0)
	_card.scale = Vector2.ONE * _card.get_viewport_rect().size.y / 900.0
	_card.queue_redraw()
	if _over >= 0.0:
		_over -= delta
		if _over < 0.0:
			_close(true)
		return
	var before: PizzaLogic.Step = logic.step
	logic.tick(delta, Input.is_action_pressed("interact"))
	if before == PizzaLogic.Step.OVEN and logic.step == PizzaLogic.Step.DONE:
		_finish()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("walk_away") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close(false)
		return
	if _over >= 0.0:
		return
	if event.is_action_released("interact") and logic.step == PizzaLogic.Step.SAUCE:
		logic.done_pouring()
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if logic.step == PizzaLogic.Step.TOSS:
			_flash = logic.toss()
			SoundBank.play_flat("step_dirt", -8.0, 0.8 + _flash * 0.4)
		elif logic.step == PizzaLogic.Step.OVEN:
			logic.take_out()
			if logic.step == PizzaLogic.Step.DONE:
				_finish()
	elif logic.step == PizzaLogic.Step.TOPPINGS:
		for i: int in PizzaLogic.TOPPINGS.size():
			if event.is_action_pressed("choice_%d" % (i + 1)):
				get_viewport().set_input_as_handled()
				logic.top_with(i)
				SoundBank.play_flat("chew", -12.0, 1.2)


func _finish() -> void:
	SoundBank.play_flat("clang", -12.0, 1.3)
	CaseState.pizzas += 1
	CaseState.earn(logic.pay())
	SoundBank.play_flat("coin", -6.0)
	CaseState.say(logic.verdict())
	_over = 2.4


func _close(paid: bool) -> void:
	if logic == null:
		return
	logic = null
	set_process(false)
	set_process_unhandled_input(false)
	_layer.queue_free()
	_howard.hold(false)
	if paid:
		_howard.drink_coffee(SLICE_WARMS)
		CaseState.think_once("slice")
		SaveManager.save_soon()
	closed.emit()


func _draw_it() -> void:
	if logic == null:
		return
	var font: Font = _card.get_theme_default_font()
	var step: PizzaLogic.Step = logic.step
	_card.draw_rect(Rect2(-430, 60, 860, 330), Color(0.045, 0.04, 0.035, 0.88))
	_card.draw_rect(Rect2(-430, 60, 860, 330), Color("6e5430"), false, 1.5)
	# The ticket, on its spike.
	_card.draw_rect(Rect2(-404, 84, 176, 280), Color("d8cfb4"))
	_card.draw_string(font, Vector2(-404, 116), "TICKET %d" % (CaseState.pizzas + (0 if _over >= 0.0 else 1)), HORIZONTAL_ALIGNMENT_CENTER, 176, 20, Color("7a2a1e"))
	for i: int in logic.ticket.size():
		_card.draw_string(font, Vector2(-392, 152 + i * 28), PizzaLogic.TOPPINGS[logic.ticket[i]], HORIZONTAL_ALIGNMENT_LEFT, 160, 20, Color("2a221c"))
	_card.draw_string(font, Vector2(-392, 230), "Don't be long.", HORIZONTAL_ALIGNMENT_LEFT, 160, 14, Color("2a221c", 0.7))
	# The pie.
	var o: Vector2 = Vector2(-90, 224)
	var grown: float = 62.0 + 18.0 * logic.tosses.size() + (logic.swing * 10.0 if step == PizzaLogic.Step.TOSS else 0.0)
	var lift: float = logic.swing * 26.0 if step == PizzaLogic.Step.TOSS else 0.0
	var crust: Color = Color("e6d6b0").lerp(Color("c98a3c"), clampf(logic.baked / PizzaLogic.GOLDEN.x, 0.0, 1.0)).lerp(Color("241510"), clampf((logic.baked - PizzaLogic.GOLDEN.y) / 2.4, 0.0, 1.0))
	_card.draw_circle(o + Vector2(3, 6 + lift * 0.5), grown, Color(0, 0, 0, 0.35), true, -1.0, true)
	_card.draw_circle(o - Vector2(0, lift), grown, crust, true, -1.0, true)
	if logic.sauce > 0.0:
		_card.draw_circle(o, (grown - 12.0) * sqrt(logic.sauce), Color("a8301e").lerp(Color("2a100c"), clampf((logic.baked - PizzaLogic.GOLDEN.y) / 2.4, 0.0, 1.0)), true, -1.0, true)
	var colors: Array[Color] = [Color("4f8a34"), Color("b8a488"), Color("6a2a1c"), Color("d8c4d8")]
	for k: int in logic.chosen.size():
		for i: int in 9:
			_card.draw_circle(o + Vector2.from_angle(i * 2.4 + k * 1.1) * (14.0 + i * 8.0), 6.5, colors[logic.chosen[k]], true, -1.0, true)
	var x: float = 70.0
	match step:
		PizzaLogic.Step.TOSS:
			_line(font, "THROW IT", "[E] Catch it in the middle   %d of %d" % [logic.tosses.size() + 1, PizzaLogic.TOSSES])
			_gauge(Rect2(x, 190, 320, 20), PizzaLogic.CATCH, logic.swing, false)
		PizzaLogic.Step.SAUCE:
			_line(font, "SAUCE", "Hold [E], and let go when it's enough")
			_gauge(Rect2(x, 190, 320, 20), PizzaLogic.LADLE, logic.sauce, true)
		PizzaLogic.Step.TOPPINGS:
			_line(font, "WHAT DID SHE ASK FOR?", "")
			for i: int in PizzaLogic.TOPPINGS.size():
				_card.draw_string(font, Vector2(x, 190 + i * 32), "[%d]  %s" % [i + 1, PizzaLogic.TOPPINGS[i]], HORIZONTAL_ALIGNMENT_LEFT, 320, 21, Color("8a8070") if logic.chosen.has(i) else Color("d8d0bc"))
		PizzaLogic.Step.OVEN:
			_line(font, "IN THE FIRE", "[E] Take it out when it's gold")
			_gauge(Rect2(x, 190, 320, 20), PizzaLogic.GOLDEN / PizzaLogic.CHAR, logic.baked / PizzaLogic.CHAR, true)
		PizzaLogic.Step.DONE:
			_line(font, "%d BRASS SCRIP" % logic.pay(), "And a slice for the cook")
	_card.draw_string(font, Vector2(x, 366), "[SPACE] Take the apron off", HORIZONTAL_ALIGNMENT_LEFT, 320, 14, Color("cfc7b4", 0.6))


func _line(font: Font, title: String, how: String) -> void:
	_card.draw_string(font, Vector2(70, 120), title, HORIZONTAL_ALIGNMENT_LEFT, 340, 25, Color("e2b96a").lerp(Color.WHITE, _flash))
	_card.draw_string(font, Vector2(70, 150), how, HORIZONTAL_ALIGNMENT_LEFT, 340, 16, Color("cfc7b4"))


func _gauge(box: Rect2, band: Vector2, at: float, fills: bool) -> void:
	_card.draw_rect(box, Color(0, 0, 0, 0.6))
	_card.draw_rect(Rect2(box.position + Vector2(box.size.x * band.x, 0), Vector2(box.size.x * (band.y - band.x), box.size.y)), Color("7a8a3c", 0.75))
	if fills:
		_card.draw_rect(Rect2(box.position + Vector2(0, 5), Vector2(box.size.x * clampf(at, 0.0, 1.0), box.size.y - 10)), Color("d8a24a"))
	var mark: float = box.position.x + box.size.x * clampf(at, 0.0, 1.0)
	_card.draw_line(Vector2(mark, box.position.y - 6), Vector2(mark, box.end.y + 6), Color("f0e6cc"), 3.0)
	_card.draw_rect(box, Color("6e5430"), false, 1.5)
