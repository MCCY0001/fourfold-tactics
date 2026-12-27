extends "res://tools/grove/trees.gd"
## Sculpted banks and three catch basins. Each fall has its own curled
## crest, raised outer streaks and a footprint in the pool below.
const LAKE = -1.43
const SCREE = Color("747370")
const WET = Color("475559")
const GREEN = Color("8eaa49")
const COOL = Color("437576")


func stone(p, r, h, dye, grass = true, count = 8):
	var plan = []
	var phase = vary()
	var tilt = Vector3(vary(.14), 0., vary(.16))
	for i in count:
		var dir = radial(TAU * i / count + phase + vary(.113))
		plan.append(dir * (1. + vary(.209)) * r)
	var lower = []
	for t in [0., .2, .68, .88, 1.]:
		var ring = []
		var factor = 1.09 if t < .4 else (1. if t < .8 else (.841 if t < .96 else .638))
		for i in count:
			var v = plan[i] * factor
			var top = h * t + (v.dot(tilt) + vary(.068) * minf(h, 1.)) * t
			ring.append(p + v + Vector3(.109 * h * t, top, -.018 * t * h))
		if not lower.is_empty():
			join(lower, ring, tint(dye, .55 + .46 * t), CLIFF)
		lower = ring
	cap(lower, dye, CLIFF)
	if not grass:
		return
	var lip = []
	var tuft = []
	for v in lower:
		var center = p + UP * h
		lip.append(center + (v - center) * 1.32 - UP * (.046 + vary(.083)) * minf(h, 1.))
		tuft.append(center + (v - center) * .819 + UP * .051)
	join(lip, tuft, tint(GREEN, .74), MOSS)
	cap(tuft, tint(GREEN, 1. + vary(.14)), MOSS)


func shelf(center, size, hue, cover = true, detail = 0):
	var p = Vector3(center.x, -2.62, center.z)
	stone(p, size, center.y + 2.62, hue, cover, 9)
	var peak = center + X * (.109 * (center.y + 2.62))
	if detail > 0:
		for i in detail:
			var q = peak + radial(i * 2.43) * size * .42
			fern(q, (.51 + vary(.159)) * minf(1.5, size.x * 2.), Color("bed78f"), vary(.87))
		if detail >= 2:
			flowers(peak + Z * size.z * .32, .27, CORAL if detail % 2 else WHITE, 5)
	if detail >= 3:
		ivy(peak + Z * size.z * .769, .779 + vary(.326), 0., Color("bcdfac"))


