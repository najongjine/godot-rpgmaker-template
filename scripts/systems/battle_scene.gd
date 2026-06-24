extends CanvasLayer

signal battle_finished(victory: bool)

@export var troop: Resource

var _actors: Array[Resource] = []
var _enemies: Array[Dictionary] = []
var _current_actor_index := 0
var _choosing_target := false
var _guarding_actor_ids: Array[String] = []
var _battle_ended := false
var _battle_victory := false
var _previous_pause_state := false
var _enemy_target_buttons: Array[Button] = []
var _is_animating := false
var _actor_views: Array[Control] = []
var _actor_sprites: Array[AnimatedSprite2D] = []
var _actor_labels: Array[Label] = []
var _turn_markers: Array[Label] = []
var _actor_animation_states: Array[StringName] = []

var _root: Control
var _actor_layer: Control
var _enemy_layer: Control
var _effect_layer: Control
var _status_list: VBoxContainer
var _log_label: Label
var _attack_button: Button
var _guard_button: Button
var _escape_button: Button
var _close_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_previous_pause_state = get_tree().paused
	get_tree().paused = true
	_load_party()
	_load_troop()
	_build_ui()
	_start_actor_turn()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if _is_animating:
		return

	if event.keycode == KEY_ESCAPE and _choosing_target:
		_cancel_target_choice()
		get_viewport().set_input_as_handled()
		return

	if event.keycode == KEY_ESCAPE and _battle_ended:
		_finish_and_close(false)
		get_viewport().set_input_as_handled()


func _load_party() -> void:
	_actors.clear()
	if has_node("/root/Party"):
		for member in get_node("/root/Party").get("members"):
			if member is Resource:
				_actors.append(member)


func _load_troop() -> void:
	_enemies.clear()
	if troop == null:
		return

	var troop_enemies: Array = troop.get("enemies")
	for index in troop_enemies.size():
		var enemy_data := troop_enemies[index] as Resource
		if enemy_data == null:
			continue
		_enemies.append({
			"data": enemy_data,
			"hp": int(enemy_data.get("hp")),
			"max_hp": int(enemy_data.get("max_hp")),
			"index": index,
		})


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var background := ColorRect.new()
	background.color = Color(0.08, 0.10, 0.13, 1.0)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(background)

	var stage := Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.offset_left = 28.0
	stage.offset_top = 24.0
	stage.offset_right = -28.0
	stage.offset_bottom = -168.0
	_root.add_child(stage)

	_enemy_layer = Control.new()
	_enemy_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_enemy_layer)

	_actor_layer = Control.new()
	_actor_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_actor_layer)

	_effect_layer = Control.new()
	_effect_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_effect_layer)

	var bottom := HBoxContainer.new()
	bottom.anchor_left = 0.0
	bottom.anchor_top = 1.0
	bottom.anchor_right = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 28.0
	bottom.offset_top = -152.0
	bottom.offset_right = -28.0
	bottom.offset_bottom = -24.0
	bottom.add_theme_constant_override("separation", 12)
	_root.add_child(bottom)

	var command_panel := PanelContainer.new()
	command_panel.custom_minimum_size = Vector2(160, 0)
	bottom.add_child(command_panel)

	var commands := VBoxContainer.new()
	commands.add_theme_constant_override("separation", 6)
	command_panel.add_child(commands)

	_attack_button = _make_command_button("Attack")
	_attack_button.pressed.connect(_choose_attack_target)
	commands.add_child(_attack_button)

	_guard_button = _make_command_button("Guard")
	_guard_button.pressed.connect(_actor_guard)
	commands.add_child(_guard_button)

	_escape_button = _make_command_button("Escape")
	_escape_button.pressed.connect(_try_escape)
	commands.add_child(_escape_button)

	_close_button = _make_command_button("Close")
	_close_button.visible = false
	_close_button.pressed.connect(_finish_and_close.bind(false))
	commands.add_child(_close_button)

	var status_panel := PanelContainer.new()
	status_panel.custom_minimum_size = Vector2(240, 0)
	bottom.add_child(status_panel)

	_status_list = VBoxContainer.new()
	_status_list.add_theme_constant_override("separation", 3)
	status_panel.add_child(_status_list)

	var log_panel := PanelContainer.new()
	log_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(log_panel)

	_log_label = Label.new()
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	log_panel.add_child(_log_label)

	_create_actor_views()
	_refresh_views()


