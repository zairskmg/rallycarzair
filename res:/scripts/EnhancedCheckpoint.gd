extends Area3D

# Enhanced Checkpoint - with lap tracking and position detection
export int checkpoint_index = 0
var times_passed: float = 0.0
var last_pass_time: float = 0.0
var lap_completed: bool = false

@onready var checkpoint_mesh := $CheckpointMesh
@onready var collision_body := $CollisionBody

signal checkpoint_entered(racer_name: String, checkpoint_num: int)
signal lap_completed_signal(lap_number: int)

func _ready():
	checkpoint_mesh.material = MaterialSlot.Material
	collision_body.monitoring = true
	collision_body.area_exit_mode = 2

func _on_body_entered(body: Node3D):
	if body.is_in_group("racers"):
		var current_time = Engine.get_system_time_msecs() / 1000.0
		if current_time - last_pass_time > 1.0:
			last_pass_time = current_time
			times_passed += 1
			checkpoint_entered.body.name, checkpoint_index
			
			# Check for lap completion
			if checkpoint_index >= 4 and not lap_completed:
				lap_completed = true
				get_tree().call_group("race_managers", "lap_completed_signal", checkpoint_index / 4 + 1)
				print("Lap " + str(int(checkpoint_index / 4 + 1)) + " completed!")
			else:
				print("Checkpoint " + str(checkpoint_index) + " entered by " + body.name)