class_name TrackController
extends Node3D

@export var track_id: int = 0
@export var total_laps: int = 3
@export var ai_count: int = 10

var car_scene: PackedScene = preload("res://scenes/RallyCar.tscn")
var hud_scene: PackedScene = preload("res://scenes/RaceHUD.tscn")

var world_env: WorldEnvironment = null
var sun_light: DirectionalLight3D = null
var track_path: Path3D = null
var road_body: StaticBody3D = null
var hud: RaceHUD = null

var player_car: RallyCar = null
var all_cars: Array[RallyCar] = []
var checkpoints: Array[Vector3] = []
var path_baked_length: float = 100.0
var is_loop_track: bool = true
var race_time: float = 0.0
var is_race_finished: bool = false

enum SessionStage {
	QUALIFYING_COUNTDOWN = 0,
	QUALIFYING_RUN = 1,
	RACE_GRID_COUNTDOWN = 2,
	MAIN_RACE = 3,
	FINISHED = 4,
}

var session_stage: int = SessionStage.QUALIFYING_COUNTDOWN
var countdown_timer: float = 0.0
var _green_light_timer: float = 0.0
var _start_gantry_lamps: Array[MeshInstance3D] = []
var _lamp_off_mat: StandardMaterial3D = null
var _lamp_red_mat: StandardMaterial3D = null
var _lamp_green_mat: StandardMaterial3D = null

var _bot_names: Array[String] = [
	"С. Лёб (WRC)",
	"К. Макрей",
	"Т. Мякинен",
	"С. Ожье",
	"В. Рёрль",
	"К. Сайнс",
	"Ю. Канккунен",
	"М. Грёнхольм",
	"П. Сольберг",
	"О. Тянак",
]

var _bot_colors: Array[Color] = [
	Color(0.95, 0.22, 0.18),
	Color(0.15, 0.48, 0.95),
	Color(0.98, 0.76, 0.12),
	Color(0.18, 0.82, 0.36),
	Color(0.88, 0.38, 0.08),
	Color(0.65, 0.22, 0.88),
	Color(0.12, 0.82, 0.85),
	Color(0.92, 0.92, 0.94),
	Color(0.85, 0.16, 0.52),
	Color(0.45, 0.86, 0.18),
]


func _get_gm() -> Node:
	var tree: SceneTree = get_tree()
	if tree != null and tree.root != null:
		var gm: Node = tree.root.get_node_or_null("GameManager")
		if gm != null:
			return gm
	var s: Script = load("res://scripts/GameManager.gd") as Script
	return s.new()


func _ready() -> void:
	var gm: Node = _get_gm()
	gm.set("selected_track_index", track_id)
	gm.set("race_active", true)
	gm.set("race_finished", false)
	var track_data: Dictionary = gm.call("get_track_data", track_id)
	is_loop_track = bool(track_data.get("is_loop", track_id == 0))
	total_laps = int(track_data.get("laps", 2 if is_loop_track else 1))
	gm.set("total_laps", total_laps)

	world_env = get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env == null:
		world_env = WorldEnvironment.new()
		world_env.name = "WorldEnvironment"
		add_child(world_env)

	sun_light = get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if sun_light == null:
		sun_light = DirectionalLight3D.new()
		sun_light.name = "DirectionalLight3D"
		add_child(sun_light)

	var weather_data: Dictionary = gm.call("get_selected_weather_data")
	ProceduralMaterials.configure_world_environment(world_env, sun_light, weather_data)

	_build_terrain_and_road(weather_data)
	_build_checkpoints_and_props(weather_data)
	_spawn_racers()
	_setup_hud()
	_begin_qualifying_session()


func get_road_half_width_at_offset(offset: float) -> float:
	var norm: float = clampf(offset / maxf(1.0, path_baked_length), 0.0, 1.0)
	if track_id == 0:
		var wave: float = sin(norm * TAU * 4.0) * 0.5 + 0.5
		return lerpf(5.4, 12.2, wave)
	elif track_id == 1:
		var wave2: float = cos(norm * TAU * 4.5) * 0.5 + 0.5
		return lerpf(5.6, 14.0, wave2)
	elif track_id == 2:
		var wave3: float = sin(norm * TAU * 5.0 + 1.1) * 0.5 + 0.5
		return lerpf(5.2, 11.8, wave3)
	elif track_id == 3:
		var wave4: float = cos(norm * TAU * 4.0 + 0.6) * 0.5 + 0.5
		return lerpf(5.2, 12.4, wave4)
	else:
		var wave5: float = sin(norm * TAU * 3.5 + 0.4) * 0.5 + 0.5
		return lerpf(5.8, 13.6, wave5)


