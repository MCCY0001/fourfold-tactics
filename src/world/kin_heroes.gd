extends "res://src/world/visages.gd"
## Garment sockets are measured on the individual body, from the sole.
const W = preload("res://data/wardrobe.gd")
const EYES = [.88, .751, .917, .86, .915, .838, .87, .885]
const SHOULDERS = [.555, .468, .568, .53, .594, .51, .53, .566]
const HIPS = [.247, .211, .292, .24, .231, .256, .245, .277]
const SPAN = [.25, .291, .202, .25, .326, .198, .24, .223]
const STANCE = [.117, .104, .09, .14, .152, .083, .145, .09]
const SHELL = ["637aa2", "92512e", "348665", "73263a", "99502e", "d5ddec", "3c77cd", "352054"]
const INK = ["243052", "472532", "153a39", "321924", "3d2222", "562c5a", "242750", "25173e"]
var shoulder
var hip
var span
var dark
var plate
var height
var jewel


func _init(artist, species, outfit):
	model = artist
	race = species
	parts = outfit
	shoulder = SHOULDERS[race]
	hip = HIPS[race]
	span = SPAN[race]
	plate = SHELL[race]
	dark = INK[race]
	height = EYES[race]
	jewel = JEWEL[race]


func cloth(slot):
	return W.FABRIC[race][parts[slot]]


func trim(slot):
	return W.EDGE[race][parts[slot]]


func build(weapon):
	var back = mark()
	wear(W.BACK)
	joint("cape", back, Vector3(-span, shoulder, 0))
	if race == 5:
		var tail = mark()
		brushes(9 if parts[W.BACK] == 5 else 3)
		joint("tail", tail, Vector3(-.108, hip, 0))
	wear(W.FEET)
	wear(W.LEGS)
	var body = mark()
	wear(W.CHEST)
	panel(body, Vector3.ZERO, -.25 if race != 4 else -.34)
	block(0, shoulder + .089, 0, span * 1.12, .202, span * 1.14, dark)
	for j in 3:
		block(
			.009,
			shoulder + .061 + .035 * j,
			0,
			span * 1.51 - .019 * j,
			.058,
			span * 1.86 - .025 * j,
			trim(W.CHEST) if j == 0 else cloth(W.CHEST),
			-.08
		)
	jewelcut(Vector3(span * .81, shoulder + .07, 0), .066, jewel)
	var head = mark()
	face()
	wear(W.HEAD)
	var neck = Vector3(.103 if race == 4 else .015, height, 0)
	var facing = Basis(Vector3.UP, -.145)
	if race == 4:
		facing = Basis(Vector3.BACK, -.085) * facing
	orient(head, neck, facing)
	joint("skull", head, neck - Vector3.UP * .166)
	wear(W.SHOULDERS)
	sleeves(weapon)


func wear(slot, preview = false):
	var start = mark()
	var n = parts[slot]
	var dye = cloth(slot)
	var rim = trim(slot)
	match slot:
		W.HEAD:
			headpiece(n, dye, rim)
		W.CHEST:
			cuirass(n, dye, rim)
		W.SHOULDERS:
			for s in [1] if preview else SIDES:
				mantle(n, dye, rim, s)
		W.LEGS:
			hem(n, dye, rim)
		W.FEET:
			boots(n, dye, rim, preview)
		W.BACK:
			backpiece(n, dye, rim)
	if not preview:
		model.inlay(race, parts, slot, start)


