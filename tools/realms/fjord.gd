extends "res://tools/realms/landscape.gd"
## The old water passage. The tower has a window for each wind. Wind arches
## and a figurehead guard the channel, with a tide chart beside the mooring.
const DEEP_ICE = Color("336994")
const CLEAR = Color("75d1eb")
const VEIL = Color("b5eeff")
const ICE = Color("88bcd4")
const CAP = Color("cde9f4")
const SNOWPACK = Color("ecfaff")
const PEAK = Color("364667")
const NAVY = Color("22385a")
const GLINT = Color("bcdae6")
const GOLDEN = Color("efac54")
const LANTERN = Color("fff087")
const SAILCLOTH = Color("cf5b35")


func floe(p, w, d, h, kind = GLACIER):
	var dye = ICE if kind == GLACIER else PEAK
	ledge(p, Vector3(w, 0, d), h, tint(dye, .944 + vary(.112)), kind, 8, O, .117)
	ledge(
		p + UP * (h - .119),
		Vector3(w * .862, 0, d * .846),
		.24,
		tint(SNOWPACK, .976 + vary(.032)),
		SNOW,
		8,
		O,
		.101
	)


func shard(p, height, r, tilt, shade = 0.):
	var angle = vary(.62)
	var prev = []
	for pair in [[0., 1.05], [.217, .953], [.757, .772], [.852, .63], [1., .037]]:
		var ring = []
		for i in 6:
			var v = radial(i * TAU / 6. + angle)
			var y = pair[0]
			ring.append(p + v * pair[1] * r + UP * y * (height + .037 * sin(i)) + tilt * y)
		if not prev.is_empty():
			var color0 = DEEP_ICE.lerp(VEIL, pair[0] * .87)
			for j in range(6):
				var k = (j + 1) % 6
				var value = .89 + .119 * cos(j * 1.5243) + vary(.059) + shade
				var pigment0 = tint(color0, value)
				quad(prev[j], ring[j], ring[k], prev[k], pigment0, GLACIER)
		else:
			cap(ring, NAVY, GLACIER, true)
		prev = ring
	cap(prev, VEIL, GLACIER)


func needles(p, r, scale0 = 1.):
	for j in 6:
		var dir = radial(j * 2.402)
		var h = (1.317 + vary(.69)) * scale0
		shard(p + dir * r * .42, h, (.251 + vary(.107)) * scale0, dir * h * .327)


func fir(p, h):
	column(p - UP * .173, h * .064, h * .877, Color("423145"), BARK, 7, .377)
	for i in range(4):
		var at = p + UP * (.256 + i * .177) * h
		var width = (.662 - .102 * i) * h
		column(at - UP * .067, width * .39, h * .261, Color("215469"), WOOD, 9, .042)
		for j in range(3):
			var x = X.rotated(UP, (j - 1) * 1.209 + vary(.237))
			var normal = x.cross(UP)
			folio(
				at + normal * width * .051 + UP * width * .216,
				x * width,
				(UP - normal * .52) * width * .804,
				2,
				Color("dfefff"),
				.173
			)


func icearch(p, rx, ry, r, yaw = 0.):
	arch(p, rx, ry, r, .508, ICE, yaw, 17, GLACIER)
	var axis = X.rotated(UP, yaw)
	var face = Z.rotated(UP, yaw)
	var crest = []
	var inner = []
	for i in 23:
		var t = PI * i / 22.
		var pt = p + axis * (rx + r) * cos(t) + UP * (ry + r) * sin(t)
		var edge0 = p + axis * rx * cos(t) + UP * ry * sin(t) + face * .241
		crest.append(pt + UP * .016)
		inner.append(edge0)
		if i % 2 and i > 2 and i < 20:
			var len0 = .163 + rng.randf() * .474
			rod(edge0, edge0 - UP * len0, .069, .001, VEIL, GLACIER, 5)
	curve(crest, .111, SNOWPACK, SNOW, 7, 2)
	curve(inner, .048, VEIL, GLACIER, 5, 1)
	for s in [-1, 1]:
		var q = p + axis * s * (rx + .5 * r)
		column(q - UP * 2.539, r * .962, 2.646, DEEP_ICE, GLACIER, 7, .742)
		needles(q - UP * .919, r * .863, .894 if absf(q.x) > 4. else 1.232)
		column(q - .13 * UP, r * .889, .093, GLINT, METAL, 9)


