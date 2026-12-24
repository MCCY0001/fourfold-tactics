extends "res://src/world/kin_heroes.gd"
## Humanoid troops share anatomy with their people. Their headgear,
## field tools, armour and centre of balance come from their battlefield job.
const Weapons = preload("res://src/world/weapon_motion.gd")
const Horns = preload("res://src/world/horned_heroes.gd")
const ROLE = {
	4: 0,
	5: 0,
	8: 0,
	30: 0,
	31: 0,
	42: 0,
	46: 0,
	47: 1,
	55: 2,
	58: 2,
	60: 3,
	66: 4,
	67: 4,
	73: 5,
	76: 5,
	78: 6,
	84: 7,
	87: 7
}
const COATS = {
	5: "637c39",
	8: "326993",
	30: "cf4221",
	42: "dfdfce",
	46: "efd799",
	47: "925722",
	55: "448947",
	58: "313d69",
	60: "9d1835",
	66: "655047",
	67: "c83521",
	73: "237e91",
	76: "ad1d3c",
	78: "629dcf",
	84: "424554",
	87: "166a6a"
}
var uniform
var piping
var job


func muster(k):
	job = k
	uniform = COATS.get(k, model.team)
	piping = SUN if k not in [8, 55, 58, 60, 73, 78, 84, 87] else jewel
	if k == 8:
		piping = "9ef5ff"
	if k == 87:
		piping = "7affda"
	plate = uniform
	if k in [42, 66, 78]:
		span += .044
	if k in [55, 73, 76]:
		span -= .018
	if k == 84:
		hip = .271
		span = .247
		height = .828
	parts[W.FEET] = 1 if k in [30, 46, 47, 66] else 0
	if k in [60, 78]:
		horned_guard(k)
	else:
		battledress()
		var a = mark()
		if k in [4, 42, 46, 31]:
			helmet(k)
		elif k == 84:
			gravedigger()
		elif k == 87:
			ferryman()
		else:
			if k in [5, 8]:
				cheeks(.235, 0., .223, "54d6fc" if k == 8 else "87ce52", .14, "582820")
				locks("8b4927", "6c3622", 3, .27)
			else:
				face()
			hats(k)
		var scale0 = Vector3.ONE
		if k == 5:
			scale0 = Vector3(.91, .94, .9)
		if k == 66:
			scale0 = Vector3(1.08, .94, 1.09)
		if k == 8:
			scale0 = Vector3(.92, .89, .91)
		orient(
			a,
			Vector3(.081 if race == 4 else 0., height, 0),
			Basis(Vector3.UP, -.18) * Basis.from_scale(scale0)
		)
		joint("skull", a, Vector3(0, height - .134, 0))
		kit(k)
		weapons(k)


func battledress():
	if job == 84:
		# Gravekeepers have boots, unlike the floating ferry guide.
		race = 0
		boots(1, "4e4343", "999293", false)
		hem(0, uniform, "9c7560")
		race = 7
	else:
		boots(parts[W.FEET], uniform, piping, false)
		hem(1 if job in [8, 87, 42] else 0, uniform, piping)
	var first = mark()
	cuirass(0, uniform, piping)
	panel(first, Vector3.ZERO, -.22)
	for s in SIDES:
		mantle(0, uniform, piping, s)
	for i in 3:
		var width = span * (1.59 - .12 * i)
		block(.007, shoulder + .055 + .046 * i, 0, width, .073, width * 1.18, [dark, model.team, uniform][i])
	if job in [31, 42, 46, 58, 76]:
		for s in SIDES:
			for i in 4:
				metal(.112 - .08 * i, shoulder + .02, .34 * s, .036, .047, .047, piping, .78)


func helmet(k):
	var shell = {4: "8393ae", 42: "eee4ce", 31: "395387", 46: "ffb949"}[k]
	for i in 5:
		metal(
			0,
			-.098 + .071 * i,
			0,
			.461 - .023 * maxi(i - 2, 0),
			.093,
			.481 - .043 * maxi(i - 2, 0),
			shell,
			0.,
			-.13,
			-.08
		)
	block(.209, .0, 0, .126, .122, .402, "191b34")
	metal(.048, .084, 0, .535, .062, .514, piping if k == 46 else shell)
	metal(.267, .041, 0, .064, .039, .465, dark)
	for s in SIDES:
		metal(.118, -.064, s * .217, .241, .208, .069, shell, .28, 0., .23)
		metal(.063, -.014, s * .256, .095, .099, .043, piping, .786)
		block(.271, .001, .117 * s, .026, .031, .083, "b3f6ff", 0., 0., 0., 0., .61)
		for j in 3:
			metal(.251, -.104, s * (.047 + .056 * j), .051, .115, .044, shell, -.135)
		if k in [42, 46]:
			for j in 5:
				metal(
					.022 - .059 * j,
					.026 + .039 * j,
					.237 * s,
					.057,
					.171 - .014 * j,
					.04,
					BONE if k == 46 else SUN,
					.76,
					0.,
					-.63
				)
	metal(.283, -.023, 0, .05, .236, .061, piping)
	jewelcut(Vector3(.263, .098, 0), .077, model.team)
	if k != 4:
		for j in 8:
			block(
				.14 - j * .065,
				.194 + .106 * sin(j * .59),
				0,
				.095,
				.12,
				.097,
				model.team if k != 46 else "e04627",
				.52 - .154 * j,
				0.,
				-.14
			)
	else:
		metal(-.019, .158, 0, .467, .086, .067, "53688d")