func headpiece(n, dye, rim):
	match race:
		0:
			if n in [1, 3, 4]:
				for j in 4:
					metal(
						-.032, .118 + .051 * j, 0, .54 - .045 * j, .08, .554 - .034 * j, dye, 0., -.06, -.22
					)
				for s in SIDES:
					metal(.006, .002, .246 * s, .148, .218, .055, rim, -.12, 0., .32)
					metal(.015, .007, .269 * s, .112, .156, .025, dye, -.12)
				for i in 6:
					block(
						.061 - .059 * i,
						.322 + .072 * sin(i * .76),
						0,
						.095,
						.087,
						.068,
						"ef4130" if n == 4 else rim,
						.35 - .2 * i,
						-.18
					)
			for s in SIDES:
				metal(-.025, .121, s * .255, .415, .061, .035, rim, -.09)
				for i in 2 + n:
					metal(
						.154 - .055 * i,
						.138 + .022 * i,
						.257 * s,
						.041,
						.112 + .007 * i,
						.043,
						rim,
						.47,
						0.,
						-.65
					)
				jewelcut(Vector3(.099, .132, .289 * s), .044, jewel)
			metal(.213, .105, 0, .064, .057, .442, rim)
			jewelcut(Vector3(.259, .121, 0), .085, rim)
			jewelcut(Vector3(.283, .121, 0), .057, dye)
		1:
			for i in 4:
				metal(
					-.014,
					.115 + .054 * i,
					0,
					.56 - i * .055,
					.086,
					.607 - .056 * i,
					dye if i % 2 == 0 else plate,
					0.,
					-.06,
					-.22
				)
			metal(.021, .103, 0, .64, .049, .636, rim)
			for s in SIDES:
				for i in 5:
					metal(.211 - .105 * i, .153, .284 * s, .044, .041, .034, rim, .785)
				metal(-.074, .022, s * .288, .145, .163, .071, plate)
				jewelcut(Vector3(-.066, .026, .324 * s), .088, rim)
			for i in 1 + n % 3:
				var z = .145 * (i - .5 * (n % 3))
				metal(.239, .212, z, .107, .143, .142, "65433f", .0)
				metal(.284, .214, z, .046, .119, .118, rim)
				block(.309, .212, z, .03, .081, .083, jewel if not n else "63eaff", 0., 0., 0., .4, .62)
			for i in 3:
				metal(-.155 + i * .12, .308, .0, .13, .044, .085, rim, .21 - .21 * i)
			if n >= 3:
				for s in SIDES:
					for i in 1 + n - 3:
						metal(-.149 + i * .078, .255, .182 * s, .058, .135, .057, rim, .37)
		2:
			for s in SIDES:
				for j in 6:
					var x = .209 - .079 * j
					var y = .089 + .018 * j
					metal(x, y, .236 * s, .1, .024, .031, rim, -.24)
					if j < 3 + n % 4:
						block(
							x - .018,
							y + .046,
							.245 * s,
							.048,
							.134 + .018 * (n % 3),
							.028,
							dye,
							.79,
							0.,
							-.78,
							.27
						)
						metal(x - .011, y + .047, .259 * s, .014, .107, .017, rim, .79)
				jewelcut(Vector3(.129, .11, .264 * s), .057, rim)
				if n >= 3:
					bloom(.049, .169, s * .278, 3 + n, dye, rim)
			metal(.247, .099, 0, .035, .023, .376, rim)
			jewelcut(Vector3(.257, .087, 0), .046, "26c698" if not n else rim)
		4:
			for s in SIDES:
				metal(-.018, .142, s * .257, .493, .061, .061, dye, .075)
				for j in 3 + n:
					metal(.195 - .058 * j, .149 + .006 * j, s * .296, .033, .051, .026, rim, .23)
				for j in 2 + (n % 3):
					block(
						.156 - .139 * j,
						.192 + .027 * j,
						.253 * s,
						.057,
						.169 + .011 * n,
						.061,
						BONE if n not in [2, 4] else dye,
						.56,
						0.,
						-.86,
						.14
					)
				if n in [3, 5]:
					block(.175, .037, .286 * s, .084, .224, .066, BONE, -.21, 0., .61)
			metal(.252, .145, 0, .042, .047, .401, dye)
			jewelcut(Vector3(.283, .152, 0), .071, rim)
		5:
			for s in SIDES:
				var y = .124 if s > 0 else .099
				metal(-.074, y, s * .237, .27, .031, .037, rim, .14)
				bloom(.018, y, .263 * s, (5 + n) if s > 0 else 4, rim, dye)
				for j in 3 + n:
					block(-.072, y - .017 * j, s * .283, .016, .022, .019, SUN)
				jewelcut(Vector3(-.072, y - .07 - .017 * n, s * .283), .05, jewel if not n else rim)
				if n in [2, 3, 5]:
					for j in 2:
						metal(-.107 + .052 * j, .151, .255 * s, .023, .167, .026, SUN, .59)
		7:
			# A curved cowl with an actual cavity, beaked lip and overhang.
			for j in 8:
				var t = j / 7.
				var d = .546 - .16 * t * t
				block(
					-.133 - .13 * t * t,
					-.123 + .064 * j,
					0,
					.315 - .134 * t,
					.109,
					d,
					dye if j % 3 else dark,
					.04,
					0.,
					-.04
				)
			for s in SIDES:
				for i in 5:
					var x = .147 - .031 * i
					block(x, .16 - .067 * i, s * (.157 + .021 * i), .179, .13, .143, dye, .16)
					metal(x + .086, .16 - .067 * i, s * (.149 + .021 * i), .041, .1, .079, rim, .34)
					block(x + .102, .157 - .067 * i, s * (.151 + .021 * i), .027, .069, .046, dark, .34)
				for j in 5:
					block(.09 - j * .076, .114, s * .219, .139, .291, .126, dye if j % 2 else "452274", -.22)
				for i in 2 + n:
					jewelcut(Vector3(.063 - .058 * i, .079, .289 * s), .032, rim)
			for i in 5:
				block(
					.088 - .088 * i,
					.205 + .049 * i,
					0,
					.416 - .073 * i,
					.119,
					.496 - .087 * i,
					dye,
					-.19,
					0.,
					-.27
				)
				metal(.278 - .126 * i, .193 + .048 * i, 0, .04, .042, .438 - .085 * i, rim, -.19)
			jewelcut(Vector3(.269, .172, 0), .085, rim)
			jewelcut(Vector3(.302, .172, 0), .056, jewel)
			if n >= 2:
				for s in SIDES:
					for i in n:
						metal(.176 - .087 * i, .25, .162 * s, .028, .117 + .023 * i, .027, rim, .53, 0., -.87)


