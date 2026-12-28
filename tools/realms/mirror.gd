extends "res://tools/realms/landscape.gd"
## Hundred Lamps. The old passage still links the kitchen and the pavilion.
## These larger mirrors belong to the shore; active portals remain tile-sized.
const VERMILION = Color("b84554")
const LACQUER = Color("933244")
const CEDAR = Color("5c2941")
const PORCELAIN = Color("dae3db")
const SILVER = Color("d1e3df")
const LAPIS = Color("355274")
const AZURE = Color("34778c")
const IRIS = Color("5e4c85")
const LILAC = Color("9475ad")
const MINT = Color("8defe1")
const BLOOM = Color("faa3b2")
const PINK = Color("df6d9b")
const SAFFRON = Color("ffa34b")
const LOTUS = Color("39897d")
const UNDERWATER = Color("234162")


func silk_lantern(p, r, dye = SAFFRON, cord = .199):
	var q = p - UP * (cord + r * 1.29)
	rod(p, q, .011, .011, GOLD, METAL, 5)
	turn(
		q, [[r * .599, -1.11 * r], [r * .961, -.613 * r], [r, .423 * r], [r * .707, 1.06 * r]], dye, LAMP, 10
	)
	for y in [-1.072, 1.044]:
		column(q + UP * y * r, r * .719, .036, CEDAR, METAL, 10, .961)
	for j in 6:
		var d = radial(j * TAU / 6.)
		sweep(
			[q + d * r * .721 - UP * r, q + d * r * 1.011, q + d * r * .718 + UP * r],
			[.011, .012, .013],
			LACQUER,
			WOOD,
			4,
			2
		)
	column(q - UP * r * 2.048, r * .112, r * .962, VERMILION, HIDE, 6, .434)


func eave(p, size0, h, count = 6, tone = LAPIS, detail = true):
	# Concave shingled roof. The corners lift out of the course, and the
	# fascia follows the curve under every tile all the way to the finial.
	var rows = 5 if detail else 3
	var steps = 8 if detail else 4
	for j in count:
		var prev = []
		var rib = []
		var capline = []
		for i in rows + 1:
			var t = i / float(rows)
			var ring = []
			for k in steps + 1:
				var u = k / float(steps)
				var sweep0 = .5 + .5 * cos(u * TAU)
				var a = TAU * (j + u) / count
				var radius = (.063 + .886 * pow(t, 1.291) + .236 * sweep0 * t * t) * size0
				var y = h * ((1. - t) * (1. - .52 * t) + .307 * sweep0 * pow(t, 3.))
				var pt = p + radial(a) * radius + UP * y
				ring.append(pt)
				if i and k:
					var lift = UP * (.029 if i < rows else .042)
					var dye = tint(tone, .762 + .249 * t + vary(.059))
					quad(prev[k - 1], prev[k], pt + lift, ring[k - 1] + lift, dye, TILE)
					quad(ring[k - 1] + lift, pt + lift, pt, ring[k - 1], tint(tone, .562), TILE)
					if detail:
						quad(
							prev[k - 1] - UP * .079,
							ring[k - 1] - UP * .079,
							pt - UP * .079,
							prev[k] - UP * .079,
							CEDAR,
							WOOD
						)
					if i == rows:
						quad(
							ring[k - 1] + lift,
							pt + lift,
							pt - UP * .127,
							ring[k - 1] - UP * .127,
							LACQUER,
							WOOD
						)
			rib.append(ring[0] + UP * .046)
			if i == rows:
				capline = ring
			prev = ring
		curve(rib, .037 if detail else .024, GOLD, METAL, 5, 1)
		curve(capline, .041 if detail else .022, BRONZE, METAL, 5, 1)
		if detail:
			var tip = capline[0]
			var dir = radial(j * TAU / count)
			sweep(
				[tip - UP * .03, tip + dir * .149 + UP * .032, tip + dir * .236 + UP * .219],
				[.089, .057, .004],
				GOLD,
				METAL,
				7,
				3
			)
			if j % 2 == 0:
				silk_lantern(tip - UP * .037, .141)
	var peak = p + UP * h
	turn(
		peak,
		[[.167, -.116], [.142, .059], [.096, .119], [.154, .202], [.073, .293], [.02, .427]],
		GOLD,
		METAL,
		8
	)


