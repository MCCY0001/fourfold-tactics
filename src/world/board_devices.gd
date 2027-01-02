extends "res://src/world/voxel_parts.gd"
## Structures have a fixed frame. Each named group contains its rest transforms,
## so any animation frame (including the last) can be sampled independently.
const SIDES = [-1, 1]
const IRON = "545163"
const STEEL = "aaa8ad"
const BRASS = "df9031"
const PALE = "ffcf69"
const COAL = "302739"
const OAK = "9d5427"
const PINE = "d48132"
const BARK = "60321f"
const ROPE = "ffe299"
const SPOON = Vector3(-.43, .902, 0)
const STONE = SPOON + Vector3(0, .156, 0)
const AXLE = Vector3(0, .62, 0)
const THROW = -1.375
const RADIUS = .208
const WHEEL_Z = .354
const TURRET = Vector3(0, .981, 0)
const BOLT = TURRET + Vector3(.202, .123, 0)
const SPRING = Vector3(0, .78, 0)
const MARBLE = "d7c5aa"

var flag
var shade


func _init(artist, side = 0):
	model = artist
	flag = "285acc" if side == 0 else "c42730"
	shade = "142e71" if side == 0 else "6f1225"


# A course of masonry or a metal hoop, seen from above.
func ring(radius, height, width, thick, count, colors, polish = .14, phase = 0., flare = 0.):
	for i in count:
		var a = i * TAU / count + phase
		var len0 = 2. * radius * tan(PI / count)
		block(
			radius * cos(a),
			height,
			radius * sin(a),
			width,
			thick,
			len0 * 1.014,
			colors[i % colors.size()],
			0,
			width / radius,
			flare,
			polish
		)
		yaw(-a)


func wagon_wheel(x, z, id):
	var first = mark()
	var side = signf(z)
	var wheel = Vector3(x, RADIUS, z)
	block(x, RADIUS, z, .203, .192, .134, BARK, .785)
	for i in 4:
		block(x, RADIUS, z, .318, .046, .098, OAK, PI * i / 4.)
	for j in 12:
		var a = j * TAU / 12. + .13
		var n = Vector2.from_angle(a)
		var xx = x + n.x * .141
		var y = RADIUS + n.y * .141
		block(xx, y, z, .071, .083, .122, ["9b5020", "c47229", "b05a20"][j % 3], a)
		metal(
			x + n.x * .182,
			RADIUS + n.y * .182,
			z,
			.047,
			.097,
			.142,
			["827879", "b1a79e", "837e80", "8e888e"][j % 4],
			a
		)
		if j % 3 == 0:
			metal(xx, y, z + side * .065, .061, .046, .023, "685862", a)
			metal(xx, y, z + side * .084, .025, .022, .017, STEEL, a)
	for j in 2:
		metal(x, RADIUS, z + side * .066, .112, .112, .067, COAL, PI * j * .25)
		metal(x, RADIUS, z + side * .101, .079, .079, .042, "999298", PI * j * .25)
	metal(x, RADIUS, z + side * .125, .045, .045, .016, STEEL, .785)
	joint(id, first, wheel)


