extends RefCounted
## A single instanced block. The six broad faces, twelve narrow bevels and
## eight corner cuts share positions, but each facet has its own normal.

var vertices = PackedVector3Array()
var normals = PackedVector3Array()
var indices = PackedInt32Array()


static func paint(mm: MultiMesh, index: int, piece: Array):
	# Keep the two tapers in [-2048, 2047], exact even at half precision.
	var traits: Color = piece[2] if piece.size() > 2 else Color(0, 0, 0, 0)
	var taper = clampi(roundi(traits.r * 20.) + 32, 0, 63)
	var flare = clampi(roundi(traits.g * 20.) + 32, 0, 63)
	var center: Vector3 = piece[0].origin
	# Actual X is inside +/-2. Pack inlay in multiples of four.
	if piece.size() > 3:
		center.x += 4. * piece[3]
	var color: Color = piece[1]
	# The opaque instance color has an unused byte. The upper nibble
	# stores self-light, the lower nibble stores the polished fraction.
	color.a = float(roundi(traits.b * 15.) * 16 + roundi(traits.a * 15.)) / 255.
	mm.set_instance_color(index, color)
	var profile = taper + (flare - 32) * 64
	mm.set_instance_custom_data(index, Color(center.x, center.y, center.z, profile))


func facet(n: Vector3, points: Array):
	var base = vertices.size()
	# Godot uses clockwise front faces.
	if (points[1] - points[0]).cross(points[2] - points[0]).dot(n) > 0:
		points.reverse()
	for p in points:
		vertices.append(p)
		normals.append(n.normalized())
	for i in range(1, points.size() - 1):
		indices.append_array([base, base + i, base + i + 1])


func build():
	var axes = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for i in 3:
		for s in [-1, 1]:
			var a = axes[i] * s
			var b = axes[(i + 1) % 3]
			var c = axes[(i + 2) % 3]
			var f = a * .5
			facet(a, [f + (b + c) * .4, f + (b - c) * .4, f - (b + c) * .4, f - (b - c) * .4])
			for t in [-1, 1]:
				var p = a * .5 + b * (.4 * t)
				var q = a * .4 + b * (.5 * t)
				facet(a + b * t, [p + c * .4, p - c * .4, q - c * .4, q + c * .4])
	for x in [-1, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				var d = Vector3(x, y, z)
				var p = d * .4
				facet(d, [p + axes[0] * x * .1, p + axes[1] * y * .1, p + axes[2] * z * .1])
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_INDEX] = indices
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/hero_block.gdshader")
	mesh.surface_set_material(0, mat)
	return mesh
