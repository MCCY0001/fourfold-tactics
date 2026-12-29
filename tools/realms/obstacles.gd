extends "res://tools/realms/architect.gd"
## Cell-local sculpts, baked independently of terrain. XZ is the footprint,
## a positive Z faces the player. No badges, team colours or activity rings.
const SAND = Color("ba8555")
const ASHEN = Color("ded2b0")
const TUSK = Color("f2deae")
const PITCH = Color("312339")
const IRON = Color("485369")
const BRASS = Color("cd8740")
const TAR = Color("302933")
const ROPE = Color("daaa69")
const PALE = Color("bfd1cb")
const CAP = Color("485c71")
const HOT = Color("d68249")

# Keep the UV frame attached to the model. Where a permanent obstacle
# covers the centre cell the same device can be engraved into its surface.
var inscribe = 0


func vertex(p: Vector3, n: Vector3, dye: Color, kind: int, uv: Vector2, weight = 0.):
	if inscribe == 1 and n.z > .93:
		uv = Vector2(p.x, .385 - p.y) * 192.
		weight = 1.
	elif inscribe == 6 and n.y * .707 + n.z * .707 > .19:
		uv = Vector2(p.x, .7071 * (p.z - p.y) + .178) * 294.
		weight = 1.
	super.vertex(p, n, dye, kind, uv, weight)


func sculpt(id, variant):
	match id:
		1:
			if variant == 0:
				serac(variant)
			else:
				frozen_scale(variant)
		2:
			if variant == 2:
				iron_cleat()
			else:
				shackle(variant)
		3:
			if variant == 1:
				mooring(variant)
			else:
				anchor(variant)
		4:
			if variant == 0:
				wheel()
			elif variant == 1:
				barricade(variant)
			else:
				shields()
		5:
			if variant == 0:
				axle(variant)
			else:
				coupling(variant)
		6:
			if variant == 1:
				ribs()
			else:
				horns(variant)
		7:
			waystone(variant)
	var mesh = finish()
	mesh.resource_name = (
		["", "Serac", "Shackle", "Mooring", "Barricade", "Axle", "Horns", "Waystone"][id] + str(variant)
	)
	return mesh


func ice_tooth(p, width, height, lean):
	var root = []
	var ridge = []
	var tip = p + lean + UP * height
	for i in 5:
		var a = (i + .35) * TAU / 5.
		var v = radial(a) * width * (1. + vary(.132))
		root.append(p + v)
		ridge.append(p + v * .88 + lean * .74 + UP * height * (.665 + vary(.119)))
	for i in 5:
		var j = (i + 1) % 5
		var glass = [Color("55badc"), Color("8fe2ed"), Color("3e8abf"), Color("3171ae"), Color("95d5f1")][i]
		quad(root[i], ridge[i], ridge[j], root[j], glass, GLACIER)
		triangle(ridge[i], tip, ridge[j], Color("c3eff8") if i % 2 == 0 else Color("88cfe8"), GLACIER)


func serac(v):
	# Blue ice breaks into plates with compressed white snow at its foot.
	ledge(-UP * .023, Vector3(.329, 0, .242), .14, Color("6bb6d5"), GLACIER, 8)
	ice_tooth(Vector3(-.039, .038, .041), .171, .513 + .023 * v, Vector3(-.067 + .061 * v, 0, .063))
	for side in [-1, 1]:
		ice_tooth(Vector3(side * .165, .028, .012), .108, .28 + vary(.089), Vector3(side * .144, 0, -.043))
		ice_tooth(Vector3(side * .166, .033, .104), .081, .155 + vary(.041), Vector3(side * .052, 0, .052))
	for k in range(6):
		var q = radial(k * 1.047) * Vector3(.26, 0, .219)
		ledge(q - UP * .013, Vector3(.104, 0, .078), .091 + vary(.033), Color("e5f4f7"), SNOW, 6)


