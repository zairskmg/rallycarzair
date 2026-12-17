class_name RallyCar
extends VehicleBody3D

@export var is_player: bool = true
@export var racer_name: String = "Игрок"
@export var car_preset_index: int = 0
@export var custom_paint_color: Color = Color(0.92, 0.18, 0.16)
@export var use_custom_color: bool = false

# Physics tuning parameters
var max_engine_force: float = 1950.0
var max_brake_force: float = 58.0
var max_steering_angle: float = 0.45
var steering_response: float = 4.2
var base_grip: float = 2.45
var drift_rear_grip: float = 1.20
var top_speed_kmh: float = 205.0
var surface_grip_modifier: float = 1.0
var offroad_drag_factor: float = 0.45

# Control inputs (written by player input or AI controller)
var throttle_input: float = 0.0
var brake_input: float = 0.0
var steer_input: float = 0.0
var handbrake_input: bool = false
var start_locked: bool = false

# Overtake Mode (Push-to-Pass ERS / Hybrid Boost)
var overtake_energy: float = 100.0
var overtake_active: bool = false
var overtake_requested: bool = false
var _prev_overtake_key: bool = false

# Telemetry and race state
var speed_kmh: float = 0.0
var current_gear: int = 1
var current_rpm: float = 950.0
var is_drifting: bool = false
var is_offroad: bool = false
var current_lap: int = 1
var current_checkpoint: int = 0
var total_race_progress: float = 0.0
var race_finished: bool = false
var finish_time: float = 0.0
var qualifying_finished: bool = false
var qualifying_time: float = 999.0
var track_path_ref: Path3D = null

# Nodes
@onready var body_mesh: MeshInstance3D = $BodyVisuals/ChassisMesh
@onready var cabin_mesh: MeshInstance3D = $BodyVisuals/CabinMesh
@onready var spoiler_mesh: MeshInstance3D = $BodyVisuals/SpoilerMesh
@onready var hood_scoop_mesh: MeshInstance3D = $BodyVisuals/HoodScoopMesh
@onready var wheel_fl: VehicleWheel3D = $WheelFL
@onready var wheel_fr: VehicleWheel3D = $WheelFR
@onready var wheel_rl: VehicleWheel3D = $WheelRL
@onready var wheel_rr: VehicleWheel3D = $WheelRR
@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var chase_camera: Camera3D = $SpringArm3D/Camera3D
@onready var dust_left: CPUParticles3D = $Particles/DustRL
@onready var dust_right: CPUParticles3D = $Particles/DustRR
@onready var drift_plume_left: CPUParticles3D = $Particles/DriftPlumeRL
@onready var drift_plume_right: CPUParticles3D = $Particles/DriftPlumeRR
@onready var rain_particles: CPUParticles3D = $SpringArm3D/Camera3D/RainParticles
@onready var engine_audio: AudioStreamPlayer3D = $EngineAudio
@onready var gravel_audio: AudioStreamPlayer3D = $GravelAudio

var _engine_playback: AudioStreamGeneratorPlayback = null
var _gravel_playback: AudioStreamGeneratorPlayback = null
var _engine_phase: float = 0.0
var _shake_time: float = 0.0
var _base_spring_pos: Vector3 = Vector3(0.0, 1.65, 0.0)
var _stuck_timer: float = 0.0
var _offtrack_timer: float = 0.0
var _dist_from_road_center: float = 0.0


func _get_gm() -> Node:
	var tree: SceneTree = get_tree()
	if tree != null and tree.root != null:
		var gm_node: Node = tree.root.get_node_or_null("GameManager")
		if gm_node != null:
			return gm_node
	var fallback: Script = load("res://scripts/GameManager.gd") as Script
	return fallback.new()


func _ready() -> void:
	add_to_group("racers")
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.35, 0.08)
	linear_damp = 0.08
	angular_damp = 2.65

	var gm: Node = _get_gm()
	if is_player:
		car_preset_index = int(gm.get("selected_car_index"))

	apply_car_configuration(car_preset_index)
	_setup_particles()
	_setup_audio()

	if chase_camera != null:
		chase_camera.current = is_player
	if rain_particles != null:
		var weather_data: Dictionary = gm.call("get_selected_weather_data")
		rain_particles.emitting = is_player and bool(weather_data.get("rain_enabled", false))


