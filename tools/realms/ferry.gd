extends "res://tools/realms/landscape.gd"
## Vesper Ferry. The ship's bell now hangs in the light tower. Two extra
## mooring lines recall late passengers. On the quay a single grain waits.
const FIR = Color("36505a")
const TIMBER = Color("754445")
const CORD = Color("dfb079")
const PLANK = Color("aa6752")
const WALL = Color("514465")
const SILL = Color("9283a1")
const COPING = Color("c9ad9f")
const DEEP_BLUE = Color("26304d")
const PETROL = Color("287079")
const CROWN = Color("423259")
const LAVENDER = Color("7e6896")
const PARCHMENT = Color("fff1c9")
const FLAME = Color("ffad62")
const WICK = Color("ffda80")
const COPPER_PATINA = Color("479599")
const COBALT = Color("435584")
const WHEAT = Color("e6994d")
var on_boat = false
var ringing = false


func vertex(p: Vector3, n: Vector3, dye: Color, kind: int, uv: Vector2, weight = 0.):
	if ringing:
		kind = CHIME
	if on_boat:
		# Negative amplitude tag identifies the boat without replacing the finish.
		weight = -2.
	super.vertex(p, n, dye, kind, uv, weight)


func torch(p, scale0 = 1.):
	# Broad lantern with a curved bronze hood. The crosspieces cast a silhouette.
	column(p, .224 * scale0, .12 * scale0, BEAM, WOOD, 8, .811)
	var q = p + UP * .109 * scale0
	column(q, .169 * scale0, .421 * scale0, FLAME, LAMP, 8, .831)
	column(q + UP * .062 * scale0, .171 * scale0, .282 * scale0, WICK, LAMP, 8, .894)
	for j in 4:
		var d = radial(TAU * j * .25 + .785)
		rod(
			q + d * .165 * scale0,
			q + (d * .143 + UP * .439) * scale0,
			.017 * scale0,
			.017 * scale0,
			BEAM,
			METAL,
			5
		)
	turn(
		p,
		[
			[.271 * scale0, .514 * scale0],
			[.271 * scale0, .569 * scale0],
			[.091 * scale0, .684 * scale0],
			[.062 * scale0, .784 * scale0]
		],
		BRONZE,
		METAL,
		8
	)
	hoop(p + UP * .789 * scale0, Z, .076 * scale0, .014 * scale0, GOLD, METAL, 9, 4)


func post(p, r = .132, h = .461, lit = false):
	column(p - UP * 1.927, r, 1.927 + h, BEAM, WOOD, 8, .961)
	column(p + UP * (h - .076), r * 1.111, .092, CEDAR_RIM, METAL, 8, .976)
	for j in 4:
		column(p + UP * (h - .164 - .034 * j), r * 1.068, .031, CORD, HIDE, 9)
	if lit:
		torch(p + UP * (h + .018), .927)


const CEDAR_RIM = Color("9e5941")


func thicket(p, r, wheat = false):
	for k in range(4):
		var d = radial(k * 2.4)
		var q = p + d * r * .246
		folio(
			q + UP * .367 * r,
			X.rotated(UP, vary(1.143)) * r,
			(UP - Z * .44) * .889 * r,
			3,
			Color("eab67c" if wheat else "939578")
		)
		for j in 3:
			var b = q + d * (.132 + vary(.073)) * r
			leaf(b, b + (d * (.286 + vary(.137)) + UP * (.623 + vary(.228))) * r, .044 * r, Color("517661"))
	if wheat:
		for k in range(6):
			var a = p + radial(k * 2.4) * r * .181
			var b = a + Vector3(vary(.261), .702 + vary(.138), vary(.13)) * r
			rod(a, b, .014, .011, CORD, LEAF, 5)
			sweep(
				[b, b + UP * .171 * r, b + Vector3(.119 * r, .252 * r, 0)],
				[.037, .042, .004],
				WHEAT,
				HIDE,
				5,
				2
			)


