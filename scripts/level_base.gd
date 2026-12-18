extends Node3D
class_name LevelBase



@export var required_kills: int = 4

@onready var player: CharacterBody3D = $player
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	if player and hud:
		player.health_changed.connect(hud.set_health)
	
	
	var enemies = get_tree().get_nodes_in_group("enemy")
	var target_count: int = mini(required_kills, enemies.size()) if enemies.size() > 0 else required_kills

	GameManager.start_level(target_count)
