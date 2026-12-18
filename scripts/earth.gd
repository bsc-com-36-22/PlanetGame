extends Node3D

## 3D Earth Celestial Body
## Slowly rotates on its axis with atmospheric ozone rim lighting and cloud layer.

@export var rotation_speed: float = 0.04

@onready var cloud_layer: MeshInstance3D = $CloudLayer

func _process(delta: float) -> void:
	rotate_y(rotation_speed * delta)
	if cloud_layer:
		cloud_layer.rotate_y(rotation_speed * 1.3 * delta)
