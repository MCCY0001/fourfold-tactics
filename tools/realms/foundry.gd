extends "res://tools/realms/landscape.gd"
## Winter pass. Mine cars bring coal north and ship timbers south.
## Two externally meshing gears share the same module and angular velocity ratio.
const CINDER = Color("221e2d")
const IRON = Color("515567")
const CAST = Color("333a50")
const GUN = Color("666f85")
const RED = Color("ac4329")
const BRASS = Color("e89748")
const RIM = Color("ce7237")
const COAL = Color("282639")
const MOLTEN = Color("ff8b24")
const FIRELIGHT = Color("ffd45b")
var vents = []


func finish():
	var mesh = super.finish()
	if not vents.is_empty():
		mesh.set_meta("vents", vents)
	return mesh


var axle = -1
var carriage = false


func vertex(p: Vector3, n: Vector3, dye: Color, kind: int, uv: Vector2, weight = 0.):
	if axle >= 0:
		kind = GEAR
		weight = float(axle)
	if carriage:
		kind = CAR
	super.vertex(p, n, dye, kind, uv, weight)


func flange(q, axis, r, large = false):
	var tube = r * 1.407
	var n = 10 if large else 7
	disc(q, axis, tube, r * .45, CAST, METAL, n)
	for i in [-1, 1]:
		disc(q + axis * r * .226 * i, axis, tube * 1.042, r * .146, BRASS, COPPER, n)
	var right = axis.cross(UP if absf(axis.y) < .907 else X).normalized()
	var across = axis.cross(right)
	for j in n:
		var d = right * cos(j * TAU / n) + across * sin(j * TAU / n)
		rivet(q + d * tube * .943 + axis * r * .308, r * .149, axis, GUN)


func pipe(path, r, hue = RIM, braces = true):
	curve(path, r, hue, COPPER, 10, 3)
	if braces:
		for j in [0, path.size() - 1]:
			var dir = (path[j] - path[1 if j == 0 else j - 1]).normalized()
			flange(path[j], dir, r)


func chimney(base, r, height, smoking = true):
	turn(
		base,
		[
			[1.316 * r, 0.],
			[1.276 * r, height * .13],
			[r, .24 * height],
			[.867 * r, height * .85],
			[r, height * .963],
			[.891 * r, height]
		],
		IRON,
		METAL,
		10
	)
	for h in [.076, .271, .672, .934]:
		var v = base + UP * (height * h)
		column(v, r * (1.288 if h < .25 else 1.039), .137, RIM, COPPER, 10)
		if h == .934:
			column(v + UP * .064, 1.147 * r, .169, CAST, METAL, 10)
	column(base + UP * height, r * .837, .039, CINDER, STONE, 10)
	if smoking:
		vents.append(Vector4(base.x, base.y + height + .11, base.z, r))


func gear(p, r, teeth, angle, big):
	# Pitch radii follow a 3:2 ratio. The chief tooth on the large wheel
	# faces the gap on the smaller one, without a floating gear centre.
	rod(p - Z * .487, p + Z * .37, r * .214, r * .193, CAST, METAL, 10)
	disc(p + Z * .319, Z, r * .212, .088, IRON, METAL, 10)
	disc(p + Z * .39, Z, r * .114, .073, BRASS, COPPER, 6)
	axle = int(big)
	var alloy = BRASS if big else Color("c07c53")
	var outline = []
	var step = TAU / teeth
	for k in teeth:
		for sample in [[-.499, -.092], [-.321, -.092], [-.167, .069], [.167, .069], [.321, -.092]]:
			var a = angle + step * (k + sample[0])
			var arm = X * cos(a) + UP * sin(a)
			outline.append([p + arm * (r + sample[1]), p + arm * (r - .211)])
	var back = Z * .101
	for k in outline.size():
		var a = outline[k][0]
		var b = outline[(k + 1) % outline.size()][0]
		var c = outline[(k + 1) % outline.size()][1]
		var d = outline[k][1]
		quad(a - back, b - back, b + back, a + back, alloy, GEAR)
		quad(d + back, c + back, c - back, d - back, tint(alloy, .74), GEAR)
		quad(a + back, b + back, c + back, d + back, alloy, GEAR)
		quad(d - back, c - back, b - back, a - back, alloy, GEAR)
	hoop(p + Z * .089, Z, r - .134, .021, FIRELIGHT, GEAR, teeth * 2, 5)
	disc(p, Z, r * .354, .283, alloy, GEAR, teeth)
	for j in 6 if big else 4:
		var dir = Vector3(cos(TAU * j / (6 if big else 4)), sin(TAU * j / (6 if big else 4)), 0)
		timber(p + dir * r * .241, p + dir * (r - .151), r * .155, .138, alloy, GEAR)
		rivet(p + dir * .272 * r + Z * .151, r * .037, Z, FIRELIGHT)
	axle = -1