func catapult():
	# Open triangulated frame, with iron work wrapped around the beam ends.
	for side in SIDES:
		var z = .249 * side
		block(0, .25, z, 1.025, .122, .115, OAK)
		block(0, .303, z, .974, .042, .122, PINE)
		block(0, .198, z, 1., .033, .113, BARK)
		block(.012, .251, side * .308, .53, .017, .008, "b56b2a")
		block(.002, .46, side * .193, .127, .392, .108, OAK, .015, 0, -.1)
		block(-.035, .473, side * .253, .04, .316, .02, PINE)
		for j in SIDES:
			block(j * .127, .439, side * .2, .092, .39, .101, PINE if j > 0 else "b15e24", j * .554, 0, -.17)
			metal(j * .208, .314, side * .196, .105, .065, .107, IRON, j * .554)
			metal(j * .206, .33, side * .258, .036, .036, .021, STEEL, .785)
			metal(j * .48, .243, z, .106, .158, .14, "756973")
			metal(j * .54, .244, z, .051, .05, .057, STEEL, .785)
		metal(.0, .591, side * .202, .162, .124, .15, IRON)
		metal(.0, .61, side * .273, .131, .107, .034, STEEL)
		metal(.0, .613, side * .306, .066, .065, .056, COAL, .785)
		metal(.0, .616, side * .331, .048, .048, .024, BRASS, .785)
		var x = side * .358
		block(x, .211, 0, .109, .093, .743, BARK)
		block(.447 * side, .271, 0, .11, .123, .532, OAK)
		block(.447 * side, .324, 0, .115, .035, .49, "d58232")
		for j in SIDES:
			metal(.463 * side, .276, .152 * j, .12, .131, .064, "807c87")
			metal(.525 * side, .273, .152 * j, .022, .046, .041, STEEL, .785)
			wagon_wheel(x, WHEEL_Z * j, "wheel%d_%d" % [side, j])
	# Torsion bundle passes between the uprights. The arm pivots independently.
	block(0, .62, 0, .107, .108, .482, BARK)
	for i in 8:
		block(0, .62, (i - 3.5) * .037, .14, .146, .034, ROPE if i % 3 else "d7a451", .085, 0, 0, .11)
	metal(.394, .349, 0, .109, .058, .178, BRASS)
	block(.422, .376, 0, .103, .015, .124, flag)
	var first = mark()
	block(-.034, .642, 0, .965, .098, .133, "ab6026", -.574)
	block(-.03, .669, 0, .934, .046, .134, "d58b42", -.574)
	metal(.299, .424, 0, .102, .115, .15, IRON, -.574)
	for i in 5:
		block(-.066 - i * .031, .667 + i * .02, 0, .028, .146, .156, ROPE if i % 2 else "eabd65", -.575)
	# Stave-built cup under the payload.
	var cup = mark()
	block(0, -.014, 0, .303, .066, .281, BARK, 0, 0, .24)
	block(0, .015, 0, .28, .057, .308, OAK)
	ring(.156, .031, .053, .072, 12, [PINE, "aa5521", "ca7022"], .08, 0, .15)
	ring(.163, .063, .053, .024, 12, ["ffc04a", "dc8a35"], .54)
	ring(.138, -.012, .034, .035, 12, [IRON], .78)
	orient(cup, SPOON, Basis.IDENTITY)
	joint("arm", first, AXLE)
	first = mark()
	rock(STONE)
	joint("stone", first, AXLE)


func rock(center):
	# Same layered rock for the loaded and flying stone.
	var first = mark()
	block(0, -.004, 0, .216, .177, .218, "736d79", -.06, 0, -.18)
	block(.005, -.001, 0, .202, .181, .21, "868392", 0, 0, -.12)
	yaw(.73)
	block(-.016, .08, .007, .166, .07, .163, "98949f", -.1, .07, -.31)
	for i in 7:
		var a = i * TAU / 7.
		block(
			.106 * cos(a),
			.008 + .015 * sin(i * 4.),
			.106 * sin(a),
			.064,
			.13,
			.095,
			["94909a", "737080", "89828b", "625f6f"][i % 4],
			.08,
			0,
			-.26
		)
		yaw(-a)
	block(-.032, .113, -.008, .1, .039, .116, "b7b1b5", .05, 0, -.36)
	orient(first, center, Basis.IDENTITY)


