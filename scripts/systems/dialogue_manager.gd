extends CanvasLayer

signal dialogue_finished

const CONFIRM_KEYS := [KEY_Z, KEY_ENTER, KEY_SPACE]

@export var characters_per_second := 42.0

var is_playing := false
var _was_paused := false
var _lines: Array[Dictionary] = []
var _line_index := -1
var _visible_characters := 0.0
var _current_text := ""
var _root: Control
var _dialogue_panel: PanelContainer
var _name_label: Label
var _text_label: RichTextLabel
var _left_face: TextureRect
var _right_face: TextureRect
var _continue_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 90
	_build_ui()
	visible = false


func _process(delta: float) -> void:
	if not is_playing:
		return
	if _text_label.visible_characters >= _current_text.length():
		_continue_label.visible = true
		return
	_visible_characters += characters_per_second * delta
	_text_label.visible_characters = mini(int(_visible_characters), _current_text.length())


func _unhandled_input(event: InputEvent) -> void:
	if not is_playing:
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if not CONFIRM_KEYS.has(event.keycode):
		return

	get_viewport().set_input_as_handled()
	if _text_label.visible_characters < _current_text.length():
		_text_label.visible_characters = _current_text.length()
		_visible_characters = float(_current_text.length())
		_continue_label.visible = true
		return
	_show_next_line()


func play_json(json_path: String) -> void:
	if json_path.is_empty():
		return
	var parsed_lines := _load_json_lines(json_path)
	await _play_lines(parsed_lines)


func _play_lines(lines: Array[Dictionary]) -> void:
	if lines.is_empty():
		return
	while is_playing:
		await dialogue_finished

	_was_paused = get_tree().paused
	get_tree().paused = true
	_lines = lines
	_line_index = -1
	is_playing = true
	visible = true
	_show_next_line()
	await dialogue_finished


func _show_next_line() -> void:
	_line_index += 1
	if _line_index >= _lines.size():
		_finish_dialogue()
		return

	var line := _lines[_line_index]
	_current_text = str(line.get("text", ""))
	_name_label.text = str(line.get("speaker", ""))
	_name_label.visible = not _name_label.text.is_empty()
	_text_label.text = _current_text
	_text_label.visible_characters = 0
	_visible_characters = 0.0
	_continue_label.visible = false

	_left_face.texture = line.get("face_texture", null)
	_right_face.texture = line.get("face_texture", null)
	var face_position := str(line.get("face_position", "left"))
	_left_face.visible = _left_face.texture != null and face_position == "left"
	_right_face.visible = _right_face.texture != null and face_position == "right"


func _finish_dialogue() -> void:
	is_playing = false
	visible = false
	_lines.clear()
	get_tree().paused = _was_paused
	dialogue_finished.emit()


func _load_json_lines(json_path: String) -> Array[Dictionary]:
	if not json_path.begins_with("res://") and not json_path.begins_with("user://"):
		json_path = "res://" + json_path.trim_prefix("/")

	var file := FileAccess.open(json_path, FileAccess.READ)
	if file == null:
		push_warning("Dialogue JSON not found: %s" % json_path)
		return []

	var parsed = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		push_warning("Dialogue JSON root must be an object: %s" % json_path)
		return []

	var result: Array[Dictionary] = []
	var raw_lines: Array = parsed.get("lines", [])
	for raw_line in raw_lines:
		if not (raw_line is Dictionary):
			continue
		var line: Dictionary = raw_line.duplicate()
		var face_path := str(line.get("face", ""))
		line["face_texture"] = load(face_path) if not face_path.is_empty() else null
		line["face_position"] = str(line.get("face_position", "left"))
		result.append(line)
	return result


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var bottom := MarginContainer.new()
	bottom.set_anchors_preset(Control.PRESET_FULL_RECT)
	bottom.offset_left = 28.0
	bottom.offset_top = 364.0
	bottom.offset_right = -28.0
	bottom.offset_bottom = -24.0
	_root.add_child(bottom)

	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_dialogue_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	_dialogue_panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)

	_left_face = _make_face_rect()
	row.add_child(_left_face)

	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override("separation", 6)
	row.add_child(text_box)

	_name_label = Label.new()
	_name_label.custom_minimum_size = Vector2(0, 22)
	text_box.add_child(_name_label)

	_text_label = RichTextLabel.new()
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_label.fit_content = true
	_text_label.scroll_active = false
	_text_label.bbcode_enabled = false
	_text_label.custom_minimum_size = Vector2(0, 88)
	text_box.add_child(_text_label)

	_continue_label = Label.new()
	_continue_label.text = "Z / Enter"
	_continue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	text_box.add_child(_continue_label)

	_right_face = _make_face_rect()
	row.add_child(_right_face)


func _make_face_rect() -> TextureRect:
	var rect := TextureRect.new()
	rect.custom_minimum_size = Vector2(96, 96)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.visible = false
	return rect
