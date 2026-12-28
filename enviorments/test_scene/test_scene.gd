extends Node
###
## This scene is just for testing game systems in early development
###

@onready var player = $Player
@onready var player_textbox = $Player/Textbox

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	setup_npc_interations()

# Connects the NPC interaction signals
func setup_npc_interations():
	for npc in get_tree().get_nodes_in_group("npcs"):
		npc.interacted.connect(on_npc_interacted)	

func on_npc_interacted(npc: NPC) -> void:
	if (player.in_dialogue == false):
		player.in_dialogue = true
		player_textbox.start_dialogue(npc.npc_data.json_dialogue)