func _build_terrain_and_road(weather_data: Dictionary) -> void:
	var gm: Node = _get_gm()
	var track_data: Dictionary = gm.call("get_track_data", track_id)
	var wetness: float = float(weather_data.get("wetness", 0.0))

	var terrain_col: Color = track_data.get("terrain_color", Color(0.2, 0.35, 0.15))
	var road_col: Color = track_data.get("road_color", Color(0.35, 0.25, 0.16))

	var terrain_mat: StandardMaterial3D = ProceduralMaterials.create_terrain_material(
		terrain_col,
		terrain_col.darkened(0.32),
		101 + track_id * 37,
		0.035,
		0.88,
		wetness,
		0.08
	)

	var road_mat: StandardMaterial3D = ProceduralMaterials.create_terrain_material(
		road_col,
		road_col.darkened(0.28),
		202 + track_id * 53,
		0.06,
		0.78,
		wetness,
		0.16
	)

	# Ground StaticBody3D if not already built
	var ground_body: StaticBody3D = get_node_or_null("Ground") as StaticBody3D
	if ground_body == null:
		ground_body = StaticBody3D.new()
		ground_body.name = "Ground"
		add_child(ground_body)

		var col: CollisionShape3D = CollisionShape3D.new()
		var box_shape: BoxShape3D = BoxShape3D.new()
		box_shape.size = Vector3(3200.0, 2.0, 3200.0)
		col.shape = box_shape
		col.position = Vector3(0.0, -1.0, 0.0)
		ground_body.add_child(col)

		var g_mesh_inst: MeshInstance3D = MeshInstance3D.new()
		g_mesh_inst.name = "GroundMesh"
		var b_mesh: BoxMesh = BoxMesh.new()
		b_mesh.size = Vector3(3200.0, 2.0, 3200.0)
		g_mesh_inst.mesh = b_mesh
		g_mesh_inst.position = Vector3(0.0, -1.0, 0.0)
		g_mesh_inst.material_override = terrain_mat
		ground_body.add_child(g_mesh_inst)
	else:
		var existing_mesh: MeshInstance3D = ground_body.get_node_or_null("GroundMesh") as MeshInstance3D
		if existing_mesh != null:
			var b_mesh: BoxMesh = BoxMesh.new()
			b_mesh.size = Vector3(3200.0, 2.0, 3200.0)
			existing_mesh.mesh = b_mesh
			existing_mesh.material_override = terrain_mat
		var existing_col: CollisionShape3D = ground_body.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if existing_col != null:
			var b_shape: BoxShape3D = BoxShape3D.new()
			b_shape.size = Vector3(3200.0, 2.0, 3200.0)
			existing_col.shape = b_shape

	# Build Track Path3D
	track_path = get_node_or_null("TrackPath") as Path3D
	if track_path == null:
		track_path = Path3D.new()
		track_path.name = "TrackPath"
		add_child(track_path)

	var curve: Curve3D = Curve3D.new()
	curve.bake_interval = 2.0
	var pts: Array[Vector3] = _get_track_waypoints(track_id)
	var count: int = pts.size()
	for i: int in range(count):
		var curr_pt: Vector3 = pts[i]
		var prev_pt: Vector3 = pts[max(0, i - 1)] if not is_loop_track else pts[(i - 1 + count) % count]
		var next_pt: Vector3 = pts[min(count - 1, i + 1)] if not is_loop_track else pts[(i + 1) % count]
		var tangent: Vector3 = (next_pt - prev_pt) * 0.22
		curve.add_point(curr_pt, -tangent, tangent)

	if is_loop_track:
		var first_prev: Vector3 = pts[count - 1]
		var first_next: Vector3 = pts[1]
		var first_tan: Vector3 = (first_next - first_prev) * 0.22
		curve.add_point(pts[0], -first_tan, first_tan)

	track_path.curve = curve
	path_baked_length = curve.get_baked_length()

	# Build variable-width procedural road mesh + Trimesh collision
	_build_variable_width_road_mesh(road_mat, terrain_mat)


