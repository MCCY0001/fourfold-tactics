extends RefCounted

const AttireFX = preload("res://src/world/attire_fx.gd")
const Ward = preload("res://shaders/ward.gdshader")
const Magic = preload("res://src/ui/spell_fx.gd")
const Spark = preload("res://src/ui/weapon_fx.gd")
const D = preload("res://data/cards.gd")
const GOLD = Color("ffd459")
const BLUE = Color("83dfff")
const ICE = Color("c6ffff")
const VIOLET = Color("bb79ff")
const JADE = Color("55ffb4")
const RED = Color("ff5026")
const SIGNS = [-1, 1]
var veil: ShaderMaterial
var foreground: ShaderMaterial
var occluders = {}
# Projected badge positions still follow the board during camera movement.
# Only the occlusion decision is held, independently per unit and badge.
enum Badge { HEALTH, ATTACK, ARMOR, COVER, ACTIONS, FLAG, WEAPON }
var badge_states = {}
var last_corners = []
var settle_at = 0.
var hold_badges = false
var inspected_id = -1
# Read-only selection during playback follows the model, never a command cell.
var watched_id = -1
var shell: SphereMesh
var material: ShaderMaterial


func ward():
	if not shell:
		shell = SphereMesh.new()
		shell.radial_segments = 32
		shell.rings = 20
		material = ShaderMaterial.new()
		material.shader = Ward
		shell.material = material
	var bubble = MeshInstance3D.new()
	bubble.name = "Ward"
	bubble.mesh = shell
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return bubble


func parts(actor):
	if not actor.has_meta("veil_parts"):
		actor.set_meta("veil_parts",actor.find_children("*", "GeometryInstance3D", true, false))
	return actor.get_meta("veil_parts")


func set_veil(actor, hidden, blocking_view=false):
	var was_hidden=actor.get_meta("veiled",false)
	var was_blocking=actor.get_meta("blocking_view",false)
	if was_hidden==hidden and was_blocking==blocking_view:
		return
	actor.set_meta("veiled", hidden)
	actor.set_meta("blocking_view",blocking_view)
	if not veil:
		veil = ShaderMaterial.new()
		veil.shader = preload("res://shaders/veil.gdshader")
	if blocking_view and not foreground:
		foreground=veil.duplicate()
		foreground.set_shader_parameter("foreground",true)
	# Do not modify the shared team materials, ward, ground shadow or UI.
	# The pivot and its meshes share one lifetime (including a weapon swap).
	# Restore the exact per-part material, especially deforming cloth.
	for part in parts(actor):
		if part is AttireFX:
			part.visible = not (hidden or blocking_view)
			continue
		if hidden or blocking_view:
			if not was_hidden and not was_blocking and part.material_override:
				part.set_meta("before_veil", part.material_override)
			part.material_override = foreground if blocking_view else veil
		elif part.material_override == veil or part.material_override == foreground:
			part.material_override = part.get_meta("before_veil") if part.has_meta("before_veil") else null
			part.remove_meta("before_veil")


func visible_actors(m):
	var actors = {}
	for u in m.g.units.values():
		var body = m.bodies.get(u.id)
		if body and body.visible and not (u.s==1 and m.visible_cover(u)):
			actors[u.id] = body
	# Lethal damage removes the target from the rules before the weapon lands.
	# Only public cues have a visible recipient.
	for cue in m.cues:
		var e = cue.event
		if e.t=="hit" and e.dead:
			var body = m.bodies.get(e.id)
			if body and body.visible: actors[e.id] = body
	# Keep the line of sight open through hit stop and the fall, even after
	# the mesh leaves m.bodies. A replacement on this square has its own id.
	for f in m.films:
		if f.kind=="wound" and f.dead and f.body.visible:
			actors[f.recipient] = f.body
	return actors