func beacon(p):
	# A four-windowed lantern room on a tapered masonry wind tower.
	turn(
		p,
		[
			[.876, -.892],
			[1.054, .067],
			[.969, .226],
			[.653, 1.354],
			[.821, 1.536],
			[.971, 1.627],
			[.956, 1.826]
		],
		DEEP_ICE,
		STONE,
		12
	)
	for j in range(8):
		var d = radial(j * PI * .25)
		timber(p + d * .989 + UP * .149, p + d * .683 + UP * 1.376, .134, .11, NAVY, METAL)
		rivet(p + d * .949 + UP * .393, .067, d, GOLDEN)
		timber(p + d * .876 + UP * .597, p + d * .762 + UP * 1.227, .086, .089, VEIL, GLACIER)
	for y in [.144, .332, 1.492, 1.786]:
		var r = .998 if y < .23 or y > 1.7 else .887
		column(p + UP * y, r, .097, NAVY, STONE, 12, .97)
		column(p + UP * (y + .069), r * 1.019, .047, GOLDEN, METAL, 12, .93)
	var lantern = p + UP * 1.821
	column(lantern, .689, .144, NAVY, METAL, 8)
	column(lantern + UP * .123, .493, .967, GOLDEN, LAMP, 12, .871)
	for j in 4:
		var a = j * PI * .5
		var d = radial(a)
		var right = d.cross(UP)
		var foot = lantern + d * .574
		var corner = foot + right * .573
		column(corner, .109, 1.157, NAVY, METAL, 8, .814)
		turn(corner + UP * .234, [[.129, 0.], [.117, .073], [.076, .129]], GOLDEN, METAL, 8)
		var sill = foot + UP * .189
		timber(sill - right * .547, sill + right * .547, .121, .119, BRONZE, METAL)
		arch(foot + UP * .716, .451, .361, .074, .15, BRONZE, a * -1. - PI * .5, 7, METAL)
		disc(foot + UP * .597, d, .358, .101, LANTERN, LAMP, 12)
		hoop(foot + UP * .597 + d * .069, d, .346, .032, BRONZE, METAL, 16)
		for sign0 in [-1, 1]:
			timber(
				foot + right * .321 * sign0 + UP * .166 + d * .106,
				foot + UP * .998 + d * .106,
				.034,
				.036,
				GOLDEN,
				METAL
			)
	var roof = lantern + UP * 1.151
	column(roof, .989, .106, NAVY, METAL, 8, .96)
	column(roof + UP * .111, .926, .512, ICE, GLACIER, 8, .287)
	column(roof + UP * .146, .997, .431, SNOWPACK, SNOW, 8, .398)
	for k in range(8):
		var d = radial(PI * .25 * k)
		timber(roof + UP * .162 + d * .993, roof + UP * .556 + d * .393, .037, .041, DEEP_ICE, METAL)
		timber(roof + d * .953, roof + UP * .181 + d * 1.026, .052, .066, GOLDEN, METAL)
	for j in range(12):
		var d = radial(TAU * j / 12.)
		column(lantern + d * .891, .027, .246, NAVY, METAL, 6)
		rod(
			lantern + d * .891 + UP * .246,
			lantern + radial(TAU * (j + 1) / 12.) * .891 + UP * .246,
			.023,
			.022,
			BRONZE,
			METAL,
			6
		)
		if j % 2 == 0:
			rivet(lantern + d * .889 + UP * .258, .052, UP, GOLDEN)
	column(roof + UP * .565, .407, .156, NAVY, METAL, 8, .661)
	column(roof + UP * .721, .261, .097, GOLDEN, METAL, 8, .88)
	shard(roof + UP * .759, .704, .14, O)
	for j in 9:
		var q = roof + radial(.086 + .697 * j) * .914
		rod(q, q - UP * (.192 + vary(.119)), .041, .003, CLEAR, GLACIER, 5)


