extends "res://tools/grove/trees.gd"
## A dry path behind the cascade. The pointed lintel, culverts and gate
## pier share the same profile. The waymark was carved on both jambs.
const PORTAL = Vector3(6.49, .107, -1.28)
const ANGLE = -.136
const PALE = Color("ddcfad")
const GRAY = Color("929385")
const DAMP = Color("526061")
const STRAP = Color("afa275")
const END = 4.5
const SHORT = 22.5 / 7.
const COPING = Color("b8b29b")


func jamb(p, height, width, depth, yaw):
	var f = Z.rotated(UP, yaw)
	slab(p + UP * .268, width * 1.28, .32, depth * 1.25, ASH, .047, yaw)
	slab(p + UP * .371, width * 1.18, .106, depth * 1.17, CHALK, .024, yaw)
	for i in 3:
		var h = (height - .528) / 3.
		slab(
			p + UP * (.371 + h * (i + 1)),
			width + vary(.02),
			h - .008,
			depth,
			tint(ASH, 1. + vary(.128)),
			.016,
			yaw
		)
	slab(p + UP * (height - .108), width * 1.19, .07, depth * 1.16, PALE, .014, yaw)
	slab(p + UP * height, width * 1.29, .118, depth * 1.25, COPING, .024, yaw)
	var v = p + f * (depth * .5 + .008)
	var side = X.rotated(UP, yaw)
	for s in [-1, 1]:
		curve(
			[
				v + UP * .377,
				v + UP * .63 + side * s * .135,
				v + UP * (height - .299) + side * s * .1,
				v + UP * (height - .16)
			],
			.026,
			CHALK,
			STONE,
			5,
			3
		)


func arcpoint(p, axis, span, rise, s, t):
	return p + axis * s * span * (1. - t * (.12 + .88 * t)) + UP * rise * t


func pointed(p, span, rise, width, thick, yaw, count = 7):
	var x = X.rotated(UP, yaw)
	var face = Z.rotated(UP, yaw)
	for s in [-1, 1]:
		for i in count:
			var a = (i + .006) / count
			var b = (i + .994) / count
			var outer = width * (1. + vary(.041))
			var offset = face * vary(.016)
			var a0 = arcpoint(p + offset, x, span, rise, s, a)
			var b0 = arcpoint(p + offset, x, span, rise, s, b)
			var a1 = arcpoint(p + offset, x, span + outer, rise + outer * 1.29, s, a)
			var b1 = arcpoint(p + offset, x, span + outer, rise + outer * 1.29, s, b)
			var tint0 = tint(COPING, 1. + vary(.15))
			var front = face * thick * .5
			var ring = [a0, a1, b1, b0] if s > 0 else [a0, b0, b1, a1]
			var center = (a0 + b0 + a1 + b1) * .25
			for k in 4:
				var q = ring[k]
				var r = ring[(k + 1) % 4]
				var inner0 = q.lerp(center, .102)
				var inner1 = r.lerp(center, .102)
				var lip = face * .032
				quad(q - front, r - front, r + front, q + front, tint0)
				quad(q + front, r + front, inner1 + front + lip, inner0 + front + lip, tint(tint0, 1.14))
				triangle(inner0 + front + lip, inner1 + front + lip, center + front + lip, tint0)
				triangle(q - front, center - front, r - front, tint0)
		for k in [0., 1.]:
			var curve0 = []
			for i in 14:
				curve0.append(
					arcpoint(
						p + face * (thick * .5 + .042),
						x,
						span + width * k,
						rise + width * 1.29 * k,
						s,
						i / 13.
					)
				)
			curve(curve0, width * .078, PALE, STONE, 6, 1)