func trap():
	# Riveted jaws and two wound return springs on the centre bar.
	for s in SIDES:
		for j in 13:
			var a=j*TAU/3.
			var p=Vector3(s*.197+.036*cos(a),.123+.036*sin(a),-.138+.022*j)
			bar(p,p+Vector3(0,.049,.018),.019,.023,STEEL,0,.71)
			metal(.201*s,.121,.019*j-.12,.067,.068,.013,"948882" if j%2 else IRON)
	block(0, .058, 0, .767, .067, .109, COAL)
	metal(0, .1, 0, .676, .025, .067, STEEL)
	for s in SIDES:
		var x = s * .353
		metal(x, .086, 0, .075, .106, .208, IRON)
		for j in 5:
			metal(x + s * (j - 2) * .024, .098, 0, .022, .092, .106, STEEL if j % 2 else "6c6061", .17 * j)
		metal(s * .428, .101, 0, .03, .063, .061, BRASS, .785)
		var first = mark()
		for i in 10:
			var a = (i + .5) * PI / 10.
			var t = mark()
			block(.342, .081, 0, .071, .09, .112, "432a25", 0, .17, 0, .47)
			metal(.344, .117, 0, .067, .047, .111, ["999099", "c9bab1", "908792"][i % 3], 0, .18)
			metal(.343, .048, 0, .065, .034, .111, "6a5862", 0, .17)
			if i % 2 == 0:
				metal(.383, .078, 0, .016, .027, .026, BRASS, .785)
			# Alternating offsets let the teeth interleave when the jaws close.
			var off = s * .022
			metal(.34, .178, off, .049, .127, .079, "a69a93", .07, 0, -1.32)
			metal(.36, .177, off + .008, .018, .112, .027, "d9c8ba", .14, 0, -1.42)
			orient(t, Vector3.ZERO, Basis(Vector3.UP, -s * a))
		joint("jaw" + str(s), first, Vector3(0, .102, 0))
	var pan = mark()
	metal(0, .094, 0, .238, .056, .235, IRON, 0, 0, .11)
	metal(0, .127, 0, .214, .022, .21, "aea4a2")
	for i in SIDES:
		for j in SIDES:
			metal(i * .078, .144, j * .078, .025, .016, .026, BRASS, .785)
	joint("pan", pan, Vector3(0, .05, 0))
	var tether = mark()
	for i in 5:
		var t = mark()
		for j in SIDES:
			metal(.0, 0, j * .028, .093, .021, .019, IRON)
			metal(j * .048, 0, 0, .018, .021, .068, STEEL)
		orient(
			t,
			Vector3(.403 + .046 * i, .066 - .008 * i, .035 + i * .063),
			Basis(Vector3.UP, -.92 - i * .06) * Basis(Vector3.RIGHT, 1.14 if i % 2 else .08)
		)
	var knot = mark()
	block(0, .045, 0, .07, .051, .08, shade, .31)
	for s in SIDES:
		block(.026 * s, .021, .087, .041, .018, .149, flag)
		yaw(s * .29)
	orient(knot, Vector3(.602, 0, .292), Basis(Vector3.UP, -.53))
	joint("chain", tether, Vector3(.39, .08, .04))


