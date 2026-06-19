extends Node

signal members_changed

var members: Array[Resource] = []


func set_members(new_members: Array[Resource]) -> void:
	members.clear()
	for member in new_members:
		members.append(member)
	members_changed.emit()


func get_leader() -> Resource:
	if members.is_empty():
		return null
	return members[0]
