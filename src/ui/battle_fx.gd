extends RefCounted

## Read settled state only. Card slots, costs and hit targets always belong to Battle.
const ResourceArt = preload("res://src/ui/resource_art.gd")
const STRIP = ResourceArt.STRIP
const DECK = Vector2(164, 94)
var art = ResourceArt.new()
var empty_at = -10.
var empty_turn = -1
var fatigue = 0
const FLIGHT = .54
const STAGGER = .12
const PLAYER_BANNER = 1.32
const OPPONENT_BANNER = 1.10
var started = -10.
var speed = 1.
var first = 0
var count = 0
var changes = {}


func start_turn(m, previous_size):
	started = m.tick
	speed = .46 if m.haste else 1.
	first = previous_size
	count = m.g.players[m.g.side].hand.size() - first
	changes.clear()
	check_deck(m)
	if m.g.side == 0:
		update_resources(m, {})


func settle():
	started = -10.
	count = 0


func snapshot(g):
	# Unit ids start at one. Zero is the shared energy pool.
	var values = {0: g.players[0].energy}
	for u in g.units.values():
		values[u.id] = u.ap
	return values


func update_resources(m, before):
	var current = snapshot(m.g)
	for id in current:
		var old = before.get(id, 0)
		if current[id] != old:
			changes[id] = {"from": old, "to": current[id], "start": m.tick, "speed": .46 if m.haste else 1.}


func brightness(id, i, value, now):
	var final = float(i < value)
	var change = changes.get(id)
	if change == null or change.to != value or (i < change.from) == (i < value):
		return final
	var filling = value > change.from
	var order = i - change.from if filling else change.from - i - 1
	var age = (now - change.start) / change.speed - order * (.036 if filling else .023)
	var amount = smoothstep(0., .23 if filling else .18, age)
	return amount if filling else 1. - amount


func resources(h, u):
	var m = h.m
	var p = m.g.players[0]
	var cost = 0
	if m.g.side == 0 and m.wait <= 0:
		var i = m.chosen if m.handheld or m.chosen >= 0 else h.card_at(h.mouse)
		cost = h.C[p.hand[i]].c if i >= 0 else (h.H.COST if m.casting == "skill" else 0)
		if cost > p.energy:
			cost = 0
	for side in [-1, 1]:
		ResourceArt.socket(h, side)
	ResourceArt.meter(h, 0, p.energy, p.cap, cost)
	ResourceArt.meter(h, u.id, u.ap, h.C[u.k].ap)
	art.globe(h)


func inventory(h):
	var n = h.g.players[0].pile.size()
	var color = h.BLUE if n > 0 else h.RED
	h.draw_set_transform(DECK, -.09, Vector2.ONE * .245)
	card_back(h, color)
	h.draw_set_transform(Vector2.ZERO)
	h.txt("牌库", 194, 101, 19, h.CREAM)
	h.mid("%d 张" % n, 248, 103, 92, 23, color, true)


func check_deck(m):
	var g = m.g
	if g.side != 0 or not g.players[0].pile.is_empty():
		empty_turn = -1
		empty_at = -10.
		fatigue = 0
	elif empty_turn != g.turn:
		empty_turn = g.turn
		empty_at = m.tick
		fatigue = g.fatigue_loss()


func deck_warning():
	return "牌库已空，本回合失去 %d 点生命" % fatigue if fatigue else "牌库已空，本回合未受疲劳伤害"


func draw_empty_deck(h):
	var m = h.m
	var age = m.tick - empty_at
	if empty_turn != m.g.turn or m.g.side != 0 or age < 0. or age >= 2.8:
		return
	var color = h.RED if fatigue else h.GOLD
	var scale = .92 + .08 * smoothstep(0., .14, age)
	h.draw_set_transform(Vector2(800, 104), 0., Vector2.ONE * scale)
	h.box(Rect2(-201, -24, 402, 48), Color("301826") if fatigue else h.INK, color)
	h.jewel(Vector2(-179, 0), 6., color)
	h.jewel(Vector2(179, 0), 6., color)
	h.mid(deck_warning(), -170, 7, 340, 20, h.CREAM, true)
	h.draw_set_transform(Vector2.ZERO)


func card_back(h, color):
	var r = Rect2(-52, -73, 104, 146)
	h.box(r, h.INK, h.GOLD)
	h.draw_rect(r.grow(-9), color.darkened(.65))
	h.draw_rect(r.grow(-13), color, false, 1.5)
	for side in [-1, 1]:
		h.jewel(Vector2(0, 47 * side), 7, h.GOLD)
	h.draw_circle(Vector2.ZERO, 31., h.INK)
	h.draw_circle(Vector2.ZERO, 31., h.GOLD, false, 2., true)
	h.jewel(Vector2.ZERO, 25, color)
	h.jewel(Vector2.ZERO, 13, h.CREAM)