func banks():
	# The canal remains continuous beneath both walkways and the east star pier.
	for p in [
		[-8.9, .32, -3.68, 2.48, 1.86, 2],
		[-7.19, -.04, -2.74, 1.74, 1.53, 2],
		[-5.99, -.26, -1.65, 1.36, 1.6, 4],
		[-6.78, -.31, -.33, 1.52, 1.36, 4],
		[-8.81, .522, -1.19, 1.56, 1.17, 3],
		[-8.71, -.311, .09, 1.41, 1.17, 1],
		[-7.74, -.227, 3.81, 1.731, 1.309, 4],
		[-9.02, .038, 4.49, 1.928, 1.569, 1],
		[-6.913, -.48, 5.49, 1.351, 1.67, 1],
		[-8.31, -.14, 6.047, 1.671, 1.41, 4],
		[-9.57, .196, 6.738, 1.803, 1.433, 4],
		[-6.76, -.79, 6.971, .854, .884, 2],
		[-7.99, -.45, 8.03, 1.592, 1.32, 3],
		[-8.14, -.62, 9.84, 1.832, 1.551, 2],
		[5.1, .026, -3.06, .701, 1.22, 2],
		[5.54, -.26, -.614, .707, .843, 2],
		[5.94, -.15, -1.87, .634, .884, 2],
		[7.63, -.39, -1.329, .673, .865, 2],
		[8.92, -.374, -.913, 1.16, 1.446, 2],
		[9.994, .087, -.364, 1.5, 1.841, 3],
		[9.61, .54, 2.976, 1.474, 1.127, 4],
		[8.852, .267, 3.744, 1.148, 1.24, 3],
		[9.019, .041, 5.177, 1.317, 1.184, 3],
		[8.514, -.615, 6.18, 1.395, 1.072, 2],
		[7.391, -.759, 7.37, 1.279, .831, 3],
		[8.191, -.522, 8.816, 1.7, 1.72, 3],
		[6.052, -1.032, 8.62, .776, .579, 2],
		[6.43, -.94, -5.35, 2.26, 2.226, 2],
		[5.14, -.28, -4.63, .826, 1.242, 2],
		[7.46, .726, -5.69, .727, 1.359, 0],
		[8.69, 1.131, -6.556, 1.296, .921, 1],
		[9.51, 2.24, -3.87, 1.33, 1.787, 2],
		[8.76, 3.68, -4.057, 1.07, 1.377, 2],
		[10.26, 4.71, -2.752, 1.208, 1.973, 4],
		[9.51, 2.394, -1.998, .573, .731, 3],
		[8.008, 2.61, -3.329, .618, 1.083, 2],
		[8.092, .832, -2.887, .473, .767, 1],
		[9.414, .972, -1.132, .708, .832, 2],
		[5.593, -.437, 5.061, .394, .538, 1],
		[7.478, -.516, 5.491, .547, .579, 2],
		[5.07, -.828, 5.939, .511, .472, 1],
	]:
		shelf(Vector3(p[0], p[1], p[2]), Vector3(p[3], 1., p[4]), pick([SCREE, WET, BASALT]), true, p[5])
	for s in [-1, 1]:
		for j in 10:
			var q = Vector3(s * (10.288 + vary(.46)), vary(.77), -8.61 + 2.112 * j)
			shelf(q, Vector3(1.559, 1., 1.684), WET, true, 1)
			if j == 5 or (s > 0 and j in [3, 4, 6, 7, 8]):
				continue
			var h = 2.856 + vary(.776)
			distant_tree(q, h, 1.071 + vary(.44), Color("aec387"))
		for j in 14:
			var p = Vector3(s * (5.307 + vary(.321)), LAKE - .29, vary(5.8))
			if absf(p.z - 1.1) < .814:
				continue
			var size = rng.randf_range(.166, .476)
			stone(p, Vector3(size, 1., size * .813), .32 + size, pick([SCREE, WET]), true, 6)
			if j % 3 == 1:
				fern(p + UP * (size + .03), size * 1.34)
		shelf(Vector3(s * 4.8, -.08, -7.871), Vector3(2.552, 1., 2.309), BASALT, true, 3)
		for j in 5:
			var q = Vector3(s * (5.251 + vary(.304)), .31 + vary(.27), -6. - .53 * j)
			shelf(q, Vector3(.971, 1., .84), SCREE, true, 2)
	for p in [Vector3(-1.6, .137, -9.44), Vector3(.3, .141, -9.26), Vector3(1.97, .163, -9.57)]:
		stone(p - UP * 2.56, Vector3(1.72, 1., 1.68), 2.49, WET, false)
	# Small exposed lights on the banks accent the low, cool water.
	for p in [
		Vector3(7.95, -.323, 4.67),
		Vector3(5.327, -.694, 3.92),
		Vector3(-5.67, -.22, 4.67),
		Vector3(-8.71, .21, 5.12),
		Vector3(9.37, .69, 3.327)
	]:
		fern(p, .991, Color("cfdd96"))
		flowers(p, .331, CORAL, 8)
	# Horizontal cuts break up the escarpment by the falling water.
	for p in [
		Vector3(7.44, .728, -1.109),
		Vector3(8.913, .828, -1.34),
		Vector3(8.511, -.381, -.174),
		Vector3(5.749, -.304, 5.314),
		Vector3(7.253, -.361, 5.102)
	]:
		stone(p - UP * 1.65, Vector3(.491, 1., .624), 1.76, BASALT, true)
		fern(p + UP * .136, .663, Color("a6c08a"))
		ivy(p + Z * .391, .655, -.09, Color("bbcf86"))
	for j in 7:
		var p = Vector3(8.375 + vary(.14), 3.15 - j * .436, -3.031 + j * .121)
		stone(p - UP * .58, Vector3(1.096, 1., .713), .611, WET, j % 2 == 0)
	for p in [
		Vector3(6.99, -.751, .04),
		Vector3(6.48, -.782, -.11),
		Vector3(8.4, -.48, -.59),
		Vector3(6.81, -.529, 4.36),
		Vector3(5.872, -.427, 4.16),
		Vector3(7.53, -.667, 4.56)
	]:
		stone(p - UP * 1.1, Vector3(.696, 1., .784), 1.131, BASALT, true)
	# The south pool is open in front of the stair. Stones fall away into the water.
	for s in [-1, 1]:
		for j in 12:
			var p = Vector3(s * (1.41 + vary(.321) + j * .269), LAKE - .281, 5.734 + vary(.836))
			if absf(absf(p.x) - 2.6) < .59:
				continue
			var r = rng.randf_range(.21, .587)
			stone(p, Vector3(r, 1., r * .791), .315 + r * .94, SCREE, j % 4 != 0)
			if j % 2 == 0:
				fern(p + UP * (.32 + r * .91), .584)
	for j in 29:
		var p = Vector3(vary(6.81), LAKE - .198, 8.65 + vary(1.483))
		if p.x < -4.0:
			continue
		var r = rng.randf_range(.092, .355)
		stone(p, Vector3(r, 1., r * .772), .18 + r * .533, WET, j % 4 == 0, 6)
	for p in [
		Vector3(-6.58, LAKE, 7.927),
		Vector3(1.94, LAKE, 7.112),
		Vector3(3.378, LAKE, 8.247),
		Vector3(-3.39, LAKE, 8.101),
		Vector3(5.029, LAKE, 6.931),
		Vector3(-5.42, LAKE, 2.711)
	]:
		lilies(p)
	for i in 33:
		var p = Vector3(pick([-1, 1]) * (5.573 + rng.randf() * 3.251), vary(1.71) + 1.59, vary(5.651))
		var size = .029 + vary(.017)
		var n = Vector3(0., .622, .784)
		for j in 6:
			var k = radial(j * TAU / 6.)
			var q = radial((j + 1) * TAU / 6.)
			for v in [O, k, q]:
				vertex(
					p + (X * v.x + (UP - Z * .55) * v.z) * size,
					n,
					Color("ffe174"),
					MOTE,
					Vector2(v.x, v.z),
					i * .18
				)

	# Rock shelves split the spring from the flood channel of the old causeway.
	for p in [
		Vector3(8.91, 1.41, -1.52),
		Vector3(8.646, .184, -.68),
		Vector3(7.767, .765, -1.788),
		Vector3(9.28, 2.572, -2.24),
		Vector3(8.16, 3.189, -3.284),
		Vector3(9.26, 3.517, -2.741)
	]:
		stone(p - UP * .873, Vector3(.58, 1., .527), .906, SCREE, true)
		fern(p + UP * .112, .756, Color("e4dea4"))
	for p in [
		Vector3(9.12, .713, 2.674),
		Vector3(8.964, .406, 4.11),
		Vector3(7.49, -.342, 5.413),
		Vector3(-6.956, -.096, 5.113),
		Vector3(-6.331, -.458, 6.741),
		Vector3(-5.337, -.211, -2.48)
	]:
		flowers(p, .244, Color("ff8557"), 8)
		fern(p, .796, Color("f1e7b5"))
	# Different heights avoid the regular outline of identical distant crowns.
	for p in [
		Vector3(9.536, 3.191, -3.029),
		Vector3(10.41, 2.636, -3.111),
		Vector3(8.656, 3.976, -4.132),
		Vector3(10.65, 4.441, -2.652)
	]:
		ivy(p, .943 + vary(.193), -.17, Color("b8d1a2"))
		mossy(p, .841)
	for i in 14:
		var center = Vector3((5.57 + rng.randf() * 2.321) * pick([-1., 1.]), vary(1.) + 2.619, vary(4.96))
		var span = X.rotated(UP, vary(.77))
		var stem = (UP - Z * .938).rotated(Z, vary(.686))
		var tone = pick([Color("c9cd62"), Color("88b34b"), Color("f2a643")])
		for s in [-1, 1]:
			for d in [Vector2(0., -1.), Vector2(0., 1.), Vector2(s, -.219)]:
				vertex(center + span * d.x * .046 + stem * d.y * .082, UP, tone, DRIFT, d, i * .618)


