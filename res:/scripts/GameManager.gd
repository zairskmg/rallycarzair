extends Node

# Singleton managing rally racing game state
# Stores selected car, track, weather, and race progress

# Selected car
var selected_car: String = ""
# Selected track
var selected_track: String = ""
# Selected weather
var selected_weather: String = "sunny"
# Selected time of day
var selected_time_of_day: String = "day"

# Race state
enum RaceState { LOBBY, COUNTDOWN, RACING, FINISHED }
var race_state: RaceState = RaceState.LOBBY

# Lap and timer tracking
var current_lap: int = 0
var total_laps: int = 3
var race_time: float = 0.0
var race_start_time: float = 0.0

# Signals for UI communication
signal car_selected(car_name: String)
signal track_selected(track_name: String)
signal weather_selected(weather: String)
signal race_started()
signal race_finished(winner: String, time: float)

func _ready():
	# Auto-managed as singleton
	pass

# Selection functions
func set_car(name: String):
	selected_car = name
	emit_signal("car_selected", name)

func set_track(name: String):
	selected_track = name
	emit_signal("track_selected", name)

func set_weather(weather: String):
	selected_weather = weather
	emit_signal("weather_selected", weather)

func set_time_of_day(time: String):
	selected_time_of_day = time

# Race control
func start_race():
	race_state = RaceState.COUNTDOWN
	race_start_time = Engine.get_system_time_msecs() / 1000.0
	emit_signal("race_started")

func finish_race(winner: String, race_time: float):
	race_state = RaceState.FINISHED
	emit_signal("race_finished", winner, race_time)

func get_elapsed_time() -> float:
	return Engine.get_system_time_msecs() / 1000.0 - race_start_time
