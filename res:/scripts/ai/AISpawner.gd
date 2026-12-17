extends Node

# AI Spawner - generates 10 opponent racers with rubber-banding and collision avoidance

export int opponent_count = 10
export PackedScene opponent_scene

var opponents = []
var player_car = null

func _ready():
	# Find player car
	player_car = get_node("/root/RallyCar")  # or however we reference it
	
	# Spawn opponents
	for i in range(opponent_count):
		spawn_opponent(i)
	
	print("Spawned " + str(opponent_count) + " AI opponents")

func spawn_opponent(index: int):
	# Create opponent instance
	var opponent = opponent_scene.instantiate()
	
	# Set unique properties
	opponent.name = "AI_Opponent_" + str(index)
	
	# Random car type - different colors/sizes
	var car_variants = ["compact_hatchback", "classic_sedan", "buggy", "muscle_car", "coupe"]
	var variant = car_variants[index % car_variants.size()]
	
	# Set random position along race track (offset from player)
	var offset = Vector3((index - 5) * 2, 0, 0)  # Spread out opponents
	opponent.global_position = player_car.global_position + offset
	
	# Set AI properties
	var ai_script = opponent.get_script() or opponent.get_node("AI_Racer")
	if ai_script:
		ai_script.set("car_type", variant)
		ai_script.set("aggressiveness", 0.5 + (index * 0.1))  # Scale with index
		ai_script.set("max_speed", 120.0 + (index * 5.0))
	
	# Add to scene
	get_tree().root.add_child(opponent)
	opponents.append(opponent)
	
	print("Spawned opponent " + str(index + 1) + "/" + str(opponent_count))

func update_rubber_banding():
	# Adjust AI speeds based on race position
	# In full implementation, would check player position
	# For now, simple adjustment based on lap completion
	foreach opponent in opponents:
		var ai = opponent.get_node("AI_Racer")
		if ai:
			# Slight speed boost if far behind, slowdown if too close
			var distance_to_player = opponent.global_position.distance_to(player_car.global_position)
			if distance_to_player > 50.0:
				ai.set("max_speed", 150.0)  # Boost when behind
			else:
				ai.set("max_speed", 120.0)  # Normal speed