func bell_tower(p):
	turn(
		p,
		[[1.32, -1.994], [1.347, -.181], [1.361, .03], [1.163, .19], [1.094, .437], [1.124, .527]],
		WALL,
		STONE,
		10
	)
	for j in range(13):
		var a = radial(TAU * j / 13.)
		timber(p + a * 1.281 - UP * 1.639, p + a * 1.164 + UP * .231, .309, .126, SILL, STONE)
	for y in [.202, .498]:
		column(p + UP * y, 1.281, .111, COPING, STONE, 10, .966)
	for x in [-1, 1]:
		for z in [-1, 1]:
			var base = p + Vector3(.824 * x, .537, .521 * z)
			var top = base + UP * 2.257
			turn(
				base,
				[[.254, -.071], [.241, .267], [.127, .412], [.121, 1.891], [.239, 2.092], [.219, 2.236]],
				FIR,
				WOOD,
				8
			)
			for y in [.167, .397, 1.892, 2.081]:
				column(base + UP * y, .222 if y != .397 else .169, .066, BRONZE, METAL, 8, .896)
			timber(top - UP * .748, top - X * x * .567, .117, .14, TIMBER)
			timber(top - UP * .547, top - Z * z * .459, .097, .107, GOLD, METAL)
			if z > 0:
				torch(base + UP * .51 + Z * .17, .608)
	for z in [-1, 1]:
		timber(p + Vector3(-1.219, 2.706, z * .544), p + Vector3(1.219, 2.706, z * .544), .219, .192, TIMBER)
	timber(p + UP * 2.669 - Z * .689, p + UP * 2.669 + Z * .667, .111, .174, BAND)
	for x in [-1, 1]:
		var q = p + Vector3(x * .961, 2.736, 0)
		timber(q - Z * .841, q + Z * .841, .193, .206, FIR)
		rod(q + Z * .851, q + Z * .91, .096, .082, BRONZE, METAL, 6)
	# Pivot coincides with the bracket, allowing the clapper to swing under the canopy.
	var bearing = p + UP * 2.629
	rod(bearing - Z * .269, bearing + Z * .262, .063, .063, NAIL, METAL, 8)
	ringing = true
	hoop(bearing - UP * .134, Z, .144, .048, GOLD, CHIME, 16)
	var a = bearing - UP * 1.41
	turn(
		a,
		[[.693, .014], [.711, .112], [.571, .209], [.424, .568], [.399, .929], [.348, 1.119], [.131, 1.197]],
		Color("d89752"),
		CHIME,
		18
	)
	for pair in [[.691, .051], [.589, .194], [.439, .536], [.427, .824], [.397, .944]]:
		hoop(a + UP * pair[1], UP, pair[0], .039, COPPER_PATINA if pair[1] > .6 else GOLD, CHIME, 18, 5)
	for j in range(9):
		var d = radial(TAU * j / 9.)
		rivet(a + UP * .686 + d * .427, .062, d, GOLD)
	column(a - UP * .203, .039, .39, BEAM, CHIME, 7)
	turn(a - UP * .367, [[.061, 0.], [.141, .103], [.103, .216]], COLOR_WEIGHT, CHIME, 9)
	ringing = false
	var roof = p + UP * 2.856
	column(roof, .988, .147, FIR, WOOD, 8)
	column(roof + UP * .133, 1.136, .493, LAPIS_TILE, TILE, 8, .517)
	column(roof + UP * .616, .514, .569, FLAME, LAMP, 8, .873)
	for i in 8:
		var d = radial(i * TAU / 8.)
		timber(roof + d * 1.131 + UP * .119, roof + d * .57 + UP * .622, .063, .071, BRONZE, METAL)
		column(roof + UP * .623 + d * .483, .036, .579, DEEP_BLUE, METAL, 6)
	tiled_cone(roof + UP * 1.189, .671, .847, PETROL, BRONZE, 3, 8, .149)
	for j in [-1, 1]:
		var q = p + Vector3(j * 1.112, 2.421, .171)
		cable(q, p + UP * .773 + Vector3(j * 1.294, 0, .789), .167, .022, CORD, HIDE)
		banner(q + Z * .352, .367, .862, PETROL, .129 * j, FLAGS)


