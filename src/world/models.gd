extends RefCounted
# Batch cuboids into one MultiMesh per actor for inexpensive 3D silhouettes.
var cubes = []
var rng = RandomNumberGenerator.new()
var gold = "ffc54a"
var dark = "30223a"
var iron = "96b1d2"
var light = "fff3cc"
var team = "2485fc"
var trim = "113a94"
var skin = "ffb979"


func box(x, y, z, w, h, d, c, angle = 0.0):
	var basis = Basis(Vector3.BACK, angle) * Basis.from_scale(Vector3(w, h, d))
	cubes.append([Transform3D(basis, Vector3(x, y, z)), Color(c)])


var lacquer = ShaderMaterial.new()


func _init():
	lacquer.shader = preload("res://shaders/enamel.gdshader")


func make():
	var geom = BoxMesh.new()
	geom.material = lacquer
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = geom
	mm.instance_count = cubes.size()
	for i in cubes.size():
		mm.set_instance_transform(i, cubes[i][0])
		mm.set_instance_color(i, cubes[i][1])
	var instance = MultiMeshInstance3D.new()
	instance.multimesh = mm
	cubes.clear()
	return instance


func ground(rocks, space, biome = 0):
	rng.seed = 4325
	for z in 81:
		var x = (z % 9 - 4) * space.x
		var y = (int(z / 9) - 4) * space.y
		if z in rocks:
			if biome == 1:
				for n in 7:
					var a = TAU * n / 7.
					var height = rng.randf_range(.24, .56)
					box(
						x + .226 * cos(a),
						height * .5,
						y + .20 * sin(a),
						.183,
						height,
						.171,
						["63b3f0", "4083cc", "b3e3ff"][n % 3],
						-.18 * cos(a)
					)
					box(x + .255 * cos(a), height, y + .20 * sin(a), .14, .088, .145, "dbfaff")
				box(x, .34, y, .212, .68, .219, "68ceff")
				box(x, .7, y, .141, .108, .138, "f0ffff")
				continue
			if biome == 2:
				for n in 4:
					var w = .771 - .12 * n
					box(x, .06 + n * .133, y, w, .136, w * .85, ["9b5129", "d88a43", "a76531", "f6bb62"][n])
				box(x, .57, y, .22, .094, .18, "24767f")
				for j in 6:
					box(x + cos(j) * .37, .045, y + sin(j) * .332, .115, .094, .114, "ac6d37")
				continue
			if biome == 3:
				box(x, .057, y, .73, .108, .60, "474161")
				box(x, .126, y, .61, .064, .54, "998bb5")
				for j in [-1, 0, 1]:
					var h = .69 - .25 * abs(j)
					var px = x + .22 * j
					box(px, h * .5, y, .184, h, .25, "403359")
					box(px, h, y, .154, .088, .23, "d787fa")
					box(px, h - .167, y + .127, .08, .076, .04, "ffbcff", PI / 4.)
				continue
			for j in 17:
				var a = j * TAU / 17
				var px = x + cos(a) * rng.randf_range(0.24, 0.39)
				var py = y + sin(a) * rng.randf_range(0.23, 0.34)
				box(px, 0.025, py, 0.08, 0.068, 0.097, "709431" if j % 2 else "a4ba49")
				if j % 5 == 1:
					box(px, 0.077, py, 0.043, 0.05, 0.048, "ffe889")
			for j in 14:
				var dx = rng.randf_range(-0.28, 0.28)
				var dy = rng.randf_range(-0.251, 0.251)
				var height = 0.62 - abs(dx) - abs(dy)
				box(
					x + dx,
					height * 0.5,
					y + dy,
					0.275,
					height,
					0.244,
					["85796b", "968878", "c9bda6", "938875"][rng.randi() % 4]
				)
				if j % 4 == 0:
					box(x + dx, height, y + dy, 0.19, 0.045, 0.146, "789639")
	if biome != 0:
		return make()
	# Grass and wildflowers grow across the last playable file onto the two paths.
	for sign_x in [-1, 1]:
		for j in 24:
			var x = sign_x * rng.randf_range(4.49, 4.75)
			var y = rng.randf_range(-3.16, 3.15)
			if abs(y) < 1.5:
				continue
			for k in 4:
				box(
					x + k * 0.031,
					0.02,
					y,
					0.027,
					rng.randf_range(0.04, 0.15),
					0.039,
					"659336" if k % 2 else "9ebe40"
				)
			if j % 3 == 0:
				box(x + 0.04, 0.098, y, 0.066, 0.061, 0.066, "ffe657" if j % 2 else "ae91ef")
	return make()


func building(k):
	if k == 11:
		for row in 3:
			for j in 3:
				box(
					(j - 1) * 0.27,
					0.096 + 0.17 * row,
					0,
					0.26,
					0.164,
					0.47,
					["827980", "b5aba1", "9d9592"][(j + row) % 3]
				)
		for j in [-1, 0, 1]:
			box(j * 0.3, 0.57, 0, 0.18, 0.14, 0.49, "e2d2ae")
		box(0, 0.32, 0.248, 0.17, 0.34, 0.05, team)
		return
	var h = 0.48 if k == 9 else 0.68
	box(0, 0.058, 0, 0.86, 0.116, 0.76, "70606a")
	box(0, h / 2, 0, 0.68, h, 0.59, "d1bba0")
	for j in [-1, 1]:
		box(0.31 * j, h / 2, 0.293, 0.1, h, 0.095, "998375")
		box(0.23 * j, h * 0.6, 0.312, 0.07, 0.134, 0.055, dark)
		box(0.23 * j, h * 0.6, 0.337, 0.045, 0.1, 0.027, gold)
	box(0, 0.17, 0.306, 0.24, 0.33, 0.05, "4a2b26")
	box(0, 0.15, 0.34, 0.15, 0.29, 0.03, "85533b")
	box(0, h, 0, 0.84, 0.12, 0.75, "644234")
	if k == 9:
		for j in 4:
			box(
				0, 0.568 + j * 0.076, 0, 0.88 - 0.19 * j, 0.095, 0.75 - j * 0.02, team if j % 2 == 0 else trim
			)
		box(0.055, 0.96, 0, 0.038, 0.41, 0.039, gold)
		box(0.2, 1.075, 0, 0.28, 0.153, 0.06, team)
		box(0.185, 1.074, 0.03, 0.063, 0.066, 0.022, gold)
	else:
		for j in [-1, 1]:
			for l in [-1, 1]:
				box(j * 0.32, h + 0.11, l * 0.27, 0.16, 0.17, 0.16, "b8aaa4")
		box(0, 0.836, 0, 0.32, 0.255, 0.31, team)
		box(0.16, 0.99, 0, 0.74, 0.055, 0.053, "5a351c")
		box(0.16, 1, 0, 0.055, 0.061, 0.69, "99572c")
		box(0.49, 0.99, 0, 0.12, 0.08, 0.104, iron)


