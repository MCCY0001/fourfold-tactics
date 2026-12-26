extends RefCounted

## Read settled state only. Card slots, costs and hit targets always belong to Battle.
const ResourceArt = preload("res://src/ui/resource_art.gd")
const STRIP = ResourceArt.STRIP
const Metal = preload("res://src/ui/ornaments.gd")
const DECK = Vector2(293, 779)
const DECK_RECT = Rect2(247, 712, 96, 145)
const FOE = Vector2(800, 40)
const HEADER = Rect2(561, 12, 478, 56)
const OPTIONS = Rect2(1045, 12, 56, 56)
var art = ResourceArt.new()
var empty_at = -10.
var empty_turn = -1
var fatigue = 0
var announced = false
const FATIGUE_DURATION = 1.83
const FLIGHT = .72
const STAGGER = .78
const IGNITE = 1.05
const BURN = 2.94
var overflow = []
var sounded = -1
var burned = -1
const PLAYER_BANNER = 2.38
const OPPONENT_BANNER = 2.26
const ENTER = .56
const LEAVE = .62
var started = -10.
const REALM_DURATION = 1.92
var realm_at = -10.
var realm_label = ""
var speed = 1.
var first = 0
var count = 0
var changes = {}


func start_turn(m, previous_size):
	realm_label = ""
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


# Show the event after the usual handover, including overflow and fatigue.
func queue_realm(m, delay_time):
	realm_label = m.g.forest_message if m.g.terrain == m.g.FOREST else m.g.realm.message
	if realm_label.is_empty():
		return delay_time
	realm_at = m.tick + delay_time
	return delay_time + REALM_DURATION * speed


func realm_pending(m):
	return not realm_label.is_empty() and m.tick < realm_at + REALM_DURATION * speed


func realm_active(m):
	return realm_pending(m) and m.tick >= realm_at


func settle():
	realm_label = ""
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
	ResourceArt.meter(h, u.id, u.ap, m.g.action_cap(u))
	art.globe(h)


func inventory(h):
	var n = h.g.players[0].pile.size()
	if h.g.side == 0:
		for j in count + overflow.size():
			if h.m.tick < started + delay(j) * speed:
				n += 1
	var color = h.BLUE if n > 0 else h.RED
	h.draw_texture_rect(h.shadow_map,DECK_RECT.grow(18),false,Color("030a16c0"))
	for i in range(mini(n,3)-1,-1,-1):
		h.draw_set_transform(DECK + Vector2(-5,4)*i,-.065 - i*.083,Vector2.ONE*.59)
		card_back(h,color if i==0 else color.darkened(.35))
	if n == 0:
		h.draw_set_transform(DECK,-.065,Vector2.ONE*.59)
		h.box(Rect2(-52,-73,104,146),h.INK,h.EDGE)
		h.jewel(Vector2.ZERO,22.,color)
	h.transform_card()
	var p = DECK + Vector2(0,44)
	Metal.seal(h,p,22.,h.INK)
	h.mid(str(n),p.x-30,p.y+8,60,22,color)


func check_deck(m):
	var g = m.g
	if not g.players[g.side].pile.is_empty():
		empty_turn = -1
		empty_at = -10.
		fatigue = 0
	elif empty_turn != g.turn:
		empty_turn = g.turn
		empty_at = m.tick + deal_time()
		fatigue = mini(g.pending_fatigue, g.heroes[g.side].hp)
	if g.side == 0 and not announced and empty_at >= 0. and m.tick >= empty_at:
		announced = true
		m.sound.announce("empty", 0)


func fatigue_active(m):
	return fatigue > 0 and empty_turn == m.g.turn and m.tick >= empty_at and m.tick - empty_at < FATIGUE_DURATION


