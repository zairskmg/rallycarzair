class_name MainMenu
extends Node3D

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_light: DirectionalLight3D = $DirectionalLight3D
@onready var podium_pivot: Node3D = $PodiumPivot
@onready var podium_mesh: MeshInstance3D = $PodiumPivot/PodiumCylinder
@onready var preview_car_root: Node3D = $PodiumPivot/PreviewCar
@onready var preview_chassis: MeshInstance3D = $PodiumPivot/PreviewCar/Chassis
@onready var preview_cabin: MeshInstance3D = $PodiumPivot/PreviewCar/Cabin
@onready var preview_spoiler: MeshInstance3D = $PodiumPivot/PreviewCar/Spoiler
@onready var preview_scoop: MeshInstance3D = $PodiumPivot/PreviewCar/Scoop
@onready var preview_wheels: Array[MeshInstance3D] = [
	$PodiumPivot/PreviewCar/WheelFL,
	$PodiumPivot/PreviewCar/WheelFR,
	$PodiumPivot/PreviewCar/WheelRL,
	$PodiumPivot/PreviewCar/WheelRR,
]
@onready var menu_rain: CPUParticles3D = $RainParticles

# UI Controls
@onready var car_title_lbl: Label = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/CarNameLabel
@onready var car_sub_lbl: Label = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/CarSubtitleLabel
@onready var speed_bar: ProgressBar = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/StatsGrid/SpeedBar
@onready var handling_bar: ProgressBar = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/StatsGrid/HandlingBar
@onready var offroad_bar: ProgressBar = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/StatsGrid/OffroadBar
@onready var track_desc_lbl: Label = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/TrackDescLabel

@onready var btn_car_0: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/CarButtonsGrid/CarBtn0
@onready var btn_car_1: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/CarButtonsGrid/CarBtn1
@onready var btn_car_2: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/CarButtonsGrid/CarBtn2
@onready var btn_car_3: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/CarButtonsGrid/CarBtn3
@onready var btn_car_4: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/CarButtonsGrid/CarBtn4
@onready var btn_car_5: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/CarButtonsGrid/CarBtn5
@onready var btn_car_6: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/CarButtonsGrid/CarBtn6
@onready var btn_car_7: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/CarButtonsGrid/CarBtn7

@onready var btn_track_0: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/TrackButtonsHBox/TrackBtn0
@onready var btn_track_1: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/TrackButtonsHBox/TrackBtn1
@onready var btn_track_2: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/TrackButtonsHBox/TrackBtn2
@onready var btn_track_3: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/TrackButtonsHBox/TrackBtn3
@onready var btn_track_4: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/TrackButtonsHBox/TrackBtn4

@onready var btn_weather_0: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/WeatherButtonsGrid/WeatherBtn0
@onready var btn_weather_1: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/WeatherButtonsGrid/WeatherBtn1
@onready var btn_weather_2: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/WeatherButtonsGrid/WeatherBtn2
@onready var btn_weather_3: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/WeatherButtonsGrid/WeatherBtn3

@onready var start_race_btn: Button = $CanvasLayer/Margin/HBox/LeftPanel/Margin/VBox/StartRaceButton


func _get_gm() -> Node:
	var tree: SceneTree = get_tree()
	if tree != null and tree.root != null:
		var gm: Node = tree.root.get_node_or_null("GameManager")
		if gm != null:
			return gm
	var s: Script = load("res://scripts/GameManager.gd") as Script
	return s.new()


func _ready() -> void:
	btn_car_0.pressed.connect(func() -> void: _select_car(0))
	btn_car_1.pressed.connect(func() -> void: _select_car(1))
	btn_car_2.pressed.connect(func() -> void: _select_car(2))
	btn_car_3.pressed.connect(func() -> void: _select_car(3))
	btn_car_4.pressed.connect(func() -> void: _select_car(4))
	btn_car_5.pressed.connect(func() -> void: _select_car(5))
	btn_car_6.pressed.connect(func() -> void: _select_car(6))
	btn_car_7.pressed.connect(func() -> void: _select_car(7))

	btn_track_0.pressed.connect(func() -> void: _select_track(0))
	btn_track_1.pressed.connect(func() -> void: _select_track(1))
	btn_track_2.pressed.connect(func() -> void: _select_track(2))
	btn_track_3.pressed.connect(func() -> void: _select_track(3))
	btn_track_4.pressed.connect(func() -> void: _select_track(4))

	btn_weather_0.pressed.connect(func() -> void: _select_weather(0))
	btn_weather_1.pressed.connect(func() -> void: _select_weather(1))
	btn_weather_2.pressed.connect(func() -> void: _select_weather(2))
	btn_weather_3.pressed.connect(func() -> void: _select_weather(3))

	start_race_btn.pressed.connect(_on_start_race_pressed)

	var gm: Node = _get_gm()
	_select_car(int(gm.get("selected_car_index")))
	_select_track(int(gm.get("selected_track_index")))
	_select_weather(int(gm.get("selected_weather_index")))


