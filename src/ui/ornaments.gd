extends RefCounted

# Shared cut brass, enamel inlay and lacquered timber for the 1600 x 900 canvas.
const BRASS = Color("cf9857")
const LIGHT = Color("ffe9a2")
const OXIDE = Color("654127")
const INSET = Color("0d101c")
const TEAL = Color("6ce9de")


static func cut(h, r, n, c):
	var x = r.position.x
	var y = r.position.y
	var a = r.end.x
	var b = r.end.y
	var d = minf(n, minf(r.size.x, r.size.y) * .42)
	h.draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(x + d, y),
				Vector2(a - d, y),
				Vector2(a, y + d),
				Vector2(a, b - d),
				Vector2(a - d, b),
				Vector2(x + d, b),
				Vector2(x, b - d),
				Vector2(x, y + d)
			]
		),
		c
	)


static func stud(h, p, radius, tint):
	h.draw_circle(p + Vector2.DOWN * 1.4, radius + 1., INSET)
	h.draw_circle(p, radius, tint.darkened(.36))
	h.draw_circle(p - Vector2.ONE * .6, radius * .74, tint)
	h.draw_circle(p - Vector2.ONE * radius * .34, radius * .32, LIGHT)


static func frame(h, r, color, rim):
	var big = r.size.x >= 290 and r.size.y >= 100
	var bevel = 14. if big else 7.
	cut(h, Rect2(r.position + Vector2(1, 5), r.size), bevel, Color("0a0712ac"))
	cut(h, r, bevel, Color("1e1420"))
	cut(h, r.grow(-1.5), bevel - 1, rim.darkened(.31))
	cut(h, r.grow(-3.4), bevel - 2, color)
	h.draw_line(
		r.position + Vector2(bevel, 2), Vector2(r.end.x - bevel, r.position.y + 2), rim.lightened(.24), 1.8
	)
	if not big:
		return
	h.draw_texture_rect(
		h.shadow_map,
		Rect2(r.position + Vector2(7, 4), Vector2(r.size.x - 14, r.size.y * .84)),
		false,
		Color(rim, .064)
	)
	for a in [-1, 1]:
		for b in [-1, 1]:
			var p = r.get_center() + (r.size * .5 - Vector2.ONE * 5.) * Vector2(a, b)
			var x = Vector2(-a, 0)
			var y = Vector2(0, -b)
			h.draw_polyline(
				PackedVector2Array(
					[
						p + x * 36,
						p + x * 20 + y * 3,
						p + x * 13 + y * 3,
						p + y * 13 + x * 3,
						p + y * 20 + x * 3,
						p + y * 29
					]
				),
				rim,
				1.8
			)
			h.jewel(p + (x + y) * 4.3, 4.5, rim)


static func plaque(h, r, primary, hot, enabled, wood = false, ribbon = false, ready = false):
	var small = r.size.x < 110 or r.size.y < 46
	var bevel = minf(19., r.size.y * .29) if not small else 8.
	if ribbon:
		bevel = r.size.y * .4
	var edge = LIGHT if hot and enabled else (Color("f5b65c") if primary else BRASS)
	var top = Color("ef9840") if primary else Color("426070")
	var face = Color("b9471c") if primary else Color("1a3343")
	if wood:
		face = Color("9e381d") if primary else Color("4d2722")
		top = Color("e79239") if primary else Color("965437")
	if ready:
		edge = Color("aaf9a2")
		face = Color("105938")
		top = Color("26ab67")
	if not enabled:
		top = Color("49505a")
		face = Color("272b38")
		edge = Color("7c7571")
	elif hot:
		face = face.lightened(.1)
		top = top.lightened(.14)
		h.draw_texture_rect(h.shadow_map, r.grow(17), false, Color(edge, .46))
	cut(h, Rect2(r.position + Vector2(0, 4), r.size), bevel, Color("060914b5"))
	cut(h, r, bevel, INSET)
	cut(h, r.grow(-1.5), bevel - 1, edge.darkened(.34))
	cut(h, Rect2(r.position + Vector2(2, 1.5), r.size - Vector2(4, 6)), bevel - 2, edge)
	cut(h, r.grow(-4), bevel - 3, OXIDE if primary else INSET)
	cut(h, r.grow(-5.5), bevel - 4, face.darkened(.23))
	cut(h, Rect2(r.position + Vector2(6, 5), r.size - Vector2(12, 14)), bevel - 5, face)
	var w = r.size.x - 2 * bevel
	var p = r.position + Vector2(bevel, 6)
	h.draw_line(p, p + Vector2.RIGHT * w, top, 2)
	h.draw_line(p + Vector2.DOWN * 3, p + Vector2(w, 3), Color(top, .29), 3)
	if wood:
		for j in 8:
			var start = p + Vector2(fposmod(j * .381, .84) * w, 6 + j * (r.size.y - 22) / 8.)
			h.draw_line(start, start + Vector2(w * (.08 + .026 * (j % 3)), -1), Color(top, .27), 1.6)
	if not small and w >= 91:
		for s in [-1, 1]:
			var q = r.get_center() + Vector2.RIGHT * s * (r.size.x * .5 - 12)
			if ribbon:
				h.jewel(q, 5, edge)
			else:
				stud(h, q, 3.4, edge)
	if primary and enabled:
		h.draw_texture_rect(h.shadow_map, r.grow(-6), false, Color("ffbb4140"))


