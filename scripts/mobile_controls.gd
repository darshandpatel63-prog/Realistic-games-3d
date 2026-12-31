extends Control

signal movement_changed(value: Vector2)
signal jump_requested
signal interact_requested
signal capsule_action_requested
signal training_requested
signal context_action_requested(action_key: String)
signal sprint_changed(value: bool)
signal view_toggle_requested
signal sensitivity_step_requested(step: float)
signal save_requested
signal eat_requested
signal drink_requested
signal building_requested

const JOYSTICK_RADIUS := 65.0
const PAD_SIZE := Vector2(184.0, 184.0)

var _is_mobile := false
var _pad: Control
var _finger_id := -1
var _stick := Vector2.ZERO
var _jump_button: Button
var _sprint_button: Button
var _context_button: Button
var _menu_button: Button
var _menu_panel: PanelContainer
var _context_action_key := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_mobile = OS.has_feature("mobile") or OS.get_name() == "Android"
	visible = _is_mobile
	if not _is_mobile:
		return
	_create_joystick_pad()
	_create_action_buttons()
	_create_menu_panel()
	_layout_controls()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _is_mobile:
		_layout_controls()
		queue_redraw()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset_virtual_movement()


func _exit_tree() -> void:
	_reset_virtual_movement()


func _reset_virtual_movement() -> void:
	_finger_id = -1
	_stick = Vector2.ZERO
	movement_changed.emit(Vector2.ZERO)
	for action in ["move_forward", "move_back", "move_left", "move_right"]:
		Input.action_release(action)
	queue_redraw()


func _apply_virtual_movement(movement: Vector2) -> void:
	# Keep the game's InputMap fed as a fallback as well as emitting the
	# direct vector. This keeps Android multitouch movement reliable even
	# when another Control consumes a touch event.
	for action in ["move_forward", "move_back", "move_left", "move_right"]:
		Input.action_release(action)
	if movement.y < -0.08:
		Input.action_press("move_forward", clampf(-movement.y, 0.0, 1.0))
	elif movement.y > 0.08:
		Input.action_press("move_back", clampf(movement.y, 0.0, 1.0))
	if movement.x < -0.08:
		Input.action_press("move_left", clampf(-movement.x, 0.0, 1.0))
	elif movement.x > 0.08:
		Input.action_press("move_right", clampf(movement.x, 0.0, 1.0))

func _layout_controls() -> void:
	if not is_instance_valid(_pad):
		return
	var viewport_size := get_viewport_rect().size
	_pad.position = Vector2(26.0, maxf(18.0, viewport_size.y - PAD_SIZE.y - 24.0))
	_pad.size = PAD_SIZE

func _create_joystick_pad() -> void:
	_pad = Control.new()
	_pad.name = "VirtualJoystickArea"
	_pad.size = PAD_SIZE
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pad)

func _create_action_buttons() -> void:
	_jump_button = _make_round_button("JUMP", 82.0, 26.0, 24.0, false)
	_jump_button.pressed.connect(func(): jump_requested.emit())

	_sprint_button = _make_round_button("RUN", 64.0, 116.0, 33.0, false)
	_sprint_button.button_down.connect(func(): sprint_changed.emit(true))
	_sprint_button.button_up.connect(func(): sprint_changed.emit(false))

	_context_button = _make_round_button("USE", 76.0, 108.0, 124.0, true)
	_context_button.visible = false
	_context_button.pressed.connect(func():
		if not _context_action_key.is_empty():
			context_action_requested.emit(_context_action_key)
	)

	_menu_button = _make_round_button("≡", 58.0, 26.0, 130.0, false)
	_menu_button.add_theme_font_size_override("font_size", 25)
	_menu_button.tooltip_text = "Actions and settings"
	_menu_button.pressed.connect(_toggle_menu)

func _create_menu_panel() -> void:
	_menu_panel = PanelContainer.new()
	_menu_panel.name = "QuickActionsPanel"
	_menu_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_menu_panel.offset_left = -224.0
	_menu_panel.offset_right = -24.0
	_menu_panel.offset_top = -456.0
	_menu_panel.offset_bottom = -194.0
	_menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.055, 0.07, 0.94)
	panel_style.border_color = Color(0.28, 0.52, 0.56, 0.94)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(20)
	_menu_panel.add_theme_stylebox_override("panel", panel_style)
	_menu_panel.visible = false
	add_child(_menu_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 11)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 11)
	margin.add_theme_constant_override("margin_bottom", 10)
	_menu_panel.add_child(margin)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	margin.add_child(grid)

	_add_menu_button(grid, "SAVE", "save")
	_add_menu_button(grid, "FOOD", "food")
	_add_menu_button(grid, "WATER", "water")
	_add_menu_button(grid, "BUILD", "build")
	_add_menu_button(grid, "VIEW", "view")
	_add_menu_button(grid, "LOOK −", "look_down")
	_add_menu_button(grid, "LOOK +", "look_up")

