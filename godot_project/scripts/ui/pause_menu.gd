class_name PauseMenu
extends CanvasLayer
## Esc. Graphics preset, smoothing, sound and mouse, and a few things for playtesting.

const AS_IT_COMES: String = "As it comes"
const NEW_CASE: String = "New Case (Reset)"

var save_button: Button
var load_button: Button
var new_button: Button
var travel_button: Button
var opening_button: Button
var signposts: CheckButton
## What the line at the top says, whether or not it's switched on.
var objective: Label

var _sure: bool = false
var _presets: OptionButton
var _smoothing: OptionButton
var _readout: Label
var _howard: Howard
var _environment: Environment
var _rig: EnvironmentRig
var weather_choice: OptionButton


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.01, 0.01, 0.015, 0.78)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.custom_minimum_size.x = 460
	stack.add_theme_constant_override("separation", 6)
	center.add_child(stack)
	_heading(stack, "COAL STREET", 32, Color("e2b96a"))
	_heading(stack, "Marrow Creek, Pennsylvania. March 2026.", 15, Color("a89f8c"))
	objective = _heading(stack, "", 17, Color("d8d2c2"))
	_button(stack, "Resume", toggle)
	var case_row: HBoxContainer = HBoxContainer.new()
	stack.add_child(case_row)
	save_button = _button(case_row, "Save Case", _save)
	load_button = _button(case_row, "Load Last Save", _load)
	new_button = _button(case_row, NEW_CASE, _new_case)
	opening_button = _button(stack, "Watch the Opening Again", _watch_opening)
	signposts = _check(stack, "Objective at the top of the screen", CaseState.bumpers(), _put_up_signposts)

	_presets = _choice(stack, "Graphics", GraphicsSettings.PRESET_NAMES, func(i: int) -> void:
		GraphicsSettings.preset = i as GraphicsSettings.Preset
		_changed())
	_smoothing = _choice(stack, "Smoothing (High adds 2x MSAA)", GraphicsSettings.SMOOTHING_NAMES, func(i: int) -> void:
		GraphicsSettings.smoothing = i as GraphicsSettings.Smoothing
		_changed())
	_slider(stack, "Volume", 0.0, 1.0, GraphicsSettings.volume, func(v: float) -> void:
		GraphicsSettings.volume = v
		_changed())
	_slider(stack, "Mouse sensitivity", 0.15, 2.5, GraphicsSettings.sensitivity, func(v: float) -> void:
		GraphicsSettings.sensitivity = v
		_changed())
	_check(stack, "Invert look", GraphicsSettings.invert_y, func(on: bool) -> void:
		GraphicsSettings.invert_y = on
		_changed())
	_check(stack, "Full screen", GraphicsSettings.fullscreen, func(on: bool) -> void:
		GraphicsSettings.fullscreen = on
		_changed())

	_heading(stack, "Playtest", 15, Color("a89f8c"))
	var kinds: Array[String] = [AS_IT_COMES]
	kinds.append_array(EnvironmentRig.NAMES)
	weather_choice = _choice(stack, "Weather", kinds, _pick_weather)
	var row: HBoxContainer = HBoxContainer.new()
	stack.add_child(row)
	_button(row, "+25 scrip", func() -> void:
		CaseState.road = true
		CaseState.add_scrip(25))
	_button(row, "Climbing gloves", func() -> void:
		CaseState.road = true
		CaseState.gloves = true)
	_button(row, "Boot-Kick", _grant.bind("kick"))
	var more: HBoxContainer = HBoxContainer.new()
	stack.add_child(more)
	_button(more, "Collar-Hook", _grant.bind("hook"))
	travel_button = _button(more, "Drive to the creek", _drive)
	_button(more, "Open the lockup", func() -> void:
		toggle()
		if CaseState.zone == "marrow_creek" and not CaseState.marks.has("wires"):
			CaseState.mark("wires")
			(get_parent() as MarrowCreekHub).lockup.door.let_go())
	_button(stack, "Quit to desktop", func() -> void: get_tree().quit())
	_readout = _heading(stack, "", 13, Color("8a8476"))


func watch(howard: Howard, rig: EnvironmentRig) -> void:
	_howard = howard
	_rig = rig
	_environment = rig.environment


