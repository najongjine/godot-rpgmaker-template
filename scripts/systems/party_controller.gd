extends Node2D

const TEST_BATTLE_SCENE := preload("res://scenes/battle/battle_scene.tscn")

@export var starting_actors: Array[Resource] = []
@export var spawn_position := Vector2(120, 120)
@export var tile_size := 48

@onready var members_node: Node2D = $Members

var members: Array[Resource] = []
var field_members: Array[CharacterBody2D] = []
var _battle_instance: Node = null


func _ready() -> void:
	for actor_data in starting_actors:
		add_member(actor_data)


func _physics_process(_delta: float) -> void:
	if field_members.is_empty() or _is_party_moving():
		return

	var direction := _read_direction()
	if direction != Vector2.ZERO:
		_try_move_party(direction)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if _is_party_moving():
		return

	if event.keycode == KEY_Q:
		cycle_leader(-1)
	elif event.keycode == KEY_E:
		cycle_leader(1)
	elif event.keycode == KEY_B:
		start_test_battle()


func add_member(actor_data: Resource) -> void:
	if actor_data == null:
		return

	var field_scene := actor_data.get("field_scene") as PackedScene
	if field_scene == null:
		return

	var actor := field_scene.instantiate() as CharacterBody2D
	if actor == null:
		return

	if actor.has_method("set_actor_data"):
		actor.call("set_actor_data", actor_data)
	actor.position = _get_join_position()
	members_node.add_child(actor)
	members.append(actor_data)
	field_members.append(actor)
	_sync_party_autoload()


func remove_member(actor_data: Resource) -> void:
	var index := members.find(actor_data)
	if index == -1:
		return
	var actor := field_members[index]
	members.remove_at(index)
	field_members.remove_at(index)
	_sync_party_autoload()
	actor.queue_free()


func set_leader(actor_data: Resource) -> void:
	var index := members.find(actor_data)
	if index <= 0 or _is_party_moving():
		return
	var positions := _get_member_positions()
	var actor := field_members[index]
	members.remove_at(index)
	field_members.remove_at(index)
	members.push_front(actor_data)
	field_members.push_front(actor)
	_apply_formation_positions(positions)
	_sync_party_autoload()


func cycle_leader(offset: int) -> void:
	if members.size() < 2:
		return
	var positions := _get_member_positions()
	if offset > 0:
		members.push_back(members.pop_front())
		field_members.push_back(field_members.pop_front())
	else:
		members.push_front(members.pop_back())
		field_members.push_front(field_members.pop_back())
	_apply_formation_positions(positions)
	_sync_party_autoload()


func start_test_battle() -> void:
	if _battle_instance != null or members.is_empty():
		return

	_battle_instance = TEST_BATTLE_SCENE.instantiate()
	_battle_instance.tree_exited.connect(_clear_battle_instance)
	get_tree().current_scene.add_child(_battle_instance)


func _clear_battle_instance() -> void:
	_battle_instance = null


func _try_move_party(direction: Vector2) -> void:
	var previous_positions := _get_member_positions()
	var leader_movement := _get_movement(field_members[0])
	if not bool(leader_movement.call("try_step", direction)):
		return

	for index in range(1, field_members.size()):
		_get_movement(field_members[index]).call("step_to", previous_positions[index - 1])


func _is_party_moving() -> bool:
	for actor in field_members:
		if bool(_get_movement(actor).get("is_moving")):
			return true
	return false


func _read_direction() -> Vector2:
	if Input.is_action_pressed("downward"):
		return Vector2.DOWN
	if Input.is_action_pressed("leftward"):
		return Vector2.LEFT
	if Input.is_action_pressed("rightward"):
		return Vector2.RIGHT
	if Input.is_action_pressed("upward"):
		return Vector2.UP
	return Vector2.ZERO


func _get_member_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for actor in field_members:
		positions.append(actor.position)
	return positions


func _get_join_position() -> Vector2:
	if field_members.is_empty():
		return spawn_position
	if field_members.size() == 1:
		return field_members[0].position - Vector2(tile_size, 0.0)
	var last_position := field_members[-1].position
	return last_position + (last_position - field_members[-2].position)


func _apply_formation_positions(positions: Array[Vector2]) -> void:
	for index in field_members.size():
		field_members[index].position = positions[index]


func _get_movement(actor: CharacterBody2D) -> Node:
	return actor.get_node("GridMovement")


func _sync_party_autoload() -> void:
	if has_node("/root/Party"):
		get_node("/root/Party").call("set_members", members)
