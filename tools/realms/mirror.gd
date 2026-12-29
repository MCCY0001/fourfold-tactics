extends "res://tools/realms/landscape.gd"
## Hundred Lamps. The kitchen has a veranda overlooking the pond. On the
## other bank, a second passage mirror sits beneath the old flowering tree.
## Coordinates: board at Y=0. The pond, moss paths and sill are separate levels.
const POOL_Y = -.58
const PORCELAIN = Color("e5e1cd")
const SLIDING_PAPER = 34
const SAND = 35
const RIDGE_TILE = 36
const MINT = Color("86ecd2")
const SAFFRON = Color("ffc47a")
const BLOOM = Color("ffdce1")
const PINK = Color("e5a6ae")
const SILVER = Color("bfddd5")
const LAPIS = Color("3c5067")
const IRIS = Color("385064")
const AZURE = Color("45848b")
const INK_STONE = Color("394756")
const BLUE_STONE = Color("778791")
const CHISEL = Color("b9c0b5")
const EVERGREEN = Color("507c66")
const LOTUS = Color("387166")
const CEDAR = Color("5f3827")
const OAK = Color("ad7252")
const BEAM_INK = Color("332c32")
const EAVE = Color("415060")
const TRIM = Color("956c45")
const LACQUER = Color("844428")
const VERMILION = Color("994628")
const REED = Color("acbe88")
const OLD_GOLD = Color("bb9555")


func fish_scale(p, x0, r):
	var a = p + x0 * r
	var side = Z.cross(x0).normalized()
	triangle(a + side * .123 * r, a - side * .123 * r, a + x0 * .193 * r, SILVER, METAL)
	triangle(a + side * .083 * r, a - side * .083 * r, a - x0 * .101 * r, GOLD, METAL)


func mirror(p, yaw, r):
	frame = Transform3D(Basis(UP, yaw) * Basis(X, -.198), p)
	hoop(O, Z, r, .051, BRONZE, METAL, 48, 7)
	hoop(Z * .027, Z, r * .938, .021, SILVER, METAL, 42)
	disc(-Z * .074, Z, r, .084, IRIS, TILE, 32)
	for j in 44:
		var a = j * TAU / 44.
		var b = (j + 1) * TAU / 44.
		var dir = X * cos(a) + UP * sin(a)
		var next = X * cos(b) + UP * sin(b)
		for point in [O, dir, next]:
			vertex(point * r * .936 + Z * .027, Z, Color.WHITE, POLISH, Vector2(point.x, point.y))
		if not j % 11:
			fish_scale(Z * .096, dir, r)
		if j % 11 == 0:
			rivet(dir * r + Z * .061, .027, Z, MINT)
	# Two tapering crescent arms carry the heavy ring.
	for s in [-1, 1]:
		var path = []
		var radii = []
		for j in 9:
			var t = j / 8.
			var angle = PI * (t * .831 - .486)
			var d = X * s * cos(angle) + UP * sin(angle)
			path.append(d * r * (1.041 + .064 * sin(t * PI)) + Z * (.061 + .037 * cos(t * TAU)))
			radii.append(.014 + .11 * r * pow(1. - t, .746))
		sweep(path, radii, AZURE, METAL, 8, 2)
		for j in [2, 4, 6]:
			var normal = (path[j + 1] - path[j - 1]).normalized()
			disc(path[j], normal, radii[j] * 1.119, .072, GOLD, METAL, 8)
		var knob = X * s * r * 1.09
		disc(knob, Z, r * .083, .219, BRONZE, METAL)
		hoop(knob + Z * .151, Z, .068, .015, SILVER, METAL, 12)
		for k in range(2):
			var end = knob + X * s * (.119 - .04 * k) + UP * (.079 + .09 * k)
			leaf(knob + Z * .111, end + Z * .091, .067, BLOOM if k % 2 else GOLD, METAL)
	frame = Transform3D.IDENTITY


func lotus(p, r, flower):
	for j in range(3):
		var a = p + radial(j * 2.39) * r * .576
		column(a, r * (.639 + vary(.124)), .037, tint(LOTUS, 1. + vary(.23)), LEAF, 9)
		for k in 5:
			var tip = a + radial(k * 1.17) * r * .453 + UP * .041
			timber(a + UP * .039, tip, .018, .012, Color("76bb86"), LEAF)
	if flower:
		var base = p + UP * .062
		for k in range(2):
			for j in 9:
				var dir = radial(j * .698 + k * .318)
				var size0 = r * (.718 - .223 * k)
				leaf(base, base + (dir + UP * (.514 + .541 * k)) * size0, .198 * r, PINK if k == 0 else BLOOM)
		column(base, .149 * r, .389 * r, SAFFRON, LAMP, 8, .51)


