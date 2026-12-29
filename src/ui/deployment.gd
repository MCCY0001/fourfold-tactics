extends RefCounted

# The miniature is visual only. Battle owns legal cells, costs and real units.
const D = preload("res://data/cards.gd")
const SpellFX = preload("res://src/ui/spell_fx.gd")
const SpellModels = preload("res://src/world/spell_models.gd")
var ghost: Node3D
var cell = -1
var pulses = []
var arrival = 0.


func clear():
	arrival = 0.
	cell = -1
	if is_instance_valid(ghost):
		ghost.hide()
		ghost.queue_free()
		ghost = null


func tint(k):
	return Color(SpellFX.COLORS.get(k, "ffdb79"))


func miniature(m, k, side = 0):
	var mesh
	if k in D.ARMY or k in D.BUILDINGS:
		mesh = m.model.actor({"k": k, "s": side, "w": -1})
	elif k in [13, 14]:
		mesh = m.model.trap(k, 0)
	elif k in D.WEAPONS:
		mesh = m.model.Sculpt.new()
		mesh.weapon_preview(k)
	else:
		mesh = SpellModels.new(m.model).create(k)
		mesh.rotation.x = -.53
	return mesh


func pin(m, k, z, side):
	clear()
	if k not in D.ARMY and k not in D.BUILDINGS:
		return
	cell = z
	ghost = Node3D.new()
	ghost.add_child(miniature(m, k, side))
	m.world.add_child(ghost)
	ghost.position = m.point(z) + Vector3.UP * .06
	ghost.scale = Vector3.ONE * m.board_scale()


func update(m, pos, dt = 1.):
	cell = m.action_cell(pos)
	if cell < 0:
		arrival = 0.
		if ghost:
			ghost.hide()
		return
	var k = m.g.players[0].hand[m.chosen]
	if not ghost:
		ghost = Node3D.new()
		ghost.add_child(miniature(m, k))
		m.world.add_child(ghost)
	arrival = minf(1.,arrival + dt * 7.4)
	ghost.show()
	var rise = 1. if m.profile.reduced_motion else smoothstep(0.,1.,arrival)
	if k in D.WEAPONS:
		var preview = ghost.get_child(0)
		var hero = m.g.heroes[0]
		var fit = cell == hero.z and cell in m.aim
		if fit != preview.get_meta("fitted", false):
			preview.weapon_preview(k, hero.race if fit else -1)
			preview.set_meta("fitted", fit)
		if fit:
			var actor = m.bodies[hero.id].get_child(0).get_child(0).get_meta("sculpt")
			ghost.transform = Transform3D.IDENTITY
			preview.global_transform = actor.global_transform.translated(Vector3.UP * preview.DROP_HEIGHT).scaled_local(Vector3.ONE*maxf(.001,rise))
			return
	var visible_units = m.g.observed(0).units
	var spell = (k in D.SPELLS or k == D.CRYSTAL) and k not in [13, 14]
	var bob = .045 * sin(m.tick * 5.) if m.animals else 0.
	var lift = .39 if m.handheld else .22
	if spell or k in D.WEAPONS or cell in visible_units or cell in m.g.obstacles:
		lift += .94
	ghost.position = m.point(cell) + Vector3.UP * (lift + bob)
	ghost.scale = Vector3.ONE * (m.board_scale() if k in D.ARMY or k in D.BUILDINGS else m.spacing.x * .81)
	if k in D.ARMY and k != 32:
		ghost.rotation.x = -.205
	if spell:
		var sway = .29 * sin(m.tick * 2.14) if m.animals else .12
		ghost.rotation.y = m.current_pan.x + sway
		ghost.scale = Vector3.ONE * minf(1.22, m.spacing.x * .97)
		# Clear a standing target. On the far rank the crest occupies the
		# top of the screen, so move the preview beside the reticle instead.
		var height = 2.08 if cell in visible_units else 1.27
		var at = m.point(cell) + Vector3.UP * (height + bob)
		var screen = m.cam.unproject_position(at)
		if screen.y < 82. + m.tile.x * .52 or cell - 9 in visible_units or cell - 18 in visible_units:
			var side = 1 if m.board_c[cell].x < 800 else -1
			if cell + side in visible_units or cell - 9 + side in visible_units:
				side = -side
			at = m.point(cell) + m.cam.basis.x * (.91 * m.spacing.x * side)
			at += m.cam.basis.z * 1.61 + m.cam.basis.y * (.19 if screen.y < 82. else .84)
		ghost.position = at
	ghost.scale *= maxf(.001, rise)


func land(m, z, k, rate, play_cast=true):
	if k in D.SPELLS:
		# A mirror gate borrows the transit pulse but has its own arrival sound.
		if play_cast:
			m.sound.fx("cast" + str(k), -1.,1.,z)
		var force = SpellFX.QUAKE.get(k, 0.)
		if force > 0. and not m.profile.reduced_motion:
			m.impact.shake_at = m.tick
			m.impact.shake_gain = force
	if not m.animals:
		return
	if k in [15, 16, 24]:
		SpellFX.scatter(m, SpellModels.new(m.model).fragments(k), k, z, rate)
	var fx = {"z": z, "k": k, "time": m.tick, "speed": rate, "color": tint(k), "side": m.g.side}
	if k == 77:
		fx.cells = ([z] + m.g.adj(z)).filter(func(n): return n in m.g.ice)
	pulses.append(fx)


func draw(h):
	var m = h.m
	if cell >= 0:
		var p = m.board_c[cell]
		var ok = m.anchor == cell or m.g.side == 1 or cell in m.aim or m.crystal_selected()
		var ink = Color("85ffd5") if ok else Color("ff695f")
		h.draw_set_transform(p, 0., Vector2(1., m.tile.y / m.tile.x))
		var r = m.tile.x * .4
		h.draw_circle(Vector2.ZERO, r, Color(ink, .13))
		h.draw_circle(Vector2.ZERO, r, ink, false, 3., true)
		for i in 4:
			var a = i * PI * .5 + (m.tick if m.animals else 0.)
			h.draw_arc(Vector2.ZERO, r + 5, a, a + .68, 12, ink, 3., true)
		h.draw_set_transform(Vector2.ZERO)
		if ok and m.dragging:
			h.ThemeKit.tick(h,p+Vector2(r*.78,-r*.7),12.,ink)
		if not ok:
			for sign0 in [-1, 1]:
				var v = Vector2(10, sign0 * 10)
				h.draw_line(p - v, p + v, ink, 4., true)
	SpellFX.draw(h,ghost,cell)
	if not m.animals:
		pulses.clear()
		return
	for i in range(pulses.size() - 1, -1, -1):
		var fx = pulses[i]
		var length = .68 if fx.k in D.SPELLS else .42
		var t = (m.tick - fx.time) / (length * fx.speed)
		if t >= 1.:
			pulses.remove_at(i)
			continue
		if fx.k in D.SPELLS:
			SpellFX.pulse(h, fx, t)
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
