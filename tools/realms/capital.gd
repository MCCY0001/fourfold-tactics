extends "res://tools/realms/landscape.gd"
## Lionheart. The gate opens onto the evacuation route, with the flag visible
## between the towers. A missing notch in a guard's shield recalls the first card.
const BLUE = Color("185492")
const VELVET = Color("24487b")
const ROOF = Color("326697")
const MILK = Color("eee2c3")
const STONEWASH = Color("beb3a2")
const TRIM = Color("d6a752")
const SLIT = Color("192942")
const RUSSET = Color("b45138")
const PAVING = Color("ac9d8a")


func shield(p, r, cut = false):
	var corners = [
		[0, -.67],
		[-.32, -.344],
		[-.456, .39],
		[0, .538],
		[.456, .39],
		[.397, -.091],
		[.282, -.17],
		[.353, -.245],
		[.297, -.365]
	]
	if not cut:
		corners = [[0, -.67], [-.32, -.344], [-.456, .39], [0, .538], [.456, .39], [.32, -.344]]
	var border = []
	var field = []
	for v in corners:
		border.append([r * v[0], r * v[1]])
		field.append([r * v[0] * .86, r * v[1] * .88])
	contour(p, border, TRIM, METAL, .056)
	contour(p + Z * .057, field, VELVET, TILE, .03)
	var q = p + Z * .104
	# Mane, jaw and two angled brows are individually cut reliefs.
	for s in [-1, 1]:
		contour(
			q,
			[
				[0, .214 * r],
				[.28 * s * r, .301 * r],
				[.211 * s * r, -.081 * r],
				[.12 * s * r, -.24 * r],
				[0, -.298 * r]
			],
			GOLD,
			METAL,
			.024
		)
		var a = q + X * (s * r * .186) + UP * r * .106 + Z * .032
		timber(a, a - UP * r * .071 - X * s * .13 * r, .043 * r, .067 * r, INK, METAL)
		rivet(a - UP * r * .077 - X * s * .045 * r, .026 * r, Z, WHITE)
		timber(
			q + UP * .18 * r + Z * .041 + X * s * .04 * r,
			q + X * s * .142 * r + UP * .352 * r + Z * .041,
			.048,
			.044,
			MILK,
			METAL
		)
	contour(q + Z * .034, [[0, -r * .141], [.084 * r, -.061 * r], [-.084 * r, -.061 * r]], NAIL)
	timber(q - UP * .23 * r + Z * .046, q - UP * .356 * r + Z * .046, .086, .063, MILK, METAL)


func loophole(p, length0 = .49, yaw = 0.):
	var face = Z.rotated(UP, yaw)
	var axis = X.rotated(UP, yaw)
	var xf = Basis(UP, yaw)
	block(p, Vector3(.169, length0, .048), SLIT, .019, STONE, xf)
	for s in [-1, 1]:
		var q = p + UP * s * length0 * .57 + face * .021
		block(q, Vector3(.279, .078, .094), MILK, .016, STONE, xf)
		timber(p + axis * s * .087 - UP * .13, p + axis * s * .087 + UP * .21, .03, .028, foundation, STONE)
	block(p - UP * .056 + face * .028, Vector3(.032, length0 * .532, .014), Color("efc87b"), .003, LAMP, xf)


func guard_tower(p, r, h, roof = true, flag = false):
	var a = p + UP * h
	turn(
		p,
		[
			[r * 1.21, -1.81],
			[r * 1.17, -.17],
			[r, .14],
			[r * .925, h - .41],
			[r * 1.12, h - .24],
			[r * 1.16, h]
		],
		STONEWASH,
		STONE,
		12
	)
	for height in [0., h * .316, h - .42]:
		var b = p + UP * height
		column(b, r * 1.068, .117, foundation, STONE, 12, .99)
		column(b + UP * .104, r * 1.094, .062, MILK, STONE, 12, .948)
	for j in 6:
		var rot = j * PI / 3.
		var face = Z.rotated(UP, rot)
		var at = a + face * r * .988
		if r > .54:
			loophole(at - UP * .936, .443, rot)
		block(at + UP * .132, Vector3(r * .487, .326, r * .44), MILK, .048, STONE, Basis(UP, rot))
		timber(at - UP * .329, at - UP * .126 + face * .176, .156, .212, foundation, STONE)
	column(a - UP * .022, r * 1.21, .075, MILK, STONE, 12)
	if roof:
		column(a + UP * .05, r * .906, .44, VELVET, TILE, 12, .825)
		tiled_cone(a + UP * .383, r * 1.24, r * 1.825, ROOF, TRIM, 4, 10, .304)
	else:
		column(a, r * .92, .09, foundation, STONE, 12)
	if flag:
		var pole = a + UP * (r * 1.825 + .52 if roof else .04)
		rod(pole - UP * .09, pole + UP * .982, .039, .019, BEAM)
		rod(pole + UP * .924, pole + UP * 1.174, .077, .002, TRIM, METAL, 5)
		timber(pole + UP * .853 - X * .059, pole + X * .838 + UP * .853, .041, .044, GOLD, METAL)
		banner(pole + UP * .835 + X * .443, .769, .444, BLUE, 0., FLAGS, -.29)


