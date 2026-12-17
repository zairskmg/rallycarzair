extends Spatial

# Triplanar Mapping - applies textures without UV stretching on slopes
export float tile_size = 10.0
export float blend_threshold = 0.4

func _process(_delta):
	# Get world position
	var position = global_position
	
	# Calculate triplanar coordinates
	# X-axis projection (Y-Z plane)
	var coord_x = position.y * tile_size
	var coord_y = position.z * tile_size
	
	# Y-axis projection (X-Z plane)  
	var coord_y2 = position.x * tile_size
	var coord_z = position.z * tile_size
	
	# Z-axis projection (X-Y plane)
	var coord_z2 = position.x * tile_size
	var coord_y3 = position.y * tile_size
	
	# Get texture samples from three directions
	# This is simplified - real implementation would use Texture3D or multiple planar projections
	var sample_x = sample_nearest(VisualServer.CANVAS_3D, Vector2(coord_x, coord_y))
	var sample_y = sample_nearest(VisualServer.CANVAS_3D, Vector2(coord_y2, coord_z))
	var sample_z = sample_nearest(VisualServer.CANVAS_3D, Vector2(coord_z2, coord_y3))
	
	# Blend based on normal orientation
	var normal = normalize(transform.basis.z)
	var nx = abs(normal.x)
	var ny = abs(normal.y)
	var nz = abs(normal.z)
	
	var total = nx + ny + nz
	var wx = nx / total
	var wy = ny / total
	var wz = nz / total
	
	# Blended color
	var blended_color = wx * sample_x + wy * sample_y + wz * sample_z
	
	# Apply to material
	if has_mesh():
		if get_mesh().get_surface_count() > 0:
			get_mesh().surface_set_material(0, StandardMaterial3D.new())
			get_mesh().surface_get_material(0).albedo_color = blended_color