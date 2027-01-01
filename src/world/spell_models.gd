extends "res://src/world/voxel_parts.gd"

# Geometry shared by the hand preview and the cast. The illustrated face points
# toward +Z. Projectiles are authored along +X before their display tilt.
const Cards = preload("res://data/cards.gd")
const GOLD = "ee9c25"
const SUN = "ffdf71"
const WHITE = "fff9e0"
const NIGHT = "211833"
const STEEL = "74738b"
const SKY = "59eaff"
const ICE = "c3faff"
const BLUE = "2369e4"
const LEAF = "94f93b"
const SIDES = [-1, 1]


func _init(artist):
	model = artist


func create(k):
	var tilt = 0.
	match k:
		Cards.CRYSTAL:
			hoop(Vector3.ZERO,.36,.36,.033,[GOLD,SUN],.77)
			jewelcut(Vector3.ZERO,.37,GOLD,.68)
			jewelcut(Vector3(0,.02,.06),.31,SUN,.88)
			for i in 8:
				var a = i*PI/4.
				jewelcut(Vector3(cos(a),sin(a),0)*.42,.056,WHITE)
		15:
			bomb()
			tilt = -.41
		16:
			lance()
			tilt = .52
		21:
			sprout()
		22:
			portal()
			tilt = -.12
		23:
			horn()
		24:
			comet()
			tilt = -2.53
		41, 43:
			aegis(k == 43)
		48:
			plating()
		52:
			salvo()
		53:
			eagle()
		57:
			arrow()
			tilt = .54
		59, 64:
			scroll(k == 64)
			tilt = -.24 if k == 59 else .19
		65:
			fist()
			tilt = .28
		70:
			banner()
			tilt = -.32
		71:
			moon_fox()
		75:
			mirror()
		77:
			glacier()
		79:
			wing()
		85:
			whisper()
		88:
			requiem()
		100:
			for side in SIDES:
				var end = Vector3(.23,.26+side*.09,0)
				bar(Vector3(-.35,-.31,0),end,.025,.023,"a56535")
				bar(end,Vector3(.33,.29,0),.046,.052,"713621")
			hoop(Vector3(-.38,-.34,0),.076,.079,.019,[SUN,GOLD])
			jewelcut(Vector3(.217,.26,.06),.159,STEEL,.11)
			for j in 3:
				spike(Vector3(.188,.23,0),Vector3(.04-j*.08,.4-j*.07,0),.021,SUN)
		101:
			bomb()
			for i in 6:
				jewelcut(Vector3(cos(i*PI/3),sin(i*PI/3),0)*.4,.085,SUN)
		103:
			for i in 8:
				var p = Vector3(.37*cos(i*2.39),.26*sin(i*2.39)-.051,-.07)
				var size = .059 + .026*(i%3)
				spike(p,p+Vector3(.12,.23,0),size*.55,SUN)
				block(p.x,p.y,p.z,size,size*1.29,size,"be8451",i*.43,.33,-.4)
			for i in 5:
				block(-.074+.06*sin(i),-.071+.055*cos(i),.047,.216,.193,.178,
					["805036","c18851","d5a76b","78503a","9e603b"][i],i*.88,.34,-.37)
			for side in SIDES:
				spike(Vector3(-.2,-.33,0),Vector3(side*.35,-.27,.06),.06,WHITE)
		119:
			for i in 3:
				var p = Vector3((i-1)*.26,.22 if i == 1 else .044,.04)
				hoop(Vector3(p.x,-.25+.041*i,0),.195,.096,.023,[SKY,BLUE],.6)
				spike(p,p+Vector3(.09,-.33,0),.118,SKY)
				hoop(p,.095,.109,.036,[SKY,ICE])
				block(p.x,p.y,.024,.158,.165,.088,NIGHT,.13)
				for side in SIDES:
					jewelcut(p+Vector3(side*.035,.02,.085),.034,WHITE,.71)
		131:
			scroll(false)
			jewelcut(Vector3(0,0,.12),.16,"ff3a2b")
		144:
			banner(true)
			hoop(Vector3.ZERO,.44,.44,.038,[GOLD,SUN])
		154:
			for i in 3:
				spike(Vector3(-.27,-.3,.03),Vector3(.14*i,.43-i*.08,0),.08,SKY)
		156:
			hoop(Vector3.ZERO,.36,.37,.023,[SKY,WHITE])
			for side in SIDES:
				var a = Vector3(side*.301,-.31,.062)
				var b = Vector3(side*-.362,.331,.062)
				bar(a.lerp(b,.19),b,.083,.041,STEEL,-.71,.84)
				bar(a.lerp(b,.57),b,.048,.046,WHITE,-1.32)
				bar(a.lerp(b,.16),a.lerp(b,.29),.118,.075,GOLD)
				bar(a,a.lerp(b,.18),.046,.049,"813c21")
				jewelcut(a,.057,SUN)
			glint(Vector3(.012,.051,.13),.11,WHITE)
		170:
			for side in SIDES:
				spike(Vector3(-.35*side,.1*side,0),Vector3(.35*side,.1*side,0),.12,SKY if side==1 else GOLD)
			hoop(Vector3.ZERO,.44,.33,.032,[STEEL,WHITE])
		172,198:
			hoop(Vector3.ZERO,.3,.3,.097,[WHITE,GOLD] if k==172 else [LEAF,STEEL])
			for side in SIDES:
				bar(Vector3(-.2,-.2*side,0),Vector3(.2,.2*side,0),.09,.06,WHITE if k==172 else LEAF)
			glint(Vector3(.17,.18,.05),.1,SUN)
		176:
			bar(Vector3(0,-.47,0),Vector3(0,.11,0),.08,.08,"905427")
			hoop(Vector3(0,.11,0),.13,.05,.032,[STEEL,GOLD])
			for i in 6:
				jewelcut(Vector3(sin(i)*.06,.12+i*.05,0),.16-i*.019,SUN if i%2 else GOLD)
			tilt=-.28
		182:
			plating()
			spike(Vector3(-.36,.37,.17),Vector3(.18,-.31,.17),.107,GOLD)
		186:
			aegis(true)
			for side in SIDES:glint(Vector3(.34*side,.16,.12),.1,SUN)
		189:
			hoop(Vector3.ZERO,.33,.33,.082,["af342b","fb613f"])
			for i in 6:
				bar(Vector3.ZERO,Vector3(.34*cos(i*PI/3),.34*sin(i*PI/3),0),.052,.042,STEEL)
			jewelcut(Vector3.ZERO,.104,GOLD)
		191:
			arrow()
			hoop(Vector3.ZERO,.28,.23,.024,[WHITE,SKY])
			tilt=.94
		196:
			fist()
			hoop(Vector3.ZERO,.4,.37,.032,["ff3422",GOLD])
		202:
			moon_fox()
			glint(Vector3(.28,-.21,.14),.11,ICE)
		204:
			wing()
			hoop(Vector3.ZERO,.44,.32,.025,[WHITE,ICE])
			tilt=.46
		207:
			spike(Vector3(0,-.41,0),Vector3(0,.35,0),.114,STEEL)
			hoop(Vector3(0,-.35,0),.16,.075,.04,[GOLD,STEEL])
			glint(Vector3(0,.34,0),.11,SKY)
			tilt=-2.51
		208:
			bar(Vector3(0,-.45,0),Vector3(0,.38,0),.041,.041,GOLD)
			for i in 16:
				var p=Vector3(.44*cos(i*PI/8),.056,.18*sin(i*PI/8))
				bar(p,Vector3(0,.35,0),.124,.075,SUN if i%2 else GOLD)
			glint(Vector3(-.13,-.13,.08),.11,SKY)
			tilt=-.39
		_:
			push_error("Missing spell sculpture %s" % k)
			return null
	orient(0, Vector3.ZERO, Basis(Vector3.BACK, tilt))
	var prop = model.make_device()
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.set_meta("tilt", tilt)
	return prop