func tower():
	# Roof above the swivel envelope. Leave the muzzle and footprint fixed.
	block(0, .066, 0, .819, .111, .815, "585363", 0, 0, -.11)
	block(0, .389, 0, .606, .574, .605, "665868", 0, 0, -.08)
	for s in SIDES:
		for t in SIDES:
			var x = .317 * s
			var z = .317 * t
			block(x, .138, z, .187, .151, .19, "918698", 0, 0, -.12)
			block(x, .372, z, .134, .358, .139, "b0a294", 0, 0, -.23)
			block(x, .57, z, .156, .086, .154, "c4b099")
			block(x, .668, z, .127, .164, .139, OAK)
			metal(x, .62, z, .142, .047, .149, BRASS)
			block(x, .814, z, .142, .136, .145, "a79c94")
			block(x, .883, z, .164, .048, .168, "d9c3a5")
	for i in 4:
		var first = mark()
		for j in 4:
			var count = 3 if j % 2 else 4
			var w = .553 / count
			for h in count:
				var x = (h - (count - 1) * .5) * w
				block(
					x,
					.186 + j * .113,
					.303,
					w - .007,
					.11,
					.058,
					["ac9e92", "b7a493", "9d8d89", "c2ad96"][(j + h + i) % 4]
				)
		block(0, .585, .323, .645, .067, .086, BARK)
		block(0, .668, .333, .828, .083, .124, "a15425")
		block(0, .716, .338, .859, .047, .135, PINE)
		for j in SIDES:
			block(j * .171, .531, .351, .074, .243, .068, OAK, -.63 * j)
			metal(j * .29, .676, .403, .042, .04, .021, BRASS, .785)
			block(j * .121, .812, .35, .099, .123, .092, "b6a18f")
			block(j * .121, .877, .35, .11, .031, .11, MARBLE)
		if i == 1 or i == 3:
			# Recessed oak door with iron fittings.
			block(0, .269, .342, .29, .343, .047, "534053")
			for j in 5:
				block(
					(j - 2) * .042,
					.266,
					.376,
					.04,
					.26 - .012 * abs(j - 2),
					.043,
					"975024" if j % 2 else "844021"
				)
			for j in SIDES:
				metal(0, .263 + .068 * j, .399, .213, .026, .02, IRON)
			metal(.062, .24, .416, .038, .041, .02, PALE, .785)
			block(0, .125, .407, .332, .068, .12, "a69a92")
		else:
			block(0, .427, .356, .221, .319, .039, shade, 0, 0, .38)
			block(0, .443, .376, .191, .29, .029, flag, 0, 0, .38)
			for j in SIDES:
				metal(j * .096, .451, .393, .015, .287, .017, BRASS, -.115 * j)
			metal(0, .427, .401, .111, .114, .032, PALE, .785)
			block(0, .426, .421, .059, .063, .018, shade, .785)
			metal(0, .574, .391, .266, .031, .047, BRASS)
		orient(first, Vector3.ZERO, Basis(Vector3.UP, i * PI * .5))
	block(0, .762, 0, .753, .065, .748, "6d4631")
	ring(.191, .842, .114, .109, 10, [IRON, "786a60"], .8)
	ring(.197, .899, .092, .026, 10, [BRASS], .85)
	# Corner posts sit outside the turning crossbow.
	for s in SIDES:
		for t in SIDES:
			block(.327*s,1.103,.327*t,.067,.484,.067,OAK)
			block(.327*s,1.293,.327*t,.108,.078,.108,PINE)
			block(.244*s,1.245,.328*t,.042,.206,.051,BARK,-.91*s)
			block(.329*s,.39,.33*t,.064,.514,.071,OAK)
		block(0,1.326,s*.318,.803,.06,.093,BARK)
		block(s*.318,1.326,0,.093,.06,.803,OAK)
		block(0,.49,s*.39,.178,.391,.025,flag)
		metal(0,.46,s*.409,.085,.085,.016,PALE,.785)
	# Individual staggered shakes and copper ridge caps on the four slopes.
	for side in 4:
		var start = mark()
		block(0,1.35,.405,.917,.062,.078,"49282a")
		metal(0,1.329,.441,.917,.014,.016,BRASS)
		for i in range(-3,4):
			block(.116*i,1.31,.377,.044,.084,.139,PINE)
			metal(.116*i,1.31,.451,.026,.026,.015,BRASS,.785)
		for j in 6:
			var radius = .436-.071*j
			var count = 10-j*2 if j<5 else 2
			var width = 2.*radius/count
			var y = 1.381+.046*j
			for i in count:
				var x = (i-(count-1)*.5)*width
				var tile = mark()
				block(0,0,0,width*.99,.043,.137,["673835","844638","542f31","9a5035"][(i*3+j)%4])
				block(0,.016,.052,width*.93,.016,.025,"aa6041")
				orient(tile,Vector3(x,y,radius-.042),Basis(Vector3.RIGHT,.555))
		bar(Vector3(.458,1.367,.458),Vector3(0,1.657,0),.046,.046,BARK)
		bar(Vector3(.458,1.383,.458),Vector3(0,1.675,0),.016,.017,BRASS)
		orient(start, Vector3.ZERO, Basis(Vector3.UP,side*PI/2))
	metal(0,1.671,0,.125,.052,.125,BRASS)
	metal(0,1.72,0,.072,.084,.072,PALE,0,0,-1.3)
	var swivel = mark()
	block(0, .933, 0, .287, .129, .282, BARK)
	for s in SIDES:
		metal(0, .979, s * .128, .146, .137, .079, IRON, .44)
		metal(.004, .992, s * .178, .075, .075, .058, BRASS, .785)
	joint("swivel", swivel, TURRET)
	var first = mark()
	block(.044, 1.023, 0, .808, .088, .164, BARK)
	for s in SIDES:
		block(.072, 1.067, s * .057, .774, .048, .053, PINE)
		metal(-.225, 1.046, s * .09, .048, .117, .032, STEEL)
		metal(.281, 1.051, s * .081, .084, .116, .047, BRASS)
		for j in 4:
			var a = .32 - .028 * j * j
			var z = s * (.113 + .104 * j)
			var start = mark()
			block(a, 1.066, z, .111, .077 - .008 * j, .173, OAK)
			metal(a + .014, 1.09, z, .091, .034, .146, BRASS if j % 3 == 0 else "c2ad7c")
			orient(
				start,
				Vector3(a, 0, z) - Basis(Vector3.UP, -s * .36 * j) * Vector3(a, 0, z),
				Basis(Vector3.UP, -s * .36 * j)
			)
		metal(.039, 1.069, s * .439, .082, .074, .067, IRON, .38)
	metal(-.336, 1.038, 0, .089, .136, .169, IRON)
	metal(.423, 1.067, 0, .082, .093, .178, STEEL)
	joint("launcher", first, TURRET)
	first = mark()
	for s in SIDES:
		block(-.092, 1.101, .219 * s, .013, .014, .517, "ffeac3")
		yaw(.539 * s)
	joint("string", first, TURRET)
	first = mark()
	bolt(BOLT)
	joint("bolt", first, TURRET)


