extends "res://tools/realms/architect.gd"
## The eight recesses, the approach to the star gate and the two board depths
## are the shared landmarks. Each province supplies its own actual buildings.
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
		["526a7c", "bdd6d6", "d6b995", "863c4f", "2c364f"]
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


# The entrance span always reaches the existing interactable marker at (-5.04,1.57).
func span(s, kind = WOOD, rails = 0, arch_h = .57, reach = 3.42):
	var n = 15 if kind == WOOD else 10
	var width = 1.22
	var arrive = Vector3(4.803 * s, .036, 1.11)
	var selvedge = lining if kind == METAL else deck
	for j in n:
		var t = (j + .5) / n
		var p = arrive + X * s * t * reach + UP * sin(t * PI) * arch_h * .31
		var angle = atan(arch_h * .31 * PI * cos(t * PI) / reach) * s
		var hue = tint(deck, 1. + vary(.091))
		if kind == WOOD:
			timber(
				p - Z * .62 - UP * .077, p + Z * .62 - UP * .077, reach / n - .009, .143, hue, WOOD, -angle
			)
			for sign0 in [-1, 1]:
				rivet(p + Z * .49 * sign0, .022, UP, NAIL)
		else:
			block(p - UP * .084, Vector3(reach / n - .006, .173, width), hue, .022, kind, Basis(Z, angle))
	for edge in [-1, 1]:
		var at = arrive + Z * edge * .555
		var prev0
		for j in range(5):
			var t = j * .25
			var a = at + X * s * t * reach + UP * sin(t * PI) * arch_h * .31
			var height = .36 if rails == 0 else .464
			var by_marker = s < 0 and edge == 1 and j == 0
			var base = a - UP * .458
			if by_marker or (rails == 1 and province == 4 and edge == -1 and j == 2):
				# Gap where the curved street runs onto the span.
				slab(a - UP * .039, .215, .16, .169, coping)
			elif rails == 1:
				column(base, .118, .453 + height, foundation, STONE, 8, .83)
				column_cap(a + UP * (height - .087), .135, coping, accent)
			elif rails == 2:
				timber(base, a + UP * height, .116, .116, STEEL, METAL)
				column(a + UP * height, .109, .068, accent, COPPER, 8, .91)
			else:
				column(base, .093, .46 + height, BEAM, WOOD, 7, .92)
				for k in 3:
					column(
						a + UP * (height - .063 - .031 * k), .097, .029, tint(accent, .77 + .09 * k), HIDE, 7
					)
			if j:
				if s < 0 and edge == 1 and j == 1:
					# The crystal fixture has its own support at this end of the span.
					timber(prev0 - UP * .021, a + UP * .044, .117, .1, foundation, kind)
				elif rails == 1 and province == 4 and edge == -1 and j in [2, 3]:
					pass
				elif rails == 1:
					timber(a + UP * .244, prev0 + UP * .244, .121, .131, coping, STONE)
					for k in [1, 2]:
						var q = a.lerp(prev0, k / 3.)
						column(q, .047, .253, foundation, STONE, 6)
				elif rails == 2:
					for h in [.166, .377]:
						rod(a + UP * h, prev0 + UP * h, .037, .037, accent, COPPER, 7)
				else:
					rope(a + UP * .229, prev0 + UP * .229, .084, .026, accent)
				timber(a - UP * .253, prev0 - UP * .253, .154, .32, selvedge, kind)
			if j == 3 and edge == -1:
				lamp(a + UP * (height + .096 if rails == 1 else height + .04), .93)
			prev0 = a
		if kind == STONE:
			arch(at + X * s * reach * .5 - UP * 1.29, reach * .416, .91, .234, .38, foundation, PI * .5, 13)
		else:
			for k in [0., 1.]:
				var foot = at + X * s * reach * k
				timber(foot - UP * 1.8, foot - UP * .16, .206, .21, lining, kind)
				timber(foot - UP * 1.23, foot + X * s * (1.42 - 2.84 * k) - UP * .23, .17, .18, lining, kind)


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


# Depth planes are fully modelled ridges. A pass at the centre opens the horizon.
func ridge(z, base, scale0, hue, snow = false):
	var last = []
	var phase = vary(.73)
	for i in range(45):
		var x = (i - 22) * .96
		var h = (
			base
			+ scale0 * (absf(x) * .147 + .96 * cos(x * 1.28 + phase) - .63 * cos(x * .44 + phase) + vary(.73))
		)
		var point = Vector3(x, h, z + vary(.52))
		var row = []
		for j in 5:
			var offset = [
				Vector3.ZERO,
				Vector3(.06, -.78, .53),
				Vector3(-.21, -1.84, 1.35),
				Vector3(.28, -4.71, 2.1),
				Vector3(0, -10., 3.)
			][j]
			row.append(point + offset + Vector3(vary(.22), vary(.22), vary(.26)))
			if j and i:
				var white = snow and (j == 1 or (j == 2 and h > base + scale0))
				var dye = tint(SNOW_WHITE if white else hue, .95 + vary(.16))
				quad(last[j - 1], last[j], row[j], row[j - 1], dye, SNOW if white else CLIFF)
		last = row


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