func _make_command_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(130, 30)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return button


func _refresh_views() -> void:
	_refresh_actor_view()
	_refresh_enemy_view()
	_refresh_status_view()


func _create_actor_views() -> void:
	for child in _actor_layer.get_children():
		child.queue_free()
	_actor_views.clear()
	_actor_sprites.clear()
	_actor_labels.clear()
	_turn_markers.clear()
	_actor_animation_states.clear()

	for index in _actors.size():
		var actor := _actors[index]
		var base_position := _actor_position(index)

		var marker := Label.new()
		marker.text = "v"
		marker.position = base_position + Vector2(52, 6)
		marker.size = Vector2(24, 24)
		marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_actor_layer.add_child(marker)
		_turn_markers.append(marker)

		var battler := _make_actor_battler_view(actor)
		battler.position = base_position
		_actor_layer.add_child(battler)
		_actor_views.append(battler)
		_actor_sprites.append(battler.get_meta("battle_sprite", null) as AnimatedSprite2D)
		_actor_animation_states.append(&"")

		var label := Label.new()
		label.position = base_position + Vector2(-136, 33)
		label.size = Vector2(130, 58)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_actor_layer.add_child(label)
		_actor_labels.append(label)


func _refresh_actor_view() -> void:
	for index in _actors.size():
		var actor := _actors[index]
		var is_current_actor := index == _current_actor_index and not _battle_ended and not _is_actor_defeated(actor)
		var position := _actor_position(index)
		if is_current_actor:
			position += Vector2(-24, 0)

		var marker := _turn_markers[index]
		marker.position = position + Vector2(52, 6)
		marker.visible = is_current_actor

		var battler := _actor_views[index]
		battler.position = position
		battler.modulate = Color(1, 1, 1, 0.38) if _is_actor_defeated(actor) else Color.WHITE

		var label := _actor_labels[index]
		label.position = position + Vector2(-136, 33)
		label.text = "%s\nHP %d / %d" % [
			str(actor.get("display_name")),
			int(actor.get("hp")),
			int(actor.get("max_hp")),
		]
		_set_actor_base_animation(index, _animation_for_actor(actor, is_current_actor))


func _refresh_enemy_view() -> void:
	for child in _enemy_layer.get_children():
		child.queue_free()
	_enemy_target_buttons.clear()

	for index in _enemies.size():
		var enemy := _enemies[index]
		var data := enemy["data"] as Resource
		var position := _enemy_position(index)
		var is_alive := int(enemy["hp"]) > 0

		var slot := Control.new()
		slot.position = position
		slot.size = Vector2(150, 150)
		_enemy_layer.add_child(slot)

		var button := Button.new()
		button.flat = not _choosing_target
		button.focus_mode = Control.FOCUS_ALL if _choosing_target and is_alive else Control.FOCUS_NONE
		button.position = Vector2.ZERO
		button.size = Vector2(150, 150)
		button.disabled = _battle_ended or not is_alive or not _choosing_target
		button.pressed.connect(_actor_attack.bind(index))
		slot.add_child(button)
		_enemy_target_buttons.append(button)

		var cursor := Label.new()
		cursor.text = ">"
		cursor.position = Vector2(-18, 42)
		cursor.size = Vector2(18, 24)
		cursor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cursor.visible = false
		cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(cursor)
		button.focus_entered.connect(func() -> void: cursor.visible = true)
		button.focus_exited.connect(func() -> void: cursor.visible = false)

		var texture := TextureRect.new()
		texture.texture = data.get("battler_texture") as Texture2D
		texture.position = Vector2(10, 0)
		texture.size = Vector2(130, 100)
		texture.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		texture.modulate = Color(1, 1, 1, 0.25) if int(enemy["hp"]) <= 0 else Color.WHITE
		texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(texture)

		var label := Label.new()
		label.position = Vector2(0, 102)
		label.size = Vector2(150, 44)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.text = "%s\nHP %d / %d" % [
			str(data.get("display_name")),
			max(0, int(enemy["hp"])),
			int(enemy["max_hp"]),
		]
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(label)