func blast_furnace(p):
	# Layered fireclay belly inside a cast iron harness.
	turn(
		p,
		[
			[1.429, -1.761],
			[1.422, .091],
			[1.369, .446],
			[1.219, 1.67],
			[1.241, 1.912],
			[1.093, 2.224],
			[.776, 2.476]
		],
		Color("824337"),
		STONE,
		14
	)
	for j in 14:
		var a = TAU * (j + .5) / 14
		var d = radial(a)
		if d.z < .701:
			timber(p + d * 1.39 + UP * .146, p + d * 1.215 + UP * 1.927, .181, .214, IRON, METAL)
			rivet(p + d * 1.428 + UP * 1.177, .072, d, BRASS)
		var a0 = p + d * 1.182 + UP * 1.873
		var b = p + d * .766 + UP * 2.466
		timber(a0, b, .106, .134, BRASS, COPPER)
		var glow = p + d * 1.257
		timber(glow + UP * 1.58, glow + UP * 1.845, .109, .159, FIRELIGHT, LIGHT)
	for pair in [[.068, 1.481], [1.476, 1.321], [1.981, 1.343], [2.449, .89]]:
		var q = p + UP * pair[0]
		column(q, pair[1], .164, CAST, METAL, 14, .987)
		hoop(q + UP * .102, UP, pair[1] * .993, .046, BRASS, COPPER, 28, 6)
	chimney(p + UP * 2.548, .629, 1.289)
	for s in [-1, 1]:
		var q = p + X * s * 1.269
		pipe(
			[
				q + UP * .71,
				q + X * s * .489 + UP * .711,
				q + X * s * .536 + UP * 2.481,
				q + X * s * .219 + UP * 2.97,
				q - X * s * .717 + UP * 2.974
			],
			.158
		)
		pipe(
			[q - UP * .028 + Z * .531, q + UP * 1.158 + Z * .631, q - X * s * .181 + UP * 1.461 + Z * .439],
			.102,
			GOLD
		)
		flange(q + X * s * .552 + UP * 1.854, UP, .153)
	var mouth = p + Z * 1.377
	block(mouth + UP * .683, Vector3(1.67, 1.307, .249), CINDER, .099, METAL)
	var center = mouth + UP * .514 + Z * .172
	disc(center, Z, .614, .087, MOLTEN, LIGHT, 20)
	block(center - UP * .186, Vector3(1.201, .618, .084), MOLTEN, .039, LIGHT)
	arch(center + Z * .084, .621, .625, .198, .327, BRASS, 0., 11, COPPER)
	for s in [-1, 1]:
		block(center + Vector3(.733 * s, -.216, .099), Vector3(.224, .651, .347), IRON, .047, METAL)
		for j in 3:
			rivet(center + Vector3(.729 * s, -.442 + j * .217, .282), .052, Z, BRASS)
	for j in range(-3, 4):
		var x = j * .176
		var start = center + Z * .078 + X * x
		timber(start - UP * .329, start + UP * sqrt(.412 - x * x), .063, .063, CINDER, METAL)
	timber(center - X * .58 + Z * .133, center + X * .58 + Z * .133, .063, .083, CINDER, METAL)
	block(mouth + Vector3(0, .073, .372), Vector3(1.718, .251, .772), CAST, .061, METAL)
	vapour(center - UP * .354 + Z * .169, .189, 8, FIRELIGHT, FIRE)


func west():
	var p = Vector3(-6.873, .061, -1.529)
	slab(p, .1 + 3.36, 2.217, 4.353, CAST, .073, 0., METAL)
	blast_furnace(p)
	for i in [-1, 1]:
		var a = Vector3(-6.833 + 1.337 * i, -1.64, -3.441)
		chimney(a, .444, 4.527 + i * .614)
	for j in 2:
		var a = Vector3(-5.334 + j * .211, .46, -1.696)
		pipe(
			[
				a + UP * 1.316,
				a + UP * 1.627 - Z * .271,
				a - Z * 2.483 + UP * 1.627,
				a - Z * 2.661 - UP * .771
			],
			.101,
			BRASS if j else RUST
		)
	for j in range(7):
		var q = Vector3(-7.823 + j * .362, .148, .408)
		timber(q - Z * .293, q + Z * .388, .344, .119, GUN, METAL)
		rivet(q + Z * .211 + UP * .079, .043, UP, BRASS)