func hearth(p):
	# One little stove, a pair of bowls and the copper lid.
	turn(p, [[.38, .0], [.437, .079], [.423, .465], [.397, .523]], CEDAR, STONE, 9)
	disc(p + Z * .401 + UP * .237, Z, .163, .044, SAFFRON, LAMP, 8)
	turn(p + UP * .494, [[.33, 0], [.574, .167], [.509, .36], [.557, .405]], LAPIS, METAL, 12)
	column(p + UP * .904, .469, .029, Color("c57b3c"), HIDE, 12)
	for s in [-1, 1]:
		hoop(p + UP * .801 + X * s * .54, Z, .134, .028, GOLD, METAL, 12, 5)
	disc(p + Vector3(.576, .019, .351), UP, .324, .061, BRONZE, COPPER, 16)
	column(p + Vector3(.576, .048, .351), .069, .083, BEAM)
	for s in [-1, 1]:
		bowl(p + Vector3(.717 * s, .017, .78))


func bowl(p):
	turn(p, [[.111, 0], [.106, .046], [.174, .107], [.213, .227]], PORCELAIN, TILE, 12)
	column(p + UP * .219, .187, .012, CLAY, HIDE, 12)
	for i in 2:
		timber(
			p + Vector3(-.219, .246, i * .051), p + Vector3(.271, .261, i * .063 - .106), .018, .018, CEDAR
		)


func post(p, h, r = .06):
	timber(p, p + UP * h, r * 2, r * 2, CEDAR)
	block(p + UP * .084, Vector3(r * 2.5, .168, r * 2.5), INK_STONE, .015, METAL)
	block(p + UP * (h - .113), Vector3(r * 2.67, .083, r * 2.67), OAK, .012, WOOD)


func paper_lamp(p, r = .118, h = .391):
	var q = p - UP * h
	rod(p, q, .01, .01, TRIM, METAL, 6)
	turn(
		q,
		[[r * .761, -1.21 * r], [r, -.76 * r], [r, .72 * r], [.761 * r, 1.206 * r]],
		SAFFRON,
		SLIDING_PAPER,
		12
	)
	for s in [-1, 1]:
		column(q + UP * (r * 1.147 * s - .014), r * .826, .036, BEAM_INK, METAL, 10)
	for k in range(-2, 3):
		column(q + UP * (k * r * .341), r * 1.01, .009, OAK, WOOD, 12)
	rod(q - UP * r * 1.21, q - UP * r * 1.657, .016, .007, OLD_GOLD, HIDE, 6)


func garden_lamp(p, size0 = 1.):
	var base = frame
	frame = base * Transform3D(Basis.from_scale(Vector3.ONE * size0), p)
	turn(
		O,
		[[.23, -.093], [.255, .067], [.18, .132], [.11, .159], [.087, .47], [.22, .556], [.223, .611]],
		BLUE_STONE,
		STONE,
		8,
		PI / 8.
	)
	block(UP * .733, Vector3(.237, .257, .251), SAFFRON, .016, SLIDING_PAPER)
	for s in [-1, 1]:
		for t in [-1, 1]:
			var q = Vector3(.132 * s, .61, .126 * t)
			timber(q, q + UP * .275, .052, .048, INK_STONE, STONE)
	turn(UP * .878, [[.34, -.039], [.36, .026], [.209, .073], [.081, .145]], INK_STONE, STONE, 6)
	turn(UP * 1.018, [[.083, 0.], [.062, .067], [.022, .099]], CHISEL, STONE, 8)
	frame = base


# Broad planes with stepped courses and narrow ridges. The four hips converge
# on one short ridge rather than a point. Their wooden soffits rest on rafters.
func roof(p, half_w, half_d, lift, detail = true):
	var apex = maxf(.16, half_w - half_d)
	var ribs = 6 if detail else 3
	var feet = []
	var ridges = []
	for sx in [-1., 1.]:
		for sz in [-1., 1.]:
			feet.append(p + Vector3(half_w * sx, .047, half_d * sz))
			ridges.append(p + Vector3(apex * sx, lift, 0.))
	var edges = [[0, 2], [2, 3], [3, 1], [1, 0]]
	for e in edges:
		var a = feet[e[0]]
		var b = feet[e[1]]
		var c = ridges[e[1]]
		var d = ridges[e[0]]
		var out = ((a + b) * .5 - p).normalized()
		timber(a - UP * .07, b - UP * .07, .169, .128, BEAM_INK)
		timber(a - UP * .037 + out * .076, b - UP * .037 + out * .076, .041, .032, TRIM)
		quad(a - UP * .087, d - UP * .087, c - UP * .087, b - UP * .087, CEDAR, WOOD)
		for j in ribs:
			var t = float(j) / ribs
			var s = float(j + 1) / ribs
			var bottom = UP * (.035 - .084 * sin(t * PI))
			var top = UP * (.013 - .084 * sin(s * PI))
			var v0 = a.lerp(d, t) + bottom
			var v1 = b.lerp(c, t) + bottom
			var v2 = b.lerp(c, s) + top
			var v3 = a.lerp(d, s) + top
			var dye = tint(EAVE, .996 + .042 * (j % 2) + vary(.037))
			quad(v0, v1, v2, v3, dye, RIDGE_TILE)
			quad(v0 - UP * .032, v1 - UP * .032, v1, v0, INK_STONE, RIDGE_TILE)
		if detail:
			var n = ceili(a.distance_to(b) / .197)
			for j in n:
				var f = (j + .5) / n
				var foot = a.lerp(b, f)
				var head = d.lerp(c, f)
				curve(
					[foot + UP * .046, foot.lerp(head, .49) - UP * .057, head + UP * .019],
					.014,
					LAPIS,
					RIDGE_TILE,
					5,
					2
				)
				timber(foot - UP * .108, foot - out * .562 + UP * .021, .052, .056, OAK)
		curve([a + UP * .051, a.lerp(d, .467) - UP * .017, d + UP * .039], .054, LAPIS, RIDGE_TILE, 6, 3)
	timber(ridges[0] + UP * .069 - X * .084, ridges[3] + UP * .069 + X * .084, .166, .14, EAVE, RIDGE_TILE)
	for s in [-1., 1.]:
		var q = p + UP * (lift + .069) + X * s * (apex + .098)
		disc(q, X, .088, .046, INK_STONE, RIDGE_TILE, 8)
		disc(q + X * s * .028, X, .041, .015, OLD_GOLD, METAL, 8)


