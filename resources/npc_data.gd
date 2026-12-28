extends Resource
class_name NPCData

@export var id: String = ""
@export var display_name: String = ""
@export var sprite_frames: SpriteFrames
@export var facing_direction: Vector2 = Vector2.DOWN

@export_multiline var json_dialogue: String = "[]"

func get_data() -> Variant:
    var json = JSON.new()
    var error = json.parse(json_dialogue)
    if error == OK:
        return json.data
    else:
        push_error("JSON parse error")
        return []