func cart(p, lumber = false):
	for s in [-1, 1]:
		var q = p + X * s * .449
		for sz in [-1, 1]:
			var wheel = q + Z * sz * .512 + UP * .194
			disc(wheel, X, .196, .117, IRON, METAL, 10)
			disc(wheel + X * s * .063, X, .121, .064, CINDER, METAL, 9)
			disc(wheel + X * s * .096, X, .047, .063, BRASS, COPPER, 6)
		timber(q + Z * .733 + UP * .366, q - Z * .733 + UP * .366, .139, .174, BRASS, COPPER)
	block(p + UP * .411, Vector3(1.167, .178, 1.521), CAST, .039, METAL)
	if lumber:
		for i in 3:
			for j in range(4 - i):
				var start = p + X * (j - 1.5 + i * .5) * .269 + UP * (.629 + .216 * i)
				rod(
					start - Z * 1.244,
					start + Z * (1.14 + vary(.079)),
					.136,
					.128,
					HONEY if j % 2 else CLAY,
					WOOD,
					8
				)
		for side in [-1, 1]:
			var q = p + Z * side * .537
			for j in [-1, 1]:
				timber(q + X * j * .582 + UP * .444, q + X * j * .052 + UP * 1.259, .063, .078, IRON, METAL)
	else:
		for i in 3:
			slab(p + UP * (.496 + i * .198), 1.01 + i * .117, .189, 1.43 + i * .091, IRON, .044, 0., METAL)
		slab(p + UP * .934, 1.338, .102, 1.751, RIM, .034, 0., COPPER)
		slab(p + UP * .94, 1.207, .073, 1.623, CINDER, .015)
		for i in 31:
			var a = p + Vector3(vary(.493), .921, vary(.691))
			ledge(a, Vector3(.157, 0, .198), .263 + vary(.139), tint(COAL, 1. + vary(.366)), LAVA, 6)
		for s in [-1, 1]:
			block(p + Vector3(s * .426, .646, .794), Vector3(.092, .486, .081), RIM, .016, COPPER)


func viaduct(start, omega, n, motion = false):
	# Local track +Z. Rails, sleepers and braces share the same transformation.
	frame = Transform3D(Basis(UP, omega), start)
	var length0 = n * .363
	for i in n:
		var a = Z * (i + .5) * .363
		timber(a - X * .767, a + X * .767, .221, .136, tint(deck, .96 + vary(.099)), WOOD)
		for s in [-1, 1]:
			rivet(a + X * s * .591 + UP * .076, .036, UP, STEEL)
			if i % 5 == 2:
				var q = a + X * s * .644
				timber(q - UP * 3.941, q - UP * .039, .184, .161, IRON, METAL)
				timber(q - UP * 1.39, q - UP * .2 + Z * .876, .12, .157, RUST, COPPER)
				timber(q - UP * 1.39, q - UP * .2 - Z * .876, .12, .157, RUST, COPPER)
	for s in [-1, 1]:
		var p = X * s * .449
		timber(p - UP * .197, p + Z * length0 - UP * .197, .168, .283, CAST, METAL)
		timber(p + UP * .118, p + UP * .118 + Z * length0, .109, .104, STEEL, METAL)
		timber(p + UP * .179, p + UP * .179 + Z * length0, .142, .051, Color("b2b7b0"), METAL)
	carriage = motion
	cart(Z * (length0 * .513 if motion else length0 * .816) + UP * .211, motion)
	carriage = false
	frame = Transform3D.IDENTITY


func east():
	var p = Vector3(6.736, .089, -3.981)
	ledge(p - UP * 1.99, Vector3(1.568, 0, 1.506), 3.581, CAST, CLIFF, 10)
	var mouth = p + UP * 1.051 + Z * .989
	block(mouth - UP * .196, Vector3(2.278, 2.199, 1.179), CINDER, .069)
	arch(mouth + Z * .47, 1.056, 1.057, .328, .883, RIM, 0., 13, COPPER)
	arch(mouth + Z * .543, .961, .964, .123, .902, GUN, 0., 13, METAL)
	for s in [-1, 1]:
		var a = mouth + X * s * 1.226
		block(a - UP * .503 + Z * .414, Vector3(.441, 1.391, 1.042), IRON, .069, METAL)
		lamp(a + Z * .999, 1.762)
		for j in range(3):
			block(a + Z * .472 - UP * (.338 * j + .039), Vector3(.504, .074, 1.094), BRASS, .023, COPPER)
		chimney(p + Vector3(1.513 * s, -1., -.756), .369, 3.632 + vary(.784))
	for j in range(-2, 3):
		block(
			mouth + Vector3(.269 * j, 1.29 - .077 * abs(j), 1.006),
			Vector3(.182, .209, .129),
			MOLTEN,
			.023,
			LAMP
		)
	viaduct(MINE_TRACK, MINE_YAW, MINE_TIES)
	for s in [-1, 1]:
		var rail = mouth + X * s * .961
		for k in 6:
			var a = rail - UP * .976 + Z * (.793 - k * .145)
			timber(a, a + UP * 1.289, .078, .056, tint(IRON, 1. - k * .1), METAL)
			timber(a + UP * 1.261, a + UP * 1.672 - X * s * .293, .071, .077, IRON, METAL)
			if k % 2 == 1:
				rivet(a + UP * .896, .049, Z, MOLTEN)
	for k in range(3):
		var q = Vector3(7.873 + k * .127, -1.761, .216 - k * .336)
		ledge(q, Vector3(.674, 0, .611), 2.141 + k * .282, CAST, LAVA, 8)
		scree(q + UP * (2.161 + k * .282), .463, STEEL, 6, LAVA)


