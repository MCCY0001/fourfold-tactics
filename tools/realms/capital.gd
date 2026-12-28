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
	slab(p - UP * .034, 3.045, 2.131, 3.871, foundation, .093)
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
	for j in 10:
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


func paths():
	banks(Color("77766b"))
	for s in [-1, 1]:
		span(s, STONE, 1)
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
	# The last joist stops over the river. Broken timbers hang below the deck.
	for sign0 in [-1, 1]:
		var a = Vector3(sign0 * .742, -.27, 4.801)
		var b = a + Z * 2.54 - UP * .221
		timber(a, b, .284, .327, BEAM)
		timber(a - UP * .718, b, .213, .166, HONEY)
		for z in [.37, 1.844]:
			var p = a + Z * z + X * sign0 * .22
			column(p - UP * 1.53, .124, 1.881, BEAM)
			for k in 4:
				column(p + UP * .11 + UP * .037 * k, .136, .034, HONEY, HIDE)
			timber(p - X * sign0 * .326 - UP * .94, p - UP * .16, .121, .131, HONEY)
		rope(
			a + Z * .37 + UP * .192 + X * sign0 * .22,
			a + Z * 1.844 + X * sign0 * .22 + UP * .192,
			.237,
			.024,
			CLAY
		)
	for j in 10:
		var p = Vector3(0, -.057 - j * .019, 5.042 + j * .211)
		if j > 6:
			p.y -= .15 * (j - 6)
			p.x += .133 * (j - 6)
		var a = p - X * .915
		var b = p + X * .917
		if j > 6:
			a.x += vary(.173) + .19
			b.y += .221
		timber(a, b, .206, .142, tint(HONEY, .92 + vary(.137)))
		for s in [-1, 1]:
			rivet(p + UP * .076 + X * s * .718, .027, UP, STEEL)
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
		rope(pier + X * .436 * s + UP * .297, pier + Z * 1.03 + X * 1.231 * s, .189, .026, HONEY)
		for k in 4:
			var w = pier + X * s * (.733 + .196 * k) + Z * (.74 + vary(.71))
			ledge(w - UP * .612, Vector3(.409, 0, .385), .686, lining)
			folio(w + UP * .347, X * .714, (UP - Z * .39) * .695, 3, Color("dee3af"))
	for j in 5:
		var a = Vector3(j * .38 - .69, -.42, 6.768)
		timber(a, a + Z * (.75 + vary(.367)) - UP * (.54 + vary(.3)), .133, .086, BEAM)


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
