extends RefCounted

## Read settled state only. Card slots, costs and hit targets always belong to Battle.
const ResourceArt = preload("res://src/ui/resource_art.gd")
const STRIP = ResourceArt.STRIP
const Realm = preload("res://src/core/realm_event.gd")
const MOVED = ["草丛换位","薄冰换位","地火移位","魂火移位","王旗移位","矿轨移位","战鼓移位","镜门移位"]
const Metal = preload("res://src/ui/ornaments.gd")
const DECK = Vector2(293, 779)
const DECK_RECT = Rect2(247, 712, 96, 145)
const FOE = Vector2(800, 36)
const HEADER = Rect2(561, 11, 478, 50)
const OPTIONS = Rect2(1045, 8, 56, 56)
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
const ENTER = .40
const LEAVE = .46
const PLAYER_BANNER = ENTER + 1.22 + LEAVE
const OPPONENT_BANNER = ENTER + 1.08 + LEAVE
const BANNER_SCALE = .66
var started = -10.
var banner_delay = 0.
var realm_cue = ""
var realm_sounded = false
var speed = 1.
var first = 0
var count = 0
var changes = {}


# Snapshot only committed changes. Forecasts remain on their cells.
static func realm_title(g):
	var number = g.round_number()
	if g.side!=g.first_side or g.winner>=0 or Realm.phase(number)!=Realm.Phase.ACTIVATE:
		return ""
	var event = g.forest_message if g.terrain==Realm.GROVE else g.realm.message
	if event.is_empty(): return ""
	return Realm.TITLES[g.terrain] if number==Realm.FIRST_ACTIVE_ROUND else MOVED[g.terrain]


func start_turn(m, previous_size, delay_banner = 0.):
	banner_delay = delay_banner
	m.sound.turn_start()
	realm_cue = realm_title(m.g)
	var marks=m.g.sprouts if m.g.terrain==Realm.GROVE else m.g.realm.forecast
	if m.g.side==m.g.first_side and Realm.phase(m.g.round_number())==Realm.Phase.PREVIEW and not marks.is_empty():
		m.sound.region_cue("preview")
	realm_sounded = false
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
	realm_cue = ""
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


# Use the observed simulation's death flag, never raw attack vs. HP.
static func forecasts(events,choosing=false):
	var totals = {}
	for ev in events:
		if ev.t not in ["hit","heal"] or (choosing and ev.get("source","")=="血契"):continue
		if not totals.has(ev.id):totals[ev.id] = {"delta":0,"lethal":false}
		var row = totals[ev.id]
		row.z = ev.z
		row.delta += ev.dmg if ev.t=="heal" else -preload("res://src/core/battle.gd").displayed_amount(ev)
		if ev.t=="hit" and ev.dead:row.lethal = true
	return totals


static func skull(h,p):
	var bone = Color("fff6d7")
	var recess = Color("4a0c20")
	h.draw_circle(p+Vector2.UP*2.,10.5,bone,true,-1.,true)
	h.draw_rect(Rect2(p+Vector2(-6,4),Vector2(12,7)),bone)
	for sign0 in [-1,1]:
		h.draw_circle(p+Vector2(4.6*sign0,.1),3.2,recess,true,-1.,true)
		var tooth = p+Vector2(sign0*2.,7.)
		h.draw_line(tooth,tooth+Vector2.DOWN*4.,recess,1.45,true)
	h.draw_colored_polygon(PackedVector2Array([p+Vector2(0,2),p+Vector2(2,6),p+Vector2(-2,6)]),recess)


