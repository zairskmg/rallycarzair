extends Node

enum CarType {
	COMPACT_HATCHBACK = 0,
	CLASSIC_SEDAN = 1,
	OFFROAD_BUGGY = 2,
	TURBO_COUPE = 3,
	NORDIC_CROSS = 4,
	ITALIAN_LEGEND = 5,
	DAKAR_TRUCK = 6,
	HYPER_PROTO = 7,
}

enum TrackType {
	MUDDY_FOREST = 0,
	SANDY_DESERT = 1,
	ROCKY_CANYON = 2,
	SNOWY_ALPS = 3,
	VOLCANIC_HIGHLAND = 4,
}

enum WeatherType {
	SUNNY = 0,
	CLOUDY = 1,
	HEAVY_RAIN = 2,
	FOG = 3,
}

var selected_car_index: int = CarType.COMPACT_HATCHBACK
var selected_track_index: int = TrackType.MUDDY_FOREST
var selected_weather_index: int = WeatherType.SUNNY

var total_laps: int = 3
var race_active: bool = false
var race_finished: bool = false
var race_elapsed_time: float = 0.0

var car_presets: Array[Dictionary] = [
	{
		"id": CarType.COMPACT_HATCHBACK,
		"name": "Компактный Хэтчбек WRC",
		"subtitle": "Баланс: эталон в поворотах (+управление)",
		"color": Color(0.95, 0.96, 0.98),
		"accent_color": Color(0.08, 0.24, 0.68),
		"secondary_color": Color(0.92, 0.14, 0.16),
		"rim_color": Color(0.95, 0.96, 0.98),
		"chassis_size": Vector3(1.88, 0.62, 3.92),
		"cabin_size": Vector3(1.56, 0.54, 1.98),
		"cabin_offset": Vector3(0.0, 0.52, -0.15),
		"wheel_scale": 1.0,
		"engine_power": 2580.0,
		"brake_power": 68.0,
		"max_steer": 0.47,
		"steer_speed": 4.6,
		"grip": 2.68,
		"drift_grip": 1.74,
		"suspension_stiffness": 44.0,
		"suspension_travel": 0.38,
		"mass": 1180.0,
		"top_speed_kmh": 236.0,
		"stat_speed": 88,
		"stat_handling": 96,
		"stat_offroad": 90,
	},
	{
		"id": CarType.CLASSIC_SEDAN,
		"name": "Классический Седан WRX",
		"subtitle": "Баланс: универсал прямых и дуг",
		"color": Color(0.08, 0.26, 0.82),
		"accent_color": Color(0.76, 0.96, 0.12),
		"secondary_color": Color(0.98, 0.84, 0.10),
		"rim_color": Color(0.92, 0.76, 0.18),
		"chassis_size": Vector3(1.94, 0.60, 4.45),
		"cabin_size": Vector3(1.62, 0.52, 2.15),
		"cabin_offset": Vector3(0.0, 0.50, -0.10),
		"wheel_scale": 1.02,
		"engine_power": 2640.0,
		"brake_power": 67.0,
		"max_steer": 0.44,
		"steer_speed": 4.2,
		"grip": 2.58,
		"drift_grip": 1.68,
		"suspension_stiffness": 43.0,
		"suspension_travel": 0.38,
		"mass": 1200.0,
		"top_speed_kmh": 244.0,
		"stat_speed": 93,
		"stat_handling": 92,
		"stat_offroad": 89,
	},
	{
		"id": CarType.OFFROAD_BUGGY,
		"name": "Ралли-Багги Внедорожник",
		"subtitle": "Баланс: король кочек и бездорожья",
		"color": Color(0.96, 0.97, 0.96),
		"accent_color": Color(0.18, 0.76, 0.24),
		"secondary_color": Color(0.92, 0.18, 0.14),
		"rim_color": Color(0.22, 0.24, 0.26),
		"chassis_size": Vector3(2.10, 0.60, 4.08),
		"cabin_size": Vector3(1.48, 0.60, 1.88),
		"cabin_offset": Vector3(0.0, 0.54, -0.05),
		"wheel_scale": 1.22,
		"engine_power": 2610.0,
		"brake_power": 65.0,
		"max_steer": 0.45,
		"steer_speed": 4.3,
		"grip": 2.72,
		"drift_grip": 1.76,
		"suspension_stiffness": 48.0,
		"suspension_travel": 0.52,
		"mass": 1210.0,
		"top_speed_kmh": 238.0,
		"stat_speed": 89,
		"stat_handling": 91,
		"stat_offroad": 97,
	},
	{
		"id": CarType.TURBO_COUPE,
		"name": "Легенда Group B Купе",
		"subtitle": "Баланс: высокая макс. скорость на прямых",
		"color": Color(0.97, 0.97, 0.98),
		"accent_color": Color(0.95, 0.78, 0.10),
		"secondary_color": Color(0.88, 0.16, 0.14),
		"rim_color": Color(0.96, 0.96, 0.98),
		"chassis_size": Vector3(1.98, 0.58, 4.28),
		"cabin_size": Vector3(1.58, 0.48, 1.92),
		"cabin_offset": Vector3(0.0, 0.46, -0.12),
		"wheel_scale": 1.05,
		"engine_power": 2700.0,
		"brake_power": 66.0,
		"max_steer": 0.41,
		"steer_speed": 3.9,
		"grip": 2.48,
		"drift_grip": 1.62,
		"suspension_stiffness": 45.0,
		"suspension_travel": 0.36,
		"mass": 1190.0,
		"top_speed_kmh": 248.0,
		"stat_speed": 96,
		"stat_handling": 88,
		"stat_offroad": 89,
	},
	{
		"id": CarType.NORDIC_CROSS,
		"name": "Скандинавский Кросс-Хэтч",
		"subtitle": "Баланс: острый вход в шпильки и разгон",
		"color": Color(0.96, 0.96, 0.98),
		"accent_color": Color(0.90, 0.12, 0.14),
		"secondary_color": Color(0.10, 0.10, 0.12),
		"rim_color": Color(0.15, 0.16, 0.18),
		"chassis_size": Vector3(1.92, 0.61, 3.98),
		"cabin_size": Vector3(1.55, 0.52, 1.92),
		"cabin_offset": Vector3(0.0, 0.50, -0.14),
		"wheel_scale": 1.03,
		"engine_power": 2620.0,
		"brake_power": 68.0,
		"max_steer": 0.46,
		"steer_speed": 4.5,
		"grip": 2.65,
		"drift_grip": 1.72,
		"suspension_stiffness": 45.0,
		"suspension_travel": 0.40,
		"mass": 1185.0,
		"top_speed_kmh": 240.0,
		"stat_speed": 91,
		"stat_handling": 95,
		"stat_offroad": 91,
	},
	{
		"id": CarType.ITALIAN_LEGEND,
		"name": "Итальянский Интеграле",
		"subtitle": "Баланс: цепкий асфальт/гравий и стабильность",
		"color": Color(0.88, 0.14, 0.16),
		"accent_color": Color(0.96, 0.97, 0.98),
		"secondary_color": Color(0.12, 0.38, 0.85),
		"rim_color": Color(0.95, 0.95, 0.97),
		"chassis_size": Vector3(1.90, 0.60, 4.05),
		"cabin_size": Vector3(1.58, 0.53, 1.98),
		"cabin_offset": Vector3(0.0, 0.50, -0.10),
		"wheel_scale": 1.01,
		"engine_power": 2600.0,
		"brake_power": 67.0,
		"max_steer": 0.45,
		"steer_speed": 4.4,
		"grip": 2.64,
		"drift_grip": 1.70,
		"suspension_stiffness": 43.0,
		"suspension_travel": 0.38,
		"mass": 1195.0,
		"top_speed_kmh": 241.0,
		"stat_speed": 91,
		"stat_handling": 94,
		"stat_offroad": 90,
	},
	{
		"id": CarType.DAKAR_TRUCK,
		"name": "Тяжелый Рейд-Пикап T1+",
		"subtitle": "Баланс: мощная тяга на песке и камнях",
		"color": Color(0.14, 0.16, 0.20),
		"accent_color": Color(0.98, 0.48, 0.08),
		"secondary_color": Color(0.95, 0.82, 0.14),
		"rim_color": Color(0.88, 0.52, 0.12),
		"chassis_size": Vector3(2.18, 0.68, 4.60),
		"cabin_size": Vector3(1.72, 0.58, 2.05),
		"cabin_offset": Vector3(0.0, 0.58, 0.05),
		"wheel_scale": 1.26,
		"engine_power": 2740.0,
		"brake_power": 65.0,
		"max_steer": 0.42,
		"steer_speed": 4.0,
		"grip": 2.74,
		"drift_grip": 1.78,
		"suspension_stiffness": 50.0,
		"suspension_travel": 0.54,
		"mass": 1260.0,
		"top_speed_kmh": 239.0,
		"stat_speed": 90,
		"stat_handling": 89,
		"stat_offroad": 98,
	},
	{
		"id": CarType.HYPER_PROTO,
		"name": "Пайкс-Пик Прототип V6",
		"subtitle": "Баланс: максимальная скорость на прямых",
		"color": Color(0.12, 0.52, 0.92),
		"accent_color": Color(0.98, 0.86, 0.12),
		"secondary_color": Color(0.96, 0.96, 0.98),
		"rim_color": Color(0.95, 0.82, 0.20),
		"chassis_size": Vector3(2.04, 0.52, 4.48),
		"cabin_size": Vector3(1.50, 0.44, 1.85),
		"cabin_offset": Vector3(0.0, 0.44, -0.08),
		"wheel_scale": 1.06,
		"engine_power": 2720.0,
		"brake_power": 69.0,
		"max_steer": 0.41,
		"steer_speed": 4.0,
		"grip": 2.52,
		"drift_grip": 1.64,
		"suspension_stiffness": 46.0,
		"suspension_travel": 0.36,
		"mass": 1175.0,
		"top_speed_kmh": 249.0,
		"stat_speed": 97,
		"stat_handling": 89,
		"stat_offroad": 88,
	},
]