func _process(delta: float) -> void:
	if podium_pivot != null:
		podium_pivot.rotate_y(delta * 0.65)


func _select_car(idx: int) -> void:
	var gm: Node = _get_gm()
	gm.set("selected_car_index", idx)
	_refresh_preview()


func _select_track(idx: int) -> void:
	var gm: Node = _get_gm()
	gm.set("selected_track_index", idx)
	_refresh_preview()


func _select_weather(idx: int) -> void:
	var gm: Node = _get_gm()
	gm.set("selected_weather_index", idx)
	_refresh_preview()


func _refresh_preview() -> void:
	var gm: Node = _get_gm()
	var car_data: Dictionary = gm.call("get_selected_car_data")
	var track_data: Dictionary = gm.call("get_selected_track_data")
	var weather_data: Dictionary = gm.call("get_selected_weather_data")

	var wetness: float = float(weather_data.get("wetness", 0.0))
	ProceduralMaterials.configure_world_environment(world_env, sun_light, weather_data)

	if menu_rain != null:
		menu_rain.emitting = bool(weather_data.get("rain_enabled", false))

	if podium_mesh != null:
		var road_col: Color = track_data.get("road_color", Color(0.35, 0.25, 0.16))
		var t_col: Color = track_data.get("terrain_color", Color(0.2, 0.35, 0.15))
		podium_mesh.material_override = ProceduralMaterials.create_terrain_material(
			road_col,
			t_col,
			404 + int(gm.get("selected_track_index")) * 29,
			0.08,
			0.75,
			wetness,
			0.25
		)

	var paint_col: Color = car_data.get("color", Color(0.08, 0.26, 0.82))
	var accent_col: Color = car_data.get("accent_color", Color(0.76, 0.96, 0.12))
	var secondary_col: Color = car_data.get("secondary_color", Color(0.98, 0.84, 0.10))
	var rim_col: Color = car_data.get("rim_color", Color(0.92, 0.76, 0.18))
	var car_idx: int = int(gm.get("selected_car_index"))

	var livery_mat: StandardMaterial3D = ProceduralMaterials.create_car_livery_material(
		paint_col,
		accent_col,
		secondary_col,
		car_idx,
		wetness
	)
	var accent_mat: StandardMaterial3D = ProceduralMaterials.create_car_paint_material(accent_col, wetness)
	var carbon_mat: StandardMaterial3D = ProceduralMaterials.create_carbon_trim_material()
	var glass_mat: StandardMaterial3D = ProceduralMaterials.create_glass_material()
	var tire_mat: StandardMaterial3D = ProceduralMaterials.create_tire_material()
	var rim_mat: StandardMaterial3D = ProceduralMaterials.create_rim_material(rim_col)
	var flap_mat: StandardMaterial3D = ProceduralMaterials.create_car_paint_material(Color(0.88, 0.14, 0.12), wetness)

	var ch_size: Vector3 = car_data.get("chassis_size", Vector3(1.9, 0.6, 4.1))
	var cb_size: Vector3 = car_data.get("cabin_size", Vector3(1.58, 0.52, 2.0))
	var cb_ofs: Vector3 = car_data.get("cabin_offset", Vector3(0.0, 0.5, -0.12))
	var w_scale: float = float(car_data.get("wheel_scale", 1.0))

	if preview_chassis != null:
		var bm: BoxMesh = BoxMesh.new()
		bm.size = ch_size
		preview_chassis.mesh = bm
		preview_chassis.material_override = livery_mat

	if preview_cabin != null:
		var cm: BoxMesh = BoxMesh.new()
		cm.size = cb_size
		preview_cabin.mesh = cm
		preview_cabin.position = Vector3(cb_ofs.x, 0.35 + cb_ofs.y, cb_ofs.z)
		preview_cabin.material_override = glass_mat

	if preview_spoiler != null:
		preview_spoiler.position = Vector3(0.0, 0.35 + ch_size.y * 0.55 + 0.18, -ch_size.z * 0.45)
		preview_spoiler.material_override = accent_mat

	if preview_scoop != null:
		preview_scoop.position = Vector3(0.0, 0.35 + ch_size.y * 0.5 + 0.06, ch_size.z * 0.22)
		preview_scoop.material_override = carbon_mat

	_update_preview_extra_kit(ch_size, cb_size, cb_ofs, carbon_mat, flap_mat, accent_mat)

	for wm: MeshInstance3D in preview_wheels:
		if wm != null:
			wm.scale = Vector3(w_scale, w_scale, w_scale)
			wm.material_override = tire_mat
			var hub: MeshInstance3D = wm.get_node_or_null("RimHub") as MeshInstance3D
			if hub == null:
				hub = MeshInstance3D.new()
				hub.name = "RimHub"
				var cyl: CylinderMesh = CylinderMesh.new()
				cyl.top_radius = 0.25
				cyl.bottom_radius = 0.25
				cyl.height = 0.34
				cyl.radial_segments = 16
				hub.mesh = cyl
				wm.add_child(hub)
			hub.material_override = rim_mat

	# Update UI labels and stat bars
	if car_title_lbl != null:
		car_title_lbl.text = String(car_data.get("name", "Ралли-Болид"))
	if car_sub_lbl != null:
		car_sub_lbl.text = "%s | Мощность: %d л.с. | Макс: %d км/ч" % [
			String(car_data.get("subtitle", "WRC")),
			int(float(car_data.get("engine_power", 1900.0)) * 0.18),
			int(float(car_data.get("top_speed_kmh", 200.0)))
		]
	if speed_bar != null:
		speed_bar.value = float(car_data.get("stat_speed", 85))
	if handling_bar != null:
		handling_bar.value = float(car_data.get("stat_handling", 85))
	if offroad_bar != null:
		offroad_bar.value = float(car_data.get("stat_offroad", 85))
	if track_desc_lbl != null:
		track_desc_lbl.text = "Трасса: %s — %s\nПогода: %s" % [
			String(track_data.get("name", "")),
			String(track_data.get("description", "")),
			String(weather_data.get("name", ""))
		]