func person(k, w):
	var hero = k == 12
	var horse = k == 6
	var dy = 0.25 if horse else 0.0
	if horse:
		for a in [-1, 1]:
			for b in [-1, 1]:
				box(0.21 * a, 0.16, 0.127 * b, 0.086, 0.32, 0.091, "9a6543")
		box(0, 0.35, 0, 0.74, 0.254, 0.317, "e7cba4")
		box(0.31, 0.57, 0, 0.21, 0.37, 0.26, "fff1c2")
		box(0.42, 0.69, 0, 0.33, 0.17, 0.25, "c89566")
		box(0.37, 0.721, 0.13, 0.048, 0.05, 0.038, dark)
	for j in [-1, 1]:
		box(j * 0.106, 0.114 + dy, 0, 0.142, 0.217, 0.21, dark)
		box(j * 0.106 + 0.022, 0.061 + dy, 0.022, 0.16, 0.105, 0.23, "593632")
	# cape, tunic, belt, pauldrons
	for n in 4:
		box(
			-0.187 - n * 0.073,
			0.51 + dy - n * 0.079,
			0,
			0.132,
			0.18,
			0.325 + 0.025 * n,
			team if n < 3 else trim
		)
	box(0, 0.363 + dy, 0, 0.337, 0.349, 0.31, trim)
	box(0, 0.33 + dy, 0, 0.349, 0.075, 0.343, "623a2d")
	box(0.09, 0.33 + dy, 0.18, 0.097, 0.078, 0.033, gold)
	for j in [-1, 1]:
		box(-0.021, 0.482 + dy, j * 0.181, 0.242, 0.148, 0.147, iron if k not in [5, 8] else team)
		box(-0.021, 0.429 + dy, j * 0.181, 0.248, 0.045, 0.151, gold)
	box(0, 0.55 + dy, 0, 0.43, 0.103, 0.43, team)
	var hair = "71331e" if hero else ("8898b7" if k in [4, 6] else team)
	var head = 0.746 + dy
	box(-0.028, head, 0, 0.473, 0.354, 0.451, hair)
	box(0.083, head - 0.049, 0.068, 0.358, 0.264, 0.359, skin)
	box(0.246, head - 0.035, 0.12, 0.046, 0.114, 0.062, dark)
	box(0.154, head - 0.039, 0.249, 0.049, 0.112, 0.031, dark)
	box(0.177, head - 0.043, 0.254, 0.016, 0.051, 0.028, light)
	box(0.18, head + 0.043, 0.255, 0.121, 0.028, 0.044, "5d2d26")
	box(-0.056, head, 0.193, 0.117, 0.163, 0.12, skin)
	box(0.016, head + 0.124, 0, 0.523, 0.116, 0.508, hair)
	if hero:
		for n in 3:
			box(
				-0.16 + n * 0.131,
				head + 0.18,
				0.037,
				0.14,
				0.092 + 0.046 * (n % 2),
				0.41,
				"91421e" if n == 1 else "ac5025"
			)
		for a in range(4):
			box(-0.271 + a * 0.068, head + 0.155, 0.21, 0.074, 0.077 + (a % 3) * 0.06, 0.137, "a35423")
		box(0.02, head + 0.101, 0, 0.542, 0.054, 0.531, gold)
		for j in [-1, 1]:
			box(0.243, head + 0.178, 0.193 * j, 0.068, 0.142, 0.082, gold)
		box(0.19, head + 0.111, 0.271, 0.077, 0.089, 0.04, team)
		if team == "e7333b":
			box(0.126, head - 0.177, 0.119, 0.307, 0.102, 0.327, "663022")
			box(0.05, head + 0.209, 0, 0.368, 0.103, 0.361, team)
	elif k in [4, 6]:
		box(0, head + 0.207, 0, 0.308, 0.111, 0.155, team)
		box(-0.142, head + 0.256, 0, 0.209, 0.097, 0.118, trim)
		box(0.224, head - 0.096, 0.216, 0.144, 0.125, 0.123, iron)
	elif k == 8:
		for j in 4:
			box(-0.044 * j, head + 0.16 + j * 0.093, 0, 0.62 - j * 0.159, 0.099, 0.62 - j * 0.159, trim)
		box(0.193, head - 0.186, 0.149, 0.17, 0.217, 0.218, light)
	else:
		box(-0.09, head + 0.201, 0, 0.33, 0.079, 0.33, trim)
	box(0.198, 0.414 + dy, 0.197, 0.178, 0.127, 0.141, "75482e")
	if k == 4:
		box(0.235, 0.36, 0.272, 0.361, 0.456, 0.098, gold)
		box(0.235, 0.36, 0.33, 0.295, 0.386, 0.042, team)
		box(0.235, 0.36, 0.36, 0.068, 0.236, 0.026, gold)
		box(0.235, 0.396, 0.36, 0.192, 0.068, 0.026, gold)
	elif k == 8:
		box(0.37, 0.461, 0.2, 0.067, 0.913, 0.07, "a95d34")
		box(0.37, 0.967, 0.21, 0.142, 0.195, 0.155, "69efff")
	elif k == 5 or w in [1, 20]:
		for j in range(-3, 4):
			box(0.443 - j * j * 0.017, 0.483 + j * 0.088, 0.21, 0.081, 0.104, 0.066, "a44b23")
		box(0.288, 0.483, 0.21, 0.015, 0.497, 0.024, light)
		box(0.394, 0.48, 0.21, 0.54, 0.034, 0.044, gold)
	else:
		box(0.33, 0.46 + dy, 0.197, 0.054, 0.312, 0.112, gold, -0.29)
		box(0.54, 0.535 + dy, 0.2, 0.42, 0.105, 0.076, "dff4ff", 0.29)
		box(0.531, 0.505 + dy, 0.24, 0.396, 0.039, 0.016, "6c89ab", 0.29)
		if w == 17:
			box(.719, .579, .216, .776, .065, .071, gold, .29)
		if w == 18:
			box(.566, .612, .211, .088, .383, .089, "cc3544", .53)
		if w == 19:
			box(.614, .524, .22, .212, .31, .17, "45cffa", .28)
		if w == 3:
			box(0.613, 0.557, 0.198, 0.17, 0.356, 0.116, iron, 0.27)
		if w == 2:
			box(0.462, 0.312, 0.32, 0.38, 0.066, 0.078, light, -0.42)