var track_presets: Array[Dictionary] = [
	{
		"id": TrackType.MUDDY_FOREST,
		"name": "Грязный Лес (Кросс-Кольцо)",
		"description": "Сложная лесная трасса (2 круга): чередование широких скоростных просек и узких мостов между густыми елями.",
		"scene_path": "res://scenes/Track_1.tscn",
		"surface_type": "mud",
		"is_loop": true,
		"laps": 2,
		"road_color": Color(0.32, 0.23, 0.15),
		"terrain_color": Color(0.18, 0.34, 0.14),
		"offroad_drag": 0.45,
		"surface_grip_mult": 0.92,
	},
	{
		"id": TrackType.SANDY_DESERT,
		"name": "Песчаная Пустыня (Ралли-Спринт А→Б)",
		"description": "Незамкнутый спецучасток от старта до финиша! Широкие песчаные плато сменяются узкими барханными коридорами.",
		"scene_path": "res://scenes/Track_2.tscn",
		"surface_type": "sand",
		"is_loop": false,
		"laps": 1,
		"road_color": Color(0.76, 0.62, 0.38),
		"terrain_color": Color(0.86, 0.72, 0.44),
		"offroad_drag": 0.52,
		"surface_grip_mult": 0.88,
	},
	{
		"id": TrackType.ROCKY_CANYON,
		"name": "Каменистый Каньон (Горный СУ А→Б)",
		"description": "Длинный горный серпантин от подножия к вершине хребта! Узкие карнизы над обрывом и широкие гравийные дуги.",
		"scene_path": "res://scenes/Track_3.tscn",
		"surface_type": "gravel",
		"is_loop": false,
		"laps": 1,
		"road_color": Color(0.46, 0.44, 0.42),
		"terrain_color": Color(0.56, 0.35, 0.23),
		"offroad_drag": 0.48,
		"surface_grip_mult": 0.95,
	},
	{
		"id": TrackType.SNOWY_ALPS,
		"name": "Снежные Альпы (Зимний СУ А→Б)",
		"description": "Протяженный ледово-снежный перевал Монте-Карло! Скользкие шпильки, заснеженные ели и скоростные прямые.",
		"scene_path": "res://scenes/Track_4.tscn",
		"surface_type": "snow",
		"is_loop": false,
		"laps": 1,
		"road_color": Color(0.78, 0.84, 0.92),
		"terrain_color": Color(0.92, 0.95, 0.99),
		"offroad_drag": 0.50,
		"surface_grip_mult": 0.86,
	},
	{
		"id": TrackType.VOLCANIC_HIGHLAND,
		"name": "Вулканическое Плато (Гранд-Кольцо)",
		"description": "Огромное скоростное кольцо по черному базальту и пеплу! Чередование широких плато и узких скальных ворот.",
		"scene_path": "res://scenes/Track_5.tscn",
		"surface_type": "gravel",
		"is_loop": true,
		"laps": 2,
		"road_color": Color(0.22, 0.22, 0.25),
		"terrain_color": Color(0.34, 0.26, 0.22),
		"offroad_drag": 0.46,
		"surface_grip_mult": 0.96,
	},
]

