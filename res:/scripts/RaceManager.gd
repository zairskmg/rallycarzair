extends Node

# Race Manager - coordinates checkpoint tracking, lap counting, 
# position calculation, and race state management

export var lap_count: int = 3
export var total_racers: int = 11

var current_lap: int = 0
var checkpoints_passed: int = 0
var race_finished: bool = false

# Reference to checkpoints in the scene
@onready var checkpoints := $/root/Checkpoints

# Signal definitions
signal lap_completed(lap_number: int)
signal race_ended(winner_name: String, total_time: float)

func _ready():
	# Initialize checkpoints from scene
	if checkpoints:
		print("Race Manager initialized with " + str(checkpoints.children.size()) + " checkpoint nodes")
	
	# Subscribe to checkpoint events
	checkpoints.checkpoint_entered.connect(_on_checkpoint_entered)

func _on_checkpoint_entered(racer_name: String, checkpoint_index: int):
	checkpoints_passed += 1
	
	# Check if lap is complete (all 4 checkpoints passed)
	if checkpoints_passed >= 4:
		current_lap += 1
		checkpoints_passed = 0
		lap_completed(lap_number: current_lap)
		
		# Check if race is over
		if current_lap > lap_count:
			finish_race()
	
	print("Lap " + str(current_lap) + " completed by " + racer_name)

func finish_race(winner_name: String, total_time: float):
	if race_finished:
		return
	
	race_finished = true
	get_tree().call_group("race_ui", "race_finished", winner_name, total_time)
	print("Race finished! Winner: " + winner_name + " Time: " + str(total_time) + "s")
	
	# Show finish screen
	get_tree().call_group("scenes", "show_finish_screen", winner_name, total_time)

func calculate_positions() -> Array:
	# In full implementation, would get positions from all racers
	# For now, return placeholder
	var positions = Array.new()
	for i in range(total_racers):
		pos = {"name": "Racer " + str(i), "time": 0.0, "position": i + 1}
		positions.append(pos)
	return positions