static func trim_line(h, y, x, width, tint):
	var center = Vector2(x + width * .5, y)
	for side in [-1, 1]:
		var dir = Vector2.RIGHT * side
		h.draw_line(center + dir * 16, center + dir * width * .5, Color(tint, .63), 1.6)
		h.draw_line(
			center + dir * 19 + Vector2.UP * 4,
			center + dir * minf(95, width * .33) + Vector2.UP * 4,
			tint,
			1.
		)
		h.jewel(center + dir * 19, 4, tint)
	h.jewel(center, 9, tint)


static func pennant(h, p, size, color):
	var x = Vector2(size.x * .5, 0)
	var y = Vector2(0, size.y)
	var poly = PackedVector2Array([p - x, p + x, p + x + y * .82, p + y, p - x + y * .82, p - x])
	h.draw_colored_polygon(poly, color.darkened(.14))
	h.draw_colored_polygon(PackedVector2Array([p, p + x, p + x + y * .82, p + y]), color)
	h.draw_polyline(poly, BRASS, 2.)
	h.draw_line(p - x * 1.12, p + x * 1.12, LIGHT, 3)
	for i in [-1, 1]:
		stud(h, p + x * 1.12 * i, 3.3, BRASS)


static func seal(h, p, r, tint):
	h.draw_circle(p + Vector2.DOWN * 2, r + 3, INSET)
	for radius in [1., .94, .85, .77]:
		var c = BRASS if radius == 1. else (LIGHT if radius == .94 else (OXIDE if radius == .85 else tint))
		h.draw_circle(p, r * radius, c)
	h.draw_arc(p, r * .63, PI, TAU, 20, Color(LIGHT, .5), 1.9, true)


# Pixel miniatures on item tiles. The dark contour keeps metal legible on bright sockets.
const PATTERNS = [
	[
		"...+...+...",
		"..+++.+.++.",
		"..+###.##+.",
		"..+######+.",
		"..++++++++.",
		"..+#****#+.",
		"..+#....#+.",
		"...+....+.."
	],
	[
		"..++...++..",
		".+##+.+##+.",
		"+###+++###+",
		"+###+*+###+",
		"++#######++",
		"..+#####+..",
		"..+++*+++..",
		"..+#####+.."
	],
	[
		"....+++....",
		"..++###++..",
		".+##***##+.",
		"+##*###*##+",
		"+++++++++++",
		"+##+###+##+",
		".++#####++.",
		"...+++++..."
	],
	[
		"..+++*+++..",
		"..+#####+..",
		"..+#++#+#..",
		".+##+.+##+.",
		".+##+.+##+.",
		"+###+.+###+",
		"+++++.+++++",
		"..+.....+.."
	],
	[
		".++++.++++.",
		".+##+.+##+.",
		"..+#+..+#+.",
		"..+#+..+#+.",
		"..+##+.+##+",
		".+###*+###+",
		".++++.++++.",
		"..........."
	],
	[
		"+.........+",
		"++.......++",
		"+#+.....+#+",
		"+##+.*.+##+",
		"++##+++##++",
		".+##+*+##+.",
		"..+++*+++..",
		"...+...+..."
	]
]


static func icon(h, p, slot, cloth, edge, design, scale = 4.):
	var pat = PATTERNS[slot]
	var origin = p - Vector2(5.5, 4.) * scale
	h.draw_texture_rect(h.shadow_map, Rect2(p - Vector2(36, 29), Vector2(72, 58)), false, Color(edge, .24))
	for j in pat.size():
		for i in pat[j].length():
			var mark = pat[j][i]
			if mark == ".":
				continue
			var base = edge if mark == "+" else (LIGHT if mark == "*" else cloth)
			if mark == "#" and (i + j * 3 + design) % 7 == 0:
				base = edge.darkened(.23)
			var rect = Rect2(origin + Vector2(i, j) * scale, Vector2.ONE * (scale + .32))
			h.draw_rect(Rect2(rect.position + Vector2(0, 2.1), rect.size), INSET)
			h.draw_rect(rect, base.lightened(.17) if j < 3 else base.darkened(.06 * (j - 3)))
	if design >= 0:
		for i in design % 3 + 1:
			for s in [-1, 1]:
				var t = origin + Vector2(5 + s * (3 + i), 1 - i if design > 2 else 2 + i) * scale
				h.draw_rect(Rect2(t, Vector2.ONE * scale), edge if i % 2 == 0 else LIGHT)
		if design >= 3:
			h.jewel(p + Vector2(0, -scale * 2), scale * 1.66, edge)
