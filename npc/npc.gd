extends StaticBody3D

@onready var box: CanvasLayer
@export var conversations: Array[Conversation]
@export var delivery_npc := false
#come back to this, add states for delivery stuff dialogue changes during a delivery and after
#delivery.gd

var current: int = 0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	box = get_tree().get_first_node_in_group("dialogue")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func interact():
	if conversations.is_empty():
		return
	
	box.start(conversations[current])
	if current < conversations.size() - 1:
		current += 1
