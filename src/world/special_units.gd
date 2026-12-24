extends "res://src/world/voxel_parts.gd"
## Non-humanoid rigs. A wing pair can contain multiple members of a flock.
const SIDES = [-1, 1]
const GOLD = "ffb443"
const STEEL = "94aec8"
const NIGHT = "23314e"
const IVORY = "fff0ce"


func _init(artist):
	model = artist


func build(k):
	match k:
		6:
			cavalry()
		7:
			gryphon()
		82:
			wyrm()
		50:
			automaton()
		61:
			colony()
		88:
			spectre()


func cavalry():
	for j in range(-3, 4):
		block(
			.1 * j,
			.459 + .015 * abs(j),
			0,
			.117,
			.311 - .018 * abs(j),
			.349 - .016 * abs(j),
			IVORY,
			0.,
			0.,
			.15
		)
		for s in SIDES:
			block(.101 * j, .463, s * .162, .106, .241 - .017 * abs(j), .062, model.team)
			metal(.101 * j, .356 + .01 * abs(j), s * .182, .103, .031, .054, GOLD)
	for i in SIDES:
		for s in SIDES:
			var a = mark()
			var anchor = Vector3(i * .231, .405, .115 * s)
			block(i * .231, .293, .115 * s, .107, .234, .113, "d8b590", .16 * i)
			metal(i * .249, .214, .115 * s, .114, .113, .126, STEEL, .31)
			block(i * .25, .122, .115 * s, .08, .188, .082, IVORY, -.18 * i)
			metal(i * .25, .101, .115 * s, .104, .046, .102, GOLD)
			block(i * .25 + .017, .045, .115 * s, .151, .084, .107, NIGHT, -.093)
			joint("hoof%d_%d" % [i, s], a, anchor)
	var tail = mark()
	for i in 6:
		block(
			-.353 - .046 * i,
			.5 - .066 * i,
			0,
			.127,
			.136,
			.126,
			"744027" if i % 2 else "47262b",
			-.36,
			0.,
			.14
		)
	joint("tail", tail, Vector3(-.293, .49, 0))
	var neck = mark()
	block(.32, .634, 0, .23, .427, .241, IVORY, -.51)
	for i in 5:
		block(.131 + .041 * i, .596 + .067 * i, 0, .157, .107, .198, "965030" if i % 2 else "75331d", -.49)
		metal(.433 + .026 * i, .551 + .061 * i, 0, .04, .074, .224, GOLD, -.43)
	block(.463, .812, 0, .313, .257, .261, IVORY, -.28, -.14)
	block(.594, .761, 0, .212, .17, .224, "cb9271", -.31)
	for s in SIDES:
		block(.361, .959, s * .081, .077, .151, .062, IVORY, .18, 0., -.56)
		block(.505, .844, s * .119, .067, .045, .039, NIGHT, -.23)
		block(.547, .801, s * .123, .032, .188, .041, "744122", -.23)
		block(.656, .774, s * .109, .033, .028, .014, "392428")
		metal(.551, .753, .145 * s, .058, .056, .026, GOLD, .785)
	joint("skull", neck, Vector3(.261, .562, 0))
	for s in SIDES:
		bar(Vector3(.12, .704, s * .168), Vector3(.551, .753, s * .145), .024, .024, "78442b")
		block(-.029, .54, .22 * s, .155, .195, .093, NIGHT, .18)
		metal(.019, .473, .215 * s, .186, .071, .109, STEEL)
		for j in 3:
			metal(-.056, .79 - j * .03, s * .156, .194, .058, .114, GOLD if j == 2 else STEEL)
	block(-.063, .739, 0, .217, .261, .277, model.team)
	for j in 4:
		metal(-.042, .902 + .061 * j, 0, .33 - j * .019, .063, .298 - j * .013, STEEL)
	block(.109, .967, 0, .061, .069, .245, NIGHT)
	metal(.148, .973, 0, .041, .128, .036, GOLD)
	for j in 6:
		block(-.034 - .051 * j, 1.126 + .057 * sin(j * .97), 0, .076, .099, .081, model.team, -.26)
	var p = mark()
	block(.164, .719, .219, .17, .109, .12, "583128")
	for j in range(-3, 6):
		metal(.24 + .094 * j, .73 + .041 * j, .209, .126, .049, .05, GOLD if j % 3 == 0 else NIGHT, .408)
	for i in 4:
		metal(
			.752 + .071 * i, .954 + .029 * i, .209, .096, .124 - .024 * i, .087 - .017 * i, STEEL, .39, -.15
		)
	block(.593, .819, .216, .169, .12, .029, model.team, .15)
	joint("grip", p, Vector3(.164, .719, .219))
	joint("carry", p, Vector3(.128, .714, .219))


