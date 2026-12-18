extends CanvasLayer

## EverSpace 2-style HUD and Touch Input Manager
## Features:
## - Hull integrity health bar & ship specs
## - Dynamic 3D-to-2D enemy reticles and distance indicators
## - Objective tracking and mission stopwatch
## - Touch virtual joystick & action buttons
## - Level complete & game over menus with replay/menu transitions

@onready var health_bar: ProgressBar = $HealthPanel/HealthBar
@onready var health_label: Label = $HealthPanel/HealthLabel
@onready var ship_name_label: Label = $HealthPanel/ShipNameLabel

@onready var objective_label: Label = $ObjectivePanel/ObjectiveLabel
@onready var timer_label: Label = $TimerPanel/TimerLabel
@onready var marker_container: Control = $MarkerContainer

# End screens
@onready var level_complete_dialog: Control = $LevelCompleteDialog
@onready var complete_time_label: Label = $LevelCompleteDialog/Panel/VBox/TimeLabel
@onready var replay_button: Button = $LevelCompleteDialog/Panel/VBox/HBox/ReplayButton
@onready var complete_menu_button: Button = $LevelCompleteDialog/Panel/VBox/HBox/MenuButton

@onready var game_over_dialog: Control = $GameOverDialog
@onready var restart_button: Button = $GameOverDialog/Panel/VBox/HBox/RestartButton
@onready var gameover_menu_button: Button = $GameOverDialog/Panel/VBox/HBox/MenuButton

var camera: Camera3D = null
var enemy_markers: Dictionary = {} # Enemy Node3D -> Marker Control
var extraction_marker: Control = null
var damage_flash: ColorRect = null

# Marker scene preloads / templates
const MARKER_CROSSHAIR = preload("res://Assignment Resources/Assignment Resources/UI/kenney_crosshair-pack/PNG/Glow/crosshair-000.png")
const WAYPOINT_ICON = preload("res://Assignment Resources/Assignment Resources/UI/KennyUIPack/UI Textures/yellow_checkmark.png")