func actor(u):
	joints = {}
	team = "2485fc" if u.s == 0 else "e7333b"
	trim = "153f9d" if u.s == 0 else "a11932"
	if u.k == 12:
		champion(u)
	elif u.k == 32:
		catapult()
	elif u.k >= 41:
		faction_piece(u.k)
	elif u.get("phantom", false):
		faction_piece(87)
	elif u.k in [9, 10, 11]:
		building(u.k)
	elif u.k in [25, 26, 27, 28, 29]:
		var tint = {25: "2be8df", 26: "ff6433", 27: "fcd348", 28: "78efff", 29: "c263ff", 32: "9d5b28"}[u.k]
		box(0, .08, 0, .76, .16, .62, "65514b")
		box(0, .19, 0, .67, .09, .59, team)
		if u.k == 25:
			box(0, .28, 0, .62, .15, .55, "dbd4ac")
			box(0, .367, 0, .54, .04, .47, tint)
			box(0, .55, 0, .12, .39, .12, tint)
			box(0, .72, 0, .28, .06, .24, light)
		elif u.k < 28:
			box(0, .38, 0, .58, .42, .56, "874a2d")
			box(0, .37, .292, .34, .31, .05, dark)
			for i in 3:
				box(.1 * i - .1, .3 + i * .044, .32, .076, .14, .07, tint)
			for i in 3:
				box(0, .61 + i * .07, 0, .8 - i * .2, .093, .69, "94321d" if u.k == 26 else "655143")
			box(.26, .78, 0, .114, .36, .16, "5d4a52")
		else:
			box(0, .43, 0, .46, .43, .43, "908478" if u.k == 28 else "493763")
			box(0, .46, .225, .17, .16, .06, tint, .76)
			for i in [-1, 0, 1]:
				box(.14 * i, .807 - abs(i) * .11, 0, .131, .36, .166, tint, -.25 * i)
			box(0, .97, 0, .093, .13, .083, light)
	elif u.k == 30 or u.k == 31:
		person(u.k, 3 if u.k == 30 else 0)
		if u.k == 30:
			box(0, .933, 0, .48, .145, .481, "cd542a")
			box(.092, .583, .231, .256, .189, .077, "d26924")
		else:
			box(-.302, .751, 0, .055, 1.13, .05, gold)
			box(-.481, 1.123, 0, .345, .291, .07, team)
			box(-.493, 1.125, .047, .141, .141, .039, gold, .78)
	elif u.k == 7:
		box(0, 0.45, 0, 0.57, 0.36, 0.352, team)
		box(0.23, 0.673, 0, 0.36, 0.32, 0.342, light)
		box(0.463, 0.62, 0, 0.19, 0.104, 0.153, gold)
		box(0.323, 0.686, 0.151, 0.067, 0.08, 0.058, dark)
		for j in [-1, 1]:
			box(0.13, 0.23, 0.133 * j, 0.161, 0.12, 0.109, gold)
			for n in 4:
				box(
					-0.083 - n * 0.071,
					0.65 + n * 0.071,
					j * (0.215 + n * 0.085),
					0.34 - n * 0.038,
					0.305,
					0.141,
					"f5ecce" if n % 2 else "bdccee"
				)
	else:
		person(u.k, u.w)
	if u.k < 41:
		details(u.k)
	if u.k in preload("res://data/cards.gd").BUILDINGS:
		# Animate the operating parts above the static masonry.
		var fixture = []
		for j in cubes.size():
			var pt = cubes[j][0].origin
			if pt.y > .72 and u.k in [10, 49, 28, 80, 29, 25, 83, 72, 62, 63, 81]:
				fixture.append([j, cubes[j][0]])
		if not fixture.is_empty():
			joints.engine = [Vector3(0, .73, 0), fixture]
	var model = make()
	model.set_meta("parts", joints)
	joints = {}
	var f = 1 if u.s == 0 else -1
	model.rotation.y = -0.26 * f if u.k not in [9, 10, 11] else -0.09 * f
	var size = 0.98 if u.k == 12 else (0.7 if u.k == 6 else 0.79)
	model.scale = Vector3(size * f, size, size)
	return model


