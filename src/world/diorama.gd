extends Node3D

## Rim scenery lives outside the playable rectangle. One static batch, one
## animated batch and one prop keep the draw cost independent of grid size.
const PALETTES = [
	["443936", "695443", "90785a", "c5ad7b", "719331", "b1c944", "60e6fc"],
	["192e52", "325480", "537ca5", "96bddc", "c4e3f2", "f5faff", "ffc655"],
	["54292b", "903f26", "c16131", "eb9d4b", "ffbf67", "ffe49f", "41e8dd"],
	["191836", "33274f", "50386b", "8365a3", "6b4ab8", "d191ff", "5afbef"]
]
var style
var palette
var depth
var dice = RandomNumberGenerator.new()
var prop
var ornaments
var cloud
var pieces = []
var sprites = []
var fired = -5.
var origin
var builder
var frozen = false


func build(model, biome, extent):
	builder = model
	style = biome
	palette = PALETTES[style]
	depth = extent.y
	dice.seed = 860 + style
	front()
	for s in [-1, 1]:
		flank(s)
	add_child(model.make())
	origin = Vector3(-5.04, .43, 1.1)
	marker()
	prop = model.make()
	prop.position = origin
	add_child(prop)
	ambient()
	ornaments = model.make()
	add_child(ornaments)
	for j in 11:
		var start = model.cubes.size()
		if style == 0:
			for wing in [-1, 1]:
				model.box(wing * .051, 0., 0., .115, .032, .083, "fff7db", wing * .36)
		else:
			model.box(0, 0, 0, .065, .095, .065, palette[6], .78)
		sprites.append(Vector2i(start, model.cubes.size()))
	cloud = model.make()
	cloud.hide()
	add_child(cloud)
	builder = null


func block(x, y, z, w, h, d, index, angle = 0.):
	builder.box(x, y, z, w, h, d, palette[index], angle)


func front():
	for i in 39:
		var x = (i - 19) * .25
		var z = depth + .19 + dice.randf_range(-.06, .09)
		if absf(x) < .72:
			continue
		var drop = dice.randf_range(.62, 1.37) if style != 3 else dice.randf_range(.46, 1.23)
		var shade = dice.randi_range(1, 2)
		block(x, -drop * .5, z, .266, drop, .53, shade)
		block(x, -.104, z, .269, .15, .58, 3)
		block(x, -.016, z, .268, .075, .54, 4 if i % 4 else 5)
		if i % 3 != 0:
			block(x, -drop * .48, z + .269, .181, drop * .51, .046, 0)
			block(x, -drop * .48 + .06, z + .292, .093, drop * .32, .033, shade)
		if i % 5 == 0:
			block(x, -.41, z + .29, .105, .105, .035, 6, .785)
		if style == 0:
			for j in 3:
				block(x + .048 * j, -.12, z + .31, .051, dice.randf_range(.33, .81), .049, 4 + j % 2, .08)
		elif style == 1:
			block(x, -.28, z + .31, .064, dice.randf_range(.32, .73), .055, 5)
		elif style == 2:
			block(x, -drop + .086, z + .05, .27, .092, .61, 3)
		else:
			block(x, -.15, z + .298, .064, .07, .056, 5, .78)
	# Split stone stairs at the front, framed by warm metal and carved posts.
	for j in 7:
		var y = -.03 - j * .104
		var z = depth + .101 + j * .134
		block(0, y - .08, z, 1.36, .156, .185, 2)
		block(0, y, z, 1.36, .036, .185, 3)
		block(0, y + .02, z, .65, .015, .177, 1)
		for side in [-1, 1]:
			block(side * .34, y + .02, z, .035, .018, .177, 5)
			block(side * .73, y, z, .144, .24, .18, 2)
	for side in [-1, 1]:
		for level in 3:
			block(
				side * .76,
				.052 + level * .083,
				depth + .206,
				.25 - .04 * level,
				.091,
				.28 - .04 * level,
				3 - level % 2
			)
		block(side * .76, .336, depth + .206, .123, .135, .123, 6, .785)
	# Far parapet leaves room above the back rank for health bars.
	for i in 27:
		var x = .346 * (i - 13)
		var h = .08 if absf(x) < 2.1 else .14 + .075 * (i % 2)
		block(x, h * .5 - .09, -depth - .185, .34, h + .104, .294, 2)
		block(x, h - .021, -depth - .185, .34, .07, .312, 4)


func flank(side):
	for i in 32:
		var z = lerpf(-depth, depth, i / 31.)
		var x = side * (4.63 + dice.randf_range(0., .078))
		var d = 2. * depth / 31.
		block(x, -.141, z, .362, .312, d, 2)
		block(x, .011, z, .333, .053, d * .988, 4 if i % 3 else 3)
		if absf(z - 1.1) < .63:
			continue
		for leaf in 3:
			block(
				x + side * .12, .065, z + leaf * .048, .104, .11 + .037 * leaf, .074, 4 + leaf % 2, .12 * side
			)
	for j in 3:
		var x = side * (5.03 + .12 * (j % 2))
		var z = [-depth + .25, -depth * .44, depth - .38][j]
		if style == 0:
			block(x, .32, z, .178, .89, .194, 1)
			for l in 14:
				var a = TAU * l / 14.
				var r = .34 if l % 3 else .17
				builder.box(
					x + cos(a) * r,
					.76 + dice.randf_range(-.18, .18),
					z + sin(a) * r,
					.352,
					.269,
					.333,
					["416127", "62812b", "95a52c", "c69832", "efb23c"][l % 5]
				)
		elif style == 1:
			for l in 5:
				block(x, l * .155, z, .6, .15, .57, 1 + l % 2)
			for f in [-1, 1]:
				for k in [-1, 1]:
					block(x + .228 * f, .794, z + .206 * k, .17, .194, .16, 3)
					block(x + .228 * f, .91, z + .206 * k, .19, .056, .17, 5)
			block(x, .47, z + .299, .117, .166, .021, 6)
		elif style == 2:
			for l in 6 - j:
				block(x, l * .18, z, .415, .174, .402, 2 + l % 2)
				block(x, l * .18, z + .21, .074, .166, .032, 1)
			block(x, (6 - j) * .18 - .02, z, .566, .141, .525, 4)
			block(x, (6 - j) * .18 - .022, z + .27, .117, .117, .028, 6, .785)
		else:
			for l in 5:
				var height = .28 + .62 * sin((l + 1) * PI / 6.)
				block(x + .106 * (l - 2), height * .5, z, .144, height, .19, 3 + l % 3, (2 - l) * .19)
				block(x + .143 * (l - 2), height, z, .102, .099, .115, 6, .77)
	if style == 0:
		for i in 11:
			var x = side * (4.76 + i * .11)
			var y = -.029 - .0022 * (i - 4) * (i - 4)
			block(x, y, 1.1, .102, .097, .76, 3 if i % 2 == 0 else 2)
			if i % 5 == 0:
				block(x, y + .12, .77, .073, .41, .075, 1)