func bloom(x, y, z, num, dye, rim):
	for j in num:
		var t = j * TAU / num
		block(x + .048 * cos(t), y + .048 * sin(t), z, .072, .042, .04, dye, t, .25, 0., .1)
	jewelcut(Vector3(x, y, z + signf(z) * .027), .048, rim)


func cuirass(n, dye, rim):
	var y = shoulder
	var size = span
	var belt = hip + .058
	var w = [.27, .371, .219, .31, .417, .221, .34, .234][race]
	var h = y - belt
	block(0, belt + h * .43, 0, w, h + .128, size * 1.56, dye, 0., .01, .32)
	metal(0, belt, 0, w * 1.13, .065, size * 1.73, dark)
	metal(w * .55, belt, 0, .05, .067, .103, rim)
	jewelcut(Vector3(w * .65, belt, 0), .046, jewel)
	for s in SIDES:
		if race == 0:
			for j in 3 + n % 3:
				metal(
					.042, y - .145 + .05 * j, s * .087, .284, .067, .19, plate if j % 2 else dye, .11, 0., .15
				)
			bar(Vector3(.192, y + .045, .169 * s), Vector3(.203, y - .091, 0), .03, .037, rim, 0., .8)
		elif race == 1:
			block(.19, y - .095, .109 * s, .059, .214, .177, "74361e")
			bar(Vector3(.182, y + .065, .167 * s), Vector3(.237, belt, .125 * s), .033, .073, rim)
			for j in 3:
				metal(.218, .284 + .047 * j, s * .173, .035, .035, .033, SUN)
		elif race == 2:
			for j in 4:
				block(
					.116,
					y - .026 - .036 * j,
					s * (.094 - j * .011),
					.045,
					.122,
					.074,
					"8bc24e" if j % 2 and not n else dye,
					-.26,
					0.,
					-.59
				)
			bar(Vector3(.119, y + .072, .14 * s), Vector3(.164, belt + .034, 0), .023, .039, rim)
		elif race == 4:
			block(.189, .469, .112 * s, .175, .195, .207, SKIN[4], .19, 0., .24)
			for j in 5:
				block(.259 - .023 * j, .504 - .043 * j, s * (.192 - .045 * j), .065, .057, .084, dye, -.41)
			for j in 3:
				block(.249, .441 - .029 * j, .146 * s, .044, .063, .031, BONE, -.28)
		else:
			for j in 3:
				bar(
					Vector3(.082, y + .047 - .044 * j, .135 * s),
					Vector3(.131, y - .061 - .039 * j, -.021 * s),
					.044,
					.039,
					[rim, "fff1df", dye][j] if race == 5 else [dye, rim, dark][j]
				)
			if race == 5:
				block(0, belt + .048, 0, w * 1.087, .073, span * 1.83, "d83b55" if not n else rim)
				bloom(.149, belt + .05, s * .091, 5, dye, rim)
			else:
				jewelcut(Vector3(.144, y - .073, .08 * s), .051, rim)
	for j in 2 + n:
		var a = j * TAU / (2 + n)
		metal(.75 * w, y - .052 + .061 * sin(a), .07 * cos(a), .033, .022, .045, rim, .15)
	jewelcut(Vector3(.77 * w, y - .053, 0), .078, rim)
	jewelcut(Vector3(.85 * w, y - .053, 0), .046, jewel if n == 0 else dye)
	if n >= 3:
		model.regalia(race, parts, height, span * .78, W.CHEST)