func west():
	var p = Vector3(-6.691, .219, -.486)
	floe(p - UP * 2.277, 1.692, 1.493, 2.19, CLIFF)
	beacon(p)
	for s in [-1, 1]:
		var q = p + X * 1.153 * s
		needles(q - UP * .548 - Z * 1.296 - X * .294, .697, 1.17 if s > 0 else 1.559)
		needles(q - UP * .461 + Z * .647, .611, .708)
		floe(q - UP * 1.989, .783, .698, 1.807)
	icearch(Vector3(-6.778, .192, -3.47), 1.314, 1.862, .295, .414)
	fir(Vector3(-8.437, .211, -1.19), 3.404)
	for j in 6:
		var a = Vector3(-6.707, .42 - j * .061, .447 + j * .159)
		slab(a, 1.127, .578, .197, ICE, .027, 0., GLACIER)
	# A saved sail tied around the chart needle.
	var mast = Vector3(-5.801, .117, .414)
	timber(mast, mast + UP * 1.51, .073, .071, BEAM)
	timber(mast + UP * 1.332 - X * .311, mast + UP * 1.332 + X * .314, .056, .054, GOLDEN, METAL)
	banner(mast + UP * 1.311 + Z * .084, .514, .648, SAILCLOTH)
	shard(mast + UP * 1.427, .417, .079, O)


