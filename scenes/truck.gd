extends CharacterBody3D

@export var max_speed := 12.0
@export var reverse_speed := 4.0
@export var acceleration := 4.0
@export var drag := 3.0
@export var turn_speed := 1.0

var speed := 0.0
var steering := 0.0

# camera
var locked = true
@export var mouse_sens: float = 0.003
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var steering_wheel: MeshInstance3D = $WheelHolder/SteeringWheel
@onready var raycast: RayCast3D = $RayCast3D

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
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
	if not is_on_floor():
		velocity += get_gravity() * delta
		
	var angled_up := Vector3.UP
	if raycast.is_colliding():
		angled_up = raycast.get_collision_normal()
	print(angled_up)
	
	var current_up := global_transform.basis.y
	var tilt := Quaternion(current_up, angled_up)
	var angled_basis := Basis(tilt) * global_transform.basis
	global_transform.basis = global_transform.basis.slerp(angled_basis, 8.0 * delta).orthonormalized()
	
	rotate_object_local(Vector3.UP, steering * turn_speed * (speed / max_speed) * delta)
	
	var input_dir := Input.get_axis("backward", "forward")
	if input_dir > 0:
		speed = move_toward(speed, max_speed, acceleration * delta)
	elif input_dir < 0:
		speed = move_toward(speed, -reverse_speed, acceleration * delta)
	else:
		speed = move_toward(speed, 0.0, drag * delta)
	
	var forward := -transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	
	move_and_slide()
	
	steering_wheel.rotation.y = steering * deg_to_rad(135.0)
	
	 #if not Input.is_action_pressed("look"):
		#head.rotation.y = lerp_angle(head.rotation.y, 0.0, 5.0 * delta)
		#camera.rotation.x = lerp_angle(camera.rotation.x, 0.0, 5.0 * delta)
