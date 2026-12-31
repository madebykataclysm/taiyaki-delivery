extends Node3D

var open := false
var tween: Tween
var current_chat := ""
var contacts := {
	"Contact1": {"icon": preload("res://assets/icon.svg"), "messages": ["Hello!"]}
}
var player: CharacterBody3D

@onready var ui: Control = $SubViewport/UI

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("phone"):
		open = !open
		player.locked = !open
		var target := Vector3(0.1, -0.04 if open else -0.3, -0.2)
		if tween:
			tween.kill()
		tween = create_tween()
		tween.tween_property(self, "position", target, 0.25)
	
	if open and event is InputEventMouse:
		var camera := get_viewport().get_camera_3d()
		var top_left := camera.unproject_position($Screen.to_global(Vector3(-0.04, 0.07, 0)))
		var bottom_right := camera.unproject_position($Screen.to_global(Vector3(0.04, -0.07, 0)))
		var click = event.duplicate()
		click.position = (event.position - top_left) / (bottom_right - top_left) * Vector2($SubViewport.size)
		click.global_position = click.position
		$SubViewport.push_input(click)
		
		
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	
	$Screen.material_override.albedo_texture = $SubViewport.get_texture()
	ui.get_node("Home/MessagesButton").pressed.connect(show_page.bind("Messages"))
	ui.get_node("Messages/BackButton").pressed.connect(show_page.bind("Home"))
	ui.get_node("Chat/BackButton").pressed.connect(show_page.bind("Messages"))
	for contact in contacts:
		var conversation := Button.new()
		conversation.text = contact
		conversation.icon = contacts[contact]["icon"]
		conversation.expand_icon = true
		conversation.custom_minimum_size = Vector2(300, 100)
		conversation.add_theme_font_size_override("font_size", 32)
		conversation.pressed.connect(open_chat.bind(contact))
		ui.get_node("Messages/Contacts").add_child(conversation)
		
	show_page("Home")

func show_page(page: String):
	for p in ["Home", "Messages", "Chat"]:
		ui.get_node(p).hide()
	ui.get_node(page).show()

func open_chat(contact: String):
	current_chat = contact
	ui.get_node("Chat/Name").text = contact
	ui.get_node("Chat/History").text = "\n\n".join(contacts[contact]["messages"])
	show_page("Chat")

func receive_text(contact: String, text: String):
	contacts[contact]["messages"].append(text)
	if current_chat == contact:
		ui.get_node("Chat/History").text = "\n\n".join(contacts[contact]["messages"])
