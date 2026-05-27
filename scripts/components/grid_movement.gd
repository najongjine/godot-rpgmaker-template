extends Node

signal step_finished

@export var tile_size := 48
@export var step_duration := 0.18
@export var grid_origin := Vector2(24, 24)

@onready var actor: CharacterBody2D = get_parent() as CharacterBody2D

var is_moving := false
var _target_position: Vector2


func _ready() -> void:
	actor.position = (actor.position - grid_origin).snapped(Vector2(tile_size, tile_size)) + grid_origin
	_target_position = actor.position


func try_step(direction: Vector2) -> bool:
	if is_moving:
		return false

	var motion := direction * tile_size
	if actor.test_move(actor.transform, motion):
		return false

	step_to(actor.position + motion)
	return true


func step_to(target_position: Vector2) -> void:
	if is_moving:
		return

	_target_position = target_position
	is_moving = true


func _physics_process(delta: float) -> void:
	if not is_moving:
		return

	var pixels_per_second := float(tile_size) / step_duration
	actor.position = actor.position.move_toward(_target_position, pixels_per_second * delta)
	if not actor.position.is_equal_approx(_target_position):
		return

	actor.position = _target_position
	is_moving = false
	step_finished.emit()
