class_name ProceduralMaterials
extends RefCounted

static var _livery_cache: Dictionary = {}


static func make_noise_texture(
	seed_val: int,
	freq: float,
	as_normal: bool = false,
	bump: float = 6.0,
	color_a: Color = Color.BLACK,
	color_b: Color = Color.WHITE
) -> NoiseTexture2D:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_val
	noise.frequency = freq
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4

	var tex: NoiseTexture2D = NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = noise
	tex.as_normal_map = as_normal
	tex.bump_strength = bump

	if not as_normal:
		var grad: Gradient = Gradient.new()
		grad.set_color(0, color_a)
		grad.set_color(1, color_b)
		tex.color_ramp = grad

	return tex


static func create_terrain_material(
	base_color: Color,
	secondary_color: Color,
	seed_val: int,
	freq: float = 0.04,
	roughness_base: float = 0.85,
	wetness: float = 0.0,
	triplanar_scale: float = 0.12
) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	var c1: Color = secondary_color.lerp(secondary_color.darkened(0.28), wetness * 0.65)
	var c2: Color = base_color.lerp(base_color.darkened(0.22), wetness * 0.65)
	var c3: Color = base_color.lightened(0.16).lerp(base_color, wetness * 0.65)

	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_val
	noise.frequency = freq
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 5
	noise.domain_warp_enabled = true
	noise.domain_warp_amplitude = 14.0

	var albedo_tex: NoiseTexture2D = NoiseTexture2D.new()
	albedo_tex.width = 512
	albedo_tex.height = 512
	albedo_tex.seamless = true
	albedo_tex.noise = noise
	var grad: Gradient = Gradient.new()
	grad.set_color(0, c1)
	grad.set_color(1, c3)
	grad.add_point(0.52, c2)
	albedo_tex.color_ramp = grad

	mat.albedo_texture = albedo_tex
	mat.normal_enabled = true
	mat.normal_scale = lerpf(1.65, 0.65, wetness)
	mat.normal_texture = make_noise_texture(seed_val + 17, freq * 2.1, true, 9.5)
	mat.roughness = clampf(lerpf(roughness_base, 0.16, wetness), 0.12, 0.98)
	mat.roughness_texture = make_noise_texture(seed_val + 31, freq * 1.4, false, 3.0, Color(0.32, 0.32, 0.32), Color(0.96, 0.96, 0.96))
	mat.metallic = lerpf(0.04, 0.34, wetness)
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(triplanar_scale, triplanar_scale, triplanar_scale)
	return mat