func bolt(at):
	block(at.x, at.y, at.z, .7, .032, .032, "e0b374")
	metal(at.x + .36, at.y, at.z, .091, .126, .091, "d6d9e2", -PI * .5, 0, -1.31)
	block(at.x - .306, at.y, at.z, .112, .063, .051, flag, 0, -.65)


# Three tapering steps and a team-colored runner on the forward edge.
# Kept outside animated batches so the stone remains grounded.
func approach(radius, along_x = false):
	var first = mark()
	for i in 3:
		var z = radius + .155 - .065 * i
		var y = .042 + .057 * i
		block(0, y, z, .33 - i * .019, .082, .094, IRON if i == 0 else MARBLE)
		block(0, y + .043, z, .161, .013, .091, flag)
		for s in SIDES:
			metal(.085 * s, y + .044, z, .014, .016, .09, BRASS)
	for s in SIDES:
		block(.148 * s, .111, radius + .05, .065, .217, .102, IRON)
		metal(.148 * s, .225, radius + .05, .084, .037, .117, BRASS)
		jewelcut(Vector3(.148 * s, .264, radius + .05), .057, flag)
	if along_x:
		orient(first, Vector3.ZERO, Basis(Vector3.UP, PI * .5))


func fountain():
	# Octagonal stone pool, with an inlaid band and sculpted lily bowl.
	approach(.425)
	ring(.399, .072, .132, .112, 12, ["706380", "958990", "817287"], .15, 0, -.18)
	ring(.39, .155, .089, .106, 12, ["bda789", "dac8a3", "ae997f"])
	ring(.401, .195, .108, .036, 12, [BRASS], .77)
	ring(.399, .237, .117, .058, 12, ["f0dbb6", "decaac", "d0bb9d"])
	block(0, .103, 0, .69, .167, .685, "66556d")
	for i in 4:
		var shrine = mark()
		block(.418, .183, 0, .163, .255, .168, "ccba9d", 0, 0, .055)
		block(.414, .294, 0, .177, .066, .198, MARBLE, 0, 0, -.22)
		metal(.503, .191, 0, .036, .098, .099, BRASS)
		block(.521, .191, 0, .021, .07, .071, flag, 0, 0, 0, .51, .13)
		metal(.408, .333, 0, .098, .052, .096, BRASS, .02, 0, -.52)
		for s in SIDES:
			block(.425, .28, s * .124, .087, .041, .103, "55835a", .41, 0, .47)
		orient(shrine, Vector3.ZERO, Basis(Vector3.UP, PI * .25 + i * PI * .5))
	block(0, .343, 0, .226, .349, .221, "b4a399", 0, 0, -.15)
	ring(.12, .323, .071, .067, 8, ["deb062"], .73)
	ring(.152, .487, .101, .115, 8, ["c7b69a", "948395"], .24, .0, .68)
	ring(.201, .55, .075, .043, 8, [PALE, BRASS], .78)
	for i in 8:
		var st = mark()
		block(.139, .58, 0, .083, .183, .082, MARBLE, -.81, 0, -.75)
		metal(.097, .659, 0, .047, .16, .049, BRASS, -.39, 0, -.63)
		orient(st, Vector3.ZERO, Basis(Vector3.UP, PI * .125 + i * PI * .25))
	# The mossy spring keeper pours into the moving basin.
	for j in 9:
		var angle = j * TAU/9.
		var p = Vector3(.19*cos(angle),.226,-.216+.116*sin(angle))
		bar(p,p+Vector3(-.09*cos(angle),.45,-.059*sin(angle)),.108,.108,"9ea494" if j%2 else "758684",-.57)
	block(0,.731,-.209,.263,.22,.141,"8a9891",0,0,.18)
	for side in SIDES:
		bar(Vector3(side*.116,.79,-.205),Vector3(side*.209,.573,-.09),.109,.101,"94a39a",-.22)
		bar(Vector3(side*.207,.573,-.09),Vector3(side*.117,.604,.033),.079,.071,"c0c4ab")
		for j in 5:
			bar(Vector3(side*.064,.998,-.242+.033*j),Vector3(side*.143,.746,-.201+.027*j),.045,.048,"687c73")
		block(side*.049,.881,-.12,.046,.019,.021,"4f605f",side*.17)
	for i in 6:
		var w = [.123,.166,.198,.22,.203,.146][i]
		block(0,.821+i*.039,-.207,w,.044,.164,"afbaaa" if i<4 else "76887d")
	for j in 16:
		var a=j*TAU/16.
		block(.415*cos(a),.262,.409*sin(a),.101,.033,.065,["477442","799f48","b3c96c"][j%3],.25*sin(j))
		yaw(-a)
	var water = mark()
	for i in 3:
		block(0, .184, 0, .646, .078, .641, "148594", 0, 0, 0, .44, .18)
		yaw(PI * i / 6)
	ring(.278, .224, .129, .027, 12, ["20c5ca", "27c8d6", "32b6c6"], .43)
	ring(.196, .23, .079, .03, 12, ["67ede5", "59d8e7"], .44)
	ring(.138, .571, .128, .028, 12, ["3ccfd9", "6ef6eb"], .56)
	joint("basin", water, Vector3(0, .1, 0))
	var jewel = mark()
	block(0, .778, 0, .159, .241, .165, "21cfd9", 0, 0, -1.41, .53, .33)
	block(0, .63, 0, .173, .136, .178, "0a90b2", 0, 0, 1.02, .54, .23)
	block(.051, .778, .041, .079, .198, .077, "a7fff1", 0, 0, -1.1, .47, .71)
	joint("crystal", jewel, SPRING)
	for i in 4:
		var first = mark()
		var a = i * PI * .5
		block(.215, .555, 0, .129, .05, .073, "71fff4", -.253, 0, .0, .42, .31)
		block(.263, .496, 0, .087, .13, .077, "65f1ed", .416, 0, -.18, .56, .25)
		block(.285, .362, 0, .064, .246, .076, "14c5da", .026, 0, -.28, .44, .28)
		block(.314, .379, .01, .018, .231, .021, "c0fffa", .10, 0, -.36, .22, .57)
		orient(first, Vector3.ZERO, Basis(Vector3.UP, a))
		joint("stream%d" % i, first, Vector3(0, .57, 0))
		first = mark()
		for s in SIDES:
			block(.299, .268, s * .042, .021, .066, .026, "a1fff7", -.4, 0, .32, .39, .59)
			block(.277, .24, s * .061, .089, .022, .043, "8cf5f9", .12, 0, 0, .53, .34)
		orient(first, Vector3.ZERO, Basis(Vector3.UP, a))
		joint("splash%d" % i, first, Vector3(0, .23, 0))