func lilies(center):
	for i in 8:
		var p = center + radial(i * 2.4) * (.113 * i) + UP * (.019 + .004 * i)
		var r = rng.randf_range(.141, .308)
		var dye = pick([Color("589455"), Color("a6bd4c"), Color("528466")])
		var angle = vary(PI)
		for j in 11:
			var a = p + radial(angle + j * TAU / 12.) * r
			var b = p + radial(angle + (j + 1) * TAU / 12.) * r
			triangle(p, b, a, tint(dye, .9 + vary(.09)), LEAF)
			quad(a, b, b + UP * .01, a + UP * .01, LICHEN, LEAF)
	for i in 12:
		var dir = radial(i * 2.4)
		leaf(center + UP * .069, center + dir * (.231 - i * .011) + UP * (.131 + i * .013), .057, WHITE, LAMP)
	column(center + UP * .131, .074, .114, Color("ffac32"), LAMP, 6)


func pool(p, half_size):
	var points = []
	var tex = []
	for v in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		points.append(p + Vector3(v.x * half_size.x, 0., v.y * half_size.y))
		tex.append(v)
	panel(points, [UP, UP, UP, UP], [COOL, COOL, COOL, COOL], tex, POOL)


# Distance along the sheet is continuous even over the two steps. A separate
# aeration channel lifts the colour at each lip and at the plunge pools.
func ribbon(path, widths, foam, yaw):
	var across = X.rotated(UP, yaw)
	var forward = Z.rotated(UP, yaw)
	var last = []
	var v = 0.
	for j in path.size():
		var row = []
		var prev = v
		if j:
			v += path[j - 1].distance_to(path[j])
		for k in 21:
			var u = k / 20.
			var ruffle = .037 * sin(k * 3.847 + v * 1.57) + .019 * cos(k * 5.3 + v * .166)
			var p = path[j] + forward * ruffle * widths[j] - UP * ruffle * .28
			p += across * ((u - .5) * widths[j] + .033 * sin(v * 3. + u * 9.))
			row.append(p)
			if not j or not k:
				continue
			var uv = Vector2(u, v)
			var st = Vector2((k - 1) / 20., prev)
			panel(
				[last[k - 1], last[k], row[k], row[k - 1]],
				[forward, forward, forward, forward],
				[COOL, COOL, COOL, COOL],
				[st, Vector2(u, prev), uv, Vector2(st.x, v)],
				FALL,
				[foam[j - 1], foam[j - 1], foam[j], foam[j]]
			)
		last = row


