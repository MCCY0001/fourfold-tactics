extends "res://tools/realms/architect.gd"
## Share the board coping, water and construction tools. The route to the
## existing star gate and the lateral landmarks belong to each province.
var province
var foundation
var coping
var accent
var deck
var lining


func prepare(id):
	province = id
	var palette = [
		[],
		["415a79", "a9d9ee", "a9c5c9", "5a859d", "416383"],
		["33213c", "765066", "d38347", "453049", "3a2034"],
		["344052", "8c7770", "ce9b6a", "895748", "26314d"],
		["767276", "d7c9ac", "d6973c", "af967d", "515876"],
		["414251", "79665a", "e38c43", "605456", "313744"],
		["774535", "ae7752", "d7b075", "965639", "562c2a"],
		["425461", "a4b3aa", "ad8756", "785039", "2b3a44"]
	][id]
	foundation = Color(palette[0])
	coping = Color(palette[1])
	accent = Color(palette[2])
	deck = Color(palette[3])
	lining = Color(palette[4])


func sidewalls(start, stop, count):
	for s in [-1, 1]:
		var pitch = (stop - start) / count
		for i in count:
			var z = start + (i + .5) * pitch
			var p = Vector3(4.703 * s, .038, z)
			var face = p + X * s * .22
			var tone = tint(coping, .98 + vary(.06))
			var kind = STONE
			if province == 1:
				kind = GLACIER
			if province == 5:
				kind = METAL
			if province in [3, 6]:
				kind = WOOD
			slab(p, .395, .195, pitch - .006, tone, .032, 0., kind)
			slab(p - UP * .179, .432, 1.594, pitch - .001, tint(foundation, 1. + vary(.074)), .051, 0., STONE)
			if absf(z - 1.1) < .74:
				continue
			match province:
				1:
					ledge(p + s * X * .145 - UP * .074, Vector3(.18, 0, .274), .132, SNOW_WHITE, SNOW, 7)
					for j in 3:
						var root = face + Z * vary(.192)
						rod(
							root,
							root - UP * (.23 + rng.randf() * .53),
							.064,
							.006,
							Color("83cceb"),
							GLACIER,
							5
						)
				2:
					var q = face - UP * .22
					block(q, Vector3(.103, .214, pitch - .046), lining, .02, METAL)
					rivet(q + X * s * .058, .066, X * s, accent)
					if i % 2 == 0:
						hoop(q - UP * .152, X, .104, .024, accent, COPPER, 12)
				3, 6:
					var a = face - UP * .223
					timber(a - UP * 1.3, a, .19, .165, BEAM)
					for j in 2:
						column(a - UP * (.24 + j * .038), .128, .031, accent, HIDE, 7)
					if province == 6:
						timber(a - UP * .214, a + Z * pitch - UP * .974, .101, .111, deck)
					else:
						rope(a, a + Z * pitch, .176, .026, accent)
				4:
					for k in 4:
						slab(
							face - UP * (.187 + k * .39),
							.209,
							.378,
							pitch - .009,
							tint(foundation, 1. + vary(.16)),
							.032
						)
					if (i + s) % 4 == 0:
						ivy(face, .573, s * 1.571, Color("dfd798"))
				5:
					block(face - UP * .104, Vector3(.154, .275, .098), STEEL, .015, METAL)
					rivet(face + X * s * .093 - UP * .105, .052, X * s, accent)
					timber(face - UP * .69, face - UP * .69 + Z * pitch, .14, .231, deck, METAL)
				7:
					block(face - UP * .107, Vector3(.16, .29, pitch - .042), deck, .029, TILE)
					rod(face - UP * .21, face + UP * .02, .054, .034, accent, METAL, 6)


const SNOW_WHITE = Color("e6f7ff")


