extends "res://tools/realms/landscape.gd"
## The answer in the gorge. Two drum towers carry the call across
## the watercourse. Leave one empty lashing above the drumhead.
const RED = Color("ae3024")
const WINE = Color("7c2629")
const SAFFRON = Color("f3a639")
const SKIN = Color("fed598")
const CREAM = Color("f7e6c1")
const IRONWOOD = Color("542b26")
const OCHRE = Color("ce6d37")
const EARTH = Color("99432e")
const SHADE = Color("472438")
const PATINA = Color("227473")


func stratum(p, width, depth, height, count = 8, salt = 0.):
	# Recessed shale strata between terraces and an irregular sandstone cap.
	var lip = []
	var phase = vary(.39)
	for i in count:
		var dir = radial(phase + TAU * i / count + vary(.088))
		lip.append(dir * Vector3(width, 0, depth) * (1. + vary(.14)))
	var prev = []
	var rings = [
		[0., 1.08, SHADE],
		[.12, 1.059, EARTH],
		[.38, .92, EARTH],
		[.39, .998, foundation],
		[.48, .97, CLAY],
		[.507, .886, EARTH],
		[.699, .824, EARTH],
		[.783, .786, OCHRE],
		[.795, .953, EARTH],
		[.92, .937, CLAY],
		[.958, .884, OCHRE],
		[1., .767, Color("df9258")]
	]
	var rshift = Vector3(vary(.09) * width, 0, vary(.09) * depth)
	for i in rings.size():
		var ring = []
		var row = rings[i]
		var hue = tint(row[2], .89 + salt + vary(.064))
		for v in lip:
			var skew = .068 * sin(v.x * 2.32 + v.z * .941 + phase)
			ring.append(p + v * row[1] + UP * (height * row[0] + skew) + rshift * row[0])
		if i:
			join(prev, ring, hue, CLIFF)
		else:
			cap(ring, hue, CLIFF, true)
		prev = ring
	cap(prev, tint(Color("e19a5d"), .98 + salt), CLIFF)


func tie(p, r, dye = CLAY):
	for k in 4:
		column(p + UP * (k - .5) * r * .39, r * 1.13, r * .361, dye, HIDE, 9)


func thorn(p, h):
	var tip = p + UP * h
	sweep(
		[p, p + UP * h * .66, tip, tip + UP * .22 * h + X * .193],
		[h * .107, h * .084, h * .059, .006],
		BONE,
		HIDE,
		7
	)
	tie(p + UP * h * .39, h * .098, RED)


func drumhead(p, r, length0, tilt, turn0, missing):
	frame = Transform3D(Basis(UP, turn0) * Basis(X, -tilt), p)
	var center = Z * length0 * .5
	var rear = -center
	rod(rear, center, r * .957, r * .994, WINE, WOOD, 24)
	for sign0 in [-1, 1]:
		var rim = center * sign0
		hoop(rim, Z, r, .061 * r, IRONWOOD, WOOD, 32)
		hoop(rim - Z * sign0 * length0 * .071, Z, r, .041 * r, SAFFRON, METAL, 32)
		hoop(rim + Z * sign0 * r * .029, Z, r * .922, .051 * r, RED, HIDE, 32)
		disc(rim, Z, r * .944, .038 * r, SKIN, HIDE, 32)
		hoop(rim - Z * sign0 * length0 * .25, Z, r * .971, r * .029, PATINA, HIDE, 24)
	for k in 28:
		var a = TAU * k / 28.
		var b = TAU * (k + 1) / 28.
		var radial_a = Vector3(cos(a), sin(a), 0)
		var radial_b = Vector3(cos(b), sin(b), 0)
		for point in [O, radial_a, radial_b]:
			vertex(center + Z * r * .048 + point * r * .9, Z, SKIN, DRUM, Vector2(point.x, point.y))
		var stitch = center + radial_a * r
		var second = rear + radial_b * r
		rivet(stitch + Z * r * .051, r * .034, Z, CREAM)
		if k % 2 == 0:
			rod(stitch, second, .023 * r, .023 * r, SKIN, HIDE, 5)
		else:
			rod(rear + radial_a * r, center + radial_b * r, .023 * r, .023 * r, SKIN, HIDE, 5)
		if k % 2 or k > 14:
			continue
		var q = radial_a * r + Z * length0 * .121
		disc(q, radial_a, r * .109, .111 * r, PATINA, METAL, 7)
		if missing and k == 6:
			disc(q + radial_a * .062 * r, radial_a, r * .077, .018 * r, SHADE, HIDE, 7)
		else:
			rod(q, q + (radial_a * .275 + Z * .069) * r, r * .088, .012 * r, BONE, HIDE, 7)
	for j in [-1, 1]:
		var start = X * j * r
		for k in range(2):
			disc(
				start + X * j * (.09 + .105 * k) * r,
				X,
				r * (.204 - .03 * k),
				.144 * r,
				GOLD if k else IRONWOOD
			)
	frame = Transform3D.IDENTITY