static func make_rally_livery_texture(
	primary_color: Color,
	accent_color: Color,
	secondary_color: Color,
	style_id: int = 0
) -> ImageTexture:
	var cache_key: String = "%s_%s_%s_%d" % [primary_color.to_html(), accent_color.to_html(), secondary_color.to_html(), style_id]
	if _livery_cache.has(cache_key):
		return _livery_cache[cache_key] as ImageTexture

	var w: int = 256
	var h: int = 256
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(primary_color)

	var mud_color: Color = Color(0.32, 0.25, 0.17, 1.0)
	var dark_trim: Color = Color(0.09, 0.10, 0.12, 1.0)
	var white_decal: Color = Color(0.97, 0.97, 0.98, 1.0)
	var red_badge: Color = Color(0.92, 0.16, 0.14, 1.0)

	for y: int in range(h):
		for x: int in range(w):
			var diag1: int = (x + y) % 128
			var diag2: int = (x - y + 512) % 128

			if style_id % 4 == 0:
				# Subaru / Red Bull WRC diagonal swoosh + neon lime/yellow accents
				if diag1 > 40 and diag1 < 64:
					img.set_pixel(x, y, accent_color)
				elif diag1 >= 64 and diag1 < 76:
					img.set_pixel(x, y, secondary_color)
			elif style_id % 4 == 1:
				# Martini / Lancia multi-stripe rally bands
				if (x > 92 and x < 110) or (x > 146 and x < 164):
					img.set_pixel(x, y, accent_color)
				elif x >= 110 and x <= 146:
					img.set_pixel(x, y, secondary_color)
			elif style_id % 4 == 2:
				# Audi Quattro / Dakar geometric tri-color blocks
				if diag2 > 28 and diag2 < 54:
					img.set_pixel(x, y, accent_color)
				elif diag2 >= 54 and diag2 < 74:
					img.set_pixel(x, y, secondary_color)
				elif diag2 >= 74 and diag2 < 82:
					img.set_pixel(x, y, dark_trim)
			else:
				# Castrol / Ford WRC aggressive stripes
				if (diag1 > 26 and diag1 < 46) or (diag2 > 26 and diag2 < 44):
					img.set_pixel(x, y, accent_color)
				elif diag1 >= 46 and diag1 < 56:
					img.set_pixel(x, y, secondary_color)

			# Lower rocker mud splatter & gravel weathering
			if y > 212:
				var hash_val: int = ((x * 37 + y * 17) ^ (x * 13)) % 100
				if y > 236 or hash_val < 45:
					img.set_pixel(x, y, mud_color.lerp(dark_trim, 0.35))

	# White rally door number plate ("WRC #5" / "#1")
	img.fill_rect(Rect2i(78, 86, 100, 74), white_decal)
	img.fill_rect(Rect2i(78, 86, 100, 16), red_badge)
	img.fill_rect(Rect2i(78, 86, 100, 3), dark_trim)
	img.fill_rect(Rect2i(78, 157, 100, 3), dark_trim)
	img.fill_rect(Rect2i(78, 86, 3, 74), dark_trim)
	img.fill_rect(Rect2i(175, 86, 3, 74), dark_trim)

	if style_id % 2 == 0:
		img.fill_rect(Rect2i(112, 108, 32, 7), dark_trim)
		img.fill_rect(Rect2i(112, 108, 8, 20), dark_trim)
		img.fill_rect(Rect2i(112, 124, 32, 7), dark_trim)
		img.fill_rect(Rect2i(136, 124, 8, 22), dark_trim)
		img.fill_rect(Rect2i(112, 140, 32, 7), dark_trim)
	else:
		img.fill_rect(Rect2i(124, 108, 10, 40), dark_trim)
		img.fill_rect(Rect2i(116, 112, 10, 7), dark_trim)
		img.fill_rect(Rect2i(114, 142, 28, 7), dark_trim)

	# Sponsor decal bars on fenders & hood
	img.fill_rect(Rect2i(18, 42, 48, 14), white_decal)
	img.fill_rect(Rect2i(22, 45, 40, 8), red_badge)
	img.fill_rect(Rect2i(190, 42, 48, 14), accent_color)
	img.fill_rect(Rect2i(18, 174, 54, 12), white_decal)
	img.fill_rect(Rect2i(184, 174, 54, 12), white_decal)
	img.fill_rect(Rect2i(0, 246, w, 10), dark_trim)

	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_livery_cache[cache_key] = tex
	return tex


static func create_car_livery_material(
	primary_color: Color,
	accent_color: Color,
	secondary_color: Color,
	style_id: int = 0,
	wetness: float = 0.0
) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.albedo_texture = make_rally_livery_texture(primary_color, accent_color, secondary_color, style_id)
	mat.metallic = 0.58
	mat.roughness = clampf(lerpf(0.20, 0.07, wetness), 0.05, 0.40)
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.92
	mat.clearcoat_roughness = 0.08
	mat.normal_enabled = true
	mat.normal_scale = 0.14
	mat.normal_texture = make_noise_texture(701 + style_id * 11, 0.10, true, 1.5)
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.42, 0.42, 0.42)
	return mat


static func create_carbon_trim_material() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.11, 0.12, 0.14)
	mat.metallic = 0.45
	mat.roughness = 0.38
	mat.normal_enabled = true
	mat.normal_scale = 0.45
	mat.normal_texture = make_noise_texture(808, 0.35, true, 3.0)
	return mat