func screen_panel(p, width, h, shine):
	var hue = Color("f2b578") if shine else Color("a99574")
	block(p + UP * h * .5, Vector3(width, h, .051), hue, .004, SLIDING_PAPER if shine else TILE)
	for i in 5:
		var t = i * .25 - .5
		var q = p + X * t * width + Z * .037
		timber(q, q + UP * h, .035, .036, BEAM_INK if absf(t) > .4 else CEDAR)
	for j in 6:
		var q = p + UP * (j * h * .199) + Z * .04
		timber(q - X * width * .5, q + X * width * .5, .027, .022, CEDAR)
	slab(p + Z * .038 + UP * .143, width, .144, .05, CEDAR, .009, 0., WOOD)


# Flooring rests on transverse joists and piles. Only a few long planks
# extend over the water to make a viewing terrace.
func veranda(p, w, d, n):
	for j in n:
		var q = p + X * ((j + .5) / n - .5) * w
		timber(
			q - Z * d * .5 - UP * .051,
			q + Z * d * .5 - UP * .051,
			w / n - .009,
			.102,
			tint(OAK, .914 + vary(.081))
		)
	for s in [-1., 1.]:
		var a = p + Z * s * (d * .5 - .079)
		timber(a - X * w * .5 - UP * .174, a + X * w * .5 - UP * .174, .148, .18, CEDAR)
		timber(
			a - X * w * .5 + Z * s * .096 - UP * .082,
			a + X * w * .5 + Z * s * .096 - UP * .082,
			.052,
			.144,
			BEAM_INK
		)
		var count = maxi(2, ceili(w / 1.23))
		for j in count:
			var q = a + X * ((j / float(count - 1) - .5) * (w - .214))
			timber(q - UP * 1.85, q - UP * .18, .121, .138, BEAM_INK)
			column(q - UP * .408, .117, .094, INK_STONE, STONE, 8)


func lodge(p, yaw, w, h, d, entrance = false):
	var initial = frame
	frame = initial * Transform3D(Basis(UP, yaw), p)
	slab(-UP * .213, w + .221, 2.143, d + .29, INK_STONE, .059)
	veranda(Z * .313, w + .327, d + 1.062, ceili(w / .19))
	var front = d * .5 - .051
	for s in [-1, 1]:
		var at = X * s * w * .498
		slab(at + UP * (h - .086), .089, h - .072, d, Color("adab96"), .014)
		slab(at + UP * .409, .112, .41, d, CEDAR, .014, 0., WOOD)
		for j in 6:
			var q = at + Z * d * (j / 5. - .5)
			post(q, h, .048)
		var a = Z * s * front
		timber(a - X * (w * .5 + .371) + UP * h, a + X * (w * .5 + .371) + UP * h, .138, .168, CEDAR)
		timber(
			a - X * (w * .5 + .367) + UP * (h - .115),
			a + X * (w * .5 + .367) + UP * (h - .115),
			.143,
			.042,
			TRIM
		)
		for x in [-1., 1.]:
			var q = a + X * x * w * .473
			post(q, h, .071)
			timber(q + UP * (h - .45), q + UP * h + Z * s * .312, .079, .081, CEDAR)
	var wall = Z * (front - .127)
	slab(-Z * front + UP * (h - .058), w, h, .127, BEAM_INK, .016, 0., WOOD)
	for j in 4:
		var q = wall + X * (j - 1.5) * w * .247
		if entrance && j == 2:
			# One screen slides behind its neighbour, exposing a direct way
			# in, opposite the open section of the veranda.
			screen_panel(q - X * .241 * w - Z * .081, w * .241, h - .226, true)
			screen_panel(q - Z * d * .619, w * .281, h - .226, true)
			slab(q - Z * .691 + UP * .011, w * .246, .026, 1.254, Color("bea875"), .009, 0., HIDE)
			timber(q - X * w * .119, q + X * w * .119, .113, .056, OAK)
			continue
		screen_panel(q, w * .243, h - .211, j != 3)
	# Carved horizontal openings and narrow mullions bring the interior light
	# beneath a broad, quiet eave.
	for j in 22:
		var q = wall + X * ((j + .5) / 22. - .5) * w
		timber(q + UP * (h - .217), q + UP * (h - .066), .035, .056, CEDAR)
	for x in [-1., 1.]:
		var q = Vector3(x * w * .326, 0, front + .45)
		post(q, h * .92, .065)
		paper_lamp(q + UP * (h * .84) - X * x * .216, .137, .242)
	timber(
		Vector3(-w * .5 - .084, h * .898, front + .45),
		Vector3(w * .5 + .084, h * .898, front + .45),
		.103,
		.104,
		BEAM_INK
	)
	roof(UP * (h + .102) + Z * .145, w * .5 + .526, d * .5 + .583, .783)
	frame = initial


