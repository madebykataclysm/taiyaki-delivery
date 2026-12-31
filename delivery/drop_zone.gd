extends Area3D

var player: CharacterBody3D
var phone: Node3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	phone = get_tree().get_first_node_in_group("phone")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	for item in get_overlapping_bodies():
		if item.is_in_group("grabbable") and item.freeze == false and player.hold_item != item and item.linear_velocity.length() < 0.1:
			item.remove_from_group("grabbable")
			item.freeze = true
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color.GREEN
			item.get_node("MeshInstance3D").material_override = mat
			phone.receive_text("Contact1", "Delivered. Thanks.")
