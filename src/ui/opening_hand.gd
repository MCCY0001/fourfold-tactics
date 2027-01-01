extends RefCounted
## A single roll and a single redraw. The rules own the cards and dice.
enum { LOTS, SELECT, RETURN }
const BRAKE = 1.39
const REVEAL = 1.63
const LOT_TIME = 2.48
const NOTCH = TAU / 12.
const ROTATION = TAU * 1.75
const CARD = Vector2(234., 312.)
const ACCEPT = Rect2(628, 743, 344, 81)
var active = false
var phase = LOTS
var elapsed = 0.
var marked = []
var original = []
var impressions=[]
var sounded = -1


func begin(m):
	m.hud.rules.ready([], m.tick)
	active = true
	phase = LOTS
	elapsed = 0.
	marked.clear()
	original = m.g.players[0].hand.duplicate()
	impressions=m.g.players[0].get("tags",[]).duplicate()
	sounded = -1
	m.clear_focus()
	m.hud.buttons.clear()
	m.sound.fx("rush", -7.)


# The reveal reads the existing draw. It never rolls again or snaps to
# a different angle. A small overshoot settles with zero terminal speed.
func offset_at(t):
	if t < BRAKE:
		return (ROTATION+.069)*pow(1.-t/BRAKE,2.)-.069
	return -.069*(1.-smoothstep(BRAKE,REVEAL,t))


func angle_at(first,t):
	return (first+1)*PI + offset_at(t)


func select_cards(m):
	m.touch.reset()
	phase = SELECT
	elapsed = 0.
	sounded = -1
	m.sound.fx("card", -3.)


func advance(m, dt):
	var previous = elapsed
	elapsed += dt * (1.32 if m.haste and phase != LOTS else 1.)
	match phase:
		LOTS:
			var notch = ceili(offset_at(elapsed)/NOTCH)
			if notch < ceili(offset_at(previous)/NOTCH):
				# Coalesce crossed teeth on slow frames, never queue late clicks.
				m.sound.fx("tap",-10.,1.05+.31*minf(1.,float(notch)/21.))
			if sounded < 0 and elapsed >= REVEAL:
				m.sound.fx("clasp", -3.)
				sounded = 0
			if elapsed >= LOT_TIME:
				select_cards(m)
		SELECT:
			var arrived = mini(original.size() - 1, int(elapsed / .115))
			if arrived > sounded:
				m.sound.fx("deal", -6., 1. + .04 * arrived)
				sounded = arrived
		RETURN:
			var delay = hold_time()
			if elapsed >= delay + .66 + .09 * (m.g.players[0].hand.size() - 1):
				active = false
				m.hud.buttons.clear()
				m.touch.reset()
				m.clear_focus()
				m.guide.last_pointer = m.hud.mouse
				m.feedback.start_turn(m, m.g.players[m.g.side].hand.size())
				m.wait = (m.feedback.PLAYER_BANNER if m.g.side == 0 else m.feedback.OPPONENT_BANNER) * m.feedback.speed
				m.change_time = m.tick
				m.mark_key = []


func hold_time():
	return .08 if marked.is_empty() else 1.37


func center(i):
	# Reserve a gutter for notes outside the entire row, including four-card deals.
	return Vector2(800. + (i - (original.size() - 1) * .5) * 288., 384.)


func rect(i):
	return Rect2(center(i) - CARD * .5, CARD).grow_individual(12., 12., 12., 125.)


func card_at(pos):
	if phase == SELECT and elapsed >= .49:
		for i in original.size():
			if rect(i).has_point(pos):
				return i
	return -1


func input(m, event):
	var key = 0
	var p = Vector2(-1, -1)
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.keycode
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		p = event.position
	elif event is InputEventScreenTouch and event.index == 0 and event.pressed:
		p = event.position
	else:
		return
	if phase != SELECT or elapsed < .49:
		return
	for i in original.size():
		if rect(i).has_point(p) or key == KEY_1 + i:
			if m.guide.course != null and i != m.guide.course.SWAP:
				m.sound.fx("refuse")
				return
			if i in marked:
				marked.erase(i)
			elif marked.size()<m.g.players[0].pile.size():
				marked.append(i)
			m.sound.fx("tap")
			return
	if ACCEPT.has_point(p) or key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if m.journey.open_hand(m,marked):
			phase = RETURN
			elapsed = 0.
			m.sound.fx("deal" if marked.is_empty() else "card")


static func crystal(h, p, r):
	var edges = h.Energy.GEM
	var colors = ["ffffcb","ffbe31","ef6e06","ffab12","fff09a","ffda53","ed831a","fff3a4"]
	h.draw_texture_rect(h.shadow_map, Rect2(p - Vector2.ONE * r * 2., Vector2.ONE * 4. * r), false, Color("ffbb3677"))
	for j in edges.size():
		var a = p + edges[j] * r
		var b = p + edges[(j+1)%edges.size()] * r
		h.draw_colored_polygon(PackedVector2Array([a,b,p + Vector2(-.15,-.17) * r]), Color(colors[j]))
		h.draw_line(a, b, Color("fff1ad"), r * .048, true)
	h.jewel(p + Vector2(-.16,-.23) * r, .23 * r, Color.WHITE)


