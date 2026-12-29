extends Resource
class_name NPCData

@export var id: String = ""
@export var display_name: String = ""
@export var sprite_frames: SpriteFrames
@export var facing_direction: Vector2 = Vector2.DOWN

@export_multiline var json_dialogue: String = "[]"