# The prow is a carved dragon, fixed to the old breakwater rather than a unit.
func prow(p):
	frame = Transform3D(Basis(UP, -.428), p)
	var spine = [
		Vector3(.0, -.49, -1.224),
		Vector3(.0, .476, -1.114),
		Vector3(.0, 1.148, -.994),
		Vector3(.0, 1.702, -.371),
		Vector3(0., 1.688, .447)
	]
	sweep(spine, [1.081, .958, .854, .672, .581], DEEP_ICE, GLACIER, 12, 4, .59, .127)
	for j in 7:
		var q = Vector3(0, .19 + j * .22, -.183 - .073 * sin(j * .69))
		var w = .514 - .023 * j
		for s in [-1, 1]:
			timber(
				q - UP * .079 + Z * .063,
				q + X * w * s + UP * .039 - Z * .121,
				.148,
				.138,
				VEIL if j % 2 else ICE,
				GLACIER
			)
	var head = [
		Vector3(0, 1.698, -.231), Vector3(0, 1.784, .347), Vector3(0, 1.678, .786), Vector3(0, 1.464, 1.369)
	]
	sweep(head, [.641, .717, .478, .389], ICE, GLACIER, 13, 3, .18, .114)
	var muzzle = Vector3(0, 1.441, 1.207)
	# The broad nose tapers into a split lower lip.
	sweep(
		[muzzle - Z * .36 + UP * .186, muzzle + UP * .067, muzzle + Z * .244, muzzle + Z * .394 - UP * .044],
		[.413, .466, .402, .262],
		CAP,
		GLACIER,
		12,
		3
	)
	sweep(
		[muzzle - Z * .28 - UP * .214, muzzle - UP * .294, muzzle + Z * .341 - UP * .311],
		[.297, .327, .246],
		DEEP_ICE,
		GLACIER,
		11,
		2
	)
	var anchor = muzzle + Z * .031 - UP * .615
	turn(
		Vector3(0, -.056, 1.021),
		[[.67, .0], [.701, .093], [.419, .286], [.379, .612], [.463, .781], [.457, .842]],
		NAVY,
		STONE,
		8
	)
	hoop(anchor - UP * .022, UP, .441, .064, GOLDEN, METAL, 12)
	disc(anchor + Z * .071, UP, .47, .093, GLINT, METAL, 10)
	for j in 3:
		rod(
			Vector3(0, .197 + j * .23, 1.425), Vector3(0, .289 + j * .23, 1.425), .086, .066, GOLDEN, METAL, 6
		)
	for s in [-1, 1]:
		var eye = Vector3(.448 * s, 1.936, .807)
		var axis = Vector3(.622 * s, .188, .774).normalized()
		disc(eye, axis, .176, .081, NAVY, STONE, 8)
		disc(eye + axis * .061, axis, .11, .072, GOLDEN, LAMP, 8)
		disc(eye + axis * .102, axis, .047, .029, NAVY, METAL, 6)
		var brow = eye + UP * .126
		sweep(
			[brow - X * s * .14 + Z * .051, brow + X * .113 * s, brow + X * .396 * s + UP * .211 - Z * .353],
			[.068, .127, .012],
			VEIL,
			GLACIER,
			7,
			3
		)
		var nostril = muzzle + Vector3(.213 * s, .119, .326)
		var normal = Vector3(.361 * s, .421, .813).normalized()
		disc(nostril, normal, .103, .109, DEEP_ICE, GLACIER, 9)
		disc(nostril + normal * .049, normal, .056, .049, NAVY, STONE, 8)
		curve(
			[
				muzzle + Vector3(.404 * s, .121, -.212),
				muzzle + Vector3(.393 * s, -.053, .17),
				muzzle + Vector3(.236 * s, -.153, .372),
				muzzle + Vector3(0, -.177, .392)
			],
			.034,
			NAVY,
			STONE,
			6,
			3
		)
		var beard = muzzle + Vector3(.354 * s, -.194, .272)
		sweep(
			[
				beard,
				beard + Vector3(.231 * s, -.28, -.061),
				beard + Vector3(.387 * s, -.587, -.41),
				beard + Vector3(.408 * s, -.859, -.669)
			],
			[.103, .088, .064, .008],
			ICE,
			GLACIER,
			6,
			3
		)
		for k in 3:
			var tooth = muzzle + Vector3(s * .394, -.147, .327 - .188 * k)
			rod(tooth, tooth - UP * (.248 - .047 * k), .061, .006, BONE, HIDE, 6)
		var horn = Vector3(.486 * s, 2.091, .196)
		var curve0 = [
			horn,
			horn + Vector3(.294 * s, .426, -.36),
			horn + Vector3(.464 * s, .831, -1.107),
			horn + Vector3(.366 * s, 1.287, -1.531)
		]
		sweep(curve0, [.273, .241, .154, .006], SNOW_WHITE, GLACIER, 10, 4, .086, .115)
		disc(curve0[1], (curve0[2] - curve0[0]).normalized(), .249, .101, GOLDEN, METAL, 11)
		for i in range(4):
			var q = Vector3(.567 * s, 1.479 + .163 * i, .486 - .161 * i)
			var tip = q + Vector3(s * (.747 + .052 * i), .357 + .106 * i, -.673)
			sweep(
				[q, q.lerp(tip, .417) + UP * .083, tip],
				[.136, .164, .005],
				ICE if i % 2 else CLEAR,
				GLACIER,
				7,
				3
			)
	for j in range(5):
		var a = Vector3(0, 2.106 + .077 * sin(j * 1.36), .984 - .31 * j)
		shard(a, .304 + .092 * j, .171, -Z * .22)
	disc(Vector3(0, 2.191, 1.017), Vector3(0, .639, .77), .139, .081, GOLDEN, METAL, 6)
	frame = Transform3D.IDENTITY


func east():
	var p = Vector3(6.923, .163, -1.419)
	floe(p - UP * 2.296, 1.981, 2.107, 2.226, CLIFF)
	prow(p)
	for j in range(3):
		floe(p + Vector3(.487 + j * .467, -1.918, 1.129), .896, .886, 1.914 + .214 * j)
		needles(p + Vector3(.479 + j * .467, .117 * j, 1.051), .544, .876 + .227 * j)
	icearch(Vector3(7.046, .51, -4.764), 1.568, 2.406, .418, -.277)
	fir(Vector3(8.469, .11, -2.083), 3.61)
	for j in range(7):
		var q = p + Vector3(-.84 + .218 * j, .091, 1.735)
		rod(q - UP * .133, q + UP * .27, .034, .027, NAVY, METAL, 6)
		shard(q + UP * .269, .129, .043, O)
		if j < 6:
			rod(q + UP * .18, q + UP * .18 + X * .218, .021, .021, GOLDEN, METAL, 5)


