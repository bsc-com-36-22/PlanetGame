extends Node3D

## Reusable auto-freeing one-shot particle effect
## Handles particle emission, lifetime cleanup, and optional omni-light flash.

@export var lifetime: float = 1.0

func _ready() -> void:
	for child in get_children():
		if child is CPUParticles3D:
			child.emitting = true
		elif child is GPUParticles3D:
			child.emitting = true
	
	var timer := get_tree().create_timer(lifetime)
	timer.timeout.connect(queue_free)