var weather_presets: Array[Dictionary] = [
	{
		"id": WeatherType.SUNNY,
		"name": "Солнечно (День)",
		"sky_top": Color(0.18, 0.45, 0.85),
		"sky_horizon": Color(0.65, 0.82, 0.96),
		"ground_color": Color(0.28, 0.25, 0.20),
		"light_energy": 1.35,
		"light_color": Color(1.0, 0.96, 0.88),
		"light_pitch": -48.0,
		"fog_enabled": true,
		"fog_density": 0.0012,
		"fog_color": Color(0.72, 0.84, 0.95),
		"rain_enabled": false,
		"wetness": 0.0,
		"grip_modifier": 1.0,
	},
	{
		"id": WeatherType.CLOUDY,
		"name": "Облачно (Вечер)",
		"sky_top": Color(0.32, 0.38, 0.48),
		"sky_horizon": Color(0.68, 0.58, 0.52),
		"ground_color": Color(0.22, 0.20, 0.18),
		"light_energy": 0.85,
		"light_color": Color(0.95, 0.82, 0.72),
		"light_pitch": -25.0,
		"fog_enabled": true,
		"fog_density": 0.0035,
		"fog_color": Color(0.62, 0.58, 0.55),
		"rain_enabled": false,
		"wetness": 0.15,
		"grip_modifier": 0.95,
	},
	{
		"id": WeatherType.HEAVY_RAIN,
		"name": "Сильный Дождь (Шторм)",
		"sky_top": Color(0.12, 0.16, 0.22),
		"sky_horizon": Color(0.26, 0.30, 0.36),
		"ground_color": Color(0.12, 0.13, 0.15),
		"light_energy": 0.52,
		"light_color": Color(0.76, 0.84, 0.95),
		"light_pitch": -55.0,
		"fog_enabled": true,
		"fog_density": 0.0085,
		"fog_color": Color(0.28, 0.33, 0.40),
		"rain_enabled": true,
		"wetness": 0.85,
		"grip_modifier": 0.80,
	},
	{
		"id": WeatherType.FOG,
		"name": "Густой Туман (Утро)",
		"sky_top": Color(0.52, 0.58, 0.62),
		"sky_horizon": Color(0.75, 0.78, 0.80),
		"ground_color": Color(0.35, 0.36, 0.38),
		"light_energy": 0.65,
		"light_color": Color(0.90, 0.94, 0.98),
		"light_pitch": -18.0,
		"fog_enabled": true,
		"fog_density": 0.018,
		"fog_color": Color(0.74, 0.78, 0.82),
		"rain_enabled": false,
		"wetness": 0.35,
		"grip_modifier": 0.90,
	},
]