func marker():
	# Bell, brazier, temple dial, and orbiting crystal.
	match style:
		0:
			for side in [-1, 1]:
				block(side * .238, -.119, 0, .055, .731, .074, 1)
			block(0, .254, 0, .63, .072, .13, 2)
			builder.box(0, .095, 0, .226, .236, .22, "d39131")
			builder.box(0, -.02, 0, .326, .063, .284, "ffdc68")
			block(0, -.1, 0, .074, .084, .074, 6)
		1:
			block(0, -.256, 0, .267, .42, .285, 2)
			block(0, -.076, 0, .445, .108, .449, 1)
			for i in 5:
				builder.box(
					.076 * (i - 2),
					.077,
					0,
					.09,
					.455 - .14 * abs(i - 2),
					.183,
					"ffd863" if i % 2 == 0 else "ff792f",
					.086 * i
				)
		2, 3:
			block(0, -.275, 0, .288, .35, .244, 1)
			for i in 12:
				var a = TAU * i / 12.
				block(.261 * cos(a), .049 + .261 * sin(a), 0, .087, .085, .091, 3 + i % 3, a)
			block(0, .05, 0, .197, .197, .172, 6, .785)


func ambient():
	for j in 36:
		var side = -1 if j % 2 == 0 else 1
		var x = side * (2.54 + .043 * (j % 6))
		var z = depth + .56
		var y = 0.
		if style == 0:
			y = -1.31 * (j / 36.)
			block(x, y, z, .067, .272, .043, 6 if j % 4 else 5)
		elif style == 1:
			x = side * (4.89 + .072 * (j % 5))
			z = lerpf(-depth, depth, j / 36.)
			block(x, y, z, .036, .041, .037, 5)
		elif style == 2:
			x = -4.3 + j * .24
			block(x, y, z, .06, .034, .057, 4)
		else:
			x = side * (4.9 + (j % 3) * .122)
			z = lerpf(-depth, depth, j / 36.)
			block(x, y, z, .119, .147, .112, 5 if j % 3 else 6, .7)
		pieces.append(builder.cubes.back()[0])


func activate(camera, pos, now):
	if camera.unproject_position(origin).distance_to(pos) > 44.:
		return false
	fired = now
	return true


func animate(now, effects):
	var t = now if effects else 0.
	var age = now - fired
	var kick = exp(-age * 3.) * sin(age * 16.)
	prop.rotation.z = kick * .52 + (.044 * sin(t * 2.4) if effects else 0.)
	if effects or not frozen:
		move_ornaments(t)
	frozen = not effects
	animate_response(age)


func move_ornaments(t):
	for j in pieces.size():
		var xf = pieces[j]
		var phase = t + j * .836
		match style:
			0:
				xf.origin.y = -.08 - fposmod(-xf.origin.y + t * 1.93, 1.43)
			1:
				xf.origin.y = 1.45 - fposmod(phase * .54, 1.42)
			2:
				xf.origin.y = .078 + .08 * sin(phase * 1.75)
				xf.origin.x += .21 * cos(phase * 2.)
			3:
				xf.origin.y = .28 + .22 * sin(phase * .89)
		ornaments.multimesh.set_instance_transform(j, xf)


func animate_response(age):
	cloud.visible = age < 1.32
	if not cloud.visible:
		return
	for j in sprites.size():
		var p = clampf((age - j * .021) / 1.08, 0., 1.)
		var point = origin + Vector3(-(.65 + .135 * j) * p, 1.6 * p + .84 * sin(PI * p), -j * .147 * p)
		if style != 0:
			point = (
				origin
				+ Vector3(cos(j * 2.4) * .86 * p, (2.45 + .07 * j) * p - 2.75 * p * p, sin(j * 2.4) * p)
			)
		var range0 = sprites[j]
		for i in range(range0.x, range0.y):
			var xf = particle_transform(i - range0.x, p, .75 * sin(age * 21. + j))
			xf.origin += point
			cloud.multimesh.set_instance_transform(i, xf)


func particle_transform(i, progress, angle):
	var side = -1. if i == 0 else 1.
	var wing = style == 0
	var size = maxf(.001, sin(progress * PI))
	var shape = Vector3(.126, .03, .078) if wing else Vector3.ONE * .076
	var body = Basis(Vector3.BACK, angle * side).scaled_local(shape * size)
	return Transform3D(body, Vector3(side * .052, absf(angle) * .039, 0.) if wing else Vector3.ZERO)
