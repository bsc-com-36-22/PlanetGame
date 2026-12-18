extends Control

## Main Menu and Submenus Controller
## Manages Main Menu navigation, 3D Ship Hangar Selection with live 3D preview & specs,
## and Level Selection for Deep Space and Planetary Surface missions.

@onready var home_panel: Control = $HomePanel
@onready var hangar_panel: Control = $HangarPanel
@onready var level_select_panel: Control = $LevelSelectPanel

# Home panel buttons
@onready var start_button: Button = $HomePanel/VBox/StartButton
@onready var ship_select_button: Button = $HomePanel/VBox/ShipSelectButton
@onready var level_button: Button = $HomePanel/VBox/LevelButton
@onready var quit_button: Button = $HomePanel/VBox/QuitButton

# Hangar UI
@onready var ship_name_label: Label = $HangarPanel/Specs/VBox/ShipName
@onready var ship_class_label: Label = $HangarPanel/Specs/VBox/ShipClass
@onready var ship_desc_label: Label = $HangarPanel/Specs/VBox/ShipDesc
@onready var speed_bar: ProgressBar = $HangarPanel/Specs/VBox/SpeedBox/Bar
@onready var speed_val: Label = $HangarPanel/Specs/VBox/SpeedBox/Val
@onready var accel_bar: ProgressBar = $HangarPanel/Specs/VBox/AccelBox/Bar
@onready var accel_val: Label = $HangarPanel/Specs/VBox/AccelBox/Val
@onready var agility_bar: ProgressBar = $HangarPanel/Specs/VBox/AgilityBox/Bar
@onready var agility_val: Label = $HangarPanel/Specs/VBox/AgilityBox/Val
@onready var health_bar: ProgressBar = $HangarPanel/Specs/VBox/HealthBox/Bar
@onready var health_val: Label = $HangarPanel/Specs/VBox/HealthBox/Val
@onready var select_ship_button: Button = $HangarPanel/Specs/VBox/SelectShipButton
@onready var hangar_back_button: Button = $HangarPanel/HangarBackButton

@onready var btn_spitfire: Button = $HangarPanel/ShipTabs/SpitfireBtn
@onready var btn_striker: Button = $HangarPanel/ShipTabs/StrikerBtn
@onready var btn_imperial: Button = $HangarPanel/ShipTabs/ImperialBtn

# 3D Ship preview
@onready var preview_pivot: Node3D = $HangarPanel/ViewportContainer/SubViewport/PreviewPivot

# Level select buttons
@onready var launch_space_button: Button = $LevelSelectPanel/VBox/SpaceLevelCard/Content/LaunchButton
@onready var launch_planet_button: Button = $LevelSelectPanel/VBox/PlanetLevelCard/Content/LaunchButton
@onready var level_back_button: Button = $LevelSelectPanel/LevelBackButton

var preview_ship_id: String = "spitfire"


func _ready() -> void:
	GameManager.play_music(GameManager.menu_music)

	# Home connections
	start_button.pressed.connect(_on_start_pressed)
	ship_select_button.pressed.connect(_open_hangar)
	level_button.pressed.connect(_open_level_select)
	quit_button.pressed.connect(_on_quit_pressed)

	# Hangar connections
	btn_spitfire.pressed.connect(func(): _display_ship("spitfire"))
	btn_striker.pressed.connect(func(): _display_ship("striker"))
	btn_imperial.pressed.connect(func(): _display_ship("imperial"))
	select_ship_button.pressed.connect(_confirm_ship_selection)
	hangar_back_button.pressed.connect(_open_home)

	# Level select connections
	launch_space_button.pressed.connect(func(): _launch_level("space"))
	launch_planet_button.pressed.connect(func(): _launch_level("planet"))
	level_back_button.pressed.connect(_open_home)

	preview_ship_id = GameManager.current_ship_id
	_display_ship(preview_ship_id)
	_open_home()


func _process(delta: float) -> void:
	if preview_pivot and hangar_panel.visible:
		preview_pivot.rotate_y(0.8 * delta)


func _open_home() -> void:
	home_panel.visible = true
	hangar_panel.visible = false
	level_select_panel.visible = false


func _open_hangar() -> void:
	home_panel.visible = false
	hangar_panel.visible = true
	level_select_panel.visible = false
	_display_ship(preview_ship_id)


func _open_level_select() -> void:
	home_panel.visible = false
	hangar_panel.visible = false
	level_select_panel.visible = true


func _on_start_pressed() -> void:
	_open_level_select()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _display_ship(ship_id: String) -> void:
	preview_ship_id = ship_id
	var data: Dictionary = GameManager.SHIPS.get(ship_id, {})
	if data.is_empty():
		return

	ship_name_label.text = data.get("name", "")
	ship_class_label.text = "CLASS: " + data.get("class", "").to_upper()
	ship_desc_label.text = data.get("description", "")

	# Max speed (max 50)
	var spd: float = data.get("max_speed", 25.0)
	speed_bar.value = (spd / 50.0) * 100.0
	speed_val.text = "%.1f m/s" % spd

	# Acceleration (max 35)
	var acc: float = data.get("acceleration", 15.0)
	accel_bar.value = (acc / 35.0) * 100.0
	accel_val.text = "%.1f m/s²" % acc

	# Agility (max 3.5)
	var agl: float = data.get("turn_rate", 2.0)
	agility_bar.value = (agl / 3.5) * 100.0
	agility_val.text = "%.1f rad/s" % agl

	# Hull / Health (max 200)
	var hp: int = data.get("max_health", 100)
	health_bar.value = (float(hp) / 200.0) * 100.0
	health_val.text = "%d HP" % hp

	# Update button text to reflect selection
	if GameManager.current_ship_id == ship_id:
		select_ship_button.text = "SELECTED (ACTIVE)"
		select_ship_button.disabled = true
	else:
		select_ship_button.text = "SELECT THIS SHIP"
		select_ship_button.disabled = false

	_update_3d_preview(data)


func _update_3d_preview(data: Dictionary) -> void:
	if not preview_pivot:
		return
	for c in preview_pivot.get_children():
		c.queue_free()

	var model_path: String = data.get("model_path", "")
	if ResourceLoader.exists(model_path):
		var scn: PackedScene = load(model_path)
		if scn:
			var inst: Node3D = scn.instantiate()
			inst.scale = data.get("scale", Vector3(0.25, 0.25, 0.25)) * 1.5
			inst.rotation.y = data.get("rotation_y", PI)
			preview_pivot.add_child(inst)


func _confirm_ship_selection() -> void:
	GameManager.select_ship(preview_ship_id)
	select_ship_button.text = "SELECTED (ACTIVE)"
	select_ship_button.disabled = true


func _launch_level(level_id: String) -> void:
	GameManager.current_level_id = level_id
	var lvl_data: Dictionary = GameManager.LEVELS.get(level_id, {})
	var path: String = lvl_data.get("scene_path", "res://scene/level_space.tscn")
	get_tree().change_scene_to_file(path)