func hoop(center, rx, ry, width, colors, light = .4, count = 20):
	for i in count:
		var a = TAU * (i + .5) / count
		var p = Vector3(rx * cos(a), ry * sin(a), 0)
		var tangent = Vector3(-rx * sin(a), ry * cos(a), 0) * tan(PI / count) * 1.06
		bar(center + p - tangent, center + p + tangent, width, width, colors[i % colors.size()], 0, .67, light)


# Stepped octagonal lathe around the local Y axis, including front and rear facets.
func collar(y, radius, height, ink, flare = 0., light = 0.):
	for j in 4:
		block(0, y, 0, radius * 1.86, height, radius * .78, ink, 0, 0, flare, .83, light)
		yaw(j * PI / 4.)


func glint(p, radius, color, rays = 4):
	for i in rays:
		var a = i * TAU / rays
		var r = radius * (.62 if i % 2 else 1.)
		bar(p, p + Vector3(cos(a), sin(a), 0) * r, radius * .18, .034, color, -1.5, .4, .86)


func bomb():
	collar(-.343, .156, .068, NIGHT, .84)
	collar(-.26, .252, .117, "353043", .44)
	collar(-.135, .309, .146, "1d1826", .11)
	collar(-.008, .316, .132, "454259", -.09)
	collar(.105, .262, .116, "363345", -.46)
	collar(.172, .16, .065, "625663", -.58)
	collar(-.078, .331, .116, "858196")
	for y in [-.14, -.016]:
		collar(y, .334, .022, "ddd3c8")
	for j in 8:
		var first = mark()
		metal(.314, -.08, 0, .026, .053, .054, NIGHT)
		metal(.329, -.076, 0, .021, .034, .038, "d6b795")
		orient(first, Vector3.ZERO, Basis(Vector3.UP, TAU * j / 8))
	collar(.217, .118, .092, NIGHT)
	collar(.259, .132, .042, "c37934")
	var cord = Vector3(0, .265, 0)
	for i in 9:
		var a = (i + 1) * .19
		var p = Vector3(.17 * (1. - cos(a)), .26 + .184 * sin(a), 0)
		bar(cord, p, .046, .053, "452018" if i % 2 else "905030")
		cord = p
	jewelcut(cord, .128, "ff3904", .92)
	glint(cord + Vector3.BACK * .079, .204, "ffbd19", 10)
	jewelcut(cord + Vector3.BACK * .084, .066, WHITE, 1.)


