extends RefCounted

# The miniature is visual only. Battle owns legal cells, costs and real units.
const D = preload("res://data/cards.gd")
const SpellFX = preload("res://src/ui/spell_fx.gd")
const SpellModels = preload("res://src/world/spell_models.gd")
var ghost: Node3D
var cell = -1
var pulses = []
var arrival = 0.
var dust_quad: QuadMesh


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
	elif k in [13, 14, 175]:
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
	ghost.position = m.point(z)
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
	var spell = (k in D.SPELLS or k == D.CRYSTAL) and k not in [13, 14, 175]
	var bob = .045 * sin(m.tick * 5.) if m.animals else 0.
	var lift = .39 if m.handheld else .22
	var blocked = cell in visible_units or cell in m.g.obstacles
	if spell or k in D.WEAPONS or blocked:
		lift += .94
	elif k in D.BUILDINGS or (k in D.ARMY and k not in m.Game.FLY):
		lift = 0.
		bob = 0.
	ghost.position = m.point(cell) + Vector3.UP * (lift + bob)
	ghost.scale = Vector3.ONE * (m.board_scale() if k in D.ARMY or k in D.BUILDINGS else m.spacing.x * .81)
	if k in m.Game.FLY:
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


# One depth-tested particle batch per impact, sampled on the deployment clock.
func raise_dust(m,z,rate,building):
	if not dust_quad:
		var soft = GradientTexture2D.new()
		soft.gradient = Gradient.new()
		soft.gradient.offsets = PackedFloat32Array([0.,.5,.82,1.])
		soft.gradient.colors = PackedColorArray([Color.WHITE,Color("ffffffdf"),Color("ffffff57"),Color("ffffff00")])
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(.5,.5)
		soft.fill_to = Vector2(1.,.5)
		soft.width = 32
		soft.height = 32
		var mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.albedo_texture = soft
		dust_quad = QuadMesh.new()
		dust_quad.material = mat
	var cloud = MultiMeshInstance3D.new()
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = dust_quad
	mm.instance_count = 42 if building else 34
	cloud.multimesh = mm
	m.world.add_child(cloud)
	cloud.position = m.point(z)
	var film = m.enqueue("dust",cloud,0.,(.62 if building else .84)*rate,{"cell":z,"building":building})
	dust_frame(m,film,0.)


func dust_frame(m,f,u):
	if u>=1. or not m.animals:
		f.body.queue_free()
		return
	var mm=f.body.multimesh
	var camera=m.cam.global_basis.orthonormalized()
	var scale_factor=m.board_scale()
	for i in mm.instance_count:
		var angle=2.39996*i+f.cell*.73
		var seed=fposmod(i*.38197+f.cell*.17,1.)
		var offset=Vector3(cos(angle),0.,sin(angle))
		var size:float
		var aspect:float
		var color:Color
		if f.building:
			# Thick tufts under a shorter ballistic spray of grit.
			var grit=i>=26
			var t=clampf((u-.08*seed)*(1.55 if grit else 1.1),0.,1.)
			var spread=1.-pow(1.-t,3.)
			offset*=.25+(.32+.30*seed)*spread
			offset.y=.035+((.6+1.26*seed)*t*(1.-t) if grit else (.12+.33*seed)*t)
			size=.044+.051*seed if grit else (.18+.39*spread)*(.68+.54*seed)
			aspect=1. if grit else .72
			color=Color("88542d").lerp(Color("fff1c9"),seed)
			color.a=(1. if grit else .82)*smoothstep(0.,.075,t)*(1.-smoothstep(.12,1.,t))
		else:
			# A low, almost continuous dust ring slows and thins out at the edge.
			var spread=1.-pow(1.-u,2.)
			offset*=.16+(.48+.055*sin(angle*5.)+.035*seed)*spread
			offset.y=.026+.058*seed*sin(u*PI)
			size=(.11+.18*spread)*(.8+.38*seed)
			aspect=.52
			color=Color("c9a57b").lerp(Color("fff0d3"),seed)
			color.a=(.44+.28*seed)*smoothstep(0.,.09,u)*(1.-smoothstep(.21,1.,u))
		var scale0=Vector3(size,size*aspect,size)*scale_factor
		mm.set_instance_transform(i,Transform3D(camera.scaled_local(scale0),offset*scale_factor))
		mm.set_instance_color(i,color)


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
		var ok = m.anchor == cell or m.g.side == 1 or cell in m.aim or m.crystal_selected()
		var ink = Color("85ffd5") if ok else Color("ff695f")
		h.target_seal(cell,ink,.40)
	SpellFX.draw(h,ghost,cell)
	if not m.animals:
		pulses.clear()
		return
	for i in range(pulses.size() - 1, -1, -1):
		var fx = pulses[i]
		var length = .68 if fx.k in D.SPELLS else (.54 if fx.k in D.ARMY else .42)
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
		if fx.z not in h.ground_targets:
			# The second half of the radius channel encodes a fading impact.
			h.ground_targets[fx.z]=Color(fx.color,.5+.5*t)
		if fx.k in D.ARMY or fx.k in D.BUILDINGS:continue
		for j in 12:
			var a = j * TAU / 12.
			var q = p + Vector2(cos(a), sin(a) * .6) * r * .87
			h.draw_line(q, q + Vector2.UP * (4 + j % 3 * 4) * (1. - t), ink, 3., true)
