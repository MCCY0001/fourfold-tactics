extends "res://tools/grove/brush.gd"
## The old living waypost, along with the low vegetation other builders use.
const ROOT = Color("965335")
const LICHEN = Color("a2b844")
const CORAL = Color("ef7552")
const WHITE = Color("fff4cf")
const UNDER = Color("597858")
const BOUGH = Color("704336")


func fern(p, size, tone = Color.WHITE, yaw = 0.):
	var span = X.rotated(UP, yaw)
	var axis = Z.rotated(UP, yaw)
	spray(p + UP * size * .24, span * size, (UP - axis * .64) * size * .61, 3, tone, .15)
	for i in 4:
		var dir = radial(i * 2.4 + yaw)
		var tip = p + (dir * (.29 + vary(.14)) + UP * (.23 + vary(.16))) * size
		leaf(p, tip, .089 * size, tint(Color("81b345") * tone, 1. + vary(.25)))


func blossom(p, radius, dye):
	for i in 5:
		var dir = radial(i * TAU / 5.)
		var side = dir.cross(UP)
		var tip = p + (dir + UP * (.33 + vary(.12))) * radius
		var mid = p.lerp(tip, .61)
		quad(p, mid - side * radius * .34, tip, mid + side * radius * .34, tint(dye, 1. + vary(.11)), LEAF)
	column(p, radius * .26, radius * .34, Color("ffb83a"), METAL, 5, .73)


func flowers(p, radius, dye = WHITE, count = 6):
	for i in count:
		var b = p + radial(i * 2.4) * radius * rng.randf()
		var a = b + Vector3(vary(.12), .22 + vary(.09), vary(.086))
		rod(b, a, .012, .006, UNDER, LEAF, 4, false)
		leaf(b.lerp(a, .26), a + radial(i) * .114, .04, LICHEN)
		blossom(a, .064 + vary(.023), dye)


func ivy(top, length0, angle = 0., color = Color.WHITE):
	var dir = X.rotated(UP, angle)
	var face = Z.rotated(UP, angle)
	var p = top + face * .051
	var size = minf(.52, length0 * .47)
	spray(p - UP * length0 * .43, dir * size, (UP - face * .07) * length0, 2, color, .065)
	fern(top + UP * .014, size * 1.14, color, angle)
	if length0 > .86:
		spray(
			p + dir * .16 - UP * .24 * length0,
			dir * size * .66,
			(UP + dir * .19 - face * .12) * length0 * .63,
			2,
			tint(color, .84),
			.16
		)


func mossy(p, size):
	for j in 3:
		var q = p + Vector3(vary(.31), vary(.03), vary(.28)) * size
		var dir = X.rotated(UP, vary(.5))
		spray(q, dir * size * .42, (UP - Z * .64) * size * .31, j % 2, Color("beb864"))


func cluster(p, r, tone, count = 7):
	# A curved spray over the cap and offset fans in the round give a crown
	# depth and natural parallax through the full Tab arc.
	var phase = vary()
	spray(p + UP * r * .2, X * 2.17 * r, (UP - Z * .69) * r * 1.46, 0, tone, .16)
	for j in count:
		var a = phase + j * 2.4
		var tip = radial(a)
		var tilt = vary(.44)
		var center = p + (tip * (.68 + vary(.23)) + UP * (vary(.39) + .019 * j)) * r
		var side = X.rotated(UP, tilt).rotated(Z, vary(.31))
		var crown_light = 1. + (center.y - p.y) / r * .27 + vary(.12)
		var size = (1.37 + vary(.38)) * r
		spray(
			center,
			side * size,
			(UP - Z * (.73 + vary(.47))) * size * .69,
			j % 2,
			tint(tone, crown_light),
			.165
		)


func bough(control, radii, color, detail = 10):
	sweep(control, radii, color, BARK, detail, 3, vary(.58), .155)


