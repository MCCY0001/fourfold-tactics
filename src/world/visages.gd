extends "res://src/world/voxel_parts.gd"
## Faces are sculpted about the eye line, in a local frame shared by the
## skull, hair and headwear. +X points forward. Only one eye per side.
const SIDES = [-1, 1]
const SUN = "ffc958"
const BONE = "fff1c5"
const JEWEL = ["37beff", "ff942d", "6dffb7", "ff3934", "ffc02d", "ff6684", "69ddff", "db74ff"]
const SKIN = ["ffc289", "ec9b67", "ffdec2", "e43831", "88b932", "ffdec8", "80ccff", "170c2b"]
const HAIR = ["773119", "a83e13", "ecd489", "552232", "3d202b", "d3d9f4", "3a75be", "6538ad"]
var race
var parts


func eye(s, at, ink, tilt, brow, wide = 1.):
	var start = mark()
	block(.0, 0., 0., .04, .084, .114 * wide, "27152a")
	block(.018, -.003, 0., .023, .065, .099 * wide, "fff2d5")
	block(.031, -.004, -s * .012, .021, .067, .064, ink, 0., 0., 0., .16, .36)
	block(.043, .008, -s * .014, .009, .039, .031, "20142c")
	block(.049, .018, -s * .026, .009, .019, .018, "ffffff", 0., 0., 0., 0., .9)
	block(.011, .048, 0., .054, .033 if race in [2, 5] else .048, .151 * wide, brow)
	var size0 = Vector3.ONE
	if race == 2:
		size0 = Vector3(1., .8, 1.09)
	if race == 5:
		size0 = Vector3(.96, .86, 1.05)
	if race in [2, 5]:
		block(.024, .038, .066 * s, .034, .018, .047, "432333")
	orient(start, at, Basis(Vector3.UP, -s * .76) * Basis(Vector3.RIGHT, -s * tilt) * Basis.from_scale(size0))


func face():
	match race:
		0:
			knight()
		1:
			smith()
		2:
			ranger()
		4:
			chief()
		5:
			fox()
		7:
			shade()


func cheeks(dx, dy, width, eye_color, tilt, brow):
	var flesh = SKIN[race]
	var slim = race in [2, 5]
	# A narrow centre plane with two diagonal cheek planes avoids a
	# detached muzzle and makes both eyes visible in the frontal view.
	block(-.047, .014, 0, .354, .294, width * 1.93, flesh, 0., -.13, .22)
	block(dx - .107, -.016, 0, .211, .254, width * .92, flesh, 0., -.14, .27)
	block(dx - .158, -.133, 0, .252, .105, width * (1.21 if slim else 1.48), flesh, 0., -.18, .21)
	for s in SIDES:
		var pos = Vector3(dx - .046, dy, (width - .071) * s)
		block(pos.x - .05, -.017, pos.z - .017 * s, .133, .238, .175, flesh, 0., .01, .24)
		yaw(-.76 * s)
		eye(s, pos + Vector3(.012, 0, -.005 * s), eye_color, tilt, brow)
	block(dx - .004, -.043, 0, .036 if slim else .047, .043 if slim else .061, .045, flesh, .12, 0., -.41)
	block(dx - .001, -.098, 0, .016, .012, .059 if slim else .081, "964931", .0)
	block(dx - .001, -.107, 0, .012, .012, .053, "ea9172")


func knight():
	locks("733019", "893717", 3, .27)
	block(-.067, .025, 0, .38, .356, .436, "68301f", 0., -.13, .11)
	cheeks(.238, 0., .218, "138fd6", .15, "532023")
	for s in SIDES:
		block(-.018, -.035, s * .225, .085, .1, .043, "ffb27c")
		block(.055, .044, s * .224, .093, .186, .069, "823618", .04, 0., .32)
		for j in 4:
			block(
				-.044 - j * .053,
				.04 - .035 * j,
				s * .207,
				.139,
				.205 - .018 * j,
				.088,
				"9e421b" if j % 2 else "71301c",
				.36,
				0.,
				.33
			)
		for j in 3:
			block(
				.172 - j * .045,
				.152 - .028 * j,
				s * .185,
				.096,
				.113,
				.101,
				["da6923", "ac451a", "73341d"][j],
				-.43
			)
	# Off-centre swept forelock and layered nape.
	for i in range(-2, 3):
		var lift = .068 - .024 * abs(i)
		for j in 4:
			block(
				.169 - .111 * j,
				.164 + lift + .047 * sin(j * 1.7 + i * .6),
				i * .095,
				.167,
				.124,
				.109,
				["9b3b15", "cd561c", "e67b27", "b84416"][(i + j + 6) % 4],
				.24 - .24 * j,
				.25,
				-.18
			)
		block(-.243, -.092 - .008 * i, i * .085, .085, .149, .092, "803017", -.18, 0., .49)
	for j in 4:
		block(
			.234 - j * .044,
			.171 + .036 * j,
			-.142 + .04 * j,
			.085,
			.103,
			.122,
			"f68e32" if j % 2 else "ce541c",
			-.52
		)


