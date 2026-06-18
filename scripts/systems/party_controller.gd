extends Node2D

@export var starting_members: Array[PackedScene] = []
@export var spawn_position := Vector2(120, 120)
@export var tile_size := 48

@onready var members_node: Node2D = $Members

var members: Array[CharacterBody2D] = []


func _ready() -> void:
	for actor_scene in starting_members:
		add_member(actor_scene)


func _physics_process(_delta: float) -> void:
	if members.is_empty() or _is_party_moving():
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


func add_member(actor_scene: PackedScene) -> void:
	if actor_scene == null:
		return

	var actor := actor_scene.instantiate() as CharacterBody2D
	if actor == null:
		return

	actor.position = _get_join_position()
	members_node.add_child(actor)
	members.append(actor)
	_sync_party_autoload()


func remove_member(actor: CharacterBody2D) -> void:
	if not members.has(actor):
		return
	members.erase(actor)
	_sync_party_autoload()
	actor.queue_free()


func set_leader(actor: CharacterBody2D) -> void:
	var index := members.find(actor)
	if index <= 0 or _is_party_moving():
		return
	var positions := _get_member_positions()
	members.remove_at(index)
	members.push_front(actor)
	_apply_formation_positions(positions)
	_sync_party_autoload()


func cycle_leader(offset: int) -> void:
	if members.size() < 2:
		return
	var positions := _get_member_positions()
	if offset > 0:
		members.push_back(members.pop_front())
	else:
		members.push_front(members.pop_back())
	_apply_formation_positions(positions)
	_sync_party_autoload()


func _try_move_party(direction: Vector2) -> void:
	var previous_positions := _get_member_positions()
	var leader_movement := _get_movement(members[0])
	if not bool(leader_movement.call("try_step", direction)):
		return

	for index in range(1, members.size()):
		_get_movement(members[index]).call("step_to", previous_positions[index - 1])


func _is_party_moving() -> bool:
	for actor in members:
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
	for actor in members:
		positions.append(actor.position)
	return positions


func _get_join_position() -> Vector2:
	if members.is_empty():
		return spawn_position
	if members.size() == 1:
		return members[0].position - Vector2(tile_size, 0.0)
	var last_position := members[-1].position
	return last_position + (last_position - members[-2].position)


func _apply_formation_positions(positions: Array[Vector2]) -> void:
	for index in members.size():
		members[index].position = positions[index]


func _get_movement(actor: CharacterBody2D) -> Node:
	return actor.get_node("GridMovement")


func _sync_party_autoload() -> void:
	if has_node("/root/Party"):
		get_node("/root/Party").call("set_members", members)
