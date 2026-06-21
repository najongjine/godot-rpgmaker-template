extends Resource
class_name ActorData

@export var actor_id := ""
@export var display_name := "Actor"
@export var level := 1
@export var hp := 100
@export var max_hp := 100
@export var mp := 30
@export var max_mp := 30
@export var attack := 18
@export var defense := 8

@export var field_scene: PackedScene
@export var battle_scene: PackedScene
@export var cutscene_scene: PackedScene
@export var face_texture: Texture2D
@export var battler_texture: Texture2D
