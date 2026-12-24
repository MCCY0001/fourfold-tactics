extends RefCounted

## Read settled state only. Card slots, costs and hit targets always belong to Battle.
const ResourceArt = preload("res://src/ui/resource_art.gd")
const STRIP = ResourceArt.STRIP
const DECK = Vector2(164, 94)
var art = ResourceArt.new()
var empty_at = -10.
var empty_turn = -1
var fatigue = 0
const FATIGUE_DURATION = 2.35
const FLIGHT = .72
const STAGGER = .78
const BURN = 1.24
var overflow = []
var sounded = -1
var burned = -1
const PLAYER_BANNER = 1.84
const OPPONENT_BANNER = 1.68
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
	overflow.clear()
	sounded = -1
	burned = -1
	for event in m.g.events:
		if event.t == "burn":
			overflow.append(event.k)
	changes.clear()
	check_deck(m)
	if m.g.side == 0:
		update_resources(m, {})


func settle():
	# Dismiss the pop without rearming the warning for this turn.
	empty_at = -10.
	started = -10.
	count = 0
	overflow.clear()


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
	if h.g.side == 0:
		for j in count + overflow.size():
			if h.m.tick < started + delay(j) * speed:
				n += 1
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
		empty_at = m.tick + deal_time()
		fatigue = g.fatigue_loss()


func fatigue_duration(m):
	return m.impact.FATIGUE_HOLD if m.g.winner >= 0 else FATIGUE_DURATION


func fatigue_active(m):
	# Keep the reading time independent of fast combat animations.
	return fatigue > 0 and m.g.side == 0 and empty_turn == m.g.turn and m.tick >= empty_at and m.tick - empty_at < fatigue_duration(m)


func draw_notice(h):
	var m = h.m
	if not fatigue_active(m):
		return
	var age = m.tick - empty_at
	var alpha = smoothstep(0., .24, fatigue_duration(m) - age)
	var scale = 1.
	if m.animals:
		scale = .62 + .46 * smoothstep(0., .12, age) - .08 * smoothstep(.12, .26, age)
	h.draw_set_transform(h.size * .5, 0., Vector2.ONE * scale)
	draw_fatigue(h, age, alpha)
	h.draw_set_transform(Vector2.ZERO)


func notice_frame(h, x, y, fill, alpha):
	var r = Rect2(-x, -y, x * 2, y * 2)
	h.draw_texture_rect(h.shadow_map, r.grow(115.), false, Color(Color("080913"), .92 * alpha))
	h.Metal.cut(h, r.grow(4.), 18., Color(Color("130e1a"), alpha))
	h.Metal.cut(h, r, 15., Color(h.GOLD, alpha))
	h.Metal.cut(h, r.grow(-2.), 14., Color(fill, alpha))
	for side in [-1, 1]:
		var strip = Vector2(0, (y - 7) * side)
		h.draw_line(strip + Vector2.LEFT * (x - 21), strip + Vector2.RIGHT * (x - 21), Color(h.GOLD, .5 * alpha))
		h.jewel(Vector2((x - 21) * side, 0), 8., Color(h.GOLD, alpha))


func draw_fatigue(h, age, alpha):
	var gold = Color(h.GOLD, alpha)
	var light = Color(h.CREAM, alpha)
	var dark = Color(Color("270c20"), alpha)
	var ruby = Color(Color("c52237"), alpha)
	var burst = 1. - smoothstep(.1, .52, age) if h.m.animals else 0.
	# Gilded ribbon tails and sparks radiate from the same point as the life loss.
	for side in [-1, 1]:
		var wing = PackedVector2Array()
		for p in [Vector2(248, -31), Vector2(338, -31), Vector2(306, 0), Vector2(338, 31), Vector2(248, 31)]:
			wing.append(Vector2(side * p.x, p.y))
		h.draw_colored_polygon(wing, ruby.darkened(.3))
		h.draw_polyline(wing, gold, 2., true)
		for j in [-1, 1]:
			h.draw_line(Vector2(270 * side, 19 * j), Vector2(307 * side, 19 * j), gold, 2.)
	if burst > 0.:
		for i in 26:
			var ray = Vector2.RIGHT.rotated(i * TAU / 26.)
			var end = ray * (74. + (1. - burst) * (80 + 18 * (i % 5)))
			h.draw_line(end - ray * (6. + 35. * burst), end, Color(gold, burst), 3., true)
			h.draw_circle(end, 3., Color(light, burst))
	notice_frame(h, 272., 44., Color("4b1221"), alpha)
	h.mid("牌库已空", -234, 12, 158, 32, light)
	h.mid("疲劳伤害", 76, 12, 158, 32, light)
	h.draw_texture_rect(h.shadow_map, Rect2(-142, -142, 284, 284), false, Color(ruby, alpha * .9))
	h.draw_circle(Vector2.ZERO, 70., dark)
	h.draw_circle(Vector2.ZERO, 66., gold)
	h.draw_circle(Vector2.ZERO, 62., dark)
	h.draw_circle(Vector2.ZERO, 56., ruby.darkened(.45))
	h.draw_circle(Vector2.ZERO, 56., gold, false, 2., true)
	var glow = minf(1., .78 + .22 * burst * h.m.profile.flash)
	h.draw_texture_rect(h.shadow_map, Rect2(-63, -52, 126, 126), false, Color(Color("ff4132"), alpha * glow))
	for side in [-1, 1]:
		h.jewel(Vector2(0, 65 * side), 9., gold)
		h.jewel(Vector2(65 * side, 0), 6., gold)
	var label = "−%d" % fatigue
	var point = Vector2(-56, 19)
	h.draw_string_outline(h.bold, point, label, HORIZONTAL_ALIGNMENT_CENTER, 112, 59, 7, dark)
	h.draw_string(h.bold, point, label, HORIZONTAL_ALIGNMENT_CENTER, 112, 59, Color(Color.WHITE, alpha))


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
	return minf(1., ((now - started) / speed - delay(slot - first)) / FLIGHT)


