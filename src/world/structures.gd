extends "res://src/world/board_devices.gd"
## Static masonry, animated machinery and articulated banners share one
## draw. Only operating parts are written again between construction and ruin.
const SUN_COLOR = "ffda73"
const LEAF = "5d9e44"
const IVY = "296c54"
const RUBY = "cc1c3a"
const AQUA = "5bdccc"
const ICE = "90ecff"
const BASES = ["837687", "a89d9c", "938ba2"]
const MUZZLES = {28: Vector3(.19, 1., 0), 49: Vector3(.568, .713, 0), 80: Vector3(.412, 1.036, 0)}


# Doors, crests and drums are sculpted facing +Z. Ballistae and turrets
# fire along +X, which models.gd already reflects for the opposing side.
static func firing_axis(k):
	return k == 10 or preload("res://src/world/expansion_art.gd").body(k) in MUZZLES


static func deployment_yaw(k, side):
	var sign_x = 1. if side == 0 else -1.
	# Keep the facade readable from above, without pointing it at the camera.
	var reveal = deg_to_rad(19. if firing_axis(k) else 41.)
	if k in [45, 68, 69, 72, 74]:
		reveal = deg_to_rad(39.)
	return sign_x * (-reveal if firing_axis(k) else PI * .5 - reveal)


func build(k):
	var original = k
	match original:
		105,173:
			fieldwork(original)
			return
		190:
			switchyard()
			return
		200:
			ferry_lantern()
			return
		54,180:
			spire(original)
			approach(.33)
			return
	k = preload("res://src/world/expansion_art.gd").body(k)
	match k:
		9:
			var tent = mark()
			barracks()
			fittings(9)
			# The tent's doorway, rope eyes and shields all face local +X.
			panel(tent, Vector3.ZERO, -PI * .5)
			return
		11:
			wall()
		26:
			forge()
		27:
			mine()
		28, 29:
			obelisk(k)
		44:
			cloister()
		45, 74:
			standard(k == 74)
		49, 51:
			workshop(k == 49, original)
		56:
			grove()
		62, 63:
			if original == 126:
				lava_gate()
			else:
				blood(k == 62)
		68:
			idol()
		69:
			war_drum()
		72:
			mirror()
		80:
			dragonhead()
		81:
			if original == 166:
				nest()
			else:
				glacier()
		83:
			soul_lamp()
		86:
			belfry()
	fittings(original)
	match original:
		106:
			for side in SIDES:
				for row in 7:
					for i in 3:
						block(-.32+.21*i,.22+row*.114,.34*side,.208,.111,.19,BASES[(i+row)%3])
				for i in 3:
					metal(-.32+i*.21,1.044,.34*side,.121,.142,.221,BRASS)
				for i in [0,2]:
					block(-.32+.21*i,.72,.44*side,.052,.17,.015,COAL)
		110:
			for x in SIDES:
				for z in SIDES: post(.34*x,.28*z,.15,.86)
				bar(Vector3(.34*x,.56,.29),Vector3(.12*x,.88,.29),.059,.067,BRASS)
			peaked(.89,.94,.85,IVY)
			block(0,.876,.44,.33,.22,.068,IVY)
			block(0,.876,.481,.058,.18,.021,AQUA)
			block(0,.876,.481,.18,.058,.021,AQUA)
		118:
			post(-.28,.24,.16,1.13,BARK)
			for s in SIDES:
				block(-.28+.125*s,1.135,.244,.312,.063,.264,IVY,-.37*s)
				metal(-.28+.125*s,1.125,.382,.312,.029,.034,BRASS,-.37*s)
			# A dry ledge for the letter addressed to A-He.
			block(-.217,.701,.368,.146,.099,.018,MARBLE,.09)
			metal(-.20,.693,.381,.031,.03,.014,RUBY,.78)
			for i in 2:
				var y = .78+i*.19
				var sign_x = 1 if i else -1
				block(-.18,y,.31,.61,.153,.06,IVY if i else OAK,.09-i*.19)
				for j in SIDES:
					block(-.18+.22*sign_x,y+.023*j,.35,.116,.028,.024,ROPE,sign_x*j*-.59)
		142:
			for s in SIDES:
				post(.33*s,.17,0,.92)
				pennant(Vector3(.33*s,.9,.17),s,.26,BRASS)
	# Round altars need an actual entrance for their facing to be readable.
	if k in [28, 29, 54, 62, 63, 81, 83]:
		approach(.37 if k in [28, 29, 62, 63, 81] else .33, firing_axis(k))


func masonry(w = .86, d = .713, col = IRON):
	block(0, .061, 0, w, .12, d, col)
	for j in 6:
		var x = (j - 2.5) * w / 6.
		for s in SIDES:
			block(x, .134, d * .458 * s, w * .16, .094, .087, BASES[(j + s + 3) % 3])
			if j % 2 == 0:
				metal(x, .134, d * .515 * s, .043, .041, .017, BRASS, .78)
	for s in SIDES:
		for i in 4:
			block(w * .46 * s, .134, d * .164 * (i - 1.5), .095, .09, d * .16, BASES[i % 3])
		metal(0, .196, s * d * .463, w * .86, .033, .046, flag)
		metal(w * .477 * s, .193, 0, .043, .029, d * .86, BRASS)
	block(0, .154, 0, w * .85, .074, d * .849, col)


func round_base(r, edge = BRASS):
	ring(r, .068, .143, .129, 14, BASES)
	ring(r, .141, .113, .033, 14, [edge], .71, .1)
	ring(r - .055, .204, .136, .121, 14, [IRON, COAL, IRON, flag], .21, .18)
	for i in 12:
		block(.381 * r * cos(TAU * i / 12), .104, .381 * r * sin(TAU * i / 12), r * .73, .177, r * .73, IRON)
		yaw(-TAU * i / 12)
	for i in 4:
		var a = i * PI * .5 + .785
		metal(r * cos(a), .174, r * sin(a), .117, .127, .11, edge)
		yaw(-a)
		jewelcut(Vector3(r * cos(a), .241, r * sin(a)), .049, flag)


func post(x, z, y, top, dye = OAK):
	block(x, (y + top) / 2., z, .104, top - y, .104, dye)
	for h in [y + .024, top - .023]:
		metal(x, h, z, .133, .057, .134, BRASS if dye == OAK else IRON)
		metal(x, h, z + signf(z) * .067, .031, .03, .023, PALE, .78)


func pennant(pos, dir, wide, dye):
	var start = mark()
	for i in 7:
		var t = float(i) / 6.
		var x = pos.x - t * wide
		var y = pos.y + .026 * sin(t * 6.)
		var z = pos.z + .028 * sin(7. * t)
		var h = .117 + .121 * wide - .061 * t
		block(x, y, z, wide * .18, h, .036, dye)
		metal(x, y - .441 * h, z, wide * .183, .018, .039, PALE)
	orient(start, pos - Basis(Vector3.UP, dir) * pos, Basis(Vector3.UP, dir))
	joint("cloth", start, pos)


func peaked(y, width, depth, dye):
	for i in 5:
		var w = width * (1. - i * .177)
		for j in range(-2, 3):
			block(
				0,
				y + .063 * i,
				j * depth * .193,
				w,
				.092,
				depth * .193,
				dye if (i + j) % 3 else shade,
				0.,
				0.,
				-.09
			)
		for s in SIDES:
			block(s * w * .46, y + .022 + i * .063, 0, .056, .038, depth, dye if i % 2 else BARK)
	block(0, y + .298, 0, .131, .087, depth * 1.09, OAK)
	for s in SIDES:
		metal(0, y + .297, s * .51 * depth, .149, .097, .06, BRASS)


func barracks():
	masonry(.91, .766)
	var canvas = "f5dfbc"
	var frame = mark()
	# The door opens between two folds. Keep the roof ridgeline unbroken.
	for s in SIDES:
		for i in 7:
			var z = (i - 3) * .111
			var cloth = flag if i in [0, 6] else canvas if i % 2 else "d9bb91"
			var ridge = Vector3(0, .843, z)
			var corner = Vector3(.371 * s, .214, z)
			bar(ridge, corner, .044, .119, cloth)
			var seam = Vector3(.022 * s, .016, .054)
			bar(ridge + seam, corner + seam, .016, .016, "b78654")
			var hem = ridge.lerp(corner, .88) + Vector3(.024 * s, .014, 0)
			block(hem.x, hem.y, z, .02, .036, .116, flag, s * .53)
			if i % 2 == 1:
				metal(hem.x + s * .01, hem.y, z, .02, .022, .022, BRASS)
		for z in [-.351, .351]:
			bar(Vector3(0, .837, z), Vector3(s * .326, .179, z), .043, .04, PINE)
			bar(Vector3(s * .05, .795, z), Vector3(s * .438, .241, z), .016, .015, ROPE)
			block(s * .432, .211, z, .043, .153, .043, OAK, -.22 * s)
		for i in 6:
			var width = .315 - i * .05
			block(width * .5 * s, .231 + i * .1, -.329, width, .11, .045, canvas)
			block(s * (.217 - i * .036), .231 + .1 * i, .319, .206 - .028 * i, .113, .054, canvas)
		bar(Vector3(0, .792, .357), Vector3(.149 * s, .225, .357), .041, .046, "b44234")
		block(s * .19, .377, .35, .099, .054, .068, ROPE)
	block(0, .851, 0, .061, .063, .871, OAK)
	panel(frame, Vector3.ZERO, PI * .5)
	block(-.21, .959, 0, .041, .35, .041, OAK)
	pennant(Vector3(-.21, 1.043, 0), .093, .259, flag)


