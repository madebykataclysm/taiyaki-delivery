extends CharacterBody3D

@export var max_speed := 12.0
@export var reverse_speed := 4.0
@export var acceleration := 4.0
@export var drag := 3.0
@export var turn_speed := 1.0
@export var height_above_road := 1.25

var speed := 0.0
var steering := 0.0
var driving = false
var player: CharacterBody3D

# camera
var locked = true
@export var mouse_sens: float = 0.003

@onready var head: Node3D = $TruckHead
@onready var camera: Camera3D = $TruckHead/TruckCam
@onready var steering_wheel: MeshInstance3D = $WheelHolder/SteeringWheel
@onready var front_ray: RayCast3D = $FrontRay
@onready var back_ray: RayCast3D = $BackRay
@onready var exit_marker: Marker3D = $ExitMarker
@onready var exit_ray: RayCast3D = $ExitMarker/ExitRay

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if not driving:
		return
	
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		exit_ray.force_raycast_update()
		if exit_ray.is_colliding():
			var exit_pos := exit_ray.get_collision_point()
			exit_truck(exit_pos)
		
		return
	
	if event.is_action_pressed("unlock_mouse"):
		locked = !locked
	
	if locked:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if event is InputEventMouseMotion and locked:
		if Input.is_action_pressed("look"): # right click to look around
			head.rotate_y(-event.relative.x * mouse_sens)
			head.rotation.y = clamp(head.rotation.y, deg_to_rad(-120.0), deg_to_rad(120.0))
			camera.rotate_x(-event.relative.y * mouse_sens)
			camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-45.0), deg_to_rad(45.0))
		else: # steering wheel
			steering -= event.relative.x * mouse_sens
			steering = clamp(steering, -1.0, 1.0)

func _physics_process(delta: float) -> void:
	var input_dir := Input.get_axis("backward", "forward") if driving else 0.0
	if input_dir > 0:
		speed = move_toward(speed, max_speed, acceleration * delta)
	elif input_dir < 0:
		speed = move_toward(speed, -reverse_speed, acceleration * delta)
	else:
		speed = move_toward(speed, 0.0, drag * delta)
	
	var angled_up := Vector3.UP #direction out of the road
	var road_point := Vector3.ZERO #point on the road directly under truck
	var on_ground := true
	
	if front_ray.is_colliding() and back_ray.is_colliding():
		var front := front_ray.get_collision_point()
		var back := back_ray.get_collision_point()
		angled_up = global_transform.basis.x.cross((front - back).normalized()).normalized()
		road_point = (front + back) / 2.0
	elif front_ray.is_colliding():
		angled_up = front_ray.get_collision_normal()
		road_point = front_ray.get_collision_point()
	elif back_ray.is_colliding():
		angled_up = back_ray.get_collision_normal()
		road_point = back_ray.get_collision_point()
	else:
		on_ground = false
	
	var tilt := Quaternion(global_transform.basis.y, angled_up)
	var angled_basis := Basis(tilt) * global_transform.basis
	global_transform.basis = global_transform.basis.slerp(angled_basis, 8.0 * delta).orthonormalized()
	rotate_object_local(Vector3.UP, steering * turn_speed * (speed / max_speed) * delta)
	
	var forward := -global_transform.basis.z
	if on_ground:
		up_direction = angled_up
		var target := road_point + angled_up * height_above_road
		var height_error := (target - global_position).dot(angled_up)
		velocity = forward * speed + angled_up * height_error * 10.0
	else:
		up_direction = Vector3.UP
		velocity.x = forward.x * speed
		velocity.z = forward.z * speed
		velocity += get_gravity() * delta
	
	move_and_slide()
	
	if front_ray.is_colliding():
		print("height: ", global_position.y - road_point.y, "  setting: ", height_above_road, "  road y: ", road_point.y, "  hit: ", front_ray.get_collider().name)
	
	steering_wheel.rotation.y = steering * deg_to_rad(135.0)
	
	 #if not Input.is_action_pressed("look"):
		#head.rotation.y = lerp_angle(head.rotation.y, 0.0, 5.0 * delta)
		#camera.rotation.x = lerp_angle(camera.rotation.x, 0.0, 5.0 * delta)

func interact():
	player = get_tree().get_first_node_in_group("player")
	driving = true
	player.hide()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	camera.make_current()

func exit_truck(exit_pos: Vector3):
	driving = false
	speed = 0.0
	player.global_position = exit_pos
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.show()
	player.get_node("Head/Camera3D").make_current()