func masonry_mark(p, size, yaw):
	var right = X.rotated(UP, yaw)
	var n = Z.rotated(UP, yaw)
	for s in [-1, 1]:
		var line = []
		for q in [Vector2(0., .07), Vector2(.21, .38), Vector2(.174, .59), Vector2(0., .913)]:
			line.append(p + (right * q.x * s + UP * q.y) * size)
		curve(line, .049 * size, PALE, STONE, 6, 5)
		line = []
		for q in [
			Vector2(.0, .071),
			Vector2(.317, .029),
			Vector2(.569, .193),
			Vector2(.689, .381),
			Vector2(.373, .403),
			Vector2(.184, .307),
			Vector2(.0, .071)
		]:
			line.append(p + (right * q.x * s + UP * q.y) * size)
		curve(line, .046 * size, PALE, STONE, 6, 4)
		curve(
			[
				p + UP * size * .09,
				p + (right * s * .35 + UP * .218) * size,
				p + (right * s * .674 + UP * .373) * size
			],
			.019 * size,
			STRAP,
			METAL,
			5,
			2
		)
		curve(
			[p, p + (right * .073 * s - UP * .142) * size, p - UP * .368 * size],
			.036 * size,
			CHALK,
			STONE,
			5,
			3
		)
	rod(p - n * .028, p + n * .08, .121 * size, .056 * size, JADE, TILE, 6)


func pass_gate():
	var rot = Basis(UP, ANGLE)
	var x = rot.x
	var front = rot.z
	var p = PORTAL
	# A second, broken portal recedes up the same paved road.
	for i in 16:
		var y = .091 + maxf(0., i - 4.) * .057
		var center = p + front * (1.758 - i * .516) + UP * (y - .104)
		var width = 1.92 - .04 * i
		var seam = vary(.314)
		for s in [-1, 1]:
			var w = width * .5 + seam * s
			var q = center + x * s * (width - w) * .5
			slab(q, w - .012, .29, .51, tint(ASH, 1. + vary(.14)), .023, ANGLE)
			slab(center + x * s * (width * .5 + .112) + UP * .069, .236, .42, .514, DAMP, .025, ANGLE)
		slab(center - UP * .19, width + .17, 2.21, .522, BASALT, .02, ANGLE)
	for s in [-1, 1]:
		var base = p + x * s * 1.09
		jamb(base, 1.31, .51, .89, ANGLE)
		var rear = base - front * 1.25
		jamb(rear, 1.26, .488, .691, ANGLE)
		for i in 3:
			slab(base - front * .64 + UP * (.44 * i + .43), .46, .431, 1.01, GRAY, .023, ANGLE)
		for j in 4:
			var q = base + x * s * (.19 + .047 * j) - front * (.855 + j * .639)
			var h = [2.34, 2.48, 2.14, 1.71][j] + vary(.227)
			for k in 5:
				slab(
					q + UP * (h * (k + 1.) / 5.),
					.556,
					h * .209,
					.69,
					tint(ASH, .84 + vary(.14)),
					.046,
					ANGLE + vary(.09)
				)
			mossy(q + UP * h, .92)
			if j == 0:
				ivy(q + UP * h + front * .348, .51 + vary(.19), ANGLE)
			var f = base + x * (.09 * s) + front * (.543 + .43 * j)
			slab(f + UP * (.63 - .117 * j), .63, .734, .475, GRAY, .045, ANGLE + vary(.071))
			if j in [0, 3]:
				mossy(f + UP * (.664 - .117 * j), .482 + vary(.15))
		slab(base - front * .61 + UP * 1.52, .578, .216, 1.126, ASH, .04, ANGLE)
		slab(base - front * .71 + UP * 1.89, .661, .391, 1.237, COPING, .03, ANGLE)
		ivy(base + UP * 2.26 + front * .451 + x * s * .155, 1.7 + vary(.38), ANGLE, Color("c7ce80"))
		ivy(base + UP * .63 + front * .951, .72, ANGLE)
		fern(base + front * .68, .66)
		flowers(base + front * .77, .242, WHITE, 5)
	pointed(p + UP * 1.31, .806, 1.076, .485, .939, ANGLE, 7)
	pointed(p + UP * 1.26 - front * 1.26, .812, 1.086, .45, .68, ANGLE, 6)
	for s in [-1, 1]:
		# The ridge is a thin carved hood; the arch below carries it.
		var brim = []
		for j in 8:
			var t = j / 7.
			brim.append(p + x * 1.44 * (1. - t * t) * s + UP * (1.46 + 1.92 * t) + front * .224)
		for j in 7:
			var a = brim[j]
			var b = brim[j + 1]
			quad(a, b, b - front * 1.92, a - front * 1.92, GRAY, STONE, s < 0)
			timber(a + front * .255, b + front * .255, .136, .115, CHALK, STONE)
			var f0 = arcpoint(p + UP * 1.31, x, .86, 1.129, s, j / 7.)
			var f1 = arcpoint(p + UP * 1.31, x, .86, 1.129, s, (j + 1) / 7.)
			quad(a + front * .18, b + front * .18, f1 + front * .404, f0 + front * .404, DAMP, STONE, s > 0)
			quad(f0, f0 - front * 1.33, f1 - front * 1.33, f1, GRAY, STONE, s < 0)
			if j in [1, 3, 5]:
				mossy(a + front * .07, 1.017)
			var spine = a.lerp(b, .5) - front * .67
			var tangent = (b - a).normalized()
			var ridge = Basis(tangent, front.cross(tangent) * s * -1., front)
			block(
				spine,
				Vector3(a.distance_to(b) * .991, .263, 1.721),
				tint(ASH, .89 + vary(.09)),
				.044,
				STONE,
				ridge
			)
			if j in [2, 3, 5, 6]:
				fern(spine + UP * .123, .97 + vary(.233), Color("c6d788"), vary(.52))
				mossy(spine + UP * .097, 1.143)
		if s < 0:
			ivy(brim[3] + front * .29, 1.323, ANGLE)
	masonry_mark(p + UP * 2.481 + front * .59, .911, ANGLE)
	for i in 3:
		fern(p + x * (1.14 + .319 * i) + front * (1.39 + .39 * i), .84)
	# The forest thins beyond the opening. A fragment stands at the bend.
	var q = p - front * 4.77 + UP * .46
	jamb(q - x * .93, 1.74, .494, .84, ANGLE)
	jamb(q + x * .93, 1.21, .453, .84, ANGLE)
	ivy(q - x * .93 + UP * 1.74 + front * .36, 1.43, ANGLE)
	for i in 4:
		slab(q - x * .92 + UP * (1.93 + .19 * i) + x * i * .074, .488, .244, .68, GRAY, .045, ANGLE)
	# Rain draining down the right pier feeds a short run of maidenhair.
	var sill = p + x * 1.12 + front * .567 + UP * 1.27
	ivy(sill, .837, ANGLE, Color("cae9a7"))
	flowers(sill + UP * .069, .172, WHITE, 5)
	flowers(p - x * 1.034 + front * .973 + UP * .563, .157, CORAL, 6)
	# Small wooden tally, hanging clear of the road from the left impost.
	var peg = p - x * .903 + front * .58 + UP * 1.476
	rod(peg - front * .25, peg + front * .12, .051, .041, BRONZE, METAL)
	var tag = peg + front * .079 - UP * .426
	for sign0 in [-1, 1]:
		rope(peg + front * .09, tag + UP * .134 + x * sign0 * .094, .023, .014, STRAP)
	block(tag, Vector3(.283, .423, .043), HONEY, .021, WOOD, rot)
	for side in [-1, 1]:
		timber(
			tag + front * .031 + UP * .126,
			tag + front * .03 + x * side * .108 - UP * .018,
			.038,
			.034,
			CHALK,
			METAL
		)
	timber(tag + front * .03 - UP * .128, tag + front * .032 + UP * .114, .032, .032, CHALK, METAL)


