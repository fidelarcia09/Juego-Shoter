extends CharacterBody3D

@export var walk_speed: float = 5.2
@export var sprint_speed: float = 7.8
@export var jump_velocity: float = 4.6
@export var mouse_sensitivity: float = 0.0025
@export var acceleration: float = 18.0
@export var air_control: float = 7.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pitch: float = deg_to_rad(-12.0)
var first_person := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera_pivot.rotation.x = camera_pitch
	camera.fov = 78.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		_toggle_camera()

func _rotate_camera(relative: Vector2) -> void:
	rotate_y(-relative.x * mouse_sensitivity)
	camera_pitch = clamp(camera_pitch - relative.y * mouse_sensitivity, deg_to_rad(-65.0), deg_to_rad(35.0))
	camera_pivot.rotation.x = camera_pitch

func _toggle_camera() -> void:
	first_person = not first_person
	spring_arm.spring_length = 0.08 if first_person else 4.2
	camera_pivot.position.y = 1.62 if first_person else 1.48

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var current_speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var control := acceleration if is_on_floor() else air_control
	if direction.length() > 0.0:
		velocity.x = move_toward(velocity.x, direction.x * current_speed, control * delta)
		velocity.z = move_toward(velocity.z, direction.z * current_speed, control * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
	move_and_slide()