func _build_variable_width_road_mesh(road_mat: Material, shoulder_mat: Material) -> void:
	if road_body != null:
		road_body.queue_free()

	road_body = StaticBody3D.new()
	road_body.name = "ProceduralRoadBody"
	add_child(road_body)

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_ridge: SurfaceTool = SurfaceTool.new()
	st_ridge.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step_dist: float = 3.2
	var steps: int = max(8, int(path_baked_length / step_dist))
	var left_edge_pts: Array[Vector3] = []
	var right_edge_pts: Array[Vector3] = []
	var left_shoulder_pts: Array[Vector3] = []
	var right_shoulder_pts: Array[Vector3] = []
	var left_base_pts: Array[Vector3] = []
	var right_base_pts: Array[Vector3] = []
	var u_coords: Array[float] = []

	for i: int in range(steps + 1):
		var d: float = clampf((float(i) / float(steps)) * path_baked_length, 0.0, path_baked_length)
		var xf: Transform3D = track_path.curve.sample_baked_with_rotation(d, true)
		var center: Vector3 = track_path.to_global(xf.origin)
		var right_v: Vector3 = xf.basis.x
		right_v.y = 0.0
		if right_v.length_squared() < 0.001:
			right_v = Vector3.RIGHT
		else:
			right_v = right_v.normalized()

		var half_w: float = get_road_half_width_at_offset(d)
		var elev: float = maxf(0.0, center.y)
		# The higher the road climbs, the wider the hill/mountain ridge base underneath it
		var shoulder_w: float = half_w + 2.4 + elev * 0.45
		var base_w: float = half_w + 14.0 + elev * 2.35
		var shoulder_y: float = center.y - 0.32 - elev * 0.12

		left_edge_pts.append(Vector3(center.x, center.y + 0.35, center.z) - right_v * half_w)
		right_edge_pts.append(Vector3(center.x, center.y + 0.35, center.z) + right_v * half_w)
		left_shoulder_pts.append(Vector3(center.x, shoulder_y, center.z) - right_v * shoulder_w)
		right_shoulder_pts.append(Vector3(center.x, shoulder_y, center.z) + right_v * shoulder_w)
		left_base_pts.append(Vector3(center.x, -0.65, center.z) - right_v * base_w)
		right_base_pts.append(Vector3(center.x, -0.65, center.z) + right_v * base_w)
		u_coords.append(d * 0.08)

	for i: int in range(steps):
		var l0: Vector3 = left_edge_pts[i]
		var r0: Vector3 = right_edge_pts[i]
		var l1: Vector3 = left_edge_pts[i + 1]
		var r1: Vector3 = right_edge_pts[i + 1]
		var ls0: Vector3 = left_shoulder_pts[i]
		var rs0: Vector3 = right_shoulder_pts[i]
		var ls1: Vector3 = left_shoulder_pts[i + 1]
		var rs1: Vector3 = right_shoulder_pts[i + 1]
		var lb0: Vector3 = left_base_pts[i]
		var rb0: Vector3 = right_base_pts[i]
		var lb1: Vector3 = left_base_pts[i + 1]
		var rb1: Vector3 = right_base_pts[i + 1]
		var u0: float = u_coords[i]
		var u1: float = u_coords[i + 1]

		# Top road surface (CCW winding when viewed from above so normal points +Y UP)
		st.set_uv(Vector2(0.0, u0))
		st.add_vertex(l0)
		st.set_uv(Vector2(1.0, u1))
		st.add_vertex(r1)
		st.set_uv(Vector2(1.0, u0))
		st.add_vertex(r0)

		st.set_uv(Vector2(0.0, u0))
		st.add_vertex(l0)
		st.set_uv(Vector2(0.0, u1))
		st.add_vertex(l1)
		st.set_uv(Vector2(1.0, u1))
		st.add_vertex(r1)

		# Road shoulder / verge transition
		st.set_uv(Vector2(0.0, u0))
		st.add_vertex(ls0)
		st.set_uv(Vector2(1.0, u1))
		st.add_vertex(l1)
		st.set_uv(Vector2(1.0, u0))
		st.add_vertex(l0)

		st.set_uv(Vector2(0.0, u0))
		st.add_vertex(ls0)
		st.set_uv(Vector2(0.0, u1))
		st.add_vertex(ls1)
		st.set_uv(Vector2(1.0, u1))
		st.add_vertex(l1)

		st.set_uv(Vector2(0.0, u0))
		st.add_vertex(r0)
		st.set_uv(Vector2(1.0, u1))
		st.add_vertex(rs1)
		st.set_uv(Vector2(1.0, u0))
		st.add_vertex(rs0)

		st.set_uv(Vector2(0.0, u0))
		st.add_vertex(r0)
		st.set_uv(Vector2(0.0, u1))
		st.add_vertex(r1)
		st.set_uv(Vector2(1.0, u1))
		st.add_vertex(rs1)

		# Solid Hill / Mountain Embankment supporting the road down to the ground!
		# Left hill slope (from ground lb to shoulder ls)
		st_ridge.set_uv(Vector2(0.0, u0))
		st_ridge.add_vertex(lb0)
		st_ridge.set_uv(Vector2(1.0, u1))
		st_ridge.add_vertex(ls1)
		st_ridge.set_uv(Vector2(1.0, u0))
		st_ridge.add_vertex(ls0)

		st_ridge.set_uv(Vector2(0.0, u0))
		st_ridge.add_vertex(lb0)
		st_ridge.set_uv(Vector2(0.0, u1))
		st_ridge.add_vertex(lb1)
		st_ridge.set_uv(Vector2(1.0, u1))
		st_ridge.add_vertex(ls1)

		# Right hill slope (from shoulder rs down to ground rb)
		st_ridge.set_uv(Vector2(0.0, u0))
		st_ridge.add_vertex(rs0)
		st_ridge.set_uv(Vector2(1.0, u1))
		st_ridge.add_vertex(rb1)
		st_ridge.set_uv(Vector2(1.0, u0))
		st_ridge.add_vertex(rb0)

		st_ridge.set_uv(Vector2(0.0, u0))
		st_ridge.add_vertex(rs0)
		st_ridge.set_uv(Vector2(0.0, u1))
		st_ridge.add_vertex(rs1)
		st_ridge.set_uv(Vector2(1.0, u1))
		st_ridge.add_vertex(rb1)

		# Top cap under road between ls and rs so there is zero hollow gap underneath
		st_ridge.set_uv(Vector2(0.0, u0))
		st_ridge.add_vertex(ls0)
		st_ridge.set_uv(Vector2(1.0, u1))
		st_ridge.add_vertex(rs1)
		st_ridge.set_uv(Vector2(1.0, u0))
		st_ridge.add_vertex(rs0)

		st_ridge.set_uv(Vector2(0.0, u0))
		st_ridge.add_vertex(ls0)
		st_ridge.set_uv(Vector2(0.0, u1))
		st_ridge.add_vertex(ls1)
		st_ridge.set_uv(Vector2(1.0, u1))
		st_ridge.add_vertex(rs1)

	# Cap start and end of non-looping point-to-point hill embankments
	if not is_loop_track and steps > 1:
		st_ridge.add_vertex(left_base_pts[0])
		st_ridge.add_vertex(left_shoulder_pts[0])
		st_ridge.add_vertex(right_shoulder_pts[0])
		st_ridge.add_vertex(left_base_pts[0])
		st_ridge.add_vertex(right_shoulder_pts[0])
		st_ridge.add_vertex(right_base_pts[0])

		st_ridge.add_vertex(right_base_pts[steps])
		st_ridge.add_vertex(right_shoulder_pts[steps])
		st_ridge.add_vertex(left_shoulder_pts[steps])
		st_ridge.add_vertex(right_base_pts[steps])
		st_ridge.add_vertex(left_shoulder_pts[steps])
		st_ridge.add_vertex(left_base_pts[steps])

	st.generate_normals()
	var road_mesh: ArrayMesh = st.commit()

	st_ridge.generate_normals()
	var ridge_mesh: ArrayMesh = st_ridge.commit()

	var road_mesh_inst: MeshInstance3D = MeshInstance3D.new()
	road_mesh_inst.name = "RoadMeshInstance"
	road_mesh_inst.mesh = road_mesh
	road_mesh_inst.material_override = road_mat
	road_body.add_child(road_mesh_inst)

	var ridge_mesh_inst: MeshInstance3D = MeshInstance3D.new()
	ridge_mesh_inst.name = "RoadHillEmbankment"
	ridge_mesh_inst.mesh = ridge_mesh
	ridge_mesh_inst.material_override = shoulder_mat
	road_body.add_child(ridge_mesh_inst)

	# Double-sided trimesh collision on both road and hill embankment
	var col_shape: CollisionShape3D = CollisionShape3D.new()
	var concave: ConcavePolygonShape3D = road_mesh.create_trimesh_shape()
	concave.backface_collision = true
	col_shape.shape = concave
	road_body.add_child(col_shape)

	var ridge_col: CollisionShape3D = CollisionShape3D.new()
	var ridge_concave: ConcavePolygonShape3D = ridge_mesh.create_trimesh_shape()
	ridge_concave.backface_collision = true
	ridge_col.shape = ridge_concave
	road_body.add_child(ridge_col)

	# Build scenic 3D hills & mountain horizon around the track (strictly outside track clearance!)
	_build_surrounding_hills(shoulder_mat)


func _is_point_too_close_to_road(world_pt: Vector3, min_clearance: float) -> bool:
	if track_path == null or track_path.curve == null:
		return false
	var local_p: Vector3 = track_path.to_local(world_pt)
	var closest_off: float = track_path.curve.get_closest_offset(local_p)
	var closest_local: Vector3 = track_path.curve.sample_baked(closest_off, true)
	var closest_world: Vector3 = track_path.to_global(closest_local)
	var dist_2d: float = Vector2(world_pt.x - closest_world.x, world_pt.z - closest_world.z).length()
	var road_hw: float = get_road_half_width_at_offset(closest_off)
	var hill_foot: float = road_hw + 14.0 + maxf(0.0, closest_world.y) * 2.2
	return dist_2d < (hill_foot + min_clearance)


func _build_surrounding_hills(terrain_mat: Material) -> void:
	var hills_root: Node3D = Node3D.new()
	hills_root.name = "LandscapeHills"
	add_child(hills_root)

	var hill_count: int = 36
	for i: int in range(hill_count):
		var angle: float = (float(i) / float(hill_count)) * TAU
		var radius: float = 540.0 + float((i * 47) % 240)
		var hx: float = cos(angle) * radius + 120.0
		var hz: float = sin(angle) * radius + 420.0
		var h_height: float = 32.0 + float((i * 23) % 65)
		var h_width: float = 65.0 + float((i * 29) % 55)

		# Push any hill outward if it overlaps the road or its embankment
		var candidate_pos: Vector3 = Vector3(hx, 0.0, hz)
		var push_attempts: int = 0
		while _is_point_too_close_to_road(candidate_pos, h_width + 12.0) and push_attempts < 8:
			var dir_out: Vector2 = Vector2(candidate_pos.x - 100.0, candidate_pos.z - 400.0).normalized()
			if dir_out.length_squared() < 0.01:
				dir_out = Vector2.RIGHT
			candidate_pos.x += dir_out.x * 110.0
			candidate_pos.z += dir_out.y * 110.0
			push_attempts += 1

		if _is_point_too_close_to_road(candidate_pos, h_width + 6.0):
			continue

		var hill_mesh: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = h_width * 0.22
		cyl.bottom_radius = h_width
		cyl.height = h_height
		cyl.radial_segments = 18
		hill_mesh.mesh = cyl
		hill_mesh.material_override = terrain_mat
		hills_root.add_child(hill_mesh)
		hill_mesh.global_position = Vector3(candidate_pos.x, h_height * 0.42 - 2.0, candidate_pos.z)