func guard_gate(p):
	var start = p + UP * 1.083
	for s in [-1, 1]:
		var q = p + X * s * 1.019
		for j in 6:
			var body = tint(STONEWASH, 1. + vary(.06))
			slab(q + UP * (j * .414 + .405), .691, .411, 1.36, body, .034)
			if j in [0, 2, 5]:
				slab(q + UP * (.481 + .414 * j), .817, .137, 1.425, MILK, .024)
		# The lifted portcullis has a return rail inside each pier.
		block(q - X * s * .379 + UP * .929, Vector3(.079, 1.851, .133), BEAM, .011, WOOD)
		shield(q + UP * .65 + Z * .722, .553)
		lamp(q + Z * .699 + UP * 1.31, .993)
	slab(p + UP * 2.693, 2.84, .676, 1.406, STONEWASH, .044)
	arch(start, .733, .841, .259, 1.591, MILK, 0., 13)
	for j in 9:
		var x = (j - 4) * .143
		var a = start + X * x + UP * (.653 - .44 * x * x) + Z * .244
		timber(a, a + UP * .492, .057, .082, NAIL, METAL)
		rod(a, a - UP * .148, .06, .001, STEEL, METAL, 5)
	timber(start - X * .704 + Z * .235 + UP * .672, start + X * .704 + Z * .235 + UP * .672, .077, .071, BEAM)
	slab(p + UP * 2.765, 2.982, .171, 1.641, MILK, .028)
	slab(p + UP * 2.814, 3., .062, 1.646, foundation, .016)
	for j in range(-3, 4):
		for k in 3:
			slab(
				p + Vector3(j * .417, 2.851, k * .506 - .506),
				.409,
				.067,
				.493,
				tint(STONEWASH, .86 + vary(.089)),
				.013
			)
		if j % 2 == 0:
			block(p + Vector3(j * .404, 2.987, -.599), Vector3(.286, .352, .291), MILK, .029)
	for side in [-1, 1]:
		ivy(p + Vector3(1.356 * side, 2.885, .903), .614, 0., Color("f6d183"))
		timber(
			p + Vector3(1.312 * side, 2.861, -.376),
			p + Vector3(1.312 * side, 2.861, .468),
			.198,
			.162,
			STONEWASH,
			STONE
		)
	# Clipped blue roof over the guards' stair.
	block(p + UP * 2.999 - Z * .387, Vector3(1.931, .343, .933), PAVING, .056)
	for side in [-1, 1]:
		for j in 3:
			var e = p + UP * (3.189 + .129 * j) - Z * .387
			block(
				e + Z * side * (.492 - .167 * j),
				Vector3(2.124, .083, .279),
				tint(ROOF, 1. - j * .047),
				.015,
				TILE,
				Basis(X, .645 * side)
			)
	timber(p + Vector3(-1.08, 3.56, -.387), p + Vector3(1.08, 3.56, -.387), .144, .119, TRIM, METAL)
	for i in range(-3, 4):
		if abs(i) > 1:
			block(p + Vector3(i * .405, 2.973, .657), Vector3(.287, .342, .376), MILK, .028)
		timber(
			p + Vector3(i * .416, 2.462, .64),
			p + Vector3(i * .416, 2.713, .883),
			.155,
			.171,
			foundation,
			STONE
		)
	shield(p + UP * 2.554 + Z * .866, .832)
	for side in [-1, 1]:
		var a = p + Vector3(.982 * side, 2.608, .92)
		timber(a - X * .337, a + X * .337, .058, .047, TRIM, METAL)
		banner(a, .536, 1.034, BLUE)
	# White stone carriageway framed by the two towers and the royal arch.
	for i in 8:
		slab(p + Z * (.957 - i * .452) + UP * .026, 2.576, .342, .444, tint(PAVING, 1. + vary(.105)))
	for s in [-1, 1]:
		timber(
			p + X * .373 * s + Z * 1.107 + UP * .026,
			p + X * .373 * s - Z * 2.41 + UP * .026,
			.053,
			.016,
			Color("736254"),
			STONE
		)


