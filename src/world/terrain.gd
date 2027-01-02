extends RefCounted
## Individual beveled paving stones in board coordinates. No camera or
## landscape image is involved. The playing plane is exactly y = 0.
const Mason = preload("res://src/world/stonework.gd")
const PAVERS = ["c3c1a6", "98bbcd", "977074", "867e9f", "c9b89c", "8e8177", "c28e5c", "829497"]


static func make(biome, extent, spacing):
	var b = Mason.new(203 + biome)
	var size = Vector2i((extent * 2. / spacing).round())
	var base = Color(PAVERS[biome])
	# Extend the recessed bed past the clipped rear corners. At low zoom
	# the camera otherwise sees sky between a bevel and the rear coping.
	var margin = .28
	b.slab(Vector3.DOWN * .063, Vector3(9. + margin, .38, extent.y * 2. + margin), base.darkened(.49))
	var joint = [.008, .007, .009, .009, .008, .012, .009, .007][biome]
	var bevel = [.021, .017, .025, .022, .022, .024, .018, .019][biome]
	for y in size.y:
		for x in size.x:
			var center = Vector3((x - size.x / 2) * spacing.x, 0., (y - size.y / 2) * spacing.y)
			var tint = base * (1. + b.noise(.034) - .022 * ((x + y) % 2))
			# A shallow rear bevel keeps the coping behind the last row at low camera angles.
			var notch = [.041, .038, .036, .035, .044, .039, .037, .038][biome] + b.noise(.018 if biome else .022)
			b.slab(
				center,
				Vector3(spacing.x - joint, .18, spacing.y - joint),
				tint,
				minf(.014, bevel) if y == 0 else bevel,
				minf(.026, notch) if y == 0 else notch
			)
	return b.finish()