func parapet(p, side, size = 1.):
	var h = .319 * size
	column(p - UP * .23, .222 * size, .36 * size, GRAY, STONE, 8, .94)
	column(p + UP * (.13 * size), .269 * size, .124 * size, COPING, STONE, 8, .94)
	column(p + UP * (.252 * size), .251 * size, .052 * size, PALE, STONE, 8, .87)
	if side:
		column(p + UP * h, .105 * size, .043 * size, STRAP, METAL, 8, .72)


func sidewalls(start, end, count):
	for s in [-1, 1]:
		var pitch = (end - start) / count
		for i in count:
			var z = start + (i + .5) * pitch
			var p = Vector3(s * 4.697, .044, z)
			slab(p, .386, .198, pitch - .007, tint(COPING, 1. + vary(.069)), .033)
			for k in 4:
				slab(
					p - UP * (.184 + .385 * k) + X * s * vary(.04),
					.428,
					.38,
					pitch - .005,
					tint(GRAY, .96 + vary(.08) - k * .082),
					.032
				)
			if absf(z - 1.1) > .82 and (i + s) % 3 == 0:
				ivy(p + X * s * .188, .75 + vary(.15), PI * .5 * s, Color("c4d180"))
				for k in 4:
					var stem = p + X * s * .123 + Z * vary(.176)
					var tip = stem + X * s * vary(.086) + Z * vary(.12) + UP * (.046 + vary(.042))
					leaf(stem, tip, .069, tint(LICHEN, 1. + vary(.26)))


