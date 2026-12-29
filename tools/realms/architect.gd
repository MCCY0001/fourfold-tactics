extends "res://tools/grove/trees.gd"
## Modelling tools for the seven provinces. All dimensions are in board units.
## finish codes 0 to 17 come from the grove. Keep the rest in step with
## region.gdshader, region_water.gdshader and the non-casting set in the baker.
const SEASON = 18
const GLACIER = 19
const COPPER = 20
const LAVA = 21
const SNOW = 22
const GEAR = 23
const POLISH = 24
const FIRE = 25
const CHIME = 26
const DRUM = 27
const CAR = 29
const LIGHT = 30
const FLAGS = 31
const MOON = 33
const RIVER = -1.43
const SHORT = 22.5 / 7.
const SLATE = Color("384154")
const DEEP = Color("1d263b")
const IVORY = Color("eadab7")
const GOLD = Color("e0a653")
const BONE = Color("f3e1bd")
const OXIDE = Color("426668")
const STEEL = Color("737d90")
const NAIL = Color("343139")
const RUST = Color("954827")
const CLAY = Color("b9724c")

# Transform assembled pieces without projecting their UVs again.
var frame = Transform3D.IDENTITY


func vertex(p: Vector3, n: Vector3, dye: Color, kind: int, uv: Vector2, weight = 0.):
	if frame != Transform3D.IDENTITY:
		p = frame * p
		n = (frame.basis * n).normalized()
	super.vertex(p, n, dye, kind, uv, weight)


# A segmented barrel vault. Each voussoir is a tapered solid, not a flat decal.
func arch(p, rx, ry, width, thickness, hue, yaw = 0., count = 13, kind = STONE, raised_key = true):
	var axis = X.rotated(UP, yaw)
	var facing = Z.rotated(UP, yaw)
	for j in count:
		var key = raised_key and j * 2 == count - 1
		var foot = []
		var top = []
		var w = width * (1.29 if key else 1.)
		var half = thickness * .5 + (.046 if key else 0.)
		var dye = tint(hue, 1.12 if key else .96 + vary(.095))
		for a in [PI * (j + .013) / count, PI * (j + .987) / count]:
			var center = p + axis * rx * cos(a) + UP * ry * sin(a)
			var dir = (axis * cos(a) + UP * sin(a)).normalized()
			var edge = center + dir * w
			foot.append(center)
			top.append(edge)
		var out = facing * half
		var ring = [foot[0], top[0], top[1], foot[1]]
		for i in 4:
			var k = (i + 1) % 4
			quad(
				ring[i] + out,
				ring[i] - out,
				ring[k] - out,
				ring[k] + out,
				tint(dye, .75 if i == 3 else .94),
				kind
			)
		var rim = []
		for i in 4:
			var center = (foot[0] + foot[1] + top[0] + top[1]) * .25
			rim.append(ring[i].lerp(center, .114) + out + facing * .022)
		for i in 4:
			var k = (i + 1) % 4
			quad(ring[i] + out, ring[k] + out, rim[k], rim[i], tint(dye, 1.08), kind)
		quad(rim[0], rim[1], rim[2], rim[3], dye, kind)
		quad(ring[3] - out, ring[2] - out, ring[1] - out, ring[0] - out, dye, kind)


# A wave-cut strip or shield field, with its fixed edge on the bar.
func banner(p, width, length0, hue, yaw = 0., kind = CLOTH, tail = .14):
	var dir = X.rotated(UP, yaw)
	var normal = Z.rotated(UP, yaw)
	var grid = []
	var cols = 8
	var rows = 7
	for j in rows + 1:
		var v = float(j) / rows
		var strip = []
		for i in cols + 1:
			var u = float(i) / cols
			var phase = (u * 2.21 + v * .34) * TAU
			var pleat = (sin(phase) * .052 + .085 * v) * width
			var point = p + dir * width * ((u - .5) * (1. - v * .068) + .075 * v * v) + normal * pleat
			point -= UP * v * length0 * (1. + tail * (1. - absf(u - .5) * 2.) + .018 * cos(phase))
			strip.append([point, (normal - dir * .46 * cos(phase)).normalized(), Vector2(u, v)])
			if i and j:
				for cell in [grid[i - 1], strip[i - 1], strip[i], grid[i - 1], strip[i], grid[i]]:
					var uv = cell[2]
					var seam = uv.x < .05 or uv.x > .95 or uv.y > .99
					vertex(cell[0], cell[1], tint(hue, 1. - .16 * float(seam)), kind, uv, uv.y)
		grid = strip