func _get_track_waypoints(id: int) -> Array[Vector3]:
	if id == 1:
		# Track 2: Sandy Desert Point-to-Point Rally Sprint (~2x longer, ~1700m A -> B stage!)
		return [
			Vector3(0.0, 0.2, -60.0),
			Vector3(0.0, 0.4, 75.0),
			Vector3(65.0, 3.2, 210.0),
			Vector3(185.0, 6.0, 330.0),
			Vector3(290.0, 1.8, 460.0),
			Vector3(210.0, 0.8, 610.0),
			Vector3(85.0, 5.2, 745.0),
			Vector3(-60.0, 7.0, 880.0),
			Vector3(-155.0, 2.4, 1025.0),
			Vector3(-65.0, 1.0, 1180.0),
			Vector3(75.0, 4.2, 1320.0),
			Vector3(195.0, 2.0, 1465.0),
			Vector3(110.0, 0.8, 1610.0),
		]
	elif id == 2:
		# Track 3: Rocky Canyon Point-to-Point Mountain Hillclimb (~2x longer, ~1550m A -> B stage!)
		return [
			Vector3(0.0, 0.2, -55.0),
			Vector3(0.0, 0.8, 70.0),
			Vector3(-90.0, 4.5, 195.0),
			Vector3(-195.0, 8.8, 315.0),
			Vector3(-105.0, 13.0, 445.0),
			Vector3(45.0, 16.5, 550.0),
			Vector3(165.0, 21.0, 675.0),
			Vector3(65.0, 25.0, 815.0),
			Vector3(-80.0, 29.0, 945.0),
			Vector3(-25.0, 33.0, 1095.0),
			Vector3(115.0, 36.5, 1235.0),
			Vector3(45.0, 39.0, 1385.0),
		]
	elif id == 3:
		# Track 4: Snowy Alpine Pass Point-to-Point Stage (~1650m A -> B winter rally!)
		return [
			Vector3(0.0, 0.2, -50.0),
			Vector3(0.0, 0.6, 85.0),
			Vector3(95.0, 3.8, 210.0),
			Vector3(30.0, 7.5, 340.0),
			Vector3(-95.0, 11.2, 465.0),
			Vector3(-20.0, 14.5, 600.0),
			Vector3(110.0, 12.0, 735.0),
			Vector3(185.0, 8.2, 880.0),
			Vector3(70.0, 5.0, 1020.0),
			Vector3(-65.0, 8.8, 1160.0),
			Vector3(25.0, 12.5, 1310.0),
			Vector3(135.0, 9.0, 1460.0),
		]
	elif id == 4:
		# Track 5: Volcanic Highland Grand Circuit (~2x larger loop, 2 laps!)
		return [
			Vector3(0.0, 0.2, 0.0),
			Vector3(0.0, 0.6, 175.0),
			Vector3(110.0, 5.8, 330.0),
			Vector3(280.0, 9.5, 385.0),
			Vector3(430.0, 4.2, 265.0),
			Vector3(360.0, 1.5, 95.0),
			Vector3(445.0, 6.4, -85.0),
			Vector3(310.0, 3.0, -235.0),
			Vector3(145.0, 0.8, -195.0),
			Vector3(55.0, 2.5, -110.0),
		]
	else:
		# Track 1: Muddy Forest Crossover Rally Circuit (~2x larger loop, 2 laps!)
		return [
			Vector3(0.0, 0.2, 0.0),
			Vector3(0.0, 0.5, 170.0),
			Vector3(95.0, 4.5, 315.0),
			Vector3(265.0, 1.4, 365.0),
			Vector3(405.0, 6.2, 255.0),
			Vector3(315.0, 1.0, 105.0),
			Vector3(395.0, 4.0, -65.0),
			Vector3(255.0, 0.8, -195.0),
			Vector3(92.0, 2.4, -145.0),
		]