# Each race has its own silhouette. Keep team colour on the sash and boots.
func champion(u):
	var race = u.race
	var style = u.look
	var coats = ["2264d2", "a34014", "126349", "721737", "775133", "08858a", "426ec3", "7733ae"]
	var hides = ["ffba76", "e59a64", "ffd2a6", "d7343a", "89ab31", "ffd5b5", "84caf3", "1c112e"]
	var crowns = ["71301a", "9b4918", "e4efd8", "461b39", "31162b", "f5f5ff", "3583cc", "7332a8"]
	var coat = [coats[race], "bd490e", "342079"][style]
	var border = [gold, "ffdc6d", "bceeff"][style]
	var face = hides[race]
	var hair = crowns[race]
	var eye = ["271d30", "39241e", "146a4b", "fff7c7", "411917", "d46d21", "caffff", "ef98ff"][race]
	var shoulder = ["afc5e5", "aa6325", "769633", "351733", "ab7344", "d6e8ff", "629fdb", "381960"][race]
	var height = [.74, .602, .782, .752, .753, .735, .78, .804][race]
	var width = [.36, .51, .308, .424, .511, .314, .392, .32][race]
	var half = width * .5
	var bulky = race in [1, 4]
	if race != 7:
		for side in [-1, 1]:
			box(-side * .094, .119, side * .126, .18, .224, .177, dark)
			box(-side * .094 + .039, .065, side * .126, .242, .124, .176, "693828")
			box(-side * .094 + .085, .086, side * .126, .155, .097, .19, trim)
			box(-side * .094, .164, side * .126, .19, .043, .196, team)
	else:
		for j in 6:
			box(
				-.07 + j * .03,
				.12 + j * .067,
				0,
				.19 + j * .041,
				.079,
				.23 + j * .026,
				"573294" if j % 2 == 0 else "28174f"
			)
		for j in 4:
			box(-.19 + j * .12, .088 + absf(j - 1.5) * .035, 0, .04, .04, .036, "dca2ff")
	# Different cloak lengths, mantle, belt clasp and trim.
	var cape_first = cubes.size()
	for n in 5 if race in [0, 2, 7] else 3:
		box(
			-half - n * .065,
			height - .22 - n * .079,
			0,
			.11,
			.165,
			.32 + n * .022,
			coat if n != 4 else border
		)
		box(-half - n * .065 - .057, height - .22 - n * .079, 0, .031, .159, .172, trim)
		box(
			-half - n * .065,
			height - .26 - n * .079,
			.166 + n * .011,
			.117,
			.043,
			.021,
			border if n == 2 else team
		)
	record("cape", cape_first, Vector3(-half, height - .18, 0))
	box(0, height * .47, 0, width, height * .5, .31, coat)
	box(0, height * .38, 0, width + .015, .07, .35, "543137")
	box(.086, height * .38, .186, .094, .079, .037, border)
	for sign0 in [-1, 1]:
		var f = .187 * sign0
		box(-.05, height - .31, f, .24, .218, .119, coat)
		box(-.033, height - .24, f, half * 1.6, .153, .156, shoulder if style == 0 else border)
		box(-.033, height - .29, f, half * 1.7, .046, .171, border if style == 0 else coat)
		box(-.036, height - .191, f * 1.17, half * 1.31, .078, .13, shoulder if style == 0 else border)
		box(.03, height - .218, f * 1.58, .064, .063, .036, border, .78)
		box(.096, height - .346, f, .193, .141, .137, trim, .16)
		if bulky:
			box(-.05, height - .17, f, .173, .112, .141, light)
	box(0, height - .172, 0, .424, .09, .436, team)
	box(.149, height - .149, .217, .072, .074, .038, border, .75)
	box(-.036, height, .0, .455, .366, .426, hair)
	box(.079, height - .03, .052, .378, .298, .366, face)
	box(.263, height - .026, .113, .036, .095, .066, eye)
	box(.16, height - .021, .242, .046, .105, .023, eye)
	box(.174, height + .046, .241, .118, .036, .049, hair, -.12)
	box(.173, height + .008, .255, .016, .03, .014, light)
	if race != 7:
		box(-.078, height - .01, .201, .088, .103, .101, face)
		box(.01, height + .134, 0, .514, .094, .479, hair)
	match race:
		0:
			for j in 5:
				box(
					-.215 + .092 * j,
					height + .185,
					.021,
					.121,
					.139 if j < 3 else .085,
					.457,
					"90461f" if j % 2 else "b95d25"
				)
			box(.017, height + .10, 0, .542, .063, .527, border)
			for side in [-1, 1]:
				box(.221, height + .161, side * .172, .071, .143, .081, border)
			box(.156, height + .116, .272, .09, .106, .041, team)
			box(-.097, height + .048, .221, .097, .162, .09, "823e20")
		1:
			box(0, height + .171, 0, .56, .165, .529, "905323")
			box(.014, height + .227, 0, .398, .096, .471, border)
			box(0, height + .097, 0, .587, .068, .548, border)
			for j in 4:
				box(
					.152 + j * .025,
					height - .147 - j * .073,
					.101,
					.356 - j * .061,
					.13,
					.379 - j * .055,
					["c05412", "f67c1b", "ba4311", "e49b26"][j]
				)
			box(.249, height - .098, .21, .206, .072, .192, "ff942a")
			for j in 3:
				box(-.12 - j * .053, height + .159 + j * .058, .255, .17, .06, .07, light, -.35)
		2:
			for j in 4:
				box(-.205 + j * .046, height - .046 - j * .085, .194, .12, .135, .116, light)
			box(-.166, height + .043, 0, .234, .412, .536, coat)
			for j in 4:
				box(-.088 - j * .069, height + .181 + .04 * j, 0, .56 - .119 * j, .09, .486 - j * .064, coat)
				box(-.11 - j * .065, height + .012 + j * .029, .265, .093, .13 - j * .029, .082, face)
			box(.09, height + .147, .232, .167, .046, .06, border, .44)
			box(.211, height + .11, .236, .057, .069, .038, "53ffaf")
		3:
			box(.211, height - .176, .117, .153, .117, .264, hair)
			box(.209, height - .108, .208, .113, .032, .109, "771121")
			box(.236, height - .076, .231, .042, .079, .057, light)
			for side in [-1, 1]:
				for i in 5:
					box(
						-.055 - i * .058,
						height + .132 + sin(i * .68) * .184,
						.174 * side,
						.117,
						.131 - i * .018,
						.114 - i * .012,
						"2f112e",
						.43
					)
					box(
						-.219 - .078 * i,
						height - .352 + .067 * i,
						.14 * side,
						.115,
						.192 + .042 * i,
						.08,
						"a31235"
					)
					box(-.219 - .078 * i, height - .247 + .088 * i, .14 * side, .126, .062, .086, "3c152f")
			for j in [-1, 1]:
				for n in 6:
					var a = n * .44
					box(
						-.055 - .162 * sin(a),
						height + .151 + .207 * (1. - cos(a)) * .57,
						.18 * j,
						.121 - .009 * n,
						.11 - .007 * n,
						.112 - .008 * n,
						"40223b" if n % 2 else "231528",
						-.44 * n
					)
			box(.213, height + .015, .25, .142, .051, .036, "ffb729", .24)
			box(.16, height + .175, .122, .07, .151, .081, "ff5928")
			for j in [-1, 1]:
				box(-.296, height + .197, .189 * j, .103, .133, .077, "d45031", -.29)
				box(-.341, height + .133, .189 * j, .072, .095, .061, "ff933b", -.33)
		4:
			box(.216, height - .128, .069, .257, .169, .406, "76942d")
			for side in [-1, 1]:
				box(.314, height - .051, .085 + .143 * side, .069, .174, .062, light, -.184)
			box(-.061, height + .217, 0, .228, .146, .203, "2d1830")
			box(-.206, height + .314, 0, .301, .107, .152, "3c2035", .33)
			box(-.333, height + .264, 0, .132, .152, .169, hair)
			box(-.136, height, .249, .178, .091, .069, face, -.35)
			box(-.1, height - .078, .256, .062, .072, .039, gold)
			box(.059, height + .039, .243, .044, .151, .035, "b53b26", .31)
		5:
			for j in [-1, 1]:
				for i in 4:
					box(
						-.112 - i * .03,
						height + .19 + .059 * i,
						.164 * j,
						.185 - .039 * i,
						.095,
						.139 - .021 * i,
						hair
					)
				box(-.097, height + .228, .235 * j, .098, .126, .041, "ff9a9a", .21)
				for i in 5:
					box(
						-.192 - i * .079,
						height - .542 + .087 * i,
						.142 * j,
						.19,
						.201,
						.15,
						"93c2d9" if i < 2 else hair,
						.48
					)
			for i in 2:
				box(.139, height - .076 - i * .043, .252, .122 - i * .042, .022, .019, "e44c48", .23)
			box(-.128, height - .048, .204, .167, .378, .119, hair)
			box(.015, height + .242, .192, .066, .192, .071, "efa3a1", .18)
			box(.158, height - .002, .26, .093, .067, .049, "874729")
			box(.165, height - .004, .286, .04, .05, .019, "ffc454")
		6:
			box(.282, height - .092, .067, .35, .16, .303, "77c6f3")
			box(.31, height - .158, .073, .324, .062, .325, "ebf5ff")
			box(.398, height - .048, .206, .043, .039, .043, "234572")
			for a in 4:
				box(
					-.196 - a * .054,
					height + .025 - a * .098,
					.09,
					.173,
					.12,
					.36,
					"3775cb" if a % 2 else "74baff",
					-.28
				)
			box(.29, height + .068, .169, .095, .052, .154, "1b3972", -.21)
			box(.342, height - .025, .216, .137, .038, .057, "caffff", .24)
			box(.33, height - .141, .212, .253, .028, .052, "1b3972")
			box(.158, height + .020, .269, .139, .086, .046, "164062", .24)
			box(.178, height + .025, .298, .061, .06, .032, "82ffff")
			for j in [-1, 1]:
				for i in 4:
					box(
						-.052 - i * .092,
						height + .149 + i * .051,
						j * .152,
						.124,
						.133 - .023 * i,
						.107 - .011 * i,
						gold,
						-.29
					)
					box(-.134 - i * .064, height - .096 + i * .054, j * .234, .128, .054, .083, "72e8fc", .22)
			for i in 4:
				box(-.19 - i * .091, .21 - .108 * sin(i * .8), 0, .161, .151, .135, "3e7cd4")
		7:
			box(-.166, height + .012, 0, .42, .502, .521, "482087")
			for i in 4:
				box(-.012 - i * .091, height + .179 + i * .075, 0, .589 - i * .128, .13, .539 - i * .12, coat)
			box(.093, height + .133, .246, .391, .047, .069, border, -.211)
			box(.174, height - .017, .262, .13, .045, .033, "fc81ff", -.22)
			for j in 3:
				box(-.324 - .073 * j, height - .124 + .123 * j, .141, .064, .073, .071, "b681ff", .7)
	if style == 1:
		for j in 3:
			box(-.114 - .096 * j, height - .23 + .087 * j, .294, .146, .079, .083, "ffe87e", -.39)
		box(.037, height - .269, .316, .09, .095, .056, "ed3216", .72)
	elif style == 2:
		for j in 4:
			box(
				-.272 - j * .072,
				height - .317 + .072 * j,
				.244,
				.084,
				.137,
				.08,
				"83e9ff" if j % 2 == 0 else "703fec",
				.39
			)
		box(.029, height - .235, .29, .127, .13, .093, "9864ff", PI * .25)
	box(.195, height - .381, .019, .061, .139, .321, team)
	box(.212, height - .337, .026, .083, .086, .089, border, .785)
	box(.176, height - .343, .21, .171, .11, .119, "5d3522")
	held_item(u.w, height - .33)


