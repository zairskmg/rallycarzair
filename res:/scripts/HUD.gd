extends Control

# HUD - Heads Up Display for rally racing
# Shows position, speed, gear, lap, timer

# UI References
@onready var position_label := $PositionLabel
@onready var speed_label := $SpeedLabel
@onready var gear_label := $GearLabel
@onready var lap_label := $LapLabel
@onready var timer_label := $TimerLabel

# GameManager reference
var game_manager = null

# Local state
var lap_count: int = 1
var current_lap_time: float = 0.0
var race_start_time: float = 0.0
var is_racing: bool = false

func _ready():
	game_manager = get_node("/root/GameManager")
	
	# Connect to GameManager signals
	if game_manager:
		game_manager.car_selected.connect(_on_car_selected)
		game_manager.track_selected.connect(_on_track_selected)
		game_manager.weather_selected.connect(_on_weather_selected)
		game_manager.race_started.connect(_on_race_started)
		game_manager.race_finished.connect(_on_race_finished)
	
	# Initially hide HUD
	hide()

func _on_race_started():
	is_racing = true
	show()
	race_start_time = Engine.get_system_time_msecs() / 1000.0
	current_lap_time = 0.0
	lap_count = 1

func _on_race_finished(winner: String, race_time: float):
	is_racing = false
	timer_label.text = "Finished: " + format_time(race_time)
	# Show finish overlay later

func _physics_process(delta: float):
	if not is_racing or not game_manager:
		return
	
	# Update timer
	var elapsed = Engine.get_system_time_msecs() / 1000.0 - race_start_time
	timer_label.text = format_time(elapsed)
	
	# Update position display (would connect to actual position logic)
	position_label.text = "Pos: " + str(lap_count) + "/11"

func format_time(seconds: float) -> String:
	var mins = int(seconds / 60)
	var secs = int(seconds) % 60
	var millis = int((seconds * 100) % 100)
	return "%02d:%02d.%02d" % [mins, secs, millis]

func _on_lap_completed():
	lap_count += 1
	current_lap_time = 0.0
	lap_label.text = "Lap: " + str(lap_count) + "/3"
	
	if lap_count > 3:
		game_manager.finish_race("Player", Engine.get_system_time_msecs() / 1000.0 - race_start_time)

func _on_gear_changed(new_gear: int):
	gear_label.text = "Gear: " + str(new_gear)
