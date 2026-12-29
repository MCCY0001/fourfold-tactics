extends RefCounted
## Only the blocked cells in FIELDS are drawn. The forest retains its seeded
## moss clusters. Each other province supplies three prebuilt variations.
const STONE = ["635f5b", "807970", "99917d", "b9b097", "d4ccb0"]
const MESHES = [
	null,
	preload("res://assets/realms/fjord/obstacles.res"),
	preload("res://assets/realms/altar/obstacles.res"),
	preload("res://assets/realms/ferry/obstacles.res"),
	preload("res://assets/realms/capital/obstacles.res"),
	preload("res://assets/realms/foundry/obstacles.res"),
	preload("res://assets/realms/canyon/obstacles.res"),
	preload("res://assets/realms/mirror/obstacles.res"),
]
var tool = SurfaceTool.new()
var rng = RandomNumberGenerator.new()
var center
var profile: Basis


func build(cells, spacing, theme):
	var node = MeshInstance3D.new()
	if cells.is_empty():
		return node
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size = minf(1.13, spacing.x)
	if not theme:
		profile = (
			Basis(Vector3(.98, 0, 0), Vector3(0, .72, .44 if spacing.x == 1. else .28), Vector3(0, 0, .82))
			* size
		)
	for z in cells:
		rng.seed = 8249 + 139 * z + theme * 569
		center = Vector3((z % 9 - 4) * spacing.x, 0., (int(z / 9) - 4) * spacing.y)
		if theme == 0:
			center.z += .075 * size
			cluster()
		else:
			# Keep regular pieces upright. Bias the footprint toward the near
			# edge so the preceding rank's health and armour stay unobscured.
			var close_ranks = spacing.x == 1.
			center.z += (.169 if close_ranks else .167) * size
			var turn = rng.randf_range(-1., 1.) * [0., .294, .271, .369, .242, .411, .321, .021][theme]
			var shape = Vector3(.975, .866, .863) if close_ranks else Vector3(1.02, 1.041, .935)
			var basis = Basis(Vector3.UP, turn).scaled(shape * size)
			# A slight fore-slope on the elevated detail, just as on the original
			# moss crests. Keep the bases squarely on their tiles.
			if theme != 1:
				basis.y.z += (.178 if close_ranks else .124) * size
			var sample = MESHES[theme]
			var variation = variant_at(theme, z)
			if variation:
				sample = sample.get_meta("variants")[variation - 1]
			tool.append_from(sample, 0, Transform3D(basis, center))
	node.mesh = tool.commit()
	node.mesh.resource_name = "Obstacles" if not theme else MESHES[theme].resource_name
	var material = ShaderMaterial.new()
	material.shader = preload("res://shaders/outcrop.gdshader")
	material.set_shader_parameter("biome", theme)
	if theme:
		material.set_shader_parameter("paint", preload("res://assets/grove/materials.png"))
		material.set_shader_parameter("finishes", preload("res://assets/realms/finishes.png"))
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func variant_at(theme, z):
	# Only the ice at the heart of the channel carries the carved scale.
	# Vary the remaining clusters without using the battle RNG.
	if theme == 1:
		return 2 if z == 40 else int(z % 9 > 4)
	return posmod(1 - z - 6 * theme, 28) % 3


func face(a, b, c, color, material = 0):
	var normal = (profile * (b - a)).cross(profile * (c - a))
	if normal.length_squared() < 1e-12:
		return
	tool.set_normal(normal.normalized())
	tool.set_color(Color(color))
	for p in [a, b, c]:
		tool.set_uv(Vector2(material, p.y * 1.3))
		tool.add_vertex(center + profile * p)


func polar(a):
	return Vector3(cos(a), 0., sin(a))


func join(low, high, color, material = 0):
	for j in low.size():
		var i = (j + 1) % low.size()
		face(low[j], high[j], high[i], color, material)
		face(low[j], high[i], low[i], color, material)


func cap(ring, peak, color, material = 0):
	for j in ring.size():
		face(ring[j], peak, ring[(j + 1) % ring.size()], color, material)


func boulder(base, radius, height, cover = false):
	var sides = 8 if cover else 6
	var outline = []
	var angle = rng.randf() * TAU
	var pitch = rng.randf_range(-.26, .26)
	for i in sides:
		var p = polar(angle + (i + rng.randf_range(-.17, .17)) * TAU / sides)
		p *= radius * rng.randf_range(.84, 1.13)
		p.z *= .86
		p.y = pitch * p.x + rng.randf_range(-.12, .1) * minf(radius, height)
		outline.append(p)
	var last = []
	var strata = [[-.06, .95], [.18, 1.08], [.72, .93], [.92, .71], [1., .52]]
	var lean = polar(angle) * radius * .28
	for j in strata.size():
		var row = strata[j]
		var ring = []
		for p in outline:
			var pt = p * row[1] + lean * row[0]
			pt.y = height * row[0] + p.y * row[0]
			ring.append(base + pt)
		if j > 0:
			join(last, ring, STONE[j])
		last = ring
	var peak = base + Vector3.UP * height + lean
	cap(last, peak, STONE[4])
	if cover:
		var lip = []
		var rim = []
		var top = []
		for p in outline:
			var edge = peak + p * rng.randf_range(.73, .98)
			lip.append(edge - Vector3.UP * rng.randf_range(.047, .18))
			rim.append(edge + Vector3.UP * rng.randf_range(-.026, .018))
			top.append(peak + p * .62 + Vector3.UP * rng.randf_range(.017, .046))
		join(lip, rim, "577632", 1)
		join(rim, top, "8dac34", 1)
		cap(top, peak + Vector3.UP * .058, "bad545", 1)
		grass(peak + Vector3.UP * .04, .108)
		for j in [0, 2, 5, 6]:
			var bud = rim[j].lerp(lip[j], .67)
			grass(bud, .07)
			for n in 4:
				var bloom = bud + Vector3.UP * .078
				face(bloom, bloom + polar(n * PI / 2.) * .032, bloom + Vector3.UP * .031, "ffe478", 1)


func grass(origin, height):
	for i in 7:
		var dir = polar(i * 2.4)
		var span = dir.cross(Vector3.UP) * .026
		var tip = origin + (Vector3.UP + dir) * rng.randf_range(.52, 1.34) * height
		var mid = origin.lerp(tip, .46) + Vector3.UP * .023
		face(origin, mid + span, tip, "7ea329", 1)
		face(origin, tip, mid - span, "ccdc4b", 1)


func cluster():
	var sign0 = -1 if rng.randf() < .5 else 1
	var high = rng.randf_range(.48, .59)
	boulder(Vector3(-.072 * sign0, 0., -.09), .298, high, true)
	boulder(Vector3(.209 * sign0, 0., .04), .19, high * .6, true)
	for i in 7:
		var v = polar(i * TAU / 7. + .16)
		var p = v * .264
		var height = rng.randf_range(.142, .259)
		boulder(p, rng.randf_range(.095, .16), height)
		if i % 2 == 1:
			grass(p * 1.38, .14)
	for i in 14:
		var dir = polar(i * 2.4)
		var p = dir * rng.randf_range(.337, .433)
		var r = rng.randf_range(.027, .059)
		boulder(p, r, r * 1.27)