func mallet(a, b, r):
	rod(a, b, r * .637, r * .74, BEAM, WOOD)
	var n = (b - a).normalized()
	for j in 4:
		disc(a + n * (.041 + j * .066), n, r * .812, .059, RED, HIDE, 7)
	rod(b - n * .137, b + n * .07, r * 1.72, r * 1.92, CLAY, HIDE, 10)
	disc(b + n * .115, n, r * 1.99, .099, BONE, HIDE, 10)


func hanging_cloth(p, size, tone):
	var yaw = vary(.2)
	var lateral = X.rotated(UP, yaw)
	timber(p - lateral * .56 * size, p + lateral * .56 * size, .076, .079, BEAM)
	for sign0 in [-1, 1]:
		var q = p + lateral * sign0 * .41 * size
		rod(q, q + UP * .312 * size, .018, .019, HONEY, HIDE, 6)
		disc(q + lateral * sign0 * .101 * size, lateral, .076, .1, BONE)
	banner(p - Z * .017, size * .803, size * .892, tone, yaw, CLOTH, .31)


func windlass(p, half, hue):
	for j in 4:
		var height = -.18 - .393 * j
		timber(p + Vector3(-half, height, .643), p + Vector3(half, height, .643), .163, .196, IRONWOOD)
	for s in [-1, 1]:
		for sz in [-1, 1]:
			var q = p + Vector3(half * .89 * s, 0, sz * .554)
			column(q - UP * 2.941, .142, 3.26, IRONWOOD, WOOD, 8, .856)
			tie(q, .133, hue)
			timber(q - UP * 1.41, q - X * s * 1.111 - UP * .209, .195, .195, HONEY)
	var n = ceili(half * 8.)
	for i in n:
		var q = p + X * ((i + .5) * half * 2. / n - half)
		timber(q - Z * .854, q + Z * .811, half * 2. / n * .976, .191, tint(deck, 1. + vary(.11)))


func west():
	stratum(Vector3(-7.521, -2.144, -1.944), 2.63, 2.794, 2.27)
	stratum(Vector3(-8.46, -1.975, -3.669), 2.228, 1.3, 4.274)
	var p = Vector3(-6.924, .503, -.671)
	windlass(p, 1.683, SKIN)
	for s in [-1, 1]:
		var q = p + X * s * 1.367
		for k in [-1, 1]:
			var a = q + Z * k * .626
			var b = q + UP * 1.393 - Z * k * .209
			rod(a, b, .129, .102, IRONWOOD, WOOD, 8)
			rod(b, b + (UP * .789 - Z * k * .277), .102, .03, CLAY, WOOD, 8)
		disc(q + UP * 1.308, X, .166, .449, GOLD, METAL, 9)
		disc(q + UP * 1.308 + X * .227 * s, X, .111, .046, PATINA, METAL, 8)
		tie(q + UP * 1.28, .167)
		var rib = [
			q + X * .154 * s - UP * .066 + Z * .613,
			q + X * .286 * s + UP * .754 + Z * .532,
			q + X * .341 * s + UP * 1.858 + Z * .344,
			q + X * .126 * s + UP * 2.66 + Z * .169,
			q - X * .311 * s + UP * 3.029 + Z * .012
		]
		sweep(rib, [.189, .164, .124, .071, .003], BONE, HIDE, 9, 4)
		tie(rib[1], .177, RED)
		hanging_cloth(q + Z * .69 - UP * .183, .629, RED)
	drumhead(p + UP * 1.326, 1.176, .942, .537, .246, true)
	mallet(p - X * 1.267 + Z * .927, p - X * .269 + Z * .658 + UP * .341, .077)
	mallet(p + X * 1.28 + Z * .948, p + X * .318 + Z * .697 + UP * .277, .072)
	for k in 3:
		var q = Vector3(-6.595 + k * .449, .069, -3.119)
		var h = 1.926 + vary(.726)
		column(q, .088, h, BEAM, WOOD, 7)
		rod(q + UP * h, q + UP * (h + .319), .118, .006, BONE, HIDE, 6)
		banner(q + UP * (h - .19) + Z * .054, .334, h * .453, RED)