func actor_at(m, actors, pos):
	if m.board_blocked(pos): return -1
	# Use the rendered feet, including units in transit. A rear tile takes
	# priority over the head or weapon sticking up from the row in front.
	var best = -1
	var distance = INF
	for id in actors:
		var body = actors[id]
		var delta = (pos - m.cam.unproject_position(body.position-Vector3(0,.02,.19))) / m.tile
		var score = delta.length_squared()
		if absf(delta.x)>.5 or absf(delta.y)>.5:
			var k = body.get_meta("card")
			var height = 1.02 if k==12 or k in D.BUILDINGS else .82
			if absf(delta.x)>.31 or delta.y>0 or delta.y < -height: continue
			score += 1.
		if score < distance:
			distance = score
			best = id
	return best


func inspection_target(m, actors):
	var playback = m.g.side==1 or m.wait>0.
	if not playback or watched_id not in actors: watched_id = -1
	if not m.can_inspect() or m.dragging or m.touch.pinching: return -1
	if m.hud.pinned.has("id"): return m.hud.pinned.id if m.hud.pinned.id in actors else -1
	if watched_id>=0: return watched_id
	if not playback and m.focused in m.g.units: return m.g.units[m.focused].id
	if m.chosen>=0 or m.casting!="" or m.hud.pinned: return -1
	if m.handheld or m.touch.active>=0: return m.hud.showing.get("id",-1)
	return actor_at(m,actors,m.hud.get_local_mouse_position())


func silhouette(m,body):
	# Project each joint separately. An ellipse inside its bounds leaves the
	# empty corners around ears, weapons and raised arms clear for badges.
	var shapes=[]
	var view=m.cam.global_transform.affine_inverse()
	for part in parts(body.get_child(0)):
		if part is AttireFX or not part.is_visible_in_tree():continue
		var bounds=view*part.global_transform*part.get_aabb()
		var center=bounds.get_center()
		var p=m.cam.unproject_position(m.cam.global_transform*center)
		var edge=m.cam.unproject_position(m.cam.global_transform*Vector3(bounds.end.x,bounds.end.y,center.z))
		var radius=(edge-p).abs()*.58
		if minf(radius.x,radius.y)<1.:continue
		shapes.append(Rect2(p-radius,2.*radius))
	return shapes


func track_view(m):
	# Observe actual projection, including inertia after release and pinch zoom.
	var moved=last_corners.size()==2 and (last_corners[0].distance_squared_to(m.board_c[0])>.36 or last_corners[1].distance_squared_to(m.board_c[80])>.36)
	if moved or last_corners.is_empty():
		last_corners=[m.board_c[0],m.board_c[80]]
	if moved or m.dragging_view or m.touch.pinching:
		settle_at=m.tick+.14
	hold_badges=m.tick<settle_at


func badge_hidden(id,at,slot):
	if id==inspected_id:return false
	var key=Vector2i(id,slot)
	if hold_badges and badge_states.has(key):return badge_states[key]
	var hidden=false
	if id in occluders:
		# A small dead band keeps idle breathing from flickering at a contour.
		var margin=0. if not badge_states.has(key) else (1.5 if badge_states[key] else -1.5)
		for shape in occluders[id]:
			var radii=(shape.size*.5+Vector2.ONE*margin).max(Vector2.ONE)
			if ((at-shape.get_center())/radii).length_squared()<1.:
				hidden=true
				break
	badge_states[key]=hidden
	return hidden


func depth_order(m):
	occluders.clear()
	inspected_id=-1
	var fading={}
	if m.intro.active or m.opening_hand.active or m.scenic or m.g.winner>=0:return fading
	track_view(m)
	var actors = visible_actors(m)
	inspected_id = inspection_target(m,actors)
	var poses={}
	for id in actors:
		var back=actors[id]
		var foot=m.cam.unproject_position(back.position-Vector3(0,.02,.19))
		var area=Rect2(foot-m.tile*Vector2(.44,.88),m.tile*Vector2(.88,1.43))
		# Limit the detailed silhouette test to nearby rows, using the current
		# pose rather than the destination of a walk or knockback.
		for front in actors:
			var body=actors[front]
			var gap=body.position-back.position
			if gap.z<m.spacing.y*.3 or gap.z>m.spacing.y*2.5 or absf(gap.x)>m.spacing.x*1.5:continue
			var delta=m.cam.unproject_position(body.position)-foot
			if absf(delta.x)>m.tile.x*1.08 or delta.y<m.tile.y*.35:continue
			if m.cam.global_basis.z.dot(body.position-back.position)<=0.:continue
			if front not in poses:poses[front]=silhouette(m,body)
			for shape in poses[front]:
				if not area.intersects(shape):continue
				if id==inspected_id:
					fading[front]=true
					break
				if id not in occluders:occluders[id]=[]
				occluders[id].append(shape)
	return fading


