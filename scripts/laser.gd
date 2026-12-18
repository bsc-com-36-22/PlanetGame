extends Area3D

## 3D Laser Projectile
## Moves forward along -Z axis and detects collisions with ships and obstacles.
## References:
## - KidsCanCode 3D Shooting Recipe: https://kidscancode.org/godot_recipes/3.x/3d/3d_shooting/index.html
## - Godot 4 Area3D Documentation: https://docs.godotengine.org/en/stable/classes/class_area3d.html

@export var speed: float = 120.0
@export var damage: int = 20
@export var is_enemy: bool = false
@export var max_lifetime: float = 3.5

const IMPACT_EFFECT = preload("res://scene/impact_effect.tscn")

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var omni_light: OmniLight3D = $OmniLight3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_apply_visuals()

	# Auto despawn after lifetime
	var timer := get_tree().create_timer(max_lifetime)
	timer.timeout.connect(_on_lifetime_expired)


func setup(p_is_enemy: bool, p_damage: int, p_transform: Transform3D) -> void:
	is_enemy = p_is_enemy
	damage = p_damage
	global_transform = p_transform
	_apply_visuals()


func _apply_visuals() -> void:
	if not is_inside_tree() or not mesh_instance:
		return

	var mat := StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED

	if is_enemy:
		# Vibrant fiery red/orange laser bolt for hostile fire
		mat.albedo_color = Color(1.0, 0.22, 0.08, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.3, 0.1, 1.0)
		mat.emission_energy_multiplier = 4.0
		mesh_instance.material_override = mat

		if omni_light:
			omni_light.light_color = Color(1.0, 0.25, 0.1, 1.0)
			omni_light.light_energy = 3.5
			omni_light.omni_range = 5.0
	else:
		# Brilliant cyan plasma bolt for player fire
		mat.albedo_color = Color(0.18, 0.85, 1.0, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.2, 0.9, 1.0, 1.0)
		mat.emission_energy_multiplier = 3.0
		mesh_instance.material_override = mat

		if omni_light:
			omni_light.light_color = Color(0.2, 0.85, 1.0, 1.0)
			omni_light.light_energy = 2.5
			omni_light.omni_range = 4.0


func _physics_process(delta: float) -> void:
	global_position += -global_transform.basis.z * speed * delta


func _on_body_entered(body: Node3D) -> void:
	_handle_collision(body)


func _on_area_entered(area: Area3D) -> void:
	_handle_collision(area)


func _handle_collision(target: Node3D) -> void:
	# Ignore source shooting themselves
	if is_enemy and target.is_in_group("enemy"):
		return
	if not is_enemy and target.is_in_group("player"):
		return

	# Apply damage if possible
	var hit_applied: bool = false
	if target.has_method("take_damage"):
		target.take_damage(damage)
		hit_applied = true
	elif target.get_parent() and target.get_parent().has_method("take_damage"):
		target.get_parent().take_damage(damage)
		hit_applied = true

	if hit_applied:
		GameManager.play_sfx(GameManager.sfx_hit, -1.0)

	_spawn_impact(global_position)
	queue_free()


func _spawn_impact(pos: Vector3) -> void:
	var effect := IMPACT_EFFECT.instantiate()
	get_parent().add_child(effect)
	effect.global_position = pos


func _on_lifetime_expired() -> void:
	queue_free()
