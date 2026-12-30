extends CanvasLayer

signal continue_requested(slot_id: int)
signal new_expedition_requested(slot_id: int)
signal delete_slot_requested(slot_id: int)

var _slots: Array[Dictionary] = []
var _latest_slot_id := -1
var _content: VBoxContainer
var _message_label: Label
var _pending_message := ""
var _root: Control


func _ready() -> void:
	layer = 20
	_build_shell()
	_show_home()


func configure(slots: Array, latest_slot_id: int) -> void:
	_slots.clear()
	for entry in slots:
		if entry is Dictionary:
			_slots.append(entry.duplicate(true))
	_latest_slot_id = latest_slot_id
	if is_node_ready():
		_show_home()


func refresh_slots(slots: Array, latest_slot_id: int = -1) -> void:
	configure(slots, latest_slot_id)


func show_error(message: String) -> void:
	if is_instance_valid(_message_label):
		_message_label.text = message
		_message_label.visible = not message.is_empty()
		return
	_pending_message = message
	_show_home()


func _build_shell() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.012, 0.035, 0.047, 1.0)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	var viewport_size := get_viewport().get_visible_rect().size
	panel.custom_minimum_size = Vector2(
		minf(maxf(viewport_size.x - 28.0, 300.0), 570.0),
		minf(maxf(viewport_size.y - 28.0, 300.0), 700.0)
	)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.085, 0.105, 0.97)
	panel_style.border_color = Color(0.19, 0.47, 0.49, 0.9)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(20)
	panel_style.content_margin_left = 18.0
	panel_style.content_margin_right = 18.0
	panel_style.content_margin_top = 18.0
	panel_style.content_margin_bottom = 18.0
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)

	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_content)


func _show_home() -> void:
	_clear_content()
	_add_title("RIFTBOUND", "INFINITE WORLDS  /  FRONTIER EXPEDITION")
	_add_message_label()
	var latest := _get_slot(_latest_slot_id)
	var can_continue := not latest.is_empty() and bool(latest.get("valid", false))
	var continue_text := "CONTINUE EXPEDITION"
	if can_continue:
		continue_text = "CONTINUE  /  SLOT %d" % _latest_slot_id
	var continue_button := _make_button(continue_text)
	continue_button.disabled = not can_continue
	continue_button.pressed.connect(func(): continue_requested.emit(_latest_slot_id))
	_content.add_child(continue_button)

	var new_button := _make_button("NEW EXPEDITION")
	new_button.pressed.connect(_show_new_slots)
	_content.add_child(new_button)

	var slots_button := _make_button("SAVE SLOTS")
	slots_button.pressed.connect(_show_slots)
	_content.add_child(slots_button)

	_add_footer("THREE LOCAL SLOTS  •  NO ACCOUNT OR INTERNET REQUIRED")


func _show_new_slots() -> void:
	_clear_content()
	_add_title("NEW EXPEDITION", "Choose a slot for your new frontier.")
	_add_message_label()
	for slot_id in range(1, 4):
		var slot := _get_slot(slot_id)
		var occupied := bool(slot.get("occupied", false))
		var title := "SLOT %d  /  EMPTY" % slot_id
		if occupied:
			title = "SLOT %d  /  REPLACE EXISTING SAVE" % slot_id
		var button := _make_button(title)
		button.pressed.connect(_on_new_slot_selected.bind(slot_id))
		_content.add_child(button)
		if occupied:
			_add_small_text(str(slot.get("status", "SAVE FOUND")) + "  •  " + str(slot.get("summary", "")))
	var back := _make_button("BACK")
	back.pressed.connect(_show_home)
	_content.add_child(back)


func _on_new_slot_selected(slot_id: int) -> void:
	var slot := _get_slot(slot_id)
	if bool(slot.get("occupied", false)):
		_show_overwrite_confirmation(slot_id)
	else:
		new_expedition_requested.emit(slot_id)


func _show_overwrite_confirmation(slot_id: int) -> void:
	_clear_content()
	_add_title("REPLACE SLOT %d?" % slot_id, "This will overwrite the existing expedition in this slot.")
	_add_message_label()
	var warning := _make_button("OVERWRITE  /  START NEW")
	warning.pressed.connect(func(): new_expedition_requested.emit(slot_id))
	_content.add_child(warning)
	var cancel := _make_button("CANCEL")
	cancel.pressed.connect(_show_new_slots)
	_content.add_child(cancel)