# A trained pine grows above the black rocks. Foliage sits in horizontal
# shelves of bent sprays. The trunk and each tier remain visible from above.
func needles(p, w, d, light):
	for i in range(5):
		var q = p + Vector3(vary(w * .34), vary(.091), vary(d * .28))
		var v = X.rotated(UP, vary(.53)) * w * (1.12 + vary(.151))
		var rise = Vector3(0, .431 + vary(.139), -.79).normalized() * d
		spray(q, v, rise, i % 2, tint(light, .93 + vary(.16)), .073)
	for i in 3:
		var q = p + Vector3(vary(.342 * w), -.069 + vary(.071), vary(.2 * d))
		spray(q, X.rotated(UP, vary(.521)) * w * .87, UP * d * .389, i % 2, tint(light, .691), .087)


func pine(p, scale0, sway):
	var initial = frame
	frame = initial * Transform3D(Basis.from_scale(Vector3.ONE * scale0), p)
	var spine = [
		Vector3(0, -.238, 0),
		Vector3(.041, .397, .027),
		Vector3(sway * .318, .774, .061),
		Vector3(sway * .261, 1.221, .082),
		Vector3(sway * .673, 1.71, -.103),
		Vector3(sway * .798, 2.241, -.144),
		Vector3(sway * .746, 2.917, -.021)
	]
	sweep(spine, [.261, .212, .166, .14, .112, .081, .034], Color("4d392f"), BARK, 8, 3, .79, .157)
	for j in 5:
		var q = radial(j * TAU / 5.) * (.541 + vary(.13))
		sweep([UP * .224, q * .49 + UP * .07, q - UP * .067], [.103, .084, .017], BEAM_INK, BARK, 6, 2)
	for i in 6:
		var base = spine[2 + int(i * .61)]
		var sign0 = 1. if i % 2 == 0 else -1.
		var len0 = 1.414 - .111 * i
		var dir = Vector3(sway * sign0, .0, vary(.486)).normalized()
		var head = base + dir * len0 + UP * (.31 + .041 * i)
		var branch = [
			base, base + dir * len0 * .57 + UP * .071, head - dir * .18 + UP * .044, head + UP * .131
		]
		sweep(branch, [.092 - .008 * i, .053, .038, .012], Color("584637"), BARK, 6, 2)
		for j in 2:
			var tip = head + Vector3(-j * dir.x * .512, .241 + .091 * j, j * .337 - .159)
			rod(branch[2], tip, .03, .016, Color("685242"), BARK, 5)
			needles(tip, 1.41 - .107 * i, .749, Color("72b1a4") if j else Color("67989b"))
	needles(spine.back(), 1.627, 1.167, Color("86beb1"))
	frame = initial


func moss_bank(p, w, d, rise, variation = .18):
	# One contour for the stone and the turf. Round the upper shoulder and
	# blend the moss down the same surface, rather than balancing two discs.
	var base = p + UP * rise
	var edge = []
	for i in range(13):
		var a = TAU * i / 13. + vary(.063)
		edge.append(radial(a) * Vector3(w, 0, d) * (1. + vary(variation)))
	var prior = []
	for row in [[1.023, -1.831], [1., -.381], [.962, -.176], [.874, -.04], [.66, .034], [.279, .071]]:
		var ring = []
		for v in edge:
			ring.append(base + v * row[0] + UP * (row[1] + vary(.039)))
		if not prior.is_empty():
			var turf = row[1] > -.13
			join(prior, ring, Color("547251") if turf else Color("49575b"), MOSS if turf else CLIFF)
		prior = ring
	cap(prior, Color("62825f"), MOSS)


func ripple_stone(p, w, h, d, moss = true):
	var f = Vector3(w, 0, d)
	ledge(p, f, h, Color("4b5b64"), CLIFF, 8, Vector3(vary(w * .217), 0, vary(d * .216)), .161)
	if moss:
		ledge(p + UP * (h * .957), f * .75, .066, Color("659472"), MOSS, 8)


func step(p, w, d, h = .402):
	# Only the worn cap catches moonlight. The darker natural foot merges
	# with the water. Keep the top almost level for the approaching foot.
	if h > .75:
		ledge(p - UP * h, Vector3(.91 * w, 0, .91 * d), h - .072, INK_STONE, CLIFF, 9, O, .084)
		ledge(p - UP * .142, Vector3(w, 0, d), .142, CHISEL, STONE, 9, X * .014, .088)
	else:
		ledge(p - UP * h, Vector3(w, 0, d), h, CHISEL, STONE, 8, X * .023, .083)


func reeds(p, h, count = 12):
	for i in count:
		var v = radial(i * 2.39)
		var base = p + v * h * vary(.136)
		leaf(
			base,
			base + h * (v * (.24 + vary(.162)) + UP * (.812 + vary(.273))),
			h * .052,
			tint(REED, .79 + vary(.232)),
			LEAF
		)


