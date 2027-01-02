extends "res://tools/realms/landscape.gd"
## The chains were cut from a city gate. The two copies of its oath face
## opposite directions. A candle is deliberately set off the last line.
const GLASS = Color("38283f")
const BASIN = Color("6a3a52")
const LIP = Color("915066")
const CHARCOAL = Color("242134")
const SCALE = Color("483858")
const ORE = Color("765163")
const PITCH = Color("2b1727")
const BAND = Color("d58251")
const RUNE = Color("ef5b28")
const HEAT = Color("ffad4e")
const BLOOD = Color("b5272c")
const DUSK = Color("862943")
const EMBER = Color("ff7626")
const CHAIN = Color("786481")
const PARCHMENT = Color("e9c398")


func spire(p, h, r, lean, hue):
	var plan = []
	var phase = vary(.573)
	for i in 6:
		plan.append(radial(phase + i * TAU / 6.) * r * (1. + vary(.153)))
	var prior = []
	var tilt = vary(.304)
	for tier in [[0., 1.326], [.211, 1.173], [.62, .882], [.875, .607], [1., .186]]:
		var ring = []
		for v in plan:
			ring.append(p + UP * (tier[0] * h + tilt * v.x) + v * tier[1] + lean * tier[0])
		if not prior.is_empty():
			join(prior, ring, tint(hue, .872 + tier[0] * .27), LAVA)
		else:
			cap(ring, CHARCOAL, LAVA, true)
		prior = ring
	cap(prior, LIP, LAVA)
	if h > 2.:
		var a = plan[1]
		timber(
			p + a * 1.11 + UP * .266 * h + lean * .266,
			p + a * .813 + UP * .683 * h + lean * .683,
			.027,
			.031,
			RUNE,
			LAMP
		)


func horns(q, size, sign0):
	# The pair grows out of the carved jambs. Closed, bent and fluted.
	var path = []
	for k in [
		[0., 0., 0.],
		[.43, .234, .022],
		[.792, .874, -.119],
		[.735, 1.553, -.317],
		[.482, 1.938, -.541],
		[.207, 2.42, -.613]
	]:
		path.append(q + Vector3(k[0] * sign0, k[1], k[2]) * size)
	sweep(
		path,
		[.316 * size, .372 * size, .291 * size, .221 * size, .126 * size, .004],
		DUSK,
		LAVA,
		11,
		4,
		.619,
		.131
	)
	for j in [1, 2, 3, 4]:
		var axis = (path[j + 1] - path[j - 1]).normalized()
		var r = [0., .378, .306, .224, .129][j] * size
		disc(path[j], axis, r * 1.063, .088 * size, BAND if j != 3 else LIP, METAL, 11)
		disc(path[j] + axis * .077 * size, axis, r * 1.012, .028 * size, HEAT if j == 3 else BAND, METAL, 11)


func link(p, axis, norm, r, cut = false):
	var n = axis.normalized()
	var out = n.cross(norm).normalized()
	var up = out.cross(n)
	var len0 = r * .716
	# The second pair of half rings stops at a broken end.
	for s in [-1, 1]:
		var a = p + up * s * r
		rod(a - n * len0, a + n * len0, .281 * r, .281 * r, CHAIN, METAL, 7, false)
	for s in [-1, 1]:
		var last = p + n * len0 * s + up * r
		for j in 10:
			var t = PI * (j + 1) / 10.
			var pt = p + n * s * (len0 + r * sin(t)) + up * cos(t) * r
			if not cut or s < 0 or (j < 3 or j >= 7):
				rod(
					last,
					pt,
					.285 * r,
					.285 * r,
					HEAT if cut and s > 0 and j in [2, 7] else CHAIN,
					METAL,
					7,
					false
				)
			last = pt


func chain(a, b, sag, r, open = false):
	var d = b - a
	var n = maxi(2, roundi((d.length() + .792 * sag * sag / d.length()) / (2.753 * r)))
	for i in n:
		var t = (i + .5) / n
		var p = a.lerp(b, t) - UP * (4. * sag * t * (1. - t))
		var dir = (d + UP * 4. * sag * (2. * t - 1.)).normalized()
		var alt = Z if absf(dir.dot(Z)) < .749 else X
		var u = dir.cross(alt).normalized()
		link(p, dir, u.rotated(dir, .27 + PI * .5 * (i % 2)), r, open and i == n - 1)