# Local coordinates point along +X. The wrist stays in the same place when weapons change.
func held_item(w, h):
	if w < 0:
		return
	var pivot = Vector3(.452, h + .032, .187)
	var first = cubes.size()
	box(.319, h - .017, .217, .283, .117, .142, "493248", .17)
	box(.372, h, .216, .07, .139, .149, gold, .17)
	var steel = "c5dcf1"
	var edge = "f7fdff"
	var oak = "683925"
	var red = "e33a43"
	if w in [1, 35]:
		var bark = "c28434" if w == 1 else "27744d"
		for i in range(-5, 6):
			var px = .497 - i * i * .0075
			box(px, h + .052 + i * .073, .216, .065, .091, .071, bark, -.185 * i)
			if abs(i) in [1, 4]:
				box(px, h + .052 + i * .073, .219, .077, .052, .084, gold, -.185 * i)
			if w == 35 and abs(i) in [2, 3, 4]:
				box(px + .068, h + .05 + i * .085, .21, .106, .053, .084, "70f96c", .73 * sign(i))
		box(.31, h + .052, .21, .012, .722, .017, edge)
		box(.407, h + .04, .25, .612, .023, .03, light)
		box(.697, h + .04, .25, .086, .086, .055, iron, .79)
		box(.495, h + .088, .25, .095, .095, .05, "38cfec" if w == 1 else "b9ff56", .79)
	elif w == 20:
		box(.488, h + .11, .21, .58, .107, .118, "764231", .36)
		box(.516, h + .187, .247, .62, .035, .035, steel, .36)
		for s in [-1, 1]:
			box(.541, h + .151, .223 + s * .172, .069, .093, .342, trim)
			box(.493, h + .125, .223 + s * .319, .159, .082, .066, gold, .28)
			box(.383, h + .087, .223 + s * .16, .024, .024, .321, light)
		box(.809, h + .285, .244, .094, .086, .054, gold, .79)
	elif w in [0, 2, 33, 36, 38]:
		for f in [1, -1] if w in [2, 38] else [1]:
			var s = cubes.size()
			var tint = {0: "b4caeb", 2: "9ec8dc", 33: "ffd657", 36: "47182b", 38: "70ffed"}[w]
			var shine = {0: edge, 2: edge, 33: light, 36: "ff4a23", 38: edge}[w]
			var length = .44 if w in [2, 38] else .61
			box(0, .008, 0, .055, .31, .064, oak)
			box(0, -.146, 0, .081, .08, .08, gold, .78)
			box(0, .103, 0, .272, .048, .105, gold)
			box(0, .12, .052, .083, .083, .066, red if w == 36 else "1585de", .78)
			for n in 6:
				var width = (.161 if w in [33, 36] else .113) * (1. if n < 4 else (6. - n) * .34)
				var x = pow(n / 5., 2.) * .104 if w == 38 else 0.
				var y = .143 + (n + .5) * length / 6.
				box(x, y, 0, width, length / 6. + .002, .073, tint)
				box(x - width * .32, y, .033, width * .33, length / 6. + .003, .027, shine)
				if w == 36 and n % 2 == 1:
					box(x + width * .53, y, 0, .06, .12, .06, red, -.26)
			if w == 33:
				for u in [-1, 1]:
					box(u * .112, .166, 0, .068, .18, .106, gold, -u * .67)
			transform_group(s, pivot + Vector3(0, 0, .06 if f < 0 else 0), -.67 if f > 0 else -2.04)
	else:
		var longarm = w in [17, 39, 40]
		var s = cubes.size()
		box(0, .075, 0, .064, 1.02 if longarm else .79, .065, oak if w != 39 else "22517e")
		for n in [-1, 1]:
			box(0, .174 * n, 0, .079, .044, .086, gold)
		box(0, -.311, 0, .086, .087, .09, gold, .785)
		if w == 18:
			# Separate concave blade and shaft make the crescent readable from above.
			box(.005, .401, 0, .131, .136, .098, gold, .785)
			for n in 10:
				var a = 1.62 - n * .195
				box(
					-.014 + .416 * cos(a),
					.091 + .369 * sin(a),
					0,
					.123 - n * .009,
					.125 - n * .004,
					.082,
					"ac1744",
					-a
				)
				box(
					-.014 + .457 * cos(a),
					.091 + .409 * sin(a),
					.04,
					.032,
					.116 - n * .003,
					.035,
					"ff9175",
					-a
				)
		elif w in [3, 37]:
			for f in [-1, 1]:
				box(.087 * f, .406, 0, .21, .156, .121, "546897" if w == 3 else "a52822")
				for j in range(-3, 4):
					var width = .128 if w == 3 else .113
					var dx = .205 - .007 * j * j
					box(f * dx, .405 + j * .056, 0, width, .06, .111, "8098b4" if w == 3 else red)
					box(f * (dx + .062), .405 + j * .056, .01, .045, .062, .123, edge if w == 3 else "ff9b41")
			box(.006, .413, .073, .132, .132, .062, gold, .785)
			box(.006, .413, .106, .075, .075, .041, "2158ac" if w == 3 else red, .785)
		elif w in [19, 34]:
			var bronze = w == 34
			box(0, .424, 0, .41, .204, .195, "873722" if bronze else "3f5482")
			for f in [-1, 1]:
				box(.184 * f, .424, 0, .095, .263, .246, "ce7732" if bronze else steel)
				box(.223 * f, .424, 0, .043, .205, .186, "ff8a19" if bronze else "7aeeff")
			box(0, .424, .12, .157, .157, .07, gold, .785)
			box(0, .424, .157, .091, .091, .036, "ff741c" if bronze else "43ebff", .785)
		elif w == 40:
			for n in 8:
				var a = n * PI * .25
				box(.161 * cos(a), .585 + .161 * sin(a), 0, .04, .144, .07, gold, a)
			box(0, .585, 0, .166, .166, .161, "b252fc", .785)
			box(0, .605, .085, .07, .07, .026, "ffccff", .785)
			box(0, .802, 0, .078, .078, .078, light, .785)
		else:
			box(0, .456, 0, .101, .161, .093, gold)
			for i in 4:
				box(0, .532 + i * .075, 0, .157 - i * .036, .078, .073, "7cecff" if w == 39 else steel)
				box(0, .532 + i * .075, .041, .03, .078, .02, edge)
			if w == 39:
				for f in [-1, 1]:
					box(f * .091, .476, 0, .083, .245, .094, "28bffd", -f * .71)
					box(f * .16, .606, 0, .05, .196, .063, "9affff", f * .15)
			else:
				box(-.113, .409, 0, .245, .105, .06, red, .28)
		transform_group(s, pivot, -.57 if longarm else (-.48 if w == 18 else -.78))
	for j in range(first + 1, cubes.size()):
		var t = cubes[j][0]
		var gain = 1.09 if w not in [17, 39, 40] else 1.
		t.origin = pivot + (t.origin - pivot) * gain
		t.basis = t.basis.scaled(Vector3.ONE * gain)
		cubes[j][0] = t
	record("grip", first, pivot)


func transform_group(first, offset, angle):
	var t = Transform3D(Basis(Vector3.BACK, angle), offset)
	for i in range(first, cubes.size()):
		cubes[i][0] = t * cubes[i][0]


var joints = {}


func record(label, first, center):
	var batch = []
	for i in range(first, cubes.size()):
		batch.append([i, cubes[i][0]])
	joints[label] = [center, batch]


func turn(mesh, label, axis, angle, stretch = Vector3.ONE):
	var rig = mesh.get_meta("parts", {})
	if not rig.has(label):
		return
	var joint = rig[label]
	var rot = Basis(axis, angle) * Basis.from_scale(stretch)
	var xf = Transform3D(rot, joint[0] - rot * joint[0])
	for piece in joint[1]:
		mesh.multimesh.set_instance_transform(piece[0], xf * piece[1])