var race_standings: Array[Dictionary] = []


func get_selected_car_data() -> Dictionary:
	var idx: int = clampi(selected_car_index, 0, car_presets.size() - 1)
	return car_presets[idx]


func get_car_data(index: int) -> Dictionary:
	var idx: int = clampi(index, 0, car_presets.size() - 1)
	return car_presets[idx]


func get_selected_track_data() -> Dictionary:
	var idx: int = clampi(selected_track_index, 0, track_presets.size() - 1)
	return track_presets[idx]


func get_track_data(index: int) -> Dictionary:
	var idx: int = clampi(index, 0, track_presets.size() - 1)
	return track_presets[idx]


func get_selected_weather_data() -> Dictionary:
	var idx: int = clampi(selected_weather_index, 0, weather_presets.size() - 1)
	return weather_presets[idx]


func start_selected_race() -> void:
	race_active = true
	race_finished = false
	race_elapsed_time = 0.0
	race_standings.clear()
	var track_data: Dictionary = get_selected_track_data()
	var scene_path: String = String(track_data.get("scene_path", "res://scenes/Track_1.tscn"))
	get_tree().change_scene_to_file(scene_path)


func return_to_main_menu() -> void:
	race_active = false
	race_finished = false
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func restart_current_race() -> void:
	race_active = true
	race_finished = false
	race_elapsed_time = 0.0
	get_tree().reload_current_scene()


func format_race_time(seconds: float) -> String:
	var total_ms: int = int(maxf(0.0, seconds) * 1000.0)
	var mins: int = int(float(total_ms) / 60000.0)
	var secs: int = int(float(total_ms % 60000) / 1000.0)
	var hundredths: int = int(float(total_ms % 1000) / 10.0)
	return "%02d:%02d.%02d" % [mins, secs, hundredths]
