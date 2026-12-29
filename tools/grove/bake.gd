extends RefCounted
## godot --headless -s tools/bake_realms.gd -- --forest
## The forest models and reusable field baker. No baking happens during a match.
const B = preload("res://tools/grove/brush.gd")
const Grove = preload("res://tools/grove/trees.gd")
const Ruin = preload("res://tools/grove/masonry.gd")
const Creek = preload("res://tools/grove/stream.gd")
const Watch = preload("res://tools/grove/outpost.gd")
const DIR = "res://assets/grove/"
# Align the shared sun map with valley.gdshader. The local canopy and
# reflection passes need more room around the foreground jetty.
const FIELD_ORIGIN = Vector2(12., 12.)
const SUN_ORIGIN = Vector2(13., 18.)
var origin = FIELD_ORIGIN
var water_level := -1.43
const DELTA = 4.5 - 22.5 / 7.
var meshes = {}
var arrays = {}
var leaf_mask: Image
var season_mask: Image
var realm_id = 0
var cutouts = {B.SPRAY: true}
var receivers_only = [B.SKY, B.MOTE, B.CLOTH, B.DRIFT]
var heights := PackedFloat32Array()
var size: int
var reflection: Image
var reflecting = false
var errors = 0


func write(resource, path):
	var result = ResourceSaver.save(resource, path, ResourceSaver.FLAG_COMPRESS)
	if result != OK:
		push_error("Could not save " + path)
		errors += 1


func model(key, brush, method):
	brush.call(method)
	var mesh = brush.finish()
	mesh.resource_name = key
	meshes[key] = mesh
	print(key, " ", mesh.surface_get_array_index_len(0) / 3, " triangles")


func geometry():
	model("oak", Grove.new(18), "oak")
	model("watch", Watch.new(20), "watch")
	model("pass", Ruin.new(116), "pass_gate")
	model("forecourt", Ruin.new(903), "front")
	model("gallery", Ruin.new(61), "gallery")
	model("banks", Creek.new(421), "banks")
	model("walks", Ruin.new(62), "walks")
	model("valley", Grove.new(779), "valley")
	model("water", Creek.new(51), "water")
	# Only these two short sections disappear when the central terrace contracts.
	var sides = Ruin.new(451)
	sides.sidewalls(-Ruin.SHORT, Ruin.SHORT, 11)
	meshes.sides = sides.finish()
	var ends = Ruin.new(661)
	ends.sidewalls(-4.5, -Ruin.SHORT, 2)
	ends.sidewalls(Ruin.SHORT, 4.5, 2)
	meshes.ends = ends.finish()
	for key in meshes:
		arrays[key] = meshes[key].surface_get_arrays(0)


func raster(
	a: Vector3, b: Vector3, c: Vector3, mask: Image, ta: Vector2, tb: Vector2, tc: Vector2, dye: Color
):
	var ab := b - a
	var ac := c - a
	var area := ab.x * ac.y - ab.y * ac.x
	if absf(area) < .0001:
		return
	var x1 := maxi(0, ceili(minf(a.x, minf(b.x, c.x))))
	var x2 := mini(size - 1, floori(maxf(a.x, maxf(b.x, c.x))))
	var y1 := maxi(0, ceili(minf(a.y, minf(b.y, c.y))))
	var y2 := mini(size - 1, floori(maxf(a.y, maxf(b.y, c.y))))
	if x1 > x2 or y1 > y2:
		return
	var dx := ac.y / area
	var dy := -ab.y / area
	var scale := mask.get_size().x - 1 if mask else 0
	for y in range(y1, y2 + 1):
		var u := ((x1 - a.x) * ac.y - (y - a.y) * ac.x) / area
		var v := ((y - a.y) * ab.x - (x1 - a.x) * ab.y) / area
		var j: int = y * size + x1
		for x in range(x1, x2 + 1):
			var height := a.z + u * ab.z + v * ac.z
			if (
				u >= 0.
				and v >= 0.
				and u + v <= 1.
				and height > heights[j]
				and (not reflecting or height < -water_level)
			):
				var paint := dye
				if mask:
					var uv := (ta + (tb - ta) * u + (tc - ta) * v) * scale
					paint = mask.get_pixel(int(uv.x), int(uv.y)) * dye
				if not mask or paint.a > .37:
					heights[j] = height
					if reflecting:
						reflection.set_pixel(x, y, paint)
			u += dx
			v += dy
			j += 1


func offset(key, short_board):
	if not short_board:
		return 0.
	return DELTA if key == "gallery" else (-DELTA if key == "forecourt" else 0.)


func project(p: Vector3, slope: Vector2, shift: float) -> Vector3:
	var h := p.y - water_level if reflecting else p.y
	return Vector3(
		(p.x + slope.x * h + origin.x) * size / (origin.x * 2.) - .5,
		(p.z + slope.y * h + shift + origin.y) * size / (origin.x * 2.) - .5,
		-p.y if reflecting else p.y
	)