func wall():
	masonry(.994, .453)
	for j in 4:
		var count = 4 + j % 2
		for i in count:
			var x = (i - (count - 1) * .5) * .951 / count
			for s in SIDES:
				block(
					x,
					.227 + j * .105,
					s * .082,
					.932 / count,
					.104,
					.187,
					["978891", "d6c1ad", "bfada6", "a6989a"][(j + i) % 4]
				)
		for s in SIDES:
			block(s * .411, .219 + j * .112, 0, .163, .108, .434, BASES[(j + 1) % 3])
	for i in range(-2, 3):
		block(i * .206, .659, 0, .201, .073, .442, MARBLE)
		block(i * .206, .741, 0, .133, .139, .369, "c8baad")
		block(i * .206, .804, 0, .15, .036, .385, MARBLE)
	for s in SIDES:
		block(s * .426, .426, .237, .094, .452, .074, OAK)
		for i in 3:
			metal(s * .426, .263 + i * .161, .284, .093, .052, .024, IRON)
	# Charred oak sill used at the Winter Pass. Two brass wheel ruts.
	block(0,.183,.239,.731,.074,.117,BARK)
	for s in SIDES:
		metal(s*.201,.209,.257,.032,.041,.119,BRASS)
	# A shut gate so the threshold never reads as a walkable opening.
	for i in range(-3,4):
		var x = .066*i
		var top = .457 + sqrt(maxf(0.,.228*.228-x*x))
		block(x,(top+.188)*.5,.204,.063,top-.188,.048,BARK if i%2 else OAK)
	for i in range(-4,5):
		var t = .363*i
		block(.257*sin(t),.445+.219*cos(t),.231,.104,.069,.084,BASES[abs(i)%3],-t)
	for s in SIDES:
		block(.257*s,.327,.227,.072,.28,.083,MARBLE)
		metal(.134*s,.323,.24,.209,.04,.024,IRON)
	first_badge(.223, .52)
	var a = mark()
	for i in 4:
		block(.0, .428 - .062 * i, .213 + .007 * i, .234 - .043 * i, .075, .039, flag)
		metal(.0, .407 - .062 * i, .244, .153 - .041 * i, .026, .024, PALE)
	joint("cloth", a, Vector3(0, .488, .214))


func first_badge(z, y):
	block(0, y, z, .305, .063, .061, BRASS)
	for s in SIDES:
		metal(s * .131, y, z + .038, .039, .039, .025, PALE, .78)


func forge():
	masonry()
	for i in 4:
		for j in range(-1, 2):
			block(.21 * j, .241 + .095 * i, -.112, .207, .094, .352, "83432d" if (i + j) % 2 else "a75531")
		for s in SIDES:
			block(s * .236, .239 + .093 * i, .184, .146, .091, .294, "ad5931" if i % 2 else BARK)
		for j in 3:
			block(-.169, .62 + .085 * i, -.122 + .082 * j, .225, .083, .084, IRON if i % 2 else BARK)
	metal(-.172, .955, -.054, .304, .087, .336, COAL)
	for j in range(-2, 3):
		block(j * .133, .613, .176, .148, .116, .351, "bb5f35", -.084 * j)
	metal(.274, .721, .027, .291, .123, .171, IRON)
	metal(.274, .8, .027, .357, .076, .196, STEEL)
	bar(Vector3(.28, .859, .17), Vector3(.28, .859, -.311), .074, .032, "ff9a36", -.4, .63, .65)
	bar(Vector3(.28, .859, -.311), Vector3(.28, .859, -.422), .048, .032, "fff477", -.95, .61, .72)
	metal(.28, .862, .179, .227, .051, .043, BRASS)
	block(.28, .864, .3, .047, .048, .224, OAK)
	block(0, .366, .146, .351, .285, .12, COAL)
	for s in SIDES:
		bar(Vector3(.033 * s, .219, .442), Vector3(.208 * s, .228, .172), .041, .052, "ff5d1a", 0., .2, .55)
	var start = mark()
	for i in 13:
		var x = .15 * sin(i * 4.22)
		block(
			x,
			.29 + .042 * (i % 3),
			.228 + .073 * cos(i),
			.061,
			.129 + .112 * (i % 2),
			.066,
			["ff4e12", "ff9720", "ffea64"][i % 3],
			-.27 + .05 * i,
			0.,
			-.83,
			.18,
			.69
		)
	joint("flame", start, Vector3(0, .218, .191))


func mine():
	masonry(.91, .814)
	for i in 17:
		var x = .376 * cos(i * .37)
		var y = .25 + .29 * (.5 - .5 * sin(i * .37))
		block(x, y, -.087 + .189 * sin(i * .37), .22, y + .103, .191, BASES[i % 3], .31 * sin(i), .09, -.29)
		metal(x, y * 1.56, .046 + .173 * sin(i * .37), .081, .092, .105, PALE if i % 2 else BRASS, .37 * i)
	block(0, .424, .14, .48, .511, .263, COAL)
	for s in SIDES:
		post(.271 * s, .256, .193, .713)
		metal(.103 * s, .212, .291, .032, .046, .51, IRON)
	block(0, .705, .261, .756, .106, .136, PINE)
	for j in range(-2, 3):
		block(0, .199, .113 + .078 * j, .374, .023, .039, BARK)
	var a = mark()
	for v in SIDES:
		for s in SIDES:
			metal(.146 * v, .282, .282 + .084 * s, .054, .124, .116, IRON, .27)
	for i in 3:
		block(0, .344 + .056 * i, .295, .343 + .022 * i, .062, .243, OAK)
	for j in 11:
		metal(
			.128 * cos(j * 3.65),
			.488 + .043 * sin(j),
			.292 + .077 * sin(j * 3.65),
			.095,
			.083,
			.071,
			PALE if j % 2 else "ffc01d",
			.78 * j
		)
	joint("wagon", a, Vector3(0, .32, .244))


func crystal_cluster(dye, r, y, num):
	for j in num:
		var t = j * TAU / num
		var bottom = Vector3(r * cos(t), y, r * sin(t))
		var tip = bottom + Vector3(.094 * cos(t), .28 + .136 * (j % 2), .094 * sin(t))
		bar(bottom, tip, .096, .1, dye, -.36, .42, .41)
		bar(tip, tip + (tip - bottom) * .32, .067, .074, "e2fcff", -.91, .54, .53)


func obelisk(k):
	var frost = k == 28
	var edge = ICE if frost else "edb53a"
	round_base(.376, edge)
	if frost:
		for i in 5:
			ring(.212 - .017 * i, .286 + .079 * i, .111, .093, 8, ["4589ad", MARBLE, "44689e"], .42, i * .06)
		crystal_cluster("3dacec", .24, .226, 8)
		ring(.193, .659, .113, .057, 12, [PALE], .81)
		var a = mark()
		block(0, .807, 0, .193, .296, .192, ICE, .21, 0., -.32, .4, .61)
		jewelcut(Vector3(0, .979, 0), .137, ICE, .84)
		for s in SIDES:
			metal(.024, .83, s * .149, .096, .239, .059, "2c7bc5", -.288)
			jewelcut(Vector3(.118, .986, s * .149), .046, ICE)
		joint("turret", a, Vector3(0, .754, 0))
	else:
		for i in 6:
			block(
				0,
				.312 + .113 * i,
				0,
				.357 - .023 * i,
				.122,
				.312 - .018 * i,
				"473f44" if i % 2 else "2f303e",
				0.,
				0.,
				-.1
			)
			for s in SIDES:
				block(
					.051 * sin(i * 2.),
					.314 + .105 * i,
					s * (.161 - .008 * i),
					.04,
					.14,
					.037,
					edge,
					cos(i * 2),
					0.,
					0.,
					.45,
					.74
				)
		jewelcut(Vector3(0, .966, 0), .18, edge)
		var a = mark()
		ring(.252, .688, .045, .049, 12, [BRASS, edge], .47)
		for i in 3:
			jewelcut(Vector3(.253 * cos(i * TAU / 3), .685, .253 * sin(i * TAU / 3)), .087, edge)
		joint("orbit", a, Vector3(0, .688, 0))


