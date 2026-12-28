extends CharacterBody2D
class_name NPC

signal interacted(npc: NPC)

@export var npc_data: NPCData

var player_in_range: bool = false
# var is_interactable: bool = true

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var interaction_prompt: Label = $Prompt
@onready var interaction_zone: Area2D = $InteractionZone


func _ready() -> void:
	interaction_zone.body_entered.connect(_on_player_entered)
	interaction_zone.body_exited.connect(_on_player_exited)
	interaction_prompt.visible = false

	if npc_data:
		setup_npc()
	else:
		push_warning("NPC '%s' has no NPCData assigned; interaction disabled." % name)

func setup_npc() -> void:
	if npc_data.sprite_frames:
		sprite.sprite_frames = npc_data.sprite_frames

	# Other initialization logic could be added here

func _unhandled_input(event: InputEvent) -> void:
	if !npc_data || !player_in_range: # || !is_interactable
		return

	if event.is_action_pressed("interact"):
		interacted.emit(self)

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