func depth_field(slope: Vector2, pixels: int, short_board: bool, reflected = false):
	reflecting = reflected
	size = pixels
	heights.resize(size * size)
	heights.fill(-8.)
	if reflected:
		reflection = Image.create(size, size, false, Image.FORMAT_RGBA8)
		reflection.fill(Color("689c9d"))
	for key in arrays:
		if key == "water" or (short_board and key == "ends"):
			continue
		var source = arrays[key]
		var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX].duplicate()
		var attr: PackedVector2Array = source[Mesh.ARRAY_TEX_UV2]
		var uv: PackedVector2Array = source[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
		var dyes: PackedColorArray = source[Mesh.ARRAY_COLOR]
		var shift: float = offset(key, short_board)
		for i in points.size():
			points[i] = project(points[i], slope, shift)
		for i in range(0, indices.size(), 3):
			var a := indices[i]
			var b := indices[i + 1]
			var c := indices[i + 2]
			var kind := roundi(attr[a].x)
			if kind in receivers_only:
				continue
			var mask: Image = null
			if cutouts.has(kind):
				mask = leaf_mask if kind == B.SPRAY else season_mask
			raster(points[a], points[b], points[c], mask, uv[a], uv[b], uv[c], dyes[a])


# Sample visibility from a ring of sky directions. Weight nearer blockers more.
func ambient():
	var scores = {}
	for key in arrays:
		var count = arrays[key][Mesh.ARRAY_VERTEX].size()
		var access = PackedFloat32Array()
		access.resize(count)
		access.fill(1.)
		scores[key] = access
	const RAYS = 9
	for j in RAYS:
		var slope = Vector2.from_angle(j * 2.39996) * (.34 + 1.89 * (j + .5) / RAYS)
		depth_field(slope, 448, false)
		for key in arrays:
			if key in ["water", "valley"]:
				continue
			var points: PackedVector3Array = arrays[key][Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[key][Mesh.ARRAY_NORMAL]
			var access: PackedFloat32Array = scores[key]
			for i in points.size():
				var p := project(points[i] + normals[i] * .041, slope, 0.)
				var x := roundi(p.x)
				var y := roundi(p.y)
				if x < 0 or y < 0 or x >= size or y >= size:
					continue
				var dz: float = heights[y * size + x] - p.z
				if dz > .034:
					access[i] -= (.43 + .47 * exp(-1.51 * dz)) / RAYS
	for key in arrays:
		if key in ["water", "valley"]:
			continue
		var data = arrays[key]
		var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
		var access: PackedFloat32Array = scores[key]
		for i in colors.size():
			var color = colors[i]
			color.a = clampf(access[i], .18, 1.)
			colors[i] = color
		data[Mesh.ARRAY_COLOR] = colors
		var mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		mesh.custom_aabb = meshes[key].custom_aabb
		# Baking replaces vertex colours, but the runtime also uses mesh
		# metadata to position steam at the individual foundry outlets.
		for tag in meshes[key].get_meta_list():
			mesh.set_meta(tag, meshes[key].get_meta(tag))
		mesh.resource_name = key
		meshes[key] = mesh


func light_maps(sun_axis):
	var slope = -Vector2(sun_axis.x, sun_axis.z) / sun_axis.y
	for short_board in [false, true]:
		origin = SUN_ORIGIN
		depth_field(slope, 1024, short_board)
		origin = FIELD_ORIGIN
		var sun = Image.create_from_data(size, size, false, Image.FORMAT_RF, heights.to_byte_array())
		sun.convert(Image.FORMAT_RH)
		depth_field(Vector2(0., 1.235), 512, short_board, true)
		depth_field(Vector2.ZERO, 512, short_board)
		# A top-down silhouette supplies the soft contact fringe at the shore.
		for y in size:
			for x in size:
				var h: float = heights[y * size + x]
				var c := reflection.get_pixel(x, y)
				c.a = smoothstep(water_level - .16, water_level + .015, h)
				reflection.set_pixel(x, y, c)
		var wall = meshes.sides if short_board else meshes.ends
		if not short_board:
			wall.set_meta("center", meshes.sides)
		wall.set_meta("sky_depth", sun)
		wall.set_meta("ponds", reflection)
		write(wall, "res://assets/realms/%d-%d.res" % [realm_id, 321 if short_board else 450])


func bake(sun_axis):
	leaf_mask = Image.new()
	if leaf_mask.load_png_from_buffer(FileAccess.get_file_as_bytes(DIR + "leaves.png")) != OK:
		push_error("Missing foliage source")
		return 1
	geometry()
	ambient()
	for key in meshes:
		if key not in ["sides", "ends"]:
			write(meshes[key], DIR + key + ".res")
	light_maps(sun_axis)
	print("GROVE_BAKED ", Time.get_ticks_msec(), " ms errors ", errors)
	return errors
