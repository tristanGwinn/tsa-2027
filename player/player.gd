extends CharacterBody2D

@onready var dialogue_box = $Textbox

@export var move_speed : float = 300.0
var decel_modifier : float = 0.5

var output_velocity : Vector2 = Vector2.ZERO

var in_dialogue: bool = false

func _ready() -> void:
	dialogue_box.interaction_completed.connect(_free_from_dialogue)
	

func _physics_process(delta: float) -> void:
	# Create local variable to store the input vector
	var input_direction = Vector2.ZERO

	# Get the input direction (and normalize that john)
	input_direction.x = Input.get_axis("left", "right")
	input_direction.y = Input.get_axis("up", "down")
	input_direction = input_direction.normalized()

	# Compute output velocity
	if (input_direction != Vector2.ZERO):
		output_velocity = input_direction * move_speed
	else:
		# Decelerate player if no input 
		output_velocity.x = move_toward(output_velocity.x, 0, move_speed * decel_modifier)
		output_velocity.y = move_toward(output_velocity.y, 0, move_speed * decel_modifier)

	if in_dialogue:
		output_velocity = Vector2.ZERO

	# Apply output velocity
	velocity = output_velocity
	move_and_slide()

func _free_from_dialogue():
	in_dialogue = false