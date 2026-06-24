extends Node

signal cutscene_finished

var is_playing := false


func play_json(json_path: String) -> void:
	var commands := _load_json_commands(json_path)
	if commands.is_empty() or is_playing:
		return

	is_playing = true
	for command in commands:
		await _run_json_command(command)
	is_playing = false
	cutscene_finished.emit()


func _run_json_command(command: Dictionary) -> void:
	match str(command.get("command", "")):
		"dialogue":
			if has_node("/root/DialogueManager"):
				var dialogue_path := str(command.get("path", ""))
				await get_node("/root/DialogueManager").call("play_json", dialogue_path)
		"wait":
			var seconds := float(command.get("seconds", 0.0))
			if seconds > 0.0:
				await get_tree().create_timer(seconds).timeout
		"move_party":
			await _move_party(str(command.get("direction", "down")), int(command.get("steps", 1)))


func _load_json_commands(json_path: String) -> Array[Dictionary]:
	if not json_path.begins_with("res://") and not json_path.begins_with("user://"):
		json_path = "res://" + json_path.trim_prefix("/")

	var file := FileAccess.open(json_path, FileAccess.READ)
	if file == null:
		push_warning("Cutscene JSON not found: %s" % json_path)
		return []

	var parsed = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		push_warning("Cutscene JSON root must be an object: %s" % json_path)
		return []

	var result: Array[Dictionary] = []
	var raw_commands: Array = parsed.get("commands", [])
	for raw_command in raw_commands:
		if raw_command is Dictionary:
			result.append(raw_command)
	return result


func _move_party(direction_name: String, steps: int) -> void:
	if not has_node("/root/PartyController"):
		return

	var direction := Vector2.DOWN
	match direction_name:
		"up":
			direction = Vector2.UP
		"left":
			direction = Vector2.LEFT
		"right":
			direction = Vector2.RIGHT

	var party_controller := get_node("/root/PartyController")
	for _index in range(maxi(1, steps)):
		if party_controller.has_method("move_party_for_cutscene"):
			await party_controller.call("move_party_for_cutscene", direction)
