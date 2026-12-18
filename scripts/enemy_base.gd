extends CharacterBody3D
class_name EnemyBase

## AI Spacecraft with Finite State Machine (FSM) & 3+ Steering Behaviours
## Implements EverSpace 2-style enemy AI with Wandering, Chasing, and Attacking states,
## multiple steering behaviors (Wander, Seek/Pursuit, Path Following, Obstacle Avoidance),
## head-on interception, forward-view dogfighting, and HUD tracking data.
##
## References:
## - GDQuest Finite State Machine: https://www.gdquest.com/tutorial/godot/design-patterns/finite-state-machine/
## - GDQuest Steering AI Framework: https://github.com/GDQuest/godot-steering-ai-framework
## - RevolNoom Flight Navigation 3D: https://github.com/RevolNoom/godot_flight_navigation_3d

enum State { WANDER, CHASE, ATTACK }

@export var enemy_name: String = "Scout Fighter"
@export var max_health: int = 50
@export var max_speed: float = 28.0
@export var acceleration: float = 22.0
@export var turn_rate: float = 3.2
@export var laser_damage: int = 12
@export var fire_rate: float = 0.8
@export var chase_range: float = 240.0
@export var attack_range: float = 95.0
@export var lose_range: float = 380.0
@export var marker_color: Color = Color(1.0, 0.3, 0.2, 1.0)

var current_state: State = State.WANDER
var health: int = 50
var fire_cooldown: float = 0.0
var wander_timer: float = 0.0
var wander_direction: Vector3 = Vector3.FORWARD
var spawn_origin: Vector3 = Vector3.ZERO
var path_waypoints: PackedVector3Array = []
var path_index: int = 0
var target_player: CharacterBody3D = null
var flank_offset: float = 0.0

const LASER_SCENE = preload("res://scene/laser.tscn")
const EXPLOSION_SCENE = preload("res://scene/explosion_effect.tscn")

@onready var laser_spawn_left: Marker3D = $LaserSpawnLeft
@onready var laser_spawn_right: Marker3D = $LaserSpawnRight
@onready var obstacle_ray_center: RayCast3D = $RayCenter
@onready var obstacle_ray_left: RayCast3D = $RayLeft
@onready var obstacle_ray_right: RayCast3D = $RayRight
@onready var obstacle_ray_up: RayCast3D = $RayUp
@onready var obstacle_ray_down: RayCast3D = $RayDown

var _fire_toggle: bool = false


func _ready() -> void:
	add_to_group("enemy")
	health = max_health
	spawn_origin = global_position
	flank_offset = randf_range(-14.0, 14.0)
	_pick_new_wander_target()
	_generate_patrol_path()


func _generate_patrol_path() -> void:
	# Steering Behaviour 1: Prepares 3D flight waypoints for Path Following
	path_waypoints.clear()
	var offsets = [
		Vector3(0, 5, 30),
		Vector3(25, -5, 60),
		Vector3(-25, 10, 90),
		Vector3(15, -5, 45),
		Vector3(0, 0, 0)
	]
	for off in offsets:
		path_waypoints.append(spawn_origin + off)
	path_index = 0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target_player):
		_find_player()

	_update_fsm(delta)
	_execute_state(delta)
	move_and_slide()


func _find_player() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		target_player = players[0] as CharacterBody3D


## =========================================================================
## FINITE STATE MACHINE (FSM)
## =========================================================================

func _update_fsm(delta: float) -> void:
	if not is_instance_valid(target_player):
		current_state = State.WANDER
		return

	var dist: float = global_position.distance_to(target_player.global_position)

	match current_state:
		State.WANDER:
			if dist <= chase_range:
				_set_state(State.CHASE)

		State.CHASE:
			if dist <= attack_range:
				_set_state(State.ATTACK)
			elif dist > lose_range:
				_set_state(State.WANDER)

		State.ATTACK:
			if dist > attack_range * 1.5:
				_set_state(State.CHASE)
			elif dist > lose_range:
				_set_state(State.WANDER)


func _set_state(new_state: State) -> void:
	if current_state == new_state:
		return
	current_state = new_state
	if current_state == State.WANDER:
		_pick_new_wander_target()


func _execute_state(delta: float) -> void:
	match current_state:
		State.WANDER:
			_state_wander(delta)
		State.CHASE:
			_state_chase(delta)
		State.ATTACK:
			_state_attack(delta)