func rune_plate(p, w, h, facing = 1):
	var q = p + Z * .041 * facing
	block(p, Vector3(w, h, .076), PITCH, .016, LAVA)
	for s in [-1, 1]:
		var a = q + X * s * w * .436
		timber(a - UP * h * .493, a + UP * h * .493, .037, .033, BAND, METAL)
		a = q + UP * s * h * .458
		timber(a - X * w * .437, a + X * w * .437, .026, .032, BAND, METAL)
	# Incised marks in two registers. They are ornamental strokes, not a new language.
	for j in 5:
		var pos = q + UP * (.31 - .159 * j) * h
		var b = w * (.253 + .053 * cos(j * 2.4))
		var a = pos - X * b
		for k in range(4):
			var next = pos + X * (k - 1) * b * .5 + UP * h * (.017 + .053 * sin(k * 2.38 + j * 3.763))
			timber(a, next, .026, .031, HEAT if facing == 1 else BAND, LAMP if j % 3 else METAL)
			if j == 1 and k == 1:
				timber(next, next - UP * h * .112, .024, .034, RUNE, LAMP)
			a = next
		rivet(pos + X * b, .027, Z, BAND)


func candle(p, h):
	column(p, .097, h, BONE, HIDE, 9, .91)
	column(p + UP * h, .016, .079, IRON_WICK, METAL, 5)
	sweep(
		[p + UP * h, p + UP * (h + .083), p + UP * (h + .197) + X * .053],
		[.044, .053, .003],
		HEAT,
		LAMP,
		6,
		2
	)


const IRON_WICK = Color("37201d")


func brazier(p, r):
	turn(
		p,
		[
			[r * .74, 0.],
			[r * .833, r * .154],
			[r * .432, r * .276],
			[r * .468, r * .486],
			[r * .94, r * .727],
			[r, r * .976]
		],
		ORE,
		METAL,
		9
	)
	hoop(p + UP * r * .936, UP, r, r * .086, BAND, COPPER, 18)
	column(p + UP * r * .973, r * .871, .067, EMBER, LAMP, 12)
	for i in range(7):
		var a = p + radial(i * 2.4) * r * .489 + UP * r
		var h = (.617 + vary(.521)) * r
		sweep(
			[a, a + UP * h * .55 + X * .062, a + UP * h + X * .097],
			[r * .27, r * .157, .003],
			HEAT if i % 2 else RUNE,
			LAMP,
			6,
			2
		)
	vapour(p + UP * (r * 1.216), r * .517, 7, HEAT, FIRE)


func seal(p, r):
	# A split diamond hung inside a four-point iron frame.
	var prior
	var inner
	for j in 5:
		var d = Vector3(cos(j * PI * .5), sin(j * PI * .5) * 1.323, 0)
		if j:
			timber(prior, p + d * r, r * .169, r * .148, BAND, COPPER)
			timber(inner, p + d * r * .706, r * .047, r * .055, HEAT, LAMP)
		prior = p + d * r
		inner = p + d * r * .706
	rod(p - UP * r * .616, p, .012, r * .293, RED_GLOW, LAMP, 6)
	rod(p, p + UP * r * .566, r * .291, .003, HEAT, LAMP, 6)


const RED_GLOW = Color("eb3323")


func totem(p, r, h):
	turn(
		p,
		[
			[r * 1.281, -.64],
			[r * 1.394, .157],
			[r * 1.399, .226],
			[r, .331],
			[r * .917, h * .782],
			[r * 1.176, h * .818],
			[r * 1.203, h * .908],
			[r * .804, h],
			[.011, h + r * .867]
		],
		SCALE,
		LAVA,
		6,
		PI / 6.
	)
	for j in [.131, .342, h * .808, h * .956]:
		var size0 = r * (1.419 if j < .2 else 1.206)
		column(p + UP * j, size0, .067, BAND, COPPER, 6, .961)
	for s in [-1, 1]:
		var q = p + X * r * .576 * s + Z * r * .641
		timber(q + UP * .264, q + UP * h * .801, .053, .058, RUNE, LAMP)
	rune_plate(p + UP * h * .543 + Z * r * .952, r * .983, h * .417)