func west():
	var p = Vector3(-6.722, .094, -.633)
	slab(p - UP * .034 - Z * .423, 3.045, 2.131, 3.103, foundation, .093)
	guard_gate(p)
	guard_tower(p - X * 1.49 - Z * .52, .674, 2.903, true, true)
	guard_tower(p + X * 1.314 - Z * .826, .483, 2.576, false, true)
	# The path curves behind the gate into the upper ward.
	for i in 7:
		slab(p + Vector3(-.16 * i, .08 * i, -2.36 - .54 * i), 2.174, 2.62, .72, STONEWASH, .03, -.21)
	for i in 4:
		ivy(p + X * 1.35 - Z * (1.34 + i * .872) + UP * (.174 * i), .916, .94)
	crown_tree(Vector3(-8.479, -.174, .04), 2.066, .857, 1, Color("ffe09e"))
	for side in [-1, 1]:
		fern(p + X * 1.238 * side + Z * .902, .64)
		flowers(p + X * 1.148 * side + Z * 1.027, .22, MILK, 7)


func wheel(p, r, normal):
	hoop(p, normal, r, .033, NAIL, METAL, 16)
	hoop(p, normal, r - .043, .035, HONEY, WOOD, 16)
	for j in 5:
		var v = (UP * cos(PI * j / 5.) + Z * sin(PI * j / 5.)) * (r - .02)
		timber(p - v, p + v, .043, .046, CLAY)
	disc(p, normal, .073, .134, GOLD)


func wagon(p):
	# A hood of worn linen drawn over three hoops, with parcels inside.
	for z in [-.386, .386]:
		var axle = p + UP * .299 + Z * z
		rod(axle - X * .581, axle + X * .581, .076, .076, BEAM, WOOD)
		for s in [-1, 1]:
			wheel(axle + X * .542 * s, .289, X)
	for i in 6:
		var a = p + UP * .387 + X * (i - 2.5) * .151
		timber(a - Z * .668, a + Z * .668, .149, .123, HONEY)
	for s in [-1, 1]:
		var q = p + X * .421 * s
		for j in 3:
			var a = q + UP * (.479 + .138 * j)
			timber(a - Z * .637, a + Z * .637, .075, .115, tint(HONEY, .91 + .09 * j))
		for j in [-1, 0, 1]:
			var a = q + Z * .55 * j + X * .06 * s
			timber(a + UP * .302, a + UP * .881, .081, .076, BEAM)
			rivet(a + UP * .74 + X * s * .051, .039, X * s)
		timber(q - Z * .17 + UP * .364, q + Z * 1.277 + UP * .249, .084, .097, BEAM)
	for j in 3:
		var a = p + UP * .739 + Z * (j * .516 - .55)
		arch(a, .443, .447, .052, .052, BEAM, 0., 9, WOOD, false)
		if j == 2:
			break
		for k in 12:
			var t0 = PI * k / 12.
			var t1 = PI * (k + 1) / 12.
			var u = a + Vector3(.478 * cos(t0), .478 * sin(t0), 0)
			var v = a + Vector3(.478 * cos(t1), .478 * sin(t1), 0)
			for f in [0., .5]:
				var bend = UP * .031
				var offset = Z * f * .51
				quad(
					u + offset - bend * f * 2.,
					v + offset - bend * f * 2.,
					v + offset + Z * .255 - bend * (1. - 2. * f),
					u + offset + Z * .255 - bend * (1. - 2. * f),
					IVORY,
					HIDE,
					false
				)
	for j in 3:
		block(
			p + Vector3((j - 1) * .227, .603, .371),
			Vector3(.217, .321, .368),
			[BEAM, CLAY, VELVET][j],
			.044,
			HIDE
		)


