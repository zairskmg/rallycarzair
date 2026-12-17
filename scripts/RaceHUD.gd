class_name RaceHUD
extends CanvasLayer

@onready var pos_label: Label = $Margin/TopBar/PositionPanel/VBox/PositionValue
@onready var lap_label: Label = $Margin/TopBar/LapPanel/VBox/LapValue
@onready var progress_label: Label = $Margin/TopBar/LapPanel/VBox/ProgressValue
@onready var timer_label: Label = $Margin/TopBar/TimerPanel/VBox/TimerValue
@onready var speed_label: Label = $Margin/BottomRight/SpeedPanel/VBox/SpeedValue
@onready var gear_label: Label = $Margin/BottomRight/SpeedPanel/VBox/GearValue
@onready var surface_label: Label = $Margin/BottomRight/SpeedPanel/VBox/SurfaceValue
@onready var overtake_title: Label = $Margin/BottomRight/OvertakePanel/VBox/OvertakeTitle
@onready var overtake_bar: ProgressBar = $Margin/BottomRight/OvertakePanel/VBox/OvertakeBar
@onready var overtake_btn: Button = $Margin/BottomRight/OvertakePanel/VBox/OvertakeButton
@onready var start_lights_panel: PanelContainer = $StartLightsPanel
@onready var countdown_label: Label = $StartLightsPanel/VBox/CountdownLabel
@onready var lamps: Array[ColorRect] = [
	$StartLightsPanel/VBox/LightsHBox/Lamp1,
	$StartLightsPanel/VBox/LightsHBox/Lamp2,
	$StartLightsPanel/VBox/LightsHBox/Lamp3,
	$StartLightsPanel/VBox/LightsHBox/Lamp4,
	$StartLightsPanel/VBox/LightsHBox/Lamp5,
]
@onready var turn_hint_label: Label = $Margin/CenterTop/TurnBanner/TurnLabel
@onready var finish_overlay: Control = $FinishOverlay
@onready var results_list: VBoxContainer = $FinishOverlay/Panel/Margin/VBox/Scroll/ResultsVBox
@onready var restart_btn: Button = $FinishOverlay/Panel/Margin/VBox/ButtonsHBox/RestartButton
@onready var menu_btn: Button = $FinishOverlay/Panel/Margin/VBox/ButtonsHBox/MenuButton

var _player_ref: RallyCar = null


func _ready() -> void:
	if finish_overlay != null:
		finish_overlay.visible = false
	if restart_btn != null:
		restart_btn.pressed.connect(_on_restart_pressed)
	if menu_btn != null:
		menu_btn.pressed.connect(_on_menu_pressed)
	if overtake_btn != null:
		overtake_btn.pressed.connect(_on_overtake_button_pressed)


func _on_overtake_button_pressed() -> void:
	if _player_ref != null:
		_player_ref.toggle_overtake_mode()


func update_start_lights(visible_flag: bool, red_count: int, is_green: bool, banner_text: String) -> void:
	if start_lights_panel == null:
		return
	start_lights_panel.visible = visible_flag
	if not visible_flag:
		return

	if countdown_label != null:
		countdown_label.text = banner_text
		countdown_label.modulate = Color(0.28, 1.0, 0.42) if is_green else Color(1.0, 0.88, 0.24)

	for i: int in range(lamps.size()):
		var lamp: ColorRect = lamps[i]
		if lamp == null:
			continue
		if is_green:
			lamp.color = Color(0.14, 0.96, 0.28, 1.0)
		elif i < red_count:
			lamp.color = Color(0.96, 0.14, 0.12, 1.0)
		else:
			lamp.color = Color(0.18, 0.18, 0.20, 1.0)