func front():
	var z = END + .195
	# An actual vaulted wall, with a shallow reveal in front of the dark channel.
	for s in [-1, 1]:
		var arch = Vector3(s * 2.61, -.97, z + .167)
		var edge = Vector3(s * 4.793, .001, z + .064)
		parapet(edge, true, .913)
		for j in 6:
			var x = (1.137 + .626 * j) * s
			slab(Vector3(x, .048, z), .621, .221, .397, tint(COPING, 1. + vary(.1)), .041)
			if j in [0, 5]:
				continue
			if j % 2 == 0:
				ivy(Vector3(x, .042, z + .172), .48 + vary(.19))
		for side in [-1, 1]:
			var p = arch + X * .737 * side
			slab(p, .335, .784, .49, GRAY, .043)
			slab(p - Z * .142 + UP * .84, .342, 1.593, .28, DAMP, .018)
			slab(p + UP * .105, .443, .142, .549, COPING, .026)
			for j in 4:
				for i in 2:
					var q = p + X * side * (.421 + i * .48) + UP * (.87 - j * .402)
					slab(q, .51, .399, .718, tint(GRAY, .96 + vary(.138)), .038)
		pointed(arch, .585, .54, .222, .456, 0., 5)
		slab(arch + UP * .825, 1.49, .198, .444, GRAY, .019)
		slab(arch + UP * .731 - Z * .246, 1.42, 1.517, .15, INK, .014)
		var key = arch + UP * .786 + Z * .244
		block(key, Vector3(.201, .194, .14), COPING, .022)
		rod(key + Z * .064, key + Z * .093, .061, .042, STRAP, METAL, 6)
		for side in [-1, 1]:
			quad(
				arch + X * side * .571,
				arch + UP * .544,
				arch + UP * .743,
				arch + X * side * .715 + UP * .736,
				GRAY,
				STONE,
				side < 0
			)
		ivy(edge + Vector3(s * -.48, -.055, .21), .815, 0., Color("bcdb8b"))
		fern(arch + Vector3(s * .85, -.079, .29), .61, Color("a8c770"))
	# Between the culverts the road runs down to a quay.
	for i in 10:
		var p = Vector3(0., .018 - i * .106, z - .057 + i * .209)
		slab(p, 1.548, .308, .268, tint(ASH, 1. + vary(.089)), .023)
		for s in [-1, 1]:
			var q = p + X * s * .841
			var raise = .006 if i == 0 else .203
			slab(q + UP * (raise - .052), .27, .673, .23, GRAY, .031)
			slab(q + UP * raise, .299, .102, .235, CHALK, .018)
			if i in [2, 9]:
				parapet(q + UP * .128, true, .83)
			if i in [4, 7]:
				mossy(q + UP * .182, .46)
	slab(Vector3(0., -1.006, z + 2.36), 2.32, .68, 1.237, GRAY, .084)
	for i in 5:
		slab(Vector3((i - 2) * .467, -.939, z + 2.35), .461, .151, 1.243, COPING, .016)
	for s in [-1, 1]:
		fern(Vector3(1.07 * s, -.927, z + 2.07), .64)
		flowers(Vector3(1.08 * s, -.936, z + 2.12), .204, WHITE, 4)
	# The lengthwise sleepers cross beneath the two runs of the jetty.
	for j in 2:
		var base = Vector3(-.817, -.963, 7.04) if not j else Vector3(-4.77, -.963, 7.859)
		var path = -X if not j else Z
		var across = Z if not j else X
		var count = 16 if not j else 23
		for side in [-1, 1]:
			var beam = base + across * .471 * side - UP * .146
			timber(beam - path * .13, beam + path * (count - .4) * .301, .147, .172, BEAM)
			var prev = null
			for i in [0, 5, 10, 16] if j == 0 else [0, 5, 10, 15, 20, 23]:
				var q = base + across * side * .634 + path * (i * .301 - .159)
				# On the inner bend share the corner post, leave the jetty open.
				if j == 0 and i == 16 and side > 0:
					continue
				if j == 1 and i == 0:
					if side > 0:
						prev = Vector3(-3.668, -.963, 7.674)
						continue
					prev = Vector3(-5.474, -.963, 6.406)
				column(q - UP * 1.146, .111, 1.59, BEAM, WOOD, 9, .92)
				for k in 4:
					column(q + UP * (.269 + k * .032), .12, .029, STRAP, WOOD, 9)
				column(q + UP * .425, .113, .039, HONEY, WOOD, 9, .89)
				if prev != null:
					rope(prev + UP * .313, q + UP * .313, .185, .026, STRAP)
				prev = q
		for i in count:
			var p = base + path * i * .301 + UP * vary(.01)
			timber(p - across * .659, p + across * .659, .283, .126, tint(HONEY, .95 + vary(.153)))
			for s in [-1, 1]:
				column(p + across * s * .395 + UP * .055, .026, .016, BEAM, METAL, 5)

	route_case(Vector3(-3.712, -.896, 6.78))
	for j in 3:
		var q = Vector3(-1.637 + j * 1.462, -.109, z + .511)
		if j == 1:
			continue
		ivy(q, .715 + vary(.156), .29, Color("c6cd85"))
		flowers(q, .143, WHITE, 3)
	# Below the cap stones, extend the revetment all the way into the pond.
	for s in [-1, 1]:
		slab(Vector3(s * 4.61, -.141, z - .031), .531, 1.55, .395, DAMP, .044)
		for j in 4:
			var corner = Vector3(s * 4.617, -.161 - .37 * j, z + .163)
			slab(corner, .393, .37, .499, GRAY, .046)
		ivy(Vector3(s * 4.492, .042, z + .267), .839 + vary(.136), s * .334, Color("ccda85"))
		slab(Vector3(s * 1.39, -.14, z - .124), .78, 1.57, .538, DAMP, .026)


