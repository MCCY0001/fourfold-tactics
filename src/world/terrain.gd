extends RefCounted
# Build a textured relief in world coordinates: river, cliffs, stair and bridges.
# Reference projection is fixed on creation. The board and picking use world x,z.
const SIZE = Vector2(1600, 900)


static func relief(uv):
	var x = absf(uv.x - 0.5)
	var y = uv.y
	var edge = 0.65 - 0.096 * smoothstep(0.08, 0.317, x)
	var front = clampf((y - edge) / 0.237, 0.0, 1.0)
	var drop = -2.62 * front
	if abs(uv.x - .38) < 0.055 and y > edge:
		drop = -0.17 * floor(minf(13.0, (y - edge) * 51.0))
	var outside = smoothstep(.274 + 0.10 * (y - .42), .339, x)
	var bridge = smoothstep(.350, .410, y) * (1.0 - smoothstep(.416, .49, y))
	var valley = -2.6 + 2.85 * bridge
	var h = lerpf(drop, valley, outside * (1.0 - smoothstep(.344, .412, x)))
	h += smoothstep(.37, .465, x) * (1. - smoothstep(.26, .55, y)) * 1.82
	h += 1.34 * (1. - smoothstep(-.04, .113, y))
	h += smoothstep(.76, .94, y) * smoothstep(.26, .49, x) * 1.54
	if y < .01:
		h += .5 * (.01 - y)
	return h


static func make(cam, mat, extent):
	var mesh = ArrayMesh.new()
	var vertices = PackedVector3Array()
	var tex = PackedVector2Array()
	var indices = PackedInt32Array()
	# Extend the reflected scenery beyond the original frame for zoom and pan.
	var w = 296
	var h = 200
	var origin = cam.global_position
	for j in h + 1:
		for i in w + 1:
			var uv = Vector2(float(i) / w, float(j) / h) * 1.8 - Vector2(.4, .4)
			var v = cam.project_ray_normal(uv * SIZE)
			var atlas_uv = uv
			var height = relief(atlas_uv)
			var ground = origin + v * (-origin.y / v.y)
			# A recessed band under the miniature's rim exposes the vertical rock faces.
			var outside = maxf(absf(ground.x) - extent.x, absf(ground.z) - extent.y)
			var shelf = -2.35 * smoothstep(.28, 2.13, outside)
			height = lerpf(shelf, height, smoothstep(1.72, 3.5, outside))
			if ground.z < -extent.y:
				height *= smoothstep(.21, 1.06, outside)
			var p = origin + v * ((height - origin.y) / v.y)
			vertices.append(p)
			tex.append(atlas_uv)
			if i < w and j < h:
				var n = i + j * (w + 1)
				indices.append_array(PackedInt32Array([n, n + 1, n + w + 1, n + 1, n + w + 2, n + w + 1]))
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = tex
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var terrain = MeshInstance3D.new()
	terrain.mesh = mesh
	terrain.material_override = mat
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return terrain
