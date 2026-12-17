extends Node

# Day/Night Cycle - transitions between day, sunset, and night
export float day_length = 300.0  # seconds
export Color day_color = Color(0.8, 0.9, 1.0)
export Color sunset_color = Color(1.0, 0.6, 0.3)
export Color night_color = Color(0.1, 0.2, 0.4)

var elapsed_time = 0.0
var is_day = true

func _process(_delta):
	elapsed_time += _delta
	var progress = elapsed_time % day_length
	
	if progress < day_length / 3:
		# Daytime
		is_day = true
	elif progress < 2 * day_length / 3:
		# Sunset
		is_day = false
	else:
		# Night
		is_day = false
	
	# Update world environment based on time
	get_world_environment().bg_color = lerp(day_color, sunset_color, 
		if is_day then 0 else (progress - day_length/3) / (day_length/3))
	
	# Adjust ambient light
	get_world_environment().ambient_light = lerp(Color(1,1,1), Color(0.2,0.2,0.3),
		if is_day then 1 else (progress - 2*day_length/3) / (day_length/3))

func lerp(a: Color, b: Color, t: float) -> Color:
	return Color(
		a.r + (b.r - a.r) * t,
		a.g + (b.g - a.g) * t,
		a.b + (b.b - a.b) * t,
		a.a + (b.a - a.a) * t
	)
