extends RefCounted
## Individual beveled paving stones in board coordinates. No camera or
## landscape image is involved. The playing plane is exactly y = 0.
const Mason = preload("res://src/world/stonework.gd")
const PAVERS = ["bdb287", "a3bcd1", "ac624d", "766d9f", "c6b79c", "987360", "bd8a51", "bb98ac"]


static func make(biome, extent, spacing):
	var b = Mason.new(203 + biome)
	var size = Vector2i((extent * 2. / spacing).round())
	var base = Color(PAVERS[biome])
	b.slab(Vector3.DOWN * .063, Vector3(9., .38, extent.y * 2.), base.darkened(.49))
	for y in size.y:
		for x in size.x:
			var center = Vector3((x - size.x / 2) * spacing.x, 0., (y - size.y / 2) * spacing.y)
			var tint = base * (1. + b.noise(.034) - .022 * ((x + y) % 2))
			b.slab(center, Vector3(spacing.x - .011, .18, spacing.y - .011), tint, .029, .067 + b.noise(.022))
	return b.finish()