## State 1: WANDER
func _state_wander(delta: float) -> void:
	wander_timer -= delta
	if wander_timer <= 0.0:
		_pick_new_wander_target()

	# Combine Steering Behaviours: Path Following + Wander + Obstacle Avoidance
	var steer_force: Vector3 = Vector3.ZERO
	if path_waypoints.size() > 0:
		steer_force += _steer_path_follow() * 0.7
	steer_force += _steer_wander() * 0.5
	steer_force += _steer_obstacle_avoidance() * 2.0

	_apply_steering(steer_force, max_speed * 0.55, delta)


## State 2: CHASE
func _state_chase(delta: float) -> void:
	if not is_instance_valid(target_player):
		return

	var player_fwd: Vector3 = -target_player.global_transform.basis.z
	var to_enemy: Vector3 = global_position - target_player.global_position
	var is_behind: bool = player_fwd.dot(to_enemy) < 0.0

	if is_behind:
		# If behind the player: Do NOT shoot from behind!
		# Aggressively overtake and intercept in front of the player's view!
		var front_target: Vector3 = (
			target_player.global_position
			+ (player_fwd * 50.0)
			+ (target_player.global_transform.basis.x * flank_offset)
		)
		var overtake_force := _steer_seek(front_target) + _steer_obstacle_avoidance() * 2.0
		_apply_steering(overtake_force, max_speed * 1.6, delta)
	else:
		# In front of player: close in on the front combat lane
		var front_lane: Vector3 = (
			target_player.global_position
			+ (player_fwd * 45.0)
			+ (target_player.global_transform.basis.x * flank_offset)
		)
		var seek_force := _steer_seek(front_lane) + _steer_obstacle_avoidance() * 2.0
		_apply_steering(seek_force, max_speed * 1.1, delta)

		# Turn towards the player to prepare head-on combat
		var to_player: Vector3 = target_player.global_position - global_position
		if to_player.length_squared() > 0.01:
			var dir := to_player.normalized()
			var up_vec := Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
			var target_basis := Basis.looking_at(dir, up_vec)
			global_basis = global_basis.slerp(target_basis, turn_rate * 2.8 * delta)

		# Opportunity fire when in front and facing player
		fire_cooldown = max(fire_cooldown - delta, 0.0)
		if fire_cooldown <= 0.0 and to_player.length() <= attack_range * 1.2:
			var forward := -global_transform.basis.z
			if forward.dot(to_player.normalized()) > 0.5:
				_fire_laser()
				fire_cooldown = fire_rate * 1.2


## State 3: ATTACK (Front Head-On Dogfight)
func _state_attack(delta: float) -> void:
	if not is_instance_valid(target_player):
		return

	var player_fwd: Vector3 = -target_player.global_transform.basis.z
	var to_enemy: Vector3 = global_position - target_player.global_position
	var is_behind: bool = player_fwd.dot(to_enemy) < -2.0

	if is_behind:
		# Immediately boost to front of the player - Never linger behind!
		var front_target: Vector3 = (
			target_player.global_position
			+ (player_fwd * 45.0)
			+ (target_player.global_transform.basis.x * flank_offset)
		)
		var overtake_force := _steer_seek(front_target) + _steer_obstacle_avoidance() * 2.0
		_apply_steering(overtake_force, max_speed * 1.7, delta)
		return

	# ENEMY IS IN FRONT OF THE PLAYER!
	var to_player: Vector3 = target_player.global_position - global_position
	var cur_dist: float = to_player.length()

	# Lock aim directly onto player ship
	if to_player.length_squared() > 0.01:
		var dir := to_player.normalized()
		var up_vec := Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
		var target_basis := Basis.looking_at(dir, up_vec)
		global_basis = global_basis.slerp(target_basis, turn_rate * 3.6 * delta)

	# Dynamic front combat zone (weaving across the player's forward crosshairs)
	var time_val: float = Time.get_ticks_msec() * 0.0025
	var weave_x: float = sin(time_val + flank_offset) * 16.0
	var weave_y: float = cos(time_val * 0.8) * 7.0
	var front_combat_pos: Vector3 = (
		target_player.global_position
		+ (player_fwd * 42.0)
		+ (target_player.global_transform.basis.x * (flank_offset + weave_x))
		+ (target_player.global_transform.basis.y * weave_y)
	)

	# Fly to and hold the front combat zone
	var attack_vector: Vector3 = _steer_seek(front_combat_pos) + _steer_obstacle_avoidance() * 2.0
	_apply_steering(attack_vector, max_speed * 1.15, delta)

	# Continuous Head-On Laser Barrage directly into the player's front view
	fire_cooldown = max(fire_cooldown - delta, 0.0)
	if fire_cooldown <= 0.0:
		var forward := -global_transform.basis.z
		if forward.dot(to_player.normalized()) > 0.4:
			_fire_laser()
			fire_cooldown = fire_rate