func shackle(v):
	# A severed oval through the old gate's iron shoe. Both cut ends are visible.
	var dark = Color("56354a")
	var rim = Color("bb6652")
	slab(UP * .081, .526, .092, .351, dark, .022, .134, LAVA)
	for side in [-1, 1]:
		var foot = Vector3(.188 * side, .114, .006)
		block(foot, Vector3(.123, .172, .297), rim, .017, COPPER)
		disc(foot + Z * .155, Z, .039, .024, BRASS, METAL, 7)
	var p = Vector3(0, .309, .017)
	var axis = Vector3(.15 * (v - 1), .27 + .513 * v, 1.).normalized()
	var start = 2.16 + v * .97
	hoop(p, axis, .203, .064, dark, METAL, 19, 7, 1.13, start, 4.934)
	hoop(p + axis * .045, axis, .203, .024, rim, COPPER, 19, 5, 1.13, start, 4.934)
	var x = (X - axis * axis.dot(X)).normalized()
	var y = axis.cross(x)
	for a in [start, start + 4.934]:
		var center = p + .203 * (x * cos(a) + y * 1.13 * sin(a))
		var normal = (-x * sin(a) + y * 1.13 * cos(a)).normalized()
		disc(center, normal, .063, .017, HOT, COPPER, 7)
	for s in [-1, 1]:
		hoop(
			Vector3(.262 * s, .084, .106 * s),
			Vector3(.32, 1., -.41 * s),
			.102,
			.034,
			IRON,
			METAL,
			11,
			5,
			.758
		)


func mooring(v):
	# Tides stagger the tops of the three fenders. A wet rope ties them together.
	var wood = Color("734936")
	for k in 3:
		var p = radial(k * TAU / 3. + v * .34) * .125
		var h = [.448, .306, .373][k]
		column(p - UP * .024, .123, h + .024, wood, WOOD, 8, .904)
		column(p + UP * h, .109, .013, SAND, WOOD, 8, .964)
		column(p + UP * (h - .076), .13, .057, Color("47666d"), METAL, 8)
		column(p + UP * (h - .036), .131, .013, BRASS, COPPER, 8)
	for i in 3:
		hoop(UP * (.081 + .044 * i), Vector3(.062, -1., -.084), .239, .026, ROPE, HIDE, 13, 5)
	for i in 2:
		hoop(Vector3(.191, .036 + i * .046, .143), UP, .116, .026, SAND, HIDE, 12, 5, .795)
	curve(
		[Vector3(-.181, .146, .172), Vector3(.016, .106, .274), Vector3(.193, .07, .227)],
		.026,
		ROPE,
		HIDE,
		5,
		2
	)
	var brace = Vector3(-.299, 0, .046)
	timber(brace - Z * .189, brace + Z * .19, .097, .074, wood)
	timber(brace - Z * .122 + UP * .032, brace + UP * .191, .076, .066, SAND)


func barricade(v):
	# Army roadblock: two trestles and a broad plank with iron end strapping.
	var timber_dye = Color("895332")
	var beam = Color("b57642")
	for s in [-1, 1]:
		var q = X * s * .227
		for j in [-1, 1]:
			var a = q + Z * j * .221
			var b = q - Z * j * .179 + UP * (.432 + vary(.026))
			timber(a, b, .119, .095, timber_dye)
			timber(b.lerp(a, .236), b.lerp(a, .112), .13, .107, IRON, METAL)
		rivet(q + UP * .248 + X * .063 * s, .043, X * s, BRASS)
	timber(Vector3(-.358, .182, .114), Vector3(.358, .182, .114), .092, .179, beam)
	timber(Vector3(-.347, .303, -.034), Vector3(.347, .303, -.034), .096, .093, timber_dye)
	for s in [-1, 1]:
		var p = Vector3(.274 * s, .185, .155)
		block(p, Vector3(.057, .196, .031), IRON, .007, METAL)
		disc(p + Z * .022, Z, .021, .021, BRASS, METAL, 7)
	var plate = Vector3(.031 * (v - 1), .183, .179)
	block(plate, Vector3(.14, .14, .037), Color("324861"), .014, METAL, Basis(Z, .785))
	for s in [-1, 1]:
		timber(
			plate + Vector3(0, .045, .023), plate + Vector3(.045 * s, -.022, .023), .012, .018, GOLD, METAL
		)