func west():
	var p = Vector3(-6.831, .084, -.497)
	turn(p, [[1.626, -2.017], [1.546, -.336], [1.676, -.231], [1.644, .024]], SCALE, LAVA, 10)
	for j in 3:
		column(p + UP * .081 * j, 1.627 - j * .173, .114, tint(ORE, 1. - j * .058), STONE, 10, .948)
	var altar = p + UP * .28
	totem(altar, .714, 2.043)
	for s in [-1, 1]:
		var q = altar + X * .721 * s
		horns(q + UP * .751, 1.036, s)
		disc(q + UP * 1.141 + Z * .46, Z, .329, .157, GLASS, METAL)
		hoop(q + UP * 1.141 + Z * .561, Z, .238, .045, BAND, COPPER, 16)
		brazier(altar + Z * .895 + X * .849 * s, .319)
		spire(p + Vector3(s * 1.018, -2., -2.678), 4.896, .711, Vector3(.473 * s, 0, -.741), SCALE)
	seal(altar + UP * 2.596 + Z * .278, .563)
	# One side still anchored, the other hanging from the fractured last link.
	chain(
		altar + X * .742 + UP * 1.238 + Z * .67, altar + X * 1.426 + Z * 1.247 - UP * .433, .237, .117, true
	)
	chain(altar - X * .706 + UP * 1.167 + Z * .662, Vector3(-8.211, .331, 2.166), .331, .141)
	for i in 4:
		var a = altar + Z * 1.169 + X * (i - 1.5) * .226
		candle(a, .184 + vary(.069))


func east():
	var p = Vector3(6.784, .081, -.983)
	block(p - UP * 1.04, Vector3(3.306, 2.194, 3.337), BASIN, .113, LAVA)
	for i in range(8):
		slab(p + Vector3(0, .251 + .112 * i, .877 - .421 * i), 1.931, .977, .468, ORE, .043, 0., STONE)
	for s in [-1, 1]:
		var a = p + X * 1.199 * s
		for i in range(5):
			var q = a + UP * (.335 + .484 * i)
			block(q, Vector3(.576, .471, 1.008), tint(SCALE, .967 + vary(.151)), .072, LAVA)
			if i % 2 == 0:
				slab(q + UP * .21, .707, .111, 1.122, BAND, .034, 0., COPPER)
		horns(a + UP * 1.973, .581, s)
		for face in [-1, 1]:
			rune_plate(a + UP * 1.279 + Z * face * .667, .487, 1.218, face)
		var hinge = a - X * .293 * s + UP * .287
		frame = Transform3D(Basis(UP, 1.187 * s), hinge)
		var door = Vector3(-s * .427, .979, 0)
		block(door, Vector3(.856, 1.937, .161), Color("672733"), .052, TILE)
		for j in range(4):
			timber(
				door - X * .419 - UP * (j - .5) * .44 + Z * .119,
				door + X * .419 - UP * (j - .5) * .44 + Z * .119,
				.039,
				.054,
				BAND,
				METAL
			)
		disc(door + Z * .126, Z, .112, .073, BAND, COPPER)
		frame = Transform3D.IDENTITY
		brazier(a + Z * 1.371 + UP * .052, .337)
		spire(p + Vector3(s * 1.367, -2.36, -3.62), 5.173, .574, Vector3(s * .161, 0, -.693), GLASS)
	var crown = p + UP * 2.312
	arch(crown, .925, .657, .262, 1.143, ORE, 0., 11, LAVA)
	arch(crown + Z * .589, .976, .738, .112, .091, BAND, 0., 11, COPPER)
	block(crown + UP * .899, Vector3(2.849, .381, 1.186), SCALE, .059, LAVA)
	seal(crown + Z * .713 + UP * .701, .378)
	for i in [-1, 1]:
		brazier(crown + X * 1.157 * i + UP * 1.091, .222)
	# The steps continue beyond the open gate.
	for i in 4:
		var q = p + Vector3(0, 1.033 + .11 * i, -2.469 - i * .446)
		slab(q, 1.959, 3.274, .462, SCALE, .036, 0., LAVA)
		for s in [-1, 1]:
			slab(q + X * .941 * s + UP * .132, .217, .218, .44, BAND, .026, 0., METAL)
			if i % 2 == 1:
				candle(q + X * .94 * s + UP * .137, .178)
	for k in range(-3, 4):
		block(crown + Vector3(k * .391, 1.154, .069), Vector3(.379, .116, .875), LIP, .031, LAVA)
	for s in [-1, 1]:
		timber(p + Vector3(s * 1.33, .51, -.696), p + Vector3(s * .69, 1.78, -1.922), .179, .224, BAND, METAL)