func apply_car_configuration(preset_idx: int) -> void:
	var gm: Node = _get_gm()
	var data: Dictionary = gm.call("get_car_data", preset_idx)
	var weather: Dictionary = gm.call("get_selected_weather_data")
	var track: Dictionary = gm.call("get_selected_track_data")

	var wetness: float = float(weather.get("wetness", 0.0))
	surface_grip_modifier = float(weather.get("grip_modifier", 1.0)) * float(track.get("surface_grip_mult", 1.0))
	offroad_drag_factor = float(track.get("offroad_drag", 0.45))

	mass = float(data.get("mass", 1200.0))
	var player_accel_boost: float = 1.12 if is_player else 1.0
	var player_speed_boost: float = 12.0 if is_player else 0.0
	max_engine_force = float(data.get("engine_power", 2620.0)) * player_accel_boost
	max_brake_force = float(data.get("brake_power", 66.0))
	max_steering_angle = float(data.get("max_steer", 0.44))
	steering_response = float(data.get("steer_speed", 4.2))
	base_grip = float(data.get("grip", 2.60)) * surface_grip_modifier
	drift_rear_grip = float(data.get("drift_grip", 1.68)) * surface_grip_modifier
	top_speed_kmh = float(data.get("top_speed_kmh", 242.0)) + player_speed_boost

	var paint_col: Color = custom_paint_color if use_custom_color else data.get("color", Color(0.08, 0.26, 0.82))
	var accent_col: Color = data.get("accent_color", Color(0.76, 0.96, 0.12))
	var secondary_col: Color = data.get("secondary_color", Color(0.98, 0.84, 0.10))
	var rim_col: Color = data.get("rim_color", Color(0.92, 0.76, 0.18))
	if use_custom_color:
		accent_col = Color(0.96, 0.96, 0.98)
		secondary_col = Color(0.95, 0.78, 0.12)

	var livery_mat: StandardMaterial3D = ProceduralMaterials.create_car_livery_material(
		paint_col,
		accent_col,
		secondary_col,
		preset_idx,
		wetness
	)
	var accent_mat: StandardMaterial3D = ProceduralMaterials.create_car_paint_material(accent_col, wetness)
	var carbon_mat: StandardMaterial3D = ProceduralMaterials.create_carbon_trim_material()
	var glass_mat: StandardMaterial3D = ProceduralMaterials.create_glass_material()
	var tire_mat: StandardMaterial3D = ProceduralMaterials.create_tire_material()
	var rim_mat: StandardMaterial3D = ProceduralMaterials.create_rim_material(rim_col)
	var red_flap_mat: StandardMaterial3D = ProceduralMaterials.create_car_paint_material(Color(0.88, 0.14, 0.12), wetness)

	var chassis_sz: Vector3 = data.get("chassis_size", Vector3(1.9, 0.6, 4.1))
	var cabin_sz: Vector3 = data.get("cabin_size", Vector3(1.58, 0.52, 2.0))
	var cabin_ofs: Vector3 = data.get("cabin_offset", Vector3(0.0, 0.50, -0.12))

	if body_mesh != null:
		var b_mesh: BoxMesh = BoxMesh.new()
		b_mesh.size = chassis_sz
		body_mesh.mesh = b_mesh
		body_mesh.material_override = livery_mat

	if cabin_mesh != null:
		var c_mesh: BoxMesh = BoxMesh.new()
		c_mesh.size = cabin_sz
		cabin_mesh.mesh = c_mesh
		cabin_mesh.position = cabin_ofs
		cabin_mesh.material_override = glass_mat

	if spoiler_mesh != null:
		spoiler_mesh.position = Vector3(0.0, chassis_sz.y * 0.55 + 0.22, -chassis_sz.z * 0.45)
		spoiler_mesh.material_override = accent_mat

	if hood_scoop_mesh != null:
		hood_scoop_mesh.position = Vector3(0.0, chassis_sz.y * 0.5 + 0.06, chassis_sz.z * 0.22)
		hood_scoop_mesh.material_override = carbon_mat

	_ensure_extra_rally_details(chassis_sz, cabin_sz, cabin_ofs, carbon_mat, red_flap_mat, accent_mat)

	var susp_stiff: float = float(data.get("suspension_stiffness", 42.0))
	var susp_travel: float = float(data.get("suspension_travel", 0.40))
	var w_scale: float = float(data.get("wheel_scale", 1.0))

	var wheels: Array[VehicleWheel3D] = [wheel_fl, wheel_fr, wheel_rl, wheel_rr]
	for w: VehicleWheel3D in wheels:
		if w == null:
			continue
		w.wheel_radius = 0.38 * w_scale
		w.wheel_rest_length = 0.22
		w.suspension_travel = susp_travel
		w.suspension_stiffness = susp_stiff
		w.suspension_max_force = mass * 16.0
		w.damping_compression = 2.4
		w.damping_relaxation = 3.2
		w.wheel_roll_influence = 0.08
		w.wheel_friction_slip = base_grip
		if w.get_child_count() > 0:
			var wm: MeshInstance3D = w.get_child(0) as MeshInstance3D
			if wm != null:
				wm.scale = Vector3(w_scale, w_scale, w_scale)
				wm.material_override = tire_mat
				_ensure_wheel_rim_hub(wm, rim_mat)