func gryphon():
	var hide = "a86431"
	var light = IVORY
	var feather = "ebe5da"
	for j in range(-3, 4):
		var w = .397 - .039 * abs(j)
		block(.092 * j, .465, 0, .134, w, w, hide)
		block(.092 * j, .365, 0, .131, w * .6, w * .89, light)
		metal(.099 * j, .586, 0, .11, .147, .228, model.team if j % 3 else GOLD)
	var tail = mark()
	for j in 8:
		var c = Vector3(-.354 - .054 * j, .429 + .046 * sin(j * .7), .019 * j)
		block(c.x, c.y, c.z, .112, .137 - .012 * j, .143 - .012 * j, hide, .38 * cos(j * .7))
		if j >= 6:
			block(c.x, c.y + .074, c.z, .069, .107, .055, light, .67, 0., -.66)
	joint("tail", tail, Vector3(-.292, .414, 0))
	var head = mark()
	for j in 4:
		block(.245 + j * .031, .524 + .064 * j, 0, .225, .152, .253, light, -.42)
		block(.166 + j * .025, .594 + .065 * j, 0, .142, .107, .212, feather, .49, 0., -.4)
	block(.428, .783, 0, .334, .257, .314, light, -.12)
	block(.57, .74, 0, .274, .128, .205, GOLD, -.16, -.37)
	block(.566, .679, 0, .241, .029, .193, NIGHT, -.12)
	block(.567, .65, 0, .209, .052, .18, "d07a27", -.15)
	for s in SIDES:
		block(.513, .787, s * .15, .102, .071, .021, NIGHT)
		jewelcut(Vector3(.537, .786, .162 * s), .042, "ffac1a")
		block(.491, .824, s * .164, .161, .05, .038, hide, -.29)
		for i in 4:
			block(.374 - .058 * i, .853 + .038 * i, s * .114, .087, .092 - .014 * i, .065, IVORY, -.33, -.29)
		for j in 4:
			block(.247, .678 - .045 * j, s * .143, .152, .078, .064, "e1c892", .67)
			block(.324 - .067 * j, .84 - .027 * j, s * .135, .138, .057, .072, IVORY, -.35, .49)
		for j in 3:
			block(.667 + .016 * j, .703 - .031 * j, s * .03, .072, .052, .122 - .018 * j, GOLD, .25)
		metal(.221, .541, .126 * s, .072, .072, .061, GOLD, .78)
	joint("skull", head, Vector3(.216, .539, 0))
	for s in SIDES:
		for v in SIDES:
			var x = .227 * v
			block(x, .249, .138 * s, .102, .217, .099, hide, .39 * v)
			metal(x, .173, .138 * s, .119, .056, .119, model.team)
			for d in range(-1, 2):
				block(x + .077, .113, .143 * s + .043 * d, .132, .053, .039, GOLD, .07, -.51)
		var wing = mark()
		for j in 9:
			var t = j / 8.
			var z = (.166 + .59 * t) * s
			var y = .551 + .423 * t - .131 * t * t
			var x = .102 - .266 * t
			block(x - .111, y, z, .394 - .15 * t, .107, .106, feather, .22)
			block(x - .222, y - .067, z, .382 - .114 * t, .076, .091, "c7af8f", .35, .3)
			block(x - .306, y - .124, z, .379 - .095 * t, .059, .081, light, .42, .58)
			metal(x + .067, y + .036, z, .091, .081, .103, GOLD if j % 3 == 1 else model.team)
		joint("wing" + str(s), wing, Vector3(0, .538, .141 * s))


func colony():
	var starts = [Vector3(.348, .601, -.043), Vector3(-.136, .259, .086), Vector3(-.203, .892, -.054)]
	for j in starts.size():
		var c = starts[j]
		var h = mark()
		block(.015, -.013, 0, .197, .147, .149, "462339", -.18)
		block(.115, .026, 0, .154, .139, .198, "62203a", 0., -.123, .08)
		for s in SIDES:
			block(.188, .042, .049 * s, .023, .042, .076, "1d152b")
			block(.199, .045, .049 * s, .013, .024, .041, "ff6828", 0., 0., 0., .1, .99)
			block(.119, .106, .078 * s, .079, .133, .065, "491e38", .39, 0., -.63)
			block(.137, .124, .078 * s, .032, .072, .035, "fb635e", .27, 0., -.68, .22)
			block(.196, -.035, .033 * s, .023, .051, .019, IVORY, .015, 0., .65)
		jewelcut(Vector3(.112, -.071, 0), .051, model.team)
		panel(h, c, -.591)
		for s in SIDES:
			var first = mark()
			var root = Vector3(-.023, 0, s * .062)
			var angle = -.591
			for i in 8:
				var t = i / 7.
				var x = -.064 - .167 * t
				var y = .184 * sin(PI * t * .87) + .041
				var z = (.062 + .359 * t) * s
				var length = .116 + .078 * absf(sin(i * 1.09)) - .06 * t
				if i == 0:
					block(root.x, root.y, root.z, .107, .08, .081, "481831")
				block(
					x,
					y - length * .42,
					z,
					.061,
					length,
					.073,
					"bd2746" if j == 0 else "9d2244",
					-.162,
					0.,
					.32
				)
				block(x, y, z, .073, .043, .074, "562039", .1)
				if i % 3 == 1:
					block(x + .027, y - length * .46, z, .041, length + .013, .024, "ef4343", -.16, 0., .17)
			panel(first, c, angle)
			joint("wing" + str(s * (j + 1)), first, c + Basis(Vector3.UP, angle) * root)