func splash(end, width, yaw, on_lake = true):
	var across = X.rotated(UP, yaw)
	var forward = Z.rotated(UP, yaw)
	# Small broken arcs on the water and beads at the impact, never a billboard.
	if on_lake:
		for j in 4:
			var start = -.16 + j * .98 + vary(.22)
			var angle = .597 + vary(.14)
			var radius = .36 + vary(.111)
			for i in 11:
				var a = start + angle * i / 11.
				var b = start + angle * (i + 1) / 11.
				var da = across * cos(a) * width * 1.61 + forward * sin(a) * .68
				var db = across * cos(b) * width * 1.61 + forward * sin(b) * .68
				var p = end + UP * .021
				panel(
					[p + da * radius, p + da * (radius + .034), p + db * (radius + .034), p + db * radius],
					[UP, UP, UP, UP],
					[COOL, COOL, COOL, COOL],
					[
						Vector2(i / 11., 0.),
						Vector2(i / 11., 1.),
						Vector2((i + 1) / 11., 1.),
						Vector2((i + 1) / 11., 0.)
					],
					FOAM,
					[-1. - j, -1. - j, -1. - j, -1. - j]
				)
	for k in 29:
		var q = (k / 28. - .5) * width
		var dist = vary(.088)
		var p = end + across * q + forward * dist + UP * .026
		var size = (.056 + vary(.035)) * minf(1., width * 1.47)
		if k % 3 == 1:
			p += forward * .083 + UP * (.074 + vary(.036))
			size *= .46
		for j in 6:
			var a = radial(j * TAU / 6.)
			var b = radial((j + 1) * TAU / 6.)
			for dir in [O, a, b]:
				var lift = 1. - dir.length()
				vertex(
					p + (across * dir.x + forward * dir.z) * size + UP * size * lift,
					UP,
					Color("b4f4ee"),
					FOAM,
					Vector2(dir.x, dir.z),
					k * .591
				)