func update_hud(
	player_car: RallyCar,
	position_rank: int,
	total_cars: int,
	total_laps: int,
	elapsed_time: float,
	turn_hint: String,
	is_qualifying: bool = false
) -> void:
	_player_ref = player_car
	if player_car == null:
		return

	if pos_label != null:
		pos_label.text = "%d / %d" % [position_rank, total_cars]
	if lap_label != null:
		if is_qualifying:
			lap_label.text = "КВАЛИФИКАЦИЯ (1 КРУГ)"
		elif total_laps <= 1:
			lap_label.text = "ГОНКА: СУ А→Б"
		else:
			lap_label.text = "КРУГ %d / %d" % [clampi(player_car.current_lap, 1, total_laps), total_laps]
	if progress_label != null:
		var denom: float = 1.0 if is_qualifying else float(max(1, total_laps))
		var pct: int = clampi(int((player_car.total_race_progress / denom) * 100.0), 0, 100)
		progress_label.text = "Прогресс: %d%% (R - респавн)" % pct
	if timer_label != null:
		timer_label.text = _format_time(elapsed_time)
	if speed_label != null:
		speed_label.text = "%03d км/ч" % int(roundf(player_car.speed_kmh))
	if gear_label != null:
		var gear_str: String = "R" if (player_car.brake_input > 0.2 and player_car.speed_kmh < 15.0 and player_car.throttle_input < 0.1) else str(player_car.current_gear)
		gear_label.text = "Передача: %s | %d RPM" % [gear_str, int(player_car.current_rpm)]
	if surface_label != null:
		if player_car.overtake_active:
			surface_label.text = "ОБГОН АКТИВЕН! (+ТЯГА)"
			surface_label.modulate = Color(0.32, 0.88, 1.0)
		elif player_car.is_drifting:
			surface_label.text = "ДРИФТ! (Занос)"
			surface_label.modulate = Color(1.0, 0.72, 0.15)
		elif player_car.is_offroad:
			surface_label.text = "БЕЗДОРОЖЬЕ (-скорость)"
			surface_label.modulate = Color(1.0, 0.35, 0.30)
		else:
			surface_label.text = "ТРАССА (Норма)"
			surface_label.modulate = Color(0.55, 0.96, 0.62)

	if overtake_bar != null:
		overtake_bar.value = player_car.overtake_energy
	if overtake_title != null:
		overtake_title.text = "ЗАРЯД ОБГОНА (ERS): %d%%" % int(roundf(player_car.overtake_energy))
	if overtake_btn != null:
		if player_car.overtake_active:
			overtake_btn.text = "ОБГОН ВКЛ! [SHIFT / E]"
			overtake_btn.modulate = Color(0.55, 1.0, 0.68)
		elif player_car.overtake_energy < 15.0:
			overtake_btn.text = "ЗАРЯДКА ERS... (%d%%)" % int(player_car.overtake_energy)
			overtake_btn.modulate = Color(0.75, 0.75, 0.75)
		else:
			overtake_btn.text = "РЕЖИМ ОБГОНА [SHIFT / E]"
			overtake_btn.modulate = Color.WHITE

	if turn_hint_label != null:
		turn_hint_label.text = turn_hint


func show_finish_results(standings: Array[Dictionary]) -> void:
	if finish_overlay == null or results_list == null:
		return

	finish_overlay.visible = true
	for child: Node in results_list.get_children():
		child.queue_free()

	for i: int in range(standings.size()):
		var entry: Dictionary = standings[i]
		var row: HBoxContainer = HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 30)

		var rank_lbl: Label = Label.new()
		rank_lbl.custom_minimum_size = Vector2(60, 0)
		rank_lbl.text = "#%d" % (i + 1)

		var name_lbl: Label = Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = String(entry.get("name", "Гонщик"))

		var car_lbl: Label = Label.new()
		car_lbl.custom_minimum_size = Vector2(210, 0)
		car_lbl.text = String(entry.get("car_name", "Ралли"))

		var time_lbl: Label = Label.new()
		time_lbl.custom_minimum_size = Vector2(120, 0)
		time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var t_val: float = float(entry.get("finish_time", 0.0))
		time_lbl.text = _format_time(t_val)

		if bool(entry.get("is_player", false)):
			var hi: Color = Color(1.0, 0.86, 0.24)
			rank_lbl.modulate = hi
			name_lbl.modulate = hi
			car_lbl.modulate = hi
			time_lbl.modulate = hi

		row.add_child(rank_lbl)
		row.add_child(name_lbl)
		row.add_child(car_lbl)
		row.add_child(time_lbl)
		results_list.add_child(row)


func _format_time(seconds: float) -> String:
	var total_ms: int = int(maxf(0.0, seconds) * 1000.0)
	var mins: int = int(float(total_ms) / 60000.0)
	var secs: int = int(float(total_ms % 60000) / 1000.0)
	var hundredths: int = int(float(total_ms % 1000) / 10.0)
	return "%02d:%02d.%02d" % [mins, secs, hundredths]


func _on_restart_pressed() -> void:
	var gm: Node = get_tree().root.get_node_or_null("GameManager")
	if gm != null:
		gm.call("restart_current_race")
	else:
		get_tree().reload_current_scene()


func _on_menu_pressed() -> void:
	var gm: Node = get_tree().root.get_node_or_null("GameManager")
	if gm != null:
		gm.call("return_to_main_menu")
	else:
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