func axle(v):
	# The casting still holds one wheel, a cracked tooth and a shaft collar.
	var p = Vector3(-.059, .182, .007)
	var n = Vector3(-.233 + v * .224, .619, 1.).normalized()
	var x = (X - n * n.dot(X)).normalized()
	var y = n.cross(x)
	hoop(p, n, .202, .053, BRASS, COPPER, 20, 7)
	hoop(p + n * .042, n, .168, .018, IRON, METAL, 18, 5)
	for i in 12:
		var a = (i + v * .24) * TAU / 12.
		var d = x * cos(a) + y * sin(a)
		if i != 10 - v:
			timber(p + d * .202, p + d * .294, .091, .086, BRASS, COPPER)
		if i % 2 == 0:
			timber(p, p + d * .186, .045, .046, IRON, METAL)
	disc(p, n, .096, .243, IRON, METAL, 10)
	disc(p + n * .136, n, .071, .033, GOLD, COPPER, 6)
	disc(p + n * .159, n, .042, .021, TAR, METAL, 6)
	var mount = Vector3(.228, .018, .039)
	column(mount, .127, .213, IRON, METAL, 8)
	for j in [0, 1]:
		column(mount + UP * (.031 + .153 * j), .146, .044, BRASS, COPPER)
	column(mount + UP * .223, .083, .023, TAR, METAL, 8)
	block(Vector3(.122, .051, .188), Vector3(.115, .11, .127), BRASS, .016, COPPER, Basis(UP, .34))


func horns(v):
	# Weathered beast bone and a pair of broken tusks. Dark cavities keep the
	# profile readable against the canyon's similarly warm floor.
	var p = Vector3(0, .154, -.011)
	var turn0 = .211 * (v - 1)
	frame = Transform3D(Basis(UP, turn0), O)
	inscribe = 6
	ledge(p - UP * .117, Vector3(.185, 0, .148), .268, ASHEN, STONE, 8, UP * .018, .105)
	sweep(
		[p + UP * .091, p + Z * .095 + UP * .063, p + Z * .215 - UP * .056, p + Z * .252 - UP * .078],
		[.126, .111, .082, .062],
		TUSK,
		STONE,
		7,
		2
	)
	inscribe = 0
	for s in [-1, 1]:
		var root = p + X * s * .122 + UP * .093
		var elbow = root + X * s * .167 + UP * .076
		var height = (.332 if s < 0 else .274) if not v else (.091 if s < 0 else .213)
		var tip = root + X * s * (.187 if s > 0 else .154) + UP * (height + vary(.047)) - Z * .026
		sweep(
			[root, elbow - X * s * .038, elbow, tip],
			[.087, .073, .056, .007 if v != s + 1 else .041],
			TUSK,
			STONE,
			7,
			3
		)
		rod(root + X * s * .051, root + X * s * .103 + UP * .038, .093, .083, SAND, HIDE, 7)
		var eye = p + Vector3(s * .123, .071, .118)
		var normal = Vector3(.49 * s, .58, .74).normalized()
		disc(eye, normal, .052, .027, Color("513229"), HIDE, 7)
		disc(p + Vector3(.032 * s, -.038, .237), Vector3(0, .82, .572), .024, .019, BEAM, WOOD, 6)
		var joint = Vector3(.141 * s, .025, .221)
		var tail = joint + Vector3(.178 * s, .019, -.249)
		rod(joint, tail, .031, .034, ASHEN, STONE, 6)
		for j in [joint, tail]:
			disc(j, UP, .055, .069, ASHEN, STONE, 6)
	frame = Transform3D.IDENTITY