func automaton():
	var copper = "c26632"
	for s in SIDES:
		var leg = mark()
		var x = -.109 * s
		block(x, .194, s * .15, .145, .216, .148, "504050")
		metal(x + .039, .058, s * .15, .286, .115, .236, NIGHT)
		for i in 3:
			metal(x + .104 - i * .06, .118 + i * .037, s * .15, .154, .059, .237, copper, -.16)
			metal(x + .178, .063, s * .15 + .068 * (i - 1), .037, .063, .051, GOLD)
		joint("leg" + str(s), leg, Vector3(x, .294, .15 * s))
		var piston = mark()
		metal(-.21, .787, .21 * s, .108, .531, .113, NIGHT)
		for i in 4:
			metal(-.21, .894 + i * .061, .21 * s, .141, .033, .146, copper)
		joint("piston" + str(s), piston, Vector3(-.21, .641, .215 * s))
		metal(0, .638, .324 * s, .326, .322, .195, copper)
		for j in 8:
			var a = TAU * j / 8.
			metal(.113 * cos(a), .638 + .118 * sin(a), .425 * s, .036, .039, .034, GOLD, a)
			metal(.238 + .092 * cos(a), .406 + .091 * sin(a), .476 * s, .061, .041, .031, "4a4347", a)
		metal(.216, .478, .354 * s, .287, .036, .241, GOLD)
		for j in 5:
			bar(
				Vector3(-.244, .358 + j * .073, .086 * s),
				Vector3(-.306, .404 + j * .073, .086 * s),
				.087,
				.057,
				"645776",
				.16,
				.71
			)
		for j in 3:
			metal(-.042 + j * .087, .692, .431 * s, .048, .131, .031, GOLD)
		var elbow = mark()
		block(.114, .468, .36 * s, .231, .209, .178, NIGHT, .63)
		metal(.228, .406, .36 * s, .251, .257, .221, copper)
		for j in 4:
			metal(.36, .325 + j * .052, .36 * s, .133, .047, .189, "977566")
		joint("hand" + str(s), elbow, Vector3(0, .585, .31 * s))
		joint("grip" if s > 0 else "second", elbow, Vector3(0, .585, .31 * s))
	for i in 6:
		metal(0, .339 + .065 * i, 0, .421 + .023 * i, .066, .427 + .031 * i, NIGHT if i % 2 else copper)
	for j in 12:
		var t = j * TAU / 12.
		metal(.261, .539 + .147 * sin(t), .146 * cos(t), .064, .063, .072, GOLD)
	jewelcut(Vector3(.272, .542, 0), .156, "ff8113", .71)
	var head = mark()
	for j in 4:
		metal(.056, .763 + j * .062, 0, .379 - .034 * j, .078, .389 - .021 * j, copper)
	block(.236, .828, 0, .035, .085, .321, NIGHT)
	block(.259, .841, 0, .019, .026, .248, "ffec67", 0., 0., 0., 0., .94)
	metal(.112, .953, 0, .241, .063, .27, model.team)
	joint("skull", head, Vector3(0, .75, 0))


func spectre():
	var wisps = mark()
	for j in 9:
		var a = TAU * j / 9.
		jewelcut(Vector3(.196 * cos(a), .152 + .073 * sin(2 * a), .191 * sin(a)), .042, "84fcdf")
	joint("wisps", wisps, Vector3(0, .2, 0))
	var tail = mark()
	for j in 8:
		block(
			-.051 * j,
			.452 - .041 * j,
			0,
			.222 - .012 * j,
			.109,
			.234 - .022 * j,
			"44bdaa" if j % 2 else "217c85",
			-.47,
			0.,
			.26,
			.18,
			.22
		)
	joint("tail", tail, Vector3(0, .434, 0))
	var main = mark()
	for j in range(-3, 4):
		for i in 3:
			block(
				-.149 - .061 * i,
				.631 - .069 * i,
				j * .068,
				.094,
				.166,
				.073,
				["344561", "4d92a4", "61d5c6"][i],
				-.31,
				0.,
				.27
			)
	for i in 6:
		metal(.165, .517, .044 * i - .108, .036, .058, .036, "7fd0c0", .47)
	jewelcut(Vector3(.168, .449, 0), .082, "3fd7c4")
	jewelcut(Vector3(.199, .445, 0), .044, IVORY)
	for j in 6:
		block(
			-.024 * j,
			.519 + .063 * j,
			0,
			.367 - .021 * j,
			.107,
			.447 - .038 * j,
			"51778b" if j % 2 else "2d4265",
			-.046,
			0.,
			-.27
		)
	for s in SIDES:
		for i in 5:
			block(.147 - .044 * i, .633 + .042 * i, s * .191, .174, .086, .093, "7fd0c0", .22)
		block(.16, .609, s * .069, .046, .042, .08, "96fffa", 0., 0., 0., .15, 1.)
		for j in 3:
			metal(.082 + .066 * j, .379, .229 * s, .092, .078, .079, "75aabb")
		jewelcut(Vector3(.263, .371, .26 * s), .087, "8fffe5")
		metal(-.053, .463, .225 * s, .256, .055, .135, model.team)
	joint("skull", main, Vector3(0, .528, 0))


