extends Area3D

# Track Boundary Detection - detects when cars go off-track
export string boundary_tag = "boundary"
export float reset_delay = 1.0

@onready var collision_body := $CollisionBody
@onready var reset_timer := $ResetTimer

func _ready():
	collision_body.monitoring = true
	
func _on_body_entered(body: Node3D):
	if body.is_in_group("racers"):
		# Schedule reset after delay
	get_tree().create_timer(reset_delay).timeout.connect(() => {
		body.global_position = body.get_parent().get("start_position", Vector3(0, 1, 0))
		body.linear_velocity = Vector3(0, 0, 0)
		body.angular_velocity = Vector3(0, 0, 0)
		print("Car " + body.name + " reset to track")
	})
	
	# Visual feedback
	print("Car " + body.name + " went off-track!")