func mantle(n, dye, rim, s):
	var a = mark()
	var base = plate if not n else dye
	match race:
		0:
			for j in 3:
				metal(-.016, .059 - j * .051, 0, .222 + .039 * j, .087, .141 + .017 * j, base, -.09, 0., -.16)
				metal(-.016, .03 - j * .051, .015 * s, .226 + .039 * j, .021, .154 + .017 * j, rim, -.09)
			for j in 3:
				metal(.075 - j * .083, .019, .093 * s, .03, .058, .019, rim, -.27)
		1:
			for j in 3:
				metal(0, .076 - j * .063, 0, .224 + .039 * j, .086, .183, base if j != 1 else "543440", -.09)
			for j in 6:
				var t = j * TAU / 6.
				metal(.092 * cos(t), .008 + .065 * sin(t), .092 * s, .035, .034, .027, rim, .785)
			metal(0, .015, .096 * s, .105, .107, .04, dark, .79)
			jewelcut(Vector3(0, .015, .126 * s), .046, jewel)
		2:
			for j in 5:
				block(
					.064 - .054 * j,
					.016 + .014 * j,
					.021 * j * s,
					.106,
					.173 - .012 * j,
					.116,
					"6eb536" if not n and j % 2 else dye,
					.64,
					-.18,
					-.39,
					.19
				)
				metal(
					.072 - .054 * j,
					.046 + .014 * j,
					(.051 + .021 * j) * s,
					.018,
					.145 - .013 * j,
					.026,
					rim,
					.64
				)
		4:
			block(-.024, .024, 0, .333, .171, .21, "613525", -.14)
			for j in 5:
				block(
					.125 - .069 * j,
					.006 + .027 * sin(j),
					.089 * s,
					.095,
					.161,
					.074,
					BONE if j % 2 else "d4ad71",
					.2,
					0.,
					.31
				)
			for i in 3:
				bar(
					Vector3(-.136 + .111 * i, .054, .054 * s),
					Vector3(-.226 + .118 * i, .213 - .019 * i, .131 * s),
					.072,
					.067,
					BONE,
					-.93
				)
		5:
			for i in 4:
				block(
					.031 - i * .033,
					.031 - .043 * i,
					s * .019 * i,
					.171 + .027 * i,
					.081,
					.137,
					dye if i < 3 else rim,
					.36,
					0.,
					-.17
				)
			bloom(-.034, -.034, .122 * s, 5, rim, SUN)
		7:
			for i in 4:
				metal(
					-.049,
					-.113 + i * .06,
					s * .011 * i,
					.229 + .036 * i,
					.082,
					.154,
					base if i % 2 else dye,
					.24,
					0.,
					-.26
				)
				metal(-.044, -.128 + i * .06, s * .012 * i, .232 + .036 * i, .024, .161, rim, .24)
			jewelcut(Vector3(-.062, -.007, .113 * s), .071, jewel)
	if n > 0:
		for j in 1 + n:
			var t = j * PI / (n + 2)
			metal(
				.094 * cos(t),
				.073 + .066 * sin(t),
				s * .076,
				.038,
				.069 if n != 2 else .125,
				.047,
				rim,
				t - .9,
				0.,
				-.47
			)
	if n >= 3:
		model.mantle(race, n, 0., s * .36, dye, rim)
	panel(a, Vector3(-.033, shoulder, s * span), -.09 * s)