func _ensure_extra_rally_details(
	chassis_sz: Vector3,
	cabin_sz: Vector3,
	cabin_ofs: Vector3,
	carbon_mat: Material,
	flap_mat: Material,
	accent_mat: Material
) -> void:
	var visuals: Node3D = get_node_or_null("BodyVisuals") as Node3D
	if visuals == null:
		return

	var detail_root: Node3D = visuals.get_node_or_null("RallyKitDetails") as Node3D
	if detail_root == null:
		detail_root = Node3D.new()
		detail_root.name = "RallyKitDetails"
		visuals.add_child(detail_root)
	else:
		for ch: Node in detail_root.get_children():
			ch.queue_free()

	# Roof painted cap above glass cabin + WRC roof air scoop
	var roof_cap: MeshInstance3D = MeshInstance3D.new()
	var rc_mesh: BoxMesh = BoxMesh.new()
	rc_mesh.size = Vector3(cabin_sz.x * 0.94, 0.08, cabin_sz.z * 0.88)
	roof_cap.mesh = rc_mesh
	roof_cap.position = cabin_ofs + Vector3(0.0, cabin_sz.y * 0.5 + 0.03, 0.0)
	roof_cap.material_override = accent_mat
	detail_root.add_child(roof_cap)

	var roof_scoop: MeshInstance3D = MeshInstance3D.new()
	var rs_mesh: BoxMesh = BoxMesh.new()
	rs_mesh.size = Vector3(0.38, 0.11, 0.55)
	roof_scoop.mesh = rs_mesh
	roof_scoop.position = cabin_ofs + Vector3(0.0, cabin_sz.y * 0.5 + 0.10, 0.25)
	roof_scoop.material_override = carbon_mat
	detail_root.add_child(roof_scoop)

	# Front splitter / bumper guard & intercooler grille
	var splitter: MeshInstance3D = MeshInstance3D.new()
	var sp_mesh: BoxMesh = BoxMesh.new()
	sp_mesh.size = Vector3(chassis_sz.x * 1.04, 0.12, 0.28)
	splitter.mesh = sp_mesh
	splitter.position = Vector3(0.0, -chassis_sz.y * 0.42, chassis_sz.z * 0.50)
	splitter.material_override = carbon_mat
	detail_root.add_child(splitter)

	# Rear diffuser
	var diffuser: MeshInstance3D = MeshInstance3D.new()
	diffuser.mesh = sp_mesh
	diffuser.position = Vector3(0.0, -chassis_sz.y * 0.42, -chassis_sz.z * 0.50)
	diffuser.material_override = carbon_mat
	detail_root.add_child(diffuser)

	# 4 Rally Mudflaps behind wheels
	var flap_mesh: BoxMesh = BoxMesh.new()
	flap_mesh.size = Vector3(0.36, 0.34, 0.04)
	var flap_positions: Array[Vector3] = [
		Vector3(chassis_sz.x * 0.48, -0.22, 0.88),
		Vector3(-chassis_sz.x * 0.48, -0.22, 0.88),
		Vector3(chassis_sz.x * 0.48, -0.22, -1.72),
		Vector3(-chassis_sz.x * 0.48, -0.22, -1.72),
	]
	for fp: Vector3 in flap_positions:
		var flap: MeshInstance3D = MeshInstance3D.new()
		flap.mesh = flap_mesh
		flap.position = fp
		flap.material_override = flap_mat
		detail_root.add_child(flap)


