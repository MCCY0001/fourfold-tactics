extends RefCounted
## Offline modelling primitives. X goes east, Z toward the stairs, Y up.
## UV is the grain/paint coordinate. UV2 stores the finish and wind weight.
## These IDs are shared with shaders/grove.gdshader and the lighting baker.
enum {
	STONE,
	CLIFF,
	WOOD,
	BARK,
	MOSS,
	METAL,
	TILE,
	LAMP,
	CLOTH,
	SPRAY,
	LEAF,
	SKY,
	MOTE,
	POOL,
	FALL,
	FOAM,
	HIDE,
	DRIFT
}
const ASH = Color("a9a293")
const CHALK = Color("d9c8a0")
const BASALT = Color("596366")
const HONEY = Color("ac6d3d")
const BEAM = Color("633c2d")
const SHALE = Color("344052")
const BRONZE = Color("cd8942")
const SUN = Color("ffe4a4")
const JADE = Color("1a6772")
const INK = Color("192932")
const FERN = Color("789738")
const UP = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const O = Vector3.ZERO
var rng = RandomNumberGenerator.new()
var tool = SurfaceTool.new()


func _init(seed_value = 713):
	rng.seed = seed_value
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func finish():
	tool.index()
	var mesh = tool.commit()
	mesh.custom_aabb = mesh.get_aabb().grow(.18)
	return mesh


func vary(value = 1.0):
	return rng.randf_range(-value, value)


func pick(list):
	return list[rng.randi_range(0, list.size() - 1)]


static func tint(base: Color, light: float) -> Color:
	return Color(base.r * light, base.g * light, base.b * light)


static func radial(a):
	return Vector3(cos(a), 0, sin(a))


static func coating(p: Vector3, n: Vector3):
	if absf(n.y) > .68:
		return Vector2(p.x, p.z) * .42
	if absf(n.x) > absf(n.z):
		return Vector2(p.z, -p.y) * .48
	return Vector2(p.x, -p.y) * .48


func vertex(p: Vector3, n: Vector3, dye: Color, kind: int, uv: Vector2, weight = 0.):
	tool.set_normal(n)
	tool.set_color(dye)
	tool.set_uv(uv)
	tool.set_uv2(Vector2(kind, weight))
	tool.add_vertex(p)


func triangle(a: Vector3, b: Vector3, c: Vector3, dye, kind = STONE, reverse = false):
	var n = (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized() * (-1. if reverse else 1.)
	for p in [a, b, c]:
		vertex(p, n, dye, kind, coating(p, n))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, dye, kind = STONE, reverse = false):
	var n = (c - a).cross(d - b)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized() * (-1. if reverse else 1.)
	for p in [a, b, c, a, c, d]:
		vertex(p, n, dye, kind, coating(p, n))


func panel(points, normals, colors, uv, kind, weights = [0., 0., 0., 0.]):
	for k in [0, 1, 2, 0, 2, 3]:
		vertex(points[k], normals[k], colors[k], kind, uv[k], weights[k])


# Outline is clockwise in the top-down X/Z plan. The order is reversed for the top cap.
func join(low, high, dye, kind = STONE):
	for i in low.size():
		var j = (i + 1) % low.size()
		quad(low[i], high[i], high[j], low[j], dye, kind)


func cap(ring, dye, kind = STONE, bottom = false):
	for j in range(1, ring.size() - 1):
		triangle(ring[0], ring[j + 1], ring[j], dye, kind, bottom)


# Solid block with uneven nicks, inset top and two different bevel bands.
# Local rotation allows cut voussoirs, pitched roofs and tilted wall fragments.
func block(
	p: Vector3, size: Vector3, dye: Color, bevel = .035, kind = STONE, basis = Basis.IDENTITY, rough = .12
):
	var hx = size.x * .5
	var hz = size.z * .5
	var h = size.y * .5
	var w = minf(bevel, minf(hx, hz) * .32)
	var lo = []
	var foot = []
	var top = []
	var hi = []
	for side in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		var chip = minf(minf(hx, hz) * .52, w * (1.45 + vary(rough * 2.)))
		var shift = Vector3(vary(w), 0., vary(w)) * rough
		var lift = vary(minf(h, w)) * rough
		for j in 2:
			var along = (j == 0) == (side.x * side.z > 0.)
			var r = Vector3(hx - (0. if along else chip), 0, hz - (chip if along else 0.)) * side + shift
			var cut = side * Vector3(1. if along else .42, 0, .42 if along else 1.) * w
			lo.append(p + basis * (r - cut * .48 - UP * h))
			foot.append(p + basis * (r - UP * (h - minf(w * .56, h * .38))))
			top.append(p + basis * (r + UP * (h - minf(w, h * .62) + lift)))
			hi.append(p + basis * (r - cut + UP * (h + lift)))
	join(lo, foot, tint(dye, .74), kind)
	join(foot, top, tint(dye, .93), kind)
	join(top, hi, tint(dye, 1.09), kind)
	cap(hi, dye, kind)
	cap(lo, tint(dye, .69), kind, true)