func _add_menu_button(parent: Control, caption: String, action: String) -> void:
	var button := _make_menu_button(caption)
	button.pressed.connect(func(): _run_menu_action(action))
	parent.add_child(button)

func _make_menu_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(78.0, 48.0)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", Color(0.89, 0.96, 0.94))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.16, 0.18, 0.96)
	normal.border_color = Color(0.27, 0.48, 0.50, 0.92)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(14)
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.16, 0.32, 0.31, 1.0)
	pressed.border_color = Color(0.72, 0.84, 0.68, 1.0)
	pressed.set_border_width_all(2)
	pressed.set_corner_radius_all(14)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", normal.duplicate())
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", normal.duplicate())
	return button

func _make_round_button(caption: String, button_size: float, right_margin: float, bottom_margin: float, accent: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(button_size, button_size)
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -right_margin - button_size
	button.offset_right = -right_margin
	button.offset_top = -bottom_margin - button_size
	button.offset_bottom = -bottom_margin
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 11 if button_size < 70.0 else 12)
	button.add_theme_color_override("font_color", Color(0.95, 0.98, 0.94))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.14, 0.22, 0.20, 0.94) if accent else Color(0.025, 0.085, 0.10, 0.88)
	normal.border_color = Color(0.92, 0.68, 0.28, 0.98) if accent else Color(0.42, 0.68, 0.69, 0.92)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(int(button_size * 0.5))
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.29, 0.31, 0.19, 1.0) if accent else Color(0.11, 0.30, 0.31, 0.98)
	pressed.border_color = Color(1.0, 0.83, 0.48, 1.0)
	pressed.set_border_width_all(3)
	pressed.set_corner_radius_all(int(button_size * 0.5))
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", normal.duplicate())
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", normal.duplicate())
	add_child(button)
	return button

func _toggle_menu() -> void:
	if not is_instance_valid(_menu_panel):
		return
	_menu_panel.visible = not _menu_panel.visible
	_menu_button.text = "×" if _menu_panel.visible else "≡"

func _run_menu_action(action: String) -> void:
	_menu_panel.visible = false
	_menu_button.text = "≡"
	match action:
		"save":
			save_requested.emit()
		"food":
			eat_requested.emit()
		"water":
			drink_requested.emit()
		"build":
			building_requested.emit()
		"view":
			view_toggle_requested.emit()
		"look_down":
			sensitivity_step_requested.emit(-0.00025)
		"look_up":
			sensitivity_step_requested.emit(0.00025)

func set_context_action(label: String, action_key: String) -> void:
	_context_action_key = action_key
	if not is_instance_valid(_context_button):
		return
	_context_button.text = label
	_context_button.visible = not action_key.is_empty()

func set_capsule_action_label(value: String) -> void:
	if _context_action_key == "capsule" and is_instance_valid(_context_button):
		_context_button.text = value

func set_training_action_label(value: String) -> void:
	if _context_action_key == "training" and is_instance_valid(_context_button):
		_context_button.text = value

func _input(event: InputEvent) -> void:
	if not _is_mobile or not is_instance_valid(_pad):
		return
	if event is InputEventScreenTouch:
		if event.pressed and _finger_id == -1:
			var local_position := _screen_to_local(event.position)
			var pad_position := local_position - _pad.position
			if Rect2(Vector2.ZERO, _pad.size).has_point(pad_position):
				_finger_id = event.index
				_update_stick(pad_position)
				get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == _finger_id:
			_reset_virtual_movement()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _finger_id:
		_update_stick(_screen_to_local(event.position) - _pad.position)
		get_viewport().set_input_as_handled()

func _screen_to_local(screen_position: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_position

func get_stick_vector(pad_local_position: Vector2) -> Vector2:
	var offset := pad_local_position - PAD_SIZE * 0.5
	return offset.limit_length(JOYSTICK_RADIUS) / JOYSTICK_RADIUS

func _update_stick(pad_local_position: Vector2) -> void:
	var movement := get_stick_vector(pad_local_position)
	_stick = movement * JOYSTICK_RADIUS
	movement_changed.emit(movement)
	_apply_virtual_movement(movement)
	queue_redraw()

func _draw() -> void:
	if not _is_mobile or not is_instance_valid(_pad):
		return
	var base := _pad.position + _pad.size * 0.5
	draw_circle(base, JOYSTICK_RADIUS + 12.0, Color(0.015, 0.035, 0.04, 0.34))
	draw_circle(base, JOYSTICK_RADIUS + 3.0, Color(0.06, 0.13, 0.15, 0.78))
	draw_arc(base, JOYSTICK_RADIUS + 3.0, 0.0, TAU, 64, Color(0.52, 0.76, 0.73, 0.92), 2.5)
	draw_circle(base, JOYSTICK_RADIUS - 9.0, Color(0.12, 0.22, 0.22, 0.34))
	draw_circle(base + _stick, 25.0, Color(0.62, 0.81, 0.76, 0.94))
	draw_arc(base + _stick, 25.0, 0.0, TAU, 48, Color(0.96, 0.99, 0.92, 1.0), 2.0)