func pavilion(p, r, h, full = true):
	column(p - UP * 2.451, r * 1.093, 2.457, UNDERWATER, STONE, 8)
	column(p, r * 1.116, .136, PORCELAIN, STONE, 8, .977)
	column(p + UP * .107, r * 1.096, .149, LACQUER, WOOD, 8, .934)
	for i in 8:
		var d = radial(i * PI * .25)
		var base = p + d * r * .79
		var top = base + UP * h
		column(base + UP * .21, .158, .234, PORCELAIN, STONE, 8, .731)
		column(base + UP * .364, .096, h - .284, VERMILION, WOOD, 8, .887)
		for y in [h * .29, h * .83, h * .893]:
			column(base + UP * y, .121, .052, GOLD, METAL, 8, .932)
		timber(top, top + d * .552 + UP * .217, .132, .114, CEDAR)
		timber(top, top - d * r * .798, .162, .137, LACQUER)
		timber(top - UP * .386, top + d * .356, .093, .093, BRONZE, METAL)
		if i % 2 == 0:
			silk_lantern(top + Z * .143, .143, BLOOM if i == 2 else SAFFRON, .16)
		if full and i in [0, 4]:
			banner(top + Z * .238, .493, h * .673, LILAC, .111 * (i - 2), FLAGS)
	if full:
		eave(p + UP * (h + .172), r * 1.516, 1.119, 8, LAPIS)
	else:
		eave(p + UP * (h + .19), r * 1.477, .815, 8, IRIS, false)


func fish_scale(p, x0, r):
	var a = p + x0 * r
	var side = Z.cross(x0).normalized()
	triangle(a + side * .123 * r, a - side * .123 * r, a + x0 * .193 * r, SILVER, METAL)
	triangle(a + side * .083 * r, a - side * .083 * r, a - x0 * .101 * r, GOLD, METAL)


func mirror(p, yaw, r):
	frame = Transform3D(Basis(UP, yaw) * Basis(X, -.198), p)
	hoop(O, Z, r, .092, GOLD, METAL, 48, 7)
	hoop(Z * .027, Z, r * .928, .043, SILVER, METAL, 42)
	disc(-Z * .074, Z, r, .084, IRIS, TILE, 32)
	for j in 44:
		var a = j * TAU / 44.
		var b = (j + 1) * TAU / 44.
		var dir = X * cos(a) + UP * sin(a)
		var next = X * cos(b) + UP * sin(b)
		for point in [O, dir, next]:
			vertex(point * r * .936 + Z * .027, Z, Color.WHITE, POLISH, Vector2(point.x, point.y))
		if not j % 11:
			fish_scale(Z * .096, dir, r)
		if j % 2 == 0:
			rivet(dir * r + Z * .081, .041, Z, MINT)
	# Two tapering crescent arms carry the heavy ring.
	for s in [-1, 1]:
		var path = []
		var radii = []
		for j in 9:
			var t = j / 8.
			var angle = PI * (t * .831 - .486)
			var d = X * s * cos(angle) + UP * sin(angle)
			path.append(d * r * (1.087 + .121 * sin(t * PI)) + Z * (.061 + .037 * cos(t * TAU)))
			radii.append(.014 + .222 * r * pow(1. - t, .746))
		sweep(path, radii, AZURE, METAL, 8, 2)
		for j in [2, 4, 6]:
			var normal = (path[j + 1] - path[j - 1]).normalized()
			disc(path[j], normal, radii[j] * 1.119, .072, GOLD, METAL, 8)
		var knob = X * s * r * 1.149
		disc(knob, Z, r * .106, .293, BRONZE, METAL)
		hoop(knob + Z * .151, Z, .11, .022, SILVER, METAL, 12)
		for k in range(3):
			var end = knob + X * s * (.119 - .04 * k) + UP * (.169 + .187 * k)
			leaf(knob + Z * .111, end + Z * .091, .067, BLOOM if k % 2 else GOLD, METAL)
	frame = Transform3D.IDENTITY


