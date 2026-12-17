extends ParticleSystem3D

# Rain particle system for rainy weather
func _ready():
	# Rain drops
	lifetime = 0.5
	lifetime_random = 0.1
	rate = 50.0
	
	# Small size, elongated shape
	size = 0.1
	size_random = 0.02
	
	# Elongated shape
	repeat_mode = ParticleRepeatMode.OUT_ONESHOT
	
	# Gravity affected
	gravity_scale = 500.0
	
	# Color - light blue/gray
	process_material.albedo_color = Color(0.6, 0.7, 0.8, 1.0)
	
	# Don't repeat
	preprocess_rate = 100
	
	# Enable
	emitting = true
	
	print("Rain particle system initialized")
