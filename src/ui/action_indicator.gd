extends RefCounted

const D = preload("res://data/cards.gd")
const Rules = preload("res://src/ui/card_rules.gd")
const FACE = Rect2(1580-216-Rules.FRAME_PAD, 199, 216, 288)
const MOVE = Color("ffcd61")
const ATTACK = Color("ff6254")
const TARGET = Color("66e3ff")
const FADE = .18

var released = []
var released_at = 0.


func clear():
	released = []


func release(arrows, now):
	released = arrows
	released_at = now


# Each stage uses the unit responsible for that part of the play.
func secondary(k, hero, anchor, picks):
	if k in [96,141] and not picks.is_empty():
		return [picks[0],MOVE]
	if k in [158,160]:
		return [hero,MOVE]
	if k in D.SPELLS and k not in [71,75]:
		return [hero,TARGET]
	if k in [71,75]:
		return [anchor,MOVE]
	return [anchor, ATTACK if k in [115,127,128,129,146,168] else TARGET]


func action(h, kind, a, z, choice = -1):
	var g = h.m.g
	var hero = g.heroes[g.side].z
	match kind:
		"card":
			if a < 0 or a >= g.players[g.side].hand.size() or g.players[g.side].hand[a] == D.CRYSTAL:
				return []
			var k = g.players[g.side].hand[a]
			var arrows = [[hero,z,TARGET]]
			var picks = []
			for n in g.selected_cells(choice):
				var style = secondary(k,hero,z,picks)
				arrows.append([style[0],n,style[1]])
				picks.append(n)
			return arrows
		"skill":
			return [[hero,z,TARGET]]
		"hit":
			return [[a, z, ATTACK]]
		"walk", "step", "travel":
			return [[a if a >= 0 else hero, z, MOVE]]
		"return":
			if a in g.units:
				return [[a, g.units[a].shadow, MOVE]]
	return []


# A missing tint requests a rejection mark at the cursor, never a route.
# Touch release and a previous pick at rest are not new target attempts.
func rejected(h, origin):
	var m = h.m
	if (m.handheld and m.touch.active < 0) or (not m.dragging and h.mouse.distance_to(m.guide.last_pointer) < 5.):
		return []
	return [[origin,h.mouse,null]]


func preview(h):
	var m = h.m
	var g = m.g
	var pos = h.mouse
	if not Rect2(0,0,1600,900).has_point(pos) or m.touch.pinching or m.dragging_view:
		return []
	var z = m.action_cell(pos)
	if z<0 and (m.chosen>=0 or m.casting!="" or not g.steps.is_empty()):
		return []
	if m.chosen >= 0:
		if m.crystal_selected():
			return []
		var k = g.players[g.side].hand[m.chosen]
		var hero = g.heroes[g.side].z
		var style = [hero,TARGET] if m.anchor < 0 else secondary(k,hero,m.anchor,m.card_picks)
		return [[style[0],pos,style[1]]] if z in m.aim else rejected(h,style[0])
	if m.casting == "skill":
		var hero = g.heroes[g.side].z
		return [[hero,pos,TARGET]] if z in m.aim else rejected(h,hero)
	if not g.steps.is_empty():
		var sources = m.bonus_sources()
		var source = sources[0] if sources.size() == 1 else m.bonus_actor
		if source < 0 and not sources.is_empty():
			return []
		var origin = source if source >= 0 else g.heroes[g.side].z
		if z in m.bonus_targets():
			return [[origin,pos,MOVE]]
		return [] if z in sources else rejected(h,origin)
	var button = h.button_at(pos)
	if button == "realm_travel" and m.focused in g.units:
		var dst = g.realm.destination(g,g.units[m.focused])
		return action(h,"travel",m.focused,dst) if dst>=0 else []
	if button == "rewind":
		return action(h, "return", m.focused, -1)
	var special = button.begins_with("special_")
	if special:
		z = int(button.trim_prefix("special_"))
	if z in m.marks:
		var origins = m.special_shots if special else m.approaches
		var origin = origins.get(z, m.focused)
		var arrows = action(h, "hit", origin, z)
		if not special:
			arrows[0][1] = pos
		if origin != m.focused:
			arrows.push_front([m.focused, origin, MOVE])
		return arrows
	if z >= 0 and m.focused in g.units and g.units[m.focused].s == 0 and z != m.focused:
		if z in m.focus_path:
			return [[m.focused,pos,MOVE]]
		if not m.focus_path.is_empty() or not m.marks.is_empty():
			# An ordinary tap on an ally changes selection. A drag cannot.
			if m.touch.unit_drag.is_empty() and z in g.units and g.units[z].s == 0:
				return []
			return rejected(h,m.focused)
	return []