func yurt(p, r, h, dye):
	turn(
		p,
		[[r * .899, 0.], [r * .934, h * .39], [r, h * .433], [r * .29, h], [r * .227, h * 1.027]],
		dye,
		HIDE,
		12
	)
	for j in 12:
		var d = radial(TAU * j / 12.)
		rod(p + d * r * .907, p + d * r + UP * h * .431, .044, .039, BEAM)
		rod(p + d * r + UP * h * .431, p + d * r * .224 + UP * h * 1.14, .038, .027, BEAM)
	hoop(p + UP * h * .446, UP, r * .986, .047, RED, HIDE, 16)
	var opening = p + Z * r * .944
	block(opening + UP * h * .219, Vector3(r * .57, h * .448, .072), SHADE, .026, HIDE)
	for s in [-1, 1]:
		timber(opening + X * r * .274 * s, opening + UP * h * .473 + X * r * .202 * s, .061, .068, HONEY)
	hanging_cloth(p + UP * h * .839 + Z * r * .779, r * .449, WINE)


func east():
	stratum(Vector3(7.37, -2.05, -1.285), 2.291, 2.229, 2.11)
	stratum(Vector3(8.097, -2.113, -4.27), 2.816, 1.791, 3.58)
	var p = Vector3(6.64, 1.07, -.787)
	windlass(p, 1.478, RED)
	brushland(Vector3(5.813, .149, .079), .847)
	brushland(Vector3(7.49, .183, .088), .74)
	for s in [-1, 1]:
		var a = p + X * 1.171 * s
		var post = a + UP * 1.683
		timber(a - UP * 2.125, post + UP * .483, .177, .177, IRONWOOD)
		tie(post, .127, SKIN)
		thorn(post + UP * .376, .589)
		cable(a + Z * .492, post - .591 * Z, .092, .031, SKIN, HIDE)
		timber(a - UP * 1.24, a - X * s * 2.212, .177, .133, CLAY)
		for j in 3:
			rod(
				a - UP * .11 + Z * .763 - X * s * .34 * j,
				a - UP * .372 + Z * .763 - X * s * .34 * j,
				.051,
				.011,
				BONE,
				HIDE,
				5
			)
	var q = p + UP * 1.741
	timber(q - X * 1.448, q + X * 1.448, .237, .213, HONEY)
	for j in range(3):
		var a = q - X * .757 + X * j * .75
		timber(a - UP * .602, a, .046, .052, HONEY)
		drumhead(a - UP * (.772 if j == 1 else .62), .457 if j == 1 else .326, .391, .396, -.24, false)
	hanging_cloth(p + Z * .824 - UP * .11, .892, RED)
	for j in [-1, 1]:
		var b = p + X * j * 1.113 + Z * .728
		column(b, .072, .341, NAIL, METAL, 6)
		lamp(b + UP * .317, 1.27)
	yurt(Vector3(8.29, 1.461, -4.253), 1.63, 1.939, SKIN)
	for s in [-1, 1]:
		var a = Vector3(5.546 + s * .29, -.022, .478)
		timber(a, a + UP * 1.231 - Z * .376, .058, .058, BEAM)
	for i in 6:
		var a = Vector3(5.546, .162 + i * .191, .42 - i * .056)
		rod(a - X * .353, a + X * .353, .041, .041, HONEY)


func quiver(p):
	frame = Transform3D(Basis(Z, .292), p)
	turn(O, [[.231, 0], [.278, .115], [.307, .98], [.344, 1.194]], WINE, HIDE, 12)
	column(UP * 1.197, .294, .014, SHADE, STONE, 12)
	for h in [.146, .916, 1.156]:
		column(UP * h, .329, .086, HONEY, HIDE, 12, .989)
		for i in 9:
			rivet(UP * (h + .043) + radial(i * TAU / 9.) * .329, .035, radial(i * TAU / 9.))
	for j in 9:
		var d = radial(j * 2.39)
		var a = d * .187 + UP * 1.201
		var b = a + UP * (.672 + vary(.248)) + d * .21
		rod(a, b, .018, .017, CLAY, WOOD, 6)
		for s in [-1, 1]:
			var tip = b + X * .066 * s
			quad(b, b - UP * .229, tip - UP * .179, tip + UP * .059, BONE if j % 2 else RED, HIDE)
	frame = Transform3D.IDENTITY


