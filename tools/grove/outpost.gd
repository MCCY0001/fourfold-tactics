extends "res://tools/grove/trees.gd"
## A disused lookout on the west approach. The roof sits on eight curved
## braces. The bronze outline of each shingle ends at a leaf point.
const CENTER = Vector3(-6.76, .59, -.74)
const SIDES = 8
const SHELL = Color("307780")
const SEAM = Color("dbab64")
const RAIL = Color("935633")
const SUNFISH = Color("efa32e")


func roof_point(bay, across, drop, lift = 0.):
	var angle = TAU * (bay + across * .5) / SIDES
	var lobe = 1. - absf(across)
	var radius = .047 + 1.35 * pow(drop, 1.59) + lobe * .34 * pow(drop, 4.1)
	var y = 3.21 - 1.73 * drop + .354 * drop * drop - .14 * pow(drop, 5.) * lobe + .092 * drop * absf(across)
	return CENTER + radial(angle) * radius + UP * (y + lift)


func roof():
	for bay in SIDES:
		var edge = []
		var rib = []
		var crest = []
		for j in 10:
			var t = j / 9.
			edge.append(roof_point(bay, -1., t, .031))
			rib.append(roof_point(bay, 0., t, .018))
			crest.append(roof_point(bay, -1. + 2. * t, 1., .012))
		curve(edge, .039, SEAM, METAL, 6, 1)
		curve(rib, .018, Color("93b9a2"), METAL, 5, 1)
		curve(crest, .041, SEAM, METAL, 6, 1)
		for j in 6:
			var u = j / 6.
			var v = u + 1. / 6.
			var tint0 = tint(SHELL, .78 + .054 * j + vary(.096))
			for k in 6:
				var a = k / 3. - 1.
				var b = a + 1. / 3.
				var dye = tint(tint0, 1. - absf(a) * .18 + vary(.057))
				var q0 = roof_point(bay, a, u)
				var q1 = roof_point(bay, b, u)
				var p0 = roof_point(bay, a, v, .028)
				var p1 = roof_point(bay, b, v, .028)
				quad(q0, q1, p1, p0, dye, TILE)
				var down = UP * (.02 if j < 5 else .095)
				quad(p0, p1, p1 - down, p0 - down, JADE, TILE)
				quad(q1 - UP * .09, q0 - UP * .09, p0 - UP * .09, p1 - UP * .09, BEAM, WOOD)
		for s in [-1, 1]:
			var frame = []
			for t in 5:
				frame.append(roof_point(bay, s * t * .25, 1., -.108))
			curve(frame, .066, BEAM, WOOD, 6, 1)
			# Echo the silhouette with pairs of inlaid leaf veins.
			for j in 3:
				var t = .52 + j * .132
				curve(
					[
						roof_point(bay, 0., t, .038),
						roof_point(bay, .39 * s, t + .062, .052),
						roof_point(bay, .66 * s, t + .129, .05)
					],
					.012,
					Color("82ac94"),
					METAL,
					4,
					2
				)
	var apex = CENTER + UP * 3.08
	column(apex, .164, .237, SEAM, METAL, 8, .49)
	for s in [-1, 1]:
		var tip = apex + Vector3(0, .48, 0)
		curve([apex + X * .085 * s, apex + Vector3(s * .108, .218, 0), tip], .032, SEAM, METAL, 5, 3)
	column(apex + UP * .09, .081, .234, Color("8ce9bf"), LAMP, 5, .05)