# Freshly sampled joint poses are independent of the previous frame.
static func around(origin, rot, offset = Vector3.ZERO):
	return Transform3D(rot, origin + offset - rot * origin)


static func pose(mesh, name, xf):
	if mesh.has_meta("sculpt"):
		mesh.get_meta("sculpt").pose(name, xf)
	for part in mesh.get_meta("parts")[name][1]:
		mesh.multimesh.set_instance_transform(part[0], xf * part[1])


static func targeting(mesh, dir):
	var local = mesh.global_basis.inverse() * dir
	return atan2(-local.z, local.x)


static func archery(mesh, aim, draw, released, recoil):
	var swivel = Basis(Vector3.UP, aim)
	var frame = swivel * Basis(Vector3.BACK, .054 - .08 * recoil)
	var shift = frame * Vector3(-.088 * recoil, 0., 0.)
	var xf = around(TURRET, frame, shift)
	pose(mesh, "swivel", around(TURRET, swivel))
	pose(mesh, "launcher", xf)
	var nock = .04 - .33 * draw
	var strands = mesh.get_meta("parts").string[1]
	for i in 2:
		var a = Vector3(nock, 1.106, 0)
		var b = Vector3(.039, 1.078, SIDES[i] * .439)
		var line = b - a
		var turn = Basis(Quaternion(Vector3.BACK, line.normalized()))
		var cord = Transform3D(turn.scaled_local(Vector3(.014, .014, line.length())), a.lerp(b, .5))
		mesh.multimesh.set_instance_transform(strands[i][0], xf * cord)
	var ammo = around(
		BOLT, Basis.from_scale(Vector3.ONE * (.001 if released else 1.)), Vector3(nock + .148, 0., 0.)
	)
	pose(mesh, "bolt", xf * ammo)