func arch(x, y, z, radius, material):
	for j in range(-4, 5):
		var t = j * PI / 9.
		block(
			x + radius * sin(t),
			y + radius * cos(t),
			z,
			.365 * radius,
			.124,
			.138,
			material if j % 2 else MARBLE,
			-t,
			0.,
			.27
		)
		if j % 2 == 0:
			metal(x + radius * sin(t), y + radius * cos(t), z + .074, .036, .041, .024, BRASS, t)


func cloister():
	masonry(.942, .724, MARBLE)
	for x in [-.338, .338]:
		for z in [-.242, .242]:
			post(x, z, .156, .605, MARBLE)
			block(x, .617, z, .176, .103, .179, ROPE)
		block(x, .557, 0, .149, .063, .62, MARBLE)
	for z in [-.246, .246]:
		arch(0, .582, z, .334, MARBLE)
		for s in SIDES:
			bar(Vector3(.288 * s, .538, z), Vector3(.181 * s, .721, z), .041, .047, MARBLE)
			bar(Vector3(.181 * s, .721, z), Vector3(0, .841, z), .042, .048, PALE)
			bar(Vector3(.338 * s, .658, z), Vector3(.338 * s, .984, z), .099, .09, MARBLE, -.87)
		jewelcut(Vector3(0, .819, z), .079, flag)
	for i in range(-2, 3):
		block(i * .161, .969 - .061 * abs(i), 0, .202, .059, .741, "bb7443", -.37 * signf(i))
		for s in SIDES:
			metal(i * .161, .997 - .061 * abs(i), s * .342, .203, .021, .067, PALE, -.37 * signf(i))
	ring(.19, .232, .071, .123, 8, [MARBLE])
	var a = mark()
	jewelcut(Vector3(0, .478, 0), .193, PALE, .68)
	for i in range(8):
		jewelcut(
			Vector3(.148 * cos(i * PI * .25), .476 + .077 * sin(i), .148 * sin(i * PI * .25)), .031, "fff8de"
		)
	joint("orbit", a, Vector3(0, .476, 0))


func standard(moon):
	round_base(.336, "d197ca" if moon else PALE)
	for s in SIDES:
		bar(Vector3(.25 * s, .213, 0), Vector3(0, .547, 0), .068, .084, OAK)
		for i in 4:
			block(
				.17 * s,
				.263 + i * .066,
				-.089,
				.152 - .02 * i,
				.087,
				.113,
				MARBLE if not moon else "c75062",
				.23 * s
			)
	if moon:
		for s in SIDES:
			metal(.214 * s, .673, 0, .046, 1.003, .052, BRASS)
			metal(.214 * s, 1.037, 0, .372, .049, .061, PALE)
			jewelcut(Vector3(.214 * s, 1.177, 0), .066, AQUA)
	else:
		metal(0, .66, 0, .071, .988, .066, BRASS)
		metal(0, 1.037, 0, .799, .057, .073, PALE)
		jewelcut(Vector3(0, 1.162, 0), .081, flag)
	var first = mark()
	for s in SIDES:
		for j in 4:
			var x = s * ((.099 if moon else .048) + j * .077)
			var l = .49 - .022 * j if not moon else .392 + .037 * j
			block(x, 1.013 - l * .5, .058 + .023 * sin(j), .087, l, .048, flag if not moon else "293165")
			metal(x, 1. - l, .072 + .023 * sin(j), .082, .041, .052, PALE)
			metal(x, 1.023, .044, .049, .075, .069, BRASS)
		if moon:
			for i in range(-4, 5):
				var t = .491 * i
				block(
					s * (.201 + .083 * cos(t)),
					.819 + .098 * sin(t),
					.115,
					.03,
					.061,
					.046,
					"ffdfa3",
					t,
					0.,
					0.,
					.29,
					.27
				)
		else:
			for i in 7:
				metal(s*.312,.598+.059*i,.106,.022,.046,.017,PALE)
	if not moon:
		# Rampant lion, embroidered into the moving cloth.
		lion(Vector3(0, .959, .113), Vector2(.032, .034))
		for i in 12:
			metal((i-5.5)*.048,.986,.109,.043,.014,.014,BRASS)
	joint("cloth", first, Vector3(0, 1.03, 0))


func wheel(x, y, z, r):
	for j in 12:
		var t = j * TAU / 12.
		metal(x + r * cos(t), y + r * sin(t), z, .085, .041, .046, BRASS, t)
		if j % 2 == 0:
			metal(x + r * .5 * cos(t), y + r * .5 * sin(t), z, r, .024, .032, IRON, t)
	metal(x, y, z, .067, .067, .069, PALE, .785)


func lava_gate():
	masonry(.93,.66,COAL)
	for side in SIDES:
		for j in 6:
			block(.34*side,.21+j*.107,0,.19,.104,.31,IRON if j%2 else COAL)
			metal(.34*side,.24+j*.107,.167,.08,.031,.025,BRASS)
		bar(Vector3(.31*side,.85,0),Vector3(.46*side,1.19,0),.13,.13,COAL,-1.3)
		# Broken bronze chains along the two halves of the gate.
		for i in 3:
			var a = Vector3(side*(.418-.02*i),.84-.127*i,.217)
			for sign_x in SIDES:
				var p = a+Vector3(.039*sign_x,.044,0)
				bar(p,p-Vector3.UP*.102,.023,.028,BRASS)
			for sign_y in SIDES:
				var p = a+Vector3(-.039,.049*sign_y,0)
				bar(p,p+Vector3.RIGHT*.078,.026,.025,STEEL)
	arch(0,.81,0,.343,IRON)
	arch(0,.81,.13,.293,RUBY)
	jewelcut(Vector3(0,1.16,.19),.13,"ff5c13",.88)
	var first = mark()
	for j in 15:
		var x = (j-7)*.034
		var h = .22+.13*sin(1.29*j)+.126*cos(j*3.)
		block(x,.171+h*.5,.035,.084,h,.19,"ff4e16" if j%2 else "ffb62c",.19,0,-.93,.43,.87)
	joint("flame", first, Vector3(0,.17,0))


func nest():
	masonry(.78,.73,IRON)
	for j in 3:
		ring(.265,.196+j*.082,.167,.084,10,BASES,.23,j*.39)
	for j in 3:
		ring(.343+.033*j,.426+j*.057,.082,.061,13,[BARK,OAK,PINE],.19,j*.68)
	for i in 3:
		var angle = i*TAU/3.
		var point = Vector3(.151*cos(angle),.49,.151*sin(angle))
		var start = mark()
		for j in 6:
			var radius = [.05,.09,.103,.095,.071,.041][j]
			ring(radius,j*.043,.079,.048,9,[MARBLE if j != 2 else PALE])
		orient(start,point,Basis(Vector3.BACK,(i-1)*.32))
	var glow = mark()
	for i in 7:
		var a = i*TAU/7.
		jewelcut(Vector3(.31*cos(a),.644+.077*cos(a*3.),.31*sin(a)),.042,PALE,.78)
	joint("orbit",glow,Vector3.UP*.63)