func desk(p):
	turn(p, [[1.002, -1.98], [1.187, -.277], [1.196, -.061], [1.142, .066]], GLASS, LAVA, 9)
	column(p + UP * .056, 1.136, .087, LIP, STONE, 9, .954)
	for s in [-1, 1]:
		var q = p + X * .659 * s
		column(q + UP * .136, .123, .387, BAND, COPPER, 6, .716)
		block(q + UP * .171, Vector3(.368, .111, .711), CHARCOAL, .027, LAVA)
	slab(p + UP * .593, 1.914, .182, 1.106, BASIN, .033, 0., LAVA)
	var q = p + UP * .61
	slab(q, .942, .029, .767, PARCHMENT, .016, .087, HIDE)
	for s in [-1, 1]:
		var a = q + X * s * .458
		rod(a - Z * .411 + UP * .067, a + Z * .411 + UP * .067, .074, .074, PARCHMENT, HIDE, 9)
	for i in range(6):
		var a = q - X * .341 + Z * (i - 2.5) * .086 + UP * .012
		timber(a, a + X * (.608 + vary(.083)), .019, .017, PITCH, WOOD)
	column(q + Vector3(.226, .032, .234), .113, .017, BLOOD, METAL, 9)
	candle(q - X * .691 - Z * .242, .431)
	candle(q - X * .817 - Z * .087, .28)
	turn(q + X * .659 - Z * .15, [[.109, .0], [.161, .164], [.097, .191], [.137, .267]], RUNE, COPPER, 8)
	rod(q + X * .641, q + Vector3(.856, .747, -.311), .022, .017, BONE, HIDE, 6)
	for i in range(4):
		var foot = q + Vector3(.753, .381, -.191) + UP * i * .068
		leaf(foot, foot + Vector3(.15, .211, -.05), .083, BLOOD, HIDE)


# The altar and the contract are on neighbouring fractures of basalt.
# The oath road is hewn into polygonal columns with a few displaced blocks.
func oath_road():
	var strata = [
		Vector3(-5.211, .04, 1.025),
		Vector3(-5.854, .077, 1.302),
		Vector3(-6.538, .102, 1.549),
		Vector3(-7.203, .098, 1.591),
		Vector3(-6.193, .155, 2.111),
		Vector3(-6.532, .177, 2.721)
	]
	for i in strata.size():
		var p = strata[i]
		var r = [.586, .632, .647, .474, .576, .564][i]
		var angle = PI * .1667 + vary(.1)
		turn(
			p,
			[[r * .927, -2.268], [r * 1.041, -.399], [r * .906, -.241], [r, -.116], [r * .898, 0]],
			tint(SCALE, .81 + vary(.114)),
			LAVA,
			6,
			angle
		)
		turn(
			p,
			[[r * .856, -.045], [r * .853, .008], [r * .797, .042]],
			tint(ORE, 1. + vary(.102)),
			STONE,
			6,
			angle
		)
		if i in [2, 3]:
			var a = p + X * .137 - Z * .165
			slab(a, .42, .295, .432, ORE, .033, .192, LAVA)
	for i in range(2):
		var p = Vector3(-7.064 - .576 * i, -.451 - .37 * i, 2.128 + .27 * i)
		turn(p, [[.484, -1.848], [.593, -.176], [.498, .059]], GLASS, LAVA, 7)
		spire(p, .317 + vary(.113), .147, X * -.089, BASIN)
	# The old chain is still secured on the outer lip.
	var at = Vector3(-8.211, .331, 2.166)
	turn(at, [[.477, -2.442], [.212, -.234], [.27, -.113]], CHARCOAL, LAVA, 6)
	hoop(at - UP * .037, X, .147, .039, BAND, COPPER, 12)
	turn(Vector3(-5.072, .061, 1.572), [[.345, -1.812], [.321, -.167], [.297, 0]], BASIN, LAVA, 8)


