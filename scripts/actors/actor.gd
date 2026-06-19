extends CharacterBody2D

@export var actor_data: Resource
@export var actor_name := "Actor"


func set_actor_data(data: Resource) -> void:
	actor_data = data
	if actor_data != null:
		actor_name = str(actor_data.get("display_name"))