func spike(a, b, width, color = SKY):
	var v = (b - a).normalized()
	var across = Vector3(-v.y, v.x, 0) * width * .32
	var face = Vector3.BACK * width * .24
	bar(a, b, width, width * .84, BLUE, -1.45, .89, .43)
	bar(a + face, b + face * .2, width * .65, width * .55, color, -1.52, .94, .74)
	bar(a + face + across, b + face * .3, width * .22, width * .42, ICE, -1.52, .76, .92)


func lance():
	spike(Vector3(-.4, 0, 0), Vector3(.59, 0, 0), .143)
	for s in SIDES:
		for i in 3:
			var p = Vector3(-.36 + .178 * i, .085 * s, .035)
			spike(p + Vector3(-.13, .066 * s, 0), p + Vector3(.204, -.04 * s, 0), .066)
			jewelcut(p + Vector3(-.14, s * .134, -.066), .053 - .009 * i, ICE, .83)
	spike(Vector3(-.38, 0, .046), Vector3(-.59, 0, .046), .071)


func sprout():
	var last = Vector3(0, -.35, 0)
	for i in 17:
		var p = Vector3(-.064 * sin(i * .32), -.35 + i * .043, 0)
		if i > 0:
			bar(last, p, .045, .044, "90de22", 0, 0, .49)
		last = p
	for i in 5:
		var side = 1 if i % 2 else -1
		var p = Vector3(-.055 * cos(i * 1.24), -.17 + i * .107, 0)
		var d = Vector3(side * (.33 - .046 * i), .148, 0)
		var green = ["2bbd50", "69cc15", "69eb23", LEAF, "dfef23"][i]
		bar(p, p + d * .49, .1, .058, green, 1.47, 0, .37)
		bar(p + d * .47, p + d, .098, .056, green, -1.52, 0, .37)
		bar(p + Vector3.BACK * .04, p + d, .028, .022, "f5ff83", -1.43, 0, .75)
	hoop(Vector3(0, -.347, 0), .343, .084, .024, [LEAF, WHITE], .86)
	for s in SIDES:
		glint(Vector3(s * .295, .184 * s + .114, .072), .101, WHITE)


func portal():
	hoop(Vector3.ZERO, .327, .444, .112, ["192bb9", "353cfa", "3659f9"])
	hoop(Vector3(0, 0, .06), .315, .43, .054, [SKY, "618aff", "a3ffff"], .89, 32)
	hoop(Vector3(0, 0, .02), .25, .363, .032, ["8054fb", "7abfff"], .86)
	for i in 12:
		var t = TAU * i / 12
		var p = Vector3(.354 * cos(t), .476 * sin(t), -.01)
		bar(p, p + Vector3(-.151 * sin(t), .174 * cos(t), -.03), .063, .06, BLUE, -1.48, .72, .78)
		jewelcut(p + Vector3.BACK * .06, .043 if i % 3 else .069, ICE, .98)