func bamboo(p, h):
	for j in 7:
		var base = p + Vector3(vary(.574), -.113, vary(.509))
		var top = base + Vector3(vary(.526), h * (1. + vary(.26)), vary(.445))
		var sections = 7
		rod(base, top, .057, .023, Color("718d59"), BARK, 7)
		for k in sections:
			var a = base.lerp(top, (k + .37) / sections)
			column(a, .057 - k * .003, .045, Color("95aa76"), HIDE, 6)
			if k > 2:
				var d = radial(j + k * 2.4)
				var tip = a + d * .416 + UP * .244
				rod(a, tip, .019, .008, EVERGREEN, BARK, 5)
				for l in 5:
					var dir = radial(j * 2.46 + l * .783) * (.443 + vary(.127)) + UP * vary(.279)
					leaf(tip, tip + dir, .069, Color("91b286"))


func west():
	# The hearth and scrolls are under the eave; the viewing slats project
	# beyond the sill. Their reflections are visible in the foreground pond.
	lodge(Vector3(-7.089, .227, -2.191), .163, 2.903, 1.738, 1.92, true)
	moss_bank(Vector3(-6.489, -.044, -.348), 1.676, 1.059, .064)
	veranda(Vector3(-6.991, .186, -.361), 2.908, 1.063, 16)
	for i in 2:
		var q = Vector3(-5.228, .175 - .07 * i, -1.553 + i * .67)
		slab(q, .731, 1.28, .646, tint(BLUE_STONE, .9 + vary(.22)), .027, .012 * i)
	# The mirror and hearth are on the far side of the porch. Leave the
	# open screen and the walking strip between the two rows of posts clear.
	var jamb = Vector3(-7.301, .909, -.452)
	mirror(jamb, .324, .537)
	for s in [-1, 1]:
		var q = jamb + X.rotated(UP, .324) * s * .606
		post(q - UP * .726, .775, .041)
		disc(q, Z.rotated(UP, .324), .066, .222, BRONZE, COPPER, 8)
	veranda(Vector3(-6.931, .133, .794), 2.864, 1.352, 16)
	frame = Transform3D(Basis.from_scale(Vector3.ONE * .646), Vector3(-7.724, .133, .768))
	hearth(O)
	frame = Transform3D.IDENTITY
	# Two shallow sills connect the room, the path and the playable paving.
	slab(Vector3(-5.417, .119, -.193), .569, .45, .748, BLUE_STONE, .039)
	slab(Vector3(-5.044, .069, -.193), .314, .45, .748, CHISEL, .033)
	moss_bank(Vector3(-8.859, -.027, -2.261), 1.817, 2.183, .29)
	bamboo(Vector3(-8.867, .214, -1.069), 3.733)
	garden_lamp(Vector3(-5.402, .09, .662), .674)

	# Threshold plank directly under the open screen, across the floor joints.
	timber(Vector3(-7.156, .147, -1.337), Vector3(-5.941, .147, -1.54), .592, .149, CEDAR)


func east():
	# A staggered path of moss shelves leaves a clear channel of dark water.
	moss_bank(Vector3(7.174, -.196, -2.43), 2.094, 1.729, .172)
	# A separate viewing alcove to the right of the stone path keeps its
	# entrance open. The route continues behind the mirror to the upper pond.
	var center = Vector3(7.026, .067, -1.154)
	ripple_stone(center - UP * .793, 1.044, .779, .897)
	ripple_stone(Vector3(8.241, -.678, -1.817), .613, 1.358, .748)
	turn(center, [[.716, -.387], [.739, .004], [.512, .083]], INK_STONE, STONE, 10)
	turn(center, [[.541, .077], [.541, .154], [.441, .209]], TRIM, METAL, 10)
	mirror(center + UP * .873, -.409, .631)
	for s in [-1, 1]:
		var q = center + X.rotated(UP, -.409) * .683 * s
		post(q - UP * .285, 1.221, .045)
		disc(q + UP * .873, Z.rotated(UP, -.409), .061, .19, TRIM, COPPER, 8)
	step(Vector3(6.802, .061, -.274), .42, .266, .934)
	step(Vector3(6.383, .011, -.084), .31, .247, .818)
	# One flowering tree, deliberately sparse enough to see its curved trunk.
	var root0 = Vector3(8.026, .139, -2.488)
	var high = root0 + Vector3(-.373, 2.642, .119)
	sweep(
		[root0 - UP * .382, root0 + Vector3(-.25, .594, .157), root0 + Vector3(.117, 1.411, .05), high],
		[.232, .194, .136, .062],
		CEDAR,
		BARK,
		9,
		3,
		.69,
		.111
	)
	for i in 7:
		var base = root0.lerp(high, .37 + .061 * i)
		var tip = high + Vector3(-1.716 + i * .462, .673 * sin(i * .782) + .413, .69 * cos(i * 2.33))
		var q = Vector3(lerpf(base.x, tip.x, .57), tip.y - .194, tip.z - .117)
		sweep([base, q - UP * .319, q, tip], [.084, .061, .033, .021], CEDAR, BARK, 7, 2)
		plume(tip, .952 + vary(.231), 0, Color("f0ccdc"), 5)
	for j in 6:
		fern(Vector3(7.191 + vary(.56), .057, -2.133 + vary(.319)), .623 + vary(.194), Color("88bcba"))
	for p in [Vector3(5.099, -.213, -.61), Vector3(7.947, -.224, -.328), Vector3(7.906, -.302, .531)]:
		ripple_stone(p - UP * .812, .429, .854, .491)
		reeds(p + UP * .037, .529)


