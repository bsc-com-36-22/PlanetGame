extends CharacterBody3D
# References:
# GDScript Style Guide: Best practices for readable and maintainable code.
# https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html
# Kenney. (2023). Kenney Game Assets: Sci-Fi Sounds.
# Kenney.nl. Licensed under Creative Commons Zero (CC0).
# Video Game Music Loops (Track 09: Daily Chores, Track 12: The Jester's Tale).
signal health_changed(current: int, max_hp: int)
signal died

@export var max_speed: float = 28.0
@export var acceleration: float = 18.0
@export var turn_rate: float = 2.0
@export var max_health: int = 100
@export var fire_rate: float = 0.20

var health: int = 100
var current_speed: float = 0.0
var is_boosting: bool = false
var fire_cooldown: float = 0.0
var damage_cooldown: float = 0.0
var target_roll: float = 0.0
var current_roll: float = 0.0
var is_alive: bool = true

const LASER_SCENE = preload("res://scene/laser.tscn")
const EXPLOSION_SCENE = preload("res://scene/explosion_effect.tscn")

@onready var model_container: Node3D = $ModelContainer
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var laser_spawn_left: Marker3D = $LaserSpawnLeft
@onready var laser_spawn_right: Marker3D = $LaserSpawnRight
@onready var thruster_particles: CPUParticles3D = $ThrusterParticles
@onready var camera_node: Camera3D = $Camera3D

var _fire_toggle: bool = false


func _ready() -> void:
	add_to_group("player")
	_apply_selected_ship_stats()
	health = max_health
	health_changed.emit(health, max_health)


func _apply_selected_ship_stats() -> void:
	var data: Dictionary = GameManager.get_selected_ship_data()
	max_speed = data.get("max_speed", 28.0)
	acceleration = data.get("acceleration", 18.0)
	turn_rate = data.get("turn_rate", 2.0)
	max_health = data.get("max_health", 100)
	fire_rate = data.get("fire_rate", 0.20)
	
	
	var model_path: String = data.get("model_path", "")
	if ResourceLoader.exists(model_path):
		var ship_scene: PackedScene = load(model_path)
		if ship_scene:
			for child in model_container.get_children():
				child.queue_free()
			var ship_inst: Node3D = ship_scene.instantiate()
			var s: Vector3 = data.get("scale", Vector3(0.2, 0.2, 0.2))
			ship_inst.scale = s
			ship_inst.rotation.y = data.get("rotation_y", PI)
			model_container.add_child(ship_inst)


func _physics_process(delta: float) -> void:
	if not is_alive:
		return

	_handle_input(delta)
	_handle_movement(delta)
	_handle_collisions(delta)
	_handle_firing(delta)


func _handle_input(delta: float) -> void:
	var steer: float = 0.0
	var pitch: float = 0.0

	var joystick: Node = get_tree().get_first_node_in_group("joystick")
	if joystick and joystick.get("output") != null and (joystick.output as Vector2).length_squared() > 0.001:
		steer = joystick.output.x
		pitch = -joystick.output.y
	else:
		steer = Input.get_axis("ui_left", "ui_right")
		pitch = Input.get_axis("ui_down", "ui_up")

	var steer_curved: float = signf(steer) * pow(absf(steer), 1.15)
	var pitch_curved: float = signf(pitch) * pow(absf(pitch), 1.15)

	rotate_y(-steer_curved * turn_rate * delta)
	rotate_object_local(Vector3.RIGHT, pitch_curved * turn_rate * delta)

	target_roll = -steer * 0.48
	current_roll = lerp_angle(current_roll, target_roll, 7.0 * delta)
	model_container.rotation.z = current_roll

	is_boosting = (
		Input.is_action_pressed("boost") or
		Input.is_key_pressed(KEY_SHIFT)
	)
	if thruster_particles:
		thruster_particles.initial_velocity_min = 20.0 if is_boosting else 8.0
		thruster_particles.initial_velocity_max = 32.0 if is_boosting else 14.0


func _handle_movement(delta: float) -> void:
	var target_speed: float = max_speed * (1.6 if is_boosting else 1.0)
	current_speed = move_toward(current_speed, target_speed, acceleration * delta)
	velocity = -global_transform.basis.z * current_speed
	move_and_slide()


func _handle_collisions(delta: float) -> void:
	damage_cooldown = max(damage_cooldown - delta, 0.0)
	if damage_cooldown > 0.0:
		return

	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider and collider.is_in_group("obstacle"):
			take_damage(15)
			damage_cooldown = 0.8
			GameManager.play_sfx(GameManager.sfx_hit, 2.0)
			current_speed *= 0.4
			break


func _handle_firing(delta: float) -> void:
	fire_cooldown = max(fire_cooldown - delta, 0.0)

	var should_fire: bool = (
		Input.is_action_pressed("fire") or
		Input.is_action_pressed("ui_accept") or
		Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or
		Input.is_key_pressed(KEY_SPACE)
	)

	if should_fire and fire_cooldown <= 0.0:
		fire_laser()
		fire_cooldown = fire_rate


func fire_laser() -> void:
	var spawn_node: Marker3D = laser_spawn_left if _fire_toggle else laser_spawn_right
	_fire_toggle = not _fire_toggle

	var player_fwd: Vector3 = -global_transform.basis.z
	var target_point: Vector3 = global_position + player_fwd * 120.0

	var best_enemy: Node3D = null
	var best_dot: float = 0.80
	var enemies = get_tree().get_nodes_in_group("enemy")
	for enemy in enemies:
		if is_instance_valid(enemy):
			var to_e: Vector3 = enemy.global_position - global_position
			var dist: float = to_e.length()
			if dist > 4.0 and dist < 240.0:
				var d: float = player_fwd.dot(to_e.normalized())
				if d > best_dot:
					best_dot = d
					best_enemy = enemy

	if best_enemy:
		target_point = best_enemy.global_position

	var laser := LASER_SCENE.instantiate()
	get_parent().add_child(laser)

	var fire_dir: Vector3 = (target_point - spawn_node.global_position).normalized()
	var up_vec: Vector3 = Vector3.RIGHT if absf(fire_dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var laser_basis := Basis.looking_at(fire_dir, up_vec)
	var laser_transform := Transform3D(laser_basis, spawn_node.global_position)

	if laser.has_method("setup"):
		laser.setup(false, 25, laser_transform)
	else:
		laser.global_transform = laser_transform
		laser.is_enemy = false

	GameManager.play_sfx(GameManager.sfx_laser_player, -4.0)


func take_damage(amount: int) -> void:
	if not is_alive:
		return
	health = max(health - amount, 0)
	health_changed.emit(health, max_health)
	GameManager.play_sfx(GameManager.sfx_hit, 0.0)

	if health <= 0:
		_die()


func _die() -> void:
	is_alive = false
	died.emit()
	
	
	var exp := EXPLOSION_SCENE.instantiate()
	get_parent().add_child(exp)
	exp.global_position = global_position

	model_container.visible = false
	collision_shape.set_deferred("disabled", true)
	if thruster_particles:
		thruster_particles.emitting = false

	var timer := get_tree().create_timer(1.2)
	timer.timeout.connect(func(): GameManager.trigger_game_over())
