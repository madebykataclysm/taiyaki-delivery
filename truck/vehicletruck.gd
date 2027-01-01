extends VehicleBody3D

@export var max_speed := 12.0
@export var reverse_speed := 4.0
@export var engine_power := 4000.0
@export var brake_power := 50.0
@export var coast_brake := 5.0
@export var max_steer_degrees := 25
@export var steer_speed := 2.0

var wheel_input := 0.0
var driving := false
var player: CharacterBody3D
var wheel_pos := {}
var warning_enabled := false
var cargo_door_scale: float
var cargo_door_open := false
var cargo_door_tween: Tween
var stowed := Vector3(0, 0.35, -1.84)
var out := Vector3(0, 0.35, -5.8)
var down := Vector3(0, 0.02, -5.677)

#camera
var locked := true
@export var mouse_sens : float = 0.003

@onready var head: Node3D = $Cab/TruckHead
@onready var camera: Camera3D = $Cab/TruckHead/TruckCam
@onready var steering_wheel: Node3D = $Cab/WheelHolder/SteeringWheel
@onready var exit_ray: RayCast3D = $Cab/ExitMarker/ExitRay
@onready var load_zone: Area3D = $LoadZone
@onready var warning = $"../../../HUD/Warning"
@onready var cargo_door: MeshInstance3D = $truck2/CargoDoor
@onready var cargo_door_collision: CollisionShape3D = $CargoDoorCollision
@onready var ramp: Node3D = $Ramp
@onready var ramp_collision: CollisionShape3D = $RampCollision

func _enter_tree() -> void:
	for wheel in wheel_pos:
		wheel.transform = wheel_pos[wheel]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if get_tree().get_first_node_in_group("player") == null: # for testing purposes
		driving = true
		camera.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		player = get_tree().get_first_node_in_group("player")
	cargo_door_scale = cargo_door.scale.y
	ramp.position = stowed
	can_sleep = false
	for child in get_children():
		if child is VehicleWheel3D:
			wheel_pos[child] = child.transform
	
func _unhandled_input(event: InputEvent) -> void:
	if not driving:
		return
	
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		exit_ray.force_raycast_update()
		var can_exit := linear_velocity.length() < 0.5 and global_transform.basis.y.y > 0.9
		if exit_ray.is_colliding() and can_exit:
			exit_truck(exit_ray.get_collision_point())
		else:
			show_warning()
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
			wheel_input = clamp(wheel_input - event.relative.x * mouse_sens, -1.0, 1.0)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	var input_dir := Input.get_axis("backward", "forward") if driving else 0.0
	var forward_speed := linear_velocity.dot(global_transform.basis.z)
	
	engine_force = 0.0
	brake = 0.0
	if not driving:
		brake = brake_power
	elif input_dir < 0.0 and forward_speed > 0.5:
		brake = brake_power
	elif input_dir < 0.0 and forward_speed > -reverse_speed:
		engine_force = input_dir * engine_power
	elif input_dir > 0.0 and forward_speed < max_speed:
		engine_force = input_dir * engine_power
	elif input_dir == 0.0:
		brake = coast_brake

	var target_steer := wheel_input * deg_to_rad(max_steer_degrees)
	steering = move_toward(steering, target_steer, steer_speed * delta)
	steering_wheel.rotation.y = wheel_input * deg_to_rad(135.0)

func interact():
	if at_cargo_door():
		if cargo_door_tween and cargo_door_tween.is_running():
			return
		interact_cargo_door()
		return
	
	if not can_enter():
		return
	
	for item in load_zone.get_overlapping_bodies():
		if item.is_in_group("grabbable"):
			item.freeze = true
			item.reparent(load_zone)
			item.rotation = item.rotation.snappedf(deg_to_rad(90.0))
			item.position.x = clampf(item.position.x, -0.7, 0.7)
			item.position.z = clampf(item.position.z, -2.4, 2.4)
			item.position.y += 0.1
			item.move_and_collide(-global_transform.basis.y * 3.0)
	
	driving = true
	player.hide()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	camera.make_current()

func exit_truck(exit_pos: Vector3) -> void:
	driving = false
	player.global_position = exit_pos
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.show()
	player.get_node("Head/Camera3D").make_current()

func can_enter() -> bool:
	return player != null and to_local(player.global_position).z > 2.0 and to_local(player.global_position).x > 1.0 and !cargo_door_open

func show_warning() -> void:
	if warning_enabled:
		return
	warning_enabled = true
	warning.show()
	await get_tree().create_timer(1.0).timeout
	warning.hide()
	await get_tree().create_timer(0.5).timeout
	warning_enabled = false

func at_cargo_door() -> bool:
	return player != null and to_local(player.global_position).z < -3.9 and to_local(player.global_position).x > -1.3 and to_local(player.global_position).x < 1.3

func interact_cargo_door() -> void:
	if cargo_door_tween:
		cargo_door_tween.kill()
		
	cargo_door_open = !cargo_door_open
	cargo_door_collision.disabled = cargo_door_open
	cargo_door_tween = create_tween()
	
	if cargo_door_open:
		cargo_door_tween.tween_property(cargo_door, "scale:y", cargo_door_scale * 0.08, 0.8)
		cargo_door_tween.tween_property(ramp, "position", out, 0.8)
		cargo_door_tween.tween_property(ramp, "position", down, 0.5)
		cargo_door_tween.parallel().tween_property(ramp, "rotation_degrees:x", -10.0, 0.5)
	else:
		cargo_door_tween.tween_property(ramp, "position", out, 0.5)
		cargo_door_tween.parallel().tween_property(ramp, "rotation_degrees:x", 0, 0.5)
		cargo_door_tween.tween_property(ramp, "position", stowed, 0.8)
		cargo_door_tween.tween_property(cargo_door, "scale:y", cargo_door_scale, 0.8)