func show_ward(m, body):
	if not body or body.has_node("Ward"): return
	var cover = ward()
	body.add_child(cover)
	cover.position = Vector3(0, .53, -.126) * m.board_scale()
	cover.scale = Vector3(1.18, 1.44, 1.18) * m.board_scale() * (1.08 if body.get_meta("card")==12 else .88)


func break_ward(m, body, from = Vector3.ZERO):
	if not body: return
	var cover = body.get_node_or_null("Ward")
	if not cover or cover.is_queued_for_deletion(): return
	if not body.visible or not cover.visible or m.profile.reduced_motion:
		cover.hide()
		cover.queue_free()
		return
	# Leave the spent membrane at the contact point. Neither a push nor a
	# newly granted shield on this unit should carry the tear with it.
	cover.name = "WardPop"
	cover.reparent(m.world)
	var tear = material.duplicate()
	cover.material_override = tear
	var toward = from.normalized() if not from.is_zero_approx() else Vector3.UP
	var pole = (cover.global_basis.inverse() * (toward + m.cam.global_basis.z * .59)).normalized()
	tear.set_shader_parameter("puncture",pole)
	tear.set_shader_parameter("rupture",0.)
	m.enqueue("ward_pop",cover,0.,.44*m.shot_speed,{"pole":pole})


static func droplets(h, f):
	var t = (h.m.tick - f.at) / f.len
	for j in 18:
		var y = (j + .5) / 9. - 1.
		var xy = Vector2.from_angle(j * 2.39996) * sqrt(1. - y*y)
		var n = Vector3(xy.x, y, xy.y)
		# Release beads as the receding film reaches their patch of shell.
		var u = (t - .11 - .22 * n.distance_to(f.pole)) / .44
		if u <= 0. or u >= 1.: continue
		var local = n * (.51 + (.22 + .075 * (j % 4)) * u)
		local.y += .17 * u - .31 * u * u
		var p = h.m.cam.unproject_position(f.body.to_global(local))
		var fade = 1. - smoothstep(.23,1.,u)
		var r = clampf(h.m.tile.x * .029,2.,4.) * (.71 + .23 * (j % 4)) * fade
		Spark.mote(h,p,GOLD,r*.74,fade*.76)
		if r > 1.:
			h.draw_arc(p,r,1.,5.7,12,Color(GOLD,fade),1.2,true)
			h.draw_circle(p - Vector2(.32,.49)*r,1.,Color(Color.WHITE,fade))


# A weapon hit can spend a shield before its contact animation. Keep the
# shell on that body until contact even when the shield blocks all damage.
func update(m):
	var fading=depth_order(m)
	var striking = {}
	var blocking = {}
	for task in m.cues:
		var recipient = task.event.get("blocked_by",-1)
		if recipient>=0:
			# A knockback changes occupancy before contact. The public ward
			# belongs to the original recipient, including on the first frame.
			blocking[recipient] = true
			show_ward(m,m.bodies.get(recipient))
		elif task.event.has("strike") or task.event.t == "hit":
			striking[task.event.z] = true
	if material:
		material.set_shader_parameter("phase", m.tick if m.animals else 0.)
	for u in m.g.units.values():
		var body = m.bodies.get(u.id)
		if not body:
			continue
		var covered = m.visible_cover(u)
		if not m.intro.active and u.s==1:
			if covered != body.get_meta("in_cover",false) or (not m.g.grass.is_empty() and body.visible==covered):
				body.visible = not covered
				body.set_meta("in_cover",covered)
		var blocking_view=u.id in fading
		set_veil(body.get_child(0),u.s==0 and covered,blocking_view)
		update_echo(m,u,body)
		if u.shield:
			show_ward(m,body)
		elif not blocking.has(u.id) and not striking.has(u.z):
			break_ward(m,body)
		var bubble=body.get_node_or_null("Ward")
		if bubble and not bubble.is_queued_for_deletion():bubble.visible=not blocking_view


