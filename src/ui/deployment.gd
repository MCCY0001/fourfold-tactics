extends RefCounted

# The miniature is visual only. Battle owns legal cells, costs and real units.
const D = preload("res://data/cards.gd")
var ghost: Node3D
var cell = -1
var pulses = []


func clear():
	cell = -1
	if is_instance_valid(ghost):
		ghost.hide()
		ghost.queue_free()
		ghost = null


func tint(k):
	if k in [16, 77, 79, 82]:
		return Color("75eaff")
	if k in D.TREATMENT or k in [14, 43]:
		return Color("7effbc")
	if k in [15, 24, 59, 64]:
		return Color("ff8953")
	if k in [22, 71, 75, 85, 88]:
		return Color("c099ff")
	return Color("ffdb79")


func miniature(m, k):
	var mesh
	if k in D.ARMY or k in D.BUILDINGS:
		mesh = m.model.actor({"k": k, "s": 0, "w": -1})
	elif k in [13, 14]:
		mesh = m.model.trap(k, 0)
	elif k in D.WEAPONS:
		m.model.held_item(k, 0., false)
		mesh = m.model.make(true)
		m.model.joints = {}
		mesh.position = Vector3(-.45, .18, -.19)
	else:
		# Floating spell focus, with an elemental core and orbiting fragments.
		var c = tint(k)
		m.model.box(0, 0, 0, .31, .31, .31, c.to_html(false), PI / 4.)
		m.model.box(0, 0, 0, .17, .17, .47, "ffffff", PI / 4.)
		for i in 6:
			var a = i * TAU / 6.
			m.model.box(cos(a) * .36, .13 * sin(2 * a), sin(a) * .36, .085, .085, .085, c.to_html(false), a)
		mesh = m.model.make()
		mesh.rotation.x = .55
	return mesh


func update(m, pos):
	cell = m.drop_cell(pos)
	if cell < 0:
		if ghost:
			ghost.hide()
		return
	var k = m.g.players[0].hand[m.chosen]
	if not ghost:
		ghost = Node3D.new()
		ghost.add_child(miniature(m, k))
		m.world.add_child(ghost)
	ghost.show()
	var spell = k in D.SPELLS and k not in [13, 14]
	var lift = .39 if m.handheld else .22
	if spell or k in D.WEAPONS or cell in m.g.units or cell in m.g.obstacles:
		lift += .94
	ghost.position = m.point(cell) + Vector3.UP * (lift + (.045 * sin(m.tick * 5.) if m.animals else 0.))
	ghost.scale = Vector3.ONE * (m.board_scale() if k in D.ARMY or k in D.BUILDINGS else m.spacing.x * .81)
	if k in D.ARMY and k != 32:
		ghost.rotation.x = -.205
	if spell:
		ghost.rotation.y = m.tick * 2.8 if m.animals else .4


func land(m, z, k, rate):
	if m.animals:
		pulses.append({"z": z, "time": m.tick, "speed": rate, "color": tint(k)})


func draw(h):
	var m = h.m
	if cell >= 0:
		var p = m.board_c[cell]
		var ok = cell in m.aim
		var ink = Color("85ffd5") if ok else Color("ff695f")
		h.draw_set_transform(p, 0., Vector2(1., m.tile.y / m.tile.x))
		var r = m.tile.x * .4
		h.draw_circle(Vector2.ZERO, r, Color(ink, .13))
		h.draw_circle(Vector2.ZERO, r, ink, false, 3., true)
		for i in 4:
			var a = i * PI * .5 + (m.tick if m.animals else 0.)
			h.draw_arc(Vector2.ZERO, r + 5, a, a + .68, 12, ink, 3., true)
		h.draw_set_transform(Vector2.ZERO)
		if not ok:
			for sign0 in [-1, 1]:
				var v = Vector2(10, sign0 * 10)
				h.draw_line(p - v, p + v, ink, 4., true)
	for i in range(pulses.size() - 1, -1, -1):
		var fx = pulses[i]
		var t = (m.tick - fx.time) / (.42 * fx.speed)
		if t >= 1.:
			pulses.remove_at(i)
			continue
		var p = m.board_c[fx.z]
		var r = m.tile.x * (.14 + .54 * (1. - pow(1. - t, 3.)))
		var ink = Color(fx.color, 1. - t)
		h.draw_set_transform(p, 0., Vector2(1., m.tile.y / m.tile.x))
		h.draw_circle(Vector2.ZERO, r, ink, false, 5. - t * 4., true)
		h.draw_circle(Vector2.ZERO, r * .77, Color(ink, ink.a * .6), false, 2., true)
		h.draw_set_transform(Vector2.ZERO)
		for j in 12:
			var a = j * TAU / 12.
			var q = p + Vector2(cos(a), sin(a) * .6) * r * .87
			h.draw_line(q, q + Vector2.UP * (4 + j % 3 * 4) * (1. - t), ink, 3., true)