func _show_slots() -> void:
	_clear_content()
	_add_title("SAVE SLOTS", "Continue, inspect, or delete a local expedition.")
	_add_message_label()
	for slot_id in range(1, 4):
		var slot := _get_slot(slot_id)
		var card := PanelContainer.new()
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color(0.055, 0.13, 0.15, 0.92)
		card_style.border_color = Color(0.16, 0.37, 0.39, 0.82)
		card_style.set_border_width_all(1)
		card_style.set_corner_radius_all(12)
		card_style.content_margin_left = 12.0
		card_style.content_margin_right = 12.0
		card_style.content_margin_top = 10.0
		card_style.content_margin_bottom = 10.0
		card.add_theme_stylebox_override("panel", card_style)
		_content.add_child(card)

		var card_column := VBoxContainer.new()
		card_column.add_theme_constant_override("separation", 7)
		card.add_child(card_column)
		var heading := Label.new()
		heading.text = "SLOT %d  /  %s" % [slot_id, str(slot.get("status", "EMPTY"))]
		heading.add_theme_font_size_override("font_size", 16)
		heading.add_theme_color_override("font_color", Color(0.77, 0.93, 0.89))
		card_column.add_child(heading)
		var summary := Label.new()
		summary.text = str(slot.get("summary", "No expedition saved yet."))
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		summary.add_theme_font_size_override("font_size", 12)
		summary.add_theme_color_override("font_color", Color(0.64, 0.77, 0.78))
		card_column.add_child(summary)
		var timestamp := int(slot.get("saved_at_unix", 0))
		if timestamp > 0:
			var date_label := Label.new()
			date_label.text = Time.get_datetime_string_from_unix_time(timestamp, true)
			date_label.add_theme_font_size_override("font_size", 11)
			date_label.add_theme_color_override("font_color", Color(0.55, 0.68, 0.69))
			card_column.add_child(date_label)
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 8)
		card_column.add_child(actions)
		var load_button := _make_button("CONTINUE")
		load_button.custom_minimum_size = Vector2(0.0, 44.0)
		load_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		load_button.disabled = not bool(slot.get("valid", false))
		load_button.pressed.connect(func(): continue_requested.emit(slot_id))
		actions.add_child(load_button)
		var delete_button := _make_button("DELETE")
		delete_button.custom_minimum_size = Vector2(0.0, 44.0)
		delete_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		delete_button.disabled = not bool(slot.get("occupied", false))
		delete_button.pressed.connect(_show_delete_confirmation.bind(slot_id))
		actions.add_child(delete_button)

	var back := _make_button("BACK")
	back.pressed.connect(_show_home)
	_content.add_child(back)


func _show_delete_confirmation(slot_id: int) -> void:
	_clear_content()
	_add_title("DELETE SLOT %d?" % slot_id, "The save and its recovery backup will be removed from this device.")
	_add_message_label()
	var delete_button := _make_button("DELETE SLOT PERMANENTLY")
	delete_button.pressed.connect(func(): delete_slot_requested.emit(slot_id))
	_content.add_child(delete_button)
	var cancel := _make_button("CANCEL")
	cancel.pressed.connect(_show_slots)
	_content.add_child(cancel)


func _add_title(heading_text: String, subtitle_text: String) -> void:
	var heading := Label.new()
	heading.text = heading_text
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Color(0.82, 0.95, 0.91))
	_content.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = subtitle_text
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color(0.54, 0.75, 0.75))
	_content.add_child(subtitle)


func _add_message_label() -> void:
	_message_label = Label.new()
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_label.add_theme_font_size_override("font_size", 13)
	_message_label.add_theme_color_override("font_color", Color(0.95, 0.75, 0.49))
	_message_label.text = _pending_message
	_message_label.visible = not _pending_message.is_empty()
	_pending_message = ""
	_content.add_child(_message_label)


func _add_small_text(value: String) -> void:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.57, 0.70, 0.70))
	_content.add_child(label)


func _add_footer(value: String) -> void:
	var footer := Label.new()
	footer.text = value
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 10)
	footer.add_theme_color_override("font_color", Color(0.43, 0.60, 0.61))
	_content.add_child(footer)


func _make_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0.0, 52.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 15)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.07, 0.19, 0.21, 0.96)
	normal.border_color = Color(0.23, 0.52, 0.52, 0.92)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(12)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.10, 0.27, 0.29, 1.0)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.04, 0.13, 0.15, 1.0)
	button.add_theme_stylebox_override("pressed", pressed)
	return button


func _get_slot(slot_id: int) -> Dictionary:
	for slot in _slots:
		if int(slot.get("slot_id", -1)) == slot_id:
			return slot
	return {}


func _clear_content() -> void:
	if not is_instance_valid(_content):
		return
	for child in _content.get_children():
		child.queue_free()