func delay(index):
	return .08 + mini(index, count) * STAGGER + maxi(0, index - count) * BURN


func deal_time():
	return speed * delay(count + overflow.size()) if count or overflow else 0.


func advance(m):
	var age = (m.tick - started) / speed
	for j in count + overflow.size():
		var t = age - delay(j)
		if t >= 0. and j > sounded:
			sounded = j
			if t < .18:
				m.sound.fx("card", -4., .97 + .04 * j)
		if j >= count and j > burned and t >= .54:
			burned = j
			if t < .81:
				m.sound.fx("flame", -4., 1.24)


func draw_deal(h):
	var m = h.m
	var own = m.g.side == 0
	for j in overflow.size():
		var age = (m.tick - started) / speed - delay(j + count)
		if age > 0. and age < BURN:
			draw_burn(h, overflow[j], own, age)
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
			var pos = DECK.lerp(r.get_center(), f) + Vector2(143., -65.) * arc
			var flip = smoothstep(.20, .58, t)
			var scale = lerpf(.22, 1., f) + arc * .89
			var size = Vector2(maxf(.035, absf(1. - 2. * flip)), 1.) * scale
			h.transform_card(pos, -.12 * (1. - f) + .27 * arc, size)
			if flip < .5:
				card_back(h, h.BLUE)
			else:
				var k = hand[i]
				var fade = 1. if h.C[k].c <= m.g.players[0].energy else lerpf(1., .51, f)
				h.full_card(k, Rect2(-r.size * .5, r.size), true, fade)
		h.transform_card()


# Reveal the actual overflow card, then consume it in strips behind an
# uneven, rising hot edge. Ash drifts above the card without covering the hand.
func draw_burn(h, k, own, age):
	var f = smoothstep(0., .39, age)
	var flip = smoothstep(.08, .31, age)
	var t = smoothstep(.54, BURN - .056, age)
	var pos = (DECK if own else Vector2(1460, 82)).lerp(Vector2(600 if own else 1000, 457), f)
	var size = Vector2(170, 230)
	var rect = Rect2(-size * .5, size)
	var zoom = lerpf(.22, 1., f)
	h.transform_card(pos, .19 * (1. - f), Vector2(maxf(.03, absf(2. * flip - 1.)), 1.) * zoom)
	if flip < .5:
		card_back(h, h.BLUE if own else h.RED)
	elif t <= 0.:
		h.full_card(k, rect, true, 1., true)
	else:
		var crop = h.source_crop(k, rect)
		var src = crop[1]
		for i in 34:
			var x = rect.position.x + i * 5
			var edge = 1. - t + sin(PI * t) * (.067 * sin(i * .63) + .036 * cos(i * 4.2) - .15 * pow((i - 16.) / 17., 4))
			var ratio = clampf(edge, 0., 1.)
			if ratio <= 0.:
				continue
			var p = Vector2(x, rect.position.y + ratio * size.y)
			var uv = Rect2(src.position + Vector2.RIGHT * src.size.x * i / 34., src.size * Vector2(1. / 34., ratio))
			h.draw_texture_rect_region(crop[0], Rect2(x, rect.position.y, 5.1, ratio * size.y), uv)
			var height = (15 + 21 * absf(sin(i * 14. + age * 19.))) * sin(PI * t)
			h.draw_rect(Rect2(x, p.y - height, 5.1, height), Color("471413a2"))
			h.draw_line(p, p + Vector2.UP * height * .72, Color("f84309"), 6.)
			h.draw_line(p, p + Vector2.UP * height * .4, Color("ffb519"), 5.)
			h.draw_circle(p, 3., h.CREAM)
			if i % 4 == 1:
				h.draw_texture_rect(h.shadow_map, Rect2(p - Vector2.ONE * 51, Vector2.ONE * 102), false, Color("ff630767"))
		for j in 52:
			var u = fposmod(j * .687 + age * 2.21, 1.)
			var p = Vector2(-83 + (j * 37) % 166 + 31 * u * sin(j), 111 - 221 * t - 112 * u)
			h.draw_circle(p, (1 + j % 4) * (1. - u), Color(Color("ffb22a" if j % 3 else "df4432"), sin(PI * t)))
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
	if title.is_empty() or fatigue_active(m):
		return
	var own = m.g.side == 0
	var color = h.BLUE if own else h.RED
	var ribbon = Color("164978") if own else Color("942939")
	var panel = Color("0c203e") if own else Color("491428")
	var duration = PLAYER_BANNER if own else OPPONENT_BANNER
	var age = (m.tick - started) / speed
	var enter = smoothstep(0., .34, age)
	var leave = smoothstep(duration - .41, duration, age)
	var alpha = enter * (1. - leave)
	var y = 167. if count > 0 or not overflow.is_empty() else 306.
	var center = Vector2(800, y + 24 * (1. - enter) - 52 * leave)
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