# The furnace mouth has a working platform rather than a second railway.
# Open grating exposes the feed pipes, supported by riveted steel stringers.
func stoking_floor():
	for k in 3:
		var p = Vector3(-8.028 + .95 * k, -.261, .729)
		timber(p - Z * .481, p + Z * 1.246, .168, .219, CAST, METAL)
		timber(p - UP * 1.21, p + Z * 1.095, .154, .15, IRON, METAL)
	for s in [-1, 1]:
		var a = Vector3(-6.924, -.123, 1.316 + s * .516)
		timber(a - X * 1.166, a + X * 1.166, .152, .226, IRON, METAL)
		var q = a - UP * .369 - Z * .244 * s
		pipe([q - X * 1.031 - UP * 1.58, q - X * 1.031, q + X * 1.23, q + X * 1.23 - Z * 1.587], .131, RIM)
	for k in 24:
		var p = Vector3(-8.037 + .097 * k, .029, 1.319)
		timber(p - Z * .584, p + Z * .584, .057, .093, tint(GUN, 1. + vary(.126)), METAL)
		if k % 4 == 0:
			rivet(p + Z * .51 + UP * .053, .027, UP, BRASS)
			rivet(p - Z * .51 + UP * .053, .027, UP, BRASS)
	# Cut plate at the corner, connecting to the gears on the lower level.
	for i in 3:
		var p = Vector3(-5.663 + .301 * i, .075, 1.153)
		slab(p, .293, .216, 1.566, IRON, .022, 0., METAL)
		for s in [-1, 1]:
			rivet(p + Z * s * .568, .041, UP, BRASS)
	for s in [-1, 1]:
		var a = Vector3(-5.431, -.191, 1.147 + .636 * s)
		timber(a - X * .56, a + X * .606, .157, .264, CAST, METAL)
		timber(a - X * .46, a + X * .49 - UP * .879, .108, .142, GUN, METAL)
	for j in 5:
		var p = Vector3(-6.114, .021 - j * .073, 2.019 + .212 * j)
		slab(p, 1.018, .175, .207, IRON, .023, 0., METAL)
		timber(p - X * .491, p + X * .491, .052, .024, GUN, METAL)
	for s in [-1, 1]:
		var a = Vector3(-6.114 + s * .479, -.113, 1.912)
		var b = a + Z * 1.143 - UP * .393
		timber(a, b, .093, .139, CAST, METAL)
		for q in [a, b]:
			rod(q, q + UP * .572, .044, .044, BRASS, COPPER, 8)
		rod(a + UP * .572, b + UP * .572, .047, .047, BRASS, COPPER, 8)
	# Handrail returns only along the exposed edge.
	for i in 3:
		var p = Vector3(-8.048 + i * .671, .051, 1.867)
		rod(p - UP * .369, p + UP * .398, .048, .042, GUN, METAL)
		disc(p + UP * .385, UP, .065, .116, RIM, COPPER, 8)
		if i:
			for h in [.161, .395]:
				rod(p + UP * h, p + UP * h - X * .671, .035, .035, BRASS, COPPER, 7)
	# Return pipe meets a fixed valve housing, clear of the animated teeth.
	var foot = Vector3(-6.97, -1.652, 2.69)
	column(foot, .253, 2.053, IRON, METAL, 12)
	flange(foot + UP * 1.878, UP, .228, true)
	column(foot + UP * 2.024, .213, .164, RIM, COPPER, 10)


const MINE_TRACK = Vector3(6.755, .067, -3.34)
const MINE_YAW = -.042
const MINE_TIES = 10