# A landing cut short by the lava fissure. Iron clamps sit on the exposed
# edge. The aisle between the braziers forks to the ring and the door.
func threshold():
	ledge(Vector3(6.32, -2.041, .771), Vector3(1.498, 0, .927), 2.047, GLASS, LAVA, 9)
	for k in range(6):
		var p = Vector3(5.091 + .409 * k, .056 + .017 * k, .96)
		slab(p, .399, .386, 1.157, tint(BASIN, 1. + vary(.109)), .039, 0., LAVA)
		slab(p + UP * .019, .294, .049, .929, tint(ORE, .966 + vary(.131)), .022)
		if k in [0, 2]:
			var rim = p + Z * .539
			block(rim - UP * .144, Vector3(.183, .334, .124), BAND, .025, METAL)
			hoop(rim - UP * .147 + Z * .104, X, .093, .023, BAND, COPPER, 12)
		if k in [0, 3, 5]:
			spire(p - UP * 2.311, 2.183, .401, X * .067, GLASS)
	for k in range(2):
		var p = Vector3(6.784, .272 - .059 * k, .174 + .219 * k)
		slab(p, 1.625, .43, .263, ORE, .026)
	var joint = Vector3(6.91, .16, 1.535)
	for s in [-1, 1]:
		var q = joint + X * s * .415
		timber(q - UP * 1.657, q + Z * .793, .221, .231, SCALE, LAVA)
		timber(q - UP * .123, q - UP * .123 + Z * 1.282 + UP * .247, .169, .249, CHARCOAL, METAL)
		var jaw = q + X * s * .144 + Z * .061
		column(jaw - UP * .353, .117, .529, GLASS, LAVA, 6)
		column(jaw + UP * .109, .126, .044, BAND, COPPER, 6)
		hoop(jaw + UP * .193, Z, .082, .024, BAND, COPPER, 12)
		chain(jaw + UP * .199, jaw + UP * .255 + Z * .899, .191, .052)
		var end = jaw + Z * .899
		column(end - UP * .377, .095, .624, BASIN, LAVA, 6)
		hoop(end + UP * .259, Z, .084, .025, BAND, COPPER, 12)
	for j in range(5):
		var p = joint + UP * j * .054 + Z * (.108 + j * .232)
		slab(p, 1.034, .196, .228, tint(ORE, .887 + vary(.066)), .021)
		timber(p - X * .471 - Z * .096, p + X * .471 - Z * .096, .027, .022, BAND, METAL)


