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


func inspection_cell(m):
	if not m.can_inspect() or m.dragging or m.touch.pinching or m.wait>0. or not m.pending_ai.is_empty():
		return -1
	var subject=m.hud.pinned if m.hud.pinned else m.hud.showing
	var z=subject.z if subject.has("id") else m.focused
	var u=m.g.units.get(z)
	if not u or subject.get("id",u.id)!=u.id or (u.s==1 and m.visible_cover(u)):
		return -1
	var body=m.bodies.get(u.id)
	return z if body and body.visible else -1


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
	var inspecting=inspection_cell(m)
	if inspecting>=0:inspected_id=m.g.units[inspecting].id
	var poses={}
	for rear in m.g.units.values():
		var back=m.bodies.get(rear.id)
		if not back or not back.visible or (rear.s==1 and m.visible_cover(rear)):continue
		var foot=m.cam.unproject_position(back.position-Vector3(0,.02,.19))
		var area=Rect2(foot-m.tile*Vector2(.44,.88),m.tile*Vector2(.88,1.43))
		# The camera only orbits a few degrees. Check up to two ranks ahead,
		# including diagonal neighbours, then test the actual projected pose.
		for step in [8,9,10,17,18,19]:
			var front=m.g.units.get(rear.z+step)
			if not front or (front.s==1 and m.visible_cover(front)):continue
			var body=m.bodies.get(front.id)
			if not body or not body.visible:continue
			var delta=m.cam.unproject_position(body.position)-foot
			if absf(delta.x)>m.tile.x*1.08 or delta.y<m.tile.y*.35:continue
			if m.cam.global_basis.z.dot(body.position-back.position)<=0.:continue
			if front.id not in poses:poses[front.id]=silhouette(m,body)
			for shape in poses[front.id]:
				if not area.intersects(shape):continue
				if rear.z==inspecting:
					fading[front.id]=true
					break
				if rear.id not in occluders:occluders[rear.id]=[]
				occluders[rear.id].append(shape)
	return fading


func show_ward(m, body):
	if not body or body.has_node("Ward"): return
	var cover = ward()
	body.add_child(cover)
	cover.position = Vector3(0, .53, -.126) * m.board_scale()
	cover.scale = Vector3(1.18, 1.44, 1.18) * m.board_scale() * (1.08 if body.get_meta("card")==12 else .88)


func break_ward(m, body):
	if not body: return
	var cover = body.get_node_or_null("Ward")
	if not cover or cover.is_queued_for_deletion(): return
	cover.hide()
	cover.queue_free()
	if body.visible: m.burst(cover.global_position, "ffdf81", 13)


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


static func draw(h):
	var m = h.m
	var g = h.g
	var now = m.tick if m.animals else .46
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
		if u.shield:
			guard(h, foot, r, t, false)
		if u.id in h.armour_hits and h.visible_armor(u)>0 and m.tile.x>=84. and not m.visible_cover(u):
			guard(h, foot, r * .74, -t, true)
		if u.slow > 0:
			for j in 7:
				var p = foot + Vector2((j - 3) * .103, -.046 * abs(j - 3)) * r
				crystal(h, p, Vector2.UP.rotated((j - 3) * .21), r * (.142 + .034 * sin(t * 3. + j)), BLUE, .91)
			flake(h, center + Vector2(.36, .07) * r, .103 * r, ICE)
		if u.mark >= g.turn:
			var p = center + Vector2.UP * r * .327
			for j in 4:
				var a = PI * j * .5
				var v = Vector2.from_angle(a)
				var w = r * (.156 + .012 * sin(t * 4.))
				h.draw_arc(p, w, a + .21, a + 1.36, 12, Color("caff42"), 2.6, true)
				h.draw_line(p + v * w * .7, p + v * w * 1.33, Color("f1ffa5"), 2., true)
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


static func step_marker(h, pos, origin, kind):
	var time = h.m.tick if h.m.animals else .25
	var wave = .5 + .5 * sin(time * 5.)
	Magic.halo(h, pos, 43., GOLD, .39 + .32 * wave)
	h.draw_circle(pos, 19., Color("12223aeb"), true, -1., true)
	h.draw_circle(pos, 19., GOLD, false, 2., true)
	for i in 3:
		var a = time + i * TAU / 3.
		h.draw_arc(pos, 22. + wave, a, a + .69, 9, Color("fff3b2"), 1.7, true)
	if origin < 0:
		crystal(h, pos, Vector2.UP, 13., VIOLET, 1.)
		Magic.star(h, pos, 7., Color.WHITE, .86)
		return
	var d = h.m.board_c[origin].direction_to(pos)
	var c = {"游射": JADE, "鼓舞": RED, "突破": Color("ffac34")}.get(kind, GOLD)
	for i in 2:
		var tip = pos + d * (10. * i + 2. * wave)
		for s in SIGNS:
			h.draw_line(tip, tip - d * 7. + d.orthogonal() * 8. * s, c, 3.6, true)