func wyrm():
	# Serpentine spine, folded hind claws, ribbed membranes and an ice keel.
	for j in 10:
		var x = -.332 + j * .071
		var y = .382 + .175 * sin(j * .231) + .007 * j
		var size = .242 + .126 * sin(j * .48)
		block(x, y, 0, .114, size, size, "346baf", .23)
		block(x + .026, y - .097, 0, .119, size * .53, size * .835, "b3eafa", .18)
		block(x - .048, y + .164, 0, .062, .209, .095, "61e3ff", .56, 0., -.85, .45)
		for s in SIDES:
			metal(x, y + .038, s * size * .457, .082, .123, .046, model.team if j % 3 else "91dfff", .289)
	var a = mark()
	for i in 10:
		var x = -.356 - .039 * i
		var y = .399 - .119 * sin(i * .46)
		var z = .06 * sin(i * .63)
		block(x, y, z, .131, .176 - .012 * i, .158 - .012 * i, "497aba", -.58 + .133 * i)
		block(x - .034, y + .069, z, .059, .141 - .008 * i, .077, "97eeff", .47, 0., -.71)
	joint("tail", a, Vector3(-.294, .391, 0))
	a = mark()
	for i in 3:
		block(.281 + .055 * i, .641 + .067 * i, 0, .193, .166, .186, "6899da", -.44)
	block(.422, .824, 0, .294, .184, .245, "95cdff", -.11, -.34)
	block(.593, .78, 0, .249, .119, .172, "6bb9ee", -.09, -.26)
	block(.572, .716, 0, .263, .031, .173, NIGHT, -.12)
	block(.56, .681, 0, .281, .071, .163, "d4edff", -.14, -.29)
	for s in SIDES:
		block(.493, .808, s * .115, .136, .058, .039, NIGHT)
		block(.514, .812, s * .141, .063, .032, .021, "6bffff", 0., 0., 0., 0., 1.)
		block(.457, .854, s * .123, .166, .041, .058, "3865b9", -.23)
		for j in 4:
			block(
				.381 - .049 * j,
				.898 + .046 * j,
				.094 * s,
				.071,
				.091,
				.075 - .011 * j,
				"d2fdff",
				.77,
				0.,
				-.23
			)
			block(.354 - .023 * j, .783 - .037 * j, .123 * s, .131, .052, .04, "6ce5ff", .21, .54)
			block(.538 + .041 * j, .715, .079 * s, .023, .061, .019, IVORY, .12, 0., .71)
	joint("skull", a, Vector3(.284, .618, 0))
	for s in SIDES:
		for j in SIDES:
			block(.19 * j, .327, .147 * s, .108, .186, .101, "316598", -.35)
			for i in range(-1, 2):
				block(.191 * j + .066, .24, .157 * s + i * .036, .103, .038, .034, "bdfaff", -.29, -.71)
		var first = mark()
		var root = Vector3(.111, .566, s * .119)
		var elbow = Vector3(.072, .948, s * .421)
		bar(root, elbow, .091, .082, "266bbb", -.25, .54)
		for j in 11:
			var t = j * .1
			var hub = elbow.lerp(root, t)
			var tip = Vector3(
				-.317 - .195 * (1. - t) + .076 * sin(3. * PI * t), .898 - .472 * t, s * (.75 - .58 * t)
			)
			bar(hub, tip, .054, .081, "57b2ed" if j % 3 else "a3f3ff", .59, .18)
			if j % 3 == 0 or j == 10:
				bar(hub + Vector3.UP * .04, tip, .033, .041, "254f9a", -.57, .61)
				jewelcut(tip, .035, "a7ffff")
		bar(elbow, elbow + Vector3(.087, .148, s * .045), .068, .053, "b7ffff", -.95)
		joint("wing" + str(s), first, root)