func catapult():
	for f in [-1, 1]:
		box(0, .238, f * .211, .94, .102, .103, "905023")
		box(.01, .414, f * .19, .103, .46, .083, "d58e42")
		box(.155, .43, f * .19, .071, .491, .081, "a76129", .59)
		box(-.151, .43, f * .19, .071, .491, .081, "bf7831", -.59)
		box(0, .62, f * .187, .143, .123, .106, iron)
		for j in [-1, 1]:
			var x = .337 * j
			var z = .32 * f
			for n in 10:
				var a = TAU * n / 10.
				box(x + cos(a) * .15, .196 + sin(a) * .15, z, .071, .108, .098, "70422b", a)
				box(x + cos(a) * .167, .196 + sin(a) * .167, z + f * .036, .036, .107, .051, "d08536", a)
			for n in 3:
				box(x, .196, z, .301, .043, .06, "c58950", n * PI / 3.)
			box(x, .196, z + f * .046, .099, .101, .127, iron)
	for j in 6:
		box(-.338 + j * .131, .265, 0, .118, .056, .44, "b47133" if j % 2 else "e9a55b")
	box(0, .611, 0, .117, .105, .657, "6e432d")
	box(.31, .34, 0, .143, .144, .377, team)
	var s = cubes.size()
	box(-.058, .667, 0, 1.012, .091, .137, "db9645", -.64)
	box(-.455, .962, 0, .298, .074, .289, "724422")
	for f in [-1, 1]:
		box(-.454, 1., f * .134, .31, .096, .044, "d79b59")
	for j in range(-2, 3):
		box(-.112 + j * .039, .706 - j * .029, 0, .026, .116, .162, "ffe89e", -.64)
	record("arm", s, Vector3(0, .62, 0))
	s = cubes.size()
	box(-.46, 1.12, 0, .252, .198, .226, "7f7b87")
	box(-.45, 1.154, 0, .191, .21, .194, "afa9b0")
	box(-.462, 1.107, 0, .148, .184, .266, "77747f")
	record("stone", s, Vector3(0, .62, 0))


func trap(kind, side):
	joints = {}
	var c = "36bdff" if side == 0 else "ff3527"
	box(0, .021, 0, .49, .04, .48, "433128")
	box(0, .052, 0, .32, .032, .32, c, PI * .25)
	if kind == 13:
		box(0, .075, 0, .21, .051, .24, "ffcb83")
		for f in [-1, 1]:
			box(.331 * f, .079, 0, .119, .089, .122, iron)
			var start = cubes.size()
			for j in 9:
				var a = PI * (j + .5) / 9.
				var x = .32 * cos(a)
				var z = f * .32 * sin(a)
				box(x, .084, z, .132, .071, .093, "5a4852")
				box(x, .123, z, .118, .034, .088, "d7c6aa")
				box(x, .164, z, .053, .092, .053, iron)
				box(x, .219, z, .03, .047, .031, light)
			record("jaw" + str(f), start, Vector3(0, .07, 0))
	else:
		for f in [-1, 1]:
			var first = cubes.size()
			for j in 15:
				var a = j * .4
				box(
					.28 * cos(a),
					.096 + j * .007,
					.28 * sin(a) * f,
					.12,
					.082,
					.11,
					"238149" if j % 2 else "8dd639"
				)
				if j % 3 == 0:
					box(.32 * cos(a), .145 + j * .006, .32 * sin(a) * f, .083, .124, .078, "e3ec61", .58)
			record("jaw" + str(f), first, Vector3.ZERO)
	for f in [-1, 1]:
		box(.32 * f, .064, .246, .152, .049, .081, c)
	var mesh = make()
	mesh.set_meta("parts", joints)
	joints = {}
	return mesh


func faction_piece(k):
	faction_shape(k)
	details(k)


