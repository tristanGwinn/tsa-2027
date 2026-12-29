extends CharacterBody2D
class_name NPC

signal interacted(npc: NPC, index)

@export var npc_data: NPCData

@export var tree_index = null

var player_in_range: bool = false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var interaction_prompt: Label = $Prompt
@onready var interaction_zone: Area2D = $InteractionZone

func _ready() -> void:
	interaction_zone.body_entered.connect(_on_player_entered)
	interaction_zone.body_exited.connect(_on_player_exited)
	interaction_prompt.visible = false

	if npc_data:
		print("Reading NPC data for '%s'" % name)
		setup_npc()
	else:
		push_warning("ERROR: NPC '%s' has no NPCData assigned; interaction disabled." % name)

# NPC initialization logic (setup the sprite and read dialogue file)
func setup_npc() -> void:
	# Setup NPC sprite
	if npc_data.sprite_frames:
		sprite.sprite_frames = npc_data.sprite_frames

	# Load dialogue trees from JSON file
	npc_data.json_dialogue = "[]"	# This should help mitigate any dumb user errors
	var json_filepath: String = "res://data/characters/dialogue/" + npc_data.id + ".json"
	var json_file = FileAccess.open(json_filepath, FileAccess.READ)

	# Check if the dialogue is valid, if so, store in the NPC resource
	if json_file != null:
		var json = JSON.new()
		var contents = json_file.get_as_text()
		if json.parse(contents) == OK:
			npc_data.json_dialogue = contents
			print("Succesfully read json dialogue for NPC '%s'" % npc_data.display_name)
		else:
			print("WARNING: invalid JSON array at ", json_filepath)
			print("JSON error message: ", json.get_error_message())
	else:
		print("WARNING: No dialogue .json file found for NPC '%s'" % npc_data.display_name)

# I read that using _unhandled_input() is a little faster and nice for this use case
func _unhandled_input(event: InputEvent) -> void:
	if !npc_data || !player_in_range: # || !is_interactable
		return

	if event.is_action_pressed("interact"):
		interacted.emit(self, tree_index)

func _on_player_entered(body: Node2D) -> void:
	if !npc_data:
		return
	if body.is_in_group("player"):
		player_in_range = true
		interaction_prompt.visible = true

func _on_player_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_range = false
		interaction_prompt.visible = false
