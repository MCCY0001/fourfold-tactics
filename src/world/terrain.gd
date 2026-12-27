extends RefCounted
## Individual beveled paving stones in board coordinates. No camera or
## landscape image is involved. The playing plane is exactly y = 0.
const Mason = preload("res://src/world/stonework.gd")
const PAVERS = ["c3c1a6", "a3bcd1", "ac624d", "766d9f", "c6b79c", "987360", "bd8a51", "bb98ac"]


static func make(biome, extent, spacing):
	var b = Mason.new(203 + biome)
	var size = Vector2i((extent * 2. / spacing).round())
	var base = Color(PAVERS[biome])
	# Extend the recessed bed past the clipped rear corners. At low zoom
	# the camera otherwise sees sky between a bevel and the rear coping.
	var margin = .28 if biome == 0 else 0.
	b.slab(Vector3.DOWN * .063, Vector3(9. + margin, .38, extent.y * 2. + margin), base.darkened(.49))
	var joint = .008 if biome == 0 else .011
	var bevel = .021 if biome == 0 else .029
	for y in size.y:
		for x in size.x:
			var center = Vector3((x - size.x / 2) * spacing.x, 0., (y - size.y / 2) * spacing.y)
			var tint = base * (1. + b.noise(.034) - .022 * ((x + y) % 2))
			b.slab(
				center,
				Vector3(spacing.x - joint, .18, spacing.y - joint),
				tint,
				bevel,
				(.041 if biome == 0 else .067) + b.noise(.022)
			)
	return b.finish()
