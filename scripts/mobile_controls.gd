extends Control

signal movement_changed(value: Vector2)
signal jump_requested
signal interact_requested
signal capsule_action_requested
signal training_requested
signal sprint_changed(value: bool)
signal view_toggle_requested
signal sensitivity_step_requested(step: float)
signal save_requested
signal eat_requested
signal drink_requested
signal building_requested

const JOYSTICK_RADIUS := 68.0
const PAD_SIZE := Vector2(190.0, 190.0)

var _is_mobile := false
var _pad: Control
var _capsule_button: Button
var _training_button: Button
var _finger_id := -1
var _stick := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_mobile = OS.has_feature("mobile") or OS.get_name() == "Android"
	visible = _is_mobile
	if not _is_mobile:
		return
	_create_joystick_pad()
	_create_action_buttons()
	_layout_controls()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _is_mobile:
		_layout_controls()
		queue_redraw()

func _layout_controls() -> void:
	if not is_instance_valid(_pad):
		return
	var viewport_size := get_viewport_rect().size
	_pad.position = Vector2(20.0, viewport_size.y - PAD_SIZE.y - 28.0)
	_pad.size = PAD_SIZE

func _create_joystick_pad() -> void:
	_pad = Control.new()
	_pad.name = "VirtualJoystickArea"
	_pad.mouse_filter = Control.MOUSE_FILTER_STOP
	_pad.gui_input.connect(_on_pad_input)
	add_child(_pad)

func _create_action_buttons() -> void:
	var jump_button := _make_button("JUMP", 28.0, 34.0)
	jump_button.button_down.connect(func(): jump_requested.emit())

	var use_button := _make_button("USE", 116.0, 34.0)
	use_button.pressed.connect(func(): interact_requested.emit())

	_capsule_button = _make_button("CAPSULE", 28.0, 182.0)
	_capsule_button.pressed.connect(func(): capsule_action_requested.emit())

	_training_button = _make_button("TRAIN", 116.0, 182.0)
	_training_button.pressed.connect(func(): training_requested.emit())

	var sprint_button := _make_button("RUN", 28.0, 108.0)
	sprint_button.button_down.connect(func(): sprint_changed.emit(true))
	sprint_button.button_up.connect(func(): sprint_changed.emit(false))

	var view_button := _make_button("VIEW", 116.0, 108.0)
	view_button.pressed.connect(func(): view_toggle_requested.emit())

	var sensitivity_down := _make_button("LOOK-", 204.0, 34.0)
	sensitivity_down.pressed.connect(func(): sensitivity_step_requested.emit(-0.00025))
	var sensitivity_up := _make_button("LOOK+", 204.0, 108.0)
	sensitivity_up.pressed.connect(func(): sensitivity_step_requested.emit(0.00025))

	var save_button := _make_button("SAVE", 204.0, 182.0)
	save_button.pressed.connect(func(): save_requested.emit())

	var eat_button := _make_button("FOOD", 28.0, 256.0)
	eat_button.pressed.connect(func(): eat_requested.emit())
	var drink_button := _make_button("WATER", 116.0, 256.0)
	drink_button.pressed.connect(func(): drink_requested.emit())

	var build_button := _make_button("BUILD", 204.0, 256.0)
	build_button.pressed.connect(func(): building_requested.emit())

func set_capsule_action_label(value: String) -> void:
	if is_instance_valid(_capsule_button):
		_capsule_button.text = value


func set_training_action_label(value: String) -> void:
	if is_instance_valid(_training_button):
		_training_button.text = value


func _make_button(caption: String, right_margin: float, bottom_margin: float) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(78.0, 60.0)
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -right_margin - 78.0
	button.offset_right = -right_margin
	button.offset_top = -bottom_margin - 60.0
	button.offset_bottom = -bottom_margin
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 14)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.04, 0.10, 0.13, 0.72)
	normal.border_color = Color(0.36, 0.68, 0.70, 0.78)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(16)
	button.add_theme_stylebox_override("normal", normal)

	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.10, 0.28, 0.31, 0.88)
	pressed.border_color = Color(0.58, 0.86, 0.83, 0.95)
	pressed.set_border_width_all(2)
	pressed.set_corner_radius_all(16)
	button.add_theme_stylebox_override("pressed", pressed)
	add_child(button)
	return button

func _on_pad_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger_id == -1:
			_finger_id = event.index
			_update_stick(event.position)
		elif not event.pressed and event.index == _finger_id:
			_finger_id = -1
			_stick = Vector2.ZERO
			movement_changed.emit(Vector2.ZERO)
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == _finger_id:
		_update_stick(event.position)

func _update_stick(position: Vector2) -> void:
	_stick = (position - PAD_SIZE * 0.5).limit_length(JOYSTICK_RADIUS)
	movement_changed.emit(Vector2(_stick.x / JOYSTICK_RADIUS, _stick.y / JOYSTICK_RADIUS))
	queue_redraw()

func _draw() -> void:
	if not _is_mobile:
		return
	var base := Vector2(20.0, size.y - PAD_SIZE.y - 28.0) + PAD_SIZE * 0.5
	draw_circle(base, JOYSTICK_RADIUS + 10.0, Color(0.03, 0.08, 0.10, 0.28))
	draw_circle(base, JOYSTICK_RADIUS, Color(0.08, 0.16, 0.18, 0.48))
	draw_arc(base, JOYSTICK_RADIUS, 0.0, TAU, 56, Color(0.48, 0.72, 0.72, 0.62), 2.0)
	draw_circle(base + _stick, 27.0, Color(0.55, 0.76, 0.73, 0.62))
	draw_arc(base + _stick, 27.0, 0.0, TAU, 40, Color(0.85, 0.94, 0.89, 0.78), 1.5)