func brushland(p, r):
	for j in 4:
		var dir = radial(j * 2.4)
		var a = p + dir * .168 * r
		folio(
			a + UP * .278 * r,
			X.rotated(UP, vary(.97)) * r * .87,
			(UP - Z * .54) * r * .74,
			3,
			Color("e8d69b")
		)
		for k in 3:
			var point = p + (dir * .47 + UP * (.437 + vary(.212))) * r
			leaf(a, point, r * .107, Color("6d956e"))


# A half-round drum terrace, built of tapering radial planks. The drum
# sits on the high, straight edge. Three wide steps face the quarry.
func drum_terrace():
	var p = Vector3(-6.637, .041, .08)
	stratum(p - UP * 1.993 + Z * .323, 1.959, 1.174, 1.86, 11)
	for k in 22:
		var a = PI * k / 21.
		var end = p + radial(a) * 1.86
		if k % 3 == 0:
			var foot = end - UP * 1.914
			column(foot, .104, 1.893, IRONWOOD, WOOD, 8, .935)
			tie(end - UP * .324, .104, SKIN)
			timber(end - UP * .929, end - UP * .136 - radial(a) * .697, .133, .152, BEAM)
		if k == 21:
			break
		var front = radial(a + .002)
		var back = radial(a + PI / 21. - .002)
		var outer = p + front * 1.86
		var next = p + back * 1.86
		timber(outer - UP * .152, next - UP * .152, .129, .169, IRONWOOD)
		var top = [p + front * .445, outer, next, p + back * .445]
		var low = []
		for point in top:
			low.append(point - UP * .123)
		var hue = tint(deck, .946 + vary(.122))
		join(low, top, tint(hue, .849), WOOD)
		cap(top, hue, WOOD)
		cap(low, BEAM, WOOD, true)
		var center = radial(a + PI / 42.)
		rivet(p + center * 1.779, .027, UP, NAIL)
		if k % 3 == 1:
			var q = p + center * 1.632
			q += UP * .004
			triangle(
				q - center * .11,
				q + center.cross(UP) * .077 + center * .084,
				q - center.cross(UP) * .077 + center * .084,
				SKIN,
				HIDE
			)
	for i in 4:
		var a = p + Vector3(-.131, .123 * (i + 1), .879 - i * .213)
		timber(a - X * .842, a + X * .842, .229, .251, tint(HONEY, .85 + vary(.072)))
		for s in [-1, 1]:
			var q = a + X * s * .736
			rivet(q + UP * .127, .029, UP, STEEL)
			if i == 2:
				column(q - UP * .718, .116, .993, IRONWOOD, WOOD, 9)
				tie(q + UP * .194, .113, RED)
	# The marker stands on its own drum-shaped timber seat.
	var perch = Vector3(-5.064, .035, 1.554)
	column(perch - UP * 1.89, .244, 1.878, BEAM, WOOD, 9)
	column(perch - UP * .166, .298, .194, deck, WOOD, 9)
	tie(perch - UP * .222, .254, SKIN)
	for i in 3:
		var pin = p + radial(2.054 + i * .384) * 1.828
		column(pin - UP * .579, .076, .953, BEAM, WOOD, 7)
		tie(pin + UP * .253, .078, SKIN)
		if i:
			cable(
				pin + UP * .279,
				p + radial(2.054 + (i - 1) * .384) * 1.828 + UP * .279,
				.112,
				.024,
				HONEY,
				HIDE
			)