func fall(top, width, drop, run, yaw):
	var forward = Z.rotated(UP, yaw)
	var steps = [
		Vector2(-.44, .0),
		Vector2(-.11, .0),
		Vector2(.045, .014),
		Vector2(.166, .074),
		Vector2(.28, .203),
		Vector2(.39, .48),
		Vector2(.54, .87),
		Vector2(.61, 1.04)
	]
	var path = []
	var widths = []
	for r in steps:
		path.append(top + forward * r.x * run - UP * (r.y * drop))
		widths.append(width * (.955 + r.y * .15))
	ribbon(path, widths, [.21, .42, .64, .36, .07, 0., .23, .78], yaw)
	splash(top - UP * drop + forward * run * .576, width, yaw)


func spring():
	var course = [
		Vector3(8.661, 3.206, -2.764),
		Vector3(8.493, 3.287, -2.241),
		Vector3(8.406, 3.255, -2.037),
		Vector3(8.362, 3.154, -1.854),
		Vector3(8.229, 2.783, -1.619),
		Vector3(8.14, 2.119, -1.406),
		Vector3(8.055, 1.131, -1.219),
		Vector3(8.043, .889, -1.101),
		Vector3(8.073, .82, -.89),
		Vector3(8.106, .806, -.691),
		Vector3(8.06, .753, -.529),
		Vector3(7.95, .397, -.323),
		Vector3(7.806, -.359, -.19),
		Vector3(7.736, -.488, -.083),
		Vector3(7.62, -.522, .082),
		Vector3(7.56, -.6, .26),
		Vector3(7.48, -.97, .491),
		Vector3(7.378, LAKE - .08, .807)
	]
	ribbon(
		course,
		[
			1.13,
			1.16,
			1.18,
			1.16,
			1.21,
			1.17,
			1.196,
			1.31,
			1.284,
			1.207,
			1.191,
			1.18,
			1.153,
			1.166,
			1.084,
			1.019,
			1.021,
			1.164
		],
		[.0, .38, .71, .41, .12, .0, .13, .92, .48, .24, .37, .12, .06, .78, .29, .19, .13, .77],
		-.397
	)
	splash(course[7], 1.071, -.411, false)
	splash(course[13], .966, -.353, false)
	splash(Vector3(7.398, LAKE, .782), 1.13, -.31)


func water():
	pool(Vector3(0., LAKE, 8.85), Vector2(35., 21.15))
	# A natural spring in the cliff and the two low lips beside the east pier.
	spring()
	pool(Vector3(6.467, -.37, 4.379), Vector2(.471, .71))
	fall(Vector3(6.476, -.358, 5.154), 1.196, 1.066, 1.21, -.102)
	# Recessed outflows and the long white run under the high bridge.
	for s in [-1, 1]:
		fall(Vector3(2.61 * s, -.56, 4.997), .434, .88, .51, 0.)
	for i in 6:
		fall(Vector3((i - 2.5) * .985, .152, -8.16), 1.08, 1.59, 1.106, .018)
