extends NodeParticle3D

# Base particle system for different effects

func _ready():
	process_material.shading_mode = ShadingMode.COMBINED
	process_material.transparency = true
	
	# Lifetime settings
	lifetime = 2.0
	lifetime_random = 1.0
	
	# Emission settings
	rate = 0.0
	preprocess_rate = 100
	
	# Size settings
	size = 0.5
	size_random = 0.2
	size_over_lifetime = true
	
	# Color over lifetime
	color_over_lifetime = ColorRect.new()
	color_over_lifetime.position_left = Color(1, 1, 1, 1)
	color_over_lifetime.position_right = Color(1, 1, 1, 0)
	
	# physics_dir
	gravity_scale = 0.1
	
	# Enable
	emitting = true