func workshop(cannon, design):
	masonry()
	for i in 4:
		var y = .23 + i * .074
		metal(0, y, 0, .743 - i * .046, .087, .616 - i * .028, IRON if i % 2 else "88513b")
		for s in SIDES:
			for j in range(-2, 3):
				metal(.137 * j, y, s * (.311 - .013 * i), .032, .041, .024, BRASS, .785)
	if cannon:
		ring(.244, .49, .104, .078, 12, [BRASS, IRON], .68)
		var a = mark()
		for s in SIDES:
			metal(0, .613, .156 * s, .324, .274, .113, "914c2c", .19)
			wheel(0, .648, s * .231, .105)
		if design == 102:
			metal(.047,.706,0,.76,.094,.134,OAK)
			for s in SIDES:
				var elbow = Vector3(.122,.71,s*.229)
				var tip = Vector3(-.053,.715,s*.441)
				bar(Vector3(.152,.71,0),elbow,.072,.066,PINE)
				bar(elbow,tip,.05,.054,OAK)
				bar(tip,Vector3(-.27,.71,0),.017,.017,ROPE)
				metal(.167,.71,s*.129,.089,.094,.053,BRASS)
			for s in SIDES:
				for i in 6:
					metal(-.24+.088*i,.779,.052*s,.049,.018,.022,BRASS)
				bar(Vector3(-.039,.73,s*.441),Vector3(.12,.734,s*.227),.014,.024,STEEL)
			var bolt = mark()
			metal(.078,.754,0,.771,.034,.034,STEEL)
			bar(Vector3(.416,.754,0),Vector3(.584,.754,0),.112,.114,PALE,-1.5)
			joint("bolt", bolt, Vector3(.078,.754,0))
		else:
			for z in ([-.107,.107] if design == 108 else [0.]):
				var scale_d = .74 if design == 108 else 1.
				for j in 11:
					var theta=j*TAU/11.
					var d=Vector3(0,cos(theta),sin(theta))*scale_d
					var p=Vector3(-.196,.706,z)+d*.119
					bar(p,p+Vector3(.587,0,0)-d*.035,.031*scale_d,.029*scale_d,"674439" if j%2 else STEEL)
					for x in [-.232,.08,.393]:
						jewelcut(Vector3(x,.706,z)+d*(.144-.039*x),.023,PALE,.09)
				for j in range(-3, 7):
					var d = (.237 - .009 * j + .044 * int(j in [-3, 1, 5]))*scale_d
					metal(j * .079, .706, z, .091, d, d, BRASS if j in [-3, 1, 5] else IRON)
				for i in 10:
					var angle = TAU * i / 10.
					var offset = Vector3(0., cos(angle), sin(angle)) * .111 * scale_d
					var rim = mark()
					metal(.501, .706 + offset.y, z + offset.z, .104, .052 * scale_d, .079 * scale_d, BRASS)
					var pivot = Vector3(.501, .706, z) + offset
					var turn = Basis(Vector3.RIGHT, angle)
					orient(rim, pivot - turn * pivot, turn)
				block(.529, .705, z, .028, .148*scale_d, .141*scale_d, COAL)
				jewelcut(Vector3(.546, .71, z), .082*scale_d, "ff6d18", .86)
		metal(-.17, .797, 0, .051, .139, .058, BRASS)
		metal(-.17, .862, 0, .116, .059, .089, flag)
		joint("turret", a, Vector3(0, .709, 0))
	else:
		for s in SIDES:
			for j in (5 if design == 110 else 8):
				metal(
					s * .181,
					.477 + j * .071,
					-.097,
					.201 if j % 3 else .242,
					.076,
					.222,
					BRASS if j % 3 == 0 else IRON
				)
			for j in 4:
				block(s * .242, .52 + j * .038, .227, .147, .03, .05, "ff8228", 0., 0., 0., .32, .64)
		block(0, .521, .116, .709, .212, .273, BARK)
		block(0, .677, .108, .772, .092, .34, PINE)
		for j in 2:
			var a = mark()
			var pos = Vector3(-.117 + .265 * j, .533 - .112 * j, .337)
			wheel(pos.x, pos.y, pos.z, .157 - j * .056)
			joint("gear" + str(j), a, pos)


func tree(x, z):
	block(x, .422, z, .12, .539, .13, BARK, -x * .32)
	for j in 5:
		block(
			x - .053 * sin(j),
			.566 + .097 * j,
			z,
			.275 - .037 * j,
			.145,
			.271 - .039 * j,
			IVY if j % 2 else LEAF,
			.21,
			0.,
			-.47
		)
		jewelcut(Vector3(x + .065 * cos(j), .577 + .089 * j, z + .093), .035, PALE)