func slab(p, width, height, depth, dye, bevel = .034, yaw = 0., kind = STONE):
	block(p - UP * height * .5, Vector3(width, height, depth), dye, bevel, kind, Basis(UP, yaw))


# Straight, square whip-sawn timbers. Texture V is always parallel to the grain.
func timber(a: Vector3, b: Vector3, width, depth, dye = HONEY, kind = WOOD, roll = 0.):
	var axis = (b - a).normalized()
	var right = (Z if absf(axis.y) > .93 else UP).cross(axis).normalized().rotated(axis, roll)
	var fwd = right.cross(axis)
	var ring = []
	var offset = rng.randf()
	for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		ring.append(right * d.x * width * .5 + fwd * d.y * depth * .5)
	for i in 4:
		var v = ring[i]
		var w = ring[(i + 1) % 4]
		var n = axis.cross(w - v).normalized()
		var st = Vector2(offset + i * .261, offset)
		var u = Vector2(v.distance_to(w), 0.) * .78
		var t = Vector2(0., a.distance_to(b)) * .47
		panel(
			[a + v, b + v, b + w, a + w],
			[n, n, n, n],
			[dye, dye, dye, dye],
			[st, st + t, st + t + u, st + u],
			kind
		)
	quad(b + ring[0], b + ring[3], b + ring[2], b + ring[1], tint(dye, 1.08), kind)
	quad(a + ring[0], a + ring[1], a + ring[2], a + ring[3], tint(dye, .8), kind)


# Tapered section with end grain. For uprights the first ring starts on the east.
func rod(a: Vector3, b: Vector3, r0, r1, dye, kind = WOOD, sides = 8, cap_ends = true):
	var axis = (b - a).normalized()
	var right = X if absf(axis.y) > .94 else axis.cross(UP).normalized()
	right = axis.cross(right.cross(axis)).normalized()
	var fwd = right.cross(axis)
	var lo = []
	var top = []
	for i in sides:
		var angle = TAU * i / sides
		var edge = cos(angle) * right + sin(angle) * fwd
		lo.append(a + r0 * edge)
		top.append(b + r1 * edge)
	join(lo, top, dye, kind)
	if cap_ends:
		cap(top, tint(dye, 1.10), kind)
		cap(lo, tint(dye, .77), kind, true)


func column(p, radius, height, dye, kind = STONE, sides = 10, taper = 1.):
	rod(p, p + UP * height, radius, radius * taper, dye, kind, sides)


