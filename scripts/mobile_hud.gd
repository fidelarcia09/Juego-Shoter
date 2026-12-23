extends Control
class_name MobileTouchHUD

var move_vector := Vector2.ZERO
var sprint_held := false
var jump_requested := false
var camera_toggle_requested := false
var stance_requested := false
var aim_requested := false
var look_delta := Vector2.ZERO

var move_finger := -1
var look_finger := -1
var sprint_finger := -1
var move_origin := Vector2.ZERO
var move_current := Vector2.ZERO

func _ready() -> void:
	add_to_group("mobile_hud")
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(event: InputEvent) -> void:
	var size := get_viewport_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if _inside_jump(event.position, size):
				jump_requested = true
				get_viewport().set_input_as_handled()
			elif _inside_camera(event.position, size):
				camera_toggle_requested = true
				get_viewport().set_input_as_handled()
			elif _inside_stance(event.position, size):
				stance_requested = true
				get_viewport().set_input_as_handled()
			elif _inside_aim(event.position, size):
				aim_requested = true
				get_viewport().set_input_as_handled()
			elif _inside_sprint(event.position, size):
				sprint_finger = event.index
				sprint_held = true
				get_viewport().set_input_as_handled()
			elif event.position.x < size.x * 0.46 and move_finger == -1:
				move_finger = event.index
				move_origin = Vector2(size.x * 0.16, size.y * 0.78)
				move_current = event.position
				_update_move()
				get_viewport().set_input_as_handled()
			elif event.position.x >= size.x * 0.46 and look_finger == -1:
				look_finger = event.index
				get_viewport().set_input_as_handled()
			queue_redraw()
		else:
			if event.index == move_finger:
				move_finger = -1
				move_vector = Vector2.ZERO
			if event.index == look_finger:
				look_finger = -1
			if event.index == sprint_finger:
				sprint_finger = -1
				sprint_held = false
			queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == move_finger:
			move_current = event.position
			_update_move()
			get_viewport().set_input_as_handled()
			queue_redraw()
		elif event.index == look_finger:
			look_delta += event.relative
			get_viewport().set_input_as_handled()

func _update_move() -> void:
	var delta := move_current - move_origin
	move_vector = Vector2(delta.x, delta.y).limit_length(62.0) / 62.0

func consume_look_delta() -> Vector2:
	var result := look_delta
	look_delta = Vector2.ZERO
	return result

func consume_jump() -> bool:
	var result := jump_requested
	jump_requested = false
	return result

func consume_camera_toggle() -> bool:
	var result := camera_toggle_requested
	camera_toggle_requested = false
	return result

func consume_stance() -> bool:
	var result := stance_requested
	stance_requested = false
	return result

func consume_aim() -> bool:
	var result := aim_requested
	aim_requested = false
	return result

func _inside_stance(p: Vector2, s: Vector2) -> bool:
	return p.distance_to(Vector2(s.x * 0.76, s.y * 0.70)) < 43.0

func _inside_aim(p: Vector2, s: Vector2) -> bool:
	return p.distance_to(Vector2(s.x * 0.87, s.y * 0.77)) < 43.0

func _inside_jump(p: Vector2, s: Vector2) -> bool:
	return p.distance_to(Vector2(s.x * 0.87, s.y * 0.62)) < 48.0

func _inside_sprint(p: Vector2, s: Vector2) -> bool:
	return p.distance_to(Vector2(s.x * 0.69, s.y * 0.86)) < 48.0

func _inside_camera(p: Vector2, s: Vector2) -> bool:
	return p.distance_to(Vector2(s.x * 0.88, s.y * 0.89)) < 42.0

func _draw() -> void:
	var s := get_viewport_rect().size
	var base := Vector2(s.x * 0.16, s.y * 0.78)
	var knob := base + move_vector * 62.0
	draw_circle(base, 70.0, Color(0.04, 0.10, 0.17, 0.30))
	draw_arc(base, 70.0, 0.0, TAU, 48, Color(0.20, 0.78, 1.0, 0.48), 2.0, true)
	draw_circle(knob, 29.0, Color(0.10, 0.72, 0.95, 0.58))
	_draw_button(Vector2(s.x * 0.87, s.y * 0.62), 39.0, "SALTO")
	_draw_button(Vector2(s.x * 0.76, s.y * 0.70), 38.0, "AGACHAR")
	_draw_button(Vector2(s.x * 0.87, s.y * 0.77), 38.0, "APUNTAR")
	_draw_button(Vector2(s.x * 0.69, s.y * 0.86), 39.0, "CORRER")
	_draw_button(Vector2(s.x * 0.88, s.y * 0.89), 33.0, "CÁMARA")

func _draw_button(center: Vector2, radius: float, caption: String) -> void:
	draw_circle(center, radius, Color(0.04, 0.12, 0.20, 0.42))
	draw_arc(center, radius, 0.0, TAU, 40, Color(0.18, 0.80, 1.0, 0.72), 2.0, true)
	draw_string(ThemeDB.fallback_font, center + Vector2(-radius * 0.72, 5.0), caption, HORIZONTAL_ALIGNMENT_CENTER, radius * 1.45, 10, Color(0.88, 0.97, 1.0, 0.95))