func horn():
	var p = Vector3(-.435, -.07, 0)
	for i in 15:
		var a = (i + 1.) * .089
		var q = Vector3(-.435 + .753 * sin(a), -.07 + .635 * (1. - cos(a)), .072 * a * a)
		var start = mark()
		var r = .049 + .146 * pow((i + 1.) / 15., 2.4)
		collar(0, r, .08, "ba5f13" if i % 4 == 0 else GOLD, .11)
		if i in [0, 4, 9, 13, 14]:
			collar(.017, r + .021, .029, SUN)
		if i == 14:
			collar(.042, r * .79, .018, "733013")
			collar(.056, r * .53, .015, "401922")
		if i in [6, 8, 10, 12]:
			jewelcut(Vector3(0, 0, r * .96), .054, SUN)
		orient(start, (p + q) * .5, Basis(Quaternion(Vector3.UP, (q - p).normalized())))
		p = q
	for s in SIDES:
		var end = Vector3(-.374 + .045 * s, -.418, 0)
		bar(Vector3(-.364, -.094, 0), end, .049, .04, "b01131", 1.03)
	metal(-.366, -.223, 0, .092, .046, .09, SUN)
	for i in 11:
		jewelcut(Vector3(-.21 + .045 * i, -.116 - .106 * sin(.39 * i), 0), .041, "cf6a18")


func comet():
	var start = mark()
	for i in range(-3, 4):
		collar(i * .054, .206 * sqrt(1. - pow(i / 3.7, 2.)), .063, "44202a" if i % 2 else "8a3d25", -.19 * i)
	orient(start, Vector3(.204, 0, 0), Basis(Vector3.BACK, -.8))
	hoop(Vector3(.204, 0, .061), .217, .217, .046, ["ff740b", SUN], .93)
	for i in 12:
		var a = i * TAU / 12
		var p = Vector3(.18, .173 * cos(a), .173 * sin(a))
		bar(p, p + Vector3(-.54 - .12 * sin(3.2 * i), .06 * cos(a), 0), .105, .083,
			["ff4209", "ff9906", "ffdf27"][i % 3], -1.5, .4, .91)
	for i in 6:
		jewelcut(Vector3(.08 + .103 * (i % 3), .092 * sin(i * 1.49), .17), .05, "ff5c00", .87)


func aegis(holy):
	for s in SIDES:
		var start = mark()
		metal(s * .17, .092, 0, .333, .435, .116, GOLD, -.078 * s)
		metal(s * .17, .092, .052, .288, .405, .078, "ffa912" if holy else "21389c", -.078 * s)
		for j in 6:
			var h = .325 - .047 * j
			var x = (.028 + .052 * j) * s
			metal(x, -.117 - h * .5, 0, .061, h, .105, GOLD)
			metal(x, -.089 - h * .5, .045, .055, h, .083, "ffd966" if holy else "1d358a")
		bar(Vector3(0, .386, .022), Vector3(.351 * s, .258, .022), .064, .159, SUN, 0, .8)
		bar(Vector3(0, -.441, .01), Vector3(.347 * s, -.129, .01), .052, .155, SUN, 0, .8)
		bar(Vector3(0, .296, 0), Vector3(s * .31, .246, 0), .109, .107, GOLD, -.48, .76)
		orient(start, Vector3(.012 * s, 0, 0), Basis(Vector3.UP, .28 * s))
	metal(0, -.013, .078, .052, .815, .072, SUN)
	glint(Vector3(0, .059, .132), .299, WHITE if holy else SUN, 4 if holy else 8)
	jewelcut(Vector3(0, .059, .152), .089, WHITE)
	if holy:
		for i in 7:
			var a = i * PI / 6.
			bar(Vector3.ZERO, Vector3(cos(a), sin(a), -.31) * .533, .067, .043, SUN, -1.45, .8, .88)


func plating():
	for j in 3:
		var y = -.33 + .14 * j
		metal(0, y, 0, .716 - j * .035, .171, .154, "1b2547", 0, 0, -.04)
		metal(0, y + .019, .061, .706 - j * .035, .129, .082, "376bae" if j % 2 else "4884bb")
		for s in SIDES:
			jewelcut(Vector3(s * (.278 - .02 * j), y, .109), .061, "ee8327", .07)
	var start = mark()
	block(.213, 0, 0, .62, .071, .084, "823d1a")
	for i in 4:
		metal(.281 + i * .046, 0, 0, .02, .091, .093, GOLD)
	metal(0, 0, 0, .211, .34, .217, STEEL)
	for s in SIDES:
		metal(0, .157 * s, 0, .235, .068, .241, "b5c7de")
	jewelcut(Vector3(0, 0, .114), .091, SUN)
	orient(start, Vector3(-.096, .22, .071), Basis(Vector3.BACK, -.38))
	glint(Vector3(-.147, .013, .141), .152, "ffb80f", 10)


