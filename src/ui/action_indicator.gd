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
			if choice >= 0:
				arrows.append([z, choice, MOVE])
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
			return action(h, "card", m.chosen, m.anchor, z if z in m.aim else -1)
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
	var card = D.IN_PLAY[k]
	var text = card.get("desc", card.brief)
	if text.length() > 42:
		text = card.brief
	h.paragraph(text, 1266, 521, 296, 18, h.CREAM, 3)


func draw_arc_arrow(h, start: Vector2, end: Vector2, tint: Color, opacity: float):
	var length = start.distance_to(end)
	if length < 12.:
		return
	var normal = (end - start).normalized().orthogonal()
	# Keep near-vertical shots on the same side as the camera pans.
	if (absf(normal.y) < .25 and normal.x < 0.) or normal.y >= .25:
		normal = -normal
	var bend = (start + end) * .5 + normal * minf(length * .42, 136.)
	var size = clampf(length * .012, .55, 1.)
	var base = start.move_toward(bend, 12. * size)
	var tip = end.move_toward(bend, 9. * size)
	var forward = bend.direction_to(tip) * size
	var wing = forward.orthogonal() * 13.
	var neck = tip - forward * 17.
	var curve = PackedVector2Array()
	var control_a = base.lerp(bend, 2. / 3.)
	var control_b = neck.lerp(bend, 2. / 3.)
	for i in 25:
		curve.append(base.bezier_interpolate(control_a, control_b, neck, i / 24.))
	var head = PackedVector2Array([tip, tip - forward * 25. + wing, neck, tip - forward * 25. - wing, tip])
	var ink = Color(Color("101526"), opacity * .94)
	var color = Color(tint, opacity)
	h.draw_polyline(curve, Color(tint, opacity * .24), 18. * size, true)
	h.draw_polyline(curve, ink, 11. * size, true)
	h.draw_polyline(curve, color, 7. * size, true)
	h.draw_polyline(curve, Color(h.CREAM, opacity * .72), 2. * size, true)
	h.draw_circle(base, 7. * size, ink, true, -1., true)
	h.draw_circle(base, 4.5 * size, color, true, -1., true)
	h.draw_polyline(head, ink, 4. * size, true)
	h.draw_colored_polygon(head.slice(0, 4), color)
	h.draw_arc(end, 13. * size, 0., TAU, 32, color, 2. * size, true)