func _refresh_status_view() -> void:
	for child in _status_list.get_children():
		child.queue_free()

	for actor in _actors:
		var label := Label.new()
		label.text = "%s  HP %d/%d  MP %d/%d" % [
			str(actor.get("display_name")),
			int(actor.get("hp")),
			int(actor.get("max_hp")),
			int(actor.get("mp")),
			int(actor.get("max_mp")),
		]
		_status_list.add_child(label)


func _start_actor_turn() -> void:
	if _check_battle_end():
		return

	_choosing_target = false
	_current_actor_index = _next_alive_actor_index(_current_actor_index)
	var actor := _actors[_current_actor_index]
	_log("%s's turn. Choose a command." % str(actor.get("display_name")))
	_set_command_enabled(true)
	_attack_button.grab_focus()
	_refresh_views()


func _choose_attack_target() -> void:
	if _battle_ended or _is_animating:
		return
	_choosing_target = true
	_log("Choose an enemy target. Press Enter to attack, Esc to cancel.")
	_refresh_enemy_view()
	call_deferred("_focus_first_enemy_target")


func _cancel_target_choice() -> void:
	_choosing_target = false
	_log("%s's turn. Choose a command." % str(_actors[_current_actor_index].get("display_name")))
	_refresh_enemy_view()
	_attack_button.grab_focus()


func _actor_attack(enemy_index: int) -> void:
	if _battle_ended or _is_animating or not _choosing_target:
		return
	if enemy_index < 0 or enemy_index >= _enemies.size():
		return

	var enemy := _enemies[enemy_index]
	if int(enemy["hp"]) <= 0:
		return

	var actor := _actors[_current_actor_index]
	var enemy_data := enemy["data"] as Resource
	var damage := _calculate_damage(int(actor.get("attack")), int(enemy_data.get("defense")))
	_choosing_target = false
	_set_command_enabled(false)
	_refresh_views()
	_log("%s attacks!" % str(actor.get("display_name")))
	await _play_actor_action(_current_actor_index, &"attack", 0.70)
	_log("%s hits %s!" % [str(actor.get("display_name")), str(enemy_data.get("display_name"))])
	await _show_hit_effect(_enemy_position(enemy_index) + Vector2(75, 50))
	enemy["hp"] = int(enemy["hp"]) - damage
	_enemies[enemy_index] = enemy
	_is_animating = true
	_refresh_views()
	_show_damage_popup(_effect_layer, _enemy_position(enemy_index) + Vector2(58, 42), damage)
	_log("%s takes %d damage." % [str(enemy_data.get("display_name")), damage])
	await get_tree().create_timer(0.55).timeout
	_is_animating = false
	_advance_after_actor_action()


func _actor_guard() -> void:
	if _battle_ended or _is_animating:
		return

	var actor := _actors[_current_actor_index]
	var actor_id := str(actor.get("actor_id"))
	if not _guarding_actor_ids.has(actor_id):
		_guarding_actor_ids.append(actor_id)
	_set_command_enabled(false)
	await _play_actor_action(_current_actor_index, &"guard", 0.32)
	_log("%s guards." % str(actor.get("display_name")))
	_advance_after_actor_action()


func _try_escape() -> void:
	if _battle_ended or _is_animating:
		return

	if randi_range(0, 99) < 70:
		_end_battle(false, "The party escaped.")
	else:
		_log("Escape failed.")
		_set_command_enabled(false)
		_enemy_turn()