func _ensure_wheel_rim_hub(wheel_mesh: MeshInstance3D, rim_mat: Material) -> void:
	var hub: MeshInstance3D = wheel_mesh.get_node_or_null("RimHub") as MeshInstance3D
	if hub == null:
		hub = MeshInstance3D.new()
		hub.name = "RimHub"
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.25
		cyl.bottom_radius = 0.25
		cyl.height = 0.34
		cyl.radial_segments = 16
		hub.mesh = cyl
		wheel_mesh.add_child(hub)
	hub.material_override = rim_mat


func _setup_particles() -> void:
	var gm: Node = _get_gm()
	var weather: Dictionary = gm.call("get_selected_weather_data")
	var track: Dictionary = gm.call("get_selected_track_data")
	var is_rain: bool = bool(weather.get("rain_enabled", false))
	var surface: String = String(track.get("surface_type", "mud"))

	# Warm beige/tan rally dust cloud color like the Wikipedia WRC photo
	var particle_col: Color = Color(0.84, 0.76, 0.60, 0.62)
	if is_rain:
		particle_col = Color(0.78, 0.86, 0.95, 0.55)
	elif surface == "sand":
		particle_col = Color(0.92, 0.82, 0.62, 0.68)
	elif surface == "gravel":
		particle_col = Color(0.86, 0.80, 0.68, 0.65)

	var p_mat: StandardMaterial3D = StandardMaterial3D.new()
	p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p_mat.albedo_color = particle_col
	p_mat.roughness = 0.96
	p_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	p_mat.billboard_keep_scale = true

	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.26
	sphere.height = 0.52
	sphere.radial_segments = 12
	sphere.rings = 6
	sphere.material = p_mat

	for emitter: CPUParticles3D in [dust_left, dust_right]:
		if emitter == null:
			continue
		emitter.mesh = sphere
		emitter.local_coords = false
		emitter.emitting = false

	# Massive billowing drift dust cloud mesh & fade gradient
	var plume_mat: StandardMaterial3D = StandardMaterial3D.new()
	plume_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plume_mat.albedo_color = Color(particle_col.r, particle_col.g, particle_col.b, 0.52)
	plume_mat.roughness = 0.98
	plume_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	plume_mat.billboard_keep_scale = true

	var plume_sphere: SphereMesh = SphereMesh.new()
	plume_sphere.radius = 0.52
	plume_sphere.height = 1.04
	plume_sphere.radial_segments = 12
	plume_sphere.rings = 6
	plume_sphere.material = plume_mat

	var scale_curve: Curve = Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.45))
	scale_curve.add_point(Vector2(0.35, 1.45))
	scale_curve.add_point(Vector2(1.0, 2.85))

	for plume: CPUParticles3D in [drift_plume_left, drift_plume_right]:
		if plume == null:
			continue
		plume.mesh = plume_sphere
		plume.local_coords = false
		plume.scale_amount_curve = scale_curve
		plume.emitting = false


func _setup_audio() -> void:
	if not is_player:
		return
	if engine_audio != null:
		var gen: AudioStreamGenerator = AudioStreamGenerator.new()
		gen.mix_rate = 22050.0
		gen.buffer_length = 0.12
		engine_audio.stream = gen
		engine_audio.volume_db = -12.0
		engine_audio.play()
		_engine_playback = engine_audio.get_stream_playback() as AudioStreamGeneratorPlayback

	if gravel_audio != null:
		var g_gen: AudioStreamGenerator = AudioStreamGenerator.new()
		g_gen.mix_rate = 22050.0
		g_gen.buffer_length = 0.12
		gravel_audio.stream = g_gen
		gravel_audio.volume_db = -18.0
		gravel_audio.play()
		_gravel_playback = gravel_audio.get_stream_playback() as AudioStreamGeneratorPlayback