func bridge(s):
	# Leave a clear span for the strapped-on repair planks in the escort chapter.
	for j in 14:
		var t = j / 13.
		var p = Vector3(s * (4.906 + 2.38 * t), .025 - .093 * pow(2. * t - 1., 2.), 1.1)
		timber(p - Z * .541, p + Z * .541, .177, .111, tint(HONEY, 1. + vary(.091)))
		for side in [-1, 1]:
			column(p + Z * side * .39 + UP * .049, .024, .018, BRONZE, METAL, 6)
	for side in [-1, 1]:
		var span = []
		var previous = null
		for j in 4:
			var q = Vector3(s * (4.928 + .768 * j), .058 - .083 * absf(j - 1.42), 1.1 + side * .522)
			span.append(q - UP * .144)
			column(q - UP * .335, .074, .816, BEAM, WOOD, 7, .87)
			column(q + UP * .426, .092, .055, BRONZE, METAL, 7)
			for n in 3:
				column(q + UP * (.231 + n * .044), .082, .039, STRAP, WOOD, 8)
			var entrance = j == 3 and (s > 0 or side < 0)
			if previous != null and not entrance:
				rope(previous + UP * .339, q + UP * .339, .109, .021, Color("e0b677"))
			if (j == 0 or j == 3) and side < 0:
				lamp(q + UP * .477, .913)
			if j in [0, 3]:
				column(q - UP * 1.92, .129, 1.84, BEAM, WOOD, 7, .79)
			previous = q
		curve(span, .089, BEAM, WOOD, 7, 2)
		var truss = [span[0] - UP * .79, span[1] - UP * .197, span[2] - UP * .198, span[3] - UP * .78]
		curve(truss, .118, RAIL_WOOD, WOOD, 7, 3)
		for j in [1, 2]:
			timber(span[j] - UP * .27, span[j], .094, .108, BEAM)
		for j in 9:
			var p = Vector3(s * (7.486 + j * .35), -.044 - .036 * j, 1.1)
			var q = p + Z * .33 * side
			slab(q, .344, .411, .654, ASH, .035)
			slab(p + Z * .754 * side + UP * .13, .345, 1.87, .312, GRAY, .034)


const RAIL_WOOD = Color("8b4e33")


