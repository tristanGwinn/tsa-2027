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

var interaction_sender: Node = null

var dialogue_tree = []
var current_index: int = 0
var id_index_dict: Dictionary = {}

var text_queue: Array[String]

var final_text: String = ""
var waiting_for_exit: bool = false
var trigger_closeout: bool = false

var current_state = State.READY

var tween: Tween = null

## Called when the node enters the scene tree for the first time.
func _ready() -> void:
	hide_textbox()
	_clear_options()

func _process(delta):
	match current_state:
		# Case 1: display text if text_queue is not empty
		State.READY:
			if trigger_closeout:
				dialogue_closeout()
			if(!text_queue.is_empty()):
				_display_text()
		# Case 2: Skip the typewriter effect and display all contents if the user interacts
		State.READING:
			if(tween != null && Input.is_action_just_pressed("interact")):
				tween.stop()
				contents.visible_ratio = 1.0
				_end_text_read()
		# Case 3: Wait for a user interaction, and finish interaction if waiting on player to exit
		State.FINISHED:
			if(Input.is_action_just_pressed("interact")):
				_change_state(State.READY)
				if waiting_for_exit && text_queue.is_empty():
					trigger_closeout = true

## Add text to the display queue
func queue_text(next_text: String):
	text_queue.push_back(next_text)

## Performs all closeout logic (clear text, hide textbox, etc...)
func dialogue_closeout():
	_clear_options()
	hide_textbox()
	text_queue.clear()
	interaction_completed.emit()
	final_text = ""
	waiting_for_exit = false
	trigger_closeout = false


func hide_textbox():
	start_symbol.text = ""
	end_symbol.text = ""
	contents.text = ""
	textbox_container.hide()

func show_textbox():
	start_symbol.text = ">"
	textbox_container.show()

## Read out the next string in the text display queue
func _display_text():
	var next_text = text_queue.pop_front()
	contents.text = next_text
	_change_state(State.READING)
	show_textbox()
	
	contents.visible_ratio = 0.0
	tween = get_tree().create_tween()
	tween.tween_property(contents, "visible_characters", len(next_text), len(next_text) * CHAR_READ_RATE).from(0)
	tween.connect("finished", _on_tween_finished)
	if final_text == next_text:
		trigger_closeout = true
		print("Closing dialogue upon READY...")


## Executes once the text has been read out, and executes end logic
func _on_tween_finished():
	_end_text_read()

## Display end symbol, and update the state
func _end_text_read():
	end_symbol.text = "v"
	_change_state(State.FINISHED)

## Adjust the textbox's state to match the input
func _change_state(next_state):
	print("Changing texbox state to: ", str(next_state))
	
	if (next_state == State.READY && text_queue.is_empty()):
		textbox_is_free.emit()

	current_state = next_state

## Process incoming dialogue data and begin the appropriate dialogue interaction
func start_dialogue(sender: Node, json_data: String, tree_index = null):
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
			interaction_sender = sender
			show_textbox()
			_process_dialogue()
		else:
			print("Error: JSON root must be an Array []")
			interaction_completed.emit()
	else:
		print("JSON Parse Error")
		interaction_completed.emit()

## Clear interaction specific data and begin waiting on the user to exit
func _end_dialogue():
	print("Dialogue is set to end.")
	id_index_dict.clear()
	interaction_sender = null
	waiting_for_exit = true
	if !text_queue.is_empty():
		final_text = text_queue.back()
		print("Text '%s' will trigger a close on READY" % final_text)
	else:
		trigger_closeout = true
		print("Closing dialogue upon READY...")

## Process the current step in the dialogue tree.
## The process "order of operations" is as follows:[br]
## 1. Check if the current state is in the tree's bounds[br]
## 2. Log the step's ID if it has not been logged previously[br]
## 3. Check for and execute callback logic[br]
## 4. Read out any text or display options[br]
## 6. Check for and respond to jump instruction.[br]
## 7. Iterate process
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

	if (step.has("callback") && step["callback"] != ""):
		if interaction_sender && interaction_sender.has_method(step["callback"]):
			interaction_sender.call(step["callback"])
		else:
			print("ERROR: dialogue callback '", step["callback"], "' not found in sender '%s'" % interaction_sender.name)

	# Check for text 
	if step.has("text") && !step.has("options"):
		print("Queuing text...")
		queue_text(step["text"])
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

	# Check for "jump_to"
	if step.has("jump_to"):
		# Store the value of "jump_to"
		var jump = step["jump_to"]
		if jump == null:
			_end_dialogue()
			return
		elif jump is String && jump != "":
			_jump_to_id(jump)
			return
	else:
		current_index += 1
		_process_dialogue()


## Change the current tree index to match a specified id process will be the one with this ID.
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

## Loop over all the options in the step, and create a button for each option
func _display_options(step):
	print("Displaying options...")
	_clear_options()
	options_container.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	for opt in step["options"]:
		var txt = opt.get("text", "Option")
		var jump = opt.get("jump_to", "")
		_create_option_button(txt, jump)

## Remove all option buttons and hide the container
func _clear_options():
	for child in option_contents.get_children():
		child.queue_free()
	options_container.visible = false

## This function creates new option button
func _create_option_button(text: String, jump_val):
	var btn = Button.new()

	# This is a placeholder visual element
	# that will be changed later in development
	btn.flat = true
	btn.alignment = 0	# 0 = Left
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_font_size_override("font_size", 25)

	btn.text = "> " + text
	option_contents.add_child(btn)

	# Pass next_jump_val directly (can be String or null)
	btn.pressed.connect(_on_option_clicked.bind(jump_val))

## When an option is clicked, respond to its jump value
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
