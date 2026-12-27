extends RefCounted
## All the rocks on one board share a surface. Silhouette, mineral seams,
## vegetation and small debris are seeded by cell, independent of game RNG.
const STONE = [
	["635f5b","807970","99917d","b9b097","d4ccb0"],
	["293f72","355589","5281af","709bc1","a8cce8"],
	["773521","b65426","d67636","ed9946","ffbc65"],
	["251b41","33275c","473479","59428d","7763ad"],
	["434e67","687d97","8794a3","a9acb0","e9ce98"],
	["46292b","583831","805643","c17c42","ffcb6e"],
	["452b22","64422e","784b2c","96703d","c6ad75"],
	["53264d","783e66","9f5786","b7738c","ffd8bd"]
]
const CRYSTALS = [
	["135bc2","249ce9","3ccfff","8eefff","c1faff"],
	["5723a9","8735df","a753ff","dc82ff","ffbeff"]
]
var tool = SurfaceTool.new()
var rng = RandomNumberGenerator.new()
var biome
var center
var profile: Basis


func build(rocks, spacing, theme):
	biome = theme
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Keep the high lip inside the blocked square in the playing camera.
	# Tilt the crest toward the viewer, leaving room at the back for the
	# previous rank's badges and at the front for the next rank's heads.
	var size = minf(1.13, spacing.x)
	var offset = .075 * size
	profile = Basis(Vector3(.98,0,0),Vector3(0,.72,.44 if spacing.x==1. else .28),Vector3(0,0,.82))*size
	for z in rocks:
		rng.seed = 8249 + 139 * z + theme * 569
		center = Vector3((z % 9 - 4) * spacing.x, 0., (int(z / 9) - 4) * spacing.y + offset)
		cluster()
	var node = MeshInstance3D.new()
	if not rocks.is_empty():
		node.mesh = tool.commit()
		var material = ShaderMaterial.new()
		material.shader = preload("res://shaders/outcrop.gdshader")
		material.set_shader_parameter("biome", biome)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func face(a, b, c, color, material = 0):
	var normal = (profile*(b - a)).cross(profile*(c - a))
	if normal.length_squared() < 1e-12:
		return
	tool.set_normal(normal.normalized())
	tool.set_color(Color(color))
	for p in [a,b,c]:
		tool.set_uv(Vector2(material, p.y * 1.3))
		tool.add_vertex(center + profile*p)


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
	var strata = [[-.06,.95],[.18,1.08],[.72,.93],[.92,.71],[1.,.52]]
	if biome == 2 and cover:
		strata = [[-.05,1.14],[.27,1.04],[.41,.83],[.55,.82],[.59,.98],[.82,.94],[.95,.85],[1.,.73]]
	var lean = polar(angle) * radius * .28
	for j in strata.size():
		var row = strata[j]
		var ring = []
		for p in outline:
			var pt = p * row[1] + lean * row[0]
			pt.y = height * row[0] + p.y * row[0]
			ring.append(base + pt)
		if j > 0:
			var tone = [0,1,2,3,4][j] if strata.size() == 5 else [0,1,2,1,0,2,3,4][j]
			join(last, ring, STONE[biome][tone])
		last = ring
	var peak = base + Vector3.UP * height + lean
	cap(last, peak, STONE[biome][4])
	if cover and biome in [0,1]:
		var snow = biome == 1
		var lip = []
		var rim = []
		var top = []
		for p in outline:
			var edge = peak + p * rng.randf_range(.73, .98)
			lip.append(edge - Vector3.UP * rng.randf_range(.047, .142 if snow else .18))
			rim.append(edge + Vector3.UP * rng.randf_range(-.026, .018))
			top.append(peak + p * .62 + Vector3.UP * rng.randf_range(.017, .046))
		join(lip, rim, "8acced" if snow else "577632", 1)
		join(rim, top, "d6f6ff" if snow else "8dac34", 1)
		cap(top, peak + Vector3.UP * .058, "f5ffff" if snow else "bad545", 1)
		if snow:
			for i in [1, 2, 5]:
				var icicle = rim[i]
				var foot = []
				for j in 4:
					foot.append(icicle + polar(PI * j / 2.) * .024)
				cap(foot, icicle + Vector3.DOWN * rng.randf_range(.11,.23), "83eaff", 2)
		else:
			grass(peak + Vector3.UP * .04, .108)
			for j in [0,2,5,6]:
				var bud = rim[j].lerp(lip[j], .67)
				grass(bud, .07)
				for n in 4:
					var bloom = bud + Vector3.UP * .078
					face(bloom, bloom + polar(n*PI/2.)*.032, bloom + Vector3.UP * .031, "ffe478", 1)


func shard(origin, radius, height, slant):
	var axis = Vector3.UP * height + slant
	var tilt = Basis(Quaternion(Vector3.UP, axis.normalized()))
	var colors = CRYSTALS[0 if biome == 1 else 1]
	var angle = rng.randf()
	var edge = []
	for j in 6:
		edge.append(tilt * polar(angle + j * TAU / 6.) * radius)
	for j in 6:
		var a = edge[j]
		var b = edge[(j+1) % 6]
		var head = origin + axis * .71
		face(origin + a * .76, head + a, head + b, colors[j % 3 + 1], 2)
		face(origin + a * .76, head + b, origin + b * .76, colors[j % 3], 2)
		face(head + a, origin + axis, head + b, colors[3 + j % 2], 2)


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
	if biome == 3:
		boulder(Vector3.ZERO, .343, .278)
		shard(Vector3(.02, .14, -.08), .139, .69, Vector3(.082 * sign0,0.,-.052))
	else:
		boulder(Vector3(-.072 * sign0,0.,-.09), .298, high, true)
		boulder(Vector3(.209 * sign0,0.,.04), .19, high * .6, true)
	for i in 7:
		var v = polar(i * TAU / 7. + .16)
		var p = v * .264
		var height = rng.randf_range(.142,.259)
		if biome == 3 or (biome == 1 and i % 2 == 0):
			shard(v * .19, rng.randf_range(.056, .093), 1.61 * height, v * .153)
		else:
			boulder(p, rng.randf_range(.095,.16), height)
			if biome == 0 and i % 2 == 1:
				grass(p * 1.38, .14)
	for i in 14:
		var dir = polar(i * 2.4)
		var p = dir * rng.randf_range(.337, .433)
		var r = rng.randf_range(.027,.059)
		boulder(p, r, r * 1.27)