func salvo():
	for i in range(-1, 2):
		var start = mark()
		collar(-.113, .121, .328, "284366")
		for y in [-.241, -.068, .036]:
			collar(y, .133, .041, GOLD)
		collar(.086, .092, .07, NIGHT)
		collar(.11, .113, .048, SUN)
		glint(Vector3(0, .174, .007), .128, SUN, 8)
		bar(Vector3(0, .15, 0), Vector3(0, .59, 0), .066, .071, "ffca19", -1.45, .8, .94)
		bar(Vector3(0, .15, .042), Vector3(0, .593, .022), .032, .034, WHITE, -1.48, .8, 1.)
		orient(start, Vector3(-.17 - .076 * i, -.131 + .217 * i, 0),
			Basis(Vector3.BACK, -.986) * Basis(Vector3.RIGHT, .3))


func eagle():
	# Layered tawny feathers, curved bill and the green sight in the eagle's iris.
	for i in 9:
		var p = Vector3(.079, .165 - i * .052, -.045)
		var q = Vector3(-.482 + .018 * i, .416 - i * .102, 0)
		bar(p, q, .144, .195, ["a75316", "e58b24", "ffe179", "fff2be"][int(i / 3.)], -1.36, .2)
	metal(.028, .104, .018, .498, .364, .249, GOLD, -.25, .14, -.29)
	bar(Vector3(.024, -.012, .024), Vector3(.404, -.071, .03), .127, .24, "ffb11f", -.46)
	bar(Vector3(.344, -.068, .024), Vector3(.46, -.214, .023), .096, .154, "372737", -1.23)
	bar(Vector3(.038, -.04, .17), Vector3(.396, -.092, .159), .026, .036, NIGHT)
	hoop(Vector3(.069, .121, .15), .142, .14, .052, [NIGHT], .0)
	jewelcut(Vector3(.069, .121, .127), .201, "2cb419")
	jewelcut(Vector3(.069, .121, .222), .091, "113823", 0)
	for i in 4:
		var v = Vector3(cos(i * PI / 2.), sin(i * PI / 2.), 0)
		var c = Vector3(.069, .121, .285)
		bar(c + .037 * v, c + .147 * v, .016, .015, LEAF, 0., 0., 1.)
	bar(Vector3(.236, .18, .21), Vector3(-.316, .39, .19), .074, .158, SUN, -.87, .4)


func arrow():
	metal(-.05, 0, 0, .943, .044, .044, GOLD)
	block(-.05, .025, .013, .883, .017, .032, ICE, 0, 0, 0, .44, 1.)
	spike(Vector3(.297, 0, 0), Vector3(.6, 0, 0), .082)
	for s in SIDES:
		spike(Vector3(.409, s * .019, 0), Vector3(.212, s * .126, 0), .057)
		for i in 4:
			var x = -.207 - .061 * i
			spike(Vector3(x, 0, 0), Vector3(x - .162, .129 * s, 0), .052, "3888ff")
	jewelcut(Vector3(.309, 0, .054), .057, WHITE, .98)
	glint(Vector3(.501, 0, .046), .105, ICE)


func scroll(dusk):
	var base = "2c1d37" if dusk else "ffce77"
	var flame = "52ff8f" if dusk else "ff5205"
	for i in range(-3, 4):
		var y = i * .092
		block(0, y, .014 * i * i, .515, .106, .042, base, 0., 0., .022)
		block(-.031, y, .024 + .014 * i * i, .346 - .037 * (i % 3), .018, .019,
			"685243" if dusk else "ac5322")
		var root = Vector3(.251 * (-1 if i % 2 else 1), y, .014 * i * i)
		var tip = root + Vector3(.084 * sin(i * 4.2), .18, .02)
		bar(root, tip, .094, .067, flame, -1.49, .1, .87)
		bar(root + Vector3.BACK * .029, root.lerp(tip, .66), .048, .045, LEAF if dusk else SUN, -1.47, 0, .92)
	for s in SIDES:
		var start = mark()
		collar(0, .066, .601, NIGHT if dusk else "e49a33")
		for sign0 in SIDES:
			collar(sign0 * .283, .076, .059, GOLD)
			collar(sign0 * .319, .042, .021, NIGHT)
		orient(start, Vector3(0, .337 * s, .138), Basis(Vector3.BACK, PI * .5))
	if dusk:
		hoop(Vector3(0, 0, .076), .121, .119, .028, [flame], .94)
		glint(Vector3(0, 0, .075), .215, flame, 8)
	else:
		for s in SIDES:
			bar(Vector3.ZERO, Vector3(.099 * s, -.251, .091), .064, .023, "ae081b", .48)
		hoop(Vector3(0, 0, .094), .115, .115, .057, ["ad0921", "e4191a"], .04, 12)
		jewelcut(Vector3(0, 0, .063), .163, "cf1024", .05)
		glint(Vector3(0, 0, .15), .082, SUN)