static func flake(h, p, r, c):
	for j in 6:
		var d = Vector2.from_angle(j * PI / 3. + PI * .5)
		h.draw_line(p, p + d * r, c, 1.64, true)
		for s in SIGNS:
			h.draw_line(p + d * r * .55, p + (d * .81 + d.orthogonal() * s * .22) * r, c, 1.2, true)


static func crystal(h, p, d, r, c, power):
	var v = d.orthogonal() * .39 * r
	var head = p + d * r
	var tail = p - d * r * .57
	h.draw_colored_polygon(PackedVector2Array([tail, p - v, head]), Color(c.darkened(.32), power))
	h.draw_colored_polygon(PackedVector2Array([tail, p + v, head]), Color(c, power))
	h.draw_line(p + v, head, Color(c.lightened(.77), power), 1.41, true)


static func snow(h, t):
	var m = h.m
	for z in m.g.ice:
		var enemy = m.g.ice[z].s == 1
		var c = Color("ff8a96") if enemy else BLUE
		var r = m.tile.x
		for i in 6:
			var a = fposmod(i * .357 + z * .11 + t * .64, 1.)
			var x = (.367 if i % 2 else -.367) + .041 * sin(i + a * TAU)
			var pt = m.cam.unproject_position(m.point(z) + Vector3(x * m.spacing.x, .28 * a, .16 - .13 * i))
			Spark.mote(h, pt, ICE, r * .017, sin(PI * a) * .78)
			if i < 2:
				crystal(h, pt, Vector2.UP.rotated(.21 * cos(i)), .084 * r, c, .82)


func update_echo(m,u,body):
	var echo=body.get_node_or_null("FoxEcho")
	if u.shadow<0 or u.shade_end<m.g.turn or not body.visible or u.shadow in m.player_view().units:
		if echo:echo.hide()
		return
	if not echo:
		# It lives as long as its owner but stays on the original tile.
		echo=MeshInstance3D.new()
		echo.name="FoxEcho"
		echo.top_level=true
		echo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		echo.mesh=QuadMesh.new()
		echo.material_override=ShaderMaterial.new()
		echo.material_override.shader=preload("res://shaders/fox_echo.gdshader")
		echo.material_override.set_shader_parameter("tint",BLUE if u.s==0 else VIOLET)
		body.add_child(echo)
	var width=m.spacing.x*(.98 if u.k==12 else .81)
	var origin=m.point(u.shadow)-Vector3(0,0,.19)
	echo.global_position=origin+Vector3.UP*width*.30
	echo.global_basis=m.cam.global_basis.scaled(Vector3.ONE*width*.84)
	echo.material_override.set_shader_parameter("phase",(m.tick if m.animals else .46)+.73*u.id)
	echo.show()


static func guard(h, foot, r, t, plated):
	for j in 3:
		var angle = t * 2.4 + j * TAU / 3.
		var p = foot + Vector2(cos(angle) * .398, -.19 + .136 * sin(angle)) * r
		var width = r * (.068 if plated else .094)
		var alpha = .61 + .32 * sin(angle)
		h.badge_sprite(16 if plated else 17,p,width/8.,alpha)