func _physics_process(delta: float) -> void:
	if is_player:
		_read_player_input()

	var forward_dir: Vector3 = global_transform.basis.z
	var forward_speed: float = linear_velocity.dot(forward_dir)
	speed_kmh = linear_velocity.length() * 3.6

	_update_gear_and_rpm()
	_check_surface_and_offroad()
	_apply_vehicle_forces(delta, forward_speed)
	_update_camera_and_fx(delta)

	if is_player:
		_fill_audio_buffers()

	# Automatic respawn if upside down, stuck against obstacle, fallen below road, or too far off-track
	if not race_finished:
		if global_position.y < -6.0 or _dist_from_road_center > 38.0:
			_recover_car()
		elif global_transform.basis.y.y < 0.35:
			_stuck_timer += delta
			if _stuck_timer > 1.5:
				_recover_car()
		elif speed_kmh < 4.5 and (throttle_input > 0.25 or brake_input > 0.25):
			_stuck_timer += delta
			if _stuck_timer > 2.6:
				_recover_car()
		elif is_offroad and speed_kmh < 10.0:
			_offtrack_timer += delta
			if _offtrack_timer > 3.2:
				_recover_car()
		else:
			_stuck_timer = maxf(0.0, _stuck_timer - delta * 2.0)
			_offtrack_timer = maxf(0.0, _offtrack_timer - delta * 2.0)


func _read_player_input() -> void:
	if race_finished:
		throttle_input = 0.0
		brake_input = 1.0
		steer_input = 0.0
		handbrake_input = true
		return

	var fwd: float = 0.0
	if Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W):
		fwd += 1.0
	var back: float = 0.0
	if Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S):
		back += 1.0

	var left: float = 0.0
	if Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A):
		left += 1.0
	var right: float = 0.0
	if Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D):
		right += 1.0

	throttle_input = fwd
	brake_input = back
	steer_input = left - right
	handbrake_input = Input.is_action_pressed("ui_accept") or Input.is_physical_key_pressed(KEY_SPACE)

	if Input.is_physical_key_pressed(KEY_R):
		_recover_car()

	var ot_key_down: bool = Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_E)
	if ot_key_down and not _prev_overtake_key:
		toggle_overtake_mode()
	_prev_overtake_key = ot_key_down


func toggle_overtake_mode() -> void:
	if start_locked or race_finished:
		return
	if overtake_active:
		overtake_active = false
		overtake_requested = false
	elif overtake_energy >= 15.0:
		overtake_active = true
		overtake_requested = true


