class_name AI_Racer
extends Node3D

@export var aggression: float = 0.65
@export var skill_level: float = 0.85
@export var preferred_lane_offset: float = 0.0

var car: RallyCar = null
var track_path: Path3D = null
var player_car: RallyCar = null

var ray_front: RayCast3D = null
var ray_left: RayCast3D = null
var ray_right: RayCast3D = null

var _path_length: float = 100.0
var _stuck_time: float = 0.0
var _reverse_timer: float = 0.0


func setup_ai(target_car: RallyCar, path: Path3D, player: RallyCar, bot_index: int) -> void:
	car = target_car
	track_path = path
	player_car = player

	if track_path != null and track_path.curve != null:
		_path_length = maxf(1.0, track_path.curve.get_baked_length())

	aggression = clampf(0.45 + float(bot_index % 5) * 0.12, 0.4, 0.98)
	skill_level = clampf(0.76 + float(bot_index) * 0.025, 0.75, 1.02)
	preferred_lane_offset = lerpf(-3.2, 3.2, float(bot_index % 4) / 3.0)

	_create_raycasts()


func _create_raycasts() -> void:
	if car == null:
		return

	ray_front = RayCast3D.new()
	ray_front.name = "AIRayFront"
	ray_front.position = Vector3(0.0, 0.65, 2.1)
	ray_front.target_position = Vector3(0.0, 0.0, 14.0)
	ray_front.enabled = true
	car.add_child(ray_front)

	ray_left = RayCast3D.new()
	ray_left.name = "AIRayLeft"
	ray_left.position = Vector3(0.85, 0.65, 1.8)
	ray_left.target_position = Vector3(4.2, 0.0, 10.5)
	ray_left.enabled = true
	car.add_child(ray_left)

	ray_right = RayCast3D.new()
	ray_right.name = "AIRayRight"
	ray_right.position = Vector3(-0.85, 0.65, 1.8)
	ray_right.target_position = Vector3(-4.2, 0.0, 10.5)
	ray_right.enabled = true
	car.add_child(ray_right)