func waystone(v):
	# A low carved post in the garden. One warm slit on each face, deep eaves
	# and an unlit finial distinguish these from the game's paired mirror VFX.
	var foot = Color("50636c")
	var rim = Color("829a9a")
	var porcelain = Color("d5dfcf")
	var bronze = Color("966b43")
	turn(O, [[.273, -.015], [.269, .052], [.22, .105], [.178, .106]], foot, STONE, 8, PI / 8.)
	turn(O, [[.177, .087], [.137, .169], [.142, .233], [.196, .279]], PALE, STONE, 8, PI / 8.)
	column(UP * .254, .204, .043, rim, STONE, 8)
	if v == 2:
		# Lotus bud, carved in concentric bands from a single block.
		turn(
			UP * .26, [[.163, 0], [.137, .118], [.198, .139], [.205, .171], [.112, .19]], porcelain, STONE, 8
		)
		for i in 8:
			var d = radial(i * PI / 4.)
			sweep(
				[UP * .422 + d * .046, UP * .496 + d * .112, UP * .554 + d * .157],
				[.051, .064, .006],
				PALE,
				STONE,
				6,
				2
			)
		turn(UP * .457, [[.083, 0], [.123, .07], [.08, .145], [.015, .197]], rim, STONE, 8)
		return
	var angle = PI * .25 if v == 0 else .0
	var q = UP * .372
	block(q, Vector3(.244, .199, .244), Color("ffd08a"), .011, LAMP, Basis(UP, angle))
	for i in 4:
		var d = radial(i * PI / 2. - angle + .7854)
		timber(q + d * .168 - UP * .104, q + d * .168 + UP * .114, .041, .042, bronze, METAL)
	if v == 0:
		turn(UP * .469, [[.232, -.014], [.24, .028], [.175, .062], [.085, .119]], CAP, TILE, 8, PI / 8.)
		turn(UP * .472, [[.244, -.002], [.248, .012], [.234, .017]], rim, METAL, 8, PI / 8.)
		turn(UP * .579, [[.083, 0], [.066, .041], [.014, .077]], porcelain, STONE, 8)
	else:
		turn(UP * .478, [[.294, -.02], [.299, .027], [.203, .049], [.09, .106]], rim, STONE, 4, PI * .25)
		turn(UP * .578, [[.083, 0], [.056, .041], [.019, .079]], CAP, STONE, 6)


func frozen_scale(v):
	var col = Color("73c0db")
	ledge(-UP * .028, Vector3(.294, 0, .221), .156, col, GLACIER, 8)
	if v == 1:
		ice_tooth(Vector3(-.079, .033, .06), .197, .616, Vector3(.136, 0, .058))
		ice_tooth(Vector3(-.216, .041, .062), .098, .216, Vector3(-.072, 0, .054))
		ledge(Vector3(.162, .098, .109), Vector3(.17, 0, .11), .13, Color("e1f8ff"), SNOW, 7)
	else:
		# A broken navigation scale trapped between plates of glacier.
		var q = UP * .279
		var shape = [[0, -.208], [-.189, -.061], [-.169, .233], [-.041, .317], [.161, .231], [.19, -.047]]
		inscribe = 1
		contour(q, shape, Color("386184"), METAL, .096)
		inscribe = 0
		for s in [-1, 1]:
			timber(
				q + Z * .101 + X * .163 * s - UP * .063,
				q + Z * .101 - X * .011 * s - UP * .191,
				.019,
				.014,
				Color("bcdfec"),
				METAL
			)
		for s in [-1, 1]:
			ice_tooth(Vector3(.181 * s, .052, .063), .134, .316 + vary(.107), Vector3(.146 * s, 0, .033))
		ice_tooth(Vector3(.07, .04, .171), .122, .249, Vector3(.051, 0, .022))
	for j in range(4):
		var q = Vector3(.171 * j - .24, .037, .146 + vary(.055))
		ledge(q - UP * .046, Vector3(.079, 0, .079), .118, Color("bce3eb"), SNOW, 6)