func lotus(p, r, flower):
	for j in range(3):
		var a = p + radial(j * 2.39) * r * .576
		column(a, r * (.639 + vary(.124)), .037, tint(LOTUS, 1. + vary(.23)), LEAF, 9)
		for k in 5:
			var tip = a + radial(k * 1.17) * r * .453 + UP * .041
			timber(a + UP * .039, tip, .018, .012, Color("76bb86"), LEAF)
	if flower:
		var base = p + UP * .062
		for k in range(2):
			for j in 9:
				var dir = radial(j * .698 + k * .318)
				var size0 = r * (.718 - .223 * k)
				leaf(base, base + (dir + UP * (.514 + .541 * k)) * size0, .198 * r, PINK if k == 0 else BLOOM)
		column(base, .149 * r, .389 * r, SAFFRON, LAMP, 8, .51)


func terrace(p, r):
	turn(
		p,
		[
			[r * .947, -2.046],
			[r * .983, -.662],
			[r * 1.139, -.313],
			[r * 1.158, -.206],
			[r * 1.217, -.14],
			[r * 1.211, .046]
		],
		LAPIS,
		STONE,
		12
	)
	column(p, r * 1.237, .097, PORCELAIN, STONE, 12, .973)
	hoop(p - UP * .114, UP, r * 1.217, .043, GOLD, METAL, 24)
	for j in 12:
		var q = p + radial(j * TAU / 12.) * r * 1.048
		column(q - UP * 1.287, .076, 1.167, CEDAR, WOOD, 8)


func west():
	var p = Vector3(-6.633, .041, -.712)
	terrace(p, 1.319)
	for j in range(3):
		column(
			p + UP * (.099 + .098 * j),
			1.199 - .133 * j,
			.111,
			PORCELAIN if j % 2 == 0 else LACQUER,
			STONE,
			12,
			.961
		)
	mirror(p + Vector3(.016, 1.652, -.042), .236, 1.111)
	for s in [-1, 1]:
		var a = p + X * s * .982 + Z * .712
		column(a + UP * .076, .167, .373, IRIS, TILE, 8)
		column(a + UP * .417, .192, .071, GOLD, METAL, 8, .842)
		silk_lantern(a + UP * .948, .184, SAFFRON, .017)
		for j in 5:
			var q = a + radial(j * TAU / 5.) * .137
			leaf(q + UP * .114, q + UP * .592 + radial(j * TAU / 5.) * .183, .083, MINT, LEAF)
	for j in range(4):
		var a = p + Vector3(0, .296 - j * .079, 1.041 + .224 * j)
		slab(a, 1.629, .422, .246, PORCELAIN, .025)
	var shore = Vector3(-7.448, -.376, -3.347)
	ledge(shore - UP * 1.817, Vector3(2.14, 0, 1.368), 1.974, LAPIS)
	crown_tree(shore, 3.913, 1.531, 0, Color("fbe0e6"), .147)
	for i in 4:
		var a = shore + X * (-1.156 + i * .696) + Z * .656
		fern(a, .728, Color("acd6ee"))
		flowers(a, .372, BLOOM)


func hearth(p):
	# One little stove, a pair of bowls and the copper lid.
	turn(p, [[.38, .0], [.437, .079], [.423, .465], [.397, .523]], CEDAR, STONE, 9)
	disc(p + Z * .401 + UP * .237, Z, .163, .044, SAFFRON, LAMP, 8)
	turn(p + UP * .494, [[.33, 0], [.574, .167], [.509, .36], [.557, .405]], LAPIS, METAL, 12)
	column(p + UP * .904, .469, .029, Color("c57b3c"), HIDE, 12)
	for s in [-1, 1]:
		hoop(p + UP * .801 + X * s * .54, Z, .134, .028, GOLD, METAL, 12, 5)
	disc(p + Vector3(.576, .019, .351), UP, .324, .061, BRONZE, COPPER, 16)
	column(p + Vector3(.576, .048, .351), .069, .083, BEAM)
	for s in [-1, 1]:
		bowl(p + Vector3(.717 * s, .017, .78))