# Each targeting stage starts at the exposed edge of the same docked card.
# Ease the tip for 300 ms, then hold the complete arrow for 200 ms.
func card_arrow(m,z,progress):
	var target = m.board_c[z]
	if z in m.g.units and not m.g.hidden_at(z,0):
		var actor = m.g.units[z]
		if actor.id in m.bodies:
			target = m.cam.unproject_position(m.bodies[actor.id].position+Vector3(0.,.42*m.board_scale(),-.19))
	var center = FACE.get_center()
	var delta = target-center
	var factor = maxf(absf(delta.x)/FACE.size.x,absf(delta.y)/FACE.size.y)*2.
	var edge = center + delta/maxf(.001,factor)
	return [edge,edge.lerp(target,smoothstep(0.,.60,progress))]


func can_present(m):
	# A concealed deployment stays private both while reading and while aiming.
	return m.pending_ai.is_empty() or not m.command_hidden(m.pending_ai)


func draw(h):
	var m = h.m
	if not can_present(m):
		return
	if m.revealed_card >= 0:
		show_card(h, m.revealed_card)
		return
	var arrows = []
	var opacity = 1.
	var cmd = m.pending_ai
	if not cmd.is_empty():
		if cmd[0]=="card" and cmd[1]<m.g.players[1].hand.size():
			var k = m.g.players[1].hand[cmd[1]]
			show_card(h,k,true)
			if k in D.WEAPONS or k==D.CRYSTAL: return
		arrows = action(h, cmd[0], cmd[1], cmd[2], cmd[4] if cmd.size() > 4 else -1)
		if not arrows.is_empty():
			var stage = mini(m.ai_stage,arrows.size()-1) if cmd[0] == "card" else 0
			for i in stage:
				h.draw_circle(m.board_c[arrows[i][1]],28.,h.GOLD,false,3.,true)
			arrows = [arrows[stage]]
	elif m.g.side == 0 and m.wait <= 0. and h.pinned.is_empty() and not m.touch.is_holding():
		arrows = preview(h)
	elif not released.is_empty() and m.tick - released_at < FADE:
		arrows = released
		opacity = 1. - smoothstep(.04, FADE, m.tick - released_at)
	for arrow in arrows:
		if arrow[2] == null:
			draw_rejection(h,arrow[1])
			continue
		var start = m.board_c[arrow[0]] if arrow[0] is int else arrow[0]
		var end = m.board_c[arrow[1]] if arrow[1] is int else arrow[1]
		var card = not cmd.is_empty() and cmd[0]=="card"
		if card:
			var line = card_arrow(m,arrow[1],1. if m.profile.reduced_motion else 1.-m.wait/m.aim_time())
			start = line[0]
			end = line[1]
			if start.distance_to(end)<8.:
				continue
			h.draw_circle(start,6.,Color(arrow[2]),true,-1.,true)
			h.draw_circle(start,3.,Color.WHITE,true,-1.,true)
		if start.distance_to(end) < 12.:
			h.draw_circle(start,29.,Color(arrow[2],opacity),false,3.,true)
			continue
		if not cmd.is_empty() and not card and not m.profile.reduced_motion:
			var progress = 1. - m.wait / m.aim_time()
			end = start.lerp(end,lerpf(.12,1.,smoothstep(0.,.76,progress)))
		draw_arc_arrow(h, start, end, arrow[2], opacity,card)


func draw_rejection(h, pos):
	var offset = Vector2(0,-64) if h.m.touch.active >= 0 else Vector2(21,-20)
	var at = (pos+offset).clamp(Vector2(18,18),Vector2(1582,882))
	var ink = h.ThemeKit.DANGER
	h.draw_circle(at,16.,h.ThemeKit.NAVY,true,-1.,true)
	h.draw_circle(at,14.5,ink,false,2.,true)
	for edge in [Vector2(6,6),Vector2(6,-6)]:
		h.draw_line(at-edge,at+edge,ink,3.6,true)