func iron_cleat():
	# The padlock seat remains after the hasp was struck off.
	var q = UP * .146
	slab(UP * .105, .551, .138, .43, PITCH, .04, .12, LAVA)
	turn(q, [[.218, -.063], [.218, .062], [.141, .122], [.143, .342]], Color("4f394b"), LAVA, 6, .06)
	turn(q + UP * .304, [[.165, 0], [.181, .048], [.115, .084]], BRASS, COPPER, 6, .06)
	for s in [-1, 1]:
		var axis = Vector3(.16 * s, .83, .66)
		hoop(Vector3(s * .219, .147, .101), axis, .119, .038, Color("85615d"), METAL, 12, 5, .735)
		rod(Vector3(.052 * s, .38, 0), Vector3(.155 * s, .613, .024), .073, .009, Color("904547"), LAVA, 6)
	hoop(Vector3(.051, .247, .151), Z, .144, .043, Color("9b7364"), METAL, 12, 6, .81, 1.131, 4.794)


func anchor(v):
	if v == 2:
		# A high cleat crossing two short dock piles.
		for s in [-1, 1]:
			var p = X * .147 * s
			column(p - UP * .022, .151, .35, BEAM, WOOD, 8)
			column(p + UP * .163, .158, .071, Color("517371"), METAL, 8)
			hoop(p + UP * .257, UP, .151, .028, ROPE, HIDE, 12, 5)
		timber(Vector3(-.341, .388, 0), Vector3(.341, .388, 0), .158, .139, SAND)
		for i in 3:
			var c = Vector3(.279 * (i - 1), .397, 0)
			hoop(c, X, .112, .022, ROPE, HIDE, 10, 5, .877)
		for i in 2:
			hoop(Vector3(-.08, .048 + .043 * i, .166), UP, .127, .029, ROPE, HIDE, 12, 5, .779)
		return
	var q = Vector3(-.102, .083, -.039)
	column(q - UP * .097, .184, .292, BEAM, WOOD, 8)
	column(q + UP * .194, .199, .064, SAND, WOOD, 8)
	for i in range(3):
		hoop(q + UP * (.079 + i * .033), UP, .178, .019, ROPE, HIDE, 14, 5)
	var base = Vector3(.133, .106, .098)
	var head = Vector3(.053, .529, -.029)
	rod(base, head, .053, .043, IRON, METAL, 7)
	hoop(head, Z, .072, .026, Color("597779"), METAL, 12, 5)
	timber(head - UP * .086 - X * .164, head - UP * .086 + X * .164, .047, .052, SAND)
	for s in [-1, 1]:
		var q0 = base + X * s * .178
		sweep(
			[base, q0 - X * s * .041 + UP * .054, q0 + UP * .176],
			[.043, .048, .012],
			Color("74878a"),
			METAL,
			6,
			2
		)
		timber(q0 + UP * .146, q0 + UP * .222 - X * s * .055, .068, .055, IRON, METAL)


func wheel():
	# Wheel and axle against a pair of oak chocks.
	var p = Vector3(-.081, .276, .028)
	var n = Vector3(.016, .466, 1.).normalized()
	var y = n.cross(X)
	hoop(p, n, .259, .056, Color("9a5327"), WOOD, 14, 6)
	hoop(p, n, .304, .021, IRON, METAL, 14, 5)
	for i in 4:
		var v = (X * cos(i * PI * .25) + y * sin(i * PI * .25)) * .252
		timber(p - v, p + v, .035, .037, Color("d98d3e"))
	disc(p, n, .082, .185, BRASS, COPPER, 8)
	disc(p + n * .109, n, .045, .058, TAR, METAL, 6)
	for i in 2:
		block(
			Vector3(.182 + .041 * i, .07 + .12 * i, .006),
			Vector3(.284, .122, .332),
			SAND,
			.014,
			WOOD,
			Basis(UP, .123 * i)
		)
	timber(Vector3(.202, .015, .185), Vector3(.204, .274, .172), .045, .058, IRON, METAL)


