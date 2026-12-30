extends SceneTree

# Intermediate files are produced locally by roster.mjs. Decode data arrays only.
func stream(f, type, width, count):
	var bytes = PackedByteArray()
	bytes.resize(8)
	bytes.encode_u32(0, type)
	bytes.encode_u32(4, count)
	bytes.append_array(f.get_buffer(count * width * 4))
	return bytes_to_var(bytes)


func _initialize():
	var study = ["h0","h1","h2","h5","u4","u32","weapons"]
	var requested = OS.get_cmdline_user_args()
	var selected = not requested.is_empty()
	if selected and requested[0] != "study":
		study.assign(requested)
	DirAccess.make_dir_recursive_absolute("res://assets/sculpts")
	var files = DirAccess.get_files_at("res://build/sculpts")
	if selected:
		for id in study:
			if id + ".bin" not in files:
				printerr("Missing model ", id)
				quit(1)
				return
	for path in files:
		if not path.ends_with(".bin"):
			continue
		if selected and path.get_basename() not in study:
			continue
		var f = FileAccess.open("res://build/sculpts/" + path, FileAccess.READ)
		var meta = JSON.parse_string(f.get_line())
		var library = MeshLibrary.new()
		var field = MeshLibrary.new()
		field.resource_scene_unique_id = "board"
		for item in meta:
			var count = int(item[1])
			var arrays = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = stream(f, TYPE_PACKED_VECTOR3_ARRAY, 3, count)
			arrays[Mesh.ARRAY_NORMAL] = stream(f, TYPE_PACKED_VECTOR3_ARRAY, 3, count)
			arrays[Mesh.ARRAY_COLOR] = stream(f, TYPE_PACKED_COLOR_ARRAY, 4, count)
			arrays[Mesh.ARRAY_TEX_UV] = stream(f, TYPE_PACKED_VECTOR2_ARRAY, 2, count)
			arrays[Mesh.ARRAY_TEX_UV2] = stream(f, TYPE_PACKED_VECTOR2_ARRAY, 2, count)
			var mesh = ArrayMesh.new()
			var shapes: Array[Array] = []
			mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
			for key in item[2]:
				mesh.add_blend_shape(key)
				var shape = []
				shape.resize(Mesh.ARRAY_MAX)
				shape[Mesh.ARRAY_VERTEX] = stream(f, TYPE_PACKED_VECTOR3_ARRAY, 3, count)
				shape[Mesh.ARRAY_NORMAL] = stream(f, TYPE_PACKED_VECTOR3_ARRAY, 3, count)
				shapes.append(shape)
			# The corners of a swept tail's box are empty, especially with nine
			# plumes. Bake the actual resting orbit about the vertical turntable.
			if path == "h5.bin" and item[0].ends_with(".tail"):
				var radius_sq = 0.
				for vertex in arrays[Mesh.ARRAY_VERTEX]:
					radius_sq = maxf(radius_sq, vertex.x * vertex.x + vertex.z * vertex.z)
				mesh.set_meta("orbit_radius", sqrt(radius_sq))
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes)
			var board = item[0].begins_with("@")
			var target = field if board else library
			var i = target.get_last_unused_item_id()
			if path.get_basename() in study:
				mesh.resource_scene_unique_id = ("board_" if board else "part_") + str(i)
			target.create_item(i)
			target.set_item_name(i, item[0].trim_prefix("@"))
			target.set_item_mesh(i, mesh)
		if field.get_item_list().size():
			library.set_meta("board", field)
		assert(f.get_position() == f.get_length())
		var result = ResourceSaver.save(library, "res://assets/sculpts/" + path.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS)
		if result != OK:
			quit(1)
			return
	quit()