func progress(now, slot):
	if slot < first or slot >= first + count:
		return 1.
	var delay = .08 + (slot - first) * STAGGER
	return minf(1., ((now - started) / speed - delay) / FLIGHT)


func draw_deal(h):
	var m = h.m
	var own = m.g.side == 0
	for i in range(first, first + count):
		var t = progress(m.tick, i)
		if t <= 0. or t >= 1.:
			continue
		var arc = sin(PI * t)
		var f = smoothstep(0., 1., t)
		if not own:
			var end = Vector2(1050 - (i - first) * 95, -86)
			var pos = Vector2(1460, 82).lerp(end, f) + Vector2.DOWN * arc * 116
			h.draw_set_transform(pos, -.26 * arc, Vector2.ONE * (.28 + arc * .36))
			card_back(h, h.RED)
		else:
			var hand = m.g.players[0].hand
			if i >= hand.size():
				continue
			var r = h.card_rect(i)
			var pos = DECK.lerp(r.get_center(), f) + Vector2(115., -52. - 12. * (i - first)) * arc
			var flip = smoothstep(.20, .58, t)
			var scale = lerpf(.22, 1., f) + arc * .54
			var size = Vector2(maxf(.035, absf(1. - 2. * flip)), 1.) * scale
			h.transform_card(pos, -.12 * (1. - f) + .27 * arc, size)
			if flip < .5:
				card_back(h, h.BLUE)
			else:
				var k = hand[i]
				var fade = 1. if h.C[k].c <= m.g.players[0].energy else lerpf(1., .51, f)
				h.full_card(k, Rect2(-r.size * .5, r.size), true, fade)
		h.transform_card()


func banner_title(m):
	var age = (m.tick - started) / speed
	var own = m.g.side == 0
	if m.g.winner >= 0 or age < 0 or age >= (PLAYER_BANNER if own else OPPONENT_BANNER):
		return ""
	return "你的回合" if own else "对方回合"


func draw_banner(h):
	var m = h.m
	var title = banner_title(m)
	if title.is_empty():
		return
	var own = m.g.side == 0
	var color = h.BLUE if own else h.RED
	var ribbon = Color("164978") if own else Color("942939")
	var panel = Color("0c203e") if own else Color("491428")
	var duration = PLAYER_BANNER if own else OPPONENT_BANNER
	var age = (m.tick - started) / speed
	var enter = smoothstep(0., .21, age)
	var leave = smoothstep(duration - .26, duration, age)
	var alpha = enter * (1. - leave)
	var center = Vector2(800, 306 + 24 * (1. - enter) - 52 * leave)
	var size = .84 + .16 * enter + .04 * sin(PI * enter)
	h.draw_set_transform(center, 0, Vector2.ONE * size)
	h.draw_texture_rect(
		h.shadow_map, Rect2(-550, -204, 1100, 408), false, Color(Color("061129"), .94 * alpha)
	)
	var edge = Color(h.GOLD, alpha)
	var bright = Color(h.CREAM, alpha)
	for side in [-1, 1]:
		var wing = PackedVector2Array()
		for v in [
			Vector2(190, -33),
			Vector2(323, -33),
			Vector2(283, 0),
			Vector2(323, 33),
			Vector2(190, 33),
			Vector2(190, -33)
		]:
			wing.append(Vector2(v.x * side, v.y))
		h.draw_colored_polygon(wing, Color(ribbon, alpha))
		h.draw_polyline(wing, edge, 2., true)
		for j in 3:
			var from = Vector2(side * 227, (j - 1) * 9.)
			h.draw_line(from, from + Vector2.RIGHT * side * (54 - 9 * j), edge, 3.)
	var rim = PackedVector2Array(
		[
			Vector2(-194, -58),
			Vector2(194, -58),
			Vector2(234, 0),
			Vector2(194, 58),
			Vector2(-194, 58),
			Vector2(-234, 0),
			Vector2(-194, -58)
		]
	)
	h.draw_colored_polygon(rim, Color(panel, alpha))
	h.draw_polyline(rim, edge, 4., true)
	h.draw_line(Vector2(-186, -51), Vector2(186, -51), Color(color, .55 * alpha), 1.5)
	h.draw_line(Vector2(-186, 51), Vector2(186, 51), Color(color, .55 * alpha), 1.5)
	for side in [-1, 1]:
		var p = Vector2(168 * side, 0)
		h.draw_texture_rect(
			h.shadow_map, Rect2(p - Vector2.ONE * 68, Vector2.ONE * 136), false, Color(color, .6 * alpha)
		)
		h.jewel(p, 17., Color(color, alpha))
	h.mid(title, -180, 10, 360, 47, bright)
	h.mid("第 %d 回合" % m.g.players[m.g.side].round, -150, 39, 300, 19, edge)
	h.draw_set_transform(Vector2.ZERO)
