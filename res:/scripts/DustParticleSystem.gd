extends ParticleSystem3D

# Dust particle system for off-road/dirt terrain
func _ready():
	# Dust particles
	lifetime = 3.0
	lifetime_random = 1.0
	rate = 10.0
	
	# Larger size
	size = 2.0
	size_random = 1.0
	size_over_lifetime = true
	
	# Earth tones
	process_material.albedo_color = Color(0.6, 0.4, 0.2, 1.0)
	
	# Repeat particles
	repeat_mode = ParticleRepeatMode.LOOP
	
	# Minimal gravity
	gravity_scale = 50.0
	
	# Enable
	emitting = true
	
	print("Dust particle system initialized")