func faction_shape(k):
	var race = int((k - 41) / 6)
	var hue = ["ffe8ac", "ec913a", "64cf91", "fa5266", "deab48", "7be7ea", "8bdfff", "d09afb"][race]
	var coat = ["e1d2ac", "763b20", "226049", "592035", "654328", "32738b", "4488c7", "483961"][race]
	if k in [42, 46, 47, 55, 58, 60, 66, 67, 73, 76, 78, 84, 87]:
		var w = {
			42: 0,
			46: 33,
			47: 34,
			55: 1,
			58: 35,
			60: 36,
			66: -1,
			67: 37,
			73: 2,
			76: 38,
			78: 39,
			84: -1,
			87: -1
		}[k]
		champion({"race": race, "s": 0, "w": w, "look": 0})
		if k in [42, 78]:
			box(.18, .41, .36, .42, .51, .085, iron)
			box(.18, .41, .415, .34, .42, .05, team)
			box(.18, .41, .45, .19, .19, .05, hue, .785)
			if k == 78:
				for j in [-1, 0, 1]:
					box(.17 + j * .14, .69, .41, .08, .25 - abs(j) * .08, .1, "d9ffff", -.25 * j)
		if k == 46:
			for j in 3:
				box(-.21 - .09 * j, .65 + .11 * j, .18, .12, .32, .14, light, .28)
			box(.03, 1.22, 0, .56, .036, .42, gold)
		if k == 47:
			box(-.35, .47, 0, .24, .54, .48, "553022")
			for n in [-1, 1]:
				box(-.38, .71, n * .14, .12, .34, .1, iron)
			box(.16, .94, .21, .11, .14, .14, "fff07a")
		if k in [55, 58]:
			box(-.16, 1.01, .01, .49, .15, .5, coat)
			box(-.35, 1.11, 0, .24, .13, .36, coat)
			for j in 3:
				box(-.29 + j * .072, .88, .26, .05, .46, .044, light, -.3)
			if k == 58:
				for j in [-1, 1]:
					box(-.14, 1.19, .17 * j, .06, .35, .08, gold, -.38)
					box(.02, 1.23, .17 * j, .21, .06, .063, gold, .24)
		if k == 60:
			box(0, .54, .32, .48, .31, .09, "4c3148")
			box(0, .55, .38, .14, .14, .04, "ff693c", .79)
		if k == 66:
			var beam_start = cubes.size()
			box(.2, .444, .268, 1.099, .216, .196, "713621", .094)
			box(.207, .493, .362, 1.05, .061, .047, "c78c4d", .094)
			for x in [-.184, .408, .733]:
				box(x, .429 + x * .094, .268, .113, .262, .252, iron, .094)
			box(.82, .5, .27, .137, .171, .192, "574744")
			record("grip", beam_start, Vector3(.15, .38, .27))
		if k == 67:
			box(-.1, .97, .09, .54, .18, .45, "a72024")
			for n in 3:
				box(-.19 + .1 * n, 1.1, 0, .11, .28, .1, "e13c1e")
		if k in [73, 76]:
			box(0, .5, .26, .43, .11, .14, team if k == 73 else "ffbb43")
			if k == 76:
				for j in [-1, 1]:
					box(-.42, .74, .16 * j, .22, .66, .13, "ffd3d5", .57)
				box(.22, .78, .25, .16, .18, .071, "a93450")
		if k == 84:
			var spade = cubes.size()
			box(.381, .557, .21, .05, .904, .064, "ae8154", -.05)
			box(.417, 1.019, .211, .206, .077, .097, gold)
			box(.368, .193, .211, .213, .212, .075, iron)
			box(.364, .117, .211, .146, .147, .077, iron, .785)
			record("grip", spade, Vector3(.357, .43, .211))
			box(-.34, .52, .1, .28, .69, .27, "837581")
			box(-.34, .74, .23, .23, .09, .05, gold)
			box(-.34, .72, .23, .06, .31, .05, gold)
		if k == 87:
			for j in 4:
				box(-.05, .98 + j * .052, 0, .77 - j * .14, .09, .73 - j * .14, "49335c")
			var lantern = cubes.size()
			box(.322, .61, .22, .063, 1.15, .065, "996546", -.27)
			box(.535, .936, .233, .272, .077, .083, iron)
			box(.619, .725, .232, .177, .272, .184, "ffbf5a")
			for f in [-1, 1]:
				box(.619, .725 + f * .132, .232, .23, .071, .221, "4c2f42")
			record("grip", lantern, Vector3(.313, .46, .22))
		return
	if k == 50:
		for q in [-1, 1]:
			box(.05, .21, .21 * q, .34, .37, .25, dark)
			box(.07, .07, .21 * q, .49, .14, .29, iron)
			box(0, .7, .32 * q, .49, .36, .22, team)
			box(.36, .55, .32 * q, .23, .3, .25, hue)
			box(-.21, 1., .18 * q, .16, .44, .16, dark)
			box(-.21, 1.21, .18 * q, .2, .1, .2, hue)
		box(0, .63, 0, .63, .67, .54, coat)
		box(.19, .93, 0, .38, .35, .42, iron)
		box(.38, .94, 0, .04, .085, .35, "ffca42")
		box(.34, .56, 0, .11, .28, .28, hue, .72)
		return
	if k in [61, 82]:
		var dragon = k == 82
		if dragon:
			box(0, .47, 0, .77, .36, .42, "aecffa")
			box(.32, .71, 0, .33, .51, .34, "d4f6ff", -.3)
			box(.46, .86, 0, .51, .36, .39, light)
			box(.7, .79, 0, .23, .18, .34, hue)
			box(.58, .92, .2, .12, .07, .035, "1265b3")
			for n in 5:
				box(-.33 - .092 * n, .47 + .05 * n, 0, .21, .19 - n * .017, .21 - n * .021, hue, .28)
			for q in [-1, 1]:
				box(.3, 1.09, q * .13, .085, .34, .09, gold, .55)
				box(.02, .28, q * .14, .14, .22, .14, team)
				for n in 5:
					box(
						-.04 - .07 * n,
						.65 + n * .097,
						q * (.23 + n * .095),
						.39,
						.56 - n * .052,
						.125,
						hue if n % 2 == 0 else light,
						.41
					)
					box(.11 - .07 * n, .88 + n * .074, q * (.23 + n * .095), .13, .09, .125, team)
		else:
			for j in [-1, 0, 1]:
				var y = .72 - abs(j) * .32
				box(-.18 * abs(j), y, j * .26, .27, .29, .21, coat)
				for q in [-1, 1]:
					box(.08 - .16 * abs(j), y + .1, j * .26 + q * .088, .06, .19, .06, hue)
					for a in 3:
						box(
							-.16 * abs(j) - a * .084,
							y + .067 * a,
							j * .26 + q * (.14 + .069 * a),
							.16,
							.27 - a * .043,
							.085,
							team if a == 0 else dark
						)
		return
	# Plinth and coloured course identify allegiance even on snow.
	box(0, .075, 0, .91, .15, .82, "514952")
	box(0, .17, 0, .8, .07, .74, team)
	box(0, .24, 0, .71, .09, .68, coat)
	if k in [45, 74]:
		for n in 2 if k == 74 else 1:
			var offset = .23 - n * .44 if k == 74 else .05
			box(offset, .81, 0, .068, 1.09, .08, gold)
			box(offset, 1.21, 0, .36, .05, .1, gold)
			box(offset, .969, 0, .312, .44, .108, hue if n else team)
			box(offset, 1.01, .065, .146, .146, .026, light, .785)
			box(offset, 1.36, 0, .101, .105, .103, gold, .785)
	elif k == 44 or k == 54 or k == 86:
		box(0, .53, 0, .49, .45, .5, coat)
		for j in [-1, 1]:
			for q in [-1, 1]:
				box(.238 * j, .88, .22 * q, .071, .52, .07, light)
		box(0, .51, .26, .216, .43, .06, dark)
		box(0, .89, 0, .26, .31, .26, gold if k == 86 else team)
		for n in 4:
			box(0, 1.15 + n * .073, 0, .72 - .165 * n, .085, .64 - .136 * n, team if k == 44 else coat)
		if k == 44:
			box(0, 1.48, 0, .04, .31, .046, gold)
			box(0, 1.51, 0, .2, .05, .05, gold)
		elif k == 54:
			box(.06, 1.44, .08, .26, .09, .06, hue, .37)
		else:
			box(0, .76, 0, .37, .09, .37, gold)
	elif k == 49 or k == 80:
		box(0, .48, 0, .61, .46, .6, iron)
		box(0, .68, 0, .68, .12, .66, team)
		if k == 49:
			for q in [-1, 1]:
				box(.18, .87, q * .16, .83, .21, .22, dark, .13)
				box(.54, .919, q * .16, .13, .27, .27, hue, .13)
				box(.613, .93, q * .16, .03, .14, .13, dark, .13)
		else:
			for q in [-1, 1]:
				box(q * .2, .92, 0, .11, .49, .14, light, -q * .4)
			box(0, 1.14, 0, .29, .29, .28, hue, .79)
	elif k == 51:
		box(0, .56, 0, .6, .56, .56, coat)
		for j in 3:
			box(-.145 + .145 * j, .51, .29, .075, .24, .04, "ffbd4c")
		for j in [-1, 1]:
			box(.23 * j, .9, .06, .17, .54 + .12 * j, .21, dark)
		for n in 4:
			box(.338, .62, .06, .08, .42, .11, gold, n * .785)
	elif k == 56 or k == 72:
		for j in [-1, 1]:
			box(.285 * j, .68, 0, .128, .84, .21, coat)
		if k == 56:
			for n in 3:
				box(0, 1.04 + n * .08, 0, .89 - n * .21, .105, .29, hue)
			box(0, .83, 0, .17, .17, .14, gold, .785)
		else:
			box(0, .73, 0, .6, .6, .15, gold, .785)
			box(0, .73, .04, .536, .536, .16, hue, .785)
			box(-.08, .83, .13, .22, .078, .02, light, .76)
	elif k in [62, 63, 81]:
		box(0, .35, 0, .54, .18, .54, dark)
		box(0, .48, 0, .73, .12, .72, iron)
		box(0, .55, 0, .61, .04, .61, hue)
		if k == 63:
			for n in 4:
				box(sin(n * 1.75) * .11, .61 + n * .108, cos(n * 1.75) * .11, .16, .15, .16, hue)
		else:
			for n in [-1, 0, 1]:
				box(.23 * n, .78, 0, .163, .7 - .29 * abs(n), .17, hue if k == 81 else dark, -n * .25)
			box(0, 1.14, 0, .21, .21, .23, light if k == 81 else hue, .785)
	elif k == 68:
		for n in 3:
			box(0, .46 + n * .27, 0, .4, .253, .37, coat)
			box(.02, .48 + n * .27, .2, .29, .064, .04, hue)
		for j in [-1, 1]:
			box(j * .315, 1.04, 0, .14, .43, .14, light, -j * .66)
	elif k == 69:
		for j in [-1, 1]:
			box(.33 * j, .61, 0, .1, .86, .11, light, -j * .19)
		box(0, .73, 0, .62, .58, .46, coat)
		box(0, .73, .25, .54, .52, .05, gold)
		box(0, .73, .29, .27, .27, .05, team, .785)
	elif k == 83:
		box(-.15, .82, 0, .11, 1.11, .12, dark)
		box(.061, 1.31, 0, .65, .11, .12, gold)
		box(.25, 1.04, 0, .31, .39, .3, hue)
		for j in [-1, 1]:
			box(.25, 1.05 + j * .21, 0, .38, .064, .37, coat)


