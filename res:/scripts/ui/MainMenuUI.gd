extends Control

# Main Menu UI - handles car/track/weather selection and race start

# References
@onready var car_panel := $CarPanel
@onready var track_panel := $TrackPanel
@onready var weather_panel := $WeatherPanel
@onready var start_button := $StartRace

# Selected options
var selected_car: String = "compact_hatchback"
var selected_track: String = "forest_trail"
var selected_weather: String = "sunny"

func _ready():
	# Connect car selection buttons
	foreach button in car_panel.CarOptions.get_children():
		button.pressed.connect(_on_car_selected)
	
	# Connect track selection buttons
	foreach button in track_panel.TrackOptions.get_children():
		button.pressed.connect(_on_track_selected)
	
	# Connect weather selection
	if weather_panel.Weather.is_valid():
		weather_panel.Weather.item_selected.connect(_on_weather_selected)
	
	# Connect start race
	start_button.pressed.connect(_on_start_race)

func _on_car_selected():
	var button = get_node("CarPanel/CarOptions").get_children()[0]  # Simplified
	selected_car = button.text.to_lowercase().replace(" ", "_")
	print("Car selected: ", selected_car)

func _on_track_selected():
	var button = get_node("TrackPanel/TrackOptions").get_children()[0]  # Simplified
	selected_track = button.text.to_lowercase().replace(" ", "_")
	print("Track selected: ", selected_track)

func _on_weather_selected(index: int):
	weather_names = ["sunny", "cloudy", "rain", "fog"]
	selected_weather = weather_names[index]
	print("Weather selected: ", selected_weather)

func _on_start_race():
	# Signal GameManager to start race with selected parameters
	get_node("/root/GameManager").call("set_car", selected_car)
	get_node("/root/GameManager").call("set_track", selected_track)
	get_node("/root/GameManager").call("set_weather", selected_weather)
	get_node("/root/GameManager").call("start_race")
	print("Race started! Car: ", selected_car, "Track: ", selected_track, "Weather: ", selected_weather)
