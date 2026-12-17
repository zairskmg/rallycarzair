extends CharacterBody3D

# AI Racer script - controls bot opponents
export String car_type = "default"
export float max_speed = 150.0
export float min_speed = 80.0
export float aggressiveness = 0.5  # 0.0 = passive, 1.0 = aggressive
export float rubber_band_strength = 0.3

# Navigation
@onready var path_follow := $PathFollow3D
@onready var path_node := $Path3D

# Detection
@onready var front_ray := $FrontRayCast
@onready var left_ray := $LeftRayCast
@onready var right_ray := $RightRayCast

# State
var target_speed: float = 0.0
var is_drifting: bool = false
var completed_laps: int = 0

func _ready():
	# Setup path following
	path_follow.path = path_node
	path_follow.offset = 0.0
	
	# Set initial speed based on aggressiveness
	target_speed = min_speed + (max_speed - min_speed) * aggressiveness
	
	# Configure raycasts
	front_ray.force_raycast_update = true
	left_ray.force_raycast_update = true
	right_ray.force_raycast_update = true

func _physics_process(delta: float):
	# Follow path
	path_follow.target_offset += 50.0 * delta  # Move along path
	
	# Get current waypoint position
	var waypoint_pos = path_follow.position
	
	# Calculate direction to waypoint
	var to_waypoint = waypoint_pos - global_position
	var direction = to_waypoint.normalized()
	
	# Apply forces to follow path
	var forward = transform.basis.z
	var target_dir = direction
	
	# Steering towards waypoint
	var steer = forward.angle_to(target_dir)
	var steer_force = -steer * 10.0
	apply_central_force(Vector3(steer_force, 0, 0))
	
	# Speed control
	var current_speed = linear_velocity.z
	var speed_diff = target_speed - current_speed
	
	# Accelerate/braking towards target speed
	var accel_force = speed_diff * 20.0
	apply_central_force(Vector3(0, 0, accel_force))
	
	# AI driving behavior
	ai_driving(delta)
	
	# Rubber banding - adjust speed based on player position
	apply_rubber_banding()

func ai_driving(delta: float):
	# Check for obstacles using raycasts
	var obstacle_ahead = false
	var left_obstacle = false
	var right_obstacle = false
	
	if front_ray.is_colliding() and front_ray.distance < 10.0:
		obstacle_ahead = true
	
	if left_ray.is_colliding() and left_ray.distance < 5.0:
		left_obstacle = true
	
	if right_ray.is_colliding() and right_ray.distance < 5.0:
		right_obstacle = true
	
	# Avoid obstacles
	if obstacle_ahead:
		# Brake and steer away
		var avoid_dir = Vector3(0, 0, 1.0)  # Reverse/brake
		if left_obstacle and not right_obstacle:
			avoid_dir = Vector3(1.0, 0, 0)  # Steer left
		elif right_obstacle and not left_obstacle:
			avoid_dir = Vector3(-1.0, 0, 0)  # Steer right
		
		apply_central_force(avoid_dir * 15.0)
	
	# Aggressive AI - try to overtake player
	if aggressiveness > 0.6:
		check_overtake()

func check_overtake():
	# Simple overtake logic - check if player is ahead and attempt pass
	# This would need player reference in full implementation
	pass

func apply_rubber_banding():
	# Adjust AI speed to keep race competitive
	# In full implementation, would check player position/race position
	pass