const BAND = Color("c67b46")
const COLOR_WEIGHT = Color("6e3a28")
const LAPIS_TILE = Color("354362")


func west():
	bell_tower(Vector3(-6.7, 0, -.541))
	for k in range(6):
		var q = Vector3(-6.657, .479 - k * .076, .535 + k * .171)
		timber(q - X * .831, q + X * .831, .177, .132, PLANK)
	for sign0 in [-1, 1]:
		var a = Vector3(-6.702 + sign0 * 1.274, -1.76, -.461)
		ledge(a, Vector3(.526, 0, .916), 1.699, WALL)
		thicket(a + UP * 1.706, .812, true)
	var b = Vector3(-7.647, -.673, -3.716)
	island(b, 1.683, 1.296)
	willow(b, 3.133, -.451)
	passage(-8.327, -5.197, 2.163)


func skiff(p, yaw, size0, full):
	# Sixteen cross sections, two chines and a rolled gunwale.
	frame = Transform3D(Basis(UP, yaw).scaled(Vector3.ONE * size0), p)
	on_boat = true
	for s in [-1, 1]:
		var prev = []
		var rail = []
		var band = []
		for j in range(17):
			var u = j / 8. - 1.
			var width = .119 + .714 * (1. - pow(absf(u), 2.861))
			var lift = .371 * pow(absf(u), 3.11)
			var ring = []
			for shape in [[.042, -.229], [.641, -.106], [.96, .292], [1., .542]]:
				ring.append(Vector3(width * shape[0] * s, shape[1] + lift, 2.166 * u))
			if j:
				for k in range(3):
					var color0 = [DEEP_BLUE, PETROL, TIMBER][k]
					quad(
						prev[k],
						prev[k + 1],
						ring[k + 1],
						ring[k],
						tint(color0, .94 + vary(.086)),
						WOOD,
						s < 0
					)
			rail.append(ring[3])
			band.append(ring[2])
			if s == 1:
				timber(
					ring[2] - X * .04 - UP * .02,
					ring[2] - X * (width * 1.86) - UP * .02,
					.264,
					.086,
					tint(PLANK, 1. + vary(.097))
				)
				if j in [0, 16]:
					block(ring[3] - X * width - UP * .276, Vector3(width * 2., .627, .11), BEAM, .061, WOOD)
			prev = ring
		curve(rail, .059, BRONZE, METAL, 6, 1)
		curve(band, .031, GOLD, METAL, 5, 1)
		for z in [-1, 1]:
			var a = Vector3(s * .596, .439, z * .876)
			timber(a, a + UP * .976, .086, .098, BEAM)
	var stem = Vector3(0, .547, 2.091)
	sweep(
		[stem - Z * .239, stem + UP * .427, stem + Z * .21 + UP * .862, stem + Z * .426 + UP * .911],
		[.179, .122, .096, .021],
		BRONZE,
		METAL,
		8,
		3
	)
	torch(stem - Z * .437 + UP * .094, .739)
	timber(Vector3(-.496, .529, 1.382), Vector3(.496, .529, 1.382), .301, .095, HONEY)
	timber(Vector3(-.476, .519, -1.432), Vector3(.476, .519, -1.432), .278, .098, HONEY)
	if full:
		for j in range(7):
			var q = Vector3(0, 1.279, .943 - j * .281)
			arch(q, .651, .472, .071, .288, LAVENDER if j % 2 == 0 else CROWN, 0., 9, HIDE, false)
		for s in [-1, 1]:
			var q = Vector3(s * .591, 1.348, .986)
			timber(q, q - Z * 2.006, .089, .135, GOLD, METAL)
			timber(q - UP * .621, q - Z * 1.839 - UP * .619, .069, .083, CEDAR_RIM)
			torch(q - UP * .584, .613)
		for j in range(2):
			slab(
				Vector3(0, .49 + j * .098, .212),
				.793,
				.127,
				1.116,
				PARCHMENT if j == 1 else LAVENDER,
				.049,
				0.,
				HIDE
			)
		banner(Vector3(0, 1.646, 1.089), .422, .439, PETROL)
		for j in [-1, 1]:
			var blade = Vector3(j * .781, .391, -.62)
			rod(blade - X * j * .331 + UP * .483, blade + X * j * .374 - UP * .498, .036, .026, BEAM)
			timber(blade + X * j * .192 - UP * .308, blade + X * j * .469 - UP * .619, .119, .048, HONEY)
	else:
		column(Vector3(.177, .283, 0.), .071, 2.847, BEAM, WOOD, 7)
		triangle(Vector3(.177, .86, -1.564), Vector3(.177, .86, 0), Vector3(.177, 3.111, 0), PARCHMENT, HIDE)
		triangle(
			Vector3(.177, .886, .071),
			Vector3(.177, 2.626, .071),
			Vector3(.177, .886, 1.381),
			SAIL_SHADE,
			HIDE
		)
	on_boat = false
	frame = Transform3D.IDENTITY