func bowl(p):
	turn(p, [[.111, 0], [.106, .046], [.174, .107], [.213, .227]], PORCELAIN, TILE, 12)
	column(p + UP * .219, .187, .012, CLAY, HIDE, 12)
	for i in 2:
		timber(
			p + Vector3(-.219, .246, i * .051), p + Vector3(.271, .261, i * .063 - .106), .018, .018, CEDAR
		)


func east():
	var p = Vector3(7.268, .076, -2.36)
	pavilion(p - Z * .406, 1.237, 2.18)
	mirror(Vector3(6.552, 1.255, -.301), -.179, .928)
	var pier = Vector3(6.764, .027, -.186)
	terrace(pier, 1.116)
	for j in 8:
		var d = radial(j * TAU / 8.)
		leaf(pier + UP * .081, pier + d * .847 + UP * .617, .236, BLOOM if j % 2 else PINK)
	crown_tree(Vector3(8.726, -.442, -.879), 3.367, 1.106, 0, Color("e6d6eb"), .314)
	ledge(Vector3(8.464, -2.043, -.282), Vector3(1.336, 0, 1.306), 1.714, LAPIS)
	for j in 3:
		fern(Vector3(8.084 + vary(.389), -.262, .194 + j * .384), .71, Color("5fb7a9"))
	# The screen of the waterside kitchen is also visible during the tour.
	hearth(p + UP * .259 - Z * .514)


func lacquer_bridge(s):
	var span0 = 3.603
	var start = Vector3(s * 4.836, .016, 1.071)
	for j in 17:
		var t = (j + .5) / 17.
		var a = start + X * s * span0 * t + UP * sin(t * PI) * .284
		timber(a - Z * .579, a + Z * .579, .203, .114, tint(LACQUER, 1. + vary(.074)))
	for k in [-1, 1]:
		var base = start + Z * k * .496
		var foot = []
		var rail = []
		var beams = []
		for j in range(9):
			var t = j / 8.
			var a = base + X * s * span0 * t + UP * sin(t * PI) * .284
			foot.append(a - UP * .158)
			rail.append(a + UP * .389)
			beams.append(a + UP * .189)
			column(a - UP * .208, .057, .674, VERMILION, WOOD, 7)
			column(a + UP * .416, .082, .069, GOLD, METAL, 8, .664)
			if j in [1, 7]:
				column(a + UP * .482, .036, .141, BRONZE, METAL, 8)
				silk_lantern(a + UP * .927, .129, BLOOM, .011)
		curve(foot, .134, CEDAR, WOOD, 7, 2)
		curve(rail, .057, GOLD, METAL, 6, 2)
		curve(beams, .038, VERMILION, WOOD, 6, 2)
		arch(base + X * s * 1.803 - UP * 1.219, 1.53, 1.186, .177, .276, PORCELAIN, PI * .5, 13)
		for pos in [0., 1.]:
			var q = base + X * s * span0 * pos
			column(q - UP * 1.873, .141, 1.891, LAPIS, STONE, 8)


