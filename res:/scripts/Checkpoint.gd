extends Area3D

# Checkpoint - tracks when cars pass through checkpoint zones
# Used for lap counting and position calculation

export int checkpoint_index = 0
var times_passed: int = 0
var last_pass_time: float = 0.0

@onready var checkpoint_mesh := $CheckpointMesh
@onready var collision_body := $CollisionBody

# Signal for when a racer enters this checkpoint
signal checkpoint_entered(racer_name: String, checkpoint_index: int)

func _ready():
	# Setup visual marker
	checkpoint_mesh.material = MaterialSlot.Material
	
	# Configure collision
	collision_body.monitoring = true
	collision_body.area_exit_mode = 2  # AreaExitMode.IGNORE

func _on_body_entered(body: Node3D):
	if body.is_in_group("racers"):
		var current_time = Engine.get_system_time_msecs() / 1000.0
		
		# Check if enough time has passed (debounce)
		if current_time - last_pass_time > 1.0:
			times_passed += 1
			last_pass_time = current_time
			
			# Emit signal with racer name and checkpoint index
			checkpoint_entered.body.name, checkpoint_index
			
			# Debug
			print("Checkpoint " + str(checkpoint_index) + " entered by " + body.name)
			
	# Handle lap completion at last checkpoint
	if checkpoint_index >= 3:
		get_tree().call_group("race_managers", "lap_completed", body.name)

func _process(_delta):
	pass