func east():
	# The final wagon stops beyond the combat edge.
	for j in range(1, 10):
		var p = Vector3(6.754 - .051 * j, .108 + .061 * j, .94 - j * .579)
		slab(p, 2.99, 2.96, .584, tint(PAVING, .92 + vary(.084)))
		for s in [-1, 1]:
			slab(p + X * s * 1.341 + UP * .093, .247, .331, .578, MILK, .04)
			slab(p + X * s * .396 + UP * .003, .053, .036, .576, Color("795f58"), .006)
		if j % 3 == 0:
			for s in [-1, 1]:
				var q = p + X * s * 1.34
				column(q, .119, .62, foundation, STONE, 8, .855)
				column_cap(q + UP * .56, .159, MILK, TRIM)
				if s < 0:
					banner(q + UP * .669 + Z * .159, .279, .502, BLUE)
	frame = Transform3D(Basis(UP, -.622), Vector3(6.619, .219, -.148))
	wagon(O)
	frame = Transform3D.IDENTITY
	guard_tower(Vector3(7.684, .363, -2.134), .824, 2.46, true, true)
	guard_tower(Vector3(5.889, .499, -3.74), .586, 1.872, false)
	crown_tree(Vector3(8.007, -.222, .919), 2.611, .956, 1, Color("ffedbb"))
	for s in [-1, 1]:
		var at = Vector3(6.72 + 1.03 * s, .341, -1.117)
		timber(at, at + UP * 2.09, .077, .08, VELVET)
		timber(at + UP * 1.97 - X * .441, at + UP * 1.97 + X * .441, .06, .07, TRIM)
		banner(at + UP * 1.94 + Z * .129, .691, 1.093, BLUE, .114 * s)
		rod(at + UP * 2.02, at + UP * 2.37, .102, .007, TRIM, METAL, 6)


# The line of the vault follows the carriageway. The spring stones sit
# on two solid piers and the northerly parapet ends *before* the gate.
func gate_bridge():
	var spring = Vector3(-6.466, -1.238, 1.164)
	arch(spring, 1.318, .793, .214, 1.565, STONEWASH, 0., 15)
	for s in [-1, 1]:
		var foot = spring + X * s * 1.438
		slab(foot, .486, 1.28, 1.69, foundation, .046)
		slab(foot + UP * .049, .502, .153, 1.733, MILK, .023)
		for i in 3:
			slab(foot + UP * (.351 + .308 * i), .39, .31, 1.424, tint(foundation, 1. + vary(.052)), .024)
	# Spandrels rest inside the arch stones, slightly behind the carved faces.
	for i in range(-5, 6):
		var x = i * .238
		var y = spring.y + .794 * sqrt(1. - pow(x / 1.466, 2.)) + .075
		slab(Vector3(spring.x + x, -.148, spring.z), .238, -.148 - y, 1.424, foundation, .012)
	for j in 11:
		var p = Vector3(-7.986 + .307 * j, .053, spring.z)
		slab(p, .303, .217, 1.428, tint(PAVING, 1. + vary(.084)), .019)
		slab(p + Z * .719 - UP * .026, .304, .224, .186, STONEWASH, .016)
	for j in 4:
		var a = Vector3(-7.95 + .816 * j, .038, 1.918)
		slab(a + UP * .273, .226, .471, .215, foundation, .024)
		slab(a + UP * .337, .276, .109, .284, MILK, .023)
		if j:
			var b = a - X * .816
			timber(a + UP * .221, b + UP * .221, .144, .12, MILK, STONE)
			for k in [1, 2]:
				column(a.lerp(b, k / 3.), .049, .22, STONEWASH, STONE, 7)
		if j == 0:
			lamp(a + UP * .34, .907)
	# The last block, beside the opening, carries the interactive crystal.
	slab(Vector3(-5.073, .06, 1.638), .484, 1.826, .595, foundation, .028)
	slab(Vector3(-5.073, .068, 1.638), .53, .19, .595, MILK, .025)
	for side in [-1, 1]:
		var last = Vector3(-6.722 + side * .373, .122, .449)
		for i in range(1, 10):
			var a = PI * .5 * i / 9.
			var next = Vector3(
				-5.947 - (.775 - .373 * side) * cos(a), .055, .449 + (.775 - .373 * side) * sin(a)
			)
			timber(last, next, .045, .009, Color("78685c"), STONE)
			last = next
		timber(last, Vector3(-4.965, .055, last.z), .045, .009, Color("78685c"), STONE)