func walks():
	for s in [-1, 1]:
		bridge(s)
	# East pier meets the existing interactive star dial at the same elevation.
	var pier = Vector3(6.91, .411, 3.31)
	column(pier - UP * 2.17, .978, 1.81, DAMP, STONE, 16, 1.14)
	column(pier - UP * .438, 1.238, .207, COPING, STONE, 16, .96)
	column(pier - UP * .257, 1.251, .241, ASH, STONE, 16)
	column(pier - UP * .041, 1.177, .068, CHALK, STONE, 16)
	column(pier + UP * .024, .92, .054, GRAY, STONE, 16)
	for j in 16:
		var a = (j + .5) * TAU / 16.
		var p = pier + radial(a) * 1.12
		slab(p + UP * .051, .362, .24, .458, tint(COPING, 1. + vary(.073)), .026, -a)
		if j in [1, 4, 7, 15]:
			ivy(p + radial(a) * .176, .939, PI * .5 - a, Color("c4dc91"))
		if j in [0, 6]:
			lamp(p + UP * .051, .88)
		if j % 2 == 0:
			slab(p - UP * .396, .31, 1.641, .361, GRAY, .045, -a)
			slab(p - UP * .314, .394, .162, .473, COPING, .03, -a)
	for j in 4:
		var p = Vector3(6.567, .074 + j * .114, 1.734 + j * .178)
		slab(p, 1.067, .34, .237, COPING, .022)
	pointed(pier + Vector3(0, -1.29, 1.117), .359, .42, .127, .233, 0., 5)
	pier_inlay(pier)


func gallery():
	# Eight witness stones are attached by the game above this coping.
	for j in 16:
		var q = Vector3((j - 7.5) * .601, .043, -END - .199)
		slab(q, .596, .194, .39, tint(COPING, 1. + vary(.092)), .032)
		for k in 4:
			slab(q - UP * (.19 + k * .41), .596, .41, .496, GRAY, .038)
	for s in [-1, 1]:
		parapet(Vector3(4.762 * s, .018, -END - .224), false)
		for j in 3:
			for k in 4:
				var x = s * (1.731 + .817 * k)
				var q = Vector3(x, -.12 + .248 * j, -END - .641 - j * .408 - (4.89 - absf(x)) * .172)
				slab(q, .847, .691 + j * .157, .493, tint(GRAY, .89 + vary(.13)), .046, -s * .164)
				slab(q + UP * .078, .826, .116, .523, tint(COPING, 1. + vary(.11)), .02, -s * .164)
				if j == 2 and k != 1:
					fern(q + UP * .077, 1.047 + vary(.28))
					ivy(q + UP * .078 + Z * .194, .891 + vary(.34), -.17 * s)
				if j == 1 and k == 0:
					flowers(q + UP * .08, .204, CORAL, 6)
	for i in 7:
		var p = Vector3(0., -.018 + i * .122, -END - .439 - .247 * i)
		slab(p, 1.46, .963, .271, COPING, .022)
		for s in [-1, 1]:
			slab(p + X * s * .817 + UP * .132, .228, 1.46, .287, GRAY, .027)
	# The last step and rail are clear under the squirrel's running line.
	for j in 36:
		var x = (j - 17.5) * .244
		var p = Vector3(x, 1.161, -END - 2.91)
		timber(p - Z * .556, p + Z * .556, .238, .109, tint(HONEY, 1. + vary(.157)))
		if j % 4 == 1:
			for s in [-1, 1]:
				var q = p + Z * .512 * s
				if s == 1 and absf(x) < .81:
					continue
				column(q - UP * .214, .076, .762, BEAM, WOOD, 7)
				column(q + UP * .474, .097, .084, BRONZE, METAL, 7, .67)
				if j < 33 and (s < 0 or absf(x + .488) > .81):
					rope(q + UP * .431, q + UP * .431 + X * .976, .132, .024, STRAP)
				if j in [1, 33] and s == 1:
					lamp(q + UP * .547)
	for s in [-1, 1]:
		timber(
			Vector3(-4.5, 1.013, -END - 2.91 + s * .412),
			Vector3(4.5, 1.013, -END - 2.91 + s * .412),
			.198,
			.186,
			BEAM
		)
		for j in [-3.71, -1.37, 1.37, 3.71]:
			var q = Vector3(j, .936, -END - 2.91 + s * .381)
			column(q - UP * 3.719, .161, 3.72, BEAM, WOOD, 7, .81)
			for dx in [-1, 1]:
				timber(q - UP * .771, q + X * dx * .833, .11, .112, HONEY)
			if s > 0:
				ivy(q + Z * .207 + UP * .212, .57 + vary(.232))
	for j in 4:
		slab(Vector3(0, .826 + j * .117, -END - 2.17 - .1 * j), 1.46, .78, .23, ASH, .024)