func _physics_process(delta: float) -> void:
	if car == null or track_path == null or track_path.curve == null:
		return

	if car.race_finished or car.start_locked:
		car.throttle_input = 0.0
		car.brake_input = 1.0
		car.steer_input = 0.0
		car.handbrake_input = true
		return

	# Check if stuck
	if car.speed_kmh < 6.0 and _reverse_timer <= 0.0:
		_stuck_time += delta
		if _stuck_time > 2.4:
			_reverse_timer = 1.15
			_stuck_time = 0.0
	else:
		_stuck_time = 0.0

	if _reverse_timer > 0.0:
		_reverse_timer -= delta
		car.throttle_input = 0.0
		car.brake_input = 0.9
		car.steer_input = -signf(preferred_lane_offset) if absf(preferred_lane_offset) > 0.1 else 0.6
		car.handbrake_input = false
		return

	var curve: Curve3D = track_path.curve
	var local_car_pos: Vector3 = track_path.to_local(car.global_position)
	var current_offset: float = curve.get_closest_offset(local_car_pos)

	var is_loop: bool = true
	var parent_ctrl: Node = get_parent()
	if parent_ctrl != null and "is_loop_track" in parent_ctrl:
		is_loop = bool(parent_ctrl.get("is_loop_track"))

	var lookahead_dist: float = clampf(14.0 + car.speed_kmh * 0.22, 14.0, 42.0)
	var target_offset: float = fposmod(current_offset + lookahead_dist, _path_length) if is_loop else minf(current_offset + lookahead_dist, _path_length - 1.0)
	var far_offset: float = fposmod(current_offset + lookahead_dist * 1.85, _path_length) if is_loop else minf(current_offset + lookahead_dist * 1.85, _path_length - 0.5)

	var target_xform: Transform3D = curve.sample_baked_with_rotation(target_offset, true)
	var far_point_local: Vector3 = curve.sample_baked(far_offset, true)

	var max_lane: float = 3.2
	if parent_ctrl != null and parent_ctrl.has_method("get_road_half_width_at_offset"):
		var hw: float = float(parent_ctrl.call("get_road_half_width_at_offset", target_offset))
		max_lane = maxf(1.2, hw - 2.6)
	var clamped_lane: float = clampf(preferred_lane_offset, -max_lane, max_lane)
	var lane_vec: Vector3 = target_xform.basis.x * clamped_lane
	var world_target: Vector3 = track_path.to_global(target_xform.origin + lane_vec)
	var world_far: Vector3 = track_path.to_global(far_point_local)

	var to_target: Vector3 = (world_target - car.global_position)
	to_target.y = 0.0
	var dir_to_target: Vector3 = to_target.normalized()

	var car_fwd: Vector3 = car.global_transform.basis.z
	car_fwd.y = 0.0
	car_fwd = car_fwd.normalized()

	var car_right: Vector3 = car.global_transform.basis.x
	car_right.y = 0.0
	car_right = car_right.normalized()

	# Positive steer_input turns left; in RallyCar +X is left
	var lateral_dot: float = dir_to_target.dot(car_right)
	var raw_steer: float = clampf(lateral_dot * 2.2, -1.0, 1.0)

	# Obstacle avoidance via RayCast3D
	var avoid_steer: float = 0.0
	var obstacle_slowdown: float = 0.0

	if ray_front != null and ray_front.is_colliding():
		var collider: Object = ray_front.get_collider()
		if collider != car:
			obstacle_slowdown = 0.35
			var left_clear: bool = not (ray_left != null and ray_left.is_colliding())
			var right_clear: bool = not (ray_right != null and ray_right.is_colliding())
			if left_clear and not right_clear:
				avoid_steer = 0.65
			elif right_clear and not left_clear:
				avoid_steer = -0.65
			else:
				avoid_steer = 0.55 if preferred_lane_offset >= 0.0 else -0.55

	if ray_left != null and ray_left.is_colliding():
		avoid_steer -= 0.42
	if ray_right != null and ray_right.is_colliding():
		avoid_steer += 0.42

	car.steer_input = clampf(raw_steer + avoid_steer, -1.0, 1.0)

	# Corner sharpness estimation for braking before sharp turns
	var to_far: Vector3 = (world_far - world_target)
	to_far.y = 0.0
	var corner_angle: float = dir_to_target.angle_to(to_far.normalized())

	# Rubber-banding relative to player
	var rubber_mult: float = 1.0
	if player_car != null:
		var progress_diff: float = player_car.total_race_progress - car.total_race_progress
		if progress_diff > 0.08:
			rubber_mult = clampf(1.0 + progress_diff * 0.65, 1.0, 1.22)
		elif progress_diff < -0.08:
			rubber_mult = clampf(1.0 + progress_diff * 0.45, 0.84, 1.0)

	var desired_speed: float = car.top_speed_kmh * skill_level * rubber_mult
	if corner_angle > 0.38:
		desired_speed *= lerpf(0.82, 0.52, clampf((corner_angle - 0.38) / 0.85, 0.0, 1.0))

	if car.speed_kmh > desired_speed + 12.0:
		car.throttle_input = 0.0
		car.brake_input = clampf((car.speed_kmh - desired_speed) / 45.0, 0.25, 0.95)
		car.handbrake_input = corner_angle > 0.75 and aggression > 0.68 and car.speed_kmh > 65.0
		car.overtake_active = false
	else:
		car.throttle_input = clampf((1.0 - obstacle_slowdown) * rubber_mult, 0.45, 1.0)
		car.brake_input = 0.0
		car.handbrake_input = false
		if corner_angle < 0.22 and car.overtake_energy > 65.0 and aggression > 0.62:
			car.overtake_active = true
		elif corner_angle > 0.35 or car.overtake_energy < 18.0:
			car.overtake_active = false