# A paved turning bay keeps the shafts clear of the parapet. Steps climb to
# the star gate at the water's edge, leaving the north road open for the cart.
func turning_bay():
	var p = Vector3(6.493, .053, 1.359)
	slab(p - UP * .185, 3.116, 2.297, 1.512, foundation, .079)
	for i in 4:
		for j in 6:
			var q = p + X * (j - 2.5) * .531 + Z * (i - 1.5) * .399
			slab(q, .52, .237, .392, tint(PAVING, .97 + vary(.107)), .026)
			if i == 3 and j not in [2, 3, 4]:
				slab(q + Z * .195 + UP * .119, .517, .334, .183, MILK, .026)
				ivy(q + Z * .263 + UP * .097, .444)
	for i in 4:
		var q = Vector3(6.908, .137 + .093 * i, 2.247 + .166 * i)
		slab(q, 1.127, 2.06, .181, MILK, .024)
		for side in [-1, 1]:
			slab(q + X * side * .598 + UP * .045, .181, .383, .18, STONEWASH, .022)
	# The carriage ruts continue in an arc past the last bearing post.
	for side in [-1, 1]:
		var a = Vector3(6.754 + .396 * side, .089, .623)
		for i in 8:
			var t = (i + 1.) / 8.
			var angle = t * 1.471
			var next = Vector3(
				5.952 + (.802 + .396 * side) * cos(angle), .055, .623 + (.802 + .396 * side) * sin(angle)
			)
			timber(a, next, .05, .01, Color("726054"), STONE)
			a = next
		timber(a, Vector3(4.914, .055, a.z), .05, .01, Color("726054"), STONE)
	var post = Vector3(7.928, .071, 1.946)
	column(post, .148, .474, foundation, STONE, 8)
	column_cap(post + UP * .403, .172, MILK, TRIM)
	ivy(post + Z * .17 + UP * .31, .69)


func paths():
	banks(Color("77766b"))
	gate_bridge()
	turning_bay()
	for s in [-1, 1]:
		for i in range(5):
			var q = Vector3(s * (7.37 + vary(.61)), -1.922, 2.159 + i * 1.235)
			ledge(q, Vector3(1.41, 0, 1.363), 1.35 + vary(.319), foundation)
			for k in 3:
				fern(q + Vector3(s * vary(.71), 1.54, vary(.61)), .797 + vary(.235), Color("c7d472"))
		# The windbreak follows the bend of the old bridge.
		for k in 7:
			var a = Vector3(s * (8.593 + vary(.511)), -.387, -1.57 + k * 1.711)
			var r = .959 + vary(.31)
			ledge(a - UP * 1.09, Vector3(r, 0, r * .927), 1.413, Color("6b715c"))
			for j in 5:
				var b = a + UP * .464 + radial(j * 2.4) * .431
				spray(b, X * (.92 + vary(.17)), (UP - Z * .87) * .711, j % 2, Color("dbb467"))
			if k % 2 == 1:
				flowers(a + UP * .354, .497, IVORY, 9)
		for j in 4:
			var q = Vector3(s * (5.939 + vary(.129)), -1.69, 4.29 + j * .913)
			ledge(q, Vector3(.744, 0, .811), .617 + vary(.163), lining)
			scree(q + UP * .571, .484, foundation)
			if j % 3 == 0:
				folio(q + UP * .923, X * .748, (UP - .431 * Z) * .668, 3, Color("c7b089"))
			else:
				fern(q + UP * .614, .79 + vary(.23), Color("aeb17e"))
				if j == 2:
					flowers(q + UP * .619, .19, IVORY, 5)
		var tower = Vector3(s * 8.924, -.287, 4.866)
		guard_tower(tower, 1.096, 1.99 if s > 0 else 2.43, s < 0)
	# Cracked shield and spear on a pier, tied with a strip of blue cloth.
	var q = Vector3(-6.047, .117, 4.11)
	turn(q, [[1.047, -2.48], [.988, -.179], [1.078, -.03], [.973, .06]], foundation)
	column(q + UP * .061, 1.051, .12, MILK, STONE, 12, .91)
	var pole = q - X * .61 + UP * .161
	timber(pole, pole + UP * 2.686, .096, .103, BEAM)
	rod(pole + UP * 2.63, pole + UP * 3.051, .113, .008, GOLD, METAL, 6)
	for i in 5:
		column(pole + UP * (2.031 + .043 * i), .083, .041, HONEY, HIDE, 8)
	timber(pole + UP * 2.39 - X * .554, pole + UP * 2.39 + X * .554, .064, .054, TRIM)
	banner(pole + UP * 2.37 + Z * .135, .997, 1.28, BLUE)
	shield(q + Z * .673 + UP * .789, 1.132, true)
	ivy(q + Z * .99 + UP * .117, 1.17)
	for s in [-1, 1]:
		flowers(q + X * s * .653 + Z * .311 + UP * .194, .259, WHITE)
		fern(q + X * s * .631 + UP * .173, .673)
	crown_tree(Vector3(-8.527, -.438, 5.733), 1.986, .928, 1, Color("ffdeaf"), .17)
	crown_tree(Vector3(8.137, -.613, 6.063), 1.722, .861, 1, Color("fde494"), -.183)