const SAIL_SHADE = Color("c3a2aa")


func east():
	var p = Vector3(6.633, -1.216, -2.446)
	skiff(p, -.426, 1.051, true)
	var cleat = Vector3(5.382, -.319, .598)
	post(cleat, .099, .303, false)
	for s in [-1, 1]:
		var a = p + Vector3(s * .108, .893, 2.159).rotated(UP, -.426) * 1.051
		cable(a, cleat + UP * .123 + X * .068 * s, .238 + .074 * s, .026, CORD, HIDE)
	for j in range(5):
		var q = Vector3(8.546, -.639, -4.149 + j * .914)
		timber(q - Z * .455, q + Z * .455, .945, .177, tint(PLANK, 1. + vary(.148)))
		post(q + X * .321, .096, .373, j % 2 == 0)
	for j in range(2):
		var q = Vector3(7.196 + .733 * j, -.419, -5.33 - j * .177)
		post(q, .144, 1.166, true)
		var end = p + Vector3(.106 * (2 * j - 1), .894, -2.161).rotated(UP, -.426) * 1.051
		cable(q + UP * .904, end, .29 + .083 * j, .032, CORD, HIDE)
	rope(Vector3(7.196, .374, -5.33), Vector3(7.929, .374, -5.507), .121, .034, CORD)


func island(p, w, d):
	ledge(p - UP * 2.073, Vector3(w, 0, d), 2.067, WALL, CLIFF, 10)
	ledge(p - UP * .133, Vector3(w * .841, 0, d * .844), .181, FIR, STONE, 9)
	for k in 5:
		var q = p + radial(k * TAU / 5.) * Vector3(w * .571, 0, d * .571)
		thicket(q, .591 + vary(.191))


func willow(p, h, lean):
	# The trailing shoots give a softer, lower edge than the pine skyline.
	var crown = p + UP * h + X * lean
	sweep(
		[p - UP * .27, p + UP * h * .318 - X * .111, crown - UP * h * .419 + X * .114, crown],
		[.376, .229, .176, .078],
		BEAM,
		BARK,
		9,
		3,
		.283,
		.133
	)
	for k in 8:
		var direction = radial(k * 2.4)
		var tip = crown + direction * h * (.313 + vary(.143)) + UP * vary(h * .216)
		sweep([crown - UP * h * .453, crown.lerp(tip, .5), tip], [.124, .081, .035], BEAM, BARK, 6, 2)
		for i in 3:
			var q = tip + direction * .363 * i + UP * vary(.178)
			var side = X.rotated(UP, vary(.633))
			spray(q, side * 1.914, (UP - Z * .85) * .926, i % 2, Color("75a1bb"), .161)
			var length0 = h * (.452 + vary(.207))
			spray(q - UP * length0 * .433, side * .586, UP * length0 - .156 * Z, 2, Color("85beca"), .079)
		if k % 4 == 0:
			var a = tip - UP * h * .468
			torch(a, .864)
			rod(a + UP * .563, tip, .017, .016, CORD, HIDE, 5)