func _apply_vehicle_forces(delta: float, forward_speed: float) -> void:
	if start_locked:
		engine_force = 0.0
		brake = max_brake_force * 2.0
		steering = 0.0
		linear_velocity = Vector3(0.0, minf(0.0, linear_velocity.y), 0.0)
		angular_velocity = Vector3.ZERO
		overtake_active = false
		return

	# Overtake Mode energy drain & recharge (lasts ~6.5 seconds of use, recharges in ~11 seconds)
	if overtake_active:
		if throttle_input > 0.05 and overtake_energy > 0.0:
			overtake_energy = maxf(0.0, overtake_energy - 15.4 * delta)
			if overtake_energy <= 0.1:
				overtake_active = false
				overtake_requested = false
		elif throttle_input <= 0.05:
			overtake_energy = minf(100.0, overtake_energy + 6.0 * delta)
	else:
		overtake_energy = minf(100.0, overtake_energy + 9.2 * delta)

	# Speed-sensitive steering
	var speed_factor: float = clampf(1.0 - (speed_kmh / 260.0) * 0.45, 0.45, 1.0)
	var target_steer: float = steer_input * max_steering_angle * speed_factor
	steering = move_toward(steering, target_steer, steering_response * delta)

	# Engine & reverse logic (with Overtake Mode boost)
	var overtake_power_mult: float = 1.34 if overtake_active else 1.0
	var effective_top_speed: float = top_speed_kmh + (32.0 if overtake_active else 0.0)
	var speed_limiter: float = clampf(1.0 - maxf(0.0, speed_kmh - effective_top_speed) / 25.0, 0.0, 1.0)
	var offroad_mult: float = 0.72 if is_offroad else 1.0

	if throttle_input > 0.05:
		if forward_speed < -2.5:
			engine_force = 0.0
			brake = max_brake_force
		else:
			engine_force = throttle_input * max_engine_force * overtake_power_mult * speed_limiter * offroad_mult
			brake = 0.0
	elif brake_input > 0.05:
		if forward_speed > 2.0:
			engine_force = 0.0
			brake = brake_input * max_brake_force
		else:
			engine_force = -brake_input * max_engine_force * 0.62
			brake = 0.0
	else:
		engine_force = 0.0
		brake = 4.0

	# Drift / Handbrake traction modulation (smooth, controllable drift without spinouts)
	var lateral_vel_signed: float = linear_velocity.dot(global_transform.basis.x)
	var lateral_vel: float = absf(lateral_vel_signed)
	var sharp_turn_slide: bool = absf(steer_input) > 0.36 and speed_kmh > 45.0
	is_drifting = (handbrake_input and speed_kmh > 22.0) or (lateral_vel > 2.8 and speed_kmh > 36.0) or sharp_turn_slide

	if wheel_fl != null and wheel_fr != null:
		var front_grip: float = base_grip * (0.88 if is_offroad else 1.0)
		wheel_fl.wheel_friction_slip = front_grip
		wheel_fr.wheel_friction_slip = front_grip

	if wheel_rl != null and wheel_rr != null:
		var rear_grip: float = base_grip * (0.85 if is_offroad else 1.0)
		if handbrake_input:
			rear_grip = maxf(1.38, drift_rear_grip * 0.85)
			wheel_rl.brake = max_brake_force * 0.85
			wheel_rr.brake = max_brake_force * 0.85
			# Controlled yaw assist capped so car doesn't over-rotate
			if absf(steer_input) > 0.1 and speed_kmh > 30.0 and absf(angular_velocity.y) < 1.35:
				apply_torque_impulse(Vector3(0.0, steer_input * mass * 5.2 * delta, 0.0))
		elif is_drifting:
			rear_grip = maxf(1.55, drift_rear_grip)
			wheel_rl.brake = 0.0
			wheel_rr.brake = 0.0
		else:
			wheel_rl.brake = 0.0
			wheel_rr.brake = 0.0

		wheel_rl.wheel_friction_slip = rear_grip
		wheel_rr.wheel_friction_slip = rear_grip

	# Drift stabilization: dampen excessive sideways slide and yaw rate so drift is easy to hold
	if is_drifting and speed_kmh > 25.0:
		var side_vec: Vector3 = global_transform.basis.x
		apply_central_force(-side_vec * lateral_vel_signed * mass * 2.4)
		if absf(angular_velocity.y) > 1.25:
			apply_torque_impulse(Vector3(0.0, -angular_velocity.y * mass * 4.5 * delta, 0.0))

	# Downforce for stability on jumps & high speed
	if speed_kmh > 35.0:
		apply_central_force(Vector3.DOWN * speed_kmh * 14.0)

	# Offroad speed loss
	if is_offroad and speed_kmh > 45.0:
		apply_central_force(-linear_velocity * offroad_drag_factor * 18.0)


func _check_surface_and_offroad() -> void:
	if track_path_ref != null and track_path_ref.curve != null:
		var local_pt: Vector3 = track_path_ref.to_local(global_position)
		var closest_off: float = track_path_ref.curve.get_closest_offset(local_pt)
		var closest: Vector3 = track_path_ref.curve.sample_baked(closest_off, true)
		_dist_from_road_center = Vector2(local_pt.x - closest.x, local_pt.z - closest.z).length()
		var road_hw: float = 8.5
		var parent_ctrl: Node = get_parent()
		if parent_ctrl != null and parent_ctrl.has_method("get_road_half_width_at_offset"):
			road_hw = float(parent_ctrl.call("get_road_half_width_at_offset", closest_off))
		is_offroad = _dist_from_road_center > (road_hw + 0.4)
	else:
		_dist_from_road_center = 0.0
		is_offroad = false


func _update_gear_and_rpm() -> void:
	if speed_kmh < 32.0:
		current_gear = 1
	elif speed_kmh < 68.0:
		current_gear = 2
	elif speed_kmh < 105.0:
		current_gear = 3
	elif speed_kmh < 145.0:
		current_gear = 4
	elif speed_kmh < 182.0:
		current_gear = 5
	else:
		current_gear = 6

	var gear_min: float = float(current_gear - 1) * 32.0
	var gear_span: float = 38.0
	var gear_ratio: float = clampf((speed_kmh - gear_min) / gear_span, 0.0, 1.0)
	current_rpm = lerpf(1100.0, 7200.0, clampf(gear_ratio * 0.75 + throttle_input * 0.35, 0.0, 1.0))


