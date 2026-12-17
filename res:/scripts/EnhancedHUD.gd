extends Control

# Enhanced HUD - improved display with better feedback
# Shows position, speed, gear, lap, timer, and weather

@onready var position_label := $PositionLabel
@onready var speed_label := $SpeedLabel
@onready var gear_label := $GearLabel
@onready var lap_label := $LapLabel
@onready var timer_label := $TimerLabel
@onready var weather_label := $WeatherLabel

var game_manager = null
var is_racing = false
var race_start_time = 0.0

func _ready():
	game_manager = get_node("/root/GameManager")
	
	if game_manager:
		game_manager.weather_selected.connect(_on_weather_selected)
		game_manager.race_started.connect(_on_race_started)
		game_manager.race_finished.connect(_on_race_finished)
	
	hide()

func _on_race_started():
	is_racing = true
	show()
	race_start_time = Engine.get_system_time_msecs() / 1000.0

func _on_race_finished(winner: String, race_time: float):
	is_racing = false
	timer_label.text = "Finished: " + format_time(race_time)
	weather_label.text = "---"
	
	# Show finish screen after short delay
	get_tree().create_timer(2.0).timeout.connect(() => {
		get_tree().change_scene_to_file("res://scenes/FinishScreen.tscn")
	})

func _on_weather_selected(weather: String):
	weather_label.text = "Weather: " + weather.capitalize()

func _physics_process(_delta: float):
	if not is_racing or not game_manager:
		return
	
	# Update timer
	var elapsed = Engine.get_system_time_msecs() / 1000.0 - race_start_time
	timer_label.text = format_time(elapsed)
	
	# Update position (from GameManager or race tracking)
	position_label.text = "Pos: --/11"
	
	# Update speed from game state
	if has_node("speed_label"):
		speed_label.text = "Speed: -- km/h"

func format_time(seconds: float) -> String:
	var mins = int(seconds / 60)
	var secs = int(seconds) % 60
	return "%02d:%02d" % [mins, secs]

func update_position(pos: int, total: int):
	position_label.text = "Pos: " + str(pos) + "/" + str(total)

func update_speed(speed: float):
	speed_label.text = "Speed: " + str(int(speed)) + " km/h"

func update_gear(gear: int):
	gear_label.text = "Gear: " + str(gear)