# Keep the forecast over the unit, clear of the face and the incoming arrow.
static func forecast_badge(h,z,delta,lethal):
	var m=h.m
	var u=h.g.units.get(z)
	var high=u and u.k==12
	var text=("+" if delta>0 else "")+str(delta)
	var width=maxf(66.,ceilf(h.bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x)+42.)
	var feet=m.board_c[z]
	var center=feet-Vector2(0.,m.tile.y*(1.22 if high else 1.)+23.)
	var top=26.
	if absf(center.x-800.)<400.+width*.5:
		top=h.CampaignView.GOAL_BOTTOM+27.
	if h.belt.visible_in(h) and center.x+width*.5>=h.belt.strip.position.x:
		top=maxf(top,h.belt.strip.end.y+26.)
	if center.y<top:
		# Use a shoulder rather than cover the score or the top row's faces.
		center.x+=(1. if feet.x<800. else -1.)*m.tile.x*.52
		center.y=maxf(top,feet.y-m.tile.y*.54)
	center=center.clamp(Vector2(width*.5+10,26),Vector2(1590-width*.5,865)).round()
	var box=Rect2(center-Vector2(width*.5,17),Vector2(width,34))
	var base=Color("611b2b") if delta<0 else Color("0b4949")
	var gem=Color("c33436") if delta<0 else Color("0d977b")
	if delta==0:
		base=Color("15314b")
		gem=Color("36779e")
	var rim=Color("ffcf76")
	Metal.cut(h,box.grow(2.),11.,Color("100d20e8"))
	Metal.cut(h,box,9.,Metal.BRASS)
	Metal.cut(h,box.grow(-2.),8.,base.darkened(.40))
	Metal.cut(h,box.grow(-4.),6.,base)
	h.draw_line(box.position+Vector2(11,1),Vector2(box.end.x-10,box.position.y+1),Metal.LIGHT,1.6,true)
	var tip=center+Vector2.DOWN*16
	h.draw_colored_polygon(PackedVector2Array([tip-Vector2(6,0),tip+Vector2.DOWN*6,tip+Vector2(6,0)]),rim)
	var p=Vector2(box.position.x+12,center.y)
	h.emblem(p,17.,Color("b61136") if lethal else gem)
	if lethal:
		skull(h,p)
	elif delta<0:
		var guard=p+Vector2(-4,4)
		var point=p+Vector2(10,-10)
		h.draw_line(guard,p+Vector2(-9,9),rim,3.6,true)
		h.draw_colored_polygon(PackedVector2Array([guard-Vector2(3,3),p+Vector2(4,-9),point,guard]),Color.WHITE)
		h.draw_colored_polygon(PackedVector2Array([guard,point,p+Vector2(9,-4),guard+Vector2(3,3)]),Color("a2d7ff"))
		h.draw_line(guard-Vector2(5,5),guard+Vector2(5,5),Metal.LIGHT,3.,true)
	elif delta>0:
		for d in [Vector2.RIGHT,Vector2.UP]:
			h.draw_line(p-d*9.,p+d*9.,Color("defff3"),5.,true)
	else:
		h.draw_colored_polygon(PackedVector2Array([p+Vector2(-8,-7),p+Vector2(8,-7),p+Vector2(6,4),p+Vector2(0,10),p+Vector2(-6,4)]),Color("d6f1ff"))
	h.mid(text,box.position.x+29,center.y+8,width-34,23,Color("fff4dd"),true)


func resources(h, u):
	var m = h.m
	var p = m.g.players[0]
	var cost = 0
	if m.g.side == 0 and m.wait <= 0:
		var i = m.chosen if m.handheld or m.chosen >= 0 else h.card_at(h.mouse)
		cost = m.g.hand_cost(0,i) if i >= 0 else (h.H.COST if m.casting == "skill" else 0)
		if cost > p.energy:
			cost = 0
	var ratio = ResourceArt.SCALE
	h.draw_set_transform(ResourceArt.METER*(1.-ratio),0.,Vector2.ONE*ratio)
	for side in [-1, 1]:
		ResourceArt.socket(h, side)
	var actions = m.g.action_cap(u)
	var radius = ResourceArt.meter_radius(p.cap,actions)
	ResourceArt.meter(h, 0, p.energy, p.cap, radius, cost)
	ResourceArt.meter(h, u.id, u.ap, actions, radius)
	h.draw_set_transform(ResourceArt.CENTER*(1.-ratio),0.,Vector2.ONE*ratio)
	art.globe(h)
	h.draw_set_transform(Vector2.ZERO)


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
	if (g.objective != null and g.objective.rule == "riddle") or not g.players[g.side].pile.is_empty():
		empty_turn = -1
		empty_at = -10.
		fatigue = 0
	elif empty_turn != g.turn:
		empty_turn = g.turn
		empty_at = m.tick + deal_time()
		fatigue = g.pending_fatigue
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
	if not realm_cue.is_empty():
		# The fatigue panel replaces the ribbon, so it carries the same cue.
		h.Metal.cut(h,Rect2(-156,-140,312,56),12,Color(h.GOLD,alpha))
		h.Metal.cut(h,Rect2(-154,-138,308,52),10,Color(h.INK,alpha))
		realm_line(h,-112.,age,alpha)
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
	var label = str(fatigue)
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
	if not realm_sounded and not realm_cue.is_empty() and m.g.winner<0 and age>=.22:
		realm_sounded=true
		if age<.86:
			m.realm_chime()
	for j in count + overflow.size():
		var t = age - delay(j)
		if t >= 0. and j > sounded:
			sounded = j
			if t < .18:
				m.sound.fx("deal", -3.)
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
			# Keep the draw arc to the left of the mode badge.
			var landing_x = h.CampaignView.MODE_BADGE.position.x-48.
			var end = Vector2(landing_x - (i - first) * 95, -86)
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
				var fade = 1. if m.g.hand_cost(0,i) <= m.g.players[0].energy else lerpf(1., .51, f)
				h.full_card(k, Rect2(-r.size * .5, r.size), true, fade, true, null, true)
				h.Enchant.in_hand(h,Rect2(-r.size*.5,r.size),i)
		h.transform_card()


