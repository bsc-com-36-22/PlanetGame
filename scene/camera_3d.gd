extends Camera3D
@export var offset: Vector3 = Vector3(0.0, 3.2, 8.5)
@export var follow_speed: float = 8.0
@export var normal_fov: float = 72.0
@export var boost_fov: float = 82.0
@onready var target: CharacterBody3D = get_parent()


func _ready() -> void:
	top_level = true
	fov = normal_fov
	if target:
		global_position = target.global_transform * offset


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return

	
	var desired_pos: Vector3 = target.global_transform * offset
	global_position = global_position.lerp(desired_pos, follow_speed * delta)


	var look_target: Vector3 = (
		target.global_position - target.global_transform.basis.z * 25.0
	)
	var up_vector: Vector3 = target.global_transform.basis.y
	look_at(look_target, up_vector)
	var target_fov: float = normal_fov
	if target.get("is_boosting"):
		target_fov = boost_fov
	fov = lerpf(fov, target_fov, 4.0 * delta)
