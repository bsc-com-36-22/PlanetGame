extends Node3D

## Extraction Gate / Designated Level Completion Zone
## Activates once the required number of hostile ships have been destroyed.
## When the player flies into the active extraction zone, the level is completed.

@onready var trigger_area: Area3D = $TriggerArea
@onready var portal_ring: MeshInstance3D = $PortalRing
@onready var energy_particles: CPUParticles3D = $EnergyParticles
@onready var gate_light: OmniLight3D = $GateLight

var is_active: bool = false
var has_completed: bool = false


func _ready() -> void:
	add_to_group("extraction_gate")
	trigger_area.body_entered.connect(_on_body_entered)
	_set_portal_active(false)


func _process(_delta: float) -> void:
	if not is_active and GameManager.is_extraction_ready:
		_set_portal_active(true)


func _set_portal_active(active: bool) -> void:
	is_active = active
	if portal_ring:
		portal_ring.visible = active
	if energy_particles:
		energy_particles.emitting = active
	if gate_light:
		gate_light.visible = active
		gate_light.light_energy = 8.0 if active else 1.0


func _on_body_entered(body: Node3D) -> void:
	if has_completed:
		return
	if body.is_in_group("player") and is_active:
		has_completed = true
		GameManager.trigger_level_complete()