func passage(x, z, len0):
	var count = ceili(len0 / .263)
	for j in count:
		var q = Vector3(x, -.293, z + j * .263)
		timber(q - X * .672, q + X * .672, .252, .164, tint(PLANK, .846 + vary(.161)))
		if j % 5 == 1:
			for s in [-1, 1]:
				post(q + X * s * .626, .097, .492, s < 0)
	for s in [-1, 1]:
		var q = Vector3(x + s * .489, -.459, z)
		timber(q, q + Z * len0, .154, .183, BEAM)


func manuscript(p):
	# A needle, inkpot, sheet and a chaff grain along the edge of the page.
	for s in [-1, 1]:
		var leg = p + X * s * .633
		timber(leg, leg + UP * .502, .106, .122, FIR)
		timber(leg - Z * .329, leg + Z * .362, .133, .149, FIR)
	for i in range(5):
		var a = p + UP * .5 + Z * (i - 2) * .216
		timber(a - X * .933, a + X * .933, .211, .11, tint(HONEY, 1. + vary(.127)))
	var page = p + UP * .583
	slab(page, .901, .038, .791, PARCHMENT, .014, -.172, HIDE)
	sweep(
		[
			page - X * .257 + Z * .179 + UP * .024,
			page - X * .184 + Z * .099 + UP * .046,
			page - X * .142 + Z * .031 + UP * .023
		],
		[.01, .041, .007],
		WHEAT,
		HIDE,
		6,
		2
	)
	var ink = page + X * .653 - Z * .29
	turn(ink, [[.124, .0], [.137, .139], [.081, .161], [.106, .231]], DEEP_BLUE, TILE, 9)
	var nib = ink + UP * .21
	var end = nib + Vector3(.272, .571, -.089)
	rod(nib, end, .017, .022, BRONZE, METAL, 6)
	for j in range(9):
		var start = nib.lerp(end, (j + .789) / 10.)
		for s in [-1, 1]:
			var apex = start + X * s * (.084 + .039 * sin(j * .644)) + UP * .116
			triangle(start, start + UP * .11, apex, COPING if j % 2 else SILVER_QUILL, HIDE)
	torch(page - X * .698 - Z * .219, .778)


const SILVER_QUILL = Color("b1d1e6")


# An L-shaped public quay. The reading table and the bell stair share a
# clear landing. Piles support both arms, ropes stay outside the path.
func register_quay():
	for i in range(8):
		var a = Vector3(-5.312, .007, .589 + i * .222)
		timber(a - X * .478, a + X * .478, .211, .113, tint(PLANK, .93 + vary(.138)))
		for s in [-1, 1]:
			rivet(a + X * .358 * s + UP * .058, .021, UP, BAND)
	for i in range(8):
		var a = Vector3(-5.9 - .225 * i, .013, 1.955)
		timber(a - Z * .493, a + Z * .492, .218, .108, tint(PLANK, .97 + vary(.12)))
		for s in [-1, 1]:
			rivet(a + Z * .367 * s + UP * .057, .023, UP, BAND)
	for s in [-1, 1]:
		var q = Vector3(-6.621 + s * .758, -.156, 1.521)
		timber(q - Z * .067, q + Z * 1.021, .151, .166, BEAM)
		timber(q + Z * .211, q - Z * 1.263 + UP * .568, .124, .146, TIMBER)
		var b = Vector3(-5.941, .007, .671 + s * .041)
		timber(
			b + X * (.645 + s * .327) - UP * .136,
			b + X * (.645 + s * .327) - UP * .136 + Z * 1.648,
			.167,
			.173,
			TIMBER
		)
	for s in [-1, 1]:
		var q = Vector3(-5.953, -.106, 1.916 + s * .391)
		timber(q - X * 1.726, q + X * 1.122, .162, .161, BEAM)
	var bollard = Vector3(-7.541, .013, 1.547)
	post(bollard, .112, .482, false)
	rope(bollard + UP * .295, Vector3(-7.48, .328, 2.535), .14, .027, CORD)
	post(Vector3(-5.701, 0, .574), .118, .316)
	post(Vector3(-5.057, -.061, 1.559), .174, .077)
	# A coiled line at the back, away from both landings.
	for i in 4:
		hoop(Vector3(-5.416, .094 + .032 * i, .868), UP, .161 + i * .012, .021, CORD, HIDE, 14, 5)