func _build_checkpoints_and_props(weather_data: Dictionary) -> void:
	checkpoints.clear()
	var props_root: Node3D = Node3D.new()
	props_root.name = "SceneryProps"
	add_child(props_root)

	var wetness: float = float(weather_data.get("wetness", 0.0))
	var rock_mat: StandardMaterial3D = ProceduralMaterials.create_terrain_material(
		Color(0.42, 0.40, 0.38),
		Color(0.24, 0.23, 0.22),
		881,
		0.08,
		0.85,
		wetness,
		0.25
	)
	var wood_mat: StandardMaterial3D = ProceduralMaterials.create_terrain_material(
		Color(0.42, 0.26, 0.14),
		Color(0.28, 0.16, 0.08),
		512,
		0.1,
		0.88,
		wetness,
		0.3
	)
	var foliage_mat: StandardMaterial3D = ProceduralMaterials.create_terrain_material(
		Color(0.88, 0.94, 0.98) if track_id == 3 else (Color(0.22, 0.58, 0.20) if track_id == 1 else Color(0.14, 0.42, 0.16)),
		Color(0.55, 0.68, 0.80) if track_id == 3 else Color(0.08, 0.25, 0.10),
		619 + track_id * 19,
		0.12,
		0.82,
		wetness,
		0.3
	)
	var barrier_mat: StandardMaterial3D = ProceduralMaterials.create_car_paint_material(Color(0.92, 0.22, 0.14), wetness)
	var sign_mat: StandardMaterial3D = ProceduralMaterials.create_emissive_material(Color(1.0, 0.78, 0.10), 1.8)
	var finish_banner_mat: StandardMaterial3D = ProceduralMaterials.create_emissive_material(Color(0.18, 0.92, 0.35), 2.2)

	# Create 14 checkpoints along the track (loop or point-to-point stage)
	var cp_count: int = 14
	for i: int in range(cp_count):
		var ratio: float = float(i) / float(cp_count) if is_loop_track else float(i) / float(cp_count - 1)
		var dist: float = clampf(ratio * path_baked_length, 0.0, path_baked_length - 1.0)
		var xform: Transform3D = track_path.curve.sample_baked_with_rotation(dist, true)
		var world_pt: Vector3 = track_path.to_global(xform.origin)
		checkpoints.append(world_pt)
		var road_hw: float = get_road_half_width_at_offset(dist)

		if i == 0:
			_create_start_arch(props_root, xform, barrier_mat, sign_mat, road_hw)
		elif not is_loop_track and i == cp_count - 1:
			_create_start_arch(props_root, xform, barrier_mat, finish_banner_mat, road_hw)
		else:
			var right_vec: Vector3 = xform.basis.x
			for side_sign: float in [-1.0, 1.0]:
				var post: MeshInstance3D = MeshInstance3D.new()
				var p_mesh: BoxMesh = BoxMesh.new()
				p_mesh.size = Vector3(0.4, 2.2, 1.4)
				post.mesh = p_mesh
				post.material_override = sign_mat if (i % 2 == 0) else barrier_mat
				props_root.add_child(post)
				post.global_position = world_pt + right_vec * (side_sign * (road_hw + 1.2)) + Vector3(0.0, 1.1, 0.0)

	# Place jump ramps on straightaways
	var ramp_offsets: Array[float] = [path_baked_length * 0.24, path_baked_length * 0.64]
	for r_off: float in ramp_offsets:
		var rx: Transform3D = track_path.curve.sample_baked_with_rotation(r_off, true)
		var ramp_w: float = get_road_half_width_at_offset(r_off) * 1.15
		var ramp_body: StaticBody3D = StaticBody3D.new()
		ramp_body.position = track_path.to_global(rx.origin) + Vector3(0.0, 0.28, 0.0)
		ramp_body.basis = rx.basis.rotated(rx.basis.x.normalized(), deg_to_rad(9.5))
		var r_col: CollisionShape3D = CollisionShape3D.new()
		var r_shape: BoxShape3D = BoxShape3D.new()
		r_shape.size = Vector3(ramp_w, 0.7, 5.5)
		r_col.shape = r_shape
		ramp_body.add_child(r_col)
		var r_mesh: MeshInstance3D = MeshInstance3D.new()
		var rb_mesh: BoxMesh = BoxMesh.new()
		rb_mesh.size = Vector3(ramp_w, 0.7, 5.5)
		r_mesh.mesh = rb_mesh
		r_mesh.material_override = wood_mat
		ramp_body.add_child(r_mesh)
		props_root.add_child(ramp_body)

	# Scatter realistic multi-tiered trees, branched cacti, or canyon rock formations (never intersecting road!)
	var prop_steps: int = 64
	for s: int in range(prop_steps):
		var d: float = (float(s) / float(prop_steps)) * path_baked_length
		var xf: Transform3D = track_path.curve.sample_baked_with_rotation(d, true)
		var center_world: Vector3 = track_path.to_global(xf.origin)
		var road_hw_here: float = get_road_half_width_at_offset(d)
		var elev_here: float = maxf(0.0, center_world.y)
		var min_prop_offset: float = road_hw_here + 8.5 + elev_here * 0.65

		for side: int in [-1, 1]:
			var lateral_dist: float = min_prop_offset + float((s * 7 + side * 3) % 20)
			var right_dir: Vector3 = xf.basis.x
			right_dir.y = 0.0
			right_dir = right_dir.normalized()
			var pos: Vector3 = center_world + right_dir * (float(side) * lateral_dist)

			# Double-check against any other nearby loop/switchback segment of the road
			var local_check: Vector3 = track_path.to_local(pos)
			var nearest_off: float = track_path.curve.get_closest_offset(local_check)
			var nearest_world: Vector3 = track_path.to_global(track_path.curve.sample_baked(nearest_off, true))
			var dist_to_any_road: float = Vector2(pos.x - nearest_world.x, pos.z - nearest_world.z).length()
			var req_clear: float = get_road_half_width_at_offset(nearest_off) + 7.5
			if dist_to_any_road < req_clear:
				continue

			# Place prop on the hill slope height if near an elevated embankment, or on ground
			var slope_t: float = clampf((dist_to_any_road - road_hw_here) / maxf(1.0, 14.0 + elev_here * 2.35), 0.0, 1.0)
			pos.y = lerpf(maxf(0.0, center_world.y - 0.5), 0.0, slope_t)

			if track_id == 0 or track_id == 3:
				_spawn_realistic_pine_tree(props_root, pos, wood_mat, foliage_mat, rock_mat, s + side)
			elif track_id == 1:
				_spawn_realistic_cactus_and_scrub(props_root, pos, foliage_mat, rock_mat, s + side)
			else:
				_spawn_realistic_canyon_formation(props_root, pos, rock_mat, foliage_mat, s + side)


func _spawn_realistic_pine_tree(
	parent: Node3D,
	pos: Vector3,
	wood_mat: Material,
	foliage_mat: Material,
	rock_mat: Material,
	seed_idx: int
) -> void:
	var scale_var: float = 0.85 + float(absi(seed_idx) % 5) * 0.14
	var trunk: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.22 * scale_var
	cyl.bottom_radius = 0.48 * scale_var
	cyl.height = 4.6 * scale_var
	trunk.mesh = cyl
	trunk.material_override = wood_mat
	parent.add_child(trunk)
	trunk.position = pos + Vector3(0.0, 2.3 * scale_var, 0.0)

	# 3 layered pine foliage cones for realistic forest silhouettes
	for tier: int in range(3):
		var crown: MeshInstance3D = MeshInstance3D.new()
		var cone: CylinderMesh = CylinderMesh.new()
		var tier_factor: float = 1.0 - float(tier) * 0.24
		cone.top_radius = 0.08
		cone.bottom_radius = 2.8 * scale_var * tier_factor
		cone.height = 3.6 * scale_var
		crown.mesh = cone
		crown.material_override = foliage_mat
		crown.position = Vector3(0.0, (1.8 + float(tier) * 1.95) * scale_var, 0.0)
		trunk.add_child(crown)

	if absi(seed_idx) % 3 == 0:
		var moss_rock: MeshInstance3D = MeshInstance3D.new()
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = 1.1 * scale_var
		sp.height = 1.4 * scale_var
		moss_rock.mesh = sp
		moss_rock.material_override = rock_mat
		moss_rock.position = Vector3(1.2, -1.8 * scale_var, 0.6)
		trunk.add_child(moss_rock)