func gravedigger():
	block(-.017, 0., 0, .371, .345, .391, "241c32")
	for s in SIDES:
		block(.16, .009, .115 * s, .049, .045, .093, "96ffd2", 0., 0., 0., 0., 1.)
		yaw(-s * .38)
		metal(.158, .0, .15 * s, .046, .12, .035, "938982", -.21)
		for i in 3:
			block(.141, -.103, .132 * s, .075, .028, .062, "614c56", .56 * i)
	metal(0, .116, 0, .651, .059, .619, "575069")
	for i in 3:
		block(-.018, .17 + i * .064, 0, .424 - .062 * i, .085, .469 - .057 * i, "534357", 0., 0., -.16)
	metal(0, .18, 0, .45, .044, .48, "ac834d")
	jewelcut(Vector3(.223, .178, .021), .062, "94ffc3")


func ferryman():
	shade()
	for s in SIDES:
		block(-.046, .001, .203 * s, .432, .325, .074, "173340", .18)
		bar(Vector3(.151, .096, .239 * s), Vector3(.126, -.206, .268 * s), .024, .026, piping)
		jewelcut(Vector3(.125, -.196, .255 * s), .066, "84ffef")
	for i in 6:
		block(
			0,
			.144 + .037 * i,
			0,
			.68 - .108 * i,
			.064,
			.623 - .09 * i,
			uniform if i % 2 else "ad9652",
			0.,
			0.,
			-.26
		)
	block(-.075, -.05, 0, .327, .224, .385, "132634")


func hats(k):
	match k:
		5, 55, 58, 8:
			var peaked = k == 8
			for i in 5:
				var x = -.024 - i * .046
				block(
					x,
					.154 + i * .045,
					0,
					.572 - .081 * i,
					.096,
					.524 - i * .064,
					uniform if i != 1 else piping,
					-.154,
					0.,
					-.14
				)
			if peaked:
				block(0, .136, 0, .691, .048, .648, uniform)
				for j in 4:
					block(
						-.193 - .044 * j,
						.357 + .049 * j,
						0,
						.203 - .04 * j,
						.094,
						.204 - .039 * j,
						uniform,
						-.56,
						0.,
						-.35
					)
				jewelcut(Vector3(-.338, .504, 0), .081, piping)
				for i in 4:
					block(.167, -.116 - .043 * i, 0, .123, .1, .222 - .043 * i, "ceddee", -.16, 0., .29)
			else:
				for s in SIDES:
					for j in 3:
						block(-.146 + j * .081, .047 - j * .029, .221 * s, .113, .286, .073, uniform, -.28)
					metal(.049, .143, s * .259, .133, .035, .035, piping, -.19)
				for j in 3 if k == 58 else 1:
					block(
						-.139 - .051 * j,
						.238,
						.173,
						.061,
						.298,
						.063,
						"d7f7ae" if k == 55 else "ffc363",
						.67 + .22 * j,
						0.,
						-.6
					)
				if k == 58:
					block(.191, -.114, 0, .121, .129, .392, "2f3045", .01, 0., .12)
		30, 47:
			headpiece(1 if k == 47 else 0, uniform, piping)
			if k == 30:
				for j in 7:
					block(
						.128 - .058 * j,
						.239 + .049 * sin(j * .5),
						0,
						.093,
						.203,
						.108,
						"d2331b",
						.37,
						0.,
						-.24
					)
				for s in SIDES:
					block(.089, -.045, .237 * s, .035, .133, .03, "bb251e", -.31)
		66, 67:
			headpiece(0, uniform, piping)
			if k == 66:
				for j in 5:
					metal(
						-.015,
						.138 + j * .044,
						0,
						.622 - .057 * j,
						.086,
						.61 - .059 * j,
						"485165",
						0.,
						-.11,
						-.19
					)
				for j in range(-2, 3):
					metal(.34, -.157, .093 * j, .069, .146, .081, "505263", -.08)
			else:
				for s in SIDES:
					for i in 3:
						block(.074 - .054 * i, .024, .27 * s, .026, .135, .033, "d53223", -.62)
		73, 76:
			# The duellist's porcelain mask and the flanker’s tied scarf.
			if k == 76:
				for s in SIDES:
					var f = mark()
					block(.0, 0., 0., .04, .266, .202, "fff8df", 0., 0., .21)
					block(.028, 0., 0., .023, .047, .119, "97243a")
					block(.042, .001, 0., .014, .023, .088, "ffd128", 0., 0., 0., .2, .89)
					for i in 3:
						block(.024, .076 - .077 * i, .067 * s, .021, .047, .021, "c43b39")
					orient(
						f,
						Vector3(.224, .012, s * .136),
						Basis(Vector3.UP, -.6 * s) * Basis(Vector3.RIGHT, -.24 * s)
					)
				jewelcut(Vector3(.28, .114, 0), .067, "bb1e32")
			else:
				block(.171, -.126, 0, .143, .129, .39, uniform)
				metal(.05, .098, 0, .433, .049, .495, "3b4271")
				jewelcut(Vector3(.267, .099, 0), .068, SUN)


