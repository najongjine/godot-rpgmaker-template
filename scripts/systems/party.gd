extends Node

signal members_changed

var members: Array[CharacterBody2D] = []


func set_members(new_members: Array[CharacterBody2D]) -> void:
	members.clear()
	for member in new_members:
		members.append(member)
	members_changed.emit()


func get_leader() -> CharacterBody2D:
	if members.is_empty():
		return null
	return members[0]