func paths():
	# The west garden has a tea path. The open east landing serves the star gate.
	var bank = Vector3(-6.567, -.176, 2.954)
	moss_bank(bank, 1.891, 2.267, .154)
	moss_bank(Vector3(-7.614, -.114, 4.812), 1.612, 1.923, .174)
	var return_path = [
		Vector2(-6.081, 1.663),
		Vector2(-6.234, 2.111),
		Vector2(-6.25, 2.588),
		Vector2(-5.932, 2.954),
		Vector2(-5.416, 2.933),
		Vector2(-4.956, 2.798)
	]
	for j in return_path.size():
		var pos = return_path[j]
		var p = Vector3(pos.x, .089 + vary(.008), pos.y)
		step(p, .319 + vary(.024), .243 + vary(.019))
		if j in [1, 2]:
			var b = p - X * .726
			ripple_stone(b - UP * .279, .216, .295, .301)
			fern(b + Z * .176, .361, Color("8fcfa7"))
	pine(Vector3(-8.753, .044, 5.294), .893, -.814)
	garden_lamp(Vector3(-6.992, .083, 3.765), 1.08)
	for i in range(10):
		var q = Vector3(-8.107 + vary(.517), .021, 1.997 + i * .563)
		fern(q, .886 + vary(.294), Color("a8ceaa"))
	for j in 5:
		var q = Vector3(-5.289 + vary(.048), POOL_Y - .38, 2.104 + j * .856 + (0. if j == 0 else .746))
		ripple_stone(q, .396 + vary(.096), .998 + vary(.091), .567)
		reeds(q + UP * 1.022, .46 + vary(.187), 7)
	# Keep a clear tread all the way from the north bank to the landing.
	# Both the stone path and the star gate meet the deck on its open side.
	var path = [
		Vector2(5.974, -2.369),
		Vector2(5.817, -1.946),
		Vector2(5.654, -1.52),
		Vector2(5.614, -1.084),
		Vector2(5.692, -.651),
		Vector2(5.91, -.246),
		Vector2(6.019, .17),
		Vector2(6.052, .613),
		Vector2(5.882, 1.032),
		Vector2(5.633, 1.434),
		Vector2(5.513, 1.867),
		Vector2(5.489, 2.304)
	]
	for i in path.size():
		var p = Vector3(path[i].x, -.076 + .117 * cos(i * PI / 11.), path[i].y)
		step(p, .326 + vary(.037), .224, .919)
	# A dogleg on the water side. Go south, then turn to face the aperture.
	# The three treads enter at x=6.91, between the feet of the star gate.
	veranda(Vector3(5.438, -.071, 3.795), 1.181, 2.569, 8)
	veranda(Vector3(6.763, -.067, 4.439), 1.479, 1.281, 10)
	var rail = Vector3(5.013, -.071, 4.989)
	post(rail, .363, .044)
	timber(rail + UP * .318, rail + X * .858 + UP * .318, .063, .067, TRIM)
	post(rail + X * .858, .363, .045)
	# A landing one full tread beyond the foot of the steps. Keep the
	# board-side lane open from the stone walk to the front of the shrine.
	for j in 3:
		var a = Vector3(6.91, .094 + j * .121, 4.316 - j * .176)
		slab(a, .744, .857, .18, tint(BLUE_STONE, 1. + .09 * j), .022)
		timber(a - X * .366 + Z * .065, a + X * .366 + Z * .065, .031, .022, TRIM)
	# A low stone shore underneath the bamboo roots prevents a straight bank.
	for j in 10:
		var q = Vector3(7.779 + vary(.353), -.683, .652 + j * .625)
		ripple_stone(q, .396 + vary(.126), .604 + vary(.323), .471, j % 3 != 0)
		if j % 2 == 1:
			fern(q + UP * .639, .647, Color("bae0ba"))
	var gate = Vector3(6.91, -.148, 3.31)
	turn(gate, [[1.006, -1.19], [.963, -.164], [.937, -.071], [.912, .082]], INK_STONE, STONE, 12)
	moss_bank(Vector3(9.117, -.191, 1.462), 1.658, 2.941, .119)
	moss_bank(Vector3(8.674, -.185, 4.193), 1.612, 2.748, .297)
	bamboo(Vector3(9.062, .083, 2.546), 3.276)
	for j in range(8):
		var q = Vector3(8.349 + vary(.344), POOL_Y - .333, -2.016 + j * 1.03)
		ripple_stone(q, .549 + vary(.156), .79 + vary(.371), .684, j % 4 != 0)
		reeds(q + UP * .841, .609 + vary(.116))
	for j in 7:
		var q = Vector3((6.781 if j > 3 else 5.077) + vary(.073), POOL_Y, -2.874 + .712 * j)
		if j in [0, 1, 3, 6]:
			ripple_stone(q - UP * .379, .322, .561 + vary(.228), .327)
		else:
			lotus(q + UP * .019, .23, j == 4)
	for s in [-1., 1.]:
		for j in 9:
			var q = Vector3(s * (10.617 + vary(.53)), POOL_Y - .611, -7.133 + 2.251 * j)
			if j in [2, 3, 4]:
				q.x += s * 1.411
			ripple_stone(q, 1.961, 1.051 + vary(.452), 1.616)
			fern(q + UP * 1.058, 1.372, Color("9ad0c6"))
			if j % 2 == 0:
				pine(q + UP * .961, .923 + vary(.17), -s * .761)
			elif j < 6:
				bamboo(q + UP * .87, 3.537)