# An iron turntable centred on the rail alignment. Hold the same sleeper
# height, gauge and rail profile right up to the pair of buffer stops.
func turntable():
	var track = Basis(UP, MINE_YAW)
	var p = MINE_TRACK + track.z * (MINE_TIES * .363 + 1.125)
	turn(p, [[.773, -2.09], [.831, -.547], [1.149, -.341], [1.186, -.176], [1.104, .008]], CAST, METAL, 24)
	hoop(p - UP * .172, UP, 1.183, .059, RIM, COPPER, 32)
	hoop(p + UP * .008, UP, 1.088, .056, BRASS, COPPER, 32)
	column(p, .993, .064, IRON, METAL, 24)
	for k in 20:
		var d = radial(k * PI / 10.)
		var a = p + d * 1.079
		rivet(a + UP * .053, .035, UP, CAST)
		if k % 2 == 0:
			timber(p + d * .349 + UP * .062, p + d * .966 + UP * .062, .049, .018, CAST, METAL)
			rivet(p + d * .916 + UP * .067, .035, UP, GUN)
	column(p + UP * .062, .321, .04, CAST, METAL, 12)
	flange(p + UP * .117, UP, .166)
	for side in [-1, 1]:
		var center = p + track.x * side * .449
		var a = center - track.z * 1.118
		var b = center + track.z * .961
		timber(a + UP * .118, b + UP * .118, .109, .104, STEEL, METAL)
		timber(a + UP * .179, b + UP * .179, .142, .051, Color("b2b7b0"), METAL)
		var stop = b - track.z * .099
		timber(stop - UP * .083, stop + UP * .369, .162, .12, IRON, METAL)
		disc(stop + UP * .316 - track.z * .106, track.z, .121, .123, RED, METAL, 10)
		disc(stop + UP * .316 - track.z * .189, track.z, .074, .053, BRASS, COPPER, 10)
	# Short fixed loading pad to the west, and a separate stair against the
	# southern edge so a disembarking crew can walk clear of the rails.
	for k in 4:
		var q = Vector3(5.211, .067, .738 + k * .349)
		slab(q, .718, .211, .344, IRON, .024, 0., METAL)
		rivet(q - X * .232, .041, UP, RIM)
		timber(q - X * .284 - UP * .959, q + X * .328 - UP * .137, .109, .147, CAST, METAL)
	# Route the crew around the turntable, outside the swept radius of the
	# rail stops. At the top, the catwalk meets the aperture from the south.
	for k in 7:
		var q = Vector3(5.361, .111 + .054 * k, 2.107 + .244 * k)
		slab(q, .794, .175, .234, IRON, .016, 0., METAL)
		for s in [-1, 1]:
			rivet(q + X * s * .304, .023, UP, BRASS)
		timber(q - X * .38 - Z * .089, q + X * .38 - Z * .089, .039, .014, RIM, COPPER)
	for s in [-1, 1]:
		var a = Vector3(5.361 + s * .363, -.035, 1.971)
		var b = a + Z * 1.79 + UP * .391
		timber(a, b, .132, .148, CAST, METAL)
		for t in [0., .5, 1.]:
			var leg = a.lerp(b, t)
			timber(leg - UP * 2.093, leg, .137, .139, CAST, METAL)
			if s == -1:
				rod(leg, leg + UP * .47, .052, .052, GUN, METAL, 7)
				flange(leg + UP * .409, UP, .046)
		if s == -1:
			rod(a + UP * .446, b + UP * .446, .031, .031, BRASS, COPPER, 8)
	for k in 9:
		var q = Vector3(5.081 + k * .262, .426, 4.112)
		slab(q, .253, .163, .758, tint(GUN, .873 + vary(.118)), .018, 0., METAL)
		rivet(q + Z * .298, .027, UP, RIM)
		if k % 4 == 0:
			var leg = q + Z * .317
			timber(leg - UP * 2.637, leg + UP * .363, .101, .12, CAST, METAL)
			if k:
				rod(leg + UP * .339 - X * 1.048, leg + UP * .339, .036, .036, BRASS, COPPER)
	for s in [-1, 1]:
		var a = Vector3(4.961, .221, 4.112 + .296 * s)
		timber(a, a + X * 2.34, .137, .163, CAST, METAL)

	# Flanged liner under the seams in the last row of checker plates.
	timber(Vector3(4.972, .276, 4.117), Vector3(7.269, .276, 4.117), .702, .091, CAST, METAL)