func _process(_delta: float) -> void:
	if visible:
		_readout.text = "%d fps   video memory %d MB   draw calls %d" % [
			int(Engine.get_frames_per_second()), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]


func _unhandled_input(event: InputEvent) -> void:
	# Tables, maps and cutscenes take Esc first. They mark it handled.
	if event.is_action_pressed("pause") and (visible or not _howard.is_busy()):
		get_viewport().set_input_as_handled()
		toggle()


func toggle() -> void:
	visible = not visible
	_sure = false
	new_button.text = NEW_CASE
	save_button.text = "Save Case"
	load_button.disabled = not SaveManager.has_save()
	get_tree().paused = visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED
	_presets.select(GraphicsSettings.preset)
	_smoothing.select(GraphicsSettings.smoothing)
	objective.text = SpineStrip.words()
	objective.visible = not objective.text.is_empty()
	signposts.set_pressed_no_signal(CaseState.bumpers())
	travel_button.visible = CaseState.zone != "precinct"
	travel_button.text = "Drive to the creek" if CaseState.zone == "marrow_creek" else "Drive to Coal Street"
	weather_choice.select(_rig.weather + 1 if _rig.pinned else 0)


## The first one gives it back to the valley. The rest stay until somebody picks again.
func _pick_weather(i: int) -> void:
	_rig.pinned = i > 0
	if i > 0:
		_rig.set_weather((i - 1) as EnvironmentRig.Weather)


func _watch_opening() -> void:
	toggle()
	var hub: MarrowCreekHub = get_parent() as MarrowCreekHub
	if hub != null:
		hub.play_opening()
	else:
		SceneTravel.show_opening(get_tree())


func _put_up_signposts(on: bool) -> void:
	if CaseState.zone != "new_marrow_creek":
		CaseState.level_1_bumpers = on
	else:
		CaseState.later_bumpers = on
	SaveManager.save_soon()


func _changed() -> void:
	GraphicsSettings.apply(_environment)
	GraphicsSettings.save()


func _save() -> void:
	save_button.text = "Saved" if SaveManager.save_case() else "Couldn't save"
	load_button.disabled = not SaveManager.has_save()


func _load() -> void:
	if SaveManager.load_case():
		_leave_for(func() -> void: SceneTravel.arrive(get_tree()))


## Asks once. The case it replaces is still on disk until the new one has been saved twice.
func _new_case() -> void:
	if not _sure:
		_sure = true
		new_button.text = "Sure? Press again"
		return
	SaveManager.new_case()
	_leave_for(func() -> void: SceneTravel.arrive(get_tree()))


func _leave_for(where: Callable) -> void:
	visible = false
	get_tree().paused = false
	where.call()


## Any of these opens the road too.
func _grant(move: String) -> void:
	CaseState.road = true
	toggle()
	CaseState.learn_move(move)


func _drive() -> void:
	CaseState.road = true
	toggle()
	(get_parent() as Zone).drive_to("new_marrow_creek" if CaseState.zone == "marrow_creek" else "marrow_creek")


func _heading(into: Control, words: String, size: int, color: Color) -> Label:
	var out: Label = Label.new()
	out.text = words
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	out.add_theme_font_size_override("font_size", size)
	out.add_theme_color_override("font_color", color)
	into.add_child(out)
	return out


func _button(into: Control, words: String, action: Callable) -> Button:
	var out: Button = Button.new()
	out.text = words
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out.pressed.connect(action)
	into.add_child(out)
	return out


func _row(into: Control, words: String, field: Control) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var label: Label = Label.new()
	label.text = words
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(field)
	into.add_child(row)


func _choice(into: Control, words: String, names: Array[String], action: Callable) -> OptionButton:
	var out: OptionButton = OptionButton.new()
	for entry: String in names:
		out.add_item(entry)
	out.item_selected.connect(action)
	_row(into, words, out)
	return out


func _slider(into: Control, words: String, low: float, high: float, now: float, action: Callable) -> void:
	var out: HSlider = HSlider.new()
	out.min_value = low
	out.max_value = high
	out.step = 0.05
	out.value = now
	out.value_changed.connect(action)
	_row(into, words, out)


func _check(into: Control, words: String, now: bool, action: Callable) -> CheckButton:
	var out: CheckButton = CheckButton.new()
	out.button_pressed = now
	out.toggled.connect(action)
	_row(into, words, out)
	return out