func draw_lots(h):
	var first = h.g.first_side
	var c = Vector2(800, 414)
	var reveal = smoothstep(BRAKE, REVEAL, elapsed)
	var tint = h.BLUE if first == 0 else h.RED
	var accent = h.GOLD.lerp(tint, reveal)
	h.draw_rect(Rect2(0,0,1600,900), Color("050f20d9"))
	h.mid("决定先后手", 0, 137, 1600, 43, h.CREAM)
	h.Metal.trim_line(h, 172, 510, 580, h.GOLD)
	for side in 2:
		var p = Vector2(358 + 884 * side, 414)
		var hero = h.g.heroes[side]
		var r = Rect2(p - Vector2.ONE * 102, Vector2.ONE * 204)
		var ink = h.BLUE if side == 0 else h.RED
		var won = first == side and reveal > .9
		if won:
			h.draw_texture_rect(h.shadow_map,r.grow(130),false,Color(ink,.84))
		h.box(r.grow(11), h.INK, h.GOLD if won else h.EDGE)
		h.art(200 + hero.race, r)
		h.draw_rect(r, ink, false, 2.)
		h.mid(h.H.ALL[hero.race].name, p.x - 150, 579, 300, 30, ink)
		if won:
			h.mid("先 手", p.x - 150, 284, 300, 30, h.GOLD)
	h.draw_texture_rect(h.shadow_map,Rect2(c-Vector2(320,320),Vector2(640,640)),false,Color(accent,.65))
	h.Metal.seal(h, c, 131, Color("13223a"))
	for rad in [155., 171.]:
		h.draw_arc(c, rad, 0., TAU, 120, Color(accent,.68), 2., true)
	var angle = angle_at(first,elapsed)
	for i in 48:
		var dir = Vector2.from_angle(i * TAU / 48.)
		var major = i%4==0
		var light = maxf(0.,1.-absf(angle_difference(angle,i*TAU/48.))/.24)
		h.draw_line(c + dir * 156., c + dir * (173 if major else 162), h.GOLD.lerp(Color.WHITE,light), 3. if major else 1.5)
		if major:
			h.draw_circle(c+dir*180.,2.7+light*3.,h.GOLD.lerp(Color.WHITE,light))
	var arrow = Vector2.from_angle(angle)
	var perp = arrow.orthogonal()
	for side in [1, -1]:
		var point = c + arrow * (216. if side == 1 else -112.)
		for edge in [-1,1]:
			h.draw_colored_polygon(PackedVector2Array([point,c + perp * edge * 39.,c]),
				accent if edge == 1 else accent.darkened(.42))
	h.Metal.seal(h,c,53.,h.INK)
	crystal(h,c,31.)
	if elapsed >= REVEAL:
		h.mid("你是先手" if first == 0 else "你是后手",0,718,1600,46,accent)