func fist():
	block(0, .118, 0, .436, .369, .246, "538419", 0, .03, .25)
	for i in 4:
		var x = -.201 + i * .133
		var off = -.049 * absf(i - 1.68)
		block(x, .271 + off, 0, .137, .242, .228, "85a519", .075)
		block(x, .23 + off, .119, .12, .158, .124, "a1c62e", 0, .03, .08)
		block(x, .187 + off, .184, .082, .066, .023, "d6c691", 0, 0, .24)
	block(.111, .086, .183, .151, .281, .151, "86a521", 1.04)
	collar(-.21, .232, .316, "432639", .04)
	for y in [-.341, -.096]:
		collar(y, .272, .075, STEEL)
		collar(y + .028, .274, .021, GOLD)
	for s in SIDES:
		bar(Vector3(s * .207, -.111, 0), Vector3(.401 * s, -.003, 0), .088, .096, WHITE, -1.52)
		jewelcut(Vector3(s * .153, -.201, .165), .066, GOLD, .14)
	block(0, -.214, .219, .143, .143, .058, "dc1c19", PI / 4.)
	jewelcut(Vector3(0, -.214, .259), .061, SUN)


func banner(royal = false):
	metal(.172, 0, 0, .054, .911, .057, "6e4125")
	metal(.172, .411, 0, .073, .152, .06, SUN, 0, 0, -1.45)
	for i in 10:
		var t = i / 9.
		var x = .147 - .627 * t
		var y = .131 + .068 * sin(t * TAU)
		var z = .064 * cos(t * TAU)
		block(x, y, z, .086, .402 - .094 * t, .048, ("174391" if royal else "d51a22") if i in range(2, 8) else ("102d72" if royal else "9b0c24"), 0, -.24)
		block(x, y + .178 - .047 * t, z, .084, .024, .064, GOLD if royal else "ff8332")
		if i > 6:
			bar(Vector3(x, y, z), Vector3(x - .068, y - .211 - .137 * (i % 2), z), .073, .036, BLUE if royal else "c8231c", -1.39)
	for s in SIDES:
		bar(Vector3(-.044, .014, .104), Vector3(-.061 + s * .103, .272, .104), .045, .035, SUN, -.76)
		bar(Vector3(.165, -.393, 0), Vector3(.14 + s * .274, -.128, .043), .087, .086, "a65b27", -.87)
	metal(.171, -.288, 0, .086, .078, .079, GOLD)


func moon_fox():
	# Stretched mid-stride over the reflection of its blue spirit.
	for i in 2:
		var first = mark()
		var coat = "f0edff" if i == 0 else "74bdff"
		var chest = WHITE if i == 0 else SKY
		bar(Vector3(-.221, .04, 0), Vector3(.18, .048, 0), .174, .194, coat, .16, 0, .34)
		for s in SIDES:
			var p = Vector3(s * .157, .033, s * .038)
			bar(p, p + Vector3(s * .235, -.193, 0), .075, .093, coat, -1.18)
			bar(p, p + Vector3(s * .167, -.234, -.081 * s), .065, .079, chest, -1.32)
			bar(Vector3(-.17, .044, 0), Vector3(-.43, .12 + .061 * s, 0), .093, .129, coat, .84)
			bar(Vector3(-.416, .12 + .061 * s, 0), Vector3(-.636, .143 + .119 * s, 0), .098, .124, chest, -1.5)
			bar(Vector3(.204, .081, s * .057), Vector3(.132, .275, s * .111), .074, .09, coat, -1.49)
		for j in 5:
			var x = -.192 + .062 * j
			bar(Vector3(x, .102, .091), Vector3(x - .127, .074, .107), .05, .049, ICE, -1.43, 0., .81)
		bar(Vector3(.168, .115, .056), Vector3(.138, -.068, .088), .115, .105, chest, -.73, 0., .62)
		bar(Vector3(.164, .128, .079), Vector3(.063, .212, .092), .047, .068, chest, -1.48, 0., .66)
		block(.227, .055, 0, .201, .154, .205, coat, -.25, -.16, -.26, .2, .55)
		bar(Vector3(.264, .056, 0), Vector3(.43, -.022, 0), .083, .106, chest, -1.53)
		block(.263, .076, .098, .076, .042, .029, "181547", -.56)
		jewelcut(Vector3(.281, .069, .122), .025, SKY)
		orient(first, Vector3(.059, -.083 + .289 * i, -.126 * i),
			Basis(Vector3.BACK, .045 - .127 * i).scaled_local(Vector3.ONE * (1. - i * .34)))
	hoop(Vector3(0, -.318, 0), .407, .058, .024, [SKY, ICE])