func forecourt():
	foundation_wall(false)
	for i in range(-2, 3):
		var p = Vector3(i * 1.876, -1.064, 4.917)
		arch(p, .638, .578, .179, .412, STONEWASH, 0., 9)
		block(p + UP * .014, Vector3(1.27, 1.189, .093), SLIT, .023)
		for j in range(-3, 4):
			timber(
				p + X * j * .17 - UP * .551 + Z * .092,
				p + X * j * .17 + UP * .618 + Z * .092,
				.048,
				.061,
				NAIL,
				METAL
			)
		for s in [-1, 1]:
			var q = p + X * s * .825
			column(q - UP * .594, .16, 1.373, foundation, STONE)
			slab(q + UP * .829, .333, .169, .48, MILK, .024)
		if abs(i) == 2:
			ivy(p + UP * 1.044 + Z * .135, 1.151)
	# The wreck is still tied to the last pair of piles. Nail heads sit on
	# the surviving cross-planks. Split longitudinal boards end over water.
	for side in [-1, 1]:
		var a = Vector3(side * .678, -.197, 4.874)
		var b = Vector3(side * .678, -.247, 6.298)
		timber(a, b, .214, .272, BEAM)
		timber(a - UP * .835, b - UP * .039, .144, .129, HONEY)
		var tip = b + Vector3(side * .089, -.49 if side > 0 else -.672, .847 if side > 0 else .619)
		timber(b, tip, .214, .239, BEAM)
		for dx in [-1, 1]:
			var splinter = tip + X * dx * .056 + UP * .056
			rod(splinter, splinter + Z * (.167 + vary(.073)) - UP * .121, .057, .001, CLAY, WOOD, 4)
		var first = Vector3(side * .966, .156, 5.114)
		var last = Vector3(side * .966, .136, 6.197)
		for p in [first, last]:
			column(p - UP * 2.047, .107, 2.105, BEAM, WOOD, 9)
			for k in 3:
				column(p - UP * (.026 + .031 * k), .119, .028, HONEY, HIDE, 9)
			timber(p - X * side * .299 - UP * 1.039, p - UP * .409, .108, .111, HONEY)
		rope(first - UP * .049, last - UP * .049, .118, .021, HONEY)
		rope(last - UP * .094, tip + X * side * .011, .361, .018, HONEY)
	for j in 7:
		var p = Vector3(0, -.045 - j * .009, 4.984 + j * .199)
		timber(p - X * .889, p + X * .89, .194, .122, tint(HONEY, .87 + vary(.117)), WOOD, .045)
		for side in [-1, 1]:
			rivet(p + UP * .062 + X * .679 * side, .023, UP, NAIL)
	var brace = Vector3(0, -.227, 6.271)
	timber(brace - X * .836, brace + X * .836, .148, .197, BEAM)
	for i in 8:
		if i == 2:
			continue
		var a = Vector3(i * .213 - .738, -.11, 6.259)
		var len0 = [.49, .227, 0., .355, .469, .178, .642, .374][i]
		var axis = Vector3(vary(.086), -.263 - rng.randf() * .77, 1.).normalized()
		var b = a + axis * len0
		timber(a, b, .185, .126, tint(HONEY, .78 + vary(.119)))
		for k in [-1, 0, 1]:
			var q = b + X * k * .059
			rod(q - axis * .018, q + axis * (.078 + vary(.059)) + UP * vary(.03), .048, .002, CLAY, WOOD, 4)
	for s in [-1, 1]:
		var pier = Vector3(s * 3.91, -1.338, 6.417)
		for n in [-1, 1]:
			var a = pier + X * n * .436
			column(a - UP * .412, .126, .931, BEAM, WOOD, 9)
			for k in 4:
				column(a + UP * (.277 + k * .051), .142, .046, HONEY, HIDE)
			if n == s:
				lamp(a + UP * .537, 1.24)
		rope(pier - X * .436 + UP * .311, pier + X * .436 + UP * .311, .279, .031, BEAM)
		var anchor = pier + Z * .728 + X * .938 * s
		column(anchor - UP * .633, .105, .888, BEAM, WOOD, 8)
		rope(pier + X * .436 * s + UP * .297, anchor + UP * .128, .189, .026, HONEY)
		for k in 4:
			var w = pier + X * s * (.733 + .196 * k) + Z * (.74 + vary(.71))
			ledge(w - UP * .612, Vector3(.409, 0, .385), .686, lining)
			folio(w + UP * .347, X * .714, (UP - Z * .39) * .695, 3, Color("dee3af"))


