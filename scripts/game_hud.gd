extends CanvasLayer

const MobileControlsScript = preload("res://scripts/mobile_controls.gd")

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
signal context_action_requested(action_key: String)

var _objective_label: Label
var _prompt_label: Label
var _message_label: Label
var _environment_label: Label
var _inventory_label: Label
var _creature_label: Label
var _survival_label: Label
var _power_label: Label
var _mobile_controls: Node
var _message_timer := 0.0

func _ready() -> void:
	layer = 5
	_build_hud()
	var mobile_controls = MobileControlsScript.new()
	mobile_controls.name = "MobileControls"
	_mobile_controls = mobile_controls
	add_child(mobile_controls)
	mobile_controls.movement_changed.connect(func(value: Vector2): movement_changed.emit(value))
	mobile_controls.jump_requested.connect(func(): jump_requested.emit())
	mobile_controls.interact_requested.connect(func(): interact_requested.emit())
	mobile_controls.capsule_action_requested.connect(func(): capsule_action_requested.emit())
	mobile_controls.training_requested.connect(func(): training_requested.emit())
	mobile_controls.sprint_changed.connect(func(value: bool): sprint_changed.emit(value))
	mobile_controls.view_toggle_requested.connect(func(): view_toggle_requested.emit())
	mobile_controls.sensitivity_step_requested.connect(func(step: float): sensitivity_step_requested.emit(step))
	mobile_controls.save_requested.connect(func(): save_requested.emit())
	mobile_controls.eat_requested.connect(func(): eat_requested.emit())
	mobile_controls.drink_requested.connect(func(): drink_requested.emit())
	mobile_controls.building_requested.connect(func(): building_requested.emit())
	mobile_controls.context_action_requested.connect(func(action_key: String): context_action_requested.emit(action_key))

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var brand := Label.new()
	brand.text = "RIFTBOUND   /   INFINITE WORLDS"
	brand.position = Vector2(28.0, 20.0)
	brand.size = Vector2(440.0, 34.0)
	brand.add_theme_font_size_override("font_size", 19)
	brand.add_theme_color_override("font_color", Color(0.86, 0.94, 0.93))
	root.add_child(brand)

	_environment_label = Label.new()
	_environment_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_environment_label.offset_left = -270.0
	_environment_label.offset_right = -28.0
	_environment_label.offset_top = 22.0
	_environment_label.offset_bottom = 54.0
	_environment_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_environment_label.add_theme_font_size_override("font_size", 16)
	_environment_label.add_theme_color_override("font_color", Color(0.78, 0.89, 0.94))
	root.add_child(_environment_label)

	_objective_label = Label.new()
	_objective_label.position = Vector2(29.0, 57.0)
	_objective_label.size = Vector2(650.0, 42.0)
	_objective_label.add_theme_font_size_override("font_size", 15)
	_objective_label.add_theme_color_override("font_color", Color(0.88, 0.82, 0.62))
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_objective_label)

	_inventory_label = Label.new()
	_inventory_label.position = Vector2(29.0, 101.0)
	_inventory_label.size = Vector2(620.0, 28.0)
	_inventory_label.add_theme_font_size_override("font_size", 13)
	_inventory_label.add_theme_color_override("font_color", Color(0.70, 0.83, 0.78))
	root.add_child(_inventory_label)

	_creature_label = Label.new()
	_creature_label.position = Vector2(29.0, 134.0)
	_creature_label.size = Vector2(620.0, 24.0)
	_creature_label.add_theme_font_size_override("font_size", 12)
	_creature_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.68))
	_creature_label.text = "FIELD NOTES  /  NO SPECIES RECORDED"
	root.add_child(_creature_label)

	_survival_label = Label.new()
	_survival_label.position = Vector2(29.0, 163.0)
	_survival_label.size = Vector2(850.0, 24.0)
	_survival_label.add_theme_font_size_override("font_size", 11)
	_survival_label.add_theme_color_override("font_color", Color(0.82, 0.83, 0.68))
	root.add_child(_survival_label)

	_power_label = Label.new()
	_power_label.position = Vector2(29.0, 187.0)
	_power_label.size = Vector2(620.0, 22.0)
	_power_label.add_theme_font_size_override("font_size", 11)
	_power_label.add_theme_color_override("font_color", Color(0.62, 0.82, 0.88))
	_power_label.text = "POWER GRID  /  STARTING BATTERY"
	root.add_child(_power_label)

	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.offset_left = -8.0
	crosshair.offset_right = 8.0
	crosshair.offset_top = -14.0
	crosshair.offset_bottom = 14.0
	crosshair.add_theme_font_size_override("font_size", 22)
	crosshair.add_theme_color_override("font_color", Color(0.93, 0.96, 0.92, 0.8))
	root.add_child(crosshair)

	_prompt_label = Label.new()
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.offset_left = -210.0
	_prompt_label.offset_right = 210.0
	_prompt_label.offset_top = -94.0
	_prompt_label.offset_bottom = -58.0
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 17)
	_prompt_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.93))
	_prompt_label.visible = false
	root.add_child(_prompt_label)

	_message_label = Label.new()
	_message_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message_label.offset_left = -330.0
	_message_label.offset_right = 330.0
	_message_label.offset_top = 104.0
	_message_label.offset_bottom = 146.0
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.add_theme_font_size_override("font_size", 17)
	_message_label.add_theme_color_override("font_color", Color(0.74, 0.92, 0.94))
	_message_label.visible = false
	root.add_child(_message_label)

func set_inventory_status(value: String) -> void:
	if is_instance_valid(_inventory_label):
		_inventory_label.text = value


func set_capsule_action_label(value: String) -> void:
	if is_instance_valid(_mobile_controls) and _mobile_controls.has_method("set_capsule_action_label"):
		_mobile_controls.call("set_capsule_action_label", value)


func set_training_action_label(value: String) -> void:
	if is_instance_valid(_mobile_controls) and _mobile_controls.has_method("set_training_action_label"):
		_mobile_controls.call("set_training_action_label", value)


func set_context_action(label: String, action_key: String) -> void:
	if is_instance_valid(_mobile_controls) and _mobile_controls.has_method("set_context_action"):
		_mobile_controls.call("set_context_action", label, action_key)


func set_creature_status(value: String) -> void:
	if is_instance_valid(_creature_label):
		_creature_label.text = value


func set_survival_status(value: String) -> void:
	if is_instance_valid(_survival_label):
		_survival_label.text = value


func set_power_status(value: String) -> void:
	if is_instance_valid(_power_label):
		_power_label.text = value


func set_environment_status(value: String) -> void:
	if is_instance_valid(_environment_label):
		_environment_label.text = value

func set_objective(value: String) -> void:
	if is_instance_valid(_objective_label):
		_objective_label.text = value

func set_interaction_prompt(value: String) -> void:
	if is_instance_valid(_prompt_label):
		_prompt_label.text = value
		_prompt_label.visible = not value.is_empty()

func show_message(value: String) -> void:
	if is_instance_valid(_message_label):
		_message_label.text = value
		_message_label.visible = true
		_message_timer = 4.5

func _process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0 and is_instance_valid(_message_label):
			_message_label.visible = false