func mirror():
	for s in SIDES:
		bar(Vector3(.173 * s, .128, 0), Vector3(.251 * s, .409, 0), .108, .118, "ed7822", -1.52)
		bar(Vector3(.173 * s, .128, .052), Vector3(.237 * s, .345, .042), .064, .052, NIGHT, -1.5)
		bar(Vector3(.25 * s, .036, 0), Vector3(0, -.205, 0), .155, .145, WHITE, -.68)
		block(.097 * s, .021, .111, .119, .044, .032, NIGHT, s * .59)
		jewelcut(Vector3(.096 * s, .019, .129), .033, SKY)
	metal(0, .062, .012, .314, .317, .168, "ea6116", 0, 0, .69)
	metal(0, -.101, .077, .141, .21, .113, "cf4817", 0, 0, 1.3)
	jewelcut(Vector3(0, -.182, .137), .07, NIGHT, 0.)
	for i in 9:
		var a = i * TAU / 9.
		var p = Vector3(.381 * cos(a), .382 * sin(a), -.068)
		var v = Vector3(-sin(a + .7), cos(a + .7), 0)
		bar(p - v * .127, p + v * .129, .105, .049, SUN, -1.52, .88)
		bar(p - v * .101 + Vector3.BACK * .029, p + v * .071 + Vector3.BACK * .029,
			.081, .041, "24d8d5" if i % 2 else "148793", -1.55, .99, .41)
		glint(p + v * .131, .067, WHITE)


func glacier():
	for i in range(-3, 4):
		var p = Vector3(i * .127, -.339, -.057 * (i % 2))
		var top = p + Vector3(.125 + i * .028, .873 - .134 * abs(i) - .114 * abs(i % 2), 0)
		spike(p, top, .148, "43deed")
		spike(p + Vector3(-.032, -.053, .14), p + Vector3(.08, .227 + .096 * cos(i * 2.), .148), .099, ICE)
		jewelcut(top + Vector3(-.134, .007, .071), .039, ICE, .93)


func wing():
	# Scalloped silver flight membranes between the dragon's finger bones.
	var elbow = Vector3(.032, .328, -.03)
	var tips = [
		Vector3(-.49, .277, 0), Vector3(-.49, .078, .021), Vector3(-.39, -.098, 0),
		Vector3(-.238, -.231, .031), Vector3(-.056, -.28, 0), Vector3(.117, -.212, 0)
	]
	for j in 6:
		var tip = tips[j]
		if j > 0:
			for i in 5:
				var p = tips[j - 1].lerp(tip, (i + .5) / 5.)
				p = p.lerp(elbow, .18 * sin(i * PI / 4.))
				bar(elbow, p, .038, .041, ["839ad6", "c5d2ff", "96abe4", "8b9ed8", "6377b1"][i], 1.35, .54)
		bar(elbow, tip + Vector3.BACK * .052, .052, .054, ICE, -1.39, .73)
	bar(elbow, Vector3(-.241, .419, 0), .082, .094, "cfe0ff", -.31, .79)
	bar(Vector3(-.232, .417, 0), tips[0], .059, .073, WHITE, -1.49, .78)
	bar(elbow, Vector3(.215, -.124, 0), .076, .128, "97addd", -.27, .45)
	var last = Vector3(.081, -.295, .047)
	for j in 8:
		var p = Vector3(.294 - .218 * exp(-.57 * j), -.281 + .063 * j, .084)
		bar(last, p, .126 - .009 * j, .091, "b7cdef", -.04, .43)
		bar(p, p + Vector3(-.127, .063, -.015), .052, .047, "90aff4", -1.47, .73)
		last = p
	bar(last, last + Vector3(.201, -.031, 0), .108, .122, ICE, -.81, .68)
	bar(last + Vector3(.017, -.053, 0), last + Vector3(.174, -.122, 0), .043, .098, "8ca1ca", -.54)
	bar(last, last + Vector3(-.148, .151, 0), .051, .067, WHITE, -1.4)
	block(.343, .176, .142, .068, .031, .029, "263371", -.42)
	for i in 17:
		var a = i * .394
		var p = Vector3(.401 * cos(a), -.097 - i * .017 + .078 * sin(a), .241 * sin(a))
		var v = Vector3(-.088 * sin(a), -.01 + .019 * cos(a), .057 * cos(a))
		bar(p - v, p + v, .032, .037, ICE, -.91, .1, .78)