static func paint_guard(h,p,width,c,plated,alpha):
	var outline = PackedVector2Array()
	for v in [Vector2(-1,-1), Vector2(0,-1.38), Vector2(1,-1), Vector2(.87,.32), Vector2(0,1.16), Vector2(-.87,.32)]:
		outline.append(p + v * width)
	h.draw_colored_polygon(outline, Color("275597" if plated else "db841d", alpha))
	outline.append(outline[0])
	h.draw_polyline(outline, Color(c.lightened(.4), alpha), 2., true)
	var spark=PackedVector2Array()
	for j in 8:
		spark.append(p+Vector2.UP*.13*width+Vector2.from_angle(j*PI/4.)*width*.78*(.26 if j%2 else 1.))
	h.draw_colored_polygon(spark,Color(Color.WHITE,alpha))


static func rising(h, foot, r, t, c, count, mode):
	# Keep a stable silhouette on crowded boards without burying the
	# actor or its life badge under several overlapping particle loops.
	if h.m.profile.reduced_motion:
		count = mini(count,2)
	elif h.m.tile.x < 85. or h.g.units.size() >= 10:
		count = mini(count,4)
	for j in count:
		var a = fposmod(t * .96 + j * .382, 1.)
		var side = 1 if j % 2 else -1
		var power = sin(PI * a)
		var x = side * (.349 + .071 * cos(5. * a + j * 2.19))
		var p = foot + Vector2(x, -.071 - .83 * a) * r
		if mode == "fire":
			var d = Vector2(.28 * sin(5. * t + j), -1.)
			crystal(h, p, d, .119 * r, c, power * .89)
		elif mode == "up":
			for s in SIGNS:
				h.draw_line(p, p + Vector2(s * .066, .073) * r, Color(c, power), 3., true)
		elif mode == "wisp":
			var q = p + Vector2(.044 * sin(t * 6. + j), .144) * r
			h.draw_line(p, q, Color(c, power * .63), 2.3, true)
		else:
			Magic.star(h, p, r * .056, c, power)
		Spark.mote(h, p, c, r * .024, power * .91)


static func arc_charge(h, foot, r, t):
	for side in SIGNS:
		var last = foot + Vector2(.27 * side, -.04) * r
		for j in 8:
			var wobble = .049 * sin(j * 2.41 + floor(t * 14.))
			var p = foot + Vector2(side * (.336 + wobble), -.123 * j) * r
			h.draw_line(last, p, Color("2187e4ce"), 4., true)
			h.draw_line(last, p, Color("fffce7"), 1.56, true)
			last = p
		Spark.mote(h, last, GOLD, .038 * r, .83)


static func curse(h, center, r, t):
	# A broken violet halo with black cores, separate from the gold ward.
	for j in 3:
		var a = j * TAU / 3. - t * 1.47
		var p = center + Vector2.from_angle(a) * r * .38
		h.draw_arc(center, r * .38, a, a + 1.24, 16, Color("59259ab2"), 3., true)
		Magic.halo(h, p, r * .221, VIOLET, .93)
		h.draw_circle(p, r * .064, VIOLET, true, -1., true)
		h.draw_circle(p, r * .044, Color("271132"), true, -1., true)


# Four inward arrowheads frame a clear sight. Keep the centre open over the model.
static func hunters_mark(h,p,r,t):
	var pulse=.5+.5*sin(t*3.4)
	var leaf=Color("beff52")
	var dark=Color("143428")
	Magic.halo(h,p,r*1.85,Color("68ff78"),.31+.1*pulse)
	h.draw_circle(p,r*.91,Color("0b321c99"),true,-1.,true)
	for j in 4:
		var a=PI*.5*j
		var axis=Vector2.from_angle(a)
		var start=a+.20
		var end=a+PI*.5-.20
		h.draw_arc(p,r,start,end,14,dark,r*.28,true)
		h.draw_arc(p,r,start,end,14,leaf,r*.145,true)
		h.draw_arc(p,r*.80,start+.14,end-.14,10,Color("fff4a8"),1.,true)
		var tip=p+axis*r*(1.+.08*pulse)
		crystal(h,tip,-axis,r*.57,GOLD,1.)
		var angle=a+PI*.25
		Spark.mote(h,p+Vector2.from_angle(angle)*r*1.19,leaf,r*.074,.88)
	preload("res://src/ui/wordmark.gd").star(h,p,r*.31,Color("fcffca"))