func oak():
	var trunk = [
		Vector3(-7.25, -1.97, 4.56),
		Vector3(-7.63, -.47, 4.96),
		Vector3(-7.04, .48, 4.56),
		Vector3(-7.21, 1.32, 4.28),
		Vector3(-7.98, 2.11, 3.85),
		Vector3(-8.15, 3.16, 3.1),
		Vector3(-8.62, 4.04, 2.31),
		Vector3(-8.24, 5.21, 1.65),
		Vector3(-7.43, 6.21, 1.38)
	]
	bough(trunk, [1.51, 1.21, .93, .816, .86, .745, .682, .51, .22], ROOT, 20)
	# Raised ridges trace the turn in the trunk and run into buttresses.
	for j in 10:
		var points = []
		var widths = []
		for k in trunk.size():
			var dir = radial(.628 * j + .84 * sin(k * .76) + k * .21)
			var w = [1.41, 1.1, .851, .752, .785, .678, .56, .44, .137][k]
			points.append(trunk[k] + dir * w)
			widths.append(minf(.19, w * .201) * (.84 + vary(.12)))
		sweep(points, widths, tint(ROOT, .87 + vary(.28)), BARK, 7, 3, .42, .13)
	var roots = [
		[Vector3(-6.02, -.14, 4.12), Vector3(-5.29, -.5, 4.76), Vector3(-4.98, -1.59, 5.32)],
		[Vector3(-6.49, -.12, 5.19), Vector3(-6.03, -.38, 5.95), Vector3(-5.13, -1.41, 6.66)],
		[Vector3(-7.11, .23, 5.87), Vector3(-6.81, -.54, 6.52), Vector3(-7.42, -1.55, 7.82)],
		[Vector3(-8.2, .19, 5.66), Vector3(-8.91, -.19, 6.37), Vector3(-8.63, -1.49, 7.7)],
		[Vector3(-8.27, .13, 4.04), Vector3(-9.48, -.56, 3.75), Vector3(-10.39, -1.51, 4.28)],
		[Vector3(-6.74, -.18, 3.36), Vector3(-6.51, -.56, 2.78), Vector3(-5.67, -1.44, 2.53)]
	]
	for chain in roots:
		bough(
			[trunk[3], trunk[2].lerp(chain[0], .47) + UP * .16] + chain,
			[.32, .438, .32, .192, .029],
			tint(ROOT, 1. + vary(.15)),
			11
		)
		mossy(chain[0] + UP * .264, .71)
	var arms = [
		[trunk[5], Vector3(-7.88, 4.12, 2.17), Vector3(-6.83, 6.04, .94), Vector3(-6.08, 6.46, .49)],
		[trunk[5], Vector3(-9.13, 3.74, 3.24), Vector3(-9.64, 5.31, 4.17), Vector3(-9.23, 6.71, 4.86)],
		[trunk[4], Vector3(-8.68, 2.49, 2.07), Vector3(-8.73, 2.17, .27), Vector3(-7.04, 1.26, -.33)],
		[trunk[6], Vector3(-9.31, 4.71, 1.), Vector3(-9.86, 5.15, -1.01), Vector3(-10.93, 5.48, -1.46)],
		[trunk[7], Vector3(-7.12, 6.07, 2.14), Vector3(-6.48, 7.44, 2.88), Vector3(-6.03, 8.34, 3.27)]
	]
	for chain in arms:
		bough(chain, [.496, .37, .22, .10], BOUGH, 12)
		if chain == arms[2]:
			continue
		cluster(chain[-1], .91, Color("d9da90"))
		cluster(chain[-2], .64, Color("98b7ac"))
	bough(
		[trunk[5], Vector3(-8.81, 4.05, 4.39), Vector3(-9.13, 4.68, 5.11), Vector3(-8.91, 5.63, 6.32)],
		[.36, .23, .18, .06],
		ROOT
	)
	for q in [Vector3(-9.76, 4.48, 4.91), Vector3(-9.39, 5.98, 4.56), Vector3(-9.31, 7.01, 6.2)]:
		cluster(q, .864, Color("dae697"))
	for p in [Vector3(-6.35, .55, 5.19), Vector3(-7.06, 1.71, 4.93), Vector3(-8.36, 2.61, 4.62)]:
		mossy(p, 1.43)
		ivy(p, .66, 0., Color("a8c686"))
	# A second, more distant limb leans behind the watch, above its roofline.
	bough(
		[
			Vector3(-8.7, -1.8, -3.5),
			Vector3(-8.2, 1., -3.),
			Vector3(-8.7, 2.37, -2.6),
			Vector3(-7.45, 3.36, -2.11),
			Vector3(-5.56, 4.05, -2.43),
			Vector3(-4.63, 4.93, -2.86)
		],
		[.89, .6, .45, .39, .22, .064],
		BOUGH
	)
	for k in 5:
		cluster(Vector3(-8.71 + k * .65, 3.98 + k * .38, -2.43 + vary(.84)), .78, Color("b2ce99"), 5)
	ivy(Vector3(-8.13, 3.19, -1.94), 1.63)
	# The canopy guide rope in 林冠望哨 is attached to two branches.
	rope(Vector3(-9.38, 3.52, 3.54), Vector3(-7.65, 2.64, 4.29), .28, .032, Color("d2a467"))

	for a in [
		Vector3(-6.68, .238, 5.711),
		Vector3(-6.94, 1.616, 4.926),
		Vector3(-8.272, 2.037, 4.652),
		Vector3(-7.836, -.33, 6.116),
		Vector3(-6.276, .07, 4.426)
	]:
		fern(a, .638, Color("afcb87"))
		flowers(a, .147, WHITE, 5)
	for j in 4:
		var a = Vector3(-7.245 + j * .09, .247 + j * .12, 5.476)
		column(a, .067, .045, BEAM, WOOD, 6, 2.333)
		column(a + UP * .049, .16, .067, Color("cc6139"), WOOD, 8, .484)
	# Small forks, lichen and intertwined roots break up the smooth main limbs.
	var branch = [
		Vector3(-7.913, 2.748, 3.713),
		Vector3(-7.419, 3.321, 3.542),
		Vector3(-7.471, 3.811, 3.138),
		Vector3(-7.368, 4.295, 2.861)
	]
	bough(branch, [.219, .16, .088, .019], BOUGH, 9)
	cluster(branch[-1], .292, Color("b7d694"), 3)
	for q in [Vector3(-7.882, 2.312, 4.475), Vector3(-7.018, .657, 5.371), Vector3(-7.16, .227, 5.883)]:
		mossy(q, .941)
		ivy(q, .448, -.29, Color("a4c28a"))
	for j in 4:
		var start = roots[j][0]
		var tip = roots[j][-1]
		var side = (tip - start).cross(UP).normalized()
		sweep(
			[start + UP * .165, start.lerp(tip, .42) + side * .36 + UP * .226, tip + side * .3 - UP * .312],
			[.107, .088, .018],
			BOUGH,
			BARK,
			7,
			3,
			.35,
			.09
		)