func hem(n, dye, rim):
	var start = mark()
	if race == 7:
		for i in 7:
			block(
				-.013 * i * i,
				.356 - .044 * i,
				0,
				.231 - .026 * i,
				.077,
				.308 - .038 * i,
				dark if i % 2 else dye,
				.082 * i,
				0.,
				.26
			)
		for s in SIDES:
			for i in 4 + n:
				block(
					-.037 * i,
					.321 - .027 * i,
					(.133 - .009 * i) * s,
					.062,
					.165 - .006 * i,
					.04,
					dye if i % 2 else rim,
					-.33,
					0.,
					.7
				)
		joint("tail", start, Vector3(0, .326, 0))
		return
	var size = span * .88
	block(0, hip, 0, span * 1.21, .118, size * 1.93, dark)
	for s in SIDES:
		for i in 3 + n:
			var f = float(i) / (2 + n)
			var y = hip + .034 - .074 * f
			var width = span * 1.23 - .115 * f
			var x = span * (.46 - f)
			if race == 1:
				metal(x, hip + .017, s * size, .046, .049, .072, rim)
				block(x, hip - .031, s * size, .041, .071, .058, "73301c")
			elif race == 5:
				block(
					.031, hip - .037 * f, s * (size + .021 * f), width, .092, .066, dye if i % 2 else rim, .12
				)
			else:
				block(
					x,
					y,
					s * size,
					.075,
					.14,
					.048,
					dye if i % 2 else plate,
					.22,
					0.,
					-.26,
					.58 if race == 0 else .05
				)
				metal(x, y - .055, s * (size + .02), .064, .024, .022, rim, .18)
		if race == 4:
			for i in 3:
				block(
					.15 - i * .104,
					hip - .044,
					s * (size + .013),
					.051,
					.138 - .018 * i,
					.055,
					BONE,
					-.2,
					0.,
					.76
				)
	var drape = .157 if race in [0, 1, 2, 5] else .107
	for i in range(-2, 3):
		var len0 = drape - .022 * abs(i)
		block(
			size * .812,
			hip + .022 - len0 * .5,
			i * size * .337,
			.061,
			len0,
			.084,
			dye if abs(i) < 2 else rim,
			.22
		)
		metal(size * .812 + .022, hip + .033 - len0, i * size * .337, .042, .032, .074, rim)
	joint("skirt", start, Vector3(0, hip + .057, 0))


func boots(n, dye, rim, preview):
	if race == 7:
		var a = mark()
		for i in 5 + n:
			var t = TAU * i / (5 + n)
			var c = Vector3(.178 * cos(t), .099 + .047 * sin(2 * t), .193 * sin(t))
			bar(c, c + Vector3(-.084, .071, 0), .044, .04, rim, -.8, 0., .82)
			jewelcut(c, .048, dye, .77)
		joint("wisps", a, Vector3(0, .126, 0))
		return
	var heavy = race in [1, 4]
	for s in [1] if preview else SIDES:
		var a = mark()
		var x = -s * STANCE[race]
		var z = s * span * .58
		var w = span * .64
		var length = .263 if heavy else (.226 if race == 0 else .193)
		block(x, (hip + .102) * .5, z, w * .676, hip - .052, w * .73, dark)
		block(x + .029, .031, z, length, .061, w, "402633" if race != 5 else "a63845")
		block(x, .099, z, length * .773, .114, w * .99, dye, .0, 0., -.15)
		for i in 3:
			block(
				x + length * (.51 - .15 * i),
				.069 + .015 * i,
				z,
				length * .203,
				.07,
				w * .965,
				plate if race in [0, 1] else dye,
				-.38,
				-.12,
				0.,
				.67 if race in [0, 1] else .16
			)
		if race == 4:
			for j in range(-1, 2):
				block(x + .172, .054, z + .053 * j, .092, .059, .049, BONE, .23, -.56)
		for i in 1 + n:
			var h = .129 + .059 * i / maxi(1, n)
			metal(x - .018, h, z, length * .712, .019 if n else .033, w * 1.08, rim, .17)
		if race in [0, 1, 4] or n in [2, 3]:
			metal(x + .043, .14, z + s * w * .49, .091, .084, .031, rim, .74)
			jewelcut(Vector3(x + .043, .141, z + s * w * .611), .042, dye)
		if race == 2 or n == 5:
			block(x - .073, .148, z + .04 * s, .057, .135, .063, rim, .71, 0., -.65)
		if race == 5:
			jewelcut(Vector3(x + .06, .114, z + .061 * s), .035, SUN)
		joint("leg" + str(s), a, Vector3(x, hip + .024, z))