func kit(k):
	var first = mark()
	match k:
		5, 55, 58:
			block(-.236, .468, 0, .126, .46, .289, "673f24", .31)
			for i in range(-2, 3):
				block(-.316, .678, .053 * i, .02, .298, .031, "b68648", .28)
				block(-.349, .806 + .029 * sin(i), .053 * i, .064, .097, .041, piping, .28)
			for i in SIDES:
				metal(-.236 - .043 * i, .462 + .114 * i, 0, .147, .05, .319, SUN, .31)
		31:
			metal(-.283, .653, -.068, .048, 1.231, .044, SUN)
			jewelcut(Vector3(-.283, 1.305, -.068), .087, SUN)
			for i in 7:
				block(
					-.29 - .067 * i,
					1.008 + .043 * sin(i),
					-.069 + .037 * sin(.9 * i),
					.083,
					.334,
					.046,
					model.team
				)
				metal(
					-.29 - .067 * i, .847 + .043 * sin(i), -.069 + .037 * sin(.9 * i), .081, .031, .051, SUN
				)
			jewelcut(Vector3(-.512, 1.013, -.014), .163, SUN)
		47:
			backpiece(0, uniform, piping)
			for j in SIDES:
				metal(-.352, .467, .152 * j, .059, .58, .062, "854824", j * .39)
				metal(-.352 - .091 * j, .702, .152 * j, .29, .072, .081, "acbebf", j * .39)
		73, 76:
			brushes(2 if k == 73 else 3)
			for s in SIDES:
				for j in 6:
					block(-.18 - .063 * j, .55 + .026 * sin(j), .092 * s, .081, .087, .052, uniform, -.18)
		87, 84:
			for s in SIDES:
				for j in 4:
					block(-.147 - .056 * j, .542 - .047 * j, .179 * s, .109, .091, .066, dark, -.19)
				lantern(Vector3(-.325, .309, .21 * s))
		_:
			backpiece(4 if k == 30 else 0, uniform, piping)
	joint("tail" if k in [73, 76] else "cape", first, Vector3(-.151, shoulder, .0))


func lantern(pos):
	var a = mark()
	block(0, 0, 0, .081, .129, .081, "56f5c4", 0., 0., 0., .18, .86)
	for s in SIDES:
		metal(0, s * .066, 0, .12, .033, .126, SUN)
		for j in SIDES:
			metal(.044 * s, 0, .044 * j, .019, .123, .018, dark)
	orient(a, pos, Basis.IDENTITY)


func shield(ice):
	var first = mark()
	for i in range(-3, 4):
		var h = .53 - abs(i) * .05
		metal(.309 - .014 * abs(i), .427, .363 + .071 * i, .087, h, .081, "596b8b")
		block(.352 - .014 * abs(i), .427, .363 + .071 * i, .035, h - .054, .067, model.team)
		for s in SIDES:
			metal(
				.343 - .014 * abs(i),
				.427 + h * .45 * s,
				.363 + .071 * i,
				.065,
				.04,
				.08,
				"97e7ff" if ice else SUN
			)
			if ice and s == 1:
				block(
					.34,
					.457 + h * .5,
					.363 + .071 * i,
					.078,
					.171 - .024 * abs(i),
					.068,
					"7af2ff",
					.08,
					.0,
					-.79,
					.42
				)
	for s in SIDES:
		metal(.384, .432, s * .09 + .363, .031, .173, .034, "fff5cf", .23)
	jewelcut(Vector3(.396, .434, .363), .128, piping)
	jewelcut(Vector3(.437, .434, .363), .067, "36efff" if ice else uniform)
	var anchor = Vector3(.271, .42, .327)
	orient(first, anchor - Basis(Vector3.UP, -.63) * anchor, Basis(Vector3.UP, -.63))
	return first