func chart(p):
	turn(p, [[.873, -1.943], [1.031, -.215], [.933, .024], [.664, .112], [.565, .198]], NAVY, METAL, 10)
	hoop(p + UP * .11, UP, .87, .069, SNOW_WHITE, SNOW, 16)
	# Pair of overlapping scales engraved along nested ribs. Thirteen strokes
	# mark the winters which passed before the ship's return.
	var q = p + UP * .791
	for i in range(2):
		var a = q + X * (i - .5) * .633 + Z * i * .117
		var pigment0 = DEEP_ICE if i == 0 else ICE
		var shape = [
			[0, -.55], [-.368, -.102], [-.442, .32], [-.251, .54], [.193, .609], [.437, .359], [.337, -.223]
		]
		contour(a, shape, BRONZE, METAL, .057)
		for k in shape.size():
			shape[k][0] *= .874
			shape[k][1] *= .893
		contour(a + Z * .066, shape, pigment0, GLACIER, .038)
		for j in 3:
			var base = a + UP * (j - .976) * .19 + Z * .119
			var tint0 = VEIL if not i else NAVY
			for s in [-1, 1]:
				timber(base - UP * .126, base + UP * .082 + X * s * .311, .028, .025, tint0, METAL)
		timber(a - UP * .456 + Z * .117, a + UP * .555 + Z * .117, .029, .029, GOLDEN, METAL)
	lamp(p + Z * .433 + UP * .116, 1.31)
	for i in 13:
		var a = p + Vector3((i - 6) * .089, .028, .904 - .014 * abs(i - 6))
		timber(a - UP * .134, a + UP * (.073 if i % 4 == 0 else .015), .032, .041, GOLDEN, METAL)


# A path worn directly into the glacier, between the lighthouse and the
# chart. The long axis of each stone is perpendicular to the ascent.
func ice_trail():
	floe(Vector3(-6.534, -2.117, 1.437), 1.607, 1.412, 2.017)
	floe(Vector3(-5.491, -2.017, 1.297), .854, .871, 1.886)
	floe(Vector3(-6.271, -2.09, 2.754), 1.057, .924, 1.868)
	for i in 6:
		var p = Vector3(-6.707 + .112 * i, .076 - .019 * i, 1.475 + .253 * i)
		slab(p, 1.03, .268, .324, tint(CAP, .966 + vary(.049)), .046, .287, GLACIER)
		if i % 2 == 0:
			var q = p - X * .382 + Z * .067
			ledge(q, .13 * Vector3(1.77, 0, .807), .043, SNOWPACK, SNOW, 6)
	for i in range(4):
		var q = Vector3(-5.044 - .326 * i, .045 + .009 * i, 1.176 - .062 * i)
		ledge(q - UP * .346, Vector3(.341, 0, .536), .35, ICE, GLACIER, 8, O, .097)
	# Navigation cuts in the rock are quiet, without the light of live ice.
	for i in range(3):
		var a = Vector3(-5.344 - .268 * i, .116, .858 - i * .049)
		slab(a + X * .039 - UP * .01, .201, .28, .297, DEEP_ICE, .021, -.17, GLACIER)
		for s in [-1, 1]:
			timber(a, a + X * .077 + Z * s * .104, .033, .025, GOLDEN, METAL)
	# Two slender tide markers at the edge of the water, out of the path.
	for k in 2:
		var q = Vector3(-5.458 - .063 * k, -.193, 2.193 + k * .51)
		floe(q - UP * 1.743, .411, .33, 1.539)
		rod(q - UP * .288, q + UP * .504, .056, .034, NAVY, METAL)
		for j in 4:
			column(q + UP * (.166 + .071 * j), .056, .023, GOLDEN, METAL, 7)
		shard(q + UP * .477, .163, .064, O)