func gallery():
	foundation_wall(true)
	for s in [-1, 1]:
		for i in range(3):
			var a = Vector3(2.884 * s, .166 + .156 * i, -5.07 - .33 * i)
			slab(a, 3.893, 1.89 + .16 * i, .354, STONEWASH, .043)
			for j in [-1, 0, 1]:
				slab(a + X * 1.279 * j + UP * .025, 1.246, .036, .276, MILK, .013)
		guard_tower(Vector3(s * 3.959, .41, -6.571), .726, 1.916, true, true)
		slab(Vector3(s * 2.16, .743, -6.661), 2.373, 2.764, 1.612, foundation, .052)
		for k in 5:
			slab(Vector3(s * (1.19 + .51 * k), 1.001, -6.23), .283, .411, .491, IVORY, .036)
		banner(Vector3(s * 2.251, .963, -5.763), .644, .439, BLUE)
	# A sight line remains open between the flanking flag towers.
	for i in 16:
		slab(Vector3(0, .032 + .075 * i, -4.976 - .394 * i), 2.156, 2.82, .408, MILK, .024)
		for s in [-1, 1]:
			slab(Vector3(s * 1.082, .093 + .075 * i, -4.976 - .394 * i), .183, .255, .412, STONEWASH, .019)
			if i % 4 == 1:
				lamp(Vector3(s * 1.082, .093 + .075 * i, -4.976 - .394 * i))
	for s in [-1, 1]:
		ledge(Vector3(3.617 * s, -2.44, -8.74), Vector3(2.96, 0, 2.541), 2.913, foundation)
		crown_tree(Vector3(2.489 * s, .459, -8.29), 2.987, 1.25, 1, tint(WHITE, .92 + vary(.09)))


func villa(p, w, h, hue):
	block(p + UP * h * .5, Vector3(w, h, w * 1.093), STONEWASH, .046)
	var ridge = p + UP * h
	for sign0 in [-1, 1]:
		var q = ridge + X * sign0 * w * .574
		var peak = ridge + UP * w * .693
		quad(
			q - Z * w * .642, q + Z * w * .642, peak + Z * w * .642, peak - Z * w * .642, hue, TILE, sign0 < 0
		)
		for k in range(5):
			var post = peak.lerp(q, (k + .76) * .2)
			timber(
				post - Z * w * .644 + UP * .014,
				post + Z * w * .644 + UP * .014,
				.048,
				.073,
				tint(hue, .747),
				TILE
			)
		timber(q + Z * w * .644, peak + Z * w * .644, .083, .09, BEAM)
		timber(q - Z * w * .643, q + Z * w * .644, .132, .111, BEAM)
		if sign0 > 0:
			triangle(
				ridge - X * w * .5 + Z * w * .547,
				ridge + X * w * .5 + Z * w * .547,
				peak + Z * w * .547,
				MILK
			)
		timber(ridge + Z * w * .587, peak + Z * w * .587, .067, .074, BEAM)
		for j in 2:
			var at = ridge + X * w * .224 * sign0 - UP * (j * .742 + .468) + Z * w * .552
			block(at, Vector3(.247, .359, .047), SLIT, .012, STONE)
			slab(at - UP * .178, .366, .064, .169, MILK, .011)
	timber(ridge + UP * w * .693 - Z * w * .66, ridge + UP * w * .693 + Z * w * .66, .096, .096, TRIM, METAL)