func draw(h):
	if phase == LOTS:
		draw_lots(h)
		return
	var second = h.g.first_side == 1
	var leaving = phase == RETURN
	var fade = 1. - smoothstep(hold_time(), hold_time() + .62, elapsed) if leaving else 1.
	h.draw_rect(Rect2(0,0,1600,900), Color(Color("061022"), .86 * fade))
	if fade > 0.:
		var label = "后手" if second else "先手"
		h.mid(label,0,138,1600,44,Color(h.GOLD,fade))
		for s in [-1,1]:
			var a = Vector2(800 + 98*s,122)
			h.draw_line(a, a + Vector2.RIGHT * 228 * s, Color(h.EDGE,fade), 2.)
			h.jewel(a,8.,Color(h.GOLD,fade))
	if leaving and second:
		# The crystal arrives last. It never participates in the mulligan.
		var t = smoothstep(hold_time() + .13, hold_time() + 1.01, elapsed)
		if h.m.profile.reduced_motion:
			t = 1. if t > .5 else 0.
		if t > .002:
			var dest = h.card_rect(original.size())
			var p = Vector2(800,410).lerp(dest.get_center(), t) + Vector2(149,-124) * sin(t*PI)
			h.transform_card(p,-.17*sin(t*PI),Vector2.ONE * minf(1.,t*5.) * (1.+.42*sin(t*PI)))
			h.full_card(h.D.CRYSTAL,Rect2(-dest.size*.5,dest.size),true)
			h.transform_card()
	if not leaving:
		var course = h.m.guide.course
		var label = "全部保留" if marked.is_empty() else "确认换 %d 张"%marked.size()
		if course != null:
			label = "确认换牌"
			h.mid("首轮只有 1 点能量。留下扈从和弓手，点选 6 费的「王都总动员」。" if marked.is_empty() else "点「确认换牌」，把高费牌换回牌库。",100,191,1400,24,h.GOLD)
		h.ThemeKit.button(h,"opening_confirm",ACCEPT,label,h.ThemeKit.Role.PRIMARY,false,elapsed>=.49 and (course==null or not marked.is_empty()),30)
	for i in original.size():
		var p = center(i)
		var k = original[i]
		var tag=impressions[i] if i<impressions.size() else {}
		var swap = i in marked
		var size = Vector2.ONE
		var spin = 0.
		if not leaving:
			var arrival = smoothstep(.115*i, .115*i + .38, elapsed)
			if h.m.profile.reduced_motion:
				arrival = 1.
			p.y += 96. * (1. - arrival)
			size = Vector2(maxf(.02,arrival), .82 + .18 * arrival)
			var hot = rect(i).has_point(h.mouse) and not h.m.handheld
			if hot and not h.m.profile.reduced_motion:
				p.y -= 9.
			if hot or swap:
				h.draw_texture_rect(h.shadow_map,Rect2(p - CARD*.5,CARD).grow(63.),false,h.RED if swap else h.BLUE)
		else:
			if swap:
				var flip = smoothstep(i*.094,i*.094+.53,elapsed)
				if not h.m.profile.reduced_motion:
					size.x = maxf(.02, absf(1.-2.*flip))
					p.y -= sin(PI*flip)*38.
				if flip >= .5:
					k = h.g.players[0].hand[i]
					if i<impressions.size():tag=h.g.players[0].tags[i]
			var t = smoothstep(hold_time()+.09*i,hold_time()+.09*i+.66,elapsed)
			var dest = h.card_rect(i)
			if h.m.profile.reduced_motion:
				t = 1. if t>.5 else 0.
			p = p.lerp(dest.get_center(), t)
			size = size.lerp(dest.size/CARD, t)
			spin = sin(PI*t)*.12
		h.transform_card(p,spin,size)
		h.full_card(k, Rect2(-CARD*.5,CARD),true,1.,true)
		h.Enchant.face_tag(h,Rect2(-CARD*.5,CARD),tag)
		h.transform_card()
		if not leaving and swap:
			var r = Rect2(p - CARD*.5,CARD)
			h.draw_rect(r,Color("2a04078f"))
			h.draw_rect(r.grow(3),h.RED,false,3.)
			for s in [-1,1]:
				var edge = Vector2(s,1)*34.
				h.draw_line(p-edge,p+edge,h.RED,10.,true)
			h.ThemeKit.badge(h,Rect2(p+Vector2(-79,50),Vector2(158,48)),"换掉",h.ThemeKit.DANGER,22)
		if not leaving and elapsed >= .115*i:
			var face = Rect2(center(i)-CARD*.5,CARD)
			var label=h.D.type_line(k)
			if not h.g.festival.is_empty():
				var item=h.g.players[0].tags[i]
				if item.get("mod",0)>=3:label=h.g.Festival.F.title(item)
			h.mid(label,face.position.x,582,CARD.x,19,h.GOLD)
			var text = h.D.mechanic(k)
			if tag.get("mod",0)>0:text=h.g.Festival.F.extra(tag)+"。"+text
			var caption = h.rules.caption_rect(text,face,58.,125.,19)
			h.rules.draw(h,text,caption,19,false,true)
	if h.m.guide.course != null and not leaving and elapsed>=.49:
		var focus = Rect2(center(h.m.guide.course.SWAP)-CARD*.5,CARD) if marked.is_empty() else ACCEPT
		h.ThemeKit.edge(h,focus.grow(6),h.GOLD,20.,4.)
	var hovered = card_at(h.mouse) if h.inspecting_slot() else -1
	if h.rules.ready(["opening", hovered] if hovered >= 0 else [], h.m.tick):
		var row = Rect2(center(0) - Vector2(138, 156), Vector2(276 + 288 * (original.size() - 1), 493))
		h.rules.notes(h, original[hovered], row, center(hovered).x < 800.)



static func crystal_face(h, rect0, fade):
	var p = rect0.get_center() - Vector2(0,rect0.size.y*.087)
	var w = minf(rect0.size.x,rect0.size.y)
	var clock = h.m.tick if h.m.animals else 0.
	h.draw_rect(rect0,Color("171439"))
	h.draw_texture_rect(h.shadow_map,rect0,false,Color("a24123"))
	for i in 32:
		var d = Vector2.from_angle(i*TAU/32.+.14*clock)
		var v = d.orthogonal()*w*.019
		var q = p+d*w*(.37+.066*sin(i*4.+clock*2.))
		h.draw_colored_polygon(PackedVector2Array([p,q+v,q-v]), Color(h.GOLD,.33 if i%2 else .6))
		if i%2==0:
			h.jewel(q,.017*w,h.CREAM)
	for n in [.26,.31,.34]:
		h.draw_arc(p,w*n,0.,TAU,64,h.GOLD,w*.008,true)
	crystal(h,p,w*.268)
	h.draw_rect(rect0,Color(h.INK,1.-fade))