func forecourt():
	# One narrow moon-viewing landing over the still water and a rake garden.
	# The terrace connects to the board. It is deliberately off-centre.
	foundation_wall(false)
	for j in range(-6, 7):
		var q = Vector3(j * .753, -.174, 4.992)
		block(q - UP * .077, Vector3(.742, .526, .243), tint(BLUE_STONE, .961 + vary(.079)), .039, STONE)
		block(q + UP * .142, Vector3(.746, .093, .247), CHISEL, .017, STONE)
	var sill = Vector3(-2.573, .038, 5.662)
	veranda(sill, 2.913, 1.614, 24)
	for k in range(23):
		var q = sill + X * (k - 11) * .117
		rod(
			q - Z * .771 + UP * .009,
			q + Z * .78 + UP * .009,
			.042,
			.042,
			tint(Color("c7ac80"), .937 + vary(.08)),
			WOOD,
			6
		)
	for s in [-1, 1]:
		var q = sill + X * s * 1.411
		timber(q - Z * .785 + UP * .027, q + Z * .816 + UP * .027, .103, .078, CEDAR)
		timber(q + Z * .681 - UP * .557, q + Z * .681 + UP * .227, .101, .111, BEAM_INK)
		block(q + Z * .681 + UP * .226, Vector3(.126, .047, .132), OLD_GOLD, .006, METAL)
	var left = Vector3(-4.988, POOL_Y - .563, 6.496)
	ripple_stone(left, .759, 1.337, .684)
	garden_lamp(left + UP * 1.329, .837)
	reeds(left + UP * .804 + Z * .768, .589)
	for k in 4:
		var q = Vector3(3.731 + vary(.326), POOL_Y - .63, 5.287 + .574 * k)
		ripple_stone(q, .881 + vary(.179), 1.076 + vary(.36), .716)
		reeds(q + UP * .992, .527 + vary(.167))
	for k in 4:
		var p = Vector3(2.844 + vary(.71), POOL_Y + .027, 5.74 + k * .548)
		lotus(p, .381 + vary(.077), k % 2 == 1)
	for j in 3:
		var place = Vector3(-.844 + .666 * j, POOL_Y - .231, 5.465 + .523 * j)
		ripple_stone(place, .327, .37, .216, false)


func gallery():
	# The third row has a cushion and a bowl left for Ling. Only the western
	# side rises into seating. At the opposite corner the water meets stone.
	foundation_wall(true)
	for k in range(3):
		var a = Vector3(-2.817, .128 + .153 * k, -5.076 - .421 * k)
		slab(a, 3.986, 1.17 + .16 * k, .453, INK_STONE, .032)
		timber(a - X * 2. + UP * .051, a + X * 2. + UP * .051, .446, .1, OAK)
		timber(a - X * 2. + Z * .198 - UP * .046, a + X * 2. + Z * .198 - UP * .046, .061, .076, CEDAR)
		if k == 2:
			bowl(a + UP * .105 - X * .296)
			slab(a + X * .218 + UP * .146, .529, .056, .375, Color("57666f"), .032, .028, HIDE)
	var q = Vector3(-3.081, .047, -6.51)
	veranda(q, 3.397, 1.07, 18)
	for k in range(5):
		var a = q + Vector3(-1.613 + .802 * k, 0, -.437)
		post(a, .652, .063)
		if k < 4:
			timber(a + UP * .59, a + UP * .59 + X * .806, .065, .09, CEDAR)
		if k == 0 or k == 4:
			paper_lamp(a + UP * .629 + Z * .131, .112, .197)
	var edge0 = Vector3(3.087, -.066, -5.816)
	ledge(edge0 - UP * 1.086, Vector3(2.085, 0, 1.025), 1.079, Color("adb3a5"), SAND, 13, O, .066)
	for j in 6:
		var a = Vector3(4.354 + vary(.492), -.89, -5.384 - j * .499)
		ripple_stone(a, .496 + vary(.174), .896 + vary(.457), .611)
		if j in [0, 4]:
			reeds(a + UP * .898, .379)
	garden_lamp(Vector3(2.173, .017, -5.978), 1.128)
	ripple_stone(Vector3(3.044, -.147, -5.766), .621, .861, .449)
	reeds(Vector3(3.261, .028, -5.287), .418)
	for j in 4:
		var a = Vector3(-.399 + .532 * j, -.004 - .115 * j, -5.071 - j * .234)
		step(a, .34, .268, .647)
	for j in 5:
		var a = Vector3(-3.35 + vary(.752), POOL_Y + .023, -7.268 - j * .334)
		lotus(a, .264, j == 1)