# A ring in an arbitrary plane with continuous normals around its section.
func hoop(p, axis, r, tube, dye, kind = METAL, count = 24, facets = 6, oval = 1., start = 0., angle = TAU):
	var n = axis.normalized()
	var ex = X if absf(n.x) < .91 else Z
	ex = (ex - n * ex.dot(n)).normalized()
	var ey = n.cross(ex)
	var prev = []
	for j in count + 1:
		var a = start + angle * j / count
		var center = p + r * (ex * cos(a) + ey * oval * sin(a))
		var radial_dir = (ex * oval * cos(a) + ey * sin(a)).normalized()
		var section = []
		for k in facets:
			var b = TAU * k / facets
			var d = radial_dir * cos(b) + n * sin(b)
			section.append([center + d * tube, d, Vector2(float(j) / count, float(k) / facets)])
		if j:
			for k in facets:
				var i = (k + 1) % facets
				for pair in [prev[k], section[k], section[i], prev[k], section[i], prev[i]]:
					vertex(pair[0], pair[1], dye, kind, pair[2])
		prev = section


func disc(center, axis, r, thick, dye, kind = METAL, sides = 16):
	rod(center - axis * thick * .5, center + axis * thick * .5, r, r, dye, kind, sides)


# Revolve a profile of (radius, height) around a vertical axis.
func turn(p, profile, tone, kind = STONE, sides = 12, phase = 0.):
	var prior = []
	for k in profile.size():
		var ring = []
		var v = profile[k]
		for j in sides:
			ring.append(p + radial(phase + TAU * j / sides) * v[0] + UP * v[1])
		if k == 0:
			cap(ring, tint(tone, .78), kind, true)
		else:
			join(prior, ring, tint(tone, v[2] if v.size() > 2 else 1.), kind)
		prior = ring
	cap(prior, tint(tone, 1.1), kind)


# A polygonal rock, root or snowbank with a directional cut and a stable crown.
func ledge(p, r, h, hue, kind = CLIFF, count = 9, tilt = Vector3.ZERO, cut = .19):
	var edges = []
	var phase = vary(.53)
	for i in count:
		var dir = radial(i * TAU / count + phase + vary(.08))
		edges.append(dir * r * (1. + vary(cut)))
	var prev = []
	for tier in [Vector2(0., 1.07), Vector2(.47, 1.), Vector2(.82, .95), Vector2(1., .71)]:
		var ring = []
		for edge in edges:
			var shift = vary(.039) * minf(h, 1.) * tier.x
			ring.append(p + edge * tier.y + UP * (h * tier.x + shift) + tilt * tier.x)
		if not prev.is_empty():
			join(prev, ring, tint(hue, .57 + .437 * tier.x), kind)
		else:
			cap(ring, tint(hue, .58), kind, true)
		prev = ring
	cap(prev, tint(hue, 1.07), kind)


# Atlas corners are inset per cutout, including the transparent gap in row two.
func folio(p, across, rise, cell, tone = Color.WHITE, curve0 = .146):
	var frame = [
		Rect2(.002, .019, .497, .419),
		Rect2(.5, .018, .499, .435),
		Rect2(.001, .495, .494, .50),
		Rect2(.498, .496, .5, .495)
	][cell]
	var front = across.cross(rise).normalized()
	var crown = p + front * curve0 * across.length()
	var corners = [
		p + (rise - across) * .5,
		p + (rise + across) * .5,
		p + (-rise + across) * .5,
		p - (rise + across) * .5
	]
	for j in 4:
		for k in [j, (j + 1) % 4]:
			var n = (front + (corners[k] - p).normalized() * .37).normalized()
			var tex = frame.position + frame.size * Vector2(float(k == 1 or k == 2), float(k >= 2))
			vertex(corners[k], n, tone, SEASON, tex, 1. if k < 2 else .1)
		vertex(crown, front, tone, SEASON, frame.get_center(), .47)