func smith():
	locks("a23a14", "c64b16", 3, .259)
	block(-.028, .008, 0, .491, .341, .52, "cd6130", 0., 0., .17)
	cheeks(.259, -.009, .254, "337bab", .14, "a63811")
	block(.276, -.045, 0, .098, .087, .139, "e9834f", 0., -.21, -.16)
	# Plaits grow around the chin and turn into two bound side braids.
	for s in SIDES:
		for i in 4:
			block(
				.099 - .081 * i,
				-.068,
				.246 * s,
				.101,
				.2 - .022 * i,
				.082,
				["bc4c11", "e27018", "932f12"][i % 3],
				.17,
				0.,
				.29
			)
		for i in 5:
			block(
				.259 - .007 * i,
				-.09 - .039 * i,
				s * (.18 + .008 * sin(i * 2)),
				.103,
				.071,
				.105,
				"d85b12" if i % 2 else "963512",
				.15 * (-1 if i % 2 else 1)
			)
		metal(.239, -.249, .18 * s, .119, .049, .117, SUN)
		block(.244, -.303, .18 * s, .082, .079, .085, "ed7515", .04, 0., .6)
		for j in 4:
			block(
				.295 - .014 * j,
				-.082 - .016 * j,
				s * (.038 + .046 * j),
				.089,
				.074 - .006 * j,
				.069,
				"ff9a27" if j < 2 else "e76712",
				.21
			)
	for j in range(-2, 3):
		for i in 4:
			block(
				.199 + .021 * i,
				-.118 - .064 * i + .023 * abs(j),
				.065 * j,
				.138 - .017 * i,
				.108,
				.073,
				["913015", "d3500b", "eb6a0c", "ad360e"][(i + j + 4) % 4],
				-.24,
				0.,
				.32
			)
	metal(.266, -.297, 0, .092, .045, .185, "e89224")
	jewelcut(Vector3(.313, -.297, 0), .045, "ffb820")


func locks(dye, light, count, length):
	for j in range(-count, count + 1):
		var width = .44 / (2 * count + 1)
		for k in 4:
			var h = .143 - length * .25 * k - .022 * abs(j)
			block(
				-.23 - .027 * sin(k) - .017 * cos(j * 2),
				h,
				j * width,
				.094,
				.067 + length * .22,
				width * 1.13,
				dye if j % 2 else light,
				-.37 + .17 * k,
				.16,
				.19
			)
			if k == 2:
				metal(-.281, h, j * width, .023, .058, width * .97, light, .19)


func ranger():
	locks("e9bd61", "fff29e", 3, .37)
	block(-.079, .024, 0, .346, .398, .437, "bc8735", 0., .0, -.15)
	cheeks(.222, .0, .205, "0a955c", .14, "705130")
	for s in SIDES:
		# Spear-shaped ears sweep back outside the hair.
		for i in 5:
			var x = .008 - .061 * i
			var z = (.221 + .042 * i) * s
			block(x, -.022 + .039 * i, z, .103, .102 - .015 * i, .061, SKIN[2], -.28, -.21)
			block(x + .018, -.025 + .039 * i, z + .024 * s, .076, .043 - .006 * i, .025, "e9a578", -.39)
		metal(-.071, .015, s * .291, .036, .107, .048, SUN, .43)
		jewelcut(Vector3(-.033, -.078, .278 * s), .043, "46ffc0")
		for n in 4:
			block(
				.1 - n * .038,
				.138 - .091 * n,
				s * .211,
				.059,
				.134,
				.064,
				"fff1aa" if n % 2 else "e5ac46",
				-.29,
				0.,
				.23
			)
	for j in range(-2, 3):
		for n in 7:
			var y = .212 - .046 * n - .012 * n * n
			block(
				.121 - .101 * n + .006 * n * n,
				y - abs(j) * .016,
				.086 * j,
				.171,
				.133 + .011 * n,
				.097,
				["fed769", "fff0b3", "edb94e", "ffd679"][(j + 6 + n / 3) % 4],
				-.74 + .144 * n,
				0.,
				.18
			)
	for i in 6:
		block(
			.17 - .016 * i,
			.146 + .022 * sin(i),
			.168 - .065 * i,
			.146,
			.125,
			.09,
			"fff0ae" if i % 2 else "ffdf84",
			-.47,
			.14,
			.44
		)
	for j in 5:
		block(
			-.305 - .041 * j, -.173 - .061 * j, .135, .096, .107, .097, "e1a636" if j % 2 else "fff195", -.44
		)
	metal(-.467, -.414, .135, .122, .057, .113, SUN, -.4)