func paths():
	banks(Color("4e4351"), -.411)
	stoking_floor()
	turntable()
	for s in [-1, 1]:
		for j in 2:
			var p = Vector3(s * (8.39 + .518 * j), -.492, 2.412)
			pipe(
				[
					p - UP * 1.311,
					p + UP * 1.681,
					p - Z * 1.04 + UP * 2.049,
					p - Z * 3.17 + UP * 2.269,
					p - Z * 4.217 + UP * 1.631
				],
				.207 if j == 1 else .146
			)
		for j in 7:
			var q = Vector3(s * (7.671 + vary(.287)), -2.021, 2.36 + j * .932)
			ledge(q, Vector3(1.332, 0, 1.246), 1.367 + vary(.252), CAST, LAVA)
			scree(q + UP * 1.363, .721, GUN, 6, LAVA)
		for j in 3:
			var at = Vector3(5.487 * s, -.71, -4.66 + j * .713)
			ledge(at - UP * .916, Vector3(.792, 0, .82), .937, CAST, CLIFF)
	var pier = Vector3(-6.852, -.276, 3.898)
	slab(pier, 3.585, 1.69, 2.029, IRON, .058, 0., METAL)
	for sign0 in [-1, 1]:
		var q = pier + X * sign0 * 1.684
		timber(q - UP * .31, q + UP * 1.171, .213, .202, CAST, METAL)
		pipe(
			[
				q - UP * 1.3 + Z * .57,
				q + Z * .57 + UP * .736,
				q + Z * .269 + UP * 1.027,
				q + UP * 1.028 - Z * .64
			],
			.108
		)
	timber(pier - X * 1.361 + UP * .453, pier + X * 1.361 + UP * .453, .38, .468, CAST, METAL)
	timber(pier - X * 1.261 + UP * 1.231, pier + X * .126 + UP * 1.231, .473, .468, IRON, METAL)
	gear(Vector3(-7.36, .84, 4.298), .912, 18, -.434, true)
	gear(Vector3(-5.98, .20, 4.298), .608, 12, -.434 + PI + PI / 12., false)
	pipe(
		[
			Vector3(-7.932, -1.639, 2.69),
			Vector3(-7.932, 1.517, 2.69),
			Vector3(-7.339, 1.838, 2.69),
			Vector3(-6.965, 1.52, 2.69),
			Vector3(-6.97, .47, 2.69)
		],
		.195,
		BRASS
	)
	var at = Vector3(6.199, -.51, 5.797)
	chimney(at - UP * .97, .469, 1.257, false)
	column(at + UP * .338, .427, .054, MOLTEN, LIGHT, 12)
	pipe(
		[
			at - X * .463 - UP * .284,
			at - X * .751 + UP * .563,
			at - X * .362 + UP * .977,
			at + X * .072 + UP * .721,
			at + X * .072 + UP * .523
		],
		.164,
		RIM
	)
	vents.append(Vector4(at.x, at.y + .445, at.z, .193))
	for i in range(4):
		var q = Vector3(7.971 + i * .324, -1.611, 4.784)
		chimney(q, .173, 1.541 + .34 * i, false)


func forecourt():
	foundation_wall(false, METAL)
	for j in range(-4, 5):
		var q = Vector3(j * 1.059, -.784, 4.979)
		block(q, Vector3(1.017, 1.512, .224), IRON, .043, METAL)
		block(q + Z * .109, Vector3(.761, .967, .102), CAST, .02, METAL)
		for k in [-1, 0, 1]:
			var heat = q + UP * k * .243 + Z * .171
			timber(heat - X * .276, heat + X * .276, .082, .092, MOLTEN, LIGHT)
		for side in [-1, 1]:
			var a = q + X * .469 * side + Z * .156
			timber(a - UP * .79, a + UP * .682, .103, .094, RIM, COPPER)
			for k in range(4):
				rivet(a + UP * (k * .347 - .512) + Z * .058, .039, Z, STEEL)
	for sign0 in [-1, 1]:
		var q = Vector3(3.36 * sign0, -.615, 5.316)
		disc(q, Z, .491, .251, CINDER, METAL, 12)
		hoop(q + Z * .126, Z, .461, .071, BRASS, COPPER, 20)
		hoop(q + Z * .202, Z, .338, .069, CAST, METAL, 16)
		disc(q + Z * .268, Z, .274, .043, MOLTEN, LIGHT)
		for j in 8:
			var dir = X * cos(j * PI * .25) + UP * sin(j * PI * .25)
			rivet(q + Z * .177 + dir * .471, .046, Z, GUN)
		var r = Vector3(2.593 * sign0, -.975, 5.23)
		pipe(
			[
				r,
				r + Z * .941,
				r + Z * 1.195 - X * sign0 * .361,
				r - X * sign0 * 2.025 + Z * 1.195,
				r - X * sign0 * 2.353 + Z * .834,
				r - X * sign0 * 2.353
			],
			.128
		)
		for k in 4:
			var stone0 = Vector3((4.377 + vary(.241)) * sign0, -1.779, 5.689 + k * .72)
			ledge(stone0, Vector3(.836, 0, .639), .679 + vary(.182), GUN, LAVA)
			scree(stone0 + UP * .746, .71, COAL, 8, LAVA)
		for j in range(5):
			var b = q + Vector3(vary(.38), -.824, .94 + vary(.26))
			ledge(b - UP * .391, Vector3(.261, 0, .226), .454, Color("935448"), LAVA, 7)
		var valve = q + Vector3(.83 * sign0, .152, .666)
		pipe([valve - Z * .948, valve], .114)
		hoop(valve, Z, .293, .051, RED, COPPER, 18)
		for k in range(3):
			var v = Vector3(cos(k * PI / 3.), sin(k * PI / 3.), 0.) * .296
			rod(valve - v, valve + v, .037, .037, RIM, COPPER, 6)