# The outgoing guide leaves a small travelling case with the return map.
# Rolled ends, a webbing strap and the line winding between three tree marks
# belong to one real object on the quay, well below any interactable unit.
func route_case(p):
	var tan = Color("b76d3c")
	var strap = Color("674033")
	var page = Color("efd59a")
	block(p + UP * .149, Vector3(.871, .325, .539), tan, .067, HIDE)
	block(p + UP * .311, Vector3(.924, .082, .568), HONEY, .022, WOOD)
	for s in [-1, 1]:
		var v = p + X * .323 * s
		block(v + UP * .181, Vector3(.084, .367, .581), strap, .018, HIDE)
		block(v + UP * .227 + Z * .299, Vector3(.097, .084, .023), BRONZE, .007, METAL)
		rod(v + UP * .208 + Z * .315, v + UP * .244 + Z * .315, .013, .013, BEAM, METAL, 5)
	var center = p + UP * .369
	var right = X.rotated(UP, -.14)
	var along = Z.rotated(UP, -.14)
	var a = center - right * .328
	var b = center + right * .328
	quad(a - along * .218, a + along * .218, b + along * .218, b - along * .218, page, HIDE)
	for s in [-1, 1]:
		var v = center + right * .32 * s + UP * .038
		rod(v - along * .241, v + along * .241, .051, .051, CHALK, HIDE, 10)
		for t in [-1, 1]:
			var end = v + along * .241 * t
			rod(end, end + along * .018 * t, .023, .035, BRONZE, METAL, 7)
	var path = [Vector2(-.232, .169), Vector2(-.171, -.048), Vector2(.061, .05), Vector2(.229, -.171)]
	var trace = []
	for q in path:
		trace.append(center + right * q.x + along * q.y + UP * .011)
	curve(trace, .012, Color("91463c"), HIDE, 4, 4)
	for j in 3:
		var v = center + right * (j - 1) * .178 + along * (.117 if j == 2 else -.131) + UP * .011
		triangle(v - right * .034 + along * .04, v + right * .034 + along * .04, v - along * .04, UNDER, LEAF)
	# Spare coils of the same guide rope used up in the tree.
	for j in 3:
		var o = p + X * .592 + UP * (.019 + j * .034) + Z * .068
		var loop = []
		for k in 13:
			loop.append(o + radial(k * TAU / 12.) * (.141 + vary(.007)))
		curve(loop, .022, STRAP, WOOD, 5, 1)


# A worn compass bed for the original star dial. The dial, unlocked stones,
# tap target and visitor belong exclusively to star_gate.gd.
func pier_inlay(pier):
	var center = pier + UP * .085
	for j in 16:
		var a = TAU * (j + .02) / 16.
		var b = TAU * (j + .98) / 16.
		var dir = radial((a + b) * .5)
		var q = center + dir * .568
		var edge = dir.cross(UP)
		var tone = tint(Color("647d74"), .96 + vary(.087))
		quad(
			center + radial(a) * .132,
			center + radial(a) * .831,
			center + radial(b) * .831,
			center + radial(b) * .132,
			tone,
			TILE,
			true
		)
		if j % 2 == 0:
			triangle(
				q - dir * .22 + UP * .006,
				q + edge * .056 + UP * .007,
				q + dir * .231 + UP * .008,
				STRAP,
				METAL
			)
			triangle(
				q - dir * .22 + UP * .006,
				q - dir.cross(UP) * .056 + UP * .007,
				q + dir * .231 + UP * .008,
				CHALK,
				METAL,
				true
			)
		rod(center + radial(a) * .836, center + radial(b) * .836, .021, .02, BRONZE, METAL, 5, false)
	column(center - UP * .039, .16, .058, BRONZE, METAL, 12)
	for s in [-1, 1]:
		column(center + X * .558 * s, .211, .067, STRAP, METAL, 8, .79)
		for j in 3:
			var v = pier + X * (.56 * s) + radial(.427 + 1.19 * j) * .147
			leaf(v + UP * .153, v + UP * .34 + X * (j - 1) * .117, .04, STRAP, METAL)