# Dress fixed parts before creating the MultiMesh. Moving details are
# recorded with their own joint in the corresponding construction method.
func fittings(k):
	match k:
		9:
			for s in SIDES:
				for i in 5:
					var p=Vector3(.348,.284+i*.09,s*(.268-.05*i))
					bar(p,p+Vector3(.035,.033,-s*.051),.032,.027,ROPE)
				bar(Vector3(.366,.146,s*.308),Vector3(.315,.87,s*.341),.026,.028,BARK)
				bar(Vector3(.315,.87,s*.341),Vector3(.3,1.037,s*.352),.064,.049,STEEL,-1.41)
				for i in 10:
					var a=i*TAU/10.
					metal(.401,.314+.135*sin(a),.263*s+.135*cos(a),.043,.067,.068,STEEL)
				block(.419,.311,.26*s,.032,.212,.221,flag)
				metal(.448,.315,.26*s,.047,.074,.071,BRASS,.79)
			lamp(Vector3(.279,.457,0),"ff9621")
			for j in 3:
				block(.407+j*.033,.205-j*.03,0,.086,.044,.196,OAK)
		11:
			for s in SIDES:
				lamp(Vector3(s*.348,.533,.272),"ff8a23")
				for j in 4:
					metal(.06*s,.278+.081*j,.266,.028,.026,.025,BRASS)
				for i in 5:
					block(i*.19-.38,.808,s*.116,.142,.014,.116,"edf1eb")
		26:
			arch(0,.365,.335,.218,"894433")
			for i in range(-3,4):
				bar(Vector3(i*.043,.219,.377),Vector3(i*.043,.404-.013*abs(i),.382),.021,.017,IRON)
			for j in 4:
				metal(-.168,.662+j*.088,-.05,.261,.033,.321,BRASS if j%3==0 else BARK)
			for s in SIDES:
				block(s*.318,.358,.332,.064,.389,.074,"9d5331")
				lamp(Vector3(.32*s,.622,.332),"ffc833")
		27,110:
			var h=.918 if k==110 else .81
			for s in SIDES:
				bar(Vector3(.405*s,h-.149,.308),Vector3(0,h+.087,.308),.069,.128,BARK)
				bar(Vector3(.405*s,h-.128,.374),Vector3(0,h+.117,.374),.033,.044,PINE)
				for j in 3:
					jewelcut(Vector3(s*(.09+j*.11),h+.029-j*.064,.386),.031,BRASS,.05)
			lamp(Vector3(-.264,.587,.386),"ffb549")
			if k==110:
				bar(Vector3(.28,1.124,.17),Vector3(.29,1.126,.543),.061,.072,OAK)
				for j in 6:
					metal(.289,1.117-j*.048,.518,.026,.055,.033,BRASS)
				wheel(.289,.756,.503,.099)
			else:
				for j in 13:
					jewelcut(Vector3(.133*sin(j),.48+.064*cos(j*3.),.3+.09*cos(j)),.072,PALE,.29)
		28,29:
			for i in 6:
				var a=i*PI/3.
				var p=Vector3(.245*cos(a),.29,.245*sin(a))
				if k==28:
					bar(p,p+Vector3(.058*cos(a),.653+.093*sin(2*a),.058*sin(a)),.082,.081,"7396e7",-1.52,.44,.22)
					bar(p*.96,p+Vector3(0,.751,0),.023,.024,ICE,-1.49,.29,.52)
				else:
					var start=mark()
					for j in 4:
						var at=Vector3(.191-j*.011,.35+j*.118,0)
						metal(at.x,at.y,0,.062,.046,.046,"ffc746",.782)
						bar(at,at+Vector3(-.013,.081,.052*(-1 if j%2 else 1)),.019,.022,PALE,-.21,.28,.76)
					orient(start,Vector3.ZERO,Basis(Vector3.UP,a))
		44,86:
			for s in SIDES:
				if k==44:
					for j in 3:
						var p=Vector3(.363*s,.691,-.204+.199*j)
						bar(p,p+Vector3(0,.423-.062*abs(j-1),0),.074,.081,MARBLE,-1.53)
						jewelcut(p+Vector3(0,.199,0),.077,PALE)
					for i in 9:
						block(.172*s,.954,.073*(i-4),.335,.029,.061,"876044" if i%2 else "b67e52",-.36*s)
				else:
					for j in 9:
						var p=Vector3(s*.268,.531+j*.079,.205)
						block(p.x,p.y,p.z,.155,.074,.157,BASES[(j+1)%3])
						if j%3==0:block(p.x+.055,p.y,.294,.051,.048,.021,IVY)
					bar(Vector3(.25*s,1.084,.267),Vector3(.23*s,1.38,.273),.101,.092,IRON,-1.2)
				lamp(Vector3(s*.282,.375,.311),PALE if k==44 else "cb9243")
		45,74,142:
			for s in SIDES:
				for i in 7:
					var x=s*(.262-.026*i)
					var y=.24+i*.039
					metal(x,y,.207,.116,.043,.074,BRASS if i%2 else MARBLE,-s*.32)
				if k==142:
					for j in 4:
						block(.422*s,.231+j*.112,0,.134,.107,.652,BASES[j%3])
						block(s*.416,.695,.192*j-.293,.137,.135,.105,MARBLE)
				if k==74:
					bar(Vector3(.35*s,.991,.082),Vector3(.376*s,.491,.108),.019,.024,BRASS)
					jewelcut(Vector3(.376*s,.467,.108),.049,PALE)
		49,102,106,108:
			for s in SIDES:
				for i in 6:
					var x=(i-2.5)*.124
					block(x,.163,.365*s,.102,.064,.077,"454352")
					metal(x,.18,.41*s,.036,.035,.034,BRASS,.78)
				for i in 4:
					var y=.244+.047*i
					block(-.361,y,.27*s,.055,.027,.143,"ff792a" if k!=102 else STEEL,0,0,0,.45,.54)
				if k==106:
					lamp(Vector3(.082,.944,.411*s),"ff8f24")
		51:
			for s in SIDES:
				for j in 3:
					var x=-.224+j*.21
					block(x,.551,.319*s,.146,.222,.027,IRON)
					for i in 3:
						block(x,.484+.068*i,.34*s,.122,.043,.015,"ff9922",0.,0.,0.,.51,.75)
				for j in 4:
					metal(.37*s,.44+j*.071,.167,.076,.067,.08,BRASS if j%3==0 else IRON)
			for j in 3:
				block(-.096+j*.142,.916,-.08,.089,.452,.085,IRON)
				metal(-.096+j*.142,1.134,-.08,.122,.087,.125,BRASS)
		56,126:
			for j in 15:
				var a=j*PI/14.
				var x=.338*cos(a)
				var y=.65+.33*sin(a)
				var ink="bc739d" if k==56 else "ff691f"
				block(x,y,.218,.082,.053,.061,ink,a,0,0,.27,.5)
				jewelcut(Vector3(x,y,.257),.026,PALE,.66)
			for s in SIDES:
				for i in 14:
					if k==56:
						var p=Vector3(.336*s+.105*cos(i*2.4),.878+.076*sin(i*1.7),.075+.122*sin(i))
						block(p.x,p.y,p.z,.151,.098,.111,["833660","d36b89","feacb0"][i%3],i,.07,-.39)
					else:
						var a=Vector3(.298*s,.213+i*.05,.165)
						bar(a,a+Vector3(.057*s,.083,.015),.024,.023,"ff8027",-.42,.33,.77)
		62,63:
			for s in SIDES:
				var last=Vector3(.353*s,.24,.114)
				for i in 8:
					var t=(i+1.)/8.
					var p=Vector3((.37+.079*sin(PI*t)-.092*t)*s,.25+.67*t,.079-.078*t)
					bar(last,p,.111-.086*t,.124-.091*t,"412334",-.17,.56)
					bar(last+Vector3.BACK*.031,p+Vector3.BACK*.029,.022,.027,"f5312a",-.21,.5,.61)
					last=p
			if k==63:
				for i in 23:
					var a=i*.45
					var p=Vector3(.127*cos(a),.39+i*.029,.12*sin(a))
					bar(p,p+Vector3(-.064*sin(a),.035,.056*cos(a)),.028,.029,"ff3346",-.51,.24,.72)
		68,69:
			for i in 16:
				var a=i*PI/8.
				if k==69:
					var p=Vector3(.331*cos(a),.549+.331*sin(a),.212)
					for s in SIDES:
						bar(p,Vector3(.331*cos(a+s*.206),.549+.331*sin(a+s*.206),-.211),.019,.02,ROPE)
					jewelcut(p,.043,PALE,.13)
				else:
					var start=mark()
					bar(Vector3(.176,.267,0),Vector3(.173,.76,0),.051,.05,OAK if i%2 else BARK)
					for y in [.315,.484,.641]:
						block(.207,y,0,.042,.036,.075,"edbd85",.189)
					orient(start,Vector3.ZERO,Basis(Vector3.UP,a))
		72:
			for i in 24:
				var a=i*TAU/24.
				var p=Vector3(.31*cos(a),.631+.318*sin(a),.087)
				jewelcut(p,.037,ICE if i%3 else PALE)
				if i%6==0:metal(p.x,p.y,.064,.067,.126,.036,BRASS,a-PI/2)
			for s in SIDES:
				for i in 7:
					block(.31*s+.071*sin(i),.306+.072*cos(i),.189,.053,.059,.067,"e786ad" if i%2 else "b94972",i)
		80,81:
			for i in 10:
				var a=i*TAU/10.
				var p=Vector3(.315*cos(a),.216,.315*sin(a))
				if k==81 and i%2==0:
					var pillar=mark()
					block(0,.319,0,.096,.669,.101,"464575",0.,0.,-.36)
					block(0,.618,0,.122,.111,.124,"7e7eb7",0.,0.,-.33)
					jewelcut(Vector3(0,.729,0),.066,ICE)
					block(0,.366,.056,.024,.244,.023,AQUA,0,0,0,.25,.71)
					orient(pillar,p,Basis(Vector3.UP,PI*.5-a))
				else:
					bar(p,p+Vector3(.048*cos(a),.235,.048*sin(a)),.056,.052,"799cd4",-1.19,.46)
					jewelcut(p+Vector3.UP*.096,.052,ICE)
		83,118:
			if k==83:
				for i in 8:
					var a=i*PI/4.
					var p=Vector3(.21*cos(a),.435,.21*sin(a))
					bar(p,p+Vector3.UP*.298,.051,.049,"32c48a",-.72,.35,.62)
					jewelcut(p+Vector3.UP*.316,.056,PALE)
			else:
				bar(Vector3(-.32,.968,.19),Vector3(.28,1.063,.29),.046,.06,BARK)
				lamp(Vector3(.227,.929,.29),AQUA)
				for i in 10:
					jewelcut(Vector3(-.31+.039*sin(i),.271+i*.067,.309),.052,IVY,.02)
		166:
			for i in 36:
				var a=i*2.4
				var p=Vector3(.36*cos(a),.403+.115*(i%3)/3.,.36*sin(a))
				bar(p,p+Vector3(-.241*sin(a),.119,.241*cos(a)),.027,.024,OAK if i%2 else BARK,-.79)
			for s in SIDES:
				for j in 7:
					bar(Vector3(.147*s,.53,-.29),Vector3((.142+.044*j)*s,.963-.035*j,-.327),.067,.079,"424366" if j%2 else "65618a",-.91)


func fieldwork(k):
	masonry(.93,.60 if k==105 else .72,"524249")
	if k==173:
		# A second course behind the footing supports the staggered upper bags.
		for i in 4:
			var x = (i - 1.5) * .23
			for j in range(-3, 4):
				block(x,.264+.021*j,-.115,.228-.008*j*j,.036,.261-.008*j*j,"88512e")
			for j in 7:
				block(x-.086+.029*j,.302,-.235,.014,.021,.012,ROPE)
		for row in 3:
			for i in range(4 - row % 2):
				var x = (i - 1.5 + .5 * (row % 2)) * .228
				var bag = mark()
				var tone = ["895634", "c88f5b", "95643a", "c99c64"][(row * 2 + i) % 4]
				# Rounded shoulders, a folded end and a raised cross-stitched seam.
				for j in range(-3, 4):
					block(0, .021 * j, 0, .229 - .008 * j*j, .032, .267 - .009 * j*j, tone)
				for s in SIDES:
					block(0, 0, .132*s, .198, .016, .014, "744628")
					for j in range(-3, 4):
						block(.026*j, 0, .139*s, .008, .026, .008, ROPE, -.31)
				for j in range(-2, 3):
					block(.09 + .006 * cos(j), .052, j*.032, .011, .023, .017, "775130", -.52)
				block(-.102, 0, .084, .034, .081, .058, BARK)
				block(-.106, .044, .092, .052, .047, .061, tone, .32, 0., .76)
				var tilt = Basis(Vector3.UP, .24 * sin(i * 4. + row))
				tilt *= Basis(Vector3.BACK, .09 * sin(i * 2. - row))
				orient(bag, Vector3(x, .269 + .143 * row, .155 - .061 * row), tilt)
		for i in 3:
			var p=Vector3(-.28+.259*i,.608,.003)
			var b=p+Vector3(.153-.089*i,.285,.121)
			bar(p,b,.018,.017,OAK)
			for s in SIDES:
				bar(p.lerp(b,.79),b+Vector3(.036*s,.018,0),.036,.024,flag,-.21)
	else:
		for i in range(-3,4):
			var x=i*.131
			block(x,.443,0,.127,.52,.261,"46506b" if i%2 else "353141")
			metal(x,.717,0,.123,.054,.264,"ad9d8b")
			for s in SIDES:
				metal(x,.447,s*.14,.107,.506,.046,IRON)
				for h in [.261,.623]:
					metal(x,h,.20*s,.064,.064,.036,BRASS,.785)
		for s in SIDES:
			for h in [.261,.623]:
				metal(0,h,s*.169,.947,.081,.043,"302f3c")
			metal(.341*s,.414,.201,.044,.358,.039,STEEL,-.49*s)
		for i in 8:
			metal(0,.454,.23+i*.035,.178 if i%2 else .127,.172 if i%2 else .12,.036,IRON if i%2 else BRASS,.785)
		metal(0,.454,.529,.213,.213,.063,STEEL,.785)
		metal(0,.454,.565,.111,.112,.028,BARK,.785)
	pennant(Vector3(-.335,.83,-.163),.09,.213,flag)
	block(-.335,.496,-.163,.027,.689,.024,OAK)