func whisper():
	for i in 6:
		var root = Vector3(-.086, .25 - .056 * i, -.103)
		for j in 8:
			var p = Vector3(-.056 + j * .069, .207 - .106 * i + .079 * sin(i + j * .71), -.111)
			bar(root, p, .077 - .007 * j, .065, ["147c97", "41d3dc", "7ceced"][i % 3], -.54, 0., .46)
			root = p
	var first = mark()
	collar(.253, .154, .089, "32abb6", -.83, .48)
	collar(.146, .219, .139, "3797ab", -.11, .39)
	collar(.034, .212, .103, "54bec5", .07, .44)
	collar(-.077, .165, .129, "6bdad6", .55, .39)
	orient(first, Vector3(-.092, 0, 0), Basis(Vector3.BACK, -.138))
	bar(Vector3(-.224, -.162, .051), Vector3(-.024, -.049, .064), .093, .14, "59c6c5", .44, 0, .45)
	bar(Vector3(-.258, .117, .081), Vector3(-.35, -.016, .081), .047, .07, "a3fff4", -.73, 0, .67)
	bar(Vector3(-.35, -.016, .081), Vector3(-.25, -.026, .099), .029, .048, "87ebdf")
	bar(Vector3(-.252, .081, .124), Vector3(-.121, .127, .22), .043, .039, "153956", -.99)
	bar(Vector3(-.25, .078, .142), Vector3(-.163, .106, .217), .023, .029, WHITE, -.65, .2, .96)
	bar(Vector3(-.258, .142, .131), Vector3(-.096, .178, .208), .034, .052, "218597", -1.16)
	block(-.26, -.075, .098, .091, .018, .053, "233959", -.05)
	block(-.26, -.095, .098, .061, .019, .046, "caffe9", -.07)
	for i in 4:
		var p = Vector3(-.212 + i * .045, .243 + .02 * i, .089)
		bar(p, p + Vector3(.256, .088, .093), .063, .067, "81fff2", -.57, 0, .61)
		bar(p + Vector3(.241, .086, .093), p + Vector3(.548, .075, -.023), .037, .05, "3fded6", -1.49, 0, .66)
	for i in 3:
		hoop(Vector3(-.358 - i * .068, -.112, 0), .017, .062 + i * .057, .014, [SKY], .7, 10)


func requiem():
	metal(0, .224, 0, .237, .254, .212, "52418c", 0, 0, -.21)
	metal(0, .18, .078, .196, .076, .104, NIGHT)
	block(0, .181, .141, .153, .024, .026, "e7ceff", 0, 0, 0, .71, 1.)
	metal(0, .142, .151, .037, .141, .053, "c59afc", 0, 0, .53)
	metal(0, -.07, 0, .451, .328, .241, "6347bb", 0, 0, .62)
	for s in SIDES:
		metal(s * .271, .039, .023, .236, .174, .26, "a793e9", -.32 * s)
		metal(s * .257, .087, .028, .177, .142, .254, "574399", -.32 * s)
		bar(Vector3(.272 * s, .021, .025), Vector3(.41 * s, -.369, 0), .157, .143, "733ade", -1.38)
		bar(Vector3(.085 * s, .318, 0), Vector3(.127 * s, .457, 0), .043, .054, "ceacff", -1.46)
		bar(Vector3(.265 * s, -.039, .12), Vector3(0, -.116, .172), .096, .137, "ae9afb")
		jewelcut(Vector3(.197 * s, -.27, .082), .071, "c378ff")
	metal(0, -.095, .221, .284, .046, .056, WHITE)
	bar(Vector3(0, -.098, .225), Vector3(0, -.514, .225), .087, .079, "eadbff", -1.48, .85, .9)
	jewelcut(Vector3(0, .003, .218), .083, "e5a0ff", .84)


# All physical fragments from one impact share a single draw call. Save the
# original transforms so a long render frame cannot stretch the scatter.
func fragments(k):
	for i in 16:
		if k == 16:
			block(0, 0, 0, .067, .191 + .046 * (i % 4), .084, [SKY, ICE, BLUE][i % 3],
				0, 0, -1.54, .86, .61)
		else:
			metal(0, 0, 0, .096 + .036 * (i % 3), .093, .075 + .018 * (i % 4),
				["392333", "a47556" if k == 24 else STEEL, "ff660c"][i % 3], 0, .3, -.41)
	return model.make_device()