func _update_preview_extra_kit(
	ch_size: Vector3,
	cb_size: Vector3,
	cb_ofs: Vector3,
	carbon_mat: Material,
	flap_mat: Material,
	accent_mat: Material
) -> void:
	if preview_car_root == null:
		return
	var kit: Node3D = preview_car_root.get_node_or_null("PreviewRallyKit") as Node3D
	if kit == null:
		kit = Node3D.new()
		kit.name = "PreviewRallyKit"
		preview_car_root.add_child(kit)
	else:
		for ch: Node in kit.get_children():
			ch.queue_free()

	var roof_cap: MeshInstance3D = MeshInstance3D.new()
	var rc_mesh: BoxMesh = BoxMesh.new()
	rc_mesh.size = Vector3(cb_size.x * 0.94, 0.08, cb_size.z * 0.88)
	roof_cap.mesh = rc_mesh
	roof_cap.position = Vector3(cb_ofs.x, 0.35 + cb_ofs.y + cb_size.y * 0.5 + 0.03, cb_ofs.z)
	roof_cap.material_override = accent_mat
	kit.add_child(roof_cap)

	var roof_scoop: MeshInstance3D = MeshInstance3D.new()
	var rs_mesh: BoxMesh = BoxMesh.new()
	rs_mesh.size = Vector3(0.38, 0.11, 0.55)
	roof_scoop.mesh = rs_mesh
	roof_scoop.position = Vector3(cb_ofs.x, 0.35 + cb_ofs.y + cb_size.y * 0.5 + 0.10, cb_ofs.z + 0.25)
	roof_scoop.material_override = carbon_mat
	kit.add_child(roof_scoop)

	var splitter: MeshInstance3D = MeshInstance3D.new()
	var sp_mesh: BoxMesh = BoxMesh.new()
	sp_mesh.size = Vector3(ch_size.x * 1.04, 0.12, 0.28)
	splitter.mesh = sp_mesh
	splitter.position = Vector3(0.0, 0.35 - ch_size.y * 0.42, ch_size.z * 0.50)
	splitter.material_override = carbon_mat
	kit.add_child(splitter)

	var flap_mesh: BoxMesh = BoxMesh.new()
	flap_mesh.size = Vector3(0.36, 0.34, 0.04)
	for fp: Vector3 in [
		Vector3(ch_size.x * 0.48, 0.14, 0.88),
		Vector3(-ch_size.x * 0.48, 0.14, 0.88),
		Vector3(ch_size.x * 0.48, 0.14, -1.72),
		Vector3(-ch_size.x * 0.48, 0.14, -1.72),
	]:
		var flap: MeshInstance3D = MeshInstance3D.new()
		flap.mesh = flap_mesh
		flap.position = fp
		flap.material_override = flap_mat
		kit.add_child(flap)


func _on_start_race_pressed() -> void:
	var gm: Node = _get_gm()
	gm.call("start_selected_race")