func distant_tree(p, height, radius, dye):
	var shift = Vector3(vary(.8), 0., vary(.71))
	var crown = p + UP * height + shift
	var knee = p.lerp(crown, .56) - shift * .56
	sweep([p, knee, crown], [radius * .215, radius * .108, .048], BOUGH, BARK, 7, 2, .37, .146)
	for k in 3:
		var tip = crown + radial(2.4 * k + p.z) * radius * .66 - UP * (.22 + vary(.24)) * radius
		var fork = knee.lerp(tip, .56) - UP * .21
		sweep([knee, fork, tip], [.136, .082, .024], BOUGH, BARK, 5, 1)
		cluster(tip, radius * .65, tint(dye, .94 + vary(.09)), 3)
	cluster(crown, radius * .79, dye, 5)


# Folded ranges descend into the water. Leave no gap between peaks
# when the player moves to either extreme of the panoramic sweep.
func range_fold(layer):
	var rows = []
	var tone = [Color("628498"), Color("467885"), Color("395c60")][layer]
	for i in range(-72, 73):
		var x = i * .393
		var phase = x * .98 + layer * 3.6
		var crest = .91 * sin(phase * .876) + .55 * cos(phase * .47) + .22 * cos(phase * 2.68) + vary(.171)
		var z = -24.16 + layer * 4.69 + 1.14 * cos(phase * .56) + vary(.3)
		var top = 1.5 - layer * .095 + crest * (1. - .22 * layer) + .146 * absf(x)
		if layer == 2:
			top -= .89
		var row = []
		var j = 0
		for v in [
			Vector2(.0, .0),
			Vector2(.34, .41),
			Vector2(.81, .87),
			Vector2(1.24, 1.68),
			Vector2(2.17, 3.62),
			Vector2(2.47, 7.)
		]:
			var pt = Vector3(
				x + vary(.091) + sin(phase * .6) * v.x * .3, top - v.y + vary(.14), z + v.x + vary(.138)
			)
			row.append(pt)
			if not rows.is_empty() and j > 0:
				var dye = tint(tone, .81 + .211 * cos(phase * 1.3) + vary(.081))
				quad(rows[j - 1], rows[j], pt, row[j - 1], dye, CLIFF)
			j += 1
		rows = row
		if layer >= 1 and i % 2 == 0:
			var r = .813 + vary(.378)
			spray(row[0], X * 2.26 * r, (UP - Z * .64) * r * 1.77, int(i % 3 == 0), Color("92bea6"))
			if layer == 2:
				spray(row[2] + Z * .409, X * r * 2.46, (UP - Z * .621) * r * 1.893, 0, Color("9ea674"))


func valley():
	# The sky plane sits beyond both ridge ranges and below the river.
	quad(
		Vector3(-50., -10., -34.),
		Vector3(50., -10., -34.),
		Vector3(50., 30., -34.),
		Vector3(-50., 30., -34.),
		Color.WHITE,
		SKY
	)
	for j in 3:
		range_fold(j)
	for i in range(-8, 9):
		var p = Vector3(i * 1.96 + vary(.53), -2.4, -12.3 + vary(1.2))
		var h = 3.72 + absf(p.x) * .118 + vary(.758)
		distant_tree(p, h, 1.56 + vary(.38), Color("88a8aa"))
	for s in [-1, 1]:
		for i in 8:
			var p = Vector3(s * (12.43 + vary(.66)), -2.23, -9.7 + i * 2.79)
			distant_tree(p, 5.1 + vary(1.57), 1.91 + vary(.52), Color("86a996"))
		for i in 4:
			var p = Vector3(s * (5.21 + i * 1.61), -1.62, -8.33 - vary(1.18))
			distant_tree(p, 5.12 + vary(1.57), 1.7 + vary(.41), Color("bdc78a"))
	# Broad trees at the far ends of the high footbridge frame the distant pass.
	for p in [Vector3(-4.86, -.23, -8.3), Vector3(4.85, -.23, -8.62)]:
		distant_tree(p, 4.45, 2.18, Color("b7d797"))
		ivy(p + Vector3(.57, 4.31, 1.24), 1.88)