func paths():
	oath_road()
	threshold()
	for s in [-1, 1]:
		for j in range(8):
			var p = Vector3((8.656 + vary(.32)) * s, -2.47, -5.41 + j * 1.661)
			ledge(p, Vector3(1.187, 0, 1.514), 1.794 + vary(.429), SCALE, LAVA)
			spire(
				p,
				3.622 + vary(1.417),
				.734 + vary(.286),
				Vector3(s * .516, 0, .351),
				GLASS if j % 2 else BASIN
			)
		for j in range(6):
			var p = Vector3((5.268 + vary(.094)) * s, -2.367, -4.061 + j * 1.351)
			if absf(p.z - 1.11) < .821:
				continue
			ledge(p, Vector3(.673, 0, .696), 1.529 + vary(.347), BASIN, LAVA)
			spire(p, 1.952 + vary(.224), .286, Vector3(s * .157, 0, -.259), GLASS)
		var column0 = Vector3(7.94 * s, -.142, 5.24)
		ledge(column0 - UP * 2.076, Vector3(1.149, 0, 1.31), 2.151, SCALE, LAVA)
		totem(column0, .61, 2.37)
		for j in range(5):
			var a = Vector3(s * (6.289 + vary(.414)), -2.34, 5.641 + j * .672)
			ledge(a, Vector3(1.017, 0, .817), 1.21 + vary(.523), SCALE, LAVA)
			spire(a, 1.817 + vary(.408), .271, Vector3(s * .217, 0, -.135), BASIN)
		chain(column0 + UP * 2.173, Vector3(s * 8.634, 1.082, .174), .741, .174)
		var hook = Vector3(s * 5.614, -.023, 1.671)
		disc(hook, UP, .143, .361, CHARCOAL, METAL, 7)
		hoop(hook + UP * .155, Z, .096, .026, BAND, COPPER, 12)
		chain(column0 + UP * (1.702 if s < 0 else 1.201), Vector3(s * 6.021, -.68, 5.34), .301, .167, true)
		chain(hook, hook + Vector3(s * .437, -1.204, 1.338), .475, .098, true)
	desk(Vector3(-6.342, .112, 3.936))
	var q = Vector3(6.412, -.626, 4.776)
	ledge(q - UP * 1.247, Vector3(.662, 0, .623), 1.278, SCALE, LAVA)
	brazier(q, .437)


func forecourt():
	foundation_wall(false, LAVA)
	for j in range(-3, 4):
		var q = Vector3(j * 1.391, -.943, 4.951)
		block(q, Vector3(1.257, 1.521, .153), tint(BASIN, .93 + vary(.113)), .047, LAVA)
		for k in [-1, 1]:
			block(
				q + X * k * .672 - UP * .019,
				Vector3(.213, 1.396, .364),
				GLASS,
				.048,
				LAVA,
				Basis(Z, k * .097)
			)
			timber(
				q + X * k * .517 + UP * .458 + Z * .091,
				q + X * k * .301 - UP * .603 + Z * .098,
				.046,
				.042,
				RUNE,
				LAMP
			)
		if j % 2 == 0:
			seal(q + Z * .118, .321)
	for s in [-1, 1]:
		for k in 4:
			var p = Vector3(s * (3.363 + .386 * k), -2.219, 6.583 + vary(.286))
			ledge(p, Vector3(.623, 0, .619), 1.104 + vary(.264), BASIN, LAVA)
			spire(p, 1.839 + vary(.483), .331, Vector3(.306 * s, 0, .136), SCALE)
		var q = Vector3(s * 3.996, -.168, 5.137)
		disc(q, Z, .213, .147, BAND, METAL)
		var stop = Vector3(2.012 * s, -.679, 6.331)
		ledge(stop - UP * 1.433, Vector3(.519, 0, .601), 1.27, GLASS, LAVA)
		disc(stop, UP, .236, .419, BAND, METAL)
		hoop(stop + UP * .262, Z, .182, .058, CHAIN)
		chain(q, stop + UP * .186, .447, .187)
		chain(stop, stop - X * s * .591 + Z * .441 - UP * .756, .126, .148, true)
	# A supported processional stair ending at the lower offering flame.
	slab(Vector3(0, -.08, 4.966), 2.45, 1.76, .20, ORE, .025, 0., LAVA)
	for j in 7:
		var p = Vector3(0, -.097 * j - .176, 5.221 + .366 * j)
		slab(p, 2.429 - .146 * j, 1.91 + p.y, .372, ORE, .037, 0., LAVA)
		slab(p + UP * .009, .911, .021, .298, DUSK, .007, 0., TILE)
	var base = Vector3(0, -.845, 8.392)
	turn(base, [[1.28, -1.48], [1.18, -.23], [1.24, -.14], [1.19, 0.]], GLASS, LAVA, 10)
	hoop(base - UP * .144, UP, 1.196, .054, BAND, COPPER, 10)
	brazier(base + Z * .33, .409)


