extends Node3D

var player: CharacterBody3D
var scene_holder: Node3D
var visited_scenes := {}
var changing = false

@onready var hud = $HUD

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	scene_holder = get_tree().get_first_node_in_group("scene")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func change_scene(path: String, spawn_name: String):
	if changing:
		return
	changing = true
	
	await hud.fade_to_black()
	
	var current_scene: Node = scene_holder.get_child(0)
	visited_scenes[current_scene.scene_file_path] = current_scene
	scene_holder.remove_child(current_scene)
	
	var packed: PackedScene = load(path)
	var new_scene: Node
	if visited_scenes.has(packed.resource_path):
		new_scene = visited_scenes[packed.resource_path]
	else:
		new_scene = packed.instantiate()
	
	scene_holder.add_child(new_scene)
	
	var marker: Marker3D = new_scene.find_child(spawn_name, true, false)
	
	var package: RigidBody3D = player.hold_item
		
	player.global_position = marker.global_position
	player.global_rotation.y = marker.global_rotation.y
	player.velocity = Vector3.ZERO
	if package != null:
		package.global_position = player.camera.global_position - player.camera.global_transform.basis.z * player.hold_distance
		package.linear_velocity = Vector3.ZERO
		package.angular_velocity = Vector3.ZERO
	
	await get_tree().create_timer(0.5).timeout
	await hud.fade_from_black()
	changing = false