func _advance_after_actor_action() -> void:
	_choosing_target = false
	_set_command_enabled(false)
	_refresh_views()
	if _check_battle_end():
		return

	_current_actor_index += 1
	if _current_actor_index >= _actors.size() or _next_alive_actor_index(_current_actor_index) == -1:
		_enemy_turn()
	else:
		_start_actor_turn()


func _enemy_turn() -> void:
	if _check_battle_end():
		return

	for enemy in _enemies:
		if int(enemy["hp"]) <= 0:
			continue

		var target := _random_alive_actor()
		if target == null:
			break

		var enemy_data := enemy["data"] as Resource
		var damage := _calculate_damage(int(enemy_data.get("attack")), int(target.get("defense")))
		if _guarding_actor_ids.has(str(target.get("actor_id"))):
			damage = maxi(1, int(ceilf(float(damage) * 0.5)))

		_log("%s attacks!" % str(enemy_data.get("display_name")))
		await get_tree().create_timer(0.35).timeout
		_log("%s hits %s!" % [str(enemy_data.get("display_name")), str(target.get("display_name"))])
		await _show_hit_effect(_actor_position(_actors.find(target)) + Vector2(64, 52))
		target.set("hp", maxi(0, int(target.get("hp")) - damage))
		_refresh_views()
		_show_damage_popup(_effect_layer, _actor_position(_actors.find(target)) + Vector2(50, 40), damage)
		_log("%s takes %d damage." % [str(target.get("display_name")), damage])
		await _play_actor_action(_actors.find(target), &"got_hit", 0.32)

	_guarding_actor_ids.clear()
	_current_actor_index = 0
	_refresh_views()
	if not _check_battle_end():
		_start_actor_turn()


func _check_battle_end() -> bool:
	if _battle_ended:
		return true

	if _alive_enemy_count() == 0:
		var exp_total := 0
		var gold := 0
		for enemy in _enemies:
			var data := enemy["data"] as Resource
			exp_total += int(data.get("exp_reward"))
			gold += int(data.get("gold_reward"))
		_end_battle(true, "Victory! Gained %d EXP and %d G." % [exp_total, gold])
		return true

	if _alive_actor_count() == 0:
		_end_battle(false, "Defeat. Everyone is unable to fight.")
		return true

	return false


func _end_battle(victory: bool, message: String) -> void:
	_battle_ended = true
	_battle_victory = victory
	_choosing_target = false
	_set_command_enabled(false)
	_close_button.visible = true
	_log(message)
	_refresh_views()
	if victory:
		for index in _actors.size():
			if not _is_actor_defeated(_actors[index]):
				_play_actor_animation(index, &"victory")
	battle_finished.emit(victory)
	_close_button.grab_focus()


func _finish_and_close(_victory: bool) -> void:
	get_tree().paused = _previous_pause_state
	queue_free()


func _set_command_enabled(enabled: bool) -> void:
	_attack_button.disabled = not enabled or _is_animating
	_guard_button.disabled = not enabled or _is_animating
	_escape_button.disabled = not enabled or _is_animating


func _focus_first_enemy_target() -> void:
	for button in _enemy_target_buttons:
		if button != null and not button.disabled:
			button.grab_focus()
			return


func _calculate_damage(attack: int, defense: int) -> int:
	var base := attack - int(defense / 2.0)
	return maxi(1, base + randi_range(-3, 3))


func _set_actor_base_animation(actor_index: int, animation_name: StringName) -> void:
	if _is_animating:
		return
	if actor_index < 0 or actor_index >= _actor_animation_states.size():
		return
	if _actor_animation_states[actor_index] == animation_name:
		return
	_actor_animation_states[actor_index] = animation_name
	_play_actor_animation(actor_index, animation_name)