# Two narrow notches and a missing hem persist in silhouette when the wind stops.
func pennant(p, width, length0, yaw):
	var across = X.rotated(UP, yaw)
	var normal = Z.rotated(UP, yaw)
	var far = p + across * width
	rod(p - across * .104, far + across * .076, .026, .022, RAIL, WOOD)
	column(far, .053, .09, SEAM, METAL, 5, .2)
	var last = []
	for j in 7:
		var t = j / 6.
		var row = []
		var notches = [1., .89, .96, .71, .84, .95, .61, .98, .79]
		for k in 9:
			var u = k / 8.
			var q = p + across * (width * u + .127 * t) - UP * length0 * t
			q += normal * (.052 * sin(8.7 * u + t * 1.6) + .102 * t)
			if j == 6:
				q.y += length0 * (1. - notches[k]) * .55
			row.append(q)
			if k == 0 or j == 0:
				continue
			var a = k - 1
			var dye = Color("ffd473") if k in [1, 8] or j == 1 else SUNFISH
			panel(
				[last[a], last[k], row[k], row[a]],
				[normal, normal, normal, normal],
				[dye, dye, dye, dye],
				[Vector2(u - .125, t - .167), Vector2(u, t - .167), Vector2(u, t), Vector2(u - .125, t)],
				CLOTH,
				[(j - 1) / 6., (j - 1) / 6., t, t]
			)
		last = row