func skyline_keep(p, r, h, tiles):
	var q = p + UP * h
	column(p, r * 1.1, h, STONEWASH, STONE, 9, .83)
	column(q - UP * .289, r * 1.13, .189, foundation, STONE, 9)
	column(q - UP * .106, r * 1.203, .183, IVORY, STONE, 9, .972)
	for k in range(5):
		var a = (k - 2) * .605
		var trim = Z.rotated(UP, a)
		timber(q + trim * r * .954 - UP * .994, q + trim * r * .926 - UP * .434, .122, .114, SLIT, STONE)
	tiled_cone(q + UP * .038, r * 1.235, r * 2.72, tiles, PAVING, 2, 7, .336)


func valley():
	sky()
	ridge(-28., .77, 1.18, Color("456694"))
	ridge(-21., -.491, .85, Color("478592"))
	for s in [-1, 1]:
		for k in 12:
			var foot = Vector3(s * (5.461 + .967 * k), -2.063, -13.973 + vary(1.242))
			var height = 2.773 + vary(.72)
			ledge(foot, Vector3(1.774, 0, 2.11), height, Color("4d6379"))
			plume(foot + UP * height, 1.961, 1, Color("908670"))
			if k % 4 == 0:
				skyline_keep(foot + UP * .647, .702, 3.022, Color("4d6993"))
		# Closely spaced gables follow the old riverbank. Vary both setbacks and heights.
		ledge(Vector3(8.719 * s, -2.266, -11.83), Vector3(7.741, 0, 3.162), 2.091, foundation)
		for i in 7:
			var q = Vector3((2.26 + i * 1.88) * s, -1.03, -11.53 - vary(.777))
			villa(q, 1.571 + vary(.192), 2.39 + vary(.787), RUSSET if i % 3 else ROOF)
			if i in [1, 4, 5]:
				crown_tree(q + Z * 1.19, 2.764 + vary(.58), .911, 1, Color("e09061"))
		var at = Vector3(8.24 * s, -.382, -7.691)
		for j in range(-2, 3):
			var a = at + X * j * 1.622
			block(a, Vector3(1.622, 2.897, 1.464), STONEWASH, .064)
			slab(a + UP * 1.533, 1.636, .19, 1.518, IVORY)
			for k in [-1, 0, 1]:
				block(a + Vector3(.532 * k, 1.74, .614), Vector3(.279, .549, .327), MILK, .033)
			if (j + s) % 3 == 0:
				banner(a + Vector3(0, 1.561, .818), .644, 1.304, BLUE)
		skyline_keep(at + X * s * .942, .769, 2.78 + vary(.692), ROOF if s < 0 else RUSSET)
		for k in 5:
			var q = Vector3(s * (10.29 + vary(.329)), -.343, -5.29 + k * 2.12)
			villa(q, 1.667 + vary(.19), 2.44 + vary(.79), [ROOF, RUSSET][(k + int(s > 0)) % 2])
			if k % 2 == 0:
				crown_tree(q - X * s * 1.14, 2.44 + vary(.38), 1.169, 1, Color("febd78"))
	# A broad recessed gallery flanked by two slender spires. The royal standard in the gap
	# aligns with the old road in the chapter panorama.
	for j in range(-4, 5):
		var a = Vector3(j * .665, -.178, -12.171)
		block(a, Vector3(.666, 4.877, 2.703), STONEWASH, .036)
		var b = a + Z * 1.379
		loophole(b + UP * 1.405, .819)
		timber(b - X * .329, b - X * .329 + UP * 2.467, .127, .181, MILK, STONE)
	slab(Vector3(0, 2.377, -12.163), 6.091, .192, 2.81, IVORY)
	for i in 3:
		slab(
			Vector3(0, 2.62 + i * .257, -12.163), 5.81 - i * .55, .284, 2.864 - i * .601, ROOF, .037, 0., TILE
		)
	for s in [-1, 1]:
		skyline_keep(Vector3(s * 2.29, -.652, -11.56), .559, 3.699, VELVET)
		skyline_keep(Vector3(s * 3.644, -.849, -13.51), .429, 3.46, RUSSET)
		skyline_keep(Vector3(s * 1.027, -1.214, -13.11), .461, 3.885, ROOF)
	var a = Vector3(0, 2.516, -10.593)
	timber(a - UP * 2.24, a + UP * 2.31, .112, .122, TRIM, METAL)
	timber(a + UP * 1.883 - X * .633, a + UP * 1.883 + X * .633, .084, .111, TRIM, METAL)
	rod(a + UP * 2.17, a + UP * 2.682, .147, .018, GOLD, METAL, 8)
	banner(a + UP * 1.861 + Z * .071, 1.111, 2.631, BLUE)


func water():
	basin()