func draw_notice(h):
	var m = h.m
	if not fatigue_active(m):
		return
	var age = m.tick - empty_at
	var alpha = smoothstep(0., .24, FATIGUE_DURATION - age)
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
	h.mid("牌库已空" if h.m.g.side == 0 else "敌方无牌", -234, 12, 158, 32, light)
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
				m.sound.fx("card" if j % 2 == 0 else "deal", -3.)
		if j >= count and j > burned and t >= IGNITE:
			burned = j
			if t < IGNITE + .25:
				m.sound.fx("flame", -4., .91)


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
			var end = Vector2(1335 - (i - first) * 95, -86)
			var pos = Vector2(1160, 36).lerp(end, f) + Vector2.DOWN * arc * 116
			h.draw_set_transform(pos, -.26 * arc, Vector2.ONE * (.28 + arc * .36))
			card_back(h, h.RED)
		else:
			var hand = m.g.players[0].hand
			if i >= hand.size():
				continue
			var r = h.card_rect(i)
			var pos = DECK.lerp(r.get_center(), f) + Vector2(46., -199.) * arc
			var flip = smoothstep(.20, .58, t)
			var scale = lerpf(.59, 1., f) + arc * .89
			var size = Vector2(maxf(.035, absf(1. - 2. * flip)), 1.) * scale
			h.transform_card(pos, -.12 * (1. - f) + .27 * arc, size)
			if flip < .5:
				card_back(h, h.BLUE)
			else:
				var k = hand[i]
				var fade = 1. if h.C[k].c <= m.g.players[0].energy else lerpf(1., .51, f)
				h.full_card(k, Rect2(-r.size * .5, r.size), true, fade)
		h.transform_card()


# Burn the complete rendered face, including its border, name and insignia.
func draw_burn(h, k, own, age):
	var f = smoothstep(0., .58, age)
	var flip = smoothstep(.17, .50, age)
	var pos = (DECK if own else FOE).lerp(h.size * .5, f)
	var zoom = lerpf(.18, 1., f)
	var scale = Vector2(maxf(.025, absf(2. * flip - 1.)), 1.) * zoom
	h.draw_rect(Rect2(Vector2.ZERO, h.size), Color(.012, .016, .046, .39 * f * (1. - smoothstep(2.24, BURN, age))))
	if flip < .5:
		h.transform_card(pos, .19 * (1. - f), scale * 2.4)
		card_back(h, h.BLUE if own else h.RED)
		h.transform_card()
		return
	var t = clampf((age - IGNITE) / (BURN - IGNITE - .23), 0., 1.)
	h.cinder.reveal(k, pos, scale, .19 * (1. - f), t)
	if age <= IGNITE or not h.m.animals:
		return
	var fade = 1. - smoothstep(BURN - .5, BURN, age)
	for i in 112:
		var birth = IGNITE + (i * 47 % 113) * .0137
		var u = (age - birth) / (.43 + (i % 7) * .07)
		if u < 0. or u >= 1.:
			continue
		var p = pos + Vector2((i * 103 % 238) - 119., 170. - 338. * (birth - IGNITE) / 1.56)
		p += Vector2(63. * sin(i * 7. + u * 3.2) * u, -u * (88 + i % 11 * 12))
		var tint = Color(Color("ff7523" if i % 3 else "ffd667"), fade * (1. - u))
		h.draw_texture_rect(h.shadow_map, Rect2(p - Vector2.ONE * 18., Vector2.ONE * 36.), false, tint)
		h.draw_line(p, p + Vector2(3 * cos(float(i)), 3 + i % 6), tint.lightened(.31), 2.4, true)


func banner_title(m):
	if m.g.winner < 0 and realm_active(m):
		return realm_label
	var age = (m.tick - started) / speed
	var own = m.g.side == 0
	if m.g.winner >= 0 or age < 0 or age >= (PLAYER_BANNER if own else OPPONENT_BANNER):
		return ""
	return "你的回合" if own else "对方回合"