func brushes(num):
	for i in num:
		var s = float(i) / float(num - 1) - .5
		for j in 9:
			var t = j / 8.
			var a = sin(t * PI)
			var size = .091 + (.122 if num == 3 else .076) * a
			var y = .211 + (.51 - absf(s) * .47) * t * t - .043 * sin(PI * t)
			var x = -.148 - .411 * t - .059 * sin(PI * t * 1.5) + absf(s) * .026
			block(
				x,
				y,
				s * t * (.72 if num == 3 else 1.16),
				size,
				.182,
				size,
				["b2a4dc", "dcd2f8", "fbfbff", "fff6fc", "fcb4cb"][mini(4, int(j / 2))],
				-.84 + .107 * j,
				.18,
				-.22
			)
			if j in [3, 4, 6]:
				block(
					x - .066, y + .031, s * t * .77, size * .58, .139, size * .73, "fff3f9", -.45, .16, -.72
				)


func backpiece(n, dye, rim):
	var x = -span * .88
	var y = shoulder
	match race:
		0, 2, 4:
			if not (race == 2 and n in [1, 2, 3, 5]) and not (race == 4 and n in [1, 2, 3, 5]):
				# Draped cloth panels fold around the back and separate at the hem.
				for i in range(-3, 4):
					for j in 6:
						var t = j / 5.
						var c = dye if i % 2 == 0 else Color(dye).darkened(.24)
						var h = y - t * (y - (.091 if n != 4 else .219)) + .013 * abs(i)
						var px = x - .212 * t + .014 * abs(i) - .027 * (i % 2)
						block(
							px,
							h,
							i * span * (.252 + t * .076),
							.081,
							.131,
							span * .372,
							rim if j == 5 and (i % 2 == 0 or race == 0) else c,
							-.398,
							.0,
							-.2
						)
				if race == 4:
					for i in range(-3, 4):
						block(x - .068, y + .027, i * .082, .128, .115, .111, BONE, -.34)
		1:
			for j in range(-3, 4):
				block(x - .089, y - .041, j * .061, .215, .341, .063, "754126" if j % 2 else dye, -.116)
			for i in range(-1, 2):
				metal(x - .081, y - .052 + .123 * i, 0, .245, .038, .445, rim, -.116)
			for i in 5:
				block(
					x - .072,
					y + .111,
					.072 * (i - 2),
					.075,
					.164 + .11 * sin(i),
					.068,
					"72e9f7" if n == 2 else plate,
					.31,
					0.,
					-.46
				)
		5:
			for s in SIDES:
				for j in 5:
					block(x - .038 * j, y - .03 * j, s * .162, .085, .079, .047, dye, -.47)
				jewelcut(Vector3(x - .143, y - .12, s * .174), .066, SUN)
		7:
			for s in SIDES:
				for j in 7:
					block(
						x - .169 * sin(.54 * j),
						y - .051 * j,
						.167 * s,
						.153,
						.091,
						.092,
						dye if j % 2 else dark,
						.151 * j
					)
					metal(x - .169 * sin(.54 * j), y - .051 * j, .209 * s, .045, .063, .037, rim, .151 * j)
	if n >= 3:
		model.relic(race, n, x - .056, y, dye, rim)
	elif n or race in [5, 7]:
		model.back_piece(race, n, y + .225, span * .72)
	if race == 0 and n == 2:
		for j in range(-3, 4):
			metal(
				x - .209 + .023 * abs(j),
				y - .276 + .056 * abs(j),
				j * .057,
				.028,
				.093,
				.046,
				rim,
				-.38,
				0.,
				-.7
			)
	if race == 7 and n == 5:
		for j in 12:
			var a = TAU * j / 12.
			jewelcut(Vector3(x - .271, y + .396 * sin(a), .396 * cos(a)), .058 if j % 3 else .086, rim)
	if race == 0 and n in [0, 2, 4, 5]:
		for s in SIDES:
			for j in 6:
				block(x - .073 - .038 * j, y - .08 * j, s * (.172 - .017 * j), .033, .093, .02, rim, -.42)
		for j in 4:
			metal(x - .137 - .035 * j, y - .147 - .075 * j, .0, .032, .078, .133 - j * .027, rim, -.43)
	if race == 4 and n == 0:
		for j in range(-3, 4):
			var z = .083 * j
			for i in 4:
				block(
					x - .084 - i * .039,
					y - .067 * i,
					z,
					.086,
					.137,
					.097,
					["dbb573", "7e482c", "57372b"][abs(j) % 3],
					-.43,
					0.,
					.41
				)
			block(x - .314, y - .462 + .029 * sin(j * 1.51), z, .082, .13, .099, "532d26", -.53, 0., .68)
	if race == 2 and n == 2:
		for j in 5:
			var z = (j - 2) * .051
			block(x - .11, y, z, .037, .465, .035, "925126", .38)
			block(x - .19, y + .21, z, .073, .101, .053, rim, .38)
	if race == 2 and n in [1, 3, 5]:
		for s in SIDES:
			for j in 6:
				var tip = Vector3(x - .233, y + .251 - j * .078, s * (.53 - .017 * j))
				bar(Vector3(x, y - .142, s * .059), tip, .084, .073, dye, .27, .21)
				jewelcut(tip, .049, rim)