# The transported frame keeps a continuous UV seam along bent branches and roots.
func sweep(points, radii, dye, kind = BARK, sides = 9, subdivisions = 3, twist = 0., flutes = 0.):
	var path: Array[Vector3] = []
	var widths = []
	var last = points.size() - 1
	for i in last:
		for j in subdivisions:
			var t = float(j) / subdivisions
			path.append(
				points[i].cubic_interpolate(
					points[i + 1], points[maxi(0, i - 1)], points[mini(last, i + 2)], t
				)
			)
			widths.append(lerpf(radii[i], radii[i + 1], t))
	path.append(points[last])
	widths.append(radii[last])
	var right = X if absf((path[1] - path[0]).normalized().x) < .9 else Z
	var prev = []
	var prev_n = []
	var distance = rng.randf()
	var irregular = []
	for j in sides:
		irregular.append(1. + flutes * (.70 * sin(j * 2.4) + vary(.32)))
	for i in path.size():
		var next = mini(i + 1, path.size() - 1)
		var before = maxi(i - 1, 0)
		var axis = (path[next] - path[before]).normalized()
		right = axis.cross(right.cross(axis)).normalized()
		var fwd = right.cross(axis)
		var tilt = (widths[before] - widths[next]) / maxf(.00001, path[before].distance_to(path[next]))
		var ring = []
		var normals = []
		var v = distance + path[i].distance_to(path[before]) * .31
		for j in sides:
			var a = TAU * j / sides + twist * i / (path.size() - 1.)
			var dir = right * cos(a) + fwd * sin(a)
			ring.append(path[i] + dir * widths[i] * irregular[j])
			normals.append((dir + axis * tilt + flutes * (irregular[j] - 1.) * right).normalized())
		if i > 0:
			for j in sides:
				var k = (j + 1) % sides
				var scale_u = (2. if widths[0] > .4 else .84) / sides
				var u0 = j * scale_u
				var u1 = (j + 1) * scale_u
				var shade = tint(dye, 1. + (irregular[j] - 1.) * .57)
				panel(
					[prev[j], ring[j], ring[k], prev[k]],
					[prev_n[j], normals[j], normals[k], prev_n[k]],
					[shade, shade, shade, shade],
					[Vector2(u0, distance), Vector2(u0, v), Vector2(u1, v), Vector2(u1, distance)],
					kind
				)
		elif widths[0] > .008:
			cap(ring, dye, kind, true)
		prev = ring
		prev_n = normals
		distance = v
	if widths.back() > .008:
		cap(prev, tint(dye, 1.13), kind)


func curve(points, radius, dye, kind = METAL, sides = 5, subdivisions = 2):
	var radii = []
	radii.resize(points.size())
	radii.fill(radius)
	sweep(points, radii, dye, kind, sides, subdivisions)


func rope(a, b, sag, width, dye):
	curve([a, a.lerp(b, .5) - UP * sag, b], width, dye, WOOD, 5, 4)


func lamp(p, scale0 = 1.):
	column(p, .134 * scale0, .08 * scale0, BEAM, METAL, 6, .78)
	column(p + UP * .08 * scale0, .09 * scale0, .21 * scale0, Color("ffb139"), LAMP, 6, .87)
	for j in 4:
		var q = p + radial(PI * .5 * j + .22) * .082 * scale0
		rod(q + UP * .06 * scale0, q + UP * .3 * scale0, .013 * scale0, .009 * scale0, BEAM, METAL, 4)
	column(p + UP * .29 * scale0, .152 * scale0, .112 * scale0, BRONZE, METAL, 6, .12)
	column(p + UP * .401 * scale0, .031 * scale0, .066 * scale0, CHALK, METAL, 6, .2)


func leaf(p, tip, width, dye, kind = LEAF):
	var side = (tip - p).cross(UP).normalized() * width
	var spine = p.lerp(tip, .48) + UP * width * .7
	var a = spine + side
	var b = spine - side
	var peak = spine + UP * width * .52
	triangle(p, peak, a, dye, kind)
	triangle(peak, tip, a, tint(dye, 1.14), kind)
	triangle(p, b, peak, tint(dye, .78), kind)
	triangle(peak, b, tip, dye, kind)


# Convex foliage sprays are arranged in world space, never turned toward the camera.
func spray(p, span, vertical, variant, dye = Color.WHITE, puff = .12):
	var rect = [
		Rect2(.001, .001, .496, .447),
		Rect2(.502, .043, .496, .389),
		Rect2(.139, .454, .21, .544),
		Rect2(.423, .474, .575, .513)
	][variant]
	var n = span.cross(vertical).normalized()
	var k = p + n * puff * span.length()
	var center = rect.get_center()
	var ends = [
		p - span * .5 + vertical * .5,
		p + span * .5 + vertical * .5,
		p + span * .5 - vertical * .5,
		p - span * .5 - vertical * .5
	]
	for i in 4:
		var j = (i + 1) % 4
		for a in [i, j]:
			var normal = (n + (ends[a] - p).normalized() * puff * 3.).normalized()
			var weight = (1. if a < 2 else .08) if variant != 2 else (.02 if a < 2 else 1.)
			vertex(
				ends[a],
				normal,
				dye,
				SPRAY,
				rect.position + rect.size * Vector2(int(a in [1, 2]), int(a >= 2)),
				weight
			)
		vertex(k, n, dye, SPRAY, center, .53)