func switchyard():
	masonry(.87,.926,"493744")
	for i in 9:
		block(0,.219,-.41+i*.1,.762,.057,.079,[BARK,OAK,"734735"][i%3])
	for s in SIDES:
		for j in SIDES:
			var last=Vector3(.091*j,.257,.451)
			for i in 12:
				var t=(i+1.)/12.
				var p=Vector3(.091*j+.245*s*t*t,.257,.451-.89*t)
				bar(last,p,.037,.042,STEEL)
				bar(last+Vector3.UP*.022,p+Vector3.UP*.022,.023,.019,PALE)
				if i%2==0:metal(p.x,.283,p.z,.063,.019,.024,BRASS)
				last=p
	for i in 2:
		var a=mark()
		var c=Vector3(.33,.33+i*.14,.19)
		wheel(c.x,c.y,c.z,.104-i*.033)
		joint("gear"+str(i),a,c)
	block(.32,.407,.126,.172,.36,.135,IRON)
	bar(Vector3(.31,.386,.15),Vector3(.11,.826,.17),.048,.048,BRASS)
	for j in 3:
		block(.111,.791+.042*j,.17,.139-.019*abs(j-1),.054,.12,RUBY)
	for s in SIDES:
		lamp(Vector3(s*.342,.367,-.31),"ff8d25")


func spire(k):
	var fire = k==180
	round_base(.341,BRASS if fire else AQUA)
	for j in 6:
		var r=.271-j*.014
		ring(r,.278+.092*j,.084,.091,10,["393041","574c60",IRON] if fire else ["275e75","b4d6c6","649f9e"],.25,j%2*.31)
	for i in 4:
		var a=mark()
		bar(Vector3(.289,.206,0),Vector3(.199,.824,0),.078,.076,BRASS if fire else MARBLE)
		block(.012,.516,.289,.165,.36,.025,shade if fire else "246277",0.,0.,.26)
		jewelcut(Vector3(0,.538,.316),.069,PALE if fire else ICE)
		orient(a,Vector3.ZERO,Basis(Vector3.UP,i*PI*.5))
	ring(.266,.811,.118,.106,12,[BRASS,IRON])
	ring(.28,.879,.089,.042,12,[PALE])
	if fire:
		for j in 10:
			var a=j*.628
			metal(.28*cos(a),.958,.28*sin(a),.068,.192,.06,IRON,0,0,-.69)
		var flame=mark()
		for i in 21:
			var p=Vector3(.162*cos(i*2.4),.879,.159*sin(i*2.4))
			var tip=p+Vector3(.103*sin(i),.19+.199*abs(sin(i*.72)),.015)
			bar(p,tip,.127,.124,["fc4110","ff8e24",PALE][i%3],-1.46,.1,.81)
			jewelcut(tip+Vector3.UP*(.039+i%3*.043),.024,PALE,.99)
		joint("flame",flame,Vector3(0,.87,0))
	else:
		var moon=mark()
		for j in range(-10,11):
			var a=.235*j
			metal(.175*sin(a),1.106-.176*cos(a),0,.054-.0036*abs(j),.066,.058,PALE,a)
		jewelcut(Vector3(0,1.108,0),.087,AQUA)
		joint("orbit",moon,Vector3(0,1.105,0))


func lamp(p, dye):
	for j in [-1,1]:
		metal(p.x,p.y+j*.101,p.z,.158,.039,.155,BRASS,0,0,-.36*j)
		for s in SIDES:
			metal(p.x+j*.065,p.y,p.z+s*.064,.014,.19,.015,IRON)
	block(p.x,p.y,p.z,.121,.171,.121,dye,0,0,0,.29,.83)
	jewelcut(p+Vector3(0,0,.066),.061,"fff3bd",.9)


func ferry_lantern():
	masonry(.737,.692,"32334a")
	for s in SIDES:
		for j in SIDES:
			post(s*.214,j*.207,.19,.916,"593744")
			lamp(Vector3(s*.331,.712,j*.302),"7cc5ff")
		for j in 8:
			block(0,.198+j*.051,.326*s,.481,.03,.043,BRASS if j%3==0 else "684954")
	for i in 4:
		var start=mark()
		for j in range(-4,5):
			var x=j*.098
			bar(Vector3(x,.885+.007*j*j,.414),Vector3(x*.06,1.207,0),.111,.052,"394675" if j%2 else "474a8f",-.63)
			metal(x,.883+.007*j*j,.414,.109,.034,.046,PALE)
		orient(start,Vector3.ZERO,Basis(Vector3.UP,i*PI*.5))
	jewelcut(Vector3(0,1.224,0),.095,PALE)
	var orb=mark()
	for j in 5:
		ring(.114+.021*sin(j),.559+.057*j,.09,.071,8,["538aff",ICE],.39)
	for j in 24:
		var a=j*.262
		jewelcut(Vector3(.339*cos(a),.57+.18*sin(2*a),.339*sin(a)),.025+.017*(j%2),ICE)
	joint("orbit",orb,Vector3(0,.64,0))


func grove():
	masonry(.965, .584, "685441")
	for s in SIDES:
		tree(s * .366, -.167)
		for j in 4:
			block(s * .31, .224 + .093 * j, .027, .134, .104, .166, MARBLE)
			metal(s * .298, .228 + .093 * j, .121, .112, .022, .033, BRASS)
			block(s * (.284 + .025 * j), .338 + .096 * j, .14, .063, .161, .044, LEAF, s * .548, 0., -.67)
	arch(0, .556, .064, .31, "8a9982")
	jewelcut(Vector3(0, .899, .156), .116, IVY)
	var a = mark()
	for j in 10:
		var t = j * TAU / 10.
		block(.175 * cos(t), .533 + .193 * sin(t), .067, .119, .037, .064, AQUA, t + 1.41, 0., -.31, .31, .57)
	joint("halo", a, Vector3(0, .533, .067))


func blood(cup):
	round_base(.389, RUBY)
	if cup:
		for i in 4:
			metal(0, .307 + i * .076, 0, .279 - .036 * i, .094, .262 - .033 * i, BRASS if i % 2 else COAL, .0)
			yaw(i * .18)
		for i in 3:
			ring(
				.168 + i * .043,
				.604 + .061 * i,
				.084,
				.081,
				10,
				[BRASS if i == 2 else "722739"],
				.64,
				.0,
				.22
			)
		for s in SIDES:
			for j in 6:
				var a = PI * j / 5.
				metal(s * (.239 + .121 * sin(a)), .618 + .109 * cos(a), 0, .065, .082, .069, BRASS, -s * a)
	else:
		ring(.312, .317, .09, .119, 14, [COAL, IRON, RUBY], .32)
		for j in 4:
			var a = .785 + PI * .5 * j
			bar(
				Vector3(.311 * cos(a), .339, .311 * sin(a)),
				Vector3(.436 * cos(a), .608, .436 * sin(a)),
				.103,
				.101,
				COAL,
				-.61
			)
	var h = .731 if cup else .326
	var a = mark()
	for i in 9:
		var t = i * TAU / 9.
		block(.119 * cos(t), h, .119 * sin(t), .23, .055, .214, RUBY, 0., 0., 0., .391, .29)
		yaw(-t)
		jewelcut(Vector3(.149 * cos(t), h + .104 + .144 * sin(4 * t), .149 * sin(t)), .046, "ff5652", .68)
	if cup:
		block(0, .921, 0, .119, .233, .126, RUBY, .17, 0., -.77, .41, .58)
	else:
		for s in SIDES:
			for j in 9:
				var phase = j*.39 + (PI if s<0 else 0.)
				var end = phase + .39
				var start = Vector3(.114*cos(phase),.346+j*.061,.114*sin(phase))
				var stop = Vector3(.114*cos(end),.407+j*.061,.114*sin(end))
				bar(start,stop,.046-j*.003,.04,RUBY,-.1,.21,.56)
		for i in 18:
			var t = i * .433
			block(
				.176 * cos(t),
				.362 + .017 * i,
				.176 * sin(t),
				.053,
				.058,
				.088,
				"e42f34",
				0.,
				0.,
				0.,
				.23,
				.54
			)
			yaw(-t)
	joint("orbit", a, Vector3(0, h, 0))