func draw_banner(h):
	var m = h.m
	var title = banner_title(m)
	var is_realm = realm_active(m)
	if title.is_empty() or (not is_realm and fatigue > 0 and empty_turn == m.g.turn):
		return
	var own = m.g.side == 0
	var color = h.BLUE if own else h.RED
	var ribbon = Color("164978") if own else Color("942939")
	var panel = Color("0c203e") if own else Color("491428")
	var duration = PLAYER_BANNER if own else OPPONENT_BANNER
	var age = (m.tick - started) / speed
	if is_realm:
		duration = REALM_DURATION
		age = (m.tick - realm_at) / speed
		color = Color(m.g.Realm.COLORS[m.g.terrain])
		panel = color.darkened(.78)
		ribbon = color.darkened(.61)
	var enter = smoothstep(0., ENTER, age)
	var leave = smoothstep(duration - LEAVE, duration, age)
	var alpha = enter * (1. - leave)
	var y = 186. if not overflow.is_empty() else 312.
	var center = Vector2(800, y + 24 * (1. - enter) - 52 * leave)
	var size = .82 + .18 * enter + .031 * sin(PI * enter) - .11 * leave
	h.draw_set_transform(center, 0, Vector2.ONE * size)
	h.draw_texture_rect(
		h.shadow_map, Rect2(-550, -204, 1100, 408), false, Color(Color("061129"), .94 * alpha)
	)
	var edge = Color(h.GOLD, alpha)
	var bright = Color(h.CREAM, alpha)
	var spread = smoothstep(.12,.75,age) * (1.-leave)
	if m.animals:
		for i in 34:
			var t = fposmod(i*.618+age*.43,1.)
			var d = Vector2.from_angle(i*2.4)
			var at = d*Vector2(220.+t*177.,61.+t*78.)
			h.jewel(at,1.8+3.1*t,Color(color if i%2 else h.GOLD,sin(PI*t)*alpha))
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
			wing.append(Vector2((190.+(v.x-190.)*spread) * side, v.y))
		h.draw_colored_polygon(wing, Color(ribbon, alpha))
		h.draw_polyline(wing, edge, 2., true)
		for j in 3:
			var root = Vector2(side*201, -21.+j*22.)
			var tip = root + Vector2(side*(177.-j*34.)*spread,-44.+j*9.)
			var knee = root.lerp(tip,.41)
			if spread > .01:
				h.draw_colored_polygon(PackedVector2Array([root,knee+Vector2.UP*11.,tip,knee+Vector2.DOWN*10.]),edge.darkened(.36))
				h.draw_colored_polygon(PackedVector2Array([root,knee+Vector2.UP*11.,tip,knee]),bright)
				h.draw_line(root,tip,edge,1.6,true)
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
	h.draw_polyline(rim, Color(Metal.INSET,alpha), 11., true)
	h.draw_polyline(rim, edge, 5., true)
	h.draw_polyline(rim.slice(0,3),bright,2.,true)
	h.draw_texture_rect(h.shadow_map,Rect2(-187,-58,374,116),false,Color(color,.26*alpha))
	var crest = Vector2(0,-60)
	h.draw_circle(crest,25.,Color(panel,alpha))
	h.draw_arc(crest,23.,0.,TAU,40,edge,2.,true)
	for i in 8:
		var d = Vector2.from_angle(i * PI/4.)
		var p = crest+d*(30. if i%2==0 else 15.)
		h.draw_colored_polygon(PackedVector2Array([crest+d.orthogonal()*5.,p,crest-d.orthogonal()*5.]),edge if i%2 else bright)
	h.jewel(crest,12.,Color(color,alpha))
	h.draw_line(Vector2(-186, -51), Vector2(186, -51), Color(color, .55 * alpha), 1.5)
	h.draw_line(Vector2(-186, 51), Vector2(186, 51), Color(color, .55 * alpha), 1.5)
	for side in [-1, 1]:
		var p = Vector2(168 * side, 0)
		h.draw_texture_rect(
			h.shadow_map, Rect2(p - Vector2.ONE * 68, Vector2.ONE * 136), false, Color(color, .6 * alpha)
		)
		for j in [1,2]:
			h.draw_arc(p,21.+j*5.,0.,TAU,36,Color(edge,.66*alpha),1.4,true)
		h.jewel(p,23.,edge)
		h.jewel(p,19.,Color(color,alpha))
		h.jewel(p,8.,bright)
		var glide = smoothstep(.33,1.46,age)
		h.jewel(Vector2(side*(184.-glide*151.),-51.),5.,bright)
		if not is_realm:
			h.draw_line(Vector2(side*49.,33),Vector2(side*103.,33),edge,1.3,true)
	var font_size = 34 if is_realm else 47
	h.mid(title, -180, 13, 360, font_size, Color(Metal.INSET,alpha))
	h.mid(title, -180, 10, 360, font_size, bright)
	var detail = "第 %d 回合" % m.g.players[m.g.side].round
	if is_realm:
		detail = m.g.Realm.NOTES[m.g.terrain]
		if not m.g.sprouts.is_empty():
			detail = "下轮长草 · 可提前占位"
		elif not m.g.realm.forecast.is_empty():
			detail = "下轮 · " + m.g.Realm.SHORT[m.g.terrain]
	h.mid(detail, -150, 39, 300, 19, edge)
	h.draw_set_transform(Vector2.ZERO)
