extends CanvasLayer

const CHAR_READ_RATE = 0.07

@onready var textbox_container = $TextboxContainer
@onready var start_symbol = $TextboxContainer/MarginContainer/HBoxContainer/Start
@onready var end_symbol = $TextboxContainer/MarginContainer/HBoxContainer/End
@onready var contents = $TextboxContainer/MarginContainer/HBoxContainer/Text

@onready var options_container = $OptionContainer
@onready var option_contents = $OptionContainer/PanelContainer/MarginContainer/OptionList

signal textbox_is_free
signal interaction_completed

enum State {
	READY,
	READING,
	FINISHED
}

var dialogue_tree = []
var current_index: int = 0
var id_index_dict: Dictionary = {}

var text_queue: Array[String]

var waiting_for_exit: bool = false
var current_state = State.READY

var tween: Tween = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	hide_textbox()
	_clear_options()

func _process(delta):
	match current_state:
		State.READY:
			if(!text_queue.is_empty()):
				display_text()
		State.READING:
			if(Input.is_action_just_pressed("ui_accept") && tween != null):
				tween.stop()
				contents.visible_ratio = 1.0
				_end_text_read()
		State.FINISHED:
			if(Input.is_action_just_pressed("ui_accept")):
				_change_state(State.READY)
				if (waiting_for_exit):
					_clear_options()
					hide_textbox()
					interaction_completed.emit()
					waiting_for_exit = false

func queue_text(next_text):
	text_queue.push_back(next_text)

func hide_textbox():
	start_symbol.text = ""
	end_symbol.text = ""
	contents.text = ""
	textbox_container.hide()

func show_textbox():
	start_symbol.text = ">"
	textbox_container.show()

func display_text():
	var next_text = text_queue.pop_front()
	contents.text = next_text
	_change_state(State.READING)
	show_textbox()
	
	contents.visible_ratio = 0.0
	tween = get_tree().create_tween()
	tween.tween_property(contents, "visible_characters", len(next_text), len(next_text) * CHAR_READ_RATE).from(0)
	tween.connect("finished", _on_tween_finished)

func _on_tween_finished():
	_end_text_read()

func _end_text_read():
	end_symbol.text = "v"
	_change_state(State.FINISHED)

func _change_state(next_state):
	print("Changing texbox state to: ", str(next_state))
	
	if (next_state == State.READY && text_queue.is_empty()):
		textbox_is_free.emit()

	current_state = next_state

func start_dialogue(json_data: String, tree_index = null):
	var json = JSON.new()
	if json.parse(json_data) == OK:
		if json.data is Array:
			# Check for and select a specified dialogue tree
			if (tree_index != null) && (tree_index is int):
				dialogue_tree = json.data[tree_index]["tree"]
			else:
				dialogue_tree = json.data[0]["tree"]

			print("Reading a dialogue tree that is ", dialogue_tree.size(), " steps:\n", dialogue_tree)

			current_index = 0
			show_textbox()
			_process_dialogue()
		else:
			print("Error: JSON root must be an Array []")
	else:
		print("JSON Parse Error")

func _end_dialogue():
	id_index_dict.clear()
	waiting_for_exit = true

func _process_dialogue():
	if current_index >= dialogue_tree.size():
		_end_dialogue()
		return

	# Store the current step in the dialogue tree
	var step = dialogue_tree[current_index]
	print("current step: ", step)

	# Check the step for an ID, and update the dictionary if needed, this should help out _jump_to_id()
	if step.has("id"):
		var id = step["id"]
		if !id_index_dict.has(id):
			id_index_dict[id] = current_index
			print("ID has been logged: ", id)

	# The dialogue "order of operations" is as follows
	# "jump_to" -> "callback" -> "text" -> "options" 

	# Check for "jump_to"
	if step.has("jump_to") && !step.has("text") && !step.has("options"):
		# Store the value of "jump_to"
		var jump = step["jump_to"]
		if jump == null:
			_end_dialogue()
			return
		elif jump is String && jump != "":
			_jump_to_id(jump)
			return

	# TODO: add support for dialogue callbacks cause i lowk forgot to

	# Check for text 
	if step.has("text") && !step.has("options"):
		print("Queuing text...")
		queue_text(step["text"])
		current_index += 1
		_process_dialogue()
		return
	# If no text, check for options
	elif step.has("options"):
		if (text_queue.is_empty() && current_state == State.READY):
			_display_options(step)
			return
		else:
			print("Waiting for textbox to be free...")
			await textbox_is_free
			_display_options(step)
			return
	# If neither, advance the index and repeat
	else:
		print("Increased index.")
		current_index += 1
		_process_dialogue()

# Change the current tree index to match a specified id process will be the one with this ID.
func _jump_to_id(target_id: String):
	print("Jumping to ID: ", target_id)
	# First, check the dictionary
	if id_index_dict.has(target_id):
		current_index = id_index_dict[target_id]
		_process_dialogue()
		return
	# Then, iterate over the tree to find the ID
	for i in range(dialogue_tree.size()):
		if dialogue_tree[i].has("id") && dialogue_tree[i]["id"] == target_id:
			current_index = i
			_process_dialogue()
			return
	print("Error: Jump ID not found: " + target_id)
	_end_dialogue()

# Loop over all the options in the step, and create a button for each option
func _display_options(step):
	print("Displaying options...")
	_clear_options()
	options_container.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	for opt in step["options"]:
		var txt = opt.get("text", "Option")
		var jump = opt.get("jump_to", "")
		_create_option_button(txt, jump)
	option_contents.get_child(0).queue_free()# take out the trash

# Remove excess option buttons, and hide the options container
func _clear_options():
	for i in range(option_contents.get_child_count() - 1, 0, -1):
		option_contents.get_child(i).queue_free()
	options_container.visible = false

# This function creates new option buttons based on the original
func _create_option_button(text: String, jump_val):
	var btn = option_contents.get_child(0).duplicate()
	btn.text = "> " + text
	option_contents.add_child(btn)
	# Pass next_jump_val directly (can be String or null)
	btn.pressed.connect(_on_option_clicked.bind(jump_val))

# When an option is clicked, respond to its jump value
func _on_option_clicked(jump_val):
	_clear_options()
	if jump_val == null:
		_end_dialogue()
	elif jump_val is String:
		if jump_val == "":
			# if no target, just iterate the tree index
			current_index += 1
			_process_dialogue()
		else:
			# Go to a specified target
			_jump_to_id(jump_val)
	else:
		_end_dialogue()
