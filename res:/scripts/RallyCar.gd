extends VehicleBody3D

# Rally Car - arcade physics with drifts and realistic handling
export orient Vector3 startPosition = Vector3(0, 1.5, 0)

# Vehicle parameters
export float maxSpeed = 200.0
export float acceleration = 80.0
export float braking = 60.0
export float steeringAngle = 0.6
export float handbrakeForce = 200.0
export float driftThreshold = 0.4

# Internal state
var currentGear: int = 1
var currentSpeed: float = 0.0
var rpm: float = 0.0
var isDrifting: bool = false
var inputThrottle: float = 0.0
var inputBrake: float = 0.0
var inputSteer: float = 0.0
var handbrakeHeld: bool = false

# Wheel references (set in _ready)
@onready var frontLeft := $FrontLeftWheel
@onready var frontRight := $FrontRightWheel
@onready var rearLeft := $RearLeftWheel
@onready var rearRight := $RearRightWheel

# Audio
@onready var engineAudio := $EngineAudio

func _ready():
	# Configure wheel suspension for rally physics
	var suspension = Vector3(50.0, 5.0, 0.5)
	
	foreach wheel in [frontLeft, frontRight, rearLeft, rearRight]:
		wheel.suspensionStiffness = suspension.x
		wheel.suspensionDamping = suspension.y
		wheel.suspensionMax = suspension.z
		wheel.radius = 0.5
	
	# Set initial wheel positions
	forward = transform.basis.z
	up = transform.basis.y
	
	# Calculate initial wheel positions relative to chassis
	var wheelOffsets = [
		Vector3(1.0, 0.0, 1.5),  # Front Left
		Vector3(-1.0, 0.0, 1.5), # Front Right
		Vector3(1.0, 0.0, -1.5), # Rear Left
		Vector3(-1.0, 0.0, -1.5) # Rear Right
	]
	
	for i, offset in wheelOffsets:
		var wheelNode = get_node("FrontLeftWheel") if i == 0 else \
						get_node("FrontRightWheel") if i == 1 else \
						get_node("RearLeftWheel") if i == 2 else \
						get_node("RearRightWheel")
		wheelNode.position = offset
	
	print("RallyCar ready - 4 wheels configured")

func _physics_process(delta: float):
	# Input handling
	inputThrottle = Input.get_axis("ui_left", "ui_right")
	inputBrake = Input.get_axis("ui_up", "ui_down")
	inputSteer = Input.get_axis("ui_left", "ui_right") * -1  # Invert for natural feeling
	
	# Handbrake (Space)
	handbrakeHeld = Input.isActionPressed("ui_accept")  # Using Accept as space alternative
	
	# Gear shifting
	if Input.isActionJustPressed("ui_up"):
		currentGear = min(6, currentGear + 1)
	elif Input.isActionJustPressed("ui_down"):
		currentGear = max(1, currentGear - 1)
	
	# Calculate forces
	var forward = transform.basis.z
	var right = transform.basis.x
	
	# Thrust
	var throttleForce = inputThrottle * acceleration * delta * 1000.0
	if throttleForce > 0:
		get_physics_process_integrator().apply_central_force(forward * throttleForce)
	
	# Braking
	var brakeForce = inputBrake * braking * delta * 500.0
	if brakeForce > 0 and linearVelocity.dot(forward) > 0:
		var velProjected = linearVelocity - forward * linearVelocity.dot(forward)
		apply_central_force(-velProjected * brakeForce)
	
	# Handbrake for drifting
	if handbrakeHeld:
		var currentVel = linearVelocity.length()
		if currentVel > 20.0:
			# Apply torque to break rear traction
			var torque = Vector3(0, handbrakeForce * delta * currentVel * 0.1, 0)
			apply_torque(torque)
	
	# Steering
	var steerAngle = inputSteer * steeringAngle
	frontLeft.steerAngle = steerAngle
	frontRight.steerAngle = steerAngle
	
	# Update RPM based on wheel rotation
	var avgWheelSpeed = 0.0
	var wheelCount = 0
	foreach wheel in [frontLeft, frontRight, rearLeft, rearRight]:
		if wheel.isOnFloor:
			var spin = wheel.angularVelocity.length()
			avgWheelSpeed += spin
			wheelCount += 1
	
	if wheelCount > 0:
		avgWheelSpeed /= wheelCount
		rpm = avgWheelSpeed * 100.0  # Simplified RPM calculation
		engineAudio.pitch_scale = 1.0 + (rpm / 6000.0) * 0.5
	
	# Drift detection
	checkDriftState()

func checkDriftState():
	isDrifting = false
	
	# Check if rear wheels have high sideways slip
	foreach wheel in [rearLeft, rearRight]:
		if wheel.isOnFloor:
			var sideways = abs(wheel.sidewaysSlip)
			if sideways > driftThreshold:
				isDrifting = true
				break
	
	# Visual/audio feedback for drifting
	if isDrifting:
		engineAudio.play()
	else:
		engineAudio.stop()

func getCurrentGear() -> int:
	return currentGear

func isInDrift() -> bool:
	return isDrifting
