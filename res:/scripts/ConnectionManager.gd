extends Node

# Connection Manager - connects all the major systems together
# Called when race starts from Main Menu

func _ready():
	# Connect GameManager to HUD
	var hud = get_node("/root/HUD")
	var gm = get_node("/root/GameManager")
	
	if hud and gm:
		# Subscribe HUD to GameManager signals
		gm.car_selected.connect(hud._on_car_selected if has_method("_on_car_selected") else {})
		gm.track_selected.connect(hud._on_track_selected if has_method("_on_track_selected") else {})
		gm.weather_selected.connect(hud._on_weather_selected if has_method("_on_weather_selected") else {})
		gm.race_started.connect(hud._on_race_started if has_method("_on_race_started") else {})
		gm.race_finished.connect(hud._on_race_finished if has_method("_on_race_finished") else {})
	
	# Connect Checkpoint system to Race Manager
	var cm = get_node("/root/RaceManager")
	var ck = get_node("/root/Checkpoints")
	
	if cm and ck:
		ck.checkpoint_entered.connect(cm._on_checkpoint_entered if has_method("_on_checkpoint_entered") else {})
	
	# Connect FinishScreen to Race Manager
	var fs = get_node("/root/FinishScreen")
	
	if fs:
		get_tree().call_group("race_ui", "race_finished", fs.update_results if has_method("update_results") else {"name": "Winner", "time": 0.0})
	
	print("All systems connected - race ready to start!")