func _spawn_realistic_cactus_and_scrub(
	parent: Node3D,
	pos: Vector3,
	foliage_mat: Material,
	rock_mat: Material,
	seed_idx: int
) -> void:
	var cactus: MeshInstance3D = MeshInstance3D.new()
	var c_cyl: CylinderMesh = CylinderMesh.new()
	c_cyl.top_radius = 0.36
	c_cyl.bottom_radius = 0.44
	c_cyl.height = 4.8
	cactus.mesh = c_cyl
	cactus.material_override = foliage_mat
	parent.add_child(cactus)
	cactus.position = pos + Vector3(0.0, 2.4, 0.0)

	# Branched saguaro arms
	for arm_side: float in [-1.0, 1.0]:
		var arm: MeshInstance3D = MeshInstance3D.new()
		var a_cyl: CylinderMesh = CylinderMesh.new()
		a_cyl.top_radius = 0.24
		a_cyl.bottom_radius = 0.28
		a_cyl.height = 2.1
		arm.mesh = a_cyl
		arm.material_override = foliage_mat
		arm.position = Vector3(arm_side * 0.65, 0.4 + arm_side * 0.25, 0.0)
		arm.rotation_degrees = Vector3(0.0, 0.0, -arm_side * 25.0)
		cactus.add_child(arm)

	if absi(seed_idx) % 2 == 0:
		var desert_rock: MeshInstance3D = MeshInstance3D.new()
		var r_box: BoxMesh = BoxMesh.new()
		r_box.size = Vector3(2.8, 1.6, 2.2)
		desert_rock.mesh = r_box
		desert_rock.material_override = rock_mat
		desert_rock.position = Vector3(1.8, -1.6, -0.8)
		cactus.add_child(desert_rock)


func _spawn_realistic_canyon_formation(
	parent: Node3D,
	pos: Vector3,
	rock_mat: Material,
	foliage_mat: Material,
	seed_idx: int
) -> void:
	var boulder: MeshInstance3D = MeshInstance3D.new()
	var b_box: BoxMesh = BoxMesh.new()
	var h: float = 6.0 + float(absi(seed_idx * 5) % 14)
	b_box.size = Vector3(5.2, h, 4.8)
	boulder.mesh = b_box
	boulder.material_override = rock_mat
	parent.add_child(boulder)
	boulder.position = pos + Vector3(0.0, h * 0.48, 0.0)
	boulder.rotation_degrees = Vector3(0.0, float(seed_idx * 23), 0.0)

	var ledge: MeshInstance3D = MeshInstance3D.new()
	var l_box: BoxMesh = BoxMesh.new()
	l_box.size = Vector3(6.8, 1.4, 5.6)
	ledge.mesh = l_box
	ledge.material_override = rock_mat
	ledge.position = Vector3(0.0, h * 0.22, 0.0)
	boulder.add_child(ledge)

	if absi(seed_idx) % 3 == 0:
		var shrub: MeshInstance3D = MeshInstance3D.new()
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = 1.2
		sp.height = 1.5
		shrub.mesh = sp
		shrub.material_override = foliage_mat
		shrub.position = Vector3(2.2, -h * 0.42, 1.5)
		boulder.add_child(shrub)


func _create_start_arch(
	parent: Node3D,
	xform: Transform3D,
	pillar_mat: Material,
	banner_mat: Material,
	road_hw: float = 9.0
) -> void:
	var arch_root: Node3D = Node3D.new()
	arch_root.name = "StartFinishArch"
	parent.add_child(arch_root)
	arch_root.global_transform = Transform3D(xform.basis, track_path.to_global(xform.origin))

	var span_half: float = maxf(8.5, road_hw + 0.8)
	var left_p: MeshInstance3D = MeshInstance3D.new()
	var p_mesh: BoxMesh = BoxMesh.new()
	p_mesh.size = Vector3(1.1, 7.5, 1.1)
	left_p.mesh = p_mesh
	left_p.material_override = pillar_mat
	left_p.position = Vector3(-span_half, 3.75, 0.0)
	arch_root.add_child(left_p)

	var right_p: MeshInstance3D = MeshInstance3D.new()
	right_p.mesh = p_mesh
	right_p.material_override = pillar_mat
	right_p.position = Vector3(span_half, 3.75, 0.0)
	arch_root.add_child(right_p)

	var top_beam: MeshInstance3D = MeshInstance3D.new()
	var b_mesh: BoxMesh = BoxMesh.new()
	b_mesh.size = Vector3(span_half * 2.0 + 1.6, 1.4, 1.3)
	top_beam.mesh = b_mesh
	top_beam.material_override = banner_mat
	top_beam.position = Vector3(0.0, 7.2, 0.0)
	arch_root.add_child(top_beam)

	# 5 3D Start Traffic Lights on the Start Gantry (only on the first arch)
	if _start_gantry_lamps.is_empty():
		_lamp_off_mat = ProceduralMaterials.create_car_paint_material(Color(0.14, 0.14, 0.16), 0.0)
		_lamp_red_mat = ProceduralMaterials.create_emissive_material(Color(1.0, 0.12, 0.10), 4.2)
		_lamp_green_mat = ProceduralMaterials.create_emissive_material(Color(0.14, 1.0, 0.28), 4.2)

		var pod_box: MeshInstance3D = MeshInstance3D.new()
		var pb_mesh: BoxMesh = BoxMesh.new()
		pb_mesh.size = Vector3(7.2, 1.1, 0.65)
		pod_box.mesh = pb_mesh
		pod_box.material_override = _lamp_off_mat
		pod_box.position = Vector3(0.0, 5.85, 0.5)
		arch_root.add_child(pod_box)

		var sphere_lamp: SphereMesh = SphereMesh.new()
		sphere_lamp.radius = 0.36
		sphere_lamp.height = 0.72
		for li: int in range(5):
			var lamp_m: MeshInstance3D = MeshInstance3D.new()
			lamp_m.mesh = sphere_lamp
			lamp_m.material_override = _lamp_off_mat
			lamp_m.position = Vector3(-2.6 + float(li) * 1.3, 5.85, 0.85)
			arch_root.add_child(lamp_m)
			_start_gantry_lamps.append(lamp_m)