# The ferry lies at the long quay. A hinged gangboard meets the side of
# the boat between its oar and its prow. The bow lines go to a separate pile.
func landing_stage():
	var start = Vector3(6.612, -.449, -.838)
	var end = Vector3(8.32, -.509, -.075)
	var axis = (end - start).normalized()
	var normal = axis.cross(UP).normalized()
	for j in 4:
		var d = normal * (j - 1.5) * .166
		timber(start + d, end + d, .159, .091, tint(HONEY, .94 + vary(.104)))
	for i in 6:
		var p = start.lerp(end, (i + .53) / 6.)
		timber(p - normal * .334 + UP * .052, p + normal * .334 + UP * .052, .044, .039, TIMBER)
	# The broad waterside steps meet the side quay below the level of the board.
	for k in 6:
		var a = Vector3(8.343, -.511 + .088 * k, .163 + k * .211)
		timber(a - X * .468, a + X * .466, .219, .124, tint(PLANK, .88 + vary(.1)))
		for s in [-1, 1]:
			rivet(a + X * s * .348 + UP * .066, .026, UP, BAND)
	for s in [-1, 1]:
		var a = Vector3(8.343 + s * .413, -.657, -.018)
		var b = a + Z * 1.404 + UP * .561
		timber(a, b, .156, .194, BEAM)
		timber(a - UP * .633, a + UP * .112, .186, .178, BEAM)
	# Passengers leave for the board along the cross-pier. A branch turns
	# up to the gate. The approach always ends between the two gateposts.
	for i in 18:
		var p = Vector3(4.961 + i * .22, -.018, 1.753)
		timber(p - Z * .471, p + Z * .456, .211, .129, tint(PLANK, .92 + vary(.146)))
		for s in [-1, 1]:
			rivet(p + Z * s * .336 + UP * .068, .022, UP, BAND)
	for s in [-1, 1]:
		var a = Vector3(4.882, -.16, 1.753 + s * .348)
		timber(a, a + X * 3.884, .14, .157, BEAM)
		for k in 4:
			var q = a + X * (.177 + 1.166 * k)
			timber(q - UP * 1.79, q, .173, .163, TIMBER)
			timber(q - UP * .891, q + X * (.57 if k < 3 else -.57), .118, .113, BEAM)
	for p in [
		Vector3(5.181, 0, 2.142), Vector3(6.197, 0, 2.142), Vector3(8.633, 0, 2.142), Vector3(7.732, 0, 2.142)
	]:
		post(p, .097, .419, p.x > 8.6)
	for x in [5.181, 7.732]:
		rope(Vector3(x, .234, 2.143), Vector3(6.197 if x < 6. else 8.633, .234, 2.143), .114, .029, CORD)
	for k in 3:
		var a = Vector3(6.91, .095 + .108 * k, 2.297 + .169 * k)
		timber(a - X * .421, a + X * .421, .169, .127, tint(HONEY, .916 + vary(.072)))
	for s in [-1, 1]:
		var a = Vector3(6.91 + s * .339, -.092, 2.127)
		timber(a, a + Z * .647 + UP * .46, .133, .144, BEAM)
		column(a - UP * 1.397 + Z * .505, .093, 1.618, BEAM, WOOD, 7)

	# The long planks rest on a continuous sill under the boarding step.
	timber(Vector3(5.019, -.112, 1.761), Vector3(8.703, -.112, 1.761), .864, .113, BEAM)