static func release_position(mesh, angle, payload = null):
	# Sample the launch instant analytically. Shot playback can run before
	# the corresponding swing, or skip the release frame entirely.
	var yaw = Basis(Vector3.UP, angle)
	if mesh.get_meta("kind") == 32:
		var launch = AXLE + Basis(Vector3.BACK, THROW) * (STONE - AXLE)
		# The cart yaws at its parent, outside both the team's mirror and
		# the board's pitch. Sample in exactly that frame, then restore it.
		var pivot = mesh.get_parent()
		var start = pivot.rotation.y
		pivot.rotation.y = angle * mesh.get_meta("side_sign")
		var pos = mesh.to_global(launch)
		if payload and payload.get_child_count()>0 and mesh.has_meta("sculpt"):
			var stone = payload.get_child(0)
			var rig = mesh.get_meta("sculpt")
			var rotation = mesh.global_basis.orthonormalized() * Basis(Vector3.BACK,THROW)
			stone.basis = rotation * rig.AXES * rig.SCALE
			stone.position = -(stone.basis * Vector3(0.,264.5,-107.5))
		pivot.rotation.y = start
		return pos
	return mesh.to_global(TURRET + yaw * Basis(Vector3.BACK, .054) * (BOLT + Vector3(.188, 0, 0) - TURRET))


static func fire(mesh, film, elapsed):
	var t = elapsed / film.release
	var after = clampf((elapsed - film.release) / (film.len - film.release), 0., 1.)
	var aim = lerp_angle(film.get("begin_angle", 0.), film.aim, smoothstep(0., .71, t))
	mesh.set_meta("bearing", aim)
	if film.k == 32:
		# Swing and reload share one clock so a long frame cannot hide
		# a stone that has been reloaded by a later action.
		var arm = (
			.127 * sin(PI * minf(1., t / .55))
			+ THROW * smoothstep(.49, 1., t) * (1. - smoothstep(.0, .53, after))
		)
		var amount = 1. if t < 1. else maxf(.001, smoothstep(film.landing, film.len, elapsed))
		var tower = around(AXLE, Basis(Vector3.BACK, arm))
		pose(mesh, "arm", tower)
		pose(mesh, "stone", tower * around(STONE, Basis.from_scale(Vector3.ONE * amount)))
		if mesh.has_meta("sculpt"):
			var cart = mesh.get_meta("sculpt")
			if cart.joints.has("winch"):
				cart.motion_state = &"Attack" if elapsed < film.len else &"Idle"
				# Short ratchet on loading, rapid payout, slower rewind.
				var angle = arm*2.8 + .24*sin(PI*after)*sin(9.*PI*after)
				cart.pose("winch",around(Vector3(-.296,.432,0.),Basis(Vector3.BACK,angle)))
		# A wheeled chassis turns with the beam. Never rotate a building's base.
		var side = mesh.get_meta("side_sign")
		mesh.get_parent().rotation.y = aim * side
	else:
		var draw = (
			lerpf(.57, 1., smoothstep(0., .66, t)) * (1. - smoothstep(.74, 1., t))
			+ .57 * smoothstep(.26, .94, after)
		)
		var recoil = sin(minf(1., after * 2.2) * PI)
		archery(mesh, aim, draw, t >= 1. and after < .69, recoil)
	if elapsed >= film.len:
		mesh.remove_meta("firing")


static func clamp_trap(mesh, t, setting = false):
	var shut = (1. - smoothstep(.04, .94, t)) if setting else smoothstep(.08, .42, t)
	var spring = sin(PI * clampf((t - .32) / .31, 0., 1.))
	var pivot = Vector3(0, .102, 0)
	for s in SIDES:
		pose(mesh, "jaw" + str(s), around(pivot, Basis(Vector3.RIGHT, -s * (shut * 1.36 + .062 * spring))))
	var press = 0. if setting else smoothstep(0., .14, t)
	pose(mesh, "pan", Transform3D(Basis.IDENTITY, Vector3.DOWN * press * .048))
	var shake = 0. if setting else sin(19. * t) * sin(t * PI)
	pose(
		mesh,
		"chain",
		around(Vector3(.39, .08, .04), Basis(Vector3.UP, .17 * shake), Vector3.UP * absf(shake) * .052)
	)