func idol():
	round_base(.319, PINE)
	for j in 9:
		block(0, .266 + j * .081, 0, .317 - .009 * j, .094, .271, OAK if j % 3 else "246e60")
		for s in SIDES:
			metal(s * .109, .271 + j * .081, .143, .032, .033, .024, BRASS, .74)
	for s in SIDES:
		block(s * .127, .714, .145, .203, .071, .093, COAL, -s * .31)
		jewelcut(Vector3(.103 * s, .661, .173), .056, "ff9325")
		bar(Vector3(.141 * s, .377, .148), Vector3(.241 * s, .609, .164), .071, .064, ROPE, -.76)
		var horn = Vector3(.33*s,.879,.088)
		bar(Vector3(.117*s,.806,.033),horn,.139,.134,ROPE,-.21)
		bar(horn,Vector3(.365*s,1.11,.133),.106,.108,MARBLE,-.9)
		block(.072*s,.617,.185,.134,.093,.112,ROPE,.14*s)
		bar(Vector3(.078*s,.59,.216),Vector3(.093*s,.514,.244),.053,.049,MARBLE,-.86)
		for i in 3:
			block(.164 * s, .821 + .061 * i, 0, .085, .163, .093, RUBY, .44 * s)
	first_badge(.167, .482)
	var a = mark()
	for s in SIDES:
		for i in 7:
			block(
				s * (.181 + .037 * i),
				.812 - .042 * i,
				0,
				.051,
				.218 - .018 * i,
				.044,
				LEAF if i % 2 else IVY,
				-.56 * s
			)
	joint("cloth", a, Vector3(0, .78, 0))


func war_drum():
	masonry(.846, .639, OAK)
	for s in SIDES:
		post(.329 * s, 0, .119, .717)
		bar(Vector3(.308 * s, .138, -.244), Vector3(.31 * s, .563, 0), .054, .057, IRON)
		bar(Vector3(.231 * s, .68, -.091), Vector3(.409 * s, .959, -.093), .102, .105, ROPE, -.86)
	for i in 14:
		var a = i * TAU / 14.
		var x = .278 * cos(a)
		var y = .549 + .278 * sin(a)
		block(x, y, 0, .114, .13, .41, "ad3126" if i % 2 else BARK, a)
		for s in SIDES:
			metal(x, y, .204 * s, .086, .149, .054, BRASS, a)
			metal(x, y, .24 * s, .047, .042, .023, PALE, a)
		block(x * .56, .549 + (y - .549) * .56, 0, .301, .097, .413, MARBLE, a)
	# The saved courier's arrow runs along the upper rim.
	bar(Vector3(-.327,.896,0),Vector3(.325,.896,0),.027,.027,BARK)
	for s in SIDES:
		bar(Vector3(.226,.896+s*.045,0),Vector3(.356,.896,0),.029,.041,STEEL)
		bar(Vector3(-.311,.896+s*.043,0),Vector3(-.197,.896,0),.023,.031,RUBY)
	var frame = mark()
	jewelcut(Vector3(0, .55, .202), .174, flag)
	jewelcut(Vector3(0, .55, .25), .102, PALE)
	for s in SIDES:
		bar(Vector3(.264 * s, .237, .359), Vector3(.125 * s, .534, .325), .042, .043, OAK)
		jewelcut(Vector3(.125 * s, .531, .325), .079, IRON)
	joint("drum", frame, Vector3(0, .218, .379))


func mirror():
	round_base(.358, "bb7178")
	for s in SIDES:
		post(.311 * s, 0, .182, .754)
		jewelcut(Vector3(.308 * s, .642, .067), .082, BRASS)
		for j in 4:
			block(s * (.274 + .03 * j), .758 + .044 * j, 0, .047, .125, .083, "dd6481", .34 * s)
	var first = mark()
	for j in 16:
		var a = j * TAU / 16.
		metal(.285 * cos(a), .628 + .287 * sin(a), 0, .052, .116, .086, PALE if j % 4 else BRASS, a)
		block(
			.139 * cos(a),
			.628 + .139 * sin(a),
			0,
			.252,
			.098,
			.057,
			["4599cd", "7ccef0", "76ced7"][int(j / 3) % 3],
			a,
			0.,
			0.,
			.73,
			.19
		)
		if j % 4 == 0:
			jewelcut(Vector3(.284 * cos(a), .628 + .285 * sin(a), .051), .041, "ff6688")
	for i in range(-4, 5):
		metal(
			.046 + .123 * cos(.432 * i),
			.628 + .139 * sin(.432 * i),
			.047,
			.042,
			.077,
			.019,
			"ffffd1",
			.43 * i
		)
	joint("mirror", first, Vector3(0, .63, 0))


func dragonhead():
	round_base(.351, STEEL)
	for j in 6:
		var t = j / 5.
		metal(
			0,
			.306 + .085 * j,
			0,
			.474 - .17 * t,
			.102,
			.431 - .136 * t,
			IRON if j % 2 else "478cbe",
			0.,
			0.,
			-.17
		)
		yaw(.31 * j)
		for s in SIDES:
			block(
				.169 - .049 * j,
				.362 + .069 * j,
				s * .196,
				.103,
				.198,
				.103,
				ICE if j % 2 else flag,
				.59,
				0.,
				-.61,
				.42
			)
	ring(.214, .801, .103, .089, 10, [BRASS], .78)
	var a = mark()
	block(0, .991, 0, .466, .281, .356, "4778bb", 0., -.23)
	block(.244, 1.016, 0, .296, .111, .265, "7edcfb", -.06, -.19)
	block(.222, .893, 0, .319, .075, .233, STEEL, .086)
	block(.311, .966, 0, .166, .056, .19, ICE, 0., 0., 0., .59, .9)
	for s in SIDES:
		block(.142, 1.054, .169 * s, .114, .055, .058, COAL)
		jewelcut(Vector3(.176, 1.054, .201 * s), .046, ICE)
		metal(.12, 1.093, .177 * s, .204, .044, .06, BRASS, -.29)
		var bend = Vector3(-.24,1.179,s*.132)
		bar(Vector3(-.048,1.092,s*.116),bend,.098,.089,PALE,-.24,.65)
		bar(bend,Vector3(-.372,1.329,s*.169),.081,.067,BRASS,-.88,.57)
		bar(Vector3(.291,.97,s*.103),Vector3(.267,.916,s*.127),.047,.032,MARBLE,-.86)
		for j in 4:
			block(-.094 - .061 * j, 1.026 - .048 * j, s * .179, .162, .074, .055, "a1eefe", .22, .6)
			block(.181 + .052 * j, .971, .109 * s, .029, .056, .024, ROPE, .12, 0., .75)
	for s in SIDES:
		for row in 3:
			for j in 6:
				var x=.09-j*.051
				metal(x,1.118-row*.073,.187*s,.069,.061,.035,["414977","4b6699","6986b3"][(row+j)%3],-.37)
		for i in 5:
			var x=.16+i*.046
			bar(Vector3(x,.986,.123*s),Vector3(x-.012,.927,.132*s),.026,.026,MARBLE,-1.49)
		bar(Vector3(.144,1.118,.13*s),Vector3(.365,1.077,.102*s),.027,.031,PALE,-.44)
		jewelcut(Vector3(.324,1.067,.083*s),.042,COAL,.02)
	joint("turret", a, Vector3(0, .933, 0))


func glacier():
	round_base(.424, "7abff2")
	ring(.285, .288, .092, .087, 12, [ICE, "387cbc"], .56)
	crystal_cluster("4a90da", .307, .277, 12)
	ring(.168, .311, .157, .124, 10, [flag, PALE])
	var a = mark()
	for i in 6:
		var t = i * PI / 3.
		bar(Vector3(0, .593, 0), Vector3(.233 * cos(t), .593, .233 * sin(t)), .043, .046, ICE, -.16, .41, .47)
		jewelcut(Vector3(.23 * cos(t), .598, .23 * sin(t)), .051, "d3fcff")
	block(0, .644, 0, .168, .316, .183, ICE, .0, 0., -.57, .36, .64)
	jewelcut(Vector3(0, .812, 0), .105, PALE)
	joint("orbit", a, Vector3(0, .611, 0))


func soul_lamp():
	round_base(.297, AQUA)
	ring(.216, .361, .101, .16, 10, [IRON, BRASS], .71)
	for j in 6:
		var a = TAU * j / 6.
		post(.23 * cos(a), .23 * sin(a), .39, .846, IRON)
		metal(.227 * cos(a), .741, .227 * sin(a), .071, .048, .074, BRASS)
	for j in 4:
		ring(.263 - .056 * j, .849 + .052 * j, .125, .068, 9, [IRON, BRASS, IRON], .54)
	jewelcut(Vector3(0, 1.089, 0), .115, PALE)
	var start = mark()
	for j in 6:
		block(
			.039 * sin(j),
			.452 + .041 * j,
			.023 * cos(j),
			.174 - .021 * j,
			.126,
			.157 - .013 * j,
			"49edbc" if j % 2 else "a9ffea",
			.33 * sin(j),
			.12,
			-.26,
			.27,
			.69
		)
		jewelcut(Vector3(.166 * sin(j), .589 + .096 * cos(j * .74), .174 * cos(j)), .026, AQUA)
	joint("flame", start, Vector3(0, .41, 0))