# Burn the complete rendered face, including its border, name and insignia.
func draw_burn(h, k, own, age):
	var f = smoothstep(0., .58, age)
	var flip = smoothstep(.17, .50, age)
	# Keep the full card below the turn ribbon during an overflow draw.
	var target = banner_center(h) + Vector2.DOWN * (58. * BANNER_SCALE + h.cinder.FACE.size.y * .5 + 16.)
	var pos = (DECK if own else FOE).lerp(target, f)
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
	var age = (m.tick - started - banner_delay) / speed
	var own = m.g.side == 0
	if m.g.winner >= 0 or age < 0 or age >= (PLAYER_BANNER if own else OPPONENT_BANNER):
		return ""
	return m.g.action_label()


# This is a screen overlay. The camera can put the centre tile off screen.
static func banner_center(h):
	var view = h.get_viewport_rect()
	return view.position + view.size * Vector2(.5,.36)


func draw_banner(h):
	var m = h.m
	var title = banner_title(m)
	if title.is_empty() or (fatigue > 0 and empty_turn == m.g.turn):
		return
	var own = m.g.side == 0
	var color = h.BLUE if own else h.RED
	var ribbon = Color("164978") if own else Color("942939")
	var panel = Color("0c203e") if own else Color("491428")
	var duration = PLAYER_BANNER if own else OPPONENT_BANNER
	var age = (m.tick - started - banner_delay) / speed
	var enter = smoothstep(0., ENTER, age)
	var leave = smoothstep(duration - LEAVE, duration, age)
	var alpha = enter * (1. - leave)
	if alpha<.003:return
	var size = .59 + .41 * enter + .077 * sin(PI * enter) - .34 * leave
	if m.profile.reduced_motion:
		size = 1.
	h.draw_set_transform(banner_center(h), 0, Vector2.ONE * size * BANNER_SCALE)
	h.draw_texture_rect(
		h.shadow_map, Rect2(-485,-157,970,314),false,Color(Color("061129"),.83*alpha)
	)
	var edge = Color(h.GOLD, alpha)
	var bright = Color(h.CREAM, alpha)
	var spread = (smoothstep(.08,.48,age)*(1.-leave)) if m.animals else 0.
	var accent = Color(Realm.COLORS[m.g.terrain]) if not realm_cue.is_empty() else color
	if m.animals:
		for i in 16:
			var t = fposmod(i*.618+age*.43,1.)
			var d = Vector2.from_angle(i*2.4)
			var at = d*Vector2(220.+t*177.,61.+t*78.)
			h.jewel(at,1.8+3.1*t,Color(accent if i%2 else h.GOLD,sin(PI*t)*alpha))
	for side in [-1, 1]:
		if spread < .005: continue
		var wing = PackedVector2Array()
		for v in [
			Vector2(190, -33),
			Vector2(323, -33),
			Vector2(283, 0),
			Vector2(323, 33),
			Vector2(190, 33)
		]:
			wing.append(Vector2((190.+(v.x-190.)*spread) * side, v.y))
		h.draw_colored_polygon(wing, Color(ribbon, alpha))
		wing.append(wing[0])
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
	h.jewel(crest,12.,Color(accent,alpha))
	h.draw_line(Vector2(-186, -51), Vector2(186, -51), Color(color, .55 * alpha), 1.5)
	h.draw_line(Vector2(-186, 51), Vector2(186, 51), Color(color, .55 * alpha), 1.5)
	for side in [-1, 1]:
		var p = Vector2(168 * side, 0)
		h.draw_texture_rect(
			h.shadow_map, Rect2(p - Vector2.ONE * 68, Vector2.ONE * 136), false, Color(color, .6 * alpha)
		)
		for j in [1,2]:
			h.draw_arc(p,21.+j*5.,0.,TAU,36,Color(edge,.66*alpha),1.4,true)
		if realm_cue.is_empty():
			h.jewel(p,23.,edge)
			h.jewel(p,19.,Color(color,alpha))
			h.jewel(p,8.,bright)
		else:
			realm_glyph(h,p,age,alpha)
		var glide = smoothstep(.18,1.02,age) if m.animals else 1.
		h.jewel(Vector2(side*(184.-glide*151.),-51.),5.,bright)
	var font_size = 37 if m.g.round_number()<10 else 34
	var shift = 0 if realm_cue.is_empty() else -16
	h.mid(title,-132,16+shift,264,font_size,Color(Metal.INSET,alpha))
	h.mid(title,-132,13+shift,264,font_size,bright)
	if not realm_cue.is_empty():
		realm_line(h,28.,age,alpha)
	h.draw_set_transform(Vector2.ZERO)