func hand(at, s):
	var a = mark()
	var dye = plate if race not in [2, 5] else "835044"
	block(0, 0, 0, .109, .104, .117, dark)
	for i in 4:
		metal(.047 - i * .027, .002, s * .057, .025, .076, .032, dye)
	block(.048, -.033, .019 * s, .046, .051, .069, dye, .23)
	metal(-.059, .0, 0, .024, .116, .126, trim(W.SHOULDERS))
	panel(a, at, 0.)


func arm(a, b, label):
	var first = mark()
	bar(a, b, .108, .105, plate)
	bar(a.lerp(b, .52), a.lerp(b, .73), .136, .13, trim(W.SHOULDERS), 0., .75)
	if label != "":
		joint(label, first, a)


func grasp(label, s):
	var first = mark()
	var j = model.joints[label]
	hand(j[0], s)
	for i in range(first, mark()):
		j[1].append([i, model.cubes[i][0]])


func sleeves(weapon, custom_main = false, custom_off = false):
	var y = shoulder - .126
	for s in SIDES:
		block(.011, y + .021, s * span, .144, .173, .124, cloth(W.CHEST), .23)
		metal(.042, y - .013, s * span, .134, .057, .134, trim(W.SHOULDERS), .23)
	var start = mark()
	if weapon < 0:
		for s in [-1] if custom_main else SIDES:
			var wrist = mark()
			var elbow = Vector3(.059, y, .97 * span * s)
			var palm = Vector3(.214, y - .04 * s, span * s)
			arm(elbow, palm, "")
			hand(palm, s)
			joint("hand" + str(s), wrist, elbow)
		return
	model.held_item(weapon, maxf(y, .429) if weapon in [1, 35] else y, false)
	var bow = weapon in [1, 35]
	var near_side = -1 if bow else 1
	var elbow = Vector3(.07, y - .016, near_side * span)
	arm(elbow, model.joints.grip[0], "forearm")
	if bow:
		var nock = model.joints.string[0]
		arm(Vector3(.068, y, span), nock, "off_arm")
		joint("draw_hand", mark(), nock)
		grasp("draw_hand", 1)
	elif model.joints.has("second"):
		var second = model.joints.second
		var point = Vector3(.248, y + .036, -span)
		var delta = point - second[1][0][1].origin
		model.joints.grip[1].resize(model.joints.grip[1].size() - second[1].size())
		second[0] = point
		for piece in second[1]:
			piece[1].origin += delta
			model.cubes[piece[0]][0] = piece[1]
		arm(Vector3(.064, y, -span), point, "off_arm")
		grasp("second", -1)
	elif not custom_off:
		var palm = Vector3(.198, y + .021, -span)
		arm(Vector3(.069, y, -span), palm, "")
		hand(palm, -1)
	grasp("grip", 1)
	joint("carry", start, Vector3(.019, y, 0))