func belfry():
	masonry(.793, .74, COAL)
	for i in 3:
		for j in range(-1, 2):
			for s in SIDES:
				block(.217 * j, .227 + .079 * i, .219 * s, .213, .088, .127, BASES[(j + i + 3) % 3])
		for s in SIDES:
			block(.307 * s, .208 + .079 * i, 0, .128, .092, .527, IRON)
	for s in SIDES:
		for q in SIDES:
			post(s * .269, q * .2, .421, .947, BARK)
			bar(Vector3(s * .254, .724, .201 * q), Vector3(.103 * s, .934, .201 * q), .057, .074, BRASS)
	peaked(.946, .842, .679, "504271")
	metal(0, .889, 0, .51, .046, .051, BRASS)
	var a = mark()
	for j in 5:
		var r = .155 - .014 * j
		ring(r, .554 + .056 * j, .061, .067, 10, [PALE if not j else BRASS], .86)
	block(0, .719, 0, .158, .366, .142, BRASS)
	jewelcut(Vector3(0, .51, 0), .069, COAL)
	joint("bell", a, Vector3(0, .887, 0))


func tripwire():
	for s in SIDES:
		var x = .319*s
		for i in 6:
			var a=i*TAU/6.
			block(x+.053*cos(a),.128,.053*sin(a),.071,.242,.06,OAK if i%2 else BARK)
			yaw(-a)
		for y in [.036,.163,.214]:
			metal(x,y,0,.149,.024,.14,IRON)
			metal(x,y,.069,.036,.037,.033,BRASS,.785)
		metal(x,.28,0,.157,.102,.151,STEEL,0,0,-1.36)
		for j in 3:
			block(x,.081+.023*j,0,.176,.022,.163,ROPE if j%2 else PINE)
	var first=mark()
	for strand in SIDES:
		var p=Vector3(-.32,.105,0)
		for i in 36:
			var t=(i+1.)/36.
			var q=Vector3(-.32+.64*t,.106-.023*sin(PI*t)+strand*.011*cos(51*t),strand*.011*sin(51*t))
			bar(p,q.lerp(p,-.17),.024,.022,ROPE if strand>0 else OAK)
			p=q
	for i in 3:
		metal((i-1)*.12,.082,0,.04,.062,.052,BRASS,.28)
		block((i-1)*.12,.054,0,.05,.061,.021,flag)
	joint("rope",first,Vector3.ZERO)


func vines():
	for j in 36:
		var a=j*TAU/36.
		var p=Vector3(.218*cos(a),.072,.218*sin(a))
		var d=Vector3(-sin(a),0,cos(a))
		bar(p,p+d*.069,.018,.022,"128d5e",0,.19,.35)
		if j%3==0:
			bar(p,p+Vector3(.14*cos(a),.176,.14*sin(a)),.042,.073,"58bc45",-1.35)
	ring(.309, .037, .068, .073, 16, ["376838", IVY, LEAF])
	ring(.249, .046, .043, .049, 14, [AQUA, flag], .62)
	# The luminescent leaf seal under the brambles stays flat as the jaws rise.
	bar(Vector3(0, .084, .22), Vector3(0, .084, -.208), .023, .023, "85ffe4", 0, .3, .95)
	for s in SIDES:
		for j in 3:
			var p = Vector3(0, .082, .16 - j * .105)
			var d = Vector3((.18 - .023 * j) * s, 0, -.128)
			bar(p, p + d * .49, .042, .042, "14e088", .96, .3, .78)
			bar(p + d * .48, p + d, .038, .038, "68ffc5", -1.48, .3, .92)
			jewelcut(p + d, .026, "9bffdb")
	for s in SIDES:
		var start = mark()
		for j in 17:
			var t = j * .206 + s * PI * .5
			var pos = Vector3(.318 * cos(t), .073 + j * .008, .318 * sin(t))
			block(pos.x, pos.y, pos.z, .061, .055, .096, LEAF if j % 2 else IVY, .0)
			yaw(-t)
			if j % 2 == 0:
				var tip = pos + Vector3(.094 * cos(t), .076, .094 * sin(t))
				bar(pos, tip, .067, .063, "9ede49" if j % 4 else "d2f365", -.87)
				jewelcut(tip, .022, "d5fe75")
		joint("jaw" + str(s), start, Vector3.ZERO)


static func bind(mesh, u, plant):
	var time = smoothstep(.0, .77, u)
	if mesh.get_meta("parts").has("rope"):
		var lift = sin(PI*time) * (.046 if plant else .39)
		pose(mesh,"rope",Transform3D(Basis(Vector3.BACK,lift*.7),Vector3.UP*lift))
		return
	for s in SIDES:
		var angle = s * ((1. - time) * .61 if plant else time * 2.8)
		var width = (.18 + .82 * time) if plant else 1. - .52 * time
		var rise = (.31 + .69 * time) if plant else 1. + time * 3.47
		pose(
			mesh,
			"jaw" + str(s),
			Transform3D(
				Basis(Vector3.UP, angle).scaled_local(Vector3(width, rise, width)),
				Vector3.UP * (0. if plant else time * .041)
			)
		)


static func cycle(mesh, time, strength = 0.):
	var rig = mesh.get_meta("parts")
	var k = mesh.get_meta("kind")
	var wave = sin(time)
	if rig.has("cloth"):
		var angle = .086 * wave + strength * .239
		pose(mesh, "cloth", around(rig.cloth[0], Basis(Vector3.RIGHT, angle)))
	if rig.has("gear0"):
		for i in 2:
			var name = "gear" + str(i)
			pose(
				mesh,
				name,
				around(rig[name][0], Basis(Vector3.BACK, (time * .56 + strength * .22) * (-1.5 if i else 1.)))
			)
	if rig.has("wagon"):
		pose(mesh, "wagon", Transform3D(Basis.IDENTITY, Vector3.BACK * (.038 * wave + .047 * strength)))
	if rig.has("orbit"):
		var rate = .48 if k != 29 else 1.31
		pose(
			mesh,
			"orbit",
			around(
				rig.orbit[0],
				Basis(Vector3.UP, rate * time + strength * .81),
				Vector3.UP * (.048 * wave + .091 * strength)
			)
		)
	if rig.has("halo"):
		pose(mesh, "halo", around(rig.halo[0], Basis(Vector3.BACK, time * .73 + strength * .83)))
	if rig.has("mirror"):
		pose(mesh, "mirror", around(rig.mirror[0], Basis(Vector3.UP, .23 * wave + strength * .42)))
	if rig.has("bell"):
		pose(mesh, "bell", around(rig.bell[0], Basis(Vector3.BACK, .14 * wave + strength * .66)))
	if rig.has("drum"):
		pose(mesh, "drum", around(rig.drum[0], Basis(Vector3.RIGHT, -.14 * (wave + 1.) - .294 * strength)))
	if rig.has("flame"):
		var y = 1. + .136 * sin(time * 2.2) + strength * .41
		pose(mesh, "flame", around(rig.flame[0], Basis.from_scale(Vector3(1., y, 1.))))
	if rig.has("turret"):
		aim(mesh, mesh.get_meta("bearing", 0.), 0.)


static func aim(mesh, angle, recoil, loaded=1.):
	var rig = mesh.get_meta("parts")
	var turn = Basis(Vector3.UP, angle)
	var swivel = around(rig.turret[0], turn * Basis(Vector3.BACK, .102 * recoil), turn * Vector3.LEFT * recoil * .079)
	pose(mesh, "turret", swivel)
	if loaded<1. and rig.has("bolt"):
		var reload_pose = around(rig.bolt[0],Basis.from_scale(Vector3.ONE*maxf(.001,loaded)))
		pose(mesh,"bolt",swivel*reload_pose)


static func muzzle(mesh, angle):
	var pivot = mesh.get_meta("parts").turret[0]
	var card = mesh.get_meta("card_id", mesh.get_meta("kind"))
	var tip = MUZZLES[preload("res://src/world/expansion_art.gd").body(card)]
	if card == 102: tip = Vector3(.56,.754,0.)
	if card == 108: tip.z = mesh.get_meta("last_barrel", .107)
	return mesh.to_global(pivot + Basis(Vector3.UP, angle) * (tip - pivot))