static func draw(h,forecasts):
	var m = h.m
	var g = h.g
	var now = m.tick if m.animals else .46
	if not m.profile.reduced_motion:
		for film in m.films:
			if film.kind == "ward_pop": droplets(h,film)
	snow(h, now)
	for u in g.units.values():
		if not u.id in m.bodies:
			continue
		var body = m.bodies[u.id]
		if not body.visible or (u.s==1 and m.visible_cover(u)):
			continue
		var t = now + .73 * u.id
		var r = m.tile.x * (.98 if u.k == 12 or u.k in D.BUILDINGS else .81)
		var foot = m.cam.unproject_position(body.position - Vector3(0, .02, .19))
		var center = foot + Vector2.UP * r * .45
		if body.get_child(0).get_meta("blocking_view",false):continue
		if u.shield or body.has_node("Ward"):
			guard(h, foot, r, t, false)
		if u.id in h.armour_hits and h.visible_armor(u)>0 and m.tile.x>=84. and not m.visible_cover(u):
			guard(h, foot, r * .74, -t, true)
		if u.slow > 0:
			for j in 7:
				var p = foot + Vector2((j - 3) * .103, -.046 * abs(j - 3)) * r
				crystal(h, p, Vector2.UP.rotated((j - 3) * .21), r * (.142 + .034 * sin(t * 3. + j)), BLUE, .91)
			flake(h, center + Vector2(.36, .07) * r, .103 * r, ICE)
		if u.mark >= g.turn and not forecasts.has(u.id):
			var phase=t if m.profile.flash>0 and m.animals else 0.
			hunters_mark(h,foot+Vector2.UP*r*.95,clampf(r*.155,10.,19.),phase)
		if u.curse >= g.turn:
			curse(h, center, r, t)
		if m.enhanced and m.chosen >= 0 and u.id == g.heroes[0].id:
			rising(h, foot, r, t * .86, Color("ff2553"), 12, "fire")
			Magic.oval(h, foot, r * .371, .43, Color("ff3262"), .87, t)
		var armed = m.enhanced and m.focused == u.z and m.chosen < 0
		if u.salvo or (armed and g.overload(u)):
			arc_charge(h, foot, r, t * (1.58 if armed else 1.))
			if armed:
				Magic.oval(h, foot, r * .414, .46, BLUE, .96, -t)
		elif armed and (u.k in [80,82,163] or u.w==164):
			for i in 4:
				var a = fposmod(t * 1.52 + .25 * i, 1.)
				for s in SIGNS:
					var x = (1. if u.s == 0 else -1.) * r
					var peak = center + Vector2(x * (.34 + .39 * a), 0)
					h.draw_line(peak, peak + Vector2(-x * .104, r * .116 * s), Color(ICE, sin(PI * a)), 3., true)
		if u.phantom or u.soul:
			rising(h, foot, r, t, VIOLET if u.phantom else JADE, 7, "wisp")
		if u.rage or u.brand or u.charge:
			rising(h, foot, r, t * 1.21, RED if not u.brand else Color("ff3183"), 11, "fire")
		if u.steal:
			rising(h, foot, r, t, JADE, 9, "wisp")
		elif u.shatter or u.bonus:
			rising(h, foot, r, t, Color("ff9232") if u.shatter else RED, 8, "up")
		elif u.boost:
			rising(h, foot, r, t, GOLD, 9, "stars")
		if u.flank:
			for j in 6:
				var a = t * 2.7 + j * PI / 3.
				var p = foot + Vector2(cos(a) * .41, -.21 + .16 * sin(a)) * r
				crystal(h, p, Vector2.UP.rotated(a), .094 * r, JADE, .87)
		if u.rest or u.exhaust:
			for i in 4:
				var p = center + Vector2(.31, .24 - fposmod(t * .33 + i * .25, 1.) * .81) * r
				h.draw_circle(p, (i + 1) * 1.23, Color("463e55a4"), true, -1., true)
