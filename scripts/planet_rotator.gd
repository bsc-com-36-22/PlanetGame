extends Node3D

## Slowly rotates celestial bodies in the background for EverSpace 2 immersion
@export var rotation_speed: float = 0.015

func _process(delta: float) -> void:
	rotate_y(rotation_speed * delta)