func _spawn_racers() -> void:
	all_cars.clear()
	var gm: Node = _get_gm()

	# Check if a RallyCar node already exists in the scene
	var existing_player: RallyCar = get_node_or_null("RallyCar") as RallyCar
	if existing_player != null:
		player_car = existing_player
	else:
		player_car = car_scene.instantiate() as RallyCar
		player_car.name = "RallyCar"
		add_child(player_car)

	player_car.is_player = true
	player_car.racer_name = "Вы (Игрок)"
	player_car.car_preset_index = int(gm.get("selected_car_index"))
	player_car.track_path_ref = track_path
	_place_car_on_grid(player_car, 0)
	all_cars.append(player_car)

	# Spawn 10 AI opponents
	for i: int in range(ai_count):
		var bot_car: RallyCar = car_scene.instantiate() as RallyCar
		bot_car.name = "AI_Car_%d" % (i + 1)
		bot_car.is_player = false
		bot_car.racer_name = _bot_names[i % _bot_names.size()]
		bot_car.car_preset_index = i % 8
		bot_car.use_custom_color = true
		bot_car.custom_paint_color = _bot_colors[i % _bot_colors.size()]
		bot_car.track_path_ref = track_path
		add_child(bot_car)
		_place_car_on_grid(bot_car, i + 1)

		var ai_ctrl: AI_Racer = AI_Racer.new()
		ai_ctrl.name = "AI_Racer_%d" % (i + 1)
		add_child(ai_ctrl)
		ai_ctrl.setup_ai(bot_car, track_path, player_car, i)

		all_cars.append(bot_car)


func _place_car_on_grid(car: RallyCar, slot_index: int) -> void:
	var row: int = int(float(slot_index) / 2.0)
	var col: int = slot_index % 2
	var start_dist: float = 0.0
	if is_loop_track:
		start_dist = fposmod(path_baked_length - 6.0 - float(row) * 7.5, path_baked_length)
	else:
		start_dist = clampf(42.0 - float(row) * 6.8, 2.0, path_baked_length * 0.25)

	var xform: Transform3D = track_path.curve.sample_baked_with_rotation(start_dist, true)
	var lane_shift: float = -2.4 if col == 0 else 2.4
	var world_pos: Vector3 = track_path.to_global(xform.origin + xform.basis.x * lane_shift) + Vector3(0.0, 1.45, 0.0)

	var ahead_dist: float = clampf(start_dist + 8.0, 0.0, path_baked_length)
	var ahead_world: Vector3 = track_path.to_global(track_path.curve.sample_baked(ahead_dist, true) + xform.basis.x * lane_shift)
	var fwd_dir: Vector3 = (ahead_world - world_pos)
	fwd_dir.y = 0.0
	if fwd_dir.length_squared() < 0.01:
		fwd_dir = Vector3.BACK
	else:
		fwd_dir = fwd_dir.normalized()

	car.global_position = world_pos
	# In VehicleBody3D, +Z is forward, while look_at points -Z toward target
	car.look_at(world_pos - fwd_dir, Vector3.UP)


func _setup_hud() -> void:
	hud = get_node_or_null("RaceHUD") as RaceHUD
	if hud == null:
		hud = hud_scene.instantiate() as RaceHUD
		hud.name = "RaceHUD"
		add_child(hud)


func _begin_qualifying_session() -> void:
	session_stage = SessionStage.QUALIFYING_COUNTDOWN
	countdown_timer = 0.0
	race_time = 0.0
	_green_light_timer = 0.0
	for i: int in range(all_cars.size()):
		var c: RallyCar = all_cars[i]
		if c == null:
			continue
		c.current_lap = 1
		c.current_checkpoint = 0
		c.total_race_progress = 0.0
		c.race_finished = false
		c.qualifying_finished = false
		c.qualifying_time = 999.0
		c.overtake_energy = 100.0
		c.overtake_active = false
		c.start_locked = true
		c.linear_velocity = Vector3.ZERO
		c.angular_velocity = Vector3.ZERO
		_place_car_on_grid(c, i)
	_apply_start_lights_state(true, 0, false, "КВАЛИФИКАЦИЯ (1 КРУГ ЗА ПОЗИЦИЮ НА СТАРТЕ)")


func _begin_main_race_after_qualifying() -> void:
	# Sort all 11 cars by their 1-lap qualifying performance
	var qual_order: Array[RallyCar] = all_cars.duplicate()
	qual_order.sort_custom(func(a: RallyCar, b: RallyCar) -> bool:
		if a.qualifying_finished and b.qualifying_finished:
			return a.qualifying_time < b.qualifying_time
		if a.qualifying_finished != b.qualifying_finished:
			return a.qualifying_finished
		return a.total_race_progress > b.total_race_progress
	)

	var player_grid_pos: int = 1
	for idx: int in range(qual_order.size()):
		var c: RallyCar = qual_order[idx]
		if c == player_car:
			player_grid_pos = idx + 1
		c.current_lap = 1
		c.current_checkpoint = 0
		c.total_race_progress = 0.0
		c.race_finished = false
		c.overtake_energy = 100.0
		c.overtake_active = false
		c.start_locked = true
		c.linear_velocity = Vector3.ZERO
		c.angular_velocity = Vector3.ZERO
		_place_car_on_grid(c, idx)

	session_stage = SessionStage.RACE_GRID_COUNTDOWN
	countdown_timer = 0.0
	race_time = 0.0
	_green_light_timer = 0.0
	_apply_start_lights_state(
		true,
		0,
		false,
		"ИТОГ КВАЛИФИКАЦИИ: P%d! ПРИГОТОВЬТЕСЬ К СТАРТУ ГОНКИ" % player_grid_pos
	)


func _apply_start_lights_state(vis: bool, red_lit: int, green_lit: bool, msg: String) -> void:
	if hud != null:
		hud.update_start_lights(vis, red_lit, green_lit, msg)
	for i: int in range(_start_gantry_lamps.size()):
		var lamp: MeshInstance3D = _start_gantry_lamps[i]
		if lamp == null:
			continue
		if green_lit and _lamp_green_mat != null:
			lamp.material_override = _lamp_green_mat
		elif i < red_lit and _lamp_red_mat != null:
			lamp.material_override = _lamp_red_mat
		elif _lamp_off_mat != null:
			lamp.material_override = _lamp_off_mat


