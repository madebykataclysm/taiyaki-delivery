extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5

var locked = true
@export var mouse_sens := 0.003
@export var hold_strength := 10.0

@onready var head: Node3D = $Head
@onready var camera: Node3D = $Head/Camera3D
@onready var raycast: RayCast3D = $Head/Camera3D/RayCast3D
@onready var box = $"../Dialogue"
@onready var prompt = $"../HUD/Interact"
@onready var hold_marker = $HoldMarker 
var hold_item: RigidBody3D = null
var hold_distance: float

func _ready() -> void:
	camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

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
		#elif hold_item:
		#	hold_item.drop()
		#	hold_item = null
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
				print("grabbed")
	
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
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
	
	for i in get_slide_collision_count():
		var item := get_slide_collision(i)
		if hold_item != null and item.get_collider() == hold_item and item.get_normal().y > 0.5:
			release()
	
	var target = raycast.get_collider()
	var usable = target != null and target.has_method("interact") and (hold_item == null or target.is_in_group("door"))
	if usable and target.has_method("can_enter"):
		usable = target.can_enter()
	prompt.visible = usable and not box.visible
	
	if hold_item != null:
		var target_point = camera.global_position + -camera.global_transform.basis.z * hold_distance
		var to_target = target_point - hold_item.global_position
		if to_target.length() > hold_distance + 2.0:
			release()
		else:
			hold_item.linear_velocity = (to_target * hold_strength).limit_length(10.0)

func pick_up(item: RigidBody3D):
	hold_item = item
	item.hold(hold_marker)

func release():
	hold_item.angular_damp = 0.0
	hold_item.reparent(get_node("../SceneHolder").get_child(0))
	raycast.remove_exception(hold_item)
	hold_item.reparent(get_tree().get_first_node_in_group("scene").get_child(0))
	hold_item = null
	print("released")