# A cleft sandstone shelf reaches the ladder of the answering drums.
# The gate is approached by rising log treads cut into the bluff.
func quarry_steps():
	stratum(Vector3(6.788, -2.091, 1.238), 2.068, 1.604, 2.016, 11, .042)
	stratum(Vector3(5.666, -1.998, .86), 1.064, 1.069, 1.947, 8, .018)
	stratum(Vector3(6.711, -2.216, 2.194), 1.19, 1.074, 2.322, 9)
	for i in 6:
		var p = Vector3(4.997 + .264 * i, .037 + .011 * i, .873 + .06 * i)
		timber(p - Z * .447, p + Z * .426, .262, .183, tint(deck, .869 + vary(.16)), WOOD, .044)
		for s in [-1, 1]:
			rivet(p + Z * s * .342 + UP * .092, .027, UP, STEEL)
	# The log ramp turns onto a half-buried sill at the foot of the steps.
	slab(Vector3(6.673, .155, 1.295), .533, .441, .39, OCHRE, .042, -.044, CLIFF)
	for i in 5:
		var center = Vector3(6.458 + .081 * i, .136 + i * .067, 1.562 + .255 * i)
		var q = center + Z * .05
		slab(q, 1.184, .672, .297, tint(OCHRE, 1. + vary(.11)), .046, -.054, CLIFF)
		timber(q - X * .577 - Z * .133, q + X * .577 - Z * .133, .107, .109, BEAM)
		for s in [-1, 1]:
			var stake = q + X * s * .535
			column(stake - UP * .226, .061, .32, IRONWOOD, WOOD, 7)
			tie(stake, .061, SKIN)
	brushland(Vector3(7.582, -.047, 1.387), .767)
	brushland(Vector3(5.704, -.064, 1.625), .624)
	scree(Vector3(7.457, -.051, 1.608), .332, CLAY, 6)


func paths():
	drum_terrace()
	quarry_steps()
	for s in [-1, 1]:
		for j in 6:
			stratum(
				Vector3(s * (10.248 + vary(.237)), -2.125, -5.18 + j * 2.494),
				1.993,
				2.126,
				2.816 + vary(.439)
			)
		for i in 8:
			var p = Vector3(s * (6.689 + vary(.39)), -1.984, 1.836 + i * .992)
			var h = 1.217 + vary(.687)
			if i == 2 and s < 0:
				h = 1.959
			if i < 2:
				h = .914
			stratum(p, 1.469, 1.307, h, 8, .073)
			scree(p + UP * h + Z * .131, .768, Color("b46435"), 6)
			if i > 2:
				brushland(p + UP * h - X * s * .572, .661 + vary(.347))
			if i == 5:
				windbent(p + UP * h, 1.913 if s > 0 else 1.63, 1.086, -s * .35)
			if i == 4:
				var totem = p + UP * h + X * s * .843
				column(totem - UP * .32, .117, 2.14, BEAM, WOOD, 6)
				thorn(totem + UP * 1.61, .89)
				hanging_cloth(totem + UP * 1.668 + Z * .137, .961, PATINA)
			if i == 2 and s < 0:
				quiver(p + UP * (h - .07) + Z * .392 + X * .197)
				# A signal lance and the red road pennant.
				var a = p + UP * h + X * s * .679
				column(a, .086, 2.533, IRONWOOD, WOOD, 7)
				tie(a + UP * 2.31, .089, SAFFRON)
				thorn(a + UP * 2.514, .633)
				hanging_cloth(a + UP * 2.165 + Z * .142, 1.046, PATINA)
		# Rope sway is baked into a series of individual anchor loops.
		for j in [0, 1]:
			var q = Vector3(s * 5.204, -.621, 2.338 + j * 1.239)
			ledge(q - UP * .94, Vector3(.511, 0, .556), .992, OCHRE)
			brushland(q, .78)
		for k in 4:
			var q = Vector3(s * 8.287, -.159, 2.735 + k * .815)
			ledge(q - UP * 1.684, Vector3(1.023, 0, .826), 1.83, foundation)
			column(q, .117, 1.641, IRONWOOD)
			tie(q + UP * 1.512, .123, RED)
			thorn(q + UP * 1.625, .659 + vary(.206))
			brushland(q + UP * .173, .982)
			if k > 0:
				cable(q + UP * 1.489, q + UP * 1.489 - Z * .815, .143, .052, SKIN, HIDE)
	stratum(Vector3(-8.949, -1.76, 1.366), 1.417, 1.426, 2.124)
	yurt(Vector3(-8.931, .365, 1.443), 1.283, 1.841, CLAY)
	windbent(Vector3(8.417, .039, .797), 2.043, 1.042, -.459)
	windbent(Vector3(-8.86, .966, -3.44), 2.012, 1.222, .736)


