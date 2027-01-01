extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5

@export var mouse_sens := 0.003
@export var hold_strength := 10.0
@export var acceleration := 20.0
@export var friction := 25.0
@export var bob_frequency := 2.0
@export var bob_height := 0.04
@export var tilt_angle := 1.5
@export var tilt_speed := 8.0
@export var drop_impact := 0.03
@export var max_drop := 0.25

@onready var head: Node3D = $Head
@onready var camera: Node3D = $Head/Camera3D
@onready var raycast: RayCast3D = $Head/Camera3D/RayCast3D
@onready var box = $"../Dialogue"
@onready var prompt = $"../HUD/Interact"

var locked = true
var hold_item: RigidBody3D = null
var hold_distance: float
var bob_time := 0.0
var breath := 0.0
var camera_start_pos: Vector3
var head_start_y: float
var was_on_floor := true
var drop := 0.0
var drop_angle := 0.0

func _ready() -> void:
	camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera_start_pos = camera.position
	head_start_y = head.position.y

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("unlock_mouse"):
		locked = !locked
	
	if locked:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if event is InputEventMouseMotion and locked:
		rotate_y(-event.relative.x * mouse_sens)
		head.rotate_x(-event.relative.y * mouse_sens)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-90.0), deg_to_rad(90.0))
	
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if box.visible:
			box.advance()
		elif raycast.is_colliding():
			var object = raycast.get_collider()
			if object.has_method("interact") and (hold_item == null or object.is_in_group("door")):
				prompt.hide()
				object.interact()
	
	if event.is_action_pressed("grab"):
		if box.visible:
			return
		elif raycast.is_colliding():
			var object = raycast.get_collider()
			if object.is_in_group("grabbable"):
				hold_item = object
				raycast.add_exception(hold_item)
				hold_item.reparent(get_tree().current_scene)
				hold_item.freeze = false
				hold_distance = maxf(camera.global_position.distance_to(raycast.get_collision_point()), 1.5)
				hold_item.angular_damp = 5.0
	
	if event.is_action_released("grab"):
		if hold_item != null:
			release()
				
func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	#if Input.is_action_just_pressed("jump") and is_on_floor() and not box.visible:
	#	velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("left", "right", "forward", "backward")
	
	if box.visible: # Stop player from moving while in dialogue
		input_dir = Vector2.ZERO
	
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var rate := acceleration if direction else friction
	velocity.x = move_toward(velocity.x, direction.x * SPEED, rate * delta)
	velocity.z = move_toward(velocity.z, direction.z * SPEED, rate * delta)

	var fall_speed = -velocity.y

	move_and_slide()
	
	# landing
	if is_on_floor() and !was_on_floor and fall_speed > 3.0:
		drop = minf(fall_speed * drop_impact, max_drop)
		drop_angle = deg_to_rad(minf(fall_speed * tilt_angle, 12.0))
	drop = lerpf(drop, 0.0, 5.0 * delta)
	drop_angle = lerpf(drop_angle, 0.0, 5.0 * delta)
	head.position.y = lerpf(head.position.y, head_start_y - drop, 7.0 * delta)
	camera.rotation.x = lerp_angle(camera.rotation.x, -drop_angle, 7.0 * delta)
	was_on_floor = is_on_floor()
	
	# headbob
	var horizontal_speed = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horizontal_speed > 0.5:
		bob_time += horizontal_speed * delta
		var offset = Vector3.ZERO
		offset.x = sin(bob_time * bob_frequency * 0.5) * bob_height * 0.5
		offset.y = sin(bob_time * bob_frequency) * bob_height
		camera.position = camera_start_pos + offset
	else:
		# breathing
		breath += delta
		var breath_offset = Vector3.ZERO
		breath_offset.y = sin(breath * 1.5) * 0.03
		camera.position = camera.position.lerp(camera_start_pos + breath_offset, 10.0 * delta)
	
	# tilt
	var target_tilt := -input_dir.x * deg_to_rad(tilt_angle)
	camera.rotation.z = lerp_angle(camera.rotation.z, target_tilt, tilt_speed * delta)
	
	for i in get_slide_collision_count():
		var item := get_slide_collision(i)
		if hold_item != null and item.get_collider() == hold_item and item.get_normal().y > 0.5:
			release()
	
	var target = raycast.get_collider()
	var usable = target != null and target.has_method("interact") and (hold_item == null or target.is_in_group("door"))
	if usable and target.has_method("can_enter"):
		usable = target.can_enter() or target.at_cargo_door()
	prompt.visible = usable and not box.visible
	
	if hold_item != null:
		var target_point = camera.global_position + -camera.global_transform.basis.z * hold_distance
		var to_target = target_point - hold_item.global_position
		if to_target.length() > hold_distance + 2.0:
			release()
		else:
			hold_item.linear_velocity = (to_target * hold_strength).limit_length(10.0)

func release():
	hold_item.angular_damp = 0.0
	raycast.remove_exception(hold_item)
	hold_item.reparent(get_tree().get_first_node_in_group("scene").get_child(0))
	hold_item = null