func _ready() -> void:
	level_complete_dialog.visible = false
	game_over_dialog.visible = false
	_setup_damage_flash()

	# Connect buttons
	replay_button.pressed.connect(_on_replay_pressed)
	complete_menu_button.pressed.connect(_on_menu_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	gameover_menu_button.pressed.connect(_on_menu_pressed)

	# Connect GameManager signals
	GameManager.objective_updated.connect(_on_objective_updated)
	GameManager.level_completed.connect(_on_level_completed)
	GameManager.game_over_triggered.connect(_on_game_over)

	# Display ship info
	var ship_data := GameManager.get_selected_ship_data()
	ship_name_label.text = ship_data.get("name", "Spitfire")
	health_bar.max_value = ship_data.get("max_health", 100)
	health_bar.value = ship_data.get("max_health", 100)
	health_label.text = "HULL: %d / %d" % [health_bar.value, health_bar.max_value]


func _process(delta: float) -> void:
	# Fade damage impact flash
	if damage_flash and damage_flash.modulate.a > 0.0:
		damage_flash.modulate.a = move_toward(damage_flash.modulate.a, 0.0, 2.0 * delta)

	# Update timer
	timer_label.text = "TIME: " + GameManager.format_time(GameManager.level_time)

	# Update 3D projected HUD markers
	if not camera or not is_instance_valid(camera):
		camera = get_viewport().get_camera_3d()

	if camera:
		_update_enemy_markers()
		_update_extraction_marker()


func _setup_damage_flash() -> void:
	damage_flash = ColorRect.new()
	damage_flash.name = "DamageFlash"
	damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	damage_flash.color = Color(1.0, 0.08, 0.08, 0.38)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	damage_flash.modulate.a = 0.0
	add_child(damage_flash)


func set_health(current: int, max_hp: int) -> void:
	var prev_val: float = health_bar.value
	health_bar.max_value = max_hp
	health_bar.value = current
	health_label.text = "HULL: %d / %d" % [current, max_hp]
	if current < prev_val and damage_flash:
		damage_flash.modulate.a = 0.6


func _on_objective_updated(text: String, current: int, target: int) -> void:
	if current < target:
		objective_label.text = "OBJECTIVE: %s [%d / %d]" % [text.to_upper(), current, target]
	else:
		objective_label.text = "OBJECTIVE: PROCEED TO EXTRACTION GATE"


func _on_level_completed(time_taken: float) -> void:
	get_tree().paused = true
	complete_time_label.text = "Total Mission Time: " + GameManager.format_time(time_taken)
	level_complete_dialog.visible = true


func _on_game_over() -> void:
	get_tree().paused = true
	game_over_dialog.visible = true


func _on_replay_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scene/main_menu.tscn")


## =========================================================================
## 3D HUD TARGET TRACKING
## =========================================================================

func _update_enemy_markers() -> void:
	var active_enemies = get_tree().get_nodes_in_group("enemy")
	var valid_keys = {}

	for enemy in active_enemies:
		if not is_instance_valid(enemy):
			continue
		valid_keys[enemy] = true

		var marker: Control = enemy_markers.get(enemy)
		if not marker:
			marker = _create_enemy_marker(enemy)
			enemy_markers[enemy] = marker

		var enemy_pos: Vector3 = enemy.global_position
		var dist: float = camera.global_position.distance_to(enemy_pos)

		if camera.is_position_behind(enemy_pos):
			marker.visible = false
		else:
			marker.visible = true
			var screen_pos: Vector2 = camera.unproject_position(enemy_pos)
			marker.position = screen_pos - marker.size / 2.0

			var dist_label: Label = marker.get_node_or_null("DistLabel")
			if dist_label:
				var state_str: String = enemy.get_state_string() if enemy.has_method("get_state_string") else "HOSTILE"
				dist_label.text = "%s [%s]\n%dm" % [enemy.enemy_name, state_str, int(dist)]

			var mini_bar: ProgressBar = marker.get_node_or_null("MiniHealth")
			if mini_bar:
				mini_bar.max_value = enemy.max_health
				mini_bar.value = enemy.health

	# Clean up deleted enemies
	var to_remove = []
	for k in enemy_markers.keys():
		if not valid_keys.has(k) or not is_instance_valid(k):
			if is_instance_valid(enemy_markers[k]):
				enemy_markers[k].queue_free()
			to_remove.append(k)
	for k in to_remove:
		enemy_markers.erase(k)


func _create_enemy_marker(enemy: Node3D) -> Control:
	var m := Control.new()
	m.custom_minimum_size = Vector2(80, 80)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker_container.add_child(m)

	var icon := TextureRect.new()
	icon.texture = MARKER_CROSSHAIR
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(40, 40)
	icon.position = Vector2(20, 10)
	icon.modulate = enemy.marker_color
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(icon)

	var mini_bar := ProgressBar.new()
	mini_bar.name = "MiniHealth"
	mini_bar.custom_minimum_size = Vector2(60, 6)
	mini_bar.position = Vector2(10, 52)
	mini_bar.show_percentage = false
	mini_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(mini_bar)

	var lbl := Label.new()
	lbl.name = "DistLabel"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-20, 60)
	lbl.custom_minimum_size = Vector2(120, 30)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(lbl)

	return m


func _update_extraction_marker() -> void:
	if not GameManager.is_extraction_ready:
		if extraction_marker:
			extraction_marker.visible = false
		return

	var gates = get_tree().get_nodes_in_group("extraction_gate")
	if gates.is_empty():
		return

	var gate: Node3D = gates[0]
	if not extraction_marker:
		extraction_marker = Control.new()
		extraction_marker.custom_minimum_size = Vector2(100, 80)
		extraction_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker_container.add_child(extraction_marker)

		var icon := TextureRect.new()
		icon.texture = WAYPOINT_ICON
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size = Vector2(36, 36)
		icon.position = Vector2(32, 10)
		icon.modulate = Color(0.2, 1.0, 0.8, 1.0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		extraction_marker.add_child(icon)

		var lbl := Label.new()
		lbl.name = "GateLabel"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.position = Vector2(-20, 48)
		lbl.custom_minimum_size = Vector2(140, 30)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		extraction_marker.add_child(lbl)

	var gate_pos := gate.global_position
	var dist := camera.global_position.distance_to(gate_pos)

	if camera.is_position_behind(gate_pos):
		extraction_marker.visible = false
	else:
		extraction_marker.visible = true
		var screen_pos: Vector2 = camera.unproject_position(gate_pos)
		extraction_marker.position = screen_pos - extraction_marker.size / 2.0
		var lbl: Label = extraction_marker.get_node_or_null("GateLabel")
		if lbl:
			lbl.text = "EXTRACTION GATE\n%dm" % int(dist)