func paths():
	for s in [-1, 1]:
		lacquer_bridge(s)
		for j in range(9):
			var a = Vector3(s * (7.663 + vary(.843)), RIVER + .031, -5. + 1.71 * j)
			lotus(a, .557 + vary(.216), j % 3 == 0)
		for j in range(7):
			var a = Vector3(s * (5.366 + vary(.227)), RIVER + .031, -3.943 + 1.367 * j)
			lotus(a, .391 + vary(.186), j % 2 == 1)
		var p = Vector3(s * 8.973, -.916, 3.113)
		ledge(p - UP * 1.103, Vector3(2.116, 0, 1.981), 1.449, LAPIS)
		for i in range(5):
			var q = p + radial(i * 2.4) * 1.161
			ledge(q - UP * .922, Vector3(.66, 0, .772), 1.561, AZURE)
			fern(q + UP * .641, .993, Color("82bbd1"))
		crown_tree(p, 2.91 if s < 0 else 2.62, 1.26 if s < 0 else .916, 0, Color("f5dde8"), -s * .154)
		for j in range(3):
			var q = p + Vector3(vary(.41) - .451 * s, .193, 3.262 + j * .641)
			ledge(q - UP * 1.157, Vector3(1.092, 0, 1.198), 1.38, UNDERWATER)
			plume(q + UP * .531, 1.227 if s > 0 else .824, 0, Color("e7bcd9"), 5)
	var north = Vector3(7.495, .035, 2.313)
	for k in range(3):
		var a = north + Vector3(.35 * k, .041 * k, .301 * k)
		column(a - UP * 1.687, .058, 1.863, CEDAR, WOOD, 8)
		silk_lantern(a + UP * .841, .171, SAFFRON, .033)
		column(a + UP * .145, .129, .041, GOLD, METAL)
	var shore = Vector3(-6.398, -.243, 3.791)
	terrace(shore, .921)
	hearth(shore + UP * .1)
	for j in range(7):
		var p = Vector3(-6.155, .067, 1.517 + j * .219)
		timber(p - X * .521, p + X * .521, .218, .157, tint(LACQUER, 1. - j * .033))
	var line = Vector3(-6.917, .351, 3.67)
	column(line - UP * .713, .058, 1.673, CEDAR)
	timber(line + UP * .751 - X * .723, line + UP * .751 + X * .451, .062, .074, GOLD, METAL)
	for j in range(3):
		silk_lantern(line + UP * .731 + X * (j * .407 - .603), .123, SAFFRON if j > 0 else BLOOM, .06)
	terrace(Vector3(6.891, -.373, 3.266), .944)
	for j in range(5):
		var a = Vector3(6.764, -.167, 1.592 + j * .219)
		timber(a - X * .393, a + X * .393, .217, .119, LACQUER)


func forecourt():
	foundation_wall(false)
	for i in range(-4, 5):
		var p = Vector3(i * 1.066, -.771, 5.061)
		disc(p, Z, .496, .042, UNDERWATER, TILE, 16)
		hoop(p + Z * .061, Z, .469, .079, PORCELAIN, STONE, 18)
		hoop(p + Z * .086, Z, .369, .029, GOLD, METAL, 16)
		for k in range(4):
			var a = Vector3(cos(PI * k * .25), sin(PI * k * .25), 0.) * .357
			timber(p - a + Z * .071, p + a + Z * .071, .048, .042, LACQUER)
		if i % 2 == 0:
			silk_lantern(p + UP * .203 + Z * .209, .143, SAFFRON, .027)
	landing(Vector3(0, -.093, 5.191), 1.481, 9, .131, .198, PORCELAIN)
	for s in [-1, 1]:
		for j in 9:
			var a = Vector3(s * (1.217 + .497 * j), RIVER + .037, 6.279 + vary(.677))
			lotus(a, .413 + vary(.224), j in [0, 3, 5, 6, 8])
		for j in 3:
			var q = Vector3(s * (1.993 + 1.643 * j), -.326, 5.623)
			column(q - UP * 1.593, .096, 1.473, CEDAR)
			column(q - UP * .154, .173, .109, GOLD, METAL, 8)
			silk_lantern(q + UP * .481, .217, SAFFRON, .007)