# Deliberate large planes and a few silhouette marks, legible at board scale.
func details(k):
	var db = preload("res://data/cards.gd")
	if k in db.BUILDINGS:
		for side in [-1, 1]:
			box(side * .31, .113, .32, .112, .184, .127, "70626b")
			box(side * .31, .193, .337, .117, .052, .125, "e2ba82")
		box(.0, .168, .386, .118, .118, .042, gold, .785)
		box(.0, .168, .414, .073, .073, .035, team, .785)
		if k == 51:
			var gear = cubes.size()
			for n in 6:
				box(.13, .643, .337, .397, .056, .054, "db9838", n * PI / 6.)
			box(.13, .643, .375, .189, .189, .077, "7a4134", .785)
			box(.13, .643, .414, .116, .116, .067, gold, .785)
			record("gear", gear, Vector3(.13, .643, .337))
	if k in [4, 5, 6, 8, 30, 31]:
		var accessory = []
		for n in cubes.size():
			var pt = cubes[n][0].origin
			if pt.x > .31 or (pt.z > .28 and pt.y < .6):
				accessory.append([n, cubes[n][0]])
		if not accessory.is_empty():
			joints.grip = [Vector3(.22, .47, .19), accessory]
		for f in [-1, 1]:
			box(-.188, .397, f * .186, .164, .161, .131, iron if k != 5 else "498763")
			box(-.163, .472, f * .19, .161, .056, .14, gold)
		if k == 5:
			for i in 4:
				box(-.183 + i * .032, .856 + i * .047, 0, .373 - i * .032, .117, .478 - i * .056, "337040")
			for i in 3:
				box(-.31 + .058 * i, .586, 0, .032, .576, .057, "834529", .26)
		if k == 6:
			box(.417, .905, 0, .164, .082, .159, team)
			box(.294, .912, .217, .926, .052, .061, "804121", .51)
			box(.688, 1.14, .218, .191, .07, .081, light, .51)
		if k == 30:
			for j in range(-2, 3):
				box(.632, .542 + .056 * j, .19, .126 - abs(j) * .015, .057, .141, light)
			box(.221, .592, .19, .134, .232, .19, "9e3812")
		if k == 8:
			for f in [-1, 1]:
				box(.372 + f * .088, .94, .219, .053, .167, .071, "4caeff", -.44 * f)
		if k == 31:
			box(-.47, .973, .12, .248, .082, .11, gold)
	if k == 7:
		for n in 3:
			box(-.332 - .096 * n, .426 + .05 * n, 0, .162, .109, .113, "ac6433", -.22)
		box(.21, .576, .174, .16, .115, .08, light)
		for q in [-1, 1]:
			box(.23, .78, q * .086, .223, .063, .076, gold, -.26)
	if k == 82:
		for n in 5:
			box(.31 - .14 * n, .787 - .046 * n, 0, .089, .139, .076, "6bcfff", .32)
		box(.711, .75, .168, .14, .039, .052, "04508f")
	if k in [7, 61, 82]:
		for f in [-1, 1]:
			var start = cubes.size()
			for j in 5:
				var z = f * (.21 + j * .099)
				box(
					-.056 - j * .061,
					.735 + j * .086,
					z,
					.48 - j * .04,
					.111,
					.116,
					"433051" if k == 61 else ("5cc5ff" if k == 82 else "715589"),
					.42
				)
			record("wing" + str(f), start, Vector3(0, .57, 0))
	if k == 10:
		for j in 4:
			box(
				0,
				1.074 + .067 * j,
				0,
				.989 - .212 * j,
				.091,
				.893 - .181 * j,
				"3c2336" if j % 2 else "72425a"
			)
		for f in [-1, 1]:
			box(.335 * f, .863, 0, .078, .413, .714, "995832")
		box(.0, 1.391, 0, .039, .336, .051, gold)
		box(.135, 1.486, .0, .253, .116, .054, team)
		box(.04, .83, .309, .326, .108, .121, "42291d")
		box(.064, .849, .385, .21, .031, .051, gold)
	if k == 9:
		for f in [-1, 1]:
			box(f * .256, .227, .389, .179, .232, .057, team)
	if k == 25:
		for a in 8:
			box(cos(a * PI * .25) * .305, .398, sin(a * PI * .25) * .305, .112, .096, .121, light)
	if k == 26:
		box(.0, .264, .394, .467, .132, .169, "9b4032")
		box(.045, .386, .433, .367, .088, .097, "ffb124", -.21)
		box(.216, .88, 0, .199, .229, .211, iron)
		box(.216, 1., 0, .215, .045, .228, "512e32")
	if k == 27:
		for j in range(-2, 3):
			box(.11 * j, .51 + .073 * (j % 2), .312, .095, .161, .112, gold, .62)
		box(.0, .55, .379, .077, .59, .051, "965632", -.69)
		box(.163, .777, .381, .317, .075, .063, iron, .69)
	if k == 68:
		for i in 3:
			box(0, .425 + i * .304, 0, .354 - i * .034, .296, .304, "964425" if i != 1 else "663839")
			box(0, .542 + i * .304, 0, .394 - i * .034, .053, .342, gold)
			for f in [-1, 1]:
				box(f * .113, .423 + i * .304, .167, .114, .048, .034, "ffd16c", f * .47)
				box(f * .227, .462 + i * .304, 0, .167, .103, .146, light, f * .66)
		box(0, 1.225, 0, .131, .167, .131, team, .785)
	if k == 29:
		box(0, .934, .139, .432, .434, .198, "4d3268", .785)
		box(0, .934, .241, .231, .231, .045, "cc74ff", .785)
		box(0, .934, .271, .124, .124, .045, "7138b8", .785)
	if k in [44, 54, 86]:
		for f in [-1, 1]:
			box(f * .19, .843, .252, .07, .443, .081, "c29b6c")
			box(f * .165, .526, .265, .061, .126, .056, "ffdd8c" if k != 54 else "7bfedf")
		if k == 86:
			box(.0, .757, .163, .351, .071, .231, gold)
			box(0, .689, .155, .094, .113, .122, iron)
	if k in [68, 69, 74, 45]:
		for f in [-1, 1]:
			box(.202 * f, .7, .214, .088, .416, .078, "ffe692", -.422 * f)
			box(.267 * f, .911, .23, .122, .119, .102, team, .785)
	if k in [56, 72, 62, 63, 81, 83]:
		for j in 4:
			box(cos(j * 1.57) * .309, .356, sin(j * 1.57) * .309, .105, .22, .099, gold)
			box(cos(j * 1.57) * .309, .508, sin(j * 1.57) * .309, .111, .122, .107, light, .785)
	if k in [49, 51, 80]:
		box(.027, .461, .308, .28, .21, .072, "6b4a4f")
		for j in 3:
			box(-.071 + j * .092, .463, .357, .054, .122, .04, gold)


func projectile(kind):
	if kind == 2:
		box(0, 0, 0, .254, .204, .241, "5a463a")
		box(0, .04, 0, .19, .234, .194, "847970")
		box(0, .1, .017, .131, .128, .203, "b2a497")
	elif kind == 1:
		box(0, 0, 0, .171, .171, .157, "4ddaff", .78)
		box(0, 0, 0, .114, .113, .295, "f1fdff")
		box(0, 0, .189, .062, .062, .264, "81baff")
	else:
		box(0, 0, 0, .045, .045, .531, "ffda90")
		box(0, 0, -.236, .099, .089, .126, "ecf9ff", .785)
		box(0, 0, .228, .048, .117, .121, "c65d20")
	return make()
