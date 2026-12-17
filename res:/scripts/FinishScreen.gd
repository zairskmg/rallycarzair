extends Control

# Finish Screen - displays race results for all 11 racers

@onready var results_table := $FinishPanel/ResultsTable
@onready var restart_btn := $FinishPanel/Buttons/RestartBtn
@onready var menu_btn := $FinishPanel/Buttons/MenuBtn

var race_results: Array = []  # Array of {name, lap_time, position}

func _ready():
	restart_btn.pressed.connect(_on_restart)
	menu_btn.pressed.connect(_on_main_menu)

func update_results(results: Array):
	# results is array of dicts: {"name": "Player", "time": 125.5, "position": 1}
	race_results = results
	
	# Clear existing table
	results_table.size = Vector2(360, results.size() * 32 + 20)
	
	# Add header
	var header = HContainerName.new()
	header.size = Vector2(360, 32)
	header.add_child(Label.new())
	
	# Position column
	var pos_label = Label.new()
	pos_label.text = "POS"
	pos_label.custom_font_size = 16
	pos_label.align = Label.ALIGN_CENTER
	header.get_child(0).add_child(pos_label)  # Simplified
	
	# Name column
	var name_label = Label.new()
	name_label.text = "DRIVER"
	name_label.custom_font_size = 16
	
	# Time column
	var time_label = Label.new()
	time_label.text = "TIME"
	time_label.custom_font_size = 16
	
	results_table.add_child(header)
	
	# Add result rows
	for i, result in race_results.enumerate():
		var row = HBoxContainer.new()
		row.size = Vector2(360, 32)
		
		var pos = Label.new()
		pos.text = str(i + 1)
		pos.custom_font_size = 16
		pos.align = Label.ALIGN_CENTER
		row.add_child(pos)
		
		var name = Label.new()
		name.text = result["name"]
		name.custom_font_size = 16
		row.add_child(name)
		
		var time = Label.new()
		time.text = format_time(result["time"])
		time.custom_font_size = 16
		row.add_child(time)
		
		results_table.add_child(row)
	
	restart_btn.disabled = false
	menu_btn.disabled = false

func format_time(seconds: float) -> String:
	var mins = int(seconds / 60)
	var secs = int(seconds) % 60
	return "%02d:%02d" % [mins, secs]

func _on_restart():
	get_tree().reload_current_scene()

func _on_main_menu():
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