func watch():
	var p = CENTER
	column(p - UP * 2.48, .96, 1.48, ASH, STONE, 8, .87)
	column(p - UP * 1.03, .913, .138, CHALK, STONE, 8, .91)
	column(p - UP * .22, 1.28, .17, BEAM, WOOD, 16)
	column(p - UP * .079, 1.32, .035, BRONZE, METAL, 16)
	# Deck boards meet the polygonal rail at their actual chord lengths.
	for j in range(-6, 7):
		var z = .191 * j
		var x = sqrt(1.292 * 1.292 - z * z)
		timber(p + Vector3(-x, -.021, z), p + Vector3(x, -.021, z), .186, .085, tint(HONEY, 1. + vary(.075)))
	for j in SIDES:
		var dir = radial(TAU * (j + .5) / SIDES)
		var side = dir.cross(UP)
		var stem = p + dir * .957
		var head = stem + UP * 1.534
		var base = p + dir * .7 - UP * 1.13
		var outer = p + dir * 1.247 - UP * .135
		timber(base, stem - UP * .11, .187, .196, BEAM)
		timber(base + UP * .32, outer, .125, .16, RAIL)
		rod(stem, head, .083, .073, HONEY, WOOD, 8)
		for height in [.0, .29, 1.01, 1.41]:
			column(stem + UP * height, .109, .079, SEAM if height == .29 else RAIL, METAL, 8, .89)
		column(stem + UP * .067, .131, .122, BEAM, WOOD, 8, .74)
		var next = p + radial(TAU * (j + 1.5) / SIDES) * .957
		timber(head, next + UP * 1.534, .129, .155, BEAM)
		timber(head - UP * .18, roof_point(j + 1, -1., 1., -.139), .122, .137, RAIL)
		# Carved fork arches support the eave instead of floating trim.
		for s in [-1, 1]:
			var curve0 = [
				stem + UP * .85,
				stem + UP * 1.07 + dir * .046 + side * .05 * s,
				stem + UP * 1.34 + dir * .12 + side * .17 * s,
				stem + UP * 1.53 + dir * .3 + side * .32 * s
			]
			sweep(curve0, [.067, .055, .048, .092], HONEY, WOOD, 7, 4)
			curve(
				[
					stem + UP * .99,
					stem + UP * 1.26 + dir * .055 + side * .17 * s,
					stem + UP * 1.46 + side * .37 * s - dir * .101
				],
				.026,
				SEAM
			)
			curve(
				[head, head + UP * .113 + side * .23 * s, head + UP * .162 + side * .314 * s + dir * .307],
				.053,
				RAIL,
				WOOD
			)
		var foot = p + dir * 1.167
		column(foot, .066, .478, RAIL, WOOD, 7)
		column(foot + UP * .448, .081, .073, SEAM, METAL, 7, .65)
		if j != 1:
			var dst = next + (next - p) * .22
			timber(foot + UP * .361, dst + UP * .361, .082, .077, HONEY)
			timber(foot + UP * .12, dst + UP * .12, .047, .049, BEAM)
			for k in 3:
				var q = foot.lerp(dst, (k + 1.) * .25)
				rod(q + UP * .127, q + UP * .36, .022, .028, CHALK, WOOD, 5)
		if j in [2, 6, 7]:
			ivy(head + dir * .37 + UP * .17, .97 + j * .074, atan2(dir.x, dir.z), Color("bcdd94"))
	column(p, .236, .336, BEAM, WOOD, 8, .77)
	column(p + UP * .332, .34, .061, BRONZE, METAL, 12, 1.08)
	column(p + UP * .39, .325, .051, CHALK, METAL, 16, 1.06)
	column(p + UP * .438, .31, .009, Color("7ebbbc"), TILE, 16)
	# A thin crescent reflected in the lookout bowl, flanked by two ripples.
	for j in 2:
		var arc = []
		for i in 11:
			arc.append(p + UP * .452 + radial(i * .22 + .36) * (.213 + j * .047))
		curve(arc, .009 if not j else .005, Color("b2edec"), TILE, 4, 1)
	roof()
	pennant(p + Vector3(1.131, 1.454, .54), .602, 1.173, -.07)
	curve(
		[p + Vector3(.68, 1.44, .285), p + Vector3(1.144, 1.454, .54), p + Vector3(1.682, 1.45, .527)],
		.033,
		BRONZE
	)
	rope(p + Vector3(-.91, .95, .45), Vector3(-8.45, 2.89, 3.99), .28, .035, Color("d7a366"))
	var banner = Vector3(-8.34, 2.94, 5.016)
	rod(banner - X * .21, banner + X * 1.733 - UP * .651 - Z * 1.047, .068, .096, BEAM, WOOD)
	pennant(banner, .661, 1.26, -.18)
	rope(banner - X * .113, Vector3(-7.16, 3.12, 4.186), .081, .026, Color("dda95a"))
	for k in 3:
		var q = banner + X * (.74 + k * .115) - UP * (.235 + k * .048) - Z * (.344 + k * .076)
		rod(q, q - UP * .41, .016, .012, HONEY)
		slab(q - UP * .367, .119, .286, .062, CHALK, .016, .36 - k * .39, WOOD)
	for k in 5:
		var center = Vector3(-6.66, .058 + .104 * k, 1.16 - k * .19)
		slab(center, 1.17, .156, .235, HONEY, .016, 0., WOOD)
		for s in [-1, 1]:
			rod(center + X * .478 * s, center + X * .478 * s + UP * .018, .023, .021, BRONZE, METAL, 5)
	for s in [-1, 1]:
		timber(p + Vector3(.47 * s, -.74, 1.98), p + Vector3(.47 * s, -.126, .95), .14, .13, RAIL)
	# A curled strap, bronze ferrules and a small tube left by the falconer.
	var tag = p + Vector3(.889, .271, .784)
	rod(tag - UP * .12, tag + UP * .24, .071, .064, Color("9e4624"), WOOD)
	for h in [-.11, .10, .21]:
		column(tag + UP * h, .081, .038, SEAM, METAL)
	curve([tag, tag + Vector3(.05, .34, .041), tag + Vector3(.126, .23, -.07)], .014, BEAM, WOOD)
	for bay in [0, 2, 3]:
		var eave = roof_point(bay, 1., 1., -.122)
		column(eave - UP * .14, .039, .159, BRONZE, METAL, 6, .92)
		rod(eave - UP * .078, eave - UP * .354, .019, .008, HONEY, WOOD, 5)
		for s in [-1, 1]:
			sweep(
				[eave - UP * .169, eave - UP * .25 + X * s * .074, eave - UP * .37],
				[.014, .021, .009],
				SEAM,
				METAL,
				5
			)
		column(eave - UP * .391, .043, .057, Color("82bf98"), TILE, 6, .47)
	# The unused outer bays have started to green over along their seams.
	for pair in [[1, -.86, .953], [2, .79, .964], [3, -.69, .92], [0, .65, .82]]:
		var root = roof_point(pair[0], pair[1], pair[2], .052)
		mossy(root, .751)
		if pair[0] == 1:
			ivy(root + Z * .018, .58, .19, Color("b8d17a"))
