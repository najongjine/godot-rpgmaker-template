extends Node

signal step_finished

@export var tile_size := 48
@export var step_duration := 0.18
@export var grid_origin := Vector2(24, 24)
@export var sprite_path: NodePath = ^"../AnimatedSprite2D"

@onready var actor: CharacterBody2D = get_parent() as CharacterBody2D
@onready var sprite: AnimatedSprite2D = get_node_or_null(sprite_path) as AnimatedSprite2D

var is_moving := false
var _start_position: Vector2
var _target_position: Vector2
var _facing_direction := Vector2.DOWN


func _ready() -> void:
	actor.position = (actor.position - grid_origin).snapped(Vector2(tile_size, tile_size)) + grid_origin
	_start_position = actor.position
	_target_position = actor.position
	_update_sprite_idle()


func try_step(direction: Vector2) -> bool:
	if is_moving:
		return false

	var motion := direction * tile_size
	if actor.test_move(actor.transform, motion):
		_set_facing(direction)
		return false

	_set_facing(direction)
	step_to(actor.position + motion)
	return true


func step_to(target_position: Vector2) -> void:
	if is_moving:
		return

	var direction := (target_position - actor.position).normalized()
	if direction != Vector2.ZERO:
		_set_facing(direction)
	_start_position = actor.position
	_target_position = target_position
	is_moving = true
	_update_sprite_walking()


func get_facing_direction() -> Vector2:
	return _facing_direction


func _physics_process(delta: float) -> void:
	if not is_moving:
		return

	var pixels_per_second := float(tile_size) / step_duration
	actor.position = actor.position.move_toward(_target_position, pixels_per_second * delta)
	_update_sprite_moving_frame()
	if not actor.position.is_equal_approx(_target_position):
		return

	actor.position = _target_position
	is_moving = false
	_update_sprite_idle()
	step_finished.emit()


func _set_facing(direction: Vector2) -> void:
	if absf(direction.x) > absf(direction.y):
		_facing_direction = Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
	elif direction.y != 0.0:
		_facing_direction = Vector2.DOWN if direction.y > 0.0 else Vector2.UP


func _update_sprite_walking() -> void:
	if sprite == null or sprite.sprite_frames == null:
		return

	var animation_name := _animation_name_for_direction(_facing_direction)
	if sprite.sprite_frames.has_animation(animation_name):
		sprite.animation = animation_name
		sprite.frame = 0
		sprite.stop()
	elif sprite.sprite_frames.has_animation(&"default"):
		sprite.animation = &"default"
		sprite.frame = 0
		sprite.stop()


func _update_sprite_moving_frame() -> void:
	if sprite == null or sprite.sprite_frames == null:
		return

	var animation_name := _animation_name_for_direction(_facing_direction)
	if not sprite.sprite_frames.has_animation(animation_name):
		if not sprite.sprite_frames.has_animation(&"default"):
			return
		animation_name = &"default"

	if sprite.animation != animation_name:
		sprite.animation = animation_name

	var total_distance := _start_position.distance_to(_target_position)
	if total_distance <= 0.0:
		return

	var moved_distance := _start_position.distance_to(actor.position)
	var progress := clampf(moved_distance / total_distance, 0.0, 0.999)
	var frame_count := sprite.sprite_frames.get_frame_count(animation_name)
	if frame_count <= 0:
		return

	sprite.frame = clampi(int(progress * frame_count), 0, frame_count - 1)


func _update_sprite_idle() -> void:
	if sprite == null or sprite.sprite_frames == null:
		return

	var animation_name := _animation_name_for_direction(_facing_direction)
	if sprite.sprite_frames.has_animation(animation_name):
		sprite.animation = animation_name
		sprite.frame = min(1, sprite.sprite_frames.get_frame_count(animation_name) - 1)
	elif sprite.sprite_frames.has_animation(&"default"):
		sprite.animation = &"default"
		sprite.frame = 0
	sprite.stop()


func _animation_name_for_direction(direction: Vector2) -> StringName:
	if direction == Vector2.LEFT:
		return &"walk_left"
	if direction == Vector2.RIGHT:
		return &"walk_right"
	if direction == Vector2.UP:
		return &"walk_up"
	return &"walk_down"
