extends RefCounted
## Flat-shaded chiseled surfaces. Each ring shares a footprint with the
## next, including the chamfer, so there are no cracks at oblique angles.
const WATER = 1
const LEAF = 2
const GEM = 3
const FOAM = 4
const FALL = 5
const PETAL = 6
var mesh = SurfaceTool.new()
var rng = RandomNumberGenerator.new()
var kind = 0


func _init(seed_value = 0):
	rng.seed = seed_value
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)


func noise(limit = 1.):
	return rng.randf_range(-limit, limit)


func face(a, b, c, paint):
	var normal = (b - a).cross(c - a)
	if normal.length_squared() < .000000000001:
		return
	mesh.set_normal(normal.normalized())
	mesh.set_color(paint)
	mesh.set_uv(Vector2(kind, 0))
	mesh.add_vertex(a)
	mesh.add_vertex(b)
	mesh.add_vertex(c)


func join(low, high, paint):
	for i in low.size():
		var j = (i + 1) % low.size()
		face(low[i], high[i], high[j], paint)
		face(low[i], high[j], low[j], paint)


func lid(ring, paint):
	for i in range(1, ring.size() - 1):
		face(ring[0], ring[i + 1], ring[i], paint)


func slab(at, size, paint, bevel = .028, notch = .05, yaw = 0.):
	var x = size.x * .5
	var z = size.z * .5
	var r = minf(minf(x, z) * .65, notch)
	var b = minf(minf(size.y * .45, bevel), r * .85)
	var base = []
	var shoulder = []
	var top = []
	for corner in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
		var cut = r * (1. + noise(.27))
		for j in 2:
			var side = (j == 0) == (corner.x * corner.y > 0.)
			var dx = 0. if side else cut
			var dz = cut if side else 0.
			var p = at + Vector3(corner.x * (x - dx), 0., corner.y * (z - dz)).rotated(Vector3.UP, yaw)
			base.append(p - Vector3.UP * size.y)
			shoulder.append(p - Vector3.UP * b)
			var inset = Vector3(corner.x * (1. if side else .42), 0., corner.y * (.42 if side else 1.))
			top.append(p - inset.rotated(Vector3.UP, yaw) * b)
	join(base, shoulder, paint.darkened(.19))
	join(shoulder, top, paint.lightened(.086))
	lid(top, paint)


func beam(a, b, base, cap, paint, n = 7):
	var axis = (b - a).normalized()
	var right = axis.cross(Vector3.UP if absf(axis.y) < .96 else Vector3.BACK).normalized()
	var fwd = right.cross(axis)
	var lo = []
	var hi = []
	for j in n:
		var angle = j * TAU / n
		var rim = cos(angle) * right + sin(angle) * fwd
		lo.append(a + base * rim)
		hi.append(b + cap * rim)
	join(lo, hi, paint)
	lid(hi, paint.lightened(.08))


func crag(at, size, paint, n = 8, rough = .18):
	var ring = []
	var prev = []
	var angle = noise(.65)
	for i in n:
		var a = i * TAU / n + angle
		ring.append(Vector3(cos(a), 0., sin(a)) * (1. + noise(rough)))
	var tilt = noise(rough)
	for step in [Vector2(.7, 0.), Vector2(1.,.38), Vector2(.83,.78), Vector2(.47,1.)]:
		var rim = []
		for v in ring:
			var p = v * (step.x + noise(rough * .23))
			p.y = step.y + (tilt * p.x + noise(rough * .35)) * step.y
			rim.append(at + p * size)
		if not prev.is_empty():
			join(prev, rim, paint.darkened((1. - step.y) * .38))
		prev = rim
	lid(prev, paint.lightened(.055))


func blade(at, tip, width, paint):
	var line = tip - at
	var side = line.cross(Vector3.UP).normalized() * width
	var mid = at + line * .49 + Vector3.UP * width * .6
	var p = mid + side
	var q = mid - side
	var ridge = mid + Vector3.UP * width * .55
	face(at, p, ridge, paint)
	face(p, tip, ridge, paint)
	face(tip, q, ridge, paint.lightened(.18))
	face(q, at, ridge, paint.lightened(.18))


func finish():
	return mesh.commit()
