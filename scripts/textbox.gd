extends CanvasLayer

const CHAR_READ_RATE = 0.07

@onready var textbox_container = $TextboxContainer
@onready var start_symbol = $TextboxContainer/MarginContainer/HBoxContainer/Start
@onready var end_symbol = $TextboxContainer/MarginContainer/HBoxContainer/End
@onready var contents = $TextboxContainer/MarginContainer/HBoxContainer/Text

enum State {
	READY,
	READING,
	FINISHED
}

var text_queue = []

var current_state = State.READY

var tween = Tween.new()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	print("Starting state: READY")
	hide_textbox()
	queue_text("Hi there!!")
	queue_text("I'm just a friendly neighborhood text box.")
	queue_text("Wanna know a fun fact?")
	queue_text("Woohoo! I was worried you would say no...")
	queue_text("Anyways... Did you know that the quick brown fox jumped over the lazy dog???")
	queue_text("I was just as astonished as you are when I found that one out!!")

func _process(delta):
	match current_state:
		State.READY:
			if(!text_queue.is_empty()):
				display_text()
		State.READING:
			if(Input.is_action_just_pressed("ui_accept")):
				tween.stop()
				contents.visible_ratio = 1.0
				end_text_read()
		State.FINISHED:
			if(Input.is_action_just_pressed("ui_accept")):
				change_state(State.READY)
				hide_textbox()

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
	change_state(State.READING)
	show_textbox()
	
	contents.visible_ratio = 0.0
	tween = get_tree().create_tween()
	tween.tween_property(contents, "visible_characters", len(next_text), len(next_text) * CHAR_READ_RATE).from(0).finished
	tween.connect("finished", on_tween_finished)

func on_tween_finished():
	end_text_read()

func end_text_read():
	end_symbol.text = "v"
	change_state(State.FINISHED)

func change_state(next_state):
	current_state = next_state
	match current_state:
		State.READY:
			print("Changing state to: READY")
		State.READING:
			print("Changing state to: READING")
		State.FINISHED:
			print("Changing state to: FINISHED")