static func flow(mesh, phase, pulse = 0., fill = 1.):
	var lift = .013 * sin(phase) + .132 * pulse
	var size = .001 + .999 * fill
	pose(
		mesh,
		"basin",
		(
			around(Vector3(0, .104, 0), Basis(Vector3.UP, phase * .08), Vector3(0, .022 * pulse, 0))
			* around(Vector3.ZERO, Basis.from_scale(Vector3(1, size, 1)))
		)
	)
	pose(
		mesh,
		"crystal",
		around(
			SPRING, Basis(Vector3.UP, phase * .36).scaled(Vector3.ONE * (1. + .23 * pulse)), Vector3.UP * lift
		)
	)
	for i in 4:
		var wave = sin(phase * 2.2 + i * PI * .52)
		var reach = size * (.98 + .036 * wave + .105 * pulse)
		var st = around(Vector3(0, .57, 0), Basis.from_scale(Vector3(1., reach, 1.)))
		pose(mesh, "stream%d" % i, st)
		var spray = Vector3(1. + .12 * pulse, .97 + .39 * wave + pulse * 2.1, 1. + .12 * pulse)
		pose(mesh, "splash%d" % i, around(Vector3(0, .224, 0), Basis.from_scale(spray * size)))


static func idle(mesh, phase, active):
	if mesh.has_meta("firing") or mesh.has_meta("pouring") or mesh.has_meta("breaking"):
		return
	if not active and mesh.get_meta("still", false):
		return
	mesh.set_meta("still", not active)
	match mesh.get_meta("kind"):
		10:
			archery(mesh, mesh.get_meta("bearing", 0.), .57, false, 0.)
		25:
			flow(mesh, phase if active else 0.)


static func collapse(mesh, t, direction = Vector3.ZERO):
	if not mesh.has_meta("breaking"):
		# Keep the actual pose, including a turret that has already turned.
		# Work in local axes so reflected buildings still fall away from a hit.
		var force = (mesh.basis.inverse() * direction).normalized()
		var pieces = []
		for i in mesh.multimesh.instance_count:
			var xf = mesh.multimesh.get_instance_transform(i)
			var p = xf.origin
			var seed = fposmod(i * .75488, 1.)
			var phase = fposmod(i * .56984, 1.)
			var ray = Vector3(cos(i * 2.4), 0., sin(i * 2.4))
			var out = (Vector3(p.x, 0., p.z) + ray * .22 + force * .21).normalized()
			var height = clampf(p.y, 0., 1.)
			var start = .13 * height + .095 * phase
			var span = .16 + .228 * sqrt(height) + .07 * seed
			var scatter = out * (.086 + .30 * seed) + force * (.14 * height)
			var spin = Vector3.UP.cross(out)
			pieces.append([xf, start, span, scatter, spin, seed, phase])
		mesh.set_meta("breaking", pieces)
	var poses = mesh.get_meta("breaking")
	for i in poses.size():
		var part = poses[i]
		var xf = part[0]
		var p = xf.origin
		var seed = part[5]
		var phase = part[6]
		var u = clampf((t - part[1]) / part[2], 0., 1.)
		var hop = clampf((t - part[1] - part[2]) / (.11 + .096 * phase), 0., 1.)
		var bounce = 4. * hop * (1. - hop)
		var settle = smoothstep(.69 + .17 * seed, .91 + .09 * phase, t)
		# Beams tip onto their long sides. Brickwork fans out in a lower arc.
		var angle = 1.53 if xf.basis.y.length() > .32 else .28 + 1.39 * phase
		xf.basis = Basis(part[4], angle * (u - .13 * bounce)) * xf.basis
		var half_height = .5 * (absf(xf.basis.x.y) + absf(xf.basis.y.y) + absf(xf.basis.z.y))
		xf.origin += part[3] * (.78 * u + .22 * hop)
		xf.origin.y = lerpf(p.y, half_height + .05 * phase, u * u)
		xf.origin.y += (.036 + .09 * seed) * bounce - (half_height + .09) * settle
		xf.basis *= maxf(.001, 1. - settle)
		mesh.multimesh.set_instance_transform(i, xf)
