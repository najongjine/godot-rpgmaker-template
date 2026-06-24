extends CanvasLayer

const COMMANDS := [
	"Item",
	"Skill",
	"Equip",
	"Status",
	"Formation",
	"Options",
	"Save",
	"Game End",
]

var _was_paused := false
var _root: Control
var _command_buttons: Array[Button] = []
var _status_list: VBoxContainer
var _detail_label: Label
var _gold_label: Label
var _playtime_label: Label
var _game_started_msec := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_game_started_msec = Time.get_ticks_msec()
	_build_ui()
	hide_menu()


func _process(_delta: float) -> void:
	if visible:
		_update_playtime()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	if event.keycode == KEY_ESCAPE:
		if visible:
			hide_menu()
		else:
			show_menu()
		get_viewport().set_input_as_handled()


func show_menu() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	visible = true
	_refresh_party_status()
	_select_command(0)
	if not _command_buttons.is_empty():
		_command_buttons[0].grab_focus()


func hide_menu() -> void:
	visible = false
	get_tree().paused = _was_paused


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 32.0
	panel.offset_top = 32.0
	panel.offset_right = -32.0
	panel.offset_bottom = -32.0
	_root.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)

	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 18)
	margin.add_child(layout)

	var command_panel := PanelContainer.new()
	command_panel.custom_minimum_size = Vector2(190, 0)
	layout.add_child(command_panel)

	var command_box := VBoxContainer.new()
	command_box.add_theme_constant_override("separation", 6)
	command_panel.add_child(command_box)

	for index in COMMANDS.size():
		var button := Button.new()
		button.text = COMMANDS[index]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(160, 38)
		button.focus_entered.connect(_select_command.bind(index))
		button.pressed.connect(_activate_command.bind(index))
		command_box.add_child(button)
		_command_buttons.append(button)

	var right_column := VBoxContainer.new()
	right_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_column.add_theme_constant_override("separation", 12)
	layout.add_child(right_column)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	right_column.add_child(top_row)

	var status_panel := PanelContainer.new()
	status_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_row.add_child(status_panel)

	_status_list = VBoxContainer.new()
	_status_list.add_theme_constant_override("separation", 8)
	status_panel.add_child(_status_list)

	var info_panel := PanelContainer.new()
	info_panel.custom_minimum_size = Vector2(190, 0)
	top_row.add_child(info_panel)

	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 12)
	info_panel.add_child(info_box)

	_gold_label = Label.new()
	_gold_label.text = "Gold 0 G"
	info_box.add_child(_gold_label)

	_playtime_label = Label.new()
	info_box.add_child(_playtime_label)

	var detail_panel := PanelContainer.new()
	detail_panel.custom_minimum_size = Vector2(0, 92)
	right_column.add_child(detail_panel)

	_detail_label = Label.new()
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail_panel.add_child(_detail_label)


func _refresh_party_status() -> void:
	for child in _status_list.get_children():
		child.queue_free()

	var party_members: Array = []
	if has_node("/root/Party"):
		party_members = get_node("/root/Party").get("members")

	if party_members.is_empty():
		_status_list.add_child(_make_status_label("No party members"))
		return

	for index in party_members.size():
		var actor_data := party_members[index] as Resource
		if actor_data == null:
			continue
		var leader_mark := "  Leader" if index == 0 else ""
		var text := "%s%s\nLv %d    HP %d / %d    MP %d / %d" % [
			str(actor_data.get("display_name")),
			leader_mark,
			int(actor_data.get("level")),
			int(actor_data.get("hp")),
			int(actor_data.get("max_hp")),
			int(actor_data.get("mp")),
			int(actor_data.get("max_mp")),
		]
		_status_list.add_child(_make_status_label(text))


func _make_status_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(0, 68)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _select_command(index: int) -> void:
	match index:
		0:
			_detail_label.text = "Open the item list."
		1:
			_detail_label.text = "Open skills for each actor."
		2:
			_detail_label.text = "Change actor equipment."
		3:
			_detail_label.text = "Show actor status details."
		4:
			_detail_label.text = "Change party formation."
		5:
			_detail_label.text = "Change game options."
		6:
			_detail_label.text = "Open save slots."
		7:
			_detail_label.text = "Return to title or quit the game."


func _activate_command(index: int) -> void:
	_select_command(index)
	if index == 7:
		_detail_label.text = "Game End will be connected after the title flow exists."


func _update_playtime() -> void:
	var elapsed: int = max(0, Time.get_ticks_msec() - _game_started_msec)
	var seconds := int(elapsed / 1000.0) % 60
	var minutes := int(elapsed / 60000.0) % 60
	var hours := int(elapsed / 3600000.0)
	_playtime_label.text = "Playtime %02d:%02d:%02d" % [hours, minutes, seconds]