func shields():
	# The crest is faded, with no playable blue or red identification ring.
	slab(UP * .119, .616, .121, .287, BEAM, .022, 0., WOOD)
	for i in 3:
		var q = X * (i - 1) * .206
		var tip = q + UP * (.412 + vary(.098)) - Z * .062
		rod(q, tip, .063, .056, Color("90552f"), WOOD, 7)
		rod(tip, tip + UP * .105, .056, .003, SAND, WOOD, 7)
	var center = Vector3(.034, .267, .111)
	frame = Transform3D(Basis(X, -.291), center)
	var outside = [[-.219, .161], [0, .227], [.219, .161], [.191, -.061], [0, -.24], [-.191, -.061]]
	contour(O, outside, BRASS, METAL, .052)
	for i in outside.size():
		outside[i] = [outside[i][0] * .811, outside[i][1] * .806]
	contour(Z * .044, outside, Color("3f5264"), TILE, .032)
	disc(Z * .087, Z, .063, .036, GOLD, COPPER, 6)
	for s in [-1, 1]:
		timber(Vector3(0, -.116, .087), Vector3(s * .128, .022, .087), .026, .022, BRASS, COPPER)
	frame = Transform3D.IDENTITY


func coupling(v):
	var rust = Color("ab532a")
	slab(UP * .083, .58, .113, .412, IRON, .029, 0., METAL)
	if v == 1:
		sweep(
			[
				Vector3(-.196, .073, 0),
				Vector3(-.19, .362, 0),
				Vector3(0, .473, 0),
				Vector3(.188, .351, 0),
				Vector3(.189, .021, 0)
			],
			[.105, .09, .083, .087, .099],
			rust,
			COPPER,
			9,
			3
		)
		for s in [-1, 1]:
			column(X * .191 * s + UP * .055, .145, .086, IRON, METAL, 10)
			column(X * .191 * s + UP * .151, .129, .036, BRASS, COPPER, 10)
		var p = Vector3(0, .284, .146)
		disc(p, Z, .136, .123, TAR, METAL)
		hoop(p + Z * .068, Z, .115, .027, BRASS, COPPER, 12, 5)
		disc(p + Z * .079, Z, .092, .032, ASHEN, STONE)
		timber(p + Vector3(-.013, -.026, .099), p + Vector3(.057, .057, .099), .015, .016, TAR, METAL)
	else:
		turn(-X * .082, [[.191, .073], [.213, .164], [.208, .369], [.139, .444]], rust, COPPER, 10)
		for k in 2:
			column(Vector3(-.082, .146 + k * .202, 0), .221, .039, IRON, METAL, 10)
		var p = Vector3(-.082, .49, 0)
		column(p - UP * .132, .062, .167, BRASS, COPPER, 8)
		hoop(p, UP, .134, .026, Color("9d3f24"), METAL, 10, 5)
		for i in 3:
			timber(p, p + radial(i * TAU / 3.) * .117, .034, .027, BRASS, COPPER)
		rod(Vector3(.106, .241, 0), Vector3(.324, .241, 0), .082, .113, IRON, METAL)
		disc(Vector3(.292, .241, 0), X, .124, .054, BRASS, COPPER, 9)


func ribs():
	# Broken rib cage on a low vertebral column, asymmetrical remnants on each side.
	var base = Vector3(-.019, .138, .007)
	sweep(
		[base - X * .286 - UP * .048, base, base + X * .273 - UP * .081],
		[.068, .082, .046],
		SAND,
		STONE,
		6,
		3
	)
	for j in range(-2, 3):
		var q = base + X * .124 * j - UP * .014 * abs(j)
		disc(q, X, .096, .093, ASHEN, STONE, 6)
		var h = .392 - .045 * abs(j) + vary(.064)
		for s in [-1, 1]:
			var size = h if s < 0 else h * (.51 + vary(.177))
			sweep(
				[
					q,
					q + Z * s * .134 + UP * .04,
					q + Z * s * .196 + UP * size * .467,
					q + Z * s * .139 + UP * size
				],
				[.053, .041, .037, .014],
				TUSK,
				STONE,
				6,
				3
			)
	for s in [-1, 1]:
		var p = Vector3(.206 * s, .051, .162)
		rod(p - X * .129, p + X * .089, .037, .051, ASHEN, STONE, 6)
		disc(p + X * .088, X, .071, .047, TUSK, STONE, 6)