func paths():
	register_quay()
	landing_stage()
	for s in [-1, 1]:
		var q = Vector3(s * 9.719, -.442, 2.197)
		island(q, 1.673, 2.726)
		willow(q, 2.772 if s < 0 else 2.118, s * .313)
		for j in range(4):
			var p = Vector3(s * (7.341 + vary(.274)), -.812, 4.246 + .988 * j)
			island(p, 1.396, 1.047)
			thicket(p + UP * .071, 1.166, true)
		for j in range(5):
			var p = Vector3(s * 5.31, RIVER + .047, -4.052 + j * .876)
			ledge(p - UP * .516, Vector3(.416, 0, .489), .511, DEEP_BLUE)
			thicket(p, .856, j % 3 == 0)
	var west0 = Vector3(-6.29, -.087, 3.833)
	for i in range(12):
		var a = west0 + Z * (i - 6) * .219
		timber(a - X * 1.237, a + X * 1.237, .211, .138, tint(PLANK, .94 + vary(.09)))
		for s in [-1, 1]:
			rivet(a + X * 1.119 * s + UP * .079, .026, UP, BAND)
	for s in [-1, 1]:
		var q = west0 + X * 1.19 * s
		timber(q - Z * 1.416 - UP * .127, q + Z * 1.137 - UP * .127, .21, .183, BEAM)
		post(q - Z * 1.298, .127, .712, s < 0)
		post(q + Z * 1.042)
		rope(q + Z * 1.042 + UP * .312, q - Z * 1.298 + UP * .391, .177, .023, CORD)
	manuscript(west0 + UP * .078)
	for s in [-1, 1]:
		var q = west0 + Z * 1.048 + X * s * .852
		timber(q - UP * 1.416, q + X * s * .248 - UP * .093, .116, .122, BEAM)
		column(q - UP * 1.491, .071, 1.463, TIMBER, WOOD, 8)
	for i in range(5):
		var p = west0 + Z * .711 + X * .661 + UP * (.081 + .03 * i)
		hoop(p, UP, .227 - .013 * i, .031, CORD, HIDE, 15, 5)
	var moor = Vector3(6.961, -.668, 3.28)
	island(moor, 1.481, 1.375)
	for s in [-1, 1]:
		for i in range(5):
			var p = Vector3((2.761 + i * .513) * s, -1.358, 7.41 + vary(.89))
			column(p - UP * .278, .244, .341, BEAM, WOOD, 8)
			torch(p + UP * .041, .531 + vary(.164))


func forecourt():
	foundation_wall(false, WOOD)
	for j in range(-4, 5):
		var p = Vector3(j * 1.094, -.127, 5.061)
		post(p - UP * (.24 if j == 0 else 0.), .144, .157)
		if j < 4:
			timber(p - UP * 1.231, p + X * 1.092 - UP * .033, .122, .171, TIMBER)
			rope(p - UP * .099, p + X * 1.091 - UP * .099, .386, .037, CORD)
	for i in range(38):
		var q = Vector3((i - 18.5) * .249, -.242, 5.423)
		timber(q - Z * .626, q + Z * .626, .242, .139, tint(PLANK, 1. + vary(.133)))
	for s in [-1, 1]:
		for k in range(3):
			var q = Vector3(s * (1.431 + 1.597 * k), -.321, 5.937)
			# Low lights beside the stairs stay below the nearest playable row.
			post(q, .121, .267 if k == 0 else .573, k != 1)
			if k < 2:
				rope(q + UP * (.127 if k == 0 else .416), q + X * s * 1.597 + UP * .416, .277, .033, CORD)
		var p = Vector3(4.831 * s, -.876, 6.698)
		island(p, 1.052, 1.132)
		thicket(p, .967, true)
		for i in range(4):
			var r = p - X * s * (.273 + i * .231) + Z * vary(.31)
			thicket(r, .651 + vary(.169), i == 3)
	landing(Vector3(0, -.266, 5.834), 1.977, 6, .151, .246, HONEY, WOOD)
	berth(Vector3(0, -1.191, 7.31), 2.84, PLANK)
	# Keep the centre clear for disembarking, with lanterns on both sides.
	for side in [-1, 1]:
		for i in 4:
			var p = Vector3(side * (1.83 + .573 * i), -1.373, 7.131 + vary(.46))
			column(p - UP * .286, .183, .298, FIR, WOOD, 8)
			torch(p + UP * .014, .491 + vary(.146))