func gallery():
	foundation_wall(true, METAL)
	for s in [-1, 1]:
		var p = Vector3(3.29 * s, -.336, -6.777)
		slab(p, 3.966, 1.845, 3.641, CAST, .072, 0., METAL)
		for k in range(4):
			timber(
				p - X * 2. + UP * (.379 * k) - Z * 1.112,
				p + X * 2. + UP * (.379 * k) - Z * 1.112,
				.167,
				.133,
				IRON,
				METAL
			)
		for k in range(3):
			var at = Vector3(3.346 * s, .145 + k * .166, -5.027 - k * .331)
			slab(at, 2.97, .661, .36, deck, .039, 0., METAL)
			for j in range(10):
				rivet(at + X * (j - 4.5) * .29, .034, UP, BRASS)
		for k in [-1, 1]:
			var q = p + X * k * 1.425
			column(q - UP * .874, .166, 3.332, CAST, METAL, 8)
			for j in range(7):
				column(q + UP * (.171 + j * .343), .197, .074, BRASS, COPPER, 8)
			lamp(q + UP * 2.446, 1.116)
			timber(q + UP * 1.114, q - X * k * 1.526 + UP * 2.319, .162, .154, IRON, METAL)
		timber(p + UP * 2.262 - X * 1.799, p + UP * 2.262 + X * 1.799, .261, .211, BRASS, COPPER)
	# The wagon's loaded travel stays inside the two gantries.
	viaduct(Vector3(-6.171, .374, -6.891), PI * .5, 34, true)
	for j in 4:
		var p = Vector3((j - 1.5) * 1.081, .051, -5.973)
		pipe([p - UP * 1.812, p, p - Z * .668 + UP * .179, p - Z * 2.679 + UP * .179], .164)


func mill(p, h, width):
	slab(p + UP * h, width, h, 1.881, CAST, .051, 0., METAL)
	for j in range(4):
		var q = p + X * (j - 1.5) * width * .214
		timber(q + Z * .964, q + Z * .964 + UP * h, .126, .166, GUN, METAL)
		for k in range(int(h / .821) - 1):
			block(
				q + Z * .993 + UP * (k * .824 + .439),
				Vector3(width * .128, .453, .087),
				FIRELIGHT,
				.017,
				LAMP
			)
	for k in 3:
		slab(
			p + UP * (h + .242 * k), width * (1.163 - .187 * k), .282, 2.102 - .37 * k, RIM, .036, 0., COPPER
		)
	chimney(p + X * width * .211 + UP * (h + .23), .134 * width, 1.561 + vary(.471), true)


func valley():
	sky()
	ridge(-26., 1.947, 1.43, Color("536084"), true)
	ridge(-19.71, 1.836, 1.012, Color("594b5d"), true)
	for s in [-1, 1]:
		for j in 9:
			var p = Vector3((2.82 + j * 1.581) * s, -2.315, -11.46 + vary(.739))
			ledge(p, Vector3(2.253, 0, 2.139), 3.226 + vary(1.082), CAST)
			if j % 3 == 0:
				mill(p + UP * 2.077, 2.47 + vary(1.13), 2.346)
		for k in 9:
			var p = Vector3(10.776 * s, -1.98, -8.87 + 2.172 * k)
			if k in [0, 3, 5, 8]:
				mill(p, 3.942 + vary(1.164), 2.06 + vary(.39))
			else:
				ledge(p, Vector3(1.671, 0, 1.828), 2.363 + vary(.647), Color("414259"), CLIFF)
				if k % 4 == 0:
					chimney(p + UP * 1.578, .363, 2.134)
			if k % 2:
				var q = p - X * s * 1.063
				pipe(
					[
						q + UP * 1.912,
						q + UP * 2.616 + Z * .677,
						q + UP * 2.612 + Z * 3.811,
						q + UP * .071 + Z * 4.482
					],
					.196
				)
		for j in 3:
			var q = Vector3(s * (5.96 + j * .942), -1.94, -7.771)
			chimney(q, .419, 4.24 + vary(1.13), j == 1)
		var hang = Vector3(8.1 * s, -1.76, -7.241)
		ledge(hang, Vector3(3.98, 0, 1.714), 1.93, CAST, LAVA)
		pipe(
			[
				hang + UP * 2.447,
				hang + UP * 3.267 + X * .768,
				hang + UP * 3.267 + X * 2.16,
				hang + UP * 1.314 + X * 2.77
			],
			.162,
			BRASS
		)
		for k in [-1, 1]:
			var c = Vector3(s * (4.661 + .527 * k), -1.831, -12.876)
			ledge(c, Vector3(1.223, 0, 1.659), 3.966 + vary(.115), GUN)
			var v = c + UP * 3.69
			ledge(v, Vector3(1.627, 0, 1.674), .566, SNOW_WHITE, SNOW)
	# The old winter road disappears under a masonry viaduct.
	var p = Vector3(0, .06, -13.67)
	for s in [-1, 1]:
		block(p + X * 3.697 * s - UP * .091, Vector3(1.686, 5.981, 1.881), CAST, .16)
		for k in range(4):
			slab(p + X * s * 3.661 + UP * (.034 + .743 * k), 1.761, .129, 1.99, GUN, .028, 0., METAL)
	arch(p, 2.872, 2.49, .392, 1.719, GUN, 0., 23)
	# Fill the two haunches between the arch and the load-bearing span.
	for side in [-1, 1]:
		for i in range(4):
			var x = 1.075 + i * .496
			var base = 2.633 * sqrt(1. - pow(x / 3.061, 2.))
			slab(p + X * x * side + UP * 2.827, .509, 2.939 - base, 1.412, CAST, .018)
	winter_crossing(p + UP * 3.257)