func foundation_wall(is_rear, kind = STONE):
	var side = -1 if is_rear else 1
	# The recessed mass under the stones prevents a seam at shallow orbit.
	slab(Vector3(0, -.151, side * 4.58), 9.22, 1.75, .54, lining, .031)
	for i in 16:
		var p = Vector3((i - 7.5) * .608, .041, side * 4.699)
		var v = 1. + vary(.068)
		slab(p, .601, .214, .388, tint(coping, v), .029, 0., kind)
		if is_rear:
			slab(p - UP * .204, .608, 1.62, .41, foundation, .036)
		elif kind in [WOOD, METAL]:
			timber(p - UP * 1.74, p - UP * .2, .59, .35, tint(foundation, v), kind)
		else:
			for j in 4:
				var q = p - UP * (.205 + j * .39) + Z * vary(.029)
				slab(q, .603, .393, .414, tint(foundation, v - j * .077), .036, 0., kind)


func landing(p, w, count = 8, step_h = .146, pitch = .223, dye = Color.WHITE, kind = STONE):
	var tone = coping if dye == Color.WHITE else dye
	for j in count:
		var a = p + Z * (j + .5) * pitch - UP * j * step_h
		slab(a, w, .34, pitch + .015, tint(tone, 1. + vary(.059)), .026, 0., kind)
	for s in [-1, 1]:
		var origin = p + X * s * (w * .5 + .105)
		var bottom = origin + Z * count * pitch - UP * (count * step_h)
		timber(origin, bottom, .22, .25, foundation, kind)
		for i in [0, count]:
			var q = origin + Z * (i * pitch) - UP * (i * step_h)
			column(q - UP * 1.38, .16, 1.47, foundation, kind, 8)
			column(q + UP * .09, .178, .091, accent, METAL, 8, .91)


# The last tread meets a level, pile-supported berth above the waterline.
func berth(start, width, plank):
	for i in 6:
		var p = start + Z * ((i + .5) * .227)
		timber(p - X * width * .5, p + X * width * .5, .224, .142, tint(plank, 1. + vary(.072)))
	for side in [-1, 1]:
		var p = start + X * side * (width * .5 - .165)
		timber(p - UP * .148, p - UP * .148 + Z * 1.36, .16, .19, BEAM)
		for offset in [.158, 1.207]:
			var foot = p + Z * offset
			column(foot - UP * 1.14, .105, 1.46, BEAM, WOOD, 8)
			column(foot + UP * .212, .12, .064, accent, HIDE, 8)


# Rivers, lava and meltwater all occupy the same world-space datum.
func basin():
	var r = 33.
	quad(
		Vector3(-r, RIVER, -r),
		Vector3(-r, RIVER, r),
		Vector3(r, RIVER, r),
		Vector3(r, RIVER, -r),
		Color.WHITE,
		POOL
	)


func flow(path, widths, kind = FALL, axis = X):
	var distance = 0.
	for i in path.size() - 1:
		var start = path[i]
		var end = path[i + 1]
		var n = (end - start).cross(axis).normalized()
		var a = axis * widths[i] * .5
		var b = axis * widths[i + 1] * .5
		var next = distance + start.distance_to(end)
		panel(
			[start - a, start + a, end + b, end - b],
			[n, n, n, n],
			[Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE],
			[Vector2(0, distance), Vector2(1, distance), Vector2(1, next), Vector2(0, next)],
			kind
		)
		distance = next


func sky():
	quad(
		Vector3(-48, -11, -34),
		Vector3(48, -11, -34),
		Vector3(48, 37, -34),
		Vector3(-48, 37, -34),
		Color.WHITE,
		SKY
	)


# Two ridgelines above the river, with a separate silhouette for each basin.
# Sample the same broad folds for the summit, shoulder, talus and valley floor.
# The gap in the middle frames the roofs and lets the approach recede.
const DISTANT_SLOPE = 40
const DISTANT_SNOW = 41