func _physics_process(delta: float) -> void:
	if session_stage == SessionStage.QUALIFYING_COUNTDOWN or session_stage == SessionStage.RACE_GRID_COUNTDOWN:
		countdown_timer += delta
		# 5 red lights illuminate one by one every 0.68s (total 3.4s), then GREEN GO!
		var step_time: float = 0.68
		var red_lit: int = clampi(int(countdown_timer / step_time) + 1, 1, 5)
		var title_prefix: String = "КВАЛИФИКАЦИЯ (1 КРУГ)" if session_stage == SessionStage.QUALIFYING_COUNTDOWN else "ОСНОВНАЯ ГОНКА"
		if countdown_timer < step_time * 5.0:
			_apply_start_lights_state(true, red_lit, false, "%s — СВЕТОФОР: %d / 5" % [title_prefix, red_lit])
		else:
			# Lights out / GREEN! Unlock all cars
			for c: RallyCar in all_cars:
				if c != null:
					c.start_locked = false
			_green_light_timer = 1.65
			if session_stage == SessionStage.QUALIFYING_COUNTDOWN:
				session_stage = SessionStage.QUALIFYING_RUN
				_apply_start_lights_state(true, 0, true, "СТАРТ КВАЛИФИКАЦИИ! ПОКАЖИТЕ ЛУЧШЕЕ ВРЕМЯ!")
			else:
				session_stage = SessionStage.MAIN_RACE
				_apply_start_lights_state(true, 0, true, "ЗЕЛЕНЫЙ СВЕТ — СТАРТ ГОНКИ!")
	else:
		if _green_light_timer > 0.0:
			_green_light_timer -= delta
			if _green_light_timer <= 0.0 and hud != null:
				hud.update_start_lights(false, 0, false, "")

		if not is_race_finished:
			race_time += delta

	_update_checkpoints_and_standings()


func _update_checkpoints_and_standings() -> void:
	var cp_total: int = checkpoints.size()
	if cp_total == 0:
		return

	var is_qual: bool = (session_stage == SessionStage.QUALIFYING_COUNTDOWN or session_stage == SessionStage.QUALIFYING_RUN)
	var target_laps: int = 1 if is_qual else total_laps

	for car: RallyCar in all_cars:
		if car == null or car.race_finished:
			continue

		var next_cp_idx: int = (car.current_checkpoint + 1) % cp_total if is_loop_track else mini(car.current_checkpoint + 1, cp_total - 1)
		var next_cp_pos: Vector3 = checkpoints[next_cp_idx]
		var dist_to_cp: float = Vector2(
			car.global_position.x - next_cp_pos.x,
			car.global_position.z - next_cp_pos.z
		).length()

		if dist_to_cp < 26.0:
			car.current_checkpoint = next_cp_idx
			if is_loop_track:
				if next_cp_idx == 0:
					car.current_lap += 1
					if car.current_lap > target_laps:
						if is_qual:
							car.qualifying_finished = true
							car.qualifying_time = race_time
							if car.is_player:
								_begin_main_race_after_qualifying()
								return
						else:
							car.race_finished = true
							car.finish_time = race_time
							if car.is_player:
								_on_player_finished()
			else:
				if next_cp_idx >= cp_total - 1:
					if is_qual:
						car.qualifying_finished = true
						car.qualifying_time = race_time
						if car.is_player:
							_begin_main_race_after_qualifying()
							return
					else:
						car.race_finished = true
						car.finish_time = race_time
						if car.is_player:
							_on_player_finished()

		var target_after_idx: int = (car.current_checkpoint + 1) % cp_total if is_loop_track else mini(car.current_checkpoint + 1, cp_total - 1)
		var dist_next: float = Vector2(
			car.global_position.x - checkpoints[target_after_idx].x,
			car.global_position.z - checkpoints[target_after_idx].z
		).length()
		var sub_cp: float = clampf(1.0 - (dist_next / 85.0), 0.0, 0.99)
		car.total_race_progress = float(car.current_lap - 1) + (float(car.current_checkpoint) + sub_cp) / float(cp_total)

	# Sort all 11 cars by progress / finish time
	var sorted_cars: Array[RallyCar] = all_cars.duplicate()
	sorted_cars.sort_custom(func(a: RallyCar, b: RallyCar) -> bool:
		if a.race_finished and b.race_finished:
			return a.finish_time < b.finish_time
		if a.race_finished != b.race_finished:
			return a.race_finished
		return a.total_race_progress > b.total_race_progress
	)

	var player_rank: int = 1
	for idx: int in range(sorted_cars.size()):
		if sorted_cars[idx] == player_car:
			player_rank = idx + 1
			break

	if hud != null and player_car != null:
		var turn_hint: String = _compute_turn_hint(player_car)
		hud.update_hud(player_car, player_rank, all_cars.size(), total_laps, race_time, turn_hint, is_qual)


func _compute_turn_hint(car: RallyCar) -> String:
	if track_path == null or track_path.curve == null:
		return "ПРЯМО ↑"
	var local_p: Vector3 = track_path.to_local(car.global_position)
	var cur_off: float = track_path.curve.get_closest_offset(local_p)
	var p1: Vector3 = track_path.to_global(track_path.curve.sample_baked(fposmod(cur_off + 18.0, path_baked_length), true))
	var p2: Vector3 = track_path.to_global(track_path.curve.sample_baked(fposmod(cur_off + 48.0, path_baked_length), true))

	var d1: Vector2 = Vector2(p1.x - car.global_position.x, p1.z - car.global_position.z).normalized()
	var d2: Vector2 = Vector2(p2.x - p1.x, p2.z - p1.z).normalized()
	var cross_val: float = d1.cross(d2)

	if absf(cross_val) < 0.16:
		return "ПРЯМО ↑ (Полный газ)"
	elif cross_val > 0.42:
		return "КРУТОЙ ПРАВЫЙ ↱ (Тормоз/Дрифт!)"
	elif cross_val > 0.16:
		return "ПЛАВНЫЙ ПРАВЫЙ ↗"
	elif cross_val < -0.42:
		return "КРУТОЙ ЛЕВЫЙ ↰ (Тормоз/Дрифт!)"
	else:
		return "ПЛАВНЫЙ ЛЕВЫЙ ↖"


func _on_player_finished() -> void:
	is_race_finished = true
	var gm: Node = _get_gm()
	gm.set("race_finished", true)

	var sorted_cars: Array[RallyCar] = all_cars.duplicate()
	sorted_cars.sort_custom(func(a: RallyCar, b: RallyCar) -> bool:
		if a.race_finished and b.race_finished:
			return a.finish_time < b.finish_time
		if a.race_finished != b.race_finished:
			return a.race_finished
		return a.total_race_progress > b.total_race_progress
	)

	var results: Array[Dictionary] = []
	for i: int in range(sorted_cars.size()):
		var c: RallyCar = sorted_cars[i]
		var c_data: Dictionary = gm.call("get_car_data", c.car_preset_index)
		var est_time: float = c.finish_time if c.race_finished else (race_time + float(i) * 2.35)
		results.append({
			"name": c.racer_name,
			"car_name": String(c_data.get("name", "Ралли")),
			"finish_time": est_time,
			"is_player": c.is_player,
		})

	if hud != null:
		hud.show_finish_results(results)