func windbent(p, h, r, lean):
	var tip = p + X * lean + UP * h
	sweep(
		[p - UP * .292, p + UP * h * .296 + X * .161, tip - X * .129 - UP * .494, tip],
		[.211, .174, .128, .047],
		IRONWOOD,
		BARK,
		7,
		3,
		.081,
		.118
	)
	for i in 6:
		var b = tip + radial(i * 2.4) * r * (.481 + vary(.227)) + UP * vary(.447)
		sweep([tip - UP * .811, b - UP * .318, b], [.091, .076, .012], BEAM, BARK, 6, 2)
		if i % 3 == 0:
			spray(b, X * 1.41 * r, (UP - Z * .82) * .789 * r, 1, Color("beba8a"), .167)
		else:
			folio(b, X.rotated(Z, vary(.533)) * 1.257 * r, (UP - Z * .72) * .797 * r, 1, Color("dfad72"))
	brushland(p, .858)


func forecourt():
	foundation_wall(false, WOOD)
	var base = Vector3(0, -.068, 4.918)
	for i in range(-4, 5):
		var p = base + X * i * 1.139
		column(p - UP * 1.704, .149, 1.769, IRONWOOD, WOOD, 8, .913)
		tie(p - UP * .31, .139, SKIN)
		if i < 4:
			timber(p - UP * 1.408, p + X * 1.143 - UP * .196, .183, .202, deck)
			timber(p - UP * .215, p + X * 1.142 - UP * 1.402, .16, .16, BEAM)
			if i in [-4, -2, 1, 3]:
				hanging_cloth(p + X * .572 + Z * .231 - UP * .174, .804, WINE if i % 2 == 0 else RED)
			else:
				rope(p - UP * .249, p + X * 1.139 - UP * .253, .57, .037, SKIN)
	for k in 16:
		var p = base - UP * .041 + X * (k - 7.5) * .606
		timber(p - Z * .146, p + Z * .244, .599, .148, tint(HONEY, .95 + vary(.14)))
	for s in [-1, 1]:
		var p = Vector3(s * 4.047, -1.95, 6.299)
		stratum(p, 1.349, 1.467, 1.403)
		windbent(p + UP * 1.335 + X * s * .586 + Z * .684, .776 if s > 0 else 1.131, .723, -s * .38)
		for j in 3:
			var q = p + UP * 1.381 + X * j * .322 * s + Z * .317
			brushland(q, .92)
		scree(p + UP * 1.361, .731, EARTH, 8)
		brushland(p + UP * 1.429 - Z * .384 - X * s * .62, .94)
		timber(p + UP * .62, p + UP * .317 - X * s * 1.611, .209, .194, BEAM)
	landing(Vector3(0, -.016, 5.121), 1.634, 8, .157, .199, HONEY, WOOD)
	berth(Vector3(0, -1.242, 6.713), 2.46, HONEY)


