extends CharacterBody3D

@export var walk_speed := 5.2
@export var sprint_speed := 7.8
@export var crouch_speed := 2.8
@export var aim_speed := 2.5
@export var slide_speed := 10.0
@export var slide_duration := 0.68
@export var jump_velocity := 4.6
@export var mouse_sensitivity := 0.0025
@export var touch_sensitivity := 0.0032
@export var acceleration := 18.0
@export var air_control := 7.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pitch := deg_to_rad(-12.0)
var first_person := false
var is_crouching := false
var is_sliding := false
var is_aiming := false
var slide_timer := 0.0
var slide_direction := Vector3.ZERO
var mobile_hud: MobileTouchHUD

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera_pivot.rotation.x = camera_pitch
	camera.fov = 78.0
	mobile_hud = get_tree().get_first_node_in_group("mobile_hud") as MobileTouchHUD

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative, mouse_sensitivity)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton:
		if event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			if event.button_index == MOUSE_BUTTON_RIGHT:
				_set_aiming(true)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_set_aiming(false)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_C:
			_toggle_camera()
		elif event.keycode == KEY_CTRL:
			_toggle_crouch_or_slide()

func _rotate_camera(relative: Vector2, sensitivity: float) -> void:
	rotate_y(-relative.x * sensitivity)
	camera_pitch = clamp(camera_pitch - relative.y * sensitivity, deg_to_rad(-65.0), deg_to_rad(35.0))
	camera_pivot.rotation.x = camera_pitch

func _toggle_camera() -> void:
	first_person = not first_person
	spring_arm.spring_length = 0.08 if first_person else 4.2
	camera_pivot.position.y = 1.62 if first_person else (0.98 if is_crouching or is_sliding else 1.48)

func _toggle_crouch_or_slide() -> void:
	if is_sliding:
		_end_slide()
	elif is_crouching:
		_stand_up()
	elif (is_instance_valid(mobile_hud) and mobile_hud.sprint_held) or Input.is_action_pressed("sprint") or Vector2(velocity.x, velocity.z).length() > walk_speed * 0.85:
		_start_slide()
	else:
		_start_crouch()

func _start_crouch() -> void:
	is_crouching = true
	_set_body_height(1.12)
	camera_pivot.position.y = 0.98

func _stand_up() -> void:
	is_crouching = false
	_set_body_height(1.8)
	camera_pivot.position.y = 1.62 if first_person else 1.48

func _start_slide() -> void:
	is_crouching = false
	is_sliding = true
	is_aiming = false
	camera.fov = 78.0
	slide_timer = slide_duration
	slide_direction = -global_transform.basis.z
	if Vector2(velocity.x, velocity.z).length() > 1.0:
		slide_direction = Vector3(velocity.x, 0.0, velocity.z).normalized()
	_set_body_height(1.12)
	camera_pivot.position.y = 0.88

func _end_slide() -> void:
	is_sliding = false
	velocity.x = 0.0
	velocity.z = 0.0
	_stand_up()

func _set_aiming(enabled: bool) -> void:
	if enabled and is_sliding:
		_end_slide()
	is_aiming = enabled
	camera.fov = 58.0 if enabled else 78.0

func _set_body_height(height: float) -> void:
	var capsule := collision_shape.shape as CapsuleShape3D
	if capsule:
		capsule.height = height
		collision_shape.position.y = height * 0.5

func _physics_process(delta: float) -> void:
	var mobile_move := Vector2.ZERO
	var mobile_sprint := false
	var mobile_jump := false
	if is_instance_valid(mobile_hud):
		mobile_move = mobile_hud.move_vector
		mobile_sprint = mobile_hud.sprint_held
		mobile_jump = mobile_hud.consume_jump()
		_rotate_camera(mobile_hud.consume_look_delta(), touch_sensitivity)
		if mobile_hud.consume_camera_toggle():
			_toggle_camera()
		if mobile_hud.consume_stance():
			_toggle_crouch_or_slide()
		if mobile_hud.consume_aim():
			_set_aiming(not is_aiming)

	if not is_on_floor():
		velocity.y -= gravity * delta
	if (Input.is_action_just_pressed("jump") or mobile_jump) and is_on_floor() and not is_sliding:
		velocity.y = jump_velocity
		if is_crouching:
			_stand_up()

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if mobile_move.length() > 0.08:
		input_vector = mobile_move
	var direction := (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()

	if is_sliding:
		slide_timer -= delta
		velocity.x = move_toward(velocity.x, slide_direction.x * slide_speed, 3.0 * delta)
		velocity.z = move_toward(velocity.z, slide_direction.z * slide_speed, 3.0 * delta)
		if slide_timer <= 0.0:
			_end_slide()
	else:
		var current_speed := walk_speed
		if is_aiming:
			current_speed = aim_speed
		elif is_crouching:
			current_speed = crouch_speed
		elif Input.is_action_pressed("sprint") or mobile_sprint:
			current_speed = sprint_speed
		var control := acceleration if is_on_floor() else air_control
		if direction.length() > 0.0:
			velocity.x = move_toward(velocity.x, direction.x * current_speed, control * delta)
			velocity.z = move_toward(velocity.z, direction.z * current_speed, control * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
			velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
	move_and_slide()
