extends Node2D

@export_file("*.json") var dialogue_json := ""
@export_file("*.json") var cutscene_json := ""


func can_interact() -> bool:
	return true


func interact(_actor: Node = null) -> void:
	if not cutscene_json.is_empty() and has_node("/root/CutscenePlayer"):
		await get_node("/root/CutscenePlayer").call("play_json", cutscene_json)
		return
	if not dialogue_json.is_empty() and has_node("/root/DialogueManager"):
		await get_node("/root/DialogueManager").call("play_json", dialogue_json)
