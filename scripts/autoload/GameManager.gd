extends Node

# Singleton managing game state for rally racing
# Stores selected car, track, weather, time of day, race progress

# Region: Race state
@enum
enum RaceState { LOBBY, COUNTDOWN, RACING, FINISHED }
export(RaceState, "race_state") var race_state: RaceState = RaceState.LOBBY
# Endregion

# Region: Selected parameters
@export var selected_car: String = ""
@export var selected_track: String = ""
@export var selected_weather: String = "sunny"
@export var selected_time_of_day: String = "day"
# Endregion

# Region: Race configuration
@export var num_laps: int = 3
@export var race_time_limit: float = 300.0 # in seconds
# Endregion

# Region: Player position / lap tracking
var current_lap: int = 0
var race_start_time: float = 0.0
var checkpoint_times: Array = []
# Endregion

# Region: Opponent cars
var opponent_car_nodes: Array = []
# Endregion

# Signals
signal car_selected(car_name: String)
signal track_selected(track_name: String)
signal weather_selected(weather: String)
signal time_of_day_selected(time: String)
signal race_started()
signal race_finished(winner: String, lap_times: Array)

# Called when scene starts to register as autoload
func _ready():
	# This will be automatically managed by Godot as autoload
	pass

# Select a car
func select_car(car_name: String):
	selected_car = car_name
	emit_signal("car_selected", car_name)

# Select a track
func select_track(track_name: String):
	selected_track = track_name
	emit_signal("track_selected", track_name)

# Select weather
func select_weather(weather: String):
	selected_weather = weather
	emit_signal("weather_selected", weather)

# Select time of day
func select_time_of_day(time: String):
	selected_time_of_day = time
	emit_signal("time_of_day_selected", time)

# Start the race
func start_race():
	race_state = RaceState.COUNTDOWN
	emit_signal("race_started")
	# TODO: Implement countdown logic

# Finish the race
func finish_race(winner_name: String, lap_times: Array):
	race_state = RaceState.FINISHED
	emit_signal("race_finished", winner_name, lap_times)

# Get lap time
func get_elapsed_time() -> float:
	return Engine.get_system_time_msecs() / 1000.0 - race_start_time

# Lap completed
func lap_completed():
	current_lap += 1
	race_start_time = Engine.get_system_time_msecs() / 1000.0
	push_checkpoint_time()

# Checkpoint time tracking
func push_checkpoint_time():
	checkpoint_times.append(Engine.get_system_time_msecs() / 1000.0)

# Reset race state
func reset_race():
	race_state = RaceState.LOBBY
	selected_car = ""
	selected_track = ""
	selected_weather = "sunny"
	selected_time_of_day = "day"
	current_lap = 0
	race_start_time = 0.0
	checkpoint_times = []
	opponent_car_nodes.clear()