func chief():
	block(-.034, .015, 0, .485, .4, .54, "618329", 0., -.14, .23)
	block(.059, .078, 0, .39, .232, .473, "8ebe38", 0., -.1, .07)
	# Broad undershot jaw, small flattened bridge, paired tusks.
	block(.118, -.146, 0, .396, .188, .467, "74a52b", -.055, -.18, .11)
	block(.281, -.132, 0, .133, .141, .412, "94b631", -.055, -.23, .24)
	block(.286, -.086, 0, .145, .029, .372, "41222a", -.045)
	block(.227, -.036, 0, .174, .085, .346, "7ea12a", 0., -.19)
	block(.281, .002, 0, .101, .076, .143, "92b233", -.25)
	for s in SIDES:
		block(.319, -.021, .041 * s, .035, .023, .025, "3c3927")
		block(.204, .014, s * .19, .141, .171, .173, "8bad2f", 0., 0., .24)
		yaw(-s * .71)
		eye(s, Vector3(.26, .019, s * .239), "ffb215", .29, "342228", 1.09)
		for i in 3:
			block(
				.335 - .013 * i,
				-.098 + .055 * i,
				s * (.144 + .011 * i),
				.069 - .014 * i,
				.079,
				.073 - .015 * i,
				BONE,
				.18,
				.18,
				-.51
			)
		for i in 4:
			block(
				-.006 - .063 * i,
				.041 + .03 * i,
				s * (.268 + .037 * i),
				.103,
				.103 - i * .017,
				.074,
				"a3c637",
				-.23
			)
		metal(-.086, .033, s * .339, .05, .091, .049, SUN)
		for i in 2:
			block(.19 - .069 * i, -.056, .274 * s, .023, .12, .026, "ae2c20", -.4)
	for j in 8:
		block(.17 - .061 * j, .176 + .049 * sin(.55 * j), 0, .103, .107, .354, "32212b", .2)
		block(
			.151 - .065 * j,
			.203 + .098 * sin(.43 * j),
			0,
			.103,
			.153,
			.116,
			"a32a1c" if j % 2 else "cc3f1c",
			.37,
			0.,
			-.39
		)
	for j in 4:
		block(.222, -.225 - .036 * j, 0, .072, .062, .117 - j * .017, "38202a", .18)
	metal(.226, -.297, 0, .079, .036, .109, SUN)
	locks("314320", "456125", 3, .254)


func fox():
	locks("d3c0f0", "fff3f2", 3, .44)
	block(-.044, -.012, 0, .349, .324, .436, "c2b4dc", 0., -.09, .24)
	cheeks(.224, 0., .205, "f78117", .23, "541f35")
	for s in SIDES:
		for i in 2:
			block(.195 - .012 * i, -.059 - .03 * i, .168 * s, .019, .016, .097 - .026 * i, "d93948")
			yaw(-s * .74)
		for i in 4:
			block(
				.057 - .013 * i,
				.076 - .066 * i,
				.22 * s,
				.084,
				.104,
				.069,
				"fff9f6" if i % 2 else "eeeafa",
				-.11,
				0.,
				.38
			)
		for j in 5:
			block(
				-.079 - .046 * j,
				.074 - .088 * j,
				.185 * s,
				.149,
				.194,
				.147,
				"e1d8f6" if j % 2 else "fff8fc",
				-.44,
				.15,
				.22
			)
		# Solid ears with a recessed coloured inner plane and dark tips.
		for j in 6:
			var dx = .003 - .018 * j
			var z = s * (.16 + .025 * j)
			var y = .144 + .061 * j
			block(
				dx,
				y,
				z,
				.147 - .016 * j,
				.081,
				.198 - .029 * j,
				"854772" if j == 5 else "faf4ff",
				.23,
				.12,
				-.22
			)
			if j < 5:
				block(
					dx + .071 - .008 * j,
					y,
					z,
					.022,
					.076,
					.135 - .023 * j,
					"ed7792" if j > 1 else "ffb1ba",
					.26,
					0.,
					-.35
				)
	for j in range(-3, 4):
		block(
			.146 - .018 * abs(j),
			.16 + .027 * cos(j * 1.6),
			j * .064,
			.196,
			.143,
			.086,
			"fffaff" if j % 2 else "e4deff",
			-.33,
			0.,
			.31
		)
		block(-.074, .145, j * .069, .34, .16, .087, "fffaff" if j % 2 else "e6e3ff", .07)
	for i in 3:
		block(-.139 - .063 * i, .239 + .015 * i, 0, .123, .076 - .013 * i, .059, "ffffff", .11)


func shade():
	# No skin or mouth. The light is inset behind an open hexagonal hood.
	block(.055, .0, 0, .289, .314, .361, "100c29", 0., -.12, .04)
	for s in SIDES:
		var a = mark()
		block(.0, 0., 0., .036, .053, .107, "8c40ea", 0., 0., 0., .0, .78)
		block(.018, .002, 0., .021, .034, .085, "f5ceff", 0., 0., 0., .0, 1.)
		orient(a, Vector3(.197, .002, s * .106), Basis(Vector3.UP, -.25 * s) * Basis(Vector3.RIGHT, -.36 * s))
		for j in 4:
			block(.137 - .069 * j, -.102, .131 * s, .115, .031, .082, "332256", -.22)
	jewelcut(Vector3(.19, .103, 0), .035, "d684ff")
