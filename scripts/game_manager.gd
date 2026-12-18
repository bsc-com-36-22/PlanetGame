extends Node

## Global Game Manager Singleton (Autoload)
## Manages game state, ship selection, level objectives, mission timer, and audio.
## References:
## - Godot Engine Singleton (Autoload) pattern: https://docs.godotengine.org/en/stable/tutorials/scripting/singletons_autoload.html
## - GDScript Style Guide: https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html

signal objective_updated(text: String, current: int, target: int)
signal level_completed(time_taken: float)
signal game_over_triggered
signal ship_selected(ship_id: String)

# Ship definitions with distinct speed, acceleration, turn rate, and health
const SHIPS: Dictionary = {
	"spitfire": {
		"id": "spitfire",
		"name": "Spitfire Mk.II",
		"class": "Balanced Fighter",
		"description": "All-round combat spacecraft with balanced speed, shielding, and agility.",
		"max_speed": 28.0,
		"acceleration": 18.0,
		"turn_rate": 2.0,
		"max_health": 100,
		"fire_rate": 0.20,
		"model_path": "res://Assignment Resources/Assignment Resources/Space Ships/Spitfire/Spitfire/glTF/Spitfire.gltf",
		"scale": Vector3(0.2, 0.2, 0.2),
		"rotation_y": PI
	},
	"striker": {
		"id": "striker",
		"name": "Striker Interceptor",
		"class": "Light Interceptor",
		"description": "High-velocity attack craft designed for swift hit-and-run strikes.",
		"max_speed": 38.0,
		"acceleration": 26.0,
		"turn_rate": 2.6,
		"max_health": 75,
		"fire_rate": 0.15,
		"model_path": "res://Assignment Resources/Assignment Resources/Space Ships/Striker/Striker/glTF/Striker.gltf",
		"scale": Vector3(0.2, 0.2, 0.2),
		"rotation_y": PI
	},
	"imperial": {
		"id": "imperial",
		"name": "Imperial Vanguard",
		"class": "Heavy Gunship",
		"description": "Heavily armored gunship boasting massive hull reinforcement and firepower.",
		"max_speed": 20.0,
		"acceleration": 12.0,
		"turn_rate": 1.4,
		"max_health": 160,
		"fire_rate": 0.30,
		"model_path": "res://Assignment Resources/Assignment Resources/Space Ships/Imperial/Imperial/glTF/Imperial.gltf",
		"scale": Vector3(0.2, 0.2, 0.2),
		"rotation_y": PI
	}
}

const LEVELS: Dictionary = {
	"space": {
		"id": "space",
		"name": "Asteroid Field (Deep Space)",
		"scene_path": "res://scene/level_space.tscn",
		"description": "Deep space sector dense with drifting asteroids and orbital fortifications."
	},
	"planet": {
		"id": "planet",
		"name": "Planetary Outpost (Surface)",
		"scene_path": "res://scene/level_planet.tscn",
		"description": "Alien planetary colony surrounded by volcanic terrain and hostile air patrols."
	}
}

var current_ship_id: String = "spitfire"
var current_level_id: String = "space"

# Level state
var target_kills: int = 4
var current_kills: int = 0
var level_time: float = 0.0
var is_level_active: bool = false
var is_extraction_ready: bool = false

# Audio streams
var music_player: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []
const SFX_POOL_SIZE: int = 8

# Audio assets from COM415 Assignment Resources
var menu_music: AudioStream = preload("res://Assignment Resources/Assignment Resources/Audio/Florian_Stracker_8-Bit_Video_Game_Music/09_LOOP_Daily_Chores_by_Florian_Stracker.wav")
var game_music: AudioStream = preload("res://Assignment Resources/Assignment Resources/Audio/Florian_Stracker_8-Bit_Video_Game_Music/12_LOOP_The_Jester's_Tale_by_Florian_Stracker.wav")
var sfx_laser_player: AudioStream = preload("res://Assignment Resources/Assignment Resources/Audio/kenney_sci-fi-sounds/Audio/laserSmall_000.ogg")
var sfx_laser_enemy: AudioStream = preload("res://Assignment Resources/Assignment Resources/Audio/kenney_sci-fi-sounds/Audio/laserLarge_000.ogg")
var sfx_hit: AudioStream = preload("res://Assignment Resources/Assignment Resources/Audio/kenney_sci-fi-sounds/Audio/impactMetal_000.ogg")
var sfx_explosion: AudioStream = preload("res://Assignment Resources/Assignment Resources/Audio/KennyImpactSounds/Audio/impactBell_heavy_000.ogg")
var sfx_waypoint: AudioStream = preload("res://Assignment Resources/Assignment Resources/Audio/kenney_sci-fi-sounds/Audio/computerNoise_000.ogg")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_audio()


func _setup_audio() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Master"
	music_player.volume_db = -10.0
	add_child(music_player)

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.volume_db = -6.0
		add_child(p)
		sfx_pool.append(p)


func play_music(music: AudioStream) -> void:
	if music_player.stream == music and music_player.playing:
		return
	music_player.stream = music
	music_player.play()


func play_sfx(sound: AudioStream, volume_offset: float = 0.0) -> void:
	if sound == null:
		return
	for p in sfx_pool:
		if not p.playing:
			p.stream = sound
			p.volume_db = -6.0 + volume_offset
			p.play()
			return
	# If all busy, use first
	sfx_pool[0].stream = sound
	sfx_pool[0].volume_db = -6.0 + volume_offset
	sfx_pool[0].play()


func _process(delta: float) -> void:
	if is_level_active and not get_tree().paused:
		level_time += delta


func start_level(target_enemies: int = 4) -> void:
	target_kills = target_enemies
	current_kills = 0
	level_time = 0.0
	is_level_active = true
	is_extraction_ready = false
	play_music(game_music)
	objective_updated.emit("Eliminate Hostile Ships", current_kills, target_kills)


func register_enemy_kill() -> void:
	current_kills += 1
	play_sfx(sfx_explosion)
	if current_kills >= target_kills:
		is_extraction_ready = true
		play_sfx(sfx_waypoint, 3.0)
		objective_updated.emit("Proceed to Extraction Gate", current_kills, target_kills)
	else:
		objective_updated.emit("Eliminate Hostile Ships", current_kills, target_kills)


func trigger_level_complete() -> void:
	if not is_level_active:
		return
	is_level_active = false
	play_sfx(sfx_waypoint, 4.0)
	level_completed.emit(level_time)


func trigger_game_over() -> void:
	is_level_active = false
	play_sfx(sfx_explosion, 4.0)
	game_over_triggered.emit()


func select_ship(ship_id: String) -> void:
	if SHIPS.has(ship_id):
		current_ship_id = ship_id
		ship_selected.emit(ship_id)


func get_selected_ship_data() -> Dictionary:
	return SHIPS.get(current_ship_id, SHIPS["spitfire"])


func format_time(seconds: float) -> String:
	var total_sec: int = int(seconds)
	var mins: int = total_sec / 60
	var secs: int = total_sec % 60
	var ms: int = int((seconds - total_sec) * 100)
	return "%02d:%02d.%02d" % [mins, secs, ms]
