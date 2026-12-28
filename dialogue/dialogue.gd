extends CanvasLayer

@onready var speaker_label: Label = $Panel/MarginContainer/VBoxContainer/SpeakerLabel
@onready var text_label: Label = $Panel/MarginContainer/VBoxContainer/TextLabel
@onready var choice_list: VBoxContainer = $Panel/MarginContainer/VBoxContainer/ChoiceList

var lines: Array[Line] = []
var index := 0

var conversation: Conversation
var choosing := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	hide()

func start(new_conversation: Conversation):
	if new_conversation.lines.is_empty():
		return
		
	conversation = new_conversation
	lines = conversation.lines
	index = 0
	show()
	show_line()

func show_line():
	speaker_label.text = lines[index].speaker
	text_label.text = lines[index].text
	
func advance():
	if choosing:
		return
	
	if index < lines.size() - 1:
		index += 1
		show_line()
	elif conversation.choices.is_empty():
		hide()
	else: 
		show_choices()

func show_choices():
	choosing = true
	
	for choice in conversation.choices:
		var button := Button.new()
		button.text = choice.text
		button.pressed.connect(pick.bind(choice))
		choice_list.add_child(button)

func pick(choice: Choice):
	choosing = false
	
	for button in choice_list.get_children():
		button.queue_free()
	
	if choice.next:
		start(choice.next)
	else:
		hide()
