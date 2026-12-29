extends "res://tools/grove/bake.gd"
## Reuse the approved forest's nine ambient rays, light-space depth and shoreline pass.
const Obstacles = preload("res://tools/realms/obstacles.gd")
const A = preload("res://tools/realms/architect.gd")
const NAMES = ["grove", "fjord", "altar", "ferry", "capital", "foundry", "canyon", "mirror"]
const PARTS = ["west", "east", "paths", "forecourt", "gallery", "valley", "water"]
var builder
var destination


func workshop(ordinal):
	var b = builder.new(3161 + realm_id * 200 + ordinal)
	b.prepare(realm_id)
	return b


func geometry():
	for k in PARTS.size():
		model(PARTS[k], workshop(k), PARTS[k])
	var wall = workshop(41)
	wall.sidewalls(-A.SHORT, A.SHORT, 11)
	meshes.sides = wall.finish()
	var ends = workshop(42)
	ends.sidewalls(-4.5, -A.SHORT, 2)
	ends.sidewalls(A.SHORT, 4.5, 2)
	meshes.ends = ends.finish()
	for key in meshes:
		arrays[key] = meshes[key].surface_get_arrays(0)


func build(id, sun_axis, preview = false):
	realm_id = id
	var name0 = NAMES[id]
	destination = "res://assets/realms/" + name0 + "/"
	var src = "res://tools/realms/" + name0 + ".gd"
	builder = load(src)
	if not builder or not builder.can_instantiate():
		push_error("Cannot instantiate " + src)
		return 1
	if id == 7:
		water_level = builder.POOL_Y
	leaf_mask = Image.new()
	season_mask = Image.new()
	if (
		leaf_mask.load_png_from_buffer(FileAccess.get_file_as_bytes(DIR + "leaves.png")) != OK
		or (
			season_mask.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/realms/seasons.png"))
			!= OK
		)
	):
		push_error("Missing foliage inputs")
		return 1
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destination)) != OK:
		push_error("Cannot create " + destination)
		return 1
	cutouts[A.SEASON] = true
	receivers_only.append_array([A.GEAR, A.FIRE, A.CHIME, A.FLAGS, A.CAR, A.LIGHT, A.MOON])
	var tick = Time.get_ticks_msec()
	geometry()
	if not preview:
		ambient()
	for key in PARTS:
		write(meshes[key], destination + key + ".res")
	write_obstacles(id)
	add_markers()
	light_maps(sun_axis)
	print(
		"REGION_BAKED ", name0, " ", Time.get_ticks_msec() - tick, " ms preview ", preview, " errors ", errors
	)
	return errors


# Include only permanent surfaces in the depth and water pass. The flying
# visitor, swinging gems, unlocked seals and halo must never leave a ghost.
func add_markers():
	var host = preload("res://src/world/diorama.gd").new()
	host.configure(realm_id, 4.5)
	host.add_child(host.covenant)
	host.add_child(host.props)
	host.build_markers()
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gate = host.gate
	for part in [gate.get_child(0), gate.dial]:
		tool.append_from(part.mesh, 0, gate.transform * part.transform)
	tool.append_from(host.prop.mesh, 0, host.prop.transform)
	tool.index()
	var data = tool.commit_to_arrays()
	var tags = PackedVector2Array()
	tags.resize(data[Mesh.ARRAY_VERTEX].size())
	data[Mesh.ARRAY_TEX_UV2] = tags
	arrays["markers"] = data
	host.free()


func write_obstacles(id):
	# These small pieces stay separate from the scenery and are placed only
	# on legal blocked tiles. One file stores three deterministic variants.
	var pieces = []
	for v in 3:
		pieces.append(Obstacles.new(5719 + id * 19 + v).sculpt(id, v))
	var sample = pieces.pop_front()
	sample.set_meta("variants", pieces)
	write(sample, destination + "obstacles.res")