func gallery():
	foundation_wall(true)
	for s in [-1, 1]:
		for i in range(3):
			var a = Vector3(s * 3.02, .176 + .159 * i, -5.108 - .381 * i)
			slab(a, 3.799, 1.997, .419, LACQUER, .032, 0., WOOD)
			slab(a + UP * .066, 3.768, .062, .374, PORCELAIN, .026)
		for j in range(5):
			var q = Vector3(s * (1.404 + .77 * j), .48, -6.192)
			column(q - UP * .228, .064, .932, VERMILION, WOOD, 8)
			column(q + UP * .619, .086, .104, GOLD, METAL, 8, .687)
			if j < 4:
				timber(q + UP * .542, q + UP * .542 + X * s * .77, .089, .094, CEDAR)
		pavilion(Vector3(4.483 * s, .14, -8.087), 1.677, 1.92)
	# The third row is where Ling is sitting with her soup.
	var seat = Vector3(-2.511, .562, -5.85)
	bowl(seat)
	slab(seat + X * .434, .368, .083, .238, IRIS, .043, 0., HIDE)
	arch(Vector3(0, -.953, -7.817), 2.781, 2.049, .423, 1.112, PORCELAIN, 0., 21)
	var rail = []
	for j in range(17):
		var x = (j - 8) * .342
		var p = Vector3(x, -.787 + 2.442 * sqrt(1. - pow(x / 3.029, 2)), -7.83)
		slab(p, .354, .302, 1.266, LACQUER, .023, 0., WOOD)
		for s in [-1, 1]:
			var q = p + Z * s * .494
			column(q, .057, .367, VERMILION, WOOD, 7)
			if s == 1:
				rail.append(q + UP * .346)
		if j % 3 == 0:
			silk_lantern(p + Z * .695 + UP * .156, .144, SAFFRON, .091)
	curve(rail, .054, GOLD, METAL, 6, 2)


func valley():
	sky()
	ridge(-29.9, -.481, 1.38, Color("385078"))
	ridge(-22.8, .621, .867, Color("31757f"))
	for s in [-1, 1]:
		for k in range(7):
			var q = Vector3((5.16 + k * 1.918) * s, -2.198, -13.739 + vary(1.062))
			ledge(q, Vector3(2.191, 0, 2.041), 2.112, LAPIS)
			crown_tree(q + UP * 2.072, 2.784 + vary(.891), 1.833, 0, Color("d5b0d4"), .174 * s)
		for k in range(6):
			var q = Vector3(s * 11.67, -.288, -8.79 + k * 3.056)
			if k % 3 == 0:
				pavilion(q, 1.373, 2.028, false)
			else:
				ledge(q - UP * 1.811, Vector3(1.929, 0, 2.218), 1.933, LAPIS)
				crown_tree(q, 3.283, 2.076, 0, Color("ddc6eb"), -.442 * s)
		var a = Vector3(4.784 * s, -1.773, -15.057)
		column(a, 1.141, 5.453, VERMILION, WOOD, 8, .692)
		for j in 3:
			eave(a + UP * (2.711 + .926 * j), 1.824 - .419 * j, 1.266, 6, IRIS, false)
	# A full moon on the far shore, beyond the arch and its lanterns.
	disc(Vector3(-.663, 1.739, -17.287), Z, 1.352, .034, Color("efd5b1"), MOON, 64)
	for s in [-1, 1]:
		ledge(Vector3(5.462 * s, -2.621, -15.066), Vector3(3.444, 0, 2.282), 1.829, IRIS, CLIFF)
		for k in range(3):
			var p = Vector3((2.116 + k * .839) * s, -.916, -15.561 + vary(.662))
			plume(p + UP * .46, .92 + .214 * k, 0, Color("8b8cb0"))
	for i in range(3):
		var q = Vector3(-.366 + 1.832 * i, .394 - .196 * i, -16.21)
		ledge(q, Vector3(1.118, 0, .346), .077, Color("bbbbc1"), CLIFF, 9)
	for j in range(12):
		var q = Vector3(vary(4.821), RIVER + .071, -12.381 + vary(1.601))
		column(q, .17, .041, LACQUER)
		silk_lantern(q + UP * .333, .123, SAFFRON, .016)


func water():
	basin()
