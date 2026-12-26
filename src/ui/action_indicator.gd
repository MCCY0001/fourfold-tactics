extends RefCounted

const D = preload("res://data/cards.gd")
const PANEL = Rect2(1248, 151, 332, 435)
const FACE = Rect2(1306, 199, 216, 288)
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


func hand_origin(h, slot):
	var rect = h.card_rect(slot)
	return Vector2(rect.get_center().x, rect.position.y)


# Keep board endpoints as cell indices so the arrows follow the moving camera.
# Hand slots and HUD anchors are already in screen coordinates.
func action(h, kind, a, z, choice = -1):
	var g = h.m.g
	var hero = g.heroes[g.side].z
	match kind:
		"card":
			if a < 0 or a >= g.players[g.side].hand.size() or g.players[g.side].hand[a] == D.CRYSTAL:
				return []
			var source = FACE.get_center() if g.side == 1 else hand_origin(h, a)
			var arrows = [[source, z, TARGET]]
			for n in g.selected_cells(choice):
				if n != z:
					var k = g.players[g.side].hand[a]
					if k in [158,160]:
						arrows.append([hero,n,MOVE])
					elif k in [115,127,128,129,146,168]:
						arrows.append([z,n,ATTACK])
					elif k in [119,144]:
						arrows.append([source,n,TARGET])
					else:
						arrows.append([z,n,MOVE])
			return arrows
		"skill":
			var source = hero
			if hero == z:
				source = h.m.feedback.FOE if g.side == 1 else h.m.feedback.ResourceArt.SKILL
			return [[source, z, TARGET]]
		"hit":
			return [[a, z, ATTACK]]
		"walk", "step":
			return [[a if a >= 0 else hero, z, MOVE]]
		"return":
			if a in g.units:
				return [[a, g.units[a].shadow, MOVE]]
	return []


func preview(h):
	var m = h.m
	var g = m.g
	var pos = h.mouse
	var z = m.action_cell(pos)
	if m.chosen >= 0:
		if m.crystal_selected():
			return []
		if m.anchor >= 0:
			return action(h, "card", m.chosen, m.anchor, m.card_picks + ([z] if z in m.aim else []))
		if z in m.aim:
			return action(h, "card", m.chosen, z)
		if m.dragging and z >= 0:
			return [[hand_origin(h, m.chosen), pos, h.MUTED]]
		return []
	if m.casting == "skill":
		return action(h, "skill", -1, z) if z in m.aim else []
	if z in g.steps:
		return action(h, "step", m.bonus_origin(z), z)
	var button = h.button_at(pos)
	if button == "rewind":
		return action(h, "return", m.focused, -1)
	var special = button.begins_with("special_")
	if special:
		z = int(button.trim_prefix("special_"))
	if z in m.marks:
		var origins = m.special_shots if special else m.approaches
		var origin = origins.get(z, m.focused)
		var arrows = action(h, "hit", origin, z)
		if origin != m.focused:
			arrows.push_front([m.focused, origin, MOVE])
		return arrows
	if z in m.focus_path:
		return action(h, "walk", m.focused, z)
	return []


func draw(h):
	var m = h.m
	if m.revealed_card >= 0:
		show_card(h, m.revealed_card)
		return
	var arrows = []
	var opacity = 1.
	var cmd = m.pending_ai
	if not cmd.is_empty():
		arrows = action(h, cmd[0], cmd[1], cmd[2], cmd[4] if cmd.size() > 4 else -1)
	elif m.g.side == 0 and m.wait <= 0. and h.pinned.is_empty() and not m.touch.is_holding():
		arrows = preview(h)
	elif not released.is_empty() and m.tick - released_at < FADE:
		arrows = released
		opacity = 1. - smoothstep(.04, FADE, m.tick - released_at)
	for arrow in arrows:
		var start = m.board_c[arrow[0]] if arrow[0] is int else arrow[0]
		var end = m.board_c[arrow[1]] if arrow[1] is int else arrow[1]
		draw_arc_arrow(h, start, end, arrow[2], opacity)


func show_card(h, k):
	h.draw_texture_rect(h.shadow_map, PANEL.grow(40), false, Color("030816dd"))
	h.box(PANEL, h.INK, h.frame_color(k))
	h.mid("对手出牌", PANEL.position.x, 181, PANEL.size.x, 20, h.GOLD, true)
	h.full_card(k, FACE, true)
	h.rules.draw(h, D.IN_PLAY[k].desc, Rect2(1266, 501, 296, 78), 18)


func draw_arc_arrow(h, start: Vector2, end: Vector2, tint: Color, opacity: float):
	var length = start.distance_to(end)
	if length < 12.:
		return
	var normal = (end - start).normalized().orthogonal()
	# Keep near-vertical shots on the same side as the camera pans.
	if (absf(normal.y) < .25 and normal.x < 0.) or normal.y >= .25:
		normal = -normal
	var bend = (start + end) * .5 + normal * minf(length * .42, 136.)
	var size = minf(length / 58., lerpf(.68, 1., smoothstep(42., 155., length)))
	var base = start.move_toward(bend, 7. * size)
	var tip = end.move_toward(bend, 4. * size)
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
