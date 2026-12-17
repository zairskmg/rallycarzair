extends VehicleBody3D

# Rally Car - arcade racing physics
# Based on VehicleBody3D with VehicleWheel3D nodes

# Region: Node references
@onready var chassis: CollisionShape3D = $Chassis
@onready var left_wheel: VehicleWheel3D = $LeftWheel
@onready var right_wheel: VehicleWheel3D = $RightWheel
@ondrive var front_left: VehicleWheel3D = $FrontLeftWheel
@ondrive var front_right: VehicleWheel3D = $FrontRightWheel
@ondrive var rear_left: VehicleWheel3D = $RearLeftWheel
@ondrive var rear_right: VehicleWheel3D = $RearRightWheel
# Endregion

# Region: Vehicle parameters
@export var max_speed: float = 200.0 # max speed in km/h
@export var acceleration: float = 50.0
@export var braking: float = 30.0
@export var steering_angle: float = 0.5 # max steering angle in radians
@export var engine_sound_pitch_multiplier: float = 1.0
@export var drift_threshold: float = 0.3 # slip ratio threshold for drifting
# Endregion

# Region: Internal state
var current_engine_rpm: float = 0.0
var current_gear: int = 1
var current_speed: float = 0.0
var input_throttle: float = 0.0
var input_brake: float = 0.0
var input_steer: float = 0.0
var is_drifting: bool = false
# Endregion

# Region: Wheel settings
@export var wheel_spring_strength: float = 50.0
@export var wheel_damping: float = 5.0
@export var wheel_max_suspension: float = 0.5
@export var wheel_radius: float = 0.5
# Endregion

func _physics_process(delta: float):
	process_input(delta)
	apply_physics(delta)
	update_wheels()
	update_engine_sound()
	update_drift_state()

func process_input(delta: float):
	# Get input actions
	input_throttle = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	input_brake = Input.get_action_strength("ui_down")
	input_steer = Input.get_action_strength("ui_left") - Input.get_action_strength("ui_right")
	
	# Gear shifting (W/S or Up/Down)
	if Input.is_action_pressed("ui_up"):
		shift_gear(1)
	elif Input.is_action_pressed("ui_down") and current_gear > 1:
		shift_gear(-1)

func shift_gear(direction: int):
	current_gear += direction
	current_gear = max(1, min(6, current_gear))

func apply_physics(delta: float):
	# Calculate acceleration
	var acceleration_input: float = input_throttle * acceleration * delta
	var braking_input: float = input_brake * braking * delta
	
	# Apply force based on gear
	var gear_ratio = 1.0 / current_gear
	var effective_acceleration = acceleration_input * gear_ratio
	
	# Get forward direction
	var forward = transform.basis.z
	
	# Apply thrust
	if input_throttle > 0:
		get_physics_process_integrator().apply_central_force(forward * effective_acceleration * 1000.0)
	
	# Apply braking
	if input_brake > 0:
		# Get velocity and oppose it
		var velocity = linear_velocity
		var forward_dot = forward.dot(velocity.normalized())
		if forward_dot > 0:
			var brake_force = -forward * forward_dot * braking_input * 500.0
			apply_central_force(brake_force)

func update_wheels():
	# Update wheel forces and suspension
	# Front wheels steer
	var steer_angle = input_steer * steering_angle
	
	left_wheel.steer_angle = steer_angle
	right_wheel.steer_angle = steer_angle
	front_left.steer_angle = steer_angle
	front_right.steer_angle = steer_angle
	
	# Set wheel positions based on chassis
	# This is handled automatically by VehicleBody3D with Wheel nodes
	
	# Update suspension
	var suspension = Vector3(wheel_spring_strength, wheel_damping, wheel_max_suspension)
	left_wheel.suspension_stiffness = suspension.x
	left_wheel.suspension_damping = suspension.y
	left_wheel.suspension_max = suspension.z
	
	right_wheel.suspension_stiffness = suspension.x
	right_wheel.suspension_damping = suspension.y
	right_wheel.suspension_max = suspension.z
	
	front_left.suspension_stiffness = suspension.x
	front_left.suspension_damping = suspension.y
	front_left.suspension_max = suspension.z
	
	front_right.suspension_stiffness = suspension.x
	front_right.suspension_damping = suspension.y
	front_right.suspension_max = suspension.z
	
	rear_left.suspension_stiffness = suspension.x
	rear_left.suspension_damping = suspension.y
	rear_left.suspension_max = suspension.z
	
	rear_right.suspension_stiffness = suspension.x
	rear_right.suspension_damping = suspension.y
	rear_right.suspension_max = suspension.z

func update_engine_sound():
	# Calculate RPM based on speed
	var speed = linear_velocity.length()
	current_engine_rpm = speed / max_speed * 6000.0 # 6000 RPM at max speed
	
	# Update audio pitch if audio player exists
	var audio_player = $EngineAudio
	if audio_player and audio_player.playing:
		audio_player.pitch_scale = 1.0 + (current_engine_rpm / 6000.0) * 0.5

func update_drift_state():
	# Check slip ratio for drifting
	var is_driving = abs(input_throttle) > 0.1 or abs(input_brake) > 0.1
	
	if is_driving and abs(input_steer) > 0.3:
		# Check wheel slip
		var avg_slip = 0.0
		var wheel_count = 0
		
		for wheel in [left_wheel, right_wheel, front_left, front_right, rear_left, rear_right]:
			if wheel.is_on_ground:
				var slip = wheel.sideways_slip
				avg_slip += abs(slip)
				wheel_count += 1
		
		if wheel_count > 0:
			avg_slip /= wheel_count
			
		is_drifting = avg_slip > drift_threshold
	else:
		is_drifting = false