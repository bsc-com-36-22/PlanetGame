extends Control

## Enhanced Ergonomic Virtual Joystick for Touch & Mouse Controls
## Provides smooth analog steering, deadzone filtering, touch-index tracking,
## and elastic spring return.

signal axis_changed(value: Vector2)

@export var max_radius: float = 100.0
@export var deadzone: float = 0.08

var output: Vector2 = Vector2.ZERO
var touch_index: int = -1
var is_dragging: bool = false

@onready var base: TextureRect = $Base
@onready var knob: TextureRect = $Base/Knob

var _center_pos: Vector2 = Vector2.ZERO
var _target_knob_pos: Vector2 = Vector2.ZERO
var _knob_rest_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("joystick")
	_center_pos = base.size / 2.0
	_knob_rest_pos = (base.size - knob.size) / 2.0
	knob.position = _knob_rest_pos
	_target_knob_pos = _knob_rest_pos
	_update_visuals(false)


func _process(delta: float) -> void:
	if not is_dragging:
		# Smooth spring return to center
		knob.position = knob.position.lerp(_knob_rest_pos, 24.0 * delta)
		output = output.lerp(Vector2.ZERO, 24.0 * delta)
		if output.length_squared() < 0.001:
			output = Vector2.ZERO
			_release_all_actions()
	else:
		knob.position = knob.position.lerp(_target_knob_pos, 35.0 * delta)


func _input(event: InputEvent) -> void:
	# Touch input handling
	if event is InputEventScreenTouch:
		if event.pressed and _is_inside_base(event.position) and touch_index == -1:
			touch_index = event.index
			is_dragging = true
			_update_visuals(true)
			_process_drag(event.position)
		elif not event.pressed and event.index == touch_index:
			_end_drag()

	elif event is InputEventScreenDrag and event.index == touch_index:
		_process_drag(event.position)

	# Mouse input fallback for testing on PC
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _is_inside_base(event.position) and touch_index == -1:
				touch_index = 999
				is_dragging = true
				_update_visuals(true)
				_process_drag(event.position)
			elif not event.pressed and touch_index == 999:
				_end_drag()

	elif event is InputEventMouseMotion and touch_index == 999:
		_process_drag(event.position)


func _is_inside_base(screen_pos: Vector2) -> bool:
	var local: Vector2 = screen_pos - base.global_position
	# Allow slightly generous touch radius for ease of use
	return (local - _center_pos).length() <= (max_radius * 1.35)


func _process_drag(screen_pos: Vector2) -> void:
	var local: Vector2 = screen_pos - base.global_position
	var offset: Vector2 = local - _center_pos
	var dist: float = offset.length()

	if dist > max_radius:
		offset = offset.normalized() * max_radius

	# Deadzone handling
	var norm_dist: float = dist / max_radius
	if norm_dist < deadzone:
		output = Vector2.ZERO
	else:
		# Smooth re-mapping past deadzone
		var remapped: float = (norm_dist - deadzone) / (1.0 - deadzone)
		output = offset.normalized() * clampf(remapped, 0.0, 1.0)

	_target_knob_pos = (base.size - knob.size) / 2.0 + offset
	axis_changed.emit(output)
	_apply_input_actions(output)


func _end_drag() -> void:
	touch_index = -1
	is_dragging = false
	_target_knob_pos = _knob_rest_pos
	_update_visuals(false)


func _update_visuals(active: bool) -> void:
	if active:
		base.modulate = Color(0.4, 0.9, 1.0, 0.95)
		knob.modulate = Color(1.0, 1.0, 1.0, 1.0)
	else:
		base.modulate = Color(0.8, 0.9, 1.0, 0.70)
		knob.modulate = Color(0.9, 0.95, 1.0, 0.85)


func _apply_input_actions(val: Vector2) -> void:
	# Steer (Yaw) -> Horizontal
	if val.x > 0.0:
		Input.action_release("ui_left")
		Input.action_press("ui_right", val.x)
	elif val.x < 0.0:
		Input.action_release("ui_right")
		Input.action_press("ui_left", absf(val.x))
	else:
		Input.action_release("ui_left")
		Input.action_release("ui_right")

	# Pitch -> Vertical
	if val.y > 0.0:
		Input.action_release("ui_up")
		Input.action_press("ui_down", val.y)
	elif val.y < 0.0:
		Input.action_release("ui_down")
		Input.action_press("ui_up", absf(val.y))
	else:
		Input.action_release("ui_up")
		Input.action_release("ui_down")


func _release_all_actions() -> void:
	for a in ["ui_left", "ui_right", "ui_up", "ui_down"]:
		Input.action_release(a)