func plume(p, r, cell = 1, dye = Color.WHITE, amount = 5):
	for j in amount:
		var a = j * 2.4
		var point = p + (radial(a) * vary(.47) + UP * vary(.28)) * r
		var side = X.rotated(UP, vary(.87)).rotated(Z, vary(.36))
		var height = (UP - Z * (.74 + vary(.57))).normalized()
		var scale0 = r * (1.67 + vary(.27))
		folio(point, side * scale0, height * scale0 * .865, cell, tint(dye, 1. + vary(.12)))


func crown_tree(p, h, r, cell, shade = Color.WHITE, lean = 0.):
	var bend = X * lean
	var crown = p + UP * h * .75 + bend
	sweep(
		[p - UP * .28, p + UP * h * .35 + X * .16, crown - X * .13, crown + UP * h * .18],
		[r * .19, r * .138, r * .081, .03],
		BEAM,
		BARK,
		8,
		2,
		.37,
		.086
	)
	for i in 5:
		var tip = crown + radial(i * 2.4) * r * (.68 + vary(.24)) + UP * r * vary(.43)
		var foot = p + UP * h * (.31 + .049 * i) + bend * .53
		sweep([foot, foot.lerp(tip, .56) - UP * .151, tip], [r * .099, r * .061, .021], BEAM, BARK, 6, 2)
		plume(tip, r * (.83 + vary(.14)), cell, tint(shade, .975 + vary(.13)), 4)
	plume(crown + UP * r * .6, r * 1.04, cell, shade, 5)


func rivet(p, r = .031, axis = Z, dye = GOLD):
	rod(p - axis * r * .38, p + axis * r * .68, r, r * .68, dye, METAL, 6)


func cable(p, q, sag, thick, dye = BEAM, kind = WOOD):
	curve([p, p.lerp(q, .5) - UP * sag, q], thick, dye, kind, 6, 5)


func contour(p, points, hue, kind = METAL, thickness = .022):
	# Relief in the XY plane. The order may be clockwise or counterclockwise.
	var ring = []
	for pt in points:
		ring.append(p + X * pt[0] + UP * pt[1])
	var center = Vector3.ZERO
	for a in ring:
		center += a
	center /= ring.size()
	for j in ring.size():
		var next = (j + 1) % ring.size()
		var out = Z * thickness
		var a = ring[j]
		var b = ring[next]
		var flip = (a - center).cross(b - center).z < 0.
		triangle(center + out, a + out, b + out, hue, kind, flip)
		quad(a, b, b + out, a + out, tint(hue, .71), kind, flip)


func column_cap(p, r, dye, stripe):
	column(p - UP * .054, r * 1.1, .113, dye, STONE, 10, .91)
	column(p + UP * .059, r * .95, .035, stripe, METAL, 10)
	column(p + UP * .094, r * .786, .093, dye, STONE, 10, .06)


func tiled_cone(p, r, h, tiles, trim, courses = 4, sides = 10, flare = .12):
	for tier in courses:
		var v = tier / float(courses)
		var t = (tier + 1.) / courses
		var lo = r * ((1. - v) * (1. - flare * v) + .055)
		var hi = r * ((1. - t) * (1. - flare * t) + .01)
		var foot = p + UP * h * v
		var dye = tint(tiles, .78 + .29 * t)
		column(foot, lo, .06, trim, METAL, sides, .986)
		column(foot + UP * .051, lo * .984, h / courses + .019, dye, TILE, sides, hi / (lo * .984))
		for j in sides:
			var a = j * TAU / sides
			rod(
				foot + radial(a) * lo,
				foot + UP * (h / courses + .065) + radial(a) * hi,
				.031,
				.017,
				trim,
				METAL,
				4,
				false
			)
	column(p + UP * (h - .01), .1, .23, trim, METAL, 8, .34)


# A compact cluster of curved puffs entirely outside the board. The time-varying
# phase rides the geometry, so the CPU never creates particles in a game loop.
func vapour(center, diameter, amount, dye, kind = FIRE):
	for j in amount:
		var normal = Vector3(.0, .45, 1.).normalized()
		var p = center + X * vary(diameter * .254) + Z * vary(diameter * .217)
		var width = diameter * (.78 + vary(.17))
		var height = diameter * (.996 + vary(.171))
		var phase0 = (j + rng.randf() * .381) / amount
		for pt in [
			Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)
		]:
			vertex(
				p + X * width * pt.x + (UP - Z * .45) * pt.y * height,
				normal,
				tint(dye, .894 + vary(.088)),
				kind,
				pt,
				phase0
			)
