extends Node3D

# Enhanced AI Avoidance System - sophisticated collision avoidance
# Uses multiple raycasts and predictive steering

export float ray_length = 15.0
export float avoidance_force = 20.0
export float predictive_time = 0.5

@onready var front_ray := $FrontRayCast
@onready var left_ray := $LeftRayCast  
@onready var right_ray := $RightRayCast
@onready var forward_ray := $ForwardRayCast

func _ready():
	# Configure raycasts for avoidance
	front_ray.force_raycast_update = true
	left_ray.force_raycast_update = true
	right_ray.force_raycast_update = true
	forward_ray.force_raycast_update = true

func _physics_process(delta: float):
	# Check for obstacles ahead and to sides
	var obstacles = Vector3()
	
	# Front ray - most important
	if front_ray.is_colliding() and front_ray.distance < ray_length:
		obstacles += -transform.basis.z * (ray_length - front_ray.distance)
	
	# Left ray
	if left_ray.is_colliding() and left_ray.distance < ray_length:
		obstacles += transform.basis.x * (ray_length - left_ray.distance)
	
	# Right ray
	if right_ray.is_colliding() and right_ray.distance < ray_length:
		obstacles += -transform.basis.x * (ray_length - right_ray.distance)
	
	# Apply avoidance force if obstacles detected
	if obstacles.length() > 0:
		# Normalize and scale
		obstacles = obstacles.normalized() * avoidance_force
		apply_central_force(obstacles)
	
	# Predictive steering - look where we'll be
	var predictive_pos = global_position + transform.basis.z * ray_length * predictive_time
	var to_avoid = obstacles * 0.5
	
	# Smooth the avoidance
	get_parent().call("apply_steering_force", to_avoid * delta)