# One swept ice spur supports the entrance. Its raised rim is on the
# seaward side, leaving a clear approach to the ring from the north.
func tide_shelf():
	floe(Vector3(6.916, -2.024, .627), 1.877, 1.184, 1.986, CLIFF)
	floe(Vector3(5.64, -1.915, 1.23), .998, .914, 1.811)
	floe(Vector3(6.894, -2.131, 1.823), 1.221, 1.517, 2.112)
	for i in 4:
		var p = Vector3(5.067 + .373 * i, .118 + .015 * i, 1.133 + .063 * i)
		ledge(p - UP * .321, Vector3(.344, 0, .531), .324, ICE, GLACIER, 9, X * .022, .083)
	# The parallel grooves guide boots through the bend.
	for k in range(5):
		var a = Vector3(6.536 + k * .093, .167 + k * .056, 1.597 + k * .256)
		var yaw = .439 - .11 * k
		var side = X.rotated(UP, yaw)
		slab(a, 1.035, .506, .311, tint(DEEP_ICE, 1. + vary(.118)), .044, yaw, GLACIER)
		slab(a + UP * .019, 1.023, .092, .302, tint(CAP, .981 + vary(.039)), .032, yaw, SNOW)
		for dir in [-1, 1]:
			var p = a + side * dir * .337 + UP * .021
			timber(p - side * .041, p + side * .041, .173, .013, NAVY, METAL, yaw * .16)
	var ledge0 = Vector3(7.817, -1.824, 1.973)
	floe(ledge0, .689, .864, 2.024)
	for i in 4:
		var p = ledge0 + Vector3(.109 * i, 1.945, .244 * i - .371)
		shard(p, .717 + vary(.379), .167 + vary(.058), Vector3(.198, 0, .083 * i))
	# A low snow bank visibly carries the guard at the carved prow.
	slab(Vector3(6.738, .183, .337), 1.662, .338, .38, CAP, .069, 0., GLACIER)


func paths():
	ice_trail()
	tide_shelf()
	for s in [-1, 1]:
		for j in 10:
			var p = Vector3(s * (9.937 + vary(.473)), -2.37, -6.64 + j * 1.899)
			var h = 2.06 + vary(.479)
			floe(p, 2.014, 1.896, h, CLIFF)
			if j % 3 == 0:
				fir(p + UP * h, 2.649 + vary(.69))
			else:
				needles(p + UP * h, 1.718, 1.824 + vary(.604))
		for i in 10:
			var p = Vector3(s * (6.47 + vary(.433)), -2.177, 2.198 + .787 * i)
			var h = 1.311 + vary(.454)
			if i == 0:
				h = 1.243
			floe(p, 1.269, 1.023, h, GLACIER if i % 2 else CLIFF)
			if i in [4, 5, 7]:
				needles(p + UP * h, .87, .693 + vary(.186))
		for i in 5:
			var p = Vector3(s * 5.34, -1.98, -4.034 + i * 1.463)
			if absf(p.z - 1.112) < .816:
				continue
			floe(p, .674, .836, 1.217)
			needles(p + UP * 1.221, .441, .543)
		var at = Vector3((8.487 if s > 0 else 8.047) * s, -.461, 4.76)
		floe(at - UP * 1.526, 1.473, 1.169, 1.573)
		fir(at, 3.082 + .331 * s)
		fir(at + Z * 1.212 - X * s * .488, 1.946 - .264 * s)
	chart(Vector3(-6.309, -.146, 3.921))
	needles(Vector3(-7.814, -.481, 2.63), .672, 1.181)
	needles(Vector3(5.581, -.631, 4.853), .543, .621)
	floe(Vector3(6.93, -1.878, 3.37), 1.216, 1.276, 1.399)