func wall(p, w, yaw, h):
	var initial = frame
	frame = initial * Transform3D(Basis(UP, yaw), p)
	slab(UP * h, w, h + .537, .303, Color("afb6ad"), .038)
	slab(UP * .241, w + .113, .76, .419, INK_STONE, .035)
	timber(Vector3(-w * .53, h + .031, 0), Vector3(w * .53, h + .031, 0), .48, .122, BEAM_INK)
	for s in [-1, 1]:
		var a = Vector3(0, h + .111, s * .142)
		timber(a - X * w * .529, a + X * w * .529, .336, .06, EAVE, RIDGE_TILE, s * .371)
	for j in 5:
		var q = Vector3(-w * .488 + j * .244 * w, 0, .143)
		timber(q, q + UP * (h + .011), .143, .106, CEDAR)
	frame = initial


func valley():
	sky()
	# Three distant hill silhouettes overlap the upper edge of the pond.
	for k in range(3):
		var z = -29. + 3.9 * k
		var prior = Vector3.ZERO
		for j in range(-29, 30):
			var x = j * .887
			var h = 5.866 - 1.573 * k + .906 * sin(x * .311 + k * 3.7) + .553 * sin(x * .744 + k) + vary(.217)
			var apex = Vector3(x, h, z)
			if j > -29:
				quad(Vector3(prior.x, -3., z), Vector3(x, -3., z), apex, prior, Color("364f64"), 37 + k)
			prior = apex

	# Low, dark tree islands leave a gap from the viewing gallery through to
	# the moon. The view from the water should still read beyond the last wall.
	for s in [-1, 1]:
		for j in 7:
			var p = Vector3((5.166 + 1.811 * j) * s, -1.863, -15.248 + vary(.748))
			var h = 1.936 + vary(.671)
			ledge(p, Vector3(1.944, 0, 2.735), h, INK_STONE, CLIFF, 9)
			for k in range(3):
				var base = p + UP * h + X * vary(.944) + Z * vary(.717)
				var crown = base + UP * (2.066 + vary(1.618))
				rod(base - UP * .441, crown, .233, .037, BEAM_INK, BARK, 6)
				cluster(crown, 1.629 + vary(.582), Color("4a797c"), 4)
				cluster(crown - UP * .922 + X * .41, 1.192, Color("436c70"), 3)
		for k in range(8):
			var q = Vector3((9.47 + vary(1.293)) * s, -.689, -13.54 + 1.894 * k)
			if k >= 6:
				q.x = s * maxf(10.59, absf(q.x))
			moss_bank(q, 2.588, 2.153, .884)
			if k % 2 == 0:
				var top = q + UP * (3.221 + vary(1.081))
				rod(q, top, .22, .119, CEDAR, BARK)
				cluster(top, 1.776, Color("558481"), 6)
	for j in 4:
		var q = Vector3(-6.981 + .889 * j, -.729, -9.806 - .301 * j)
		moss_bank(q, 1.29, 1.44, .644)
		if j % 2 == 0:
			garden_lamp(q + UP * .69, .842)
		else:
			reeds(q + UP * .73, .667, 9)
	# A single roofed lodge on the far bank, aslant to the water. A tile-capped
	# plaster wall behind the old pine screens the view into the lantern court.
	lodge(Vector3(5.691, .144, -9.864), -.309, 4.926, 1.743, 2.229)
	wall(Vector3(8.859, -.029, -7.76), 4.578, -1.183, 1.387)
	wall(Vector3(-6.777, .052, -7.893), 4.911, .381, 1.532)
	moss_bank(Vector3(-6.378, -.251, -6.239), 1.999, 2.072, .399)
	pine(Vector3(-6.472, .153, -6.471), 1.409, .822)
	bamboo(Vector3(-7.799, .063, -6.533), 3.554)
	moss_bank(Vector3(7.284, -.316, -6.628), 2.164, 1.696, .421)
	pine(Vector3(7.623, .168, -6.429), 1.112, .644)
	ripple_stone(Vector3(2.982, -.866, -9.181), 1.143, 1.013, 1.206)
	pine(Vector3(3.263, .122, -9.591), .602, -.85)
	for j in 7:
		var a = Vector3(-3.786 + vary(.731), POOL_Y - .421, -8.342 - j * .761)
		ripple_stone(a, .879 + vary(.237), .672 + vary(.385), .919)
	for j in 5:
		var q = Vector3(3.687 - .38 * j, POOL_Y - .633, -8.313 - .881 * j)
		ripple_stone(q, .86, .884 + vary(.252), .798)
		if j == 1:
			garden_lamp(q + UP * 1.017, .787)
	disc(Vector3(-.663, 1.739, -17.287), Z, 1.307, .037, Color("fff4d3"), MOON, 64)


func water():
	var r = 33.
	quad(
		Vector3(-r, POOL_Y, -r),
		Vector3(-r, POOL_Y, r),
		Vector3(r, POOL_Y, r),
		Vector3(r, POOL_Y, -r),
		Color.WHITE,
		POOL
	)