func _play_actor_action(actor_index: int, animation_name: StringName, fallback_duration: float) -> void:
	_is_animating = true
	if animation_name == &"attack":
		_lunge_actor(actor_index)
	if actor_index >= 0 and actor_index < _actor_animation_states.size():
		_actor_animation_states[actor_index] = animation_name
	var duration := _play_actor_animation(actor_index, animation_name)
	if duration <= 0.0:
		duration = fallback_duration
	await get_tree().create_timer(duration).timeout
	_is_animating = false
	if actor_index >= 0 and actor_index < _actors.size():
		_actor_animation_states[actor_index] = &""
		_set_actor_base_animation(actor_index, _animation_for_actor(_actors[actor_index], actor_index == _current_actor_index))


func _play_actor_animation(actor_index: int, animation_name: StringName) -> float:
	if actor_index < 0 or actor_index >= _actors.size():
		return 0.0

	return _play_actor_animation_on_view(actor_index, animation_name)


func _lunge_actor(actor_index: int) -> void:
	var view := _actor_views[actor_index] if actor_index >= 0 and actor_index < _actor_views.size() else null
	if view == null:
		return

	var start_position := view.position
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(view, "position", start_position + Vector2(-34, 0), 0.12)
	tween.tween_property(view, "position", start_position, 0.18)


func _play_actor_animation_on_view(actor_index: int, animation_name: StringName) -> float:
	if actor_index < 0 or actor_index >= _actor_sprites.size():
		return 0.0

	var sprite := _actor_sprites[actor_index]
	if sprite == null or sprite.sprite_frames == null:
		print("Battle animation failed: missing sprite for actor index ", actor_index)
		return 0.0

	if not sprite.sprite_frames.has_animation(animation_name):
		print("Battle animation missing: ", animation_name, " for ", sprite.get_parent().name)
		animation_name = &"idle" if sprite.sprite_frames.has_animation(&"idle") else sprite.animation
	print("Battle animation: ", sprite.get_parent().name, " -> ", animation_name)
	sprite.stop()
	sprite.play(animation_name)
	return _animation_duration(sprite, animation_name)


func _animation_duration(sprite: AnimatedSprite2D, animation_name: StringName) -> float:
	if sprite == null or sprite.sprite_frames == null:
		return 0.0
	if not sprite.sprite_frames.has_animation(animation_name):
		return 0.0

	var frame_count := sprite.sprite_frames.get_frame_count(animation_name)
	var speed := sprite.sprite_frames.get_animation_speed(animation_name) * sprite.speed_scale
	if frame_count <= 0 or speed <= 0.0:
		return 0.0

	var duration := 0.0
	for frame_index in frame_count:
		duration += sprite.sprite_frames.get_frame_duration(animation_name, frame_index) / speed
	return clampf(duration, 0.22, 1.4)


func _show_damage_popup(parent: Control, position: Vector2, damage: int) -> void:
	var label := Label.new()
	label.text = str(damage)
	label.position = position
	label.size = Vector2(72, 28)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32))
	label.add_theme_font_size_override("font_size", 22)
	parent.add_child(label)

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(label, "position", position + Vector2(0, -28), 0.45)
	tween.tween_property(label, "modulate:a", 0.0, 0.45)
	tween.finished.connect(label.queue_free)


func _show_hit_effect(position: Vector2) -> void:
	_is_animating = true
	var flash := ColorRect.new()
	flash.color = Color(1.0, 0.92, 0.45, 0.92)
	flash.position = position - Vector2(22, 22)
	flash.size = Vector2(44, 44)
	flash.pivot_offset = Vector2(22, 22)
	flash.rotation = 0.78
	_effect_layer.add_child(flash)

	var ring := Panel.new()
	ring.position = position - Vector2(28, 28)
	ring.size = Vector2(56, 56)
	ring.modulate = Color(1.0, 0.45, 0.24, 0.9)
	_effect_layer.add_child(ring)

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(flash, "scale", Vector2(1.65, 1.65), 0.18).from(Vector2(0.25, 0.25))
	tween.tween_property(flash, "modulate:a", 0.0, 0.18)
	tween.tween_property(ring, "scale", Vector2(1.35, 1.35), 0.22).from(Vector2(0.45, 0.45))
	tween.tween_property(ring, "modulate:a", 0.0, 0.22)
	await tween.finished
	flash.queue_free()
	ring.queue_free()
	_is_animating = false


