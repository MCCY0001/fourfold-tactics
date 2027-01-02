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


# Each cloud lives independently of the piece that raised it.
func dust_batch(m, z, count):
	if not dust_quad:
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/landing_dust.gdshader")
		dust_quad = QuadMesh.new()
		dust_quad.material = mat
	var cloud = MultiMeshInstance3D.new()
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = dust_quad
	mm.instance_count = count
	cloud.multimesh = mm
	m.world.add_child(cloud)
	cloud.position = m.point(z)
	return cloud


func raise_dust(m,z,rate,building):
	var cloud = dust_batch(m, z, 72 if building else 52)
	var film = m.enqueue("dust",cloud,0.,(1.18 if building else 1.06)*rate,{"cell":z,"building":building})
	dust_frame(m,film,0.)


func ruin_dust(m, z, delay, rate, direction):
	var cloud = dust_batch(m, z, 84)
	cloud.hide()
	m.enqueue("dust", cloud, delay, 1.92 * rate, {"cell":z, "ruin":direction, "building":true})


func dust_frame(m,f,u):
	if u>=1. or not m.animals:
		f.body.queue_free()
		return
	var mm=f.body.multimesh
	f.body.show()
	var camera=m.cam.global_basis.orthonormalized()
	var scale_factor=m.board_scale()
	for i in mm.instance_count:
		var angle=2.39996*i+f.cell*.73
		var seed=fposmod(i*.75488+f.cell*.17,1.)
		var phase=fposmod(i*.56984+f.cell*.31,1.)
		var offset=Vector3(cos(angle),0.,sin(angle))
		var tangent=Vector3(-offset.z,0.,offset.x)
		var size:float
		var aspect:float
		var color:Color
		var grit=f.building and i>=48
		if f.has("ruin"):
			# The first low burst comes from the broken footing. The upper
			# courses hit later, sending up a taller cloud through the rubble.
			var rising = i >= 24 and not grit
			var lag = .21 + .16 * phase if rising else .061 + .112 * phase
			var t = clampf((u - lag) / (1. - lag), 0., 1.)
			if grit:
				t = minf(1., t * (2.07 + seed))
				var fall = minf(1., t / .74)
				var hop = maxf(0., (t - .74) / .26)
				offset *= .19 + (.43 + .44 * phase) * t
				offset += f.ruin * (.14 * t)
				offset.y = .035 + (.12 + .53 * phase) * (1. - fall * fall)
				offset.y += (.68 + .74 * seed) * fall * (1. - fall) + .39 * hop * (1. - hop)
				size = .045 + .069 * seed
				aspect = .59 + .34 * phase
				color = Color("674d43").lerp(Color("eac195"),seed)
				color.a = smoothstep(0., .065, t) * (1. - smoothstep(.84, 1., t))
			else:
				var spread = 1. - pow(1. - t, 3.2 if rising else 6.5)
				offset *= .18 + (.19 + .48 * phase) * spread
				offset += tangent * (.18 * sin(angle + 5. * t) * spread)
				offset += f.ruin * (.26 * t)
				offset.y = .055 + ((.52 + .69 * seed) * t if rising else .16 * phase * spread)
				size = (.185 + .58 * spread) * (.75 + .48 * seed)
				aspect = .65 + .48 * spread if rising else .54
				color = Color("89674e").lerp(Color("ffe3bc"),seed)
				color.a = .74 * smoothstep(0., .092, t) * (1. - smoothstep(.13, .76 + .24 * phase, t))
		elif f.building:
			# Grit lands quickly. A second layer rolls up from the base,
			# shearing sideways as the low pressure front loses speed.
			var rising=i>=30 and not grit
			var lag=.09+.11*phase if rising else .034*phase
			var t=clampf((u-lag)/(1.-lag),0.,1.)
			var base=.24/maxf(absf(offset.x),absf(offset.z))
			if grit:
				t=minf(1.,t*(2.2+seed))
				offset*=base+(.31+.44*phase)*t
				offset.y=.036+(1.+1.06*seed)*t*(1.-t)
				size=.043+.052*phase
				aspect=.8
				color=Color("83543a").lerp(Color("ffe1a4"),seed)
				color.a=smoothstep(0.,.06,t)*(1.-smoothstep(.64,1.,t))
			else:
				var spread=1.-pow(1.-t,4.1 if not rising else 2.15)
				offset*=base+(.32+.25*phase)*spread
				offset+=tangent*(sin(angle*3.+t*4.)*.14*t)
				offset.y=.034+((.36+.42*seed) if rising else (.08+.20*phase))*t
				size=(.15+.46*spread)*(.66+.58*seed)
				aspect=.96 if rising else .56+.18*t
				color=Color("ad805a").lerp(Color("ffebbd"),seed)
				color.a=(.46 if rising else .68)*smoothstep(0.,.11 if rising else .045,t)*(1.-smoothstep(.15,1.,t))
		else:
			# A footfall leaves a thin rolling ring with gaps as it disperses.
			var t=clampf((u-.046*phase)/(1.-.046*phase),0.,1.)
			var spread=1.-pow(1.-t,2.75)
			offset*=.14+(.50+.06*sin(angle*5.)+.13*phase)*spread
			offset+=tangent*(.17*seed*t)
			offset.y=.048+.105*seed*sin(t*PI)+.11*t*t*phase
			size=(.131+.25*spread)*(.77+.51*seed)
			aspect=.48+.22*t
			color=Color("c59c72").lerp(Color("fff3d8"),seed)
			color.a=(.44+.31*seed)*smoothstep(0.,.07,t)*(1.-smoothstep(.27,.86+.14*phase,t))
		var scale0=Vector3(size,size*aspect,size)*scale_factor
		mm.set_instance_transform(i,Transform3D(camera.scaled_local(scale0),offset*scale_factor))
		mm.set_instance_color(i,color)
		mm.set_instance_custom_data(i,Color(u,phase,float(grit),0.))


func land(m, z, k, rate, play_cast=true):
	if k in D.SPELLS:
		# A mirror gate borrows the transit pulse but has its own arrival sound.
		if play_cast:
			m.sound.fx("cast" + str(k), -1.,1.,z)
		var force = SpellFX.QUAKE.get(k, 0.)
		if force > 0. and not m.profile.reduced_motion:
			m.impact.spell_impact(m.tick, force)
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
		var length = SpellFX.PULSE_TIME if fx.k in D.SPELLS else (.54 if fx.k in D.ARMY else .42)
		var t = (m.tick - fx.time) / (length * fx.speed)
		if t >= 1.:
			pulses.remove_at(i)
			continue
		if fx.k in D.SPELLS:
			SpellFX.pulse(h, fx, t)
			continue
		# Troops and structures have a depth-tested wave on the board. Don't
		# superimpose the targeting reticle on the landing.
		if fx.k in D.ARMY or fx.k in D.BUILDINGS:continue
		var p = m.board_c[fx.z]
		var r = m.tile.x * (.14 + .54 * (1. - pow(1. - t, 3.)))
		var ink = Color(fx.color, 1. - t)
		if fx.z not in h.ground_targets:
			# The second half of the radius channel encodes a fading impact.
			h.ground_targets[fx.z]=Color(fx.color,.5+.5*t)
		for j in 12:
			var a = j * TAU / 12.
			var q = p + Vector2(cos(a), sin(a) * .6) * r * .87
			h.draw_line(q, q + Vector2.UP * (4 + j % 3 * 4) * (1. - t), ink, 3., true)