func gallery():
	foundation_wall(true, LAVA)
	for j in 7:
		slab(
			Vector3(0, .109 + .123 * j, -5.041 - j * .349), 3.718 - j * .169, 2.587, .358, ORE, .029, 0., LAVA
		)
	var origin = Vector3(0, .728, -9.769)
	turn(origin, [[2.784, -3.], [2.61, .071], [2.536, .174]], SCALE, LAVA, 12)
	brazier(origin + UP * .176, .86)
	for s in [-1, 1]:
		for j in 3:
			var a = Vector3(s * 3.424, .16 + j * .181, -5.099 - .372 * j)
			slab(a, 3.059, 2.352 + j * .197, .381, BASIN, .041, 0., LAVA)
			slab(a + UP * .024, 2.626, .041, .139, ORE, .012)
		var base = Vector3(3.823 * s, .617, -6.916)
		slab(Vector3(3.424 * s, .558, -6.338), 3.036, 2.441, .931, GLASS, .061, 0., LAVA)
		ledge(base - UP * 2.914, Vector3(2.021, 0, 1.076), 2.896, GLASS, LAVA)
		totem(base, .563, 2.169)
		spire(base + X * s * 1.827 - UP * 3.214, 4.607, .69, X * .229 * s, SCALE)
		var a = base + UP * 1.777
		var anchor = origin + Vector3(s * 1.351, .347, 1.372)
		disc(anchor - UP * .147, UP, .216, .149, BAND, COPPER, 8)
		hoop(anchor, X, .129, .041, CHAIN, METAL, 12)
		chain(a, anchor, .578, .127)
		banner(a + Z * .687, .736, 1.871, BLOOD, .22 * s, FLAGS)
		brazier(base - X * s * 1.236, .363)


func valley():
	sky()
	ridge(-26., .586, 1.182, Color("4d2349"))
	for s in [-1, 1]:
		for i in 16:
			var p = Vector3(s * (1.379 + i * 1.241), -2.336, -16.196 + vary(1.663))
			spire(p, 3.843 + vary(1.383) + .128 * i, 1.139, Vector3(.714 * s, 0, -.569), SCALE)
		for j in 13:
			var p = Vector3(s * (9.753 + vary(.612)), -2.553, -12.433 + j * 1.972)
			spire(p, 4.686 + vary(2.173), 1.92, Vector3(s * 1.262, 0, -.293), BASIN)
		for j in 3:
			var p = Vector3(s * (6.561 + vary(1.094)), -.436, -13.169 + 2.399 * j)
			ledge(p - UP * 2.281, Vector3(2.115, 0, 2.271), 2.891, GLASS, LAVA)
			if j == 1:
				totem(p + UP * .4, .83, 3.19 + vary(.689))
			else:
				spire(p - UP * .291, 4.117 + vary(.434), .793, X * .316 * s, GLASS)
			horns(p + UP * 2.343, 1.136, s)
			if j < 2:
				chain(p + UP * 3.17, p + UP * 1.393 + Z * 2.616, 1.28, .206)
	# The old wall frames the horizon behind the cut chain.
	for k in range(-3, 4):
		var q = Vector3(2.15 * k, -.919, -14.611)
		arch(q, .934, 1.732, .204, .584, SCALE, 0., 11, LAVA)
		for side in [-1, 1]:
			slab(q + X * side * 1.029, .292, 1.561, .676, GLASS, .034, 0., LAVA)
		slab(q + UP * 2.173, 2.137, .293, .749, BASIN, .046, 0., LAVA)
		if abs(k) % 2 == 1:
			spire(q + UP * 2.137, 1.927, .417, Vector3(.076, 0, .03), GLASS)
	# The two halves of the severed gate chain hang from distant cliffs.
	for s in [-1, 1]:
		chain(Vector3(7.471 * s, 4.282, -10.61), Vector3(s * 1.404, .192, -12.391), .423, .211, true)
		spire(Vector3(7.441 * s, -1.94, -10.633), 6.762, 1.096, Vector3(0, 0, -.019), GLASS)


func water():
	basin()
	for s in [-1, 1]:
		var p = Vector3(s * 8.786, 1.132, -4.716)
		flow(
			[
				p,
				p - X * s * .21 + Z * .72,
				p - X * s * .39 + Z * 1.013 - UP * 1.009,
				p - X * s * .85 + Z * 1.334 - UP * 2.702
			],
			[.816, .627, .498, .59]
		)
