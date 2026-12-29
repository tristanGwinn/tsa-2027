extends Node

###
## This scene is just for testing game systems in early development
###

@onready var player = $Player
@onready var player_textbox = $Player/Textbox

func _ready() -> void:
	_setup_npc_interations()

## Connects the NPC interaction signals.
## This function is called on "ready".
func _setup_npc_interations():
	for npc in get_tree().get_nodes_in_group("npcs"):
		npc.interacted.connect(_on_npc_interacted)	

## Called by the npc.interacted signal.
func _on_npc_interacted(npc: NPC, tree_index) -> void:
	if (player.in_dialogue == false):
		player.in_dialogue = true
		player_textbox.start_dialogue(npc, npc.npc_data.json_dialogue, tree_index)
