class_name WorkbenchPanel
extends CanvasLayer
## The machinist's bench, laid out: four trays along the top, what is in the open one on the left, and the piece itself turning under a lamp on the right.
## A, D or 1 to 4 change tray, W and S move down it, E pays, Space walks away. The mouse does all of it too.

signal wanted(offer: int)
signal left

const AMBER: Color = Color("e2b96a")
const BONE: Color = Color("cfc7b4")
const FADED: Color = Color("857c6b")

## The place this bench is in: see MachinistBench.is_here().
var place: String = "marrow_creek"
var tab: int = 0
## Index into MachinistBench.OFFERS.
var chosen: int = 0

var _purse: Label
var _tabs: Array[Button] = []
var _rows: VBoxContainer
var _name: Label
var _does: Label
var _price: Label
var _view: SubViewport
var _table: Node3D
var _model: Node3D
var _shown: String = ""
var _sheet: StyleBoxFlat


func _ready() -> void:
	layer = 6
	visible = false
	set_process(false)
	set_process_unhandled_input(false)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.01, 0.008, 0.006, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var frame: PanelContainer = PanelContainer.new()
	frame.anchor_left = 0.12
	frame.anchor_right = 0.88
	frame.anchor_top = 0.09
	frame.anchor_bottom = 0.8
	_sheet = StyleBoxFlat.new()
	_sheet.bg_color = Color(0.052, 0.045, 0.038, 0.95)
	_sheet.border_color = Color("6e5430")
	_sheet.set_border_width_all(2)
	_sheet.set_corner_radius_all(4)
	_sheet.set_content_margin_all(26)
	_sheet.shadow_color = Color(0, 0, 0, 0.6)
	_sheet.shadow_size = 18
	frame.add_theme_stylebox_override("panel", _sheet)
	add_child(frame)
	var page: VBoxContainer = VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	frame.add_child(page)

	var head: HBoxContainer = HBoxContainer.new()
	page.add_child(head)
	var title: Label = _label("DR. SQUIP" if place == MachinistBench.DOCTOR else "THE BENCH", 34, AMBER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_purse = _label("", 26, Color("d9b25e"))
	head.add_child(_purse)

	var strip: HBoxContainer = HBoxContainer.new()
	strip.add_theme_constant_override("separation", 8)
	page.add_child(strip)
	for i: int in MachinistBench.tabs_at(place).size():
		var button: Button = _button("%d   %s" % [i + 1, MachinistBench.tabs_at(place)[i]], 19)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(show_tab.bind(i))
		strip.add_child(button)
		_tabs.append(button)

	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	page.add_child(body)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.size_flags_stretch_ratio = 1.0
	_rows.add_theme_constant_override("separation", 10)
	body.add_child(_rows)
	var right: VBoxContainer = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.25
	body.add_child(right)
	var box: SubViewportContainer = SubViewportContainer.new()
	box.stretch = true
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(box)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	box.add_child(_view)
	# Tipped toward him a little, so flat things show their faces.
	var tray: Node3D = EvolutionCutscene.stage(_view)
	tray.rotation.x = 0.42
	_table = Node3D.new()
	tray.add_child(_table)
	_name = _label("", 25, AMBER)
	_does = _label("", 18, BONE)
	_does.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_price = _label("", 19, BONE)
	for line: Label in [_name, _does, _price]:
		right.add_child(line)
	page.add_child(_label("[A] [D] Tray     [W] [S] Piece     [E] Pay for it     [SPACE] Walk away", 15, FADED))


func open() -> void:
	visible = true
	set_process(true)
	set_process_unhandled_input(true)
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	show_tab(tab)


func close() -> void:
	visible = false
	set_process(false)
	set_process_unhandled_input(false)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func show_tab(which: int) -> void:
	tab = posmod(which, MachinistBench.tabs_at(place).size())
	chosen = _in_tab()[0]
	SoundBank.play_flat("cassette", -18.0, 1.2)
	refresh()


func choose(offer: int) -> void:
	chosen = offer
	SoundBank.play_flat("cassette", -22.0, 1.5)
	refresh()


## Draws whatever is true now.
func refresh() -> void:
	_purse.text = "%d  brass scrip" % CaseState.scrip
	for i: int in _tabs.size():
		_dress(_tabs[i], i == tab, AMBER if i == tab else FADED)
	for old: Node in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	for offer: int in _in_tab():
		var spec: Dictionary = MachinistBench.OFFERS[offer]
		var button: Button = _button("%s\n%s" % [spec["name"], _state(spec)], 19)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 74
		_dress(button, offer == chosen, BONE if MachinistBench.is_open(spec) else FADED)
		button.pressed.connect(_clicked.bind(offer))
		_rows.add_child(button)
	var now: Dictionary = MachinistBench.OFFERS[chosen]
	_name.text = now["name"]
	_does.text = now["does"]
	_price.text = _state(now) + ("     [E] Pay for it" if _can_pay(now) else "")
	_price.add_theme_color_override("font_color", AMBER if _can_pay(now) else FADED)
	_put_on_table(now["model"])


func _process(delta: float) -> void:
	_table.rotation.y += delta * 0.7


func _unhandled_input(event: InputEvent) -> void:
	var used: bool = true
	if event.is_action_pressed("walk_away") or event.is_action_pressed("pause"):
		left.emit()
	elif event.is_action_pressed("interact"):
		wanted.emit(chosen)
	elif event.is_action_pressed("move_right"):
		show_tab(tab + 1)
	elif event.is_action_pressed("move_left"):
		show_tab(tab - 1)
	elif event.is_action_pressed("move_back"):
		_step(1)
	elif event.is_action_pressed("move_forward"):
		_step(-1)
	else:
		used = false
		for i: int in MachinistBench.tabs_at(place).size():
			if event.is_action_pressed("choice_%d" % (i + 1)):
				show_tab(i)
				used = true
	if used:
		get_viewport().set_input_as_handled()


func _step(by: int) -> void:
	var here: Array[int] = _in_tab()
	choose(here[posmod(here.find(chosen) + by, here.size())])


## The first click looks, the second one pays.
func _clicked(offer: int) -> void:
	if offer == chosen:
		wanted.emit(offer)
	else:
		choose(offer)


func _in_tab() -> Array[int]:
	var out: Array[int] = []
	for i: int in MachinistBench.OFFERS.size():
		if MachinistBench.OFFERS[i]["tab"] == tab and MachinistBench.is_here(MachinistBench.OFFERS[i], place):
			out.append(i)
	return out


func _can_pay(spec: Dictionary) -> bool:
	return MachinistBench.is_open(spec) and not MachinistBench.is_done(spec) and CaseState.scrip >= MachinistBench.price_of(spec)


func _state(spec: Dictionary) -> String:
	if MachinistBench.is_done(spec):
		return "%s in his pocket" % ("Three" if spec["gear"] == "decoy" else "Two") if spec["gear"] in ["decoy", "medkit"] else ("Bought" if spec["tab"] == 4 or place == MachinistBench.DOCTOR else "Fitted")
	if not MachinistBench.is_open(spec):
		return spec["wants"]
	return "%d scrip%s" % [MachinistBench.price_of(spec), "     (%d in his pocket)" % CaseState.medkits if spec["gear"] == "medkit" and CaseState.medkits > 0 else ""]


func _put_on_table(slot: String) -> void:
	if slot == _shown:
		return
	_shown = slot
	if _model != null:
		_model.queue_free()
	_model = PropLoader.spawn(slot, _table, EvolutionCutscene.stand_in(slot))
	EvolutionCutscene.center(_model, 0.3, 0.0)


func _label(words: String, size: int, color: Color) -> Label:
	var out: Label = Label.new()
	out.text = words
	out.add_theme_font_size_override("font_size", size)
	out.add_theme_color_override("font_color", color)
	return out


func _button(words: String, size: int) -> Button:
	var out: Button = Button.new()
	out.text = words
	out.focus_mode = Control.FOCUS_NONE
	out.add_theme_font_size_override("font_size", size)
	return out


func _dress(button: Button, lit: bool, ink: Color) -> void:
	var look: StyleBoxFlat = StyleBoxFlat.new()
	look.bg_color = Color(0.17, 0.125, 0.07, 0.95) if lit else Color(0.09, 0.078, 0.065, 0.9)
	look.border_color = AMBER if lit else Color("3b3125")
	look.border_width_left = 4 if lit else 1
	look.border_width_bottom = 1
	look.set_corner_radius_all(2)
	look.set_content_margin_all(10)
	for state: String in ["normal", "pressed", "hover"]:
		button.add_theme_stylebox_override(state, look)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, ink)