func _animation_for_actor(actor: Resource, is_current_actor: bool) -> StringName:
	if _battle_ended and _battle_victory and not _is_actor_defeated(actor):
		return &"victory"
	if _is_actor_defeated(actor):
		return &"dead"
	if _guarding_actor_ids.has(str(actor.get("actor_id"))):
		return &"guard"
	return &"idle" if is_current_actor else &"idle"


func _make_actor_battler_view(actor: Resource) -> Control:
	var battle_scene := actor.get("battle_scene") as PackedScene
	if battle_scene != null:
		return _make_scene_battler_view(actor, battle_scene)
	return _make_texture_battler_view(actor.get("battler_texture") as Texture2D)


func _make_scene_battler_view(actor: Resource, battle_scene: PackedScene) -> Control:
	var container := Control.new()
	container.process_mode = Node.PROCESS_MODE_ALWAYS
	container.size = Vector2(128, 128)
	container.custom_minimum_size = Vector2(128, 128)

	var battler := battle_scene.instantiate()
	battler.process_mode = Node.PROCESS_MODE_ALWAYS
	if battler.has_method("set_actor_data"):
		battler.call("set_actor_data", actor)
	var sprite := battler.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null:
		sprite.process_mode = Node.PROCESS_MODE_ALWAYS
		container.set_meta("battle_sprite", sprite)
	if battler is Node2D:
		battler.position = Vector2(64, 78)
		battler.scale = Vector2.ONE
	var movement := battler.get_node_or_null("GridMovement")
	if movement != null:
		movement.process_mode = Node.PROCESS_MODE_DISABLED
	var collision := battler.get_node_or_null("CollisionShape2D")
	if collision != null:
		collision.process_mode = Node.PROCESS_MODE_DISABLED
	container.add_child(battler)
	return container


func _make_texture_battler_view(texture: Texture2D) -> Control:
	var sprite := TextureRect.new()
	sprite.texture = _make_sv_battler_frame(texture)
	sprite.custom_minimum_size = Vector2(128, 128)
	sprite.size = Vector2(128, 128)
	sprite.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return sprite


func _actor_position(index: int) -> Vector2:
	var positions := [
		Vector2(535, 56),
		Vector2(500, 152),
		Vector2(545, 248),
		Vector2(470, 314),
	]
	return positions[index] if index < positions.size() else Vector2(500, 56 + index * 78)


func _enemy_position(index: int) -> Vector2:
	var positions := [
		Vector2(70, 38),
		Vector2(185, 150),
		Vector2(42, 228),
		Vector2(250, 70),
		Vector2(315, 220),
	]
	return positions[index] if index < positions.size() else Vector2(70 + index * 86, 120)


func _make_sv_battler_frame(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null

	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	var frame_width := int(texture.get_width() / 9.0)
	var frame_height := int(texture.get_height() / 6.0)
	atlas.region = Rect2(frame_width, 0, frame_width, frame_height)
	return atlas


func _next_alive_actor_index(start_index: int) -> int:
	for index in range(start_index, _actors.size()):
		if not _is_actor_defeated(_actors[index]):
			return index
	return -1


func _random_alive_actor() -> Resource:
	var alive: Array[Resource] = []
	for actor in _actors:
		if not _is_actor_defeated(actor):
			alive.append(actor)
	if alive.is_empty():
		return null
	return alive.pick_random()


func _is_actor_defeated(actor: Resource) -> bool:
	return int(actor.get("hp")) <= 0


func _alive_actor_count() -> int:
	var count := 0
	for actor in _actors:
		if not _is_actor_defeated(actor):
			count += 1
	return count


func _alive_enemy_count() -> int:
	var count := 0
	for enemy in _enemies:
		if int(enemy["hp"]) > 0:
			count += 1
	return count


func _log(message: String) -> void:
	if _log_label != null:
		_log_label.text = message