func gallery():
	foundation_wall(true, WOOD)
	for s in [-1, 1]:
		# Recess the outcrop below the lowest slat at each end. The three
		# risers climb the bank outside the suspended part of the footway.
		stratum(Vector3(4.242 * s, -2.19, -7.497), 2.328, 1.957, 2.381)
		slab(Vector3(s * 3.846, .04, -5.414), 2.236, 1.959, 1.148, IRONWOOD, .028, 0., WOOD)
		for j in 3:
			var a = Vector3(s * 3.846, .012 + j * .166, -5.069 - j * .353)
			timber(a - X * 1.14, a + X * 1.14, .363, .45, deck)
			for x in [-.886, 0., .886]:
				rivet(a + X * x + Z * .185 + UP * .141, .054, Z, STEEL)
		var p = Vector3(3.973 * s, .614, -6.584)
		windlass(p, 1.021, RED)
		var end = Vector3(s * 2.794, .588, -6.491)
		timber(end - Z * .586, end + Z * .586, .346, .173, HONEY)
		for rear in [-1., 1.]:
			var seat = end + Z * .447 * rear
			timber(seat - UP * .174 - X * .223, seat - UP * .174 + X * .223, .184, .224, IRONWOOD)
		# The outer planks carry the brush baskets against the drum station.
		for j in 3:
			var plank = p + X * s * (1.147 + j * .26) - UP * .068
			timber(plank - Z * .782, plank + Z * .789, .26, .169, deck)
		for rear in [-1., 1.]:
			var pier = p + X * s * 1.544 + Z * .568 * rear
			column(pier - UP * 1.457, .112, 1.355, IRONWOOD, WOOD, 7)
			timber(pier - UP * .225 + X * s * .244, pier - UP * .225 - X * s * .652, .211, .214, IRONWOOD)
		for k in [-1, 1]:
			var q = p + X * .654 * k
			timber(q - UP * .197, q + UP * 1.739, .198, .167, BEAM)
			tie(q + UP * 1.463, .146, SKIN)
			thorn(q + UP * 1.61, .59)
		drumhead(p + UP * .982, .592, .763, .301, -.293 * s, false)
		for j in 3:
			brushland(p + X * s * (.852 + .343 * j), 1.129)
		windbent(p + X * s * 1.206 - Z * 1.43 - UP * .617, 1.661, 1.226, s * .448)
	# Slats, handrails, ropes and the four lashings follow the same catenary
	# approximation. The end posts run down through the rock on both banks.
	for j in 22:
		var x = (j - 10.5) * .241
		var a = Vector3(x, .097 + .076 * x * x, -6.491 + vary(.022))
		timber(a - .596 * Z, a + .598 * Z, .229, .119, tint(deck, 1. + vary(.134)), WOOD, atan(.152 * x))
	for s in [-1, 1]:
		var q = Vector3(0, .09, -6.491 + .486 * s)
		var last
		for i in range(-11, 12):
			var x = i * .241
			var a = q + X * x + UP * .076 * x * x
			if i > -11:
				for h in [-.086, .554]:
					rod(last + UP * h, a + UP * h, .034, .034, SKIN, HIDE, 7)
			last = a
			if abs(i) == 11:
				column(a - UP * 1.373, .099, 2.106, IRONWOOD, WOOD, 9, .943)
				for h in [-.093, .527]:
					tie(a + UP * h, .098, SKIN)
				tie(a + UP * .332, .092, RED)
				rod(a + UP * .681, a + UP * .921, .11, .006, BONE, HIDE, 6)
				timber(a - UP * .31 + X * sign(i) * .416, a + UP * .332, .09, .09, HONEY)
			elif i % 2 == 0:
				rod(a - UP * .112, a + UP * .581, .023, .023, CLAY, HIDE, 5)
				rivet(a + UP * .069, .027, UP, NAIL)


func valley():
	sky()
	ridge(-27., .58, 1.11, Color("775365"))
	ridge(-19., .67, .873, Color("a55641"))
	for s in [-1, 1]:
		for j in 7:
			var p = Vector3(s * (2.024 + 2.306 * j), -2.613, -16.521 + vary(1.871))
			var h = 3.19 + vary(1.281) + .344 * j
			stratum(p, 1.743, 2.561, h, 9, -.15)
			if j % 2 == 0:
				stratum(p + UP * h * .943, .956, 1.538, 1.441 + vary(.88), 8, -.133)
		for k in 7:
			var p = Vector3(s * (6.832 + k * 1.4), -2.073, -9.248 + vary(1.041))
			var h = 3.948 + vary(1.864)
			stratum(p, 1.816, 1.638, h)
			if k == 0 or k == 5:
				yurt(p + UP * h, .923, 1.458, SKIN if k == 0 else CLAY)
			else:
				windbent(p + UP * h, 1.24 + vary(.213), .861 + vary(.198), -.322 * s)
		for j in 9:
			stratum(
				Vector3(s * (13.114 + vary(.938)), -2.326, -7.4 + j * 2.292),
				2.634,
				2.046,
				5.34 + vary(1.23),
				9,
				-.06
			)
	# Two high signal poles span the distant chasm with streamers.
	var a = Vector3(-8.777, 3.261, -11.38)
	var b = Vector3(8.264, 3.717, -10.963)
	for pole in [a, b]:
		column(pole - UP * 4.27, .104, 4.786, BEAM)
		tie(pole, .111, SAFFRON)
	var steps = 31
	var last = a
	for j in range(1, steps + 1):
		var t = float(j) / steps
		var q = a.lerp(b, t) - UP * (t * (1. - t) * 7.433)
		rod(last, q, .026, .026, IRONWOOD, WOOD, 4)
		if j % 4 != 0:
			var mid = q.lerp(last, .5)
			triangle(q, last, mid - UP * (.453 + vary(.116)), [SAFFRON, WINE, CREAM][j % 3], HIDE)
		last = q


func water():
	basin()
