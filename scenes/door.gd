extends StaticBody3D

@export_file("*.tscn") var target: String
@export var spawn_name: String

func interact():
	get_tree().current_scene.call_deferred("change_scene", target, spawn_name)