# The upper road joins the snow shelves above the lower ore railway.
# Keep both pipes outside the clear width, from the first tread to the last.
func winter_crossing(c):
	const EDGE = .809
	const HALF = 4.80
	const RUN = .268
	const RISE = .134
	slab(c - UP * .073, HALF * 2., .484, 1.844, IRON, .056)
	for j in range(16):
		slab(c + X * (.60 * j - 4.5), .594, .128, 1.827, tint(GUN, .94 + vary(.07)), .016, 0., METAL)
	for side in [-1, 1]:
		var rim = c + Z * EDGE * side
		for j in range(-6, 7):
			var post = rim + X * (.80 * j)
			column(post - UP * .048, .066, .569, BRASS, METAL, 6)
			column(post - UP * .015, .096, .126, IRON, METAL, 6)
		timber(rim - X * HALF + UP * .503, rim + X * HALF + UP * .503, .126, .114, RIM, COPPER)
		timber(rim - X * HALF + UP * .194, rim + X * HALF + UP * .194, .063, .053, IRON, METAL)
		var toe = c + X * side * (HALF + RUN * 6) - UP * RISE * 6
		# Both stairs are bedded into the cliff, with a short flat landing.
		ledge(toe + Vector3(.849 * side, -4.562, -.32), Vector3(2.774, 0., 2.193), 4.386, CAST)
		for j in range(6):
			var tread = c + X * side * (HALF + RUN * (j + .5)) - UP * RISE * (j + 1)
			slab(tread, RUN + .006, 1.387, 1.842, IRON if j % 2 else GUN, .022)
		slab(toe + X * side * .734, 1.482, .708, 1.88, IRON, .044)
		for edge in [-1, 1]:
			var a = c + Z * EDGE * edge + X * HALF * side
			var b = toe + Z * EDGE * edge
			for j in range(1, 3):
				column(a.lerp(b, j * .5) - UP * .103, .067, .613, BRASS, METAL, 6)
			timber(a + UP * .503, b + UP * .503, .117, .108, RIM, COPPER)
		# A dark entrance beneath the snow cap leads into the winter cut.
		var portal = toe + X * side * 1.162
		var head = portal + UP * .926
		block(head + X * side * .336 - UP * .132, Vector3(.602, 1.79, 1.694), CINDER, .092)
		arch(head, .778, .721, .206, .574, GUN, -side * PI * .5, 11)
		for edge in [-1, 1]:
			var spring = head + Z * edge * .884
			slab(spring + UP * .014, .589, 1.278, .244, GUN, .026)
			slab(spring + UP * .049, .674, .14, .336, RIM, .028, 0., COPPER)
		var shelf = portal + X * side * 1.167 - UP * 2.51
		ledge(shelf, Vector3(1.136, 0., 1.943), 4.386, CAST)
		ledge(shelf + UP * 4.08, Vector3(1.195, 0., 1.851), .434, SNOW_WHITE, SNOW)


func water():
	basin()
	for s in [-1, 1]:
		var p = Vector3(s * 3.36, -.615, 5.557)
		flow(
			[p, p + Z * .321 - UP * .043, p + Z * .612 - UP * .272, p + Z * .946 - UP * .884],
			[.359, .292, .249, .228]
		)