func _update_camera_and_fx(delta: float) -> void:
	var rear_grounded: bool = (wheel_rl != null and wheel_rl.is_in_contact()) or (wheel_rr != null and wheel_rr.is_in_contact())
	var should_emit: bool = rear_grounded and (speed_kmh > 15.0 and (throttle_input > 0.15 or is_drifting or is_offroad))
	var should_emit_drift_plume: bool = rear_grounded and (is_drifting or (is_offroad and speed_kmh > 40.0))

	if dust_left != null:
		dust_left.emitting = should_emit
	if dust_right != null:
		dust_right.emitting = should_emit
	if drift_plume_left != null:
		drift_plume_left.emitting = should_emit_drift_plume
	if drift_plume_right != null:
		drift_plume_right.emitting = should_emit_drift_plume

	if is_player and spring_arm != null and chase_camera != null:
		var speed_norm: float = clampf(speed_kmh / 200.0, 0.0, 1.0)
		var ot_cam_pull: float = 0.65 if overtake_active else 0.0
		var target_len: float = lerpf(5.4, 7.1, speed_norm) + throttle_input * 0.35 + ot_cam_pull
		spring_arm.spring_length = lerpf(spring_arm.spring_length, target_len, delta * 5.0)
		var ot_fov: float = 6.5 if overtake_active else 0.0
		chase_camera.fov = lerpf(chase_camera.fov, lerpf(68.0, 84.0, speed_norm) + ot_fov, delta * 5.0)

		_shake_time += delta * (12.0 + speed_norm * 28.0)
		var shake_amp: float = speed_norm * 0.035 + (0.045 if is_offroad else 0.0) + (0.03 if is_drifting else 0.0)
		spring_arm.position = _base_spring_pos + Vector3(
			sin(_shake_time * 1.7) * shake_amp,
			cos(_shake_time * 2.3) * shake_amp,
			0.0
		)


func _fill_audio_buffers() -> void:
	if _engine_playback != null:
		var frames: int = _engine_playback.get_frames_available()
		var freq: float = lerpf(58.0, 260.0, clampf((current_rpm - 900.0) / 6500.0, 0.0, 1.0))
		var inc: float = freq / 22050.0
		for _i: int in range(frames):
			_engine_phase = fmod(_engine_phase + inc, 1.0)
			var saw: float = (_engine_phase * 2.0 - 1.0) * 0.45
			var pulse: float = sin(_engine_phase * TAU * 2.0) * 0.35
			var sample: float = clampf((saw + pulse) * 0.35, -0.8, 0.8)
			_engine_playback.push_frame(Vector2(sample, sample))

	if _gravel_playback != null:
		var g_frames: int = _gravel_playback.get_frames_available()
		var slip_intensity: float = 0.0
		if is_drifting:
			slip_intensity = 0.65
		elif is_offroad and speed_kmh > 20.0:
			slip_intensity = 0.45
		elif speed_kmh > 30.0:
			slip_intensity = 0.14
		for _j: int in range(g_frames):
			var n: float = randf_range(-1.0, 1.0) * slip_intensity * 0.25
			_gravel_playback.push_frame(Vector2(n, n))


func _recover_car() -> void:
	_stuck_timer = 0.0
	_offtrack_timer = 0.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	if track_path_ref != null and track_path_ref.curve != null:
		var curve_len: float = track_path_ref.curve.get_baked_length()
		var local_pos: Vector3 = track_path_ref.to_local(global_position)
		var offset: float = clampf(track_path_ref.curve.get_closest_offset(local_pos), 0.0, maxf(1.0, curve_len - 6.0))
		var xform: Transform3D = track_path_ref.curve.sample_baked_with_rotation(offset, true)
		var world_pos: Vector3 = track_path_ref.to_global(xform.origin) + Vector3(0.0, 1.55, 0.0)
		var ahead_pt: Vector3 = track_path_ref.to_global(track_path_ref.curve.sample_baked(minf(offset + 6.0, curve_len), true))
		var fwd_vec: Vector3 = (ahead_pt - world_pos)
		fwd_vec.y = 0.0
		if fwd_vec.length_squared() < 0.01:
			fwd_vec = Vector3.BACK
		else:
			fwd_vec = fwd_vec.normalized()
		global_position = world_pos
		look_at(world_pos - fwd_vec, Vector3.UP)
	else:
		global_position += Vector3(0.0, 2.0, 0.0)
		rotation = Vector3(0.0, rotation.y, 0.0)