func realm_line(h,y,age,alpha):
	var tint = Color(Realm.COLORS[h.m.g.terrain]).lightened(.36)
	var ink = Color(tint,alpha)
	h.mid(realm_cue,-100.,y+8.,200.,24,ink)
	for s in [-1,1]:
		var offset = smoothstep(.15,.64,age)*32. if h.m.animals else 32.
		h.draw_line(Vector2(s*64.,y),Vector2(s*(78.+offset),y),ink,1.6,true)
		h.jewel(Vector2(s*(84.+offset),y),4.,ink)
		if y<0.: realm_glyph(h,Vector2(128.*s,y),age,alpha)


# Local coordinates on the two seals of the existing ribbon. No extra tween,
# timer or game RNG: pause, speed and reduced motion use the banner clock.
func realm_glyph(h,p,age,alpha):
	var realm=h.m.g.terrain
	var t=age if h.m.animals else .75
	var wave=sin(t*6.)
	var c=Color(Realm.COLORS[realm],alpha)
	var light=Color(c.lightened(.62),alpha)
	var dark=Color(c.darkened(.53),alpha)
	h.draw_circle(p,23.,dark,true,-1.,true)
	match realm:
		Realm.GROVE:
			for s in [-1,0,1]:
				var base=p+Vector2(0,15)
				var tip=p+Vector2(s*(17.+wave),-17.+abs(s)*11.)
				var at=base.lerp(tip,.57)
				var leaf=base.direction_to(tip).orthogonal()*(6.+s*wave)
				h.draw_colored_polygon(PackedVector2Array([base,at-leaf,tip,at+leaf]),c)
				h.draw_line(base,tip,light,1.5,true)
		Realm.ICE:
			for i in 6:
				var dir=Vector2.from_angle(i*PI/3.+.12*wave)
				h.draw_line(p,p+dir*19.,light,2.7,true)
				for s in [-1,1]:
					h.draw_line(p+dir*9.,p+dir*14.+dir.orthogonal()*s*5.,c,2.,true)
		Realm.FIRE, Realm.SOUL:
			var ghost=realm==Realm.SOUL
			var origin=p+Vector2(0,2.4*wave if ghost else 3.)
			for s in [-1,0,1]:
				var at=origin+Vector2(8*s,5)
				var tip=at+Vector2(3.*sin(9*t+s),-22.+abs(s)*10.+wave)
				h.draw_colored_polygon(PackedVector2Array([at-Vector2(6,0),tip,at+Vector2(6,0)]),c)
				h.draw_circle(at,6.,c)
			h.draw_circle(origin+Vector2(0,4),5.+wave,light)
			if ghost:
				h.draw_arc(origin,17.,t*3.,t*3.+3.9,20,light,1.7,true)
		Realm.FLAG:
			var x=p+Vector2(-9,-14)
			h.draw_line(x,x+Vector2(0,30),light,3.,true)
			h.jewel(x,3.5,light)
			h.draw_colored_polygon(PackedVector2Array([x+Vector2(3,0),x+Vector2(25,6+4*wave),x+Vector2(3,15)]),c)
			h.jewel(x+Vector2(10,7),3.,light)
		Realm.RAIL:
			for i in 8:
				var d=Vector2.from_angle(i*PI/4.+t*1.7)
				h.draw_line(p+d*10.,p+d*18.,c,5.,true)
			h.draw_arc(p,11.,0.,TAU,24,light,4.,true)
			h.draw_circle(p,4.,c)
		Realm.DRUM:
			var r=12.+maxf(0.,wave)*2.
			h.draw_rect(Rect2(p-Vector2(r,7),Vector2(2*r,16)),c)
			for s in [-1,1]:
				h.draw_line(p+Vector2(-r,s*8.),p+Vector2(r,s*8.),light,3.,true)
				h.draw_line(p+Vector2(0,7),p+Vector2(s*r*.6,-7),dark,2.,true)
			h.draw_arc(p,17.+wave*3.,0.,TAU,28,Color(light,alpha*(.66+.32*wave)),1.7,true)
		Realm.MIRROR:
			for s in [-1,1]:
				var a=t*2.+s*PI*.5
				h.draw_arc(p,17.,a,a+2.6,20,light,2.5,true)
				h.jewel(p+Vector2.from_angle(a)*17.,3.,c)
			h.draw_circle(p,10.,light)
			h.draw_circle(p+Vector2(4.+wave,-3.),9.,dark)