func forecourt():
	foundation_wall(false, GLACIER)
	for j in range(-3, 4):
		var a = Vector3(j * 1.363, .046, 4.884)
		ledge(a - UP * .208, Vector3(.819, 0, .214), .188, SNOWPACK, SNOW)
		for k in 8:
			var q = a + Vector3(vary(.579), -.098, .126)
			rod(q, q - UP * (.382 + vary(.286)), .074, .004, ICE, GLACIER, 6)
		if not j:
			continue
		var p = a - UP * 1.39 + Z * .15
		arch(p, .489, .679, .147, .22, ICE, 0., 9, GLACIER)
		disc(p + UP * .129, Z, .479, .066, DEEP_ICE, GLACIER, 12)
		for k in [-1, 0, 1]:
			shard(p + X * .261 * k + Z * .177, .568 - .142 * abs(k), .098, Vector3(.061 * k, 0, -.104))
	landing(Vector3(0, -.171, 5.026), 1.171, 8, .137, .211, ICE, GLACIER)
	for s in [-1, 1]:
		for j in range(4):
			var q = Vector3((2.167 + .69 * j) * s, -2.064, 5.874 + .308 * j + vary(.417))
			var h = 1.076 + vary(.32)
			floe(q, .691, .724, h)
			if j in [1, 3]:
				needles(q + UP * h, .72, .855)
			if j == 0:
				column(q + UP * h, .069, .468, NAVY, METAL)
				lamp(q + UP * (h + .431), 1.314)
	# Bridge the lip under the icicles, then step onto a snow-covered ice shelf.
	slab(Vector3(0, -.063, 4.967), 1.39, .38, .196, SNOWPACK, .024, 0., SNOW)
	var foot = Vector3(0, -1.195, 7.426)
	turn(foot, [[1.45, -1.06], [1.42, -.19], [1.27, -.048]], ICE, GLACIER, 9)
	turn(foot, [[1.27, -.061], [1.21, 0.]], SNOWPACK, SNOW, 9)
	for side in [-1, 1]:
		column(foot + X * side * .95, .093, .265, NAVY, METAL, 8)
		column(foot + X * side * .95 + UP * .237, .122, .044, accent, METAL, 8)
		lamp(foot + X * side * .95 + UP * .281, .936)


func gallery():
	foundation_wall(true, GLACIER)
	for s in [-1, 1]:
		for i in range(3):
			var a = Vector3(s * 3.36, .141 + .139 * i, -5.039 - .368 * i)
			slab(a, 3.114, 2.342, .371, ICE, .032, 0., GLACIER)
			slab(a + UP * .047, 3.141, .059, .327, SNOWPACK, .023, 0., SNOW)
		for k in range(5):
			var p = Vector3((3.067 + k * .442) * s, -1.941, -6.622 - .538 * k)
			floe(p, 1.303, 1.373, 2.302 + .193 * k)
			if k in [0, 4]:
				fir(p + UP * (2.363 + .193 * k), 2.969 + vary(.672))
			else:
				needles(p + UP * 2.396, 1.223, 1.064 + .313 * k)
		for j in range(4):
			var at = Vector3(1.453 * s, -1.427, -5.273 - j * 1.129)
			floe(at, .583, .914, .795)
			if j % 2 == 1:
				lamp(at + UP * .919, 1.226)
	# The fleet must fit through all arches, even in winter.
	for j in 3:
		icearch(Vector3(0, -.021, -6.413 - 2.159 * j), 2.189 - j * .127, 2.036 + j * .206, .306)
	for j in range(6):
		slab(Vector3(0, -.152 - j * .207, -4.993 - j * .224), 1.366, .337, .241, CAP, .026, 0., SNOW)


func valley():
	sky()
	ridge(-27., .436, 1.436, Color("708bb3"), true)
	ridge(-20., -.633, 1.049, Color("577297"), true)
	for s in [-1, 1]:
		for i in 10:
			var p = Vector3((3.17 + i * 1.397) * s, -2.177, -12.424 + vary(1.12))
			var h = 1.91 + vary(.431) + i * .245
			floe(p, 1.769, 1.969, h, CLIFF)
			if i % 2 == 0:
				fir(p + UP * h, 2.98 + vary(1.06))
			else:
				needles(p + UP * h, 1.43, 2.113)
		for k in range(7):
			var p = Vector3(s * (12.1 + vary(.554)), -2.189, -7.076 + k * 2.92)
			floe(p, 2.173, 2.966, 4.37 + vary(1.436), CLIFF)
			fir(p + UP * 4.14, 3.98 + vary(.76))
	# Beyond the last ice arch, a sliver of the promised white sail.
	var boat = Vector3(.449, -1.227, -13.736)
	rod(boat - X, boat + X, .171, .227, BEAM, WOOD, 7)
	column(boat, .038, 2.362, BEAM)
	triangle(boat + UP * .442, boat + UP * 2.221, boat + X * .94 + UP * .441, WHITE, HIDE, true)
	triangle(
		boat + UP * .381 - X * .017,
		boat + UP * .382 - X * .697,
		boat + UP * 1.513 - X * .022,
		SAILCLOTH,
		HIDE,
		true
	)


func water():
	basin()