# The remaining wait also pauses when menus open. Reading and aiming
# have separate clocks, and staging a second target never replays the pop.
func card_pose(age, reduced = false):
	if reduced:
		return Transform2D.IDENTITY
	var t = clampf(age/.7,0.,1.)
	var progress = t*(2.-t)
	var scale0 = lerpf(.16,1.,progress)
	var center = Vector2(800,46).lerp(FACE.get_center(),progress)
	return Transform2D(0.,Vector2.ONE*scale0,0.,center-FACE.get_center()*scale0)


func show_card(h, k, docked=false):
	var age = h.m.AI_REVEAL if docked else h.m.AI_REVEAL-h.m.wait/h.m.ai_speed
	var pose = card_pose(age,h.m.profile.reduced_motion)
	h.transform_card(pose.origin,0.,pose.get_scale())
	var text = D.mechanic(k)
	var panel = FACE.grow(Rules.FRAME_PAD)
	var caption = h.rules.caption_rect(text,FACE,14.,115.,18)
	if not text.is_empty():
		panel.end.y = caption.end.y+Rules.FRAME_PAD
	h.draw_texture_rect(h.shadow_map,panel.grow(32),false,Color("030816dd"))
	h.ThemeKit.panel(h,panel,h.frame_color(k))
	h.full_card(k, FACE, true)
	if not text.is_empty():
		h.rules.draw(h,text,caption,18,false,true)
	h.transform_card()


func draw_arc_arrow(h, start: Vector2, end: Vector2, tint: Color, opacity: float, exact=false):
	var length = start.distance_to(end)
	if length < 12.:
		return
	var normal = (end - start).normalized().orthogonal()
	# A continuous bend avoids flipping the curve as the cursor crosses vertical.
	var bend = (start + end) * .5 + normal * minf(length * .42, 136.) * -normal.y
	var size = minf(length / 58., lerpf(.68, 1., smoothstep(42., 155., length)))
	var base = start.move_toward(bend, 7. * size)
	var tip = end if exact else end.move_toward(bend, 4. * size)
	var forward = bend.direction_to(tip) * size
	var neck = tip - forward * 23.
	var ridge = PackedVector2Array([base])
	var top = PackedVector2Array([base])
	var bottom = PackedVector2Array([base])
	# Follow the tangent so the two faces taper together even on tight turns.
	var side = 1. if forward.orthogonal().dot(normal) > 0. else -1.
	for i in range(1, 25):
		var t = i / 24.
		var a = base.lerp(bend, t)
		var b = bend.lerp(neck, t)
		var center = a.lerp(b, t)
		var width = 5.8 * size * pow(t, .65)
		var offset = a.direction_to(b).orthogonal() * side * width
		ridge.append(center)
		top.append(center + offset)
		bottom.append(center - offset)

	# Carry the shaft's central fold through the two swept wings to the point.
	var wing = forward.orthogonal() * side * 18.
	var heel = tip - forward * 30.
	var glint = Color(tint.lightened(.72), opacity)
	var light = Color(tint.lightened(.18), opacity)
	var hue = fposmod(tint.h + (.036 if tint.b > tint.r else -.025), 1.)
	var shade = Color.from_hsv(hue, minf(1., tint.s * 1.55), .88, opacity)
	h.draw_polyline(ridge, Color(tint, .14 * opacity), 17. * size, true)
	var seam = ridge.slice(1)
	seam.reverse()
	draw_facet(h, top, seam, heel + wing, tip, light, glint)
	draw_facet(h, bottom, seam, heel - wing, tip, shade, Color(tint, opacity))
	ridge.append(tip)
	h.draw_polyline(ridge, glint, 1.6 * size, true)


func draw_facet(h, edge, seam, wing, tip, color, highlight):
	edge.append(wing)
	edge.append(tip)
	h.draw_polyline(edge, color, 1., true)
	edge.append_array(seam)
	h.draw_colored_polygon(edge, color)
	h.draw_line(wing, tip, highlight, 1.4, true)
