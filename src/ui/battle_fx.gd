extends RefCounted

## Read settled state only. Card slots, costs and hit targets always belong to Battle.
const STRIP = Rect2(364, 620, 872, 54)
const DECK = Vector2(772, 647)
var empty_at = -10.
var empty_announced = false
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


func draw_meter(h, id, x, value, capacity, forecast = 0):
	var energy = id == 0
	var color = h.BLUE if energy else h.GOLD
	var base = Color("148bea") if energy else Color("ea8a24")
	var y = STRIP.get_center().y
	h.art(114 if energy else 115, Rect2(x, y - 18, 36, 36))
	h.mid("%d / %d" % [value, capacity] if capacity else "—", x + 264, y + 7, 76, 19, color)
	var track = Rect2(x + 46, y - 9, 210, 18)
	h.draw_rect(track.grow(2), Color("071120"))
	h.draw_rect(track, Color("364860"))
	if capacity <= 0:
		return
	var width = (track.size.x + 3) / capacity
	for i in capacity:
		var light = brightness(id, i, value, h.m.tick)
		var r = Rect2(track.position + Vector2(i * width, 0), Vector2(width - 3, track.size.y))
		h.draw_rect(r, Color("17263c").lerp(base.darkened(.42), light))
		h.draw_rect(r.grow(-1.5), Color("263449").lerp(base, light))
		h.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 5)), Color(color, .84 * light))
		h.draw_line(r.position, r.position + Vector2.RIGHT * r.size.x, Color(h.CREAM, .75 * light), 1.)
		var facet = Vector2(minf(7., r.size.x * .25), r.size.y - 3.)
		var left = r.position + Vector2(1.5, 1.5)
		var right = Vector2(r.end.x - 1.5, left.y)
		h.draw_colored_polygon(
			PackedVector2Array([left, left + facet, left + Vector2.DOWN * facet.y]), Color(color, .52 * light)
		)
		h.draw_colored_polygon(
			PackedVector2Array([right, right + Vector2.DOWN * facet.y, right + Vector2(-facet.x, facet.y)]),
			Color(Color.BLACK, .25 * light)
		)
		if light > 0.:
			h.jewel(r.get_center(), 4., Color(h.CREAM, light))
		var spark = sin(PI * light)
		if spark > .01:
			h.draw_rect(r, Color(Color.WHITE, .68 * spark))
			h.draw_texture_rect(h.shadow_map, r.grow(15), false, Color(color, .8 * spark))
		if i < value and i >= value - forecast:
			h.draw_rect(r, Color("ffffff44"))
			h.draw_rect(r, Color(Color.WHITE, .74 + .22 * sin(h.m.tick * 7.)), false, 1.5)


func resources(h, u):
	var m = h.m
	var p = m.g.players[0]
	var cost = 0
	if m.g.side == 0 and m.wait <= 0:
		var i = m.chosen if m.handheld or m.chosen >= 0 else h.card_at(h.mouse)
		cost = h.C[p.hand[i]].c if i >= 0 else (h.H.COST if m.casting == "skill" else 0)
		if cost > p.energy:
			cost = 0
	h.box(STRIP, h.INK, h.EDGE)
	draw_meter(h, 0, 381, p.energy, p.cap, cost)
	draw_meter(h, u.id, 882, u.ap, h.C[u.k].ap)
	for x in [735, 865]:
		h.draw_line(Vector2(x, 632), Vector2(x, 662), h.EDGE)
		h.jewel(Vector2(x, 647), 4, h.GOLD)
	h.draw_set_transform(DECK, -.09, Vector2.ONE * .245)
	card_back(h, h.BLUE)
	h.draw_set_transform(Vector2.ZERO)
	h.mid(str(p.pile.size()), 792, 655, 50, 22, h.CREAM)


func check_deck(m):
	if not m.g.players[0].pile.is_empty():
		empty_announced = false
		empty_at = -10.
	elif not empty_announced:
		empty_announced = true
		empty_at = m.tick + (1.32 * speed if not banner_title(m).is_empty() else 0.)


func draw_empty_deck(h):
	var m = h.m
	var age = m.tick - empty_at
	if age < 0. or age >= 2.8 or m.g.winner >= 0:
		return
	var hero = m.g.heroes[0]
	var pt = m.board_c[hero.z]
	var center = Vector2(clampf(pt.x, 115, 1485), pt.y - m.tile.y * 1.35 - 42)
	if center.y < 93 or (center.y < 182 and (center.x < 451 or center.x > 1149)):
		center.y = pt.y + 76
	if center.y > 590 or pt.x < 0 or pt.x > 1600 or pt.y < 0:
		center = Vector2(464, 113)
	var scale = .8 + .2 * smoothstep(0., .14, age)
	h.draw_set_transform(center, 0., Vector2.ONE * scale)
	var sign_y = 1 if pt.y > center.y else -1
	var tip = Vector2(clampf(pt.x - center.x, -72, 72), 20 * sign_y)
	h.draw_colored_polygon(PackedVector2Array([tip - Vector2(12, 0), tip + Vector2(12, 0),
		tip + Vector2(0, 16 * sign_y)]), h.GOLD)
	h.box(Rect2(-102, -23, 204, 46), h.INK, h.GOLD)
	h.mid("我已经没有牌了", -100, 7, 200, 19, h.CREAM)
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
			var pos = DECK.lerp(r.get_center(), f) - Vector2.DOWN * (176 + 14 * (i - first)) * arc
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