func gallery():
	foundation_wall(true, WOOD)
	for i in range(28):
		var p = Vector3((i - 13.5) * .348, .033, -5.92)
		timber(p - Z * .97, p + Z * 1.026, .341, .148, tint(PLANK, .94 + vary(.117)))
	for j in range(-4, 5):
		if j == 0:
			continue
		var q = Vector3(j * 1.143, .017, -6.779)
		post(q, .106, .518, j % 2 == 0)
		if j < 4 and j != -1:
			rope(q + UP * .296, q + UP * .296 + X * 1.142, .189, .034, CORD)
	for s in [-1, 1]:
		for j in 3:
			var p = Vector3(3.027 * s, .13 + .168 * j, -5.121 - .31 * j)
			timber(p - X * 1.478, p + X * 1.478, .317, .217, TIMBER)
			timber(p - X * 1.478 + UP * .114, p + X * 1.478 + UP * .114, .318, .039, HONEY)
		var a = Vector3(4.981 * s, -.796, -7.488)
		island(a, 2.286, 1.821)
		willow(a, 3.481, .47 * s)
		var lantern0 = a - X * .731 * s + UP * 1.193 + Z * .12
		column(lantern0 - UP * 1.223, .044, 2.039, BEAM)
		banner(lantern0 + UP * .713 + Z * .07, .523, .944, PETROL)
	for s in [-1, 1]:
		var q = Vector3(s * .944, -.017, -6.826)
		timber(q - UP * .239, q - Z * 1.809 - UP * 1.304, .178, .183, BEAM)
		post(q - Z * 1.645 - UP * .963, .086, .451)
	for k in range(6):
		var q = Vector3(0, -.019 - .183 * k, -6.93 - k * .316)
		timber(q - X * 1.104, q + X * 1.104, .32, .291, PLANK)


func headland(p, r, lit):
	# The hanging islets are moored above the strait. Pointed rock and roots
	# continue below their turf rather than slicing the silhouettes at sea level.
	turn(
		p,
		[[r * .141, -r * 1.153], [r * .627, -r * .496], [r, -.352], [r * .941, -.059], [r * .849, .019]],
		WALL,
		CLIFF,
		9
	)
	for k in range(8):
		var q = p + radial(k * .785) * r * .787
		spray(q - UP * .627, X.rotated(UP, k * .28) * .759, (UP - Z * .21) * 1.47, 2, Color("627e93"))
		if k % 2 == 0:
			torch(q, .867)
	if lit:
		var tower = p + UP * .036
		column(tower, r * .299, r * 1.139, WALL, STONE, 8, .739)
		column(tower + UP * r * 1.13, r * .35, .147, BRONZE, METAL, 8)
		column(tower + UP * r * 1.191, r * .219, .581, FLAME, LAMP, 8)
		tiled_cone(tower + UP * (r * 1.191 + .59), r * .394, r * .537, LAPIS_TILE, GOLD, 2, 8)
	else:
		willow(p, r * 1.817, r * .227)


func valley():
	sky()
	ridge(-27., 1.301, 1.161, Color("423862"))
	ridge(-22., .407, 1.09, Color("44446a"))
	for s in [-1, 1]:
		for j in range(4):
			var q = Vector3((4.726 + j * 3.691) * s, 1.374 + vary(1.256), -16.276 + vary(2.687))
			headland(q, 1.222 + vary(.387), j % 2 == 1)
		for k in range(5):
			var q = Vector3(s * (10.33 + vary(1.021)), -.636, -8.739 + k * 3.227)
			ledge(q - UP * 1.902, Vector3(2.096, 0, 2.033), 2.038, WALL)
			willow(q, 2.711 + vary(.912), .288 * s)
		for j in range(10):
			var p = Vector3(s * (2.382 + vary(1.631)), RIVER + .09, -8.821 - .771 * j)
			column(p - UP * .28, .249, .301, BEAM, WOOD, 7)
			torch(p, .547 + vary(.178))
	skiff(Vector3(1.296, -1.239, -11.618), 1.141, .968, false)
	disc(Vector3(-.663, 1.739, -17.287), Z, 1.242, .034, Color("ffe391"), MOON, 64)


func water():
	basin()