## =========================================================================
## STEERING BEHAVIOURS
## =========================================================================

## Steering Behaviour 1: Seek / Pursuit
## Steers the entity towards target_pos
func _steer_seek(target_pos: Vector3) -> Vector3:
	var desired_velocity: Vector3 = (target_pos - global_position).normalized() * max_speed
	return desired_velocity - velocity


## Steering Behaviour 2: Wander
## Smooth wander behaviour using circle/sphere displacement
func _steer_wander() -> Vector3:
	var circle_center: Vector3 = -global_transform.basis.z * 15.0
	var displacement: Vector3 = wander_direction * 8.0
	var wander_target: Vector3 = global_position + circle_center + displacement
	return (wander_target - global_position).normalized() * (max_speed * 0.5)


func _pick_new_wander_target() -> void:
	wander_timer = randf_range(3.0, 6.0)
	wander_direction = Vector3(
		randf_range(-1.0, 1.0),
		randf_range(-0.4, 0.4),
		randf_range(-1.0, 1.0)
	).normalized()


## Steering Behaviour 3: Path Following
## Follows predefined 3D flight waypoints sequentially
func _steer_path_follow() -> Vector3:
	if path_waypoints.is_empty():
		return Vector3.ZERO

	var target_wp: Vector3 = path_waypoints[path_index]
	if global_position.distance_to(target_wp) < 12.0:
		path_index = (path_index + 1) % path_waypoints.size()
		target_wp = path_waypoints[path_index]

	return _steer_seek(target_wp)


## Steering Behaviour 4: Obstacle Avoidance
## Casts raycasts in 3D to steer clear of asteroids, terrain, and structures
func _steer_obstacle_avoidance() -> Vector3:
	var avoidance_force: Vector3 = Vector3.ZERO
	var rays = [obstacle_ray_center, obstacle_ray_left, obstacle_ray_right, obstacle_ray_up, obstacle_ray_down]

	for r in rays:
		if r and r.is_colliding():
			var normal: Vector3 = r.get_collision_normal()
			var dist: float = global_position.distance_to(r.get_collision_point())
			var weight: float = 1.0 - clampf(dist / 25.0, 0.0, 0.9)
			avoidance_force += normal * (max_speed * weight * 1.8)

	return avoidance_force


func _apply_steering(force: Vector3, speed_limit: float, delta: float) -> void:
	velocity = velocity.lerp(velocity + force, acceleration * delta)
	if velocity.length() > speed_limit:
		velocity = velocity.normalized() * speed_limit

	# Orient along velocity vector when not directly aiming at player
	if velocity.length_squared() > 0.5 and current_state != State.ATTACK:
		var dir := velocity.normalized()
		var up_vec := Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
		var target_basis := Basis.looking_at(dir, up_vec)
		global_basis = global_basis.slerp(target_basis, turn_rate * delta)


## =========================================================================
## WEAPON & HEALTH
## =========================================================================

func _fire_laser() -> void:
	var spawn_node: Node3D = laser_spawn_left if _fire_toggle else laser_spawn_right
	if not spawn_node:
		spawn_node = self
	_fire_toggle = not _fire_toggle

	var laser := LASER_SCENE.instantiate()
	get_parent().add_child(laser)
	if laser.has_method("setup"):
		laser.setup(true, laser_damage, spawn_node.global_transform)
	else:
		laser.global_transform = spawn_node.global_transform
		laser.is_enemy = true
		laser.damage = laser_damage

	GameManager.play_sfx(GameManager.sfx_laser_enemy, -2.0)


func take_damage(amount: int) -> void:
	health = max(health - amount, 0)

	# If idle/wandering, retaliate against attacker immediately!
	if current_state == State.WANDER and is_instance_valid(target_player):
		_set_state(State.CHASE)

	if health <= 0:
		_die()


func _die() -> void:
	var exp := EXPLOSION_SCENE.instantiate()
	get_parent().add_child(exp)
	exp.global_position = global_position

	GameManager.register_enemy_kill()
	queue_free()


func get_state_string() -> String:
	match current_state:
		State.WANDER:
			return "PATROL"
		State.CHASE:
			return "INTERCEPT"
		State.ATTACK:
			return "ENGAGING"
	return "HOSTILE"