func weapons(k):
	if k in [4, 66]:
		sleeves(-1, true)
		var a = mark()
		if k == 4:
			shield(false)
		else:
			for i in range(-2, 3):
				metal(.344, .419 + i * .067, .277, .384, .089, .224, "5b5152")
				metal(.544, .421 + i * .067, .277, .089, .083, .254, piping)
				block(.611, .419 + i * .067, .277, .158, .055, .065, BONE, 0., -.8)
		joint("grip", a, Vector3(.212, .411, .266))
		grasp("grip", 1)
		arm(Vector3(.065, shoulder - .115, span), model.joints.grip[0], "forearm")
		joint("carry", a, Vector3(.126, .452, .266))
	elif k == 84:
		sleeves(-1, true)
		var a = mark()
		metal(.302, .508, .19, .048, 1.048, .05, "815039", -.26)
		metal(.169, .028, .19, .121, .068, .11, SUN)
		for i in range(-2, 3):
			metal(
				.411 + .017 * i,
				.991 - .016 * abs(i),
				.19 + .059 * i,
				.083,
				.256 - .044 * abs(i),
				.069,
				"a3adb3",
				-.27
			)
		joint("grip", a, Vector3(.292, .433, .19))
		grasp("grip", 1)
		arm(Vector3(.057, shoulder - .124, span), model.joints.grip[0], "forearm")
		joint("carry", a, Vector3(.147, .433, .19))
	elif k in [8, 87]:
		sleeves(40)
		var top = model.joints.grip
		var a = mark()
		if k == 87:
			lantern(top[0] + Vector3(.317, .483, 0))
		else:
			for j in range(-2, 3):
				block(
					.749 + .065 * j,
					.944,
					.189,
					.069,
					.356 - .071 * abs(j),
					.063,
					"6be7ff",
					-.59 - .246 * j,
					0.,
					-.69,
					.25,
					.62
				)
		for i in range(a, mark()):
			for name in ["grip", "carry"]:
				model.joints[name][1].append([i, model.cubes[i][0]])
	else:
		sleeves(Weapons.ARMAMENT[k], false, k == 67)
		if k == 42:
			var first = shield(false)
			joint("buckler", first, Vector3(.092, .42, .258))
		if k == 67:
			var first = mark()
			bar(Vector3(.221, .291, -.212), Vector3(.479, .749, -.212), .062, .063, "723017")
			for s in SIDES:
				for i in range(-2, 3):
					metal(.479 + s * (.154 - .012 * i * i), .73 + .048 * i, -.212, .117, .066, .091, "eb4023")
			joint("second", first, Vector3(.274, .386, -.212))
			grasp("second", -1)
			arm(Vector3(.081, shoulder - .126, -span), model.joints.second[0], "off_arm")
			for i in range(first, mark()):
				model.joints.carry[1].append([i, model.cubes[i][0]])


func horned_guard(k):
	var sculpt = Horns.new(model, race, [4, 0, 1, 0, 0, 0])
	sculpt.boots(false)
	sculpt.fauld()
	sculpt.breastplate()
	sculpt.shoulders(false)
	var head = mark()
	sculpt.head()
	if k == 60:
		for j in 6:
			metal(.142 - .084 * j, .979, .0, .116, .141, .417 - .027 * j, "68233a")
		for s in SIDES:
			bar(Vector3(.036, .91, .187 * s), Vector3(-.172, 1.17, .263 * s), .104, .1, "fd6628", -.88, .56)
	else:
		for s in SIDES:
			for i in 5:
				block(
					-.027 - .065 * i,
					1.004 - .031 * i,
					.119 * s,
					.082,
					.161,
					.076,
					"affaff",
					.67,
					0.,
					-.67,
					.59
				)
	joint("skull", head, Vector3(.045, .658, 0))
	var pack = mark()
	for i in 6:
		block(
			-.205 - i * .053,
			.529 - .07 * i,
			0,
			.117,
			.117,
			.365 + .025 * i,
			model.team if i % 2 else uniform,
			-.38
		)
	joint("cape", pack, Vector3(-.169, .529, 0))
	var start = mark()
	sculpt.arms(Weapons.ARMAMENT[k])
	joint("carry", start, Vector3(0, .422, 0))
	if k == 78:
		var shield_arm = shield(true)
		joint("buckler", shield_arm, Vector3(.121, .46, .141))
