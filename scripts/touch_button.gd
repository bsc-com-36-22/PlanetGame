extends TextureButton

## Virtual Touch Button for Mobile Controls
## Sends simulated Input actions when pressed/released via touch or mouse click.

@export var action_name: String = "fire"

var _active_touch_index: int = -1
var is_pressed_state: bool = false


func _ready() -> void:
	button_down.connect(_on_press)
	button_up.connect(_on_release)


func _on_press() -> void:
	if not is_pressed_state:
		is_pressed_state = true
		Input.action_press(action_name)
		modulate = Color(1.2, 1.2, 1.2, 1.0)


func _on_release() -> void:
	if is_pressed_state:
		is_pressed_state = false
		Input.action_release(action_name)
		modulate = Color(1.0, 1.0, 1.0, 1.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _active_touch_index == -1:
			_active_touch_index = event.index
			_on_press()
		elif not event.pressed and event.index == _active_touch_index:
			_active_touch_index = -1
			_on_release()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_PAUSED:
		if is_pressed_state:
			_on_release()
