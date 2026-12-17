extends Node

# Weather Manager - handles weather changes and WorldEnvironment settings
export enum WeatherType { SUNNY, CLOUDY, RAIN, FOG }
export WeatherType current_weather = WeatherType.SUNNY
export float rain_intensity = 0.0
export float fog_density = 0.0

# WorldEnvironment references
@onready var world_env := $/root/WorldEnvironment
@onready var sky_color := $world_env.bgColor
@onready var ambient_light := $world_env.ambientLight
@onready var fog_param := $world_env.fog

func _ready():
	# Initialize weather settings
	update_weather_visuals()

func set_weather(weather: WeatherType):
	current_weather = weather
	switch_weather()

func switch_weather():
	switch current_weather:
		WeatherType.SUNNY:
			sky_color.color = Color(0.529, 0.808, 0.922, 1.0)
			ambient_light.energy = 0.5
			fog_param.visible = false
			rain_intensity = 0.0
		WeatherType.CLOUDY:
			sky_color.color = Color(0.4, 0.4, 0.5, 1.0)
			ambient_light.energy = 0.8
			fog_param.visible = false
			rain_intensity = 0.0
		WeatherType.RAIN:
			sky_color.color = Color(0.3, 0.4, 0.5, 1.0)
			ambient_light.energy = 0.6
			fog_param.visible = true
			fog_param.distance = 50.0
			rain_intensity = 1.0
		WeatherType.FOG:
			sky_color.color = Color(0.4, 0.5, 0.6, 1.0)
			ambient_light.energy = 0.7
			fog_param.visible = true
			fog_param.distance = 100.0
			rain_intensity = 0.0
		print("Weather changed to: " + str(current_weather))

func get_weather() -> WeatherType:
	return current_weather