func skyline(x, z, phase):
	var t = x + .47 * z + phase
	var swell = sin(.51 * t + .41 * cos(.76 * x))
	var wind = sin(t * 1.19 + .76 * sin(x * .48))
	var shoulder = smoothstep(1., 10., absf(x))
	var chips = .074 * cos(3.4 * t) + .041 * sin(5.7 * x + phase) + .037 * cos(8.6 * t)
	match province:
		1, 5:
			# Broken spurs flank the glacier. The winter pass has a lower saddle.
			var spur = 1. - absf(sin(.547 * t + .33 * wind + phase))
			var lift = 1.52 if province == 1 else .84
			return shoulder * 1.24 + lift * (1.376 * spur + .46 * swell + .217 * wind) + chips * 1.86
		2:
			return .74 * shoulder + .72 * swell + .41 * wind + .27 * sin(2.84 * t) + chips
		4:
			return .93 * shoulder + .45 * swell + .196 * wind + .115 * sin(t * 1.84) + chips * .63
		6:
			# The upper terraces break off in short cliffs.
			var terrace = swell + .51 * wind + .25 * sin(t * 2.32)
			return (
				.76 * shoulder
				+ .72 * smoothstep(-.67, -.17, terrace)
				+ .87 * smoothstep(.21, .64, terrace)
				+ chips * .67
			)
	return .65 * shoulder + .346 * swell + .156 * wind + chips * .46


func ridge(z, base, scale0, hue, snow = false):
	var phase = vary(.73)
	var last = []
	var prior = []
	for i in range(45):
		var x = (i - 22) * .96
		# Widen the wings beyond the sweep of the panorama, even on short boards.
		var wing = maxf(absf(x) - 12., 0.)
		x += signf(x) * .19 * wing * wing
		var shoulder = Vector3(x, base + vary(.143), z + vary(.61))
		var controls = []
		var pigments = []
		for j in 5:
			var ledge0 = [
				Vector3.ZERO,
				Vector3(.062, -.49, .32),
				Vector3(-.17, -1.326, .94),
				Vector3(.246, -3.58, 2.1),
				Vector3(0, -10., 3.)
			][j]
			controls.append(shoulder + ledge0 + Vector3(vary(.107), vary(.131), vary(.216)))
			if j and i:
				pigments.append(.97 + vary(.072))
		if i:
			for k in range(5 if i == 44 else 4):
				var row = []
				for j in 5:
					var point = prior[j].lerp(controls[j], k * .25)
					var falloff = [1., .963, .74, .43, .0][j]
					point.y += scale0 * falloff * skyline(point.x, z, phase)
					point.z += falloff * .131 * sin(4.39 * point.x + .38 * point.y + phase)
					row.append(point)
					if j and last:
						var dye = tint(hue, pigments[j - 1])
						quad(
							last[j - 1],
							last[j],
							row[j],
							row[j - 1],
							dye,
							DISTANT_SNOW if snow else DISTANT_SLOPE
						)
				last = row
		prior = controls


func scree(p, r, hue, count = 5, kind = CLIFF):
	for i in count:
		var a = p + X * vary(r) + Z * vary(r)
		var size0 = (.11 + vary(.07)) * r
		ledge(a - UP * .04, Vector3(size0, 0, size0 * .84), size0, tint(hue, .97 + vary(.19)), kind, 6)


func banks(tone, height = .0, kind = CLIFF):
	for s in [-1, 1]:
		for j in 10:
			var a = Vector3(s * (9.96 + vary(.56)), -2.22, -8. + 1.936 * j)
			ledge(a, Vector3(2.02, 0, 1.59), height + 2. + vary(.37), tint(tone, .91 + vary(.116)), kind, 9)
		for j in 13:
			var z = -5.68 + j * .98
			if absf(z - 1.1) < .94:
				continue
			var a = Vector3(s * (5.34 + vary(.14)), -1.906, z)
			ledge(a, Vector3(.58, 0, .637), .77 + vary(.262), tint(tone, .82 + vary(.13)), kind, 7)