static func create_car_paint_material(paint_color: Color, wetness: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = paint_color
	mat.metallic = 0.72
	mat.roughness = clampf(lerpf(0.22, 0.08, wetness), 0.06, 0.45)
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.85
	mat.clearcoat_roughness = 0.12
	mat.normal_enabled = true
	mat.normal_scale = 0.18
	mat.normal_texture = make_noise_texture(701, 0.12, true, 1.8)
	return mat


static func create_glass_material() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.12, 0.18, 1.0)
	mat.metallic = 0.85
	mat.roughness = 0.08
	return mat


static func create_tire_material() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.11, 0.11, 0.12)
	mat.roughness = 0.88
	mat.metallic = 0.05
	mat.normal_enabled = true
	mat.normal_scale = 0.9
	mat.normal_texture = make_noise_texture(911, 0.18, true, 5.0)
	return mat


static func create_rim_material(rim_color: Color = Color(0.85, 0.86, 0.88)) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = rim_color
	mat.metallic = 0.88
	mat.roughness = 0.24
	return mat


static func create_emissive_material(color: Color, energy: float = 2.5) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.2
	return mat


static func configure_world_environment(
	world_env: WorldEnvironment,
	sun_light: DirectionalLight3D,
	weather_data: Dictionary
) -> void:
	var env: Environment = Environment.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = weather_data.get("sky_top", Color(0.18, 0.45, 0.85))
	sky_mat.sky_horizon_color = weather_data.get("sky_horizon", Color(0.65, 0.82, 0.96))
	sky_mat.sky_curve = 0.11
	sky_mat.ground_bottom_color = weather_data.get("ground_color", Color(0.28, 0.25, 0.20))
	sky_mat.ground_horizon_color = weather_data.get("sky_horizon", Color(0.65, 0.82, 0.96)).darkened(0.22)
	sky_mat.ground_curve = 0.08
	sky_mat.sun_angle_max = 35.0
	sky_mat.sun_curve = 0.12

	var cloud_noise: FastNoiseLite = FastNoiseLite.new()
	cloud_noise.seed = 313
	cloud_noise.frequency = 0.0085
	cloud_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	cloud_noise.fractal_octaves = 4
	var cloud_tex: NoiseTexture2D = NoiseTexture2D.new()
	cloud_tex.width = 512
	cloud_tex.height = 512
	cloud_tex.seamless = true
	cloud_tex.noise = cloud_noise
	var cloud_grad: Gradient = Gradient.new()
	var wetness: float = float(weather_data.get("wetness", 0.0))
	cloud_grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	cloud_grad.add_point(lerpf(0.46, 0.24, wetness), Color(1.0, 1.0, 1.0, 0.05))
	cloud_grad.set_color(1, Color(1.0, 1.0, 1.0, lerpf(0.72, 0.95, wetness)))
	cloud_tex.color_ramp = cloud_grad
	sky_mat.sky_cover = cloud_tex
	sky_mat.sky_cover_modulate = Color(0.98, 0.98, 1.0, lerpf(0.65, 0.92, wetness))

	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var r_method: String = String(ProjectSettings.get_setting("rendering/renderer/rendering_method", "mobile"))
	if r_method == "forward_plus" or r_method == "gl_compatibility":
		env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.12
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.88

	env.fog_enabled = bool(weather_data.get("fog_enabled", true))
	env.fog_light_color = weather_data.get("fog_color", Color(0.72, 0.84, 0.95))
	env.fog_density = float(weather_data.get("fog_density", 0.0015))
	env.fog_sky_affect = 0.35

	if world_env != null:
		world_env.environment = env

	if sun_light != null:
		sun_light.light_color = weather_data.get("light_color", Color(1.0, 0.96, 0.88))
		sun_light.light_energy = float(weather_data.get("light_energy", 1.3))
		sun_light.shadow_enabled = true
		var pitch_deg: float = float(weather_data.get("light_pitch", -48.0))
		sun_light.rotation_degrees = Vector3(pitch_deg, -35.0, 0.0)
