extends RefCounted
## Five slots rotate around the active mode. The other columns follow its format.
const Kit = preload("res://src/ui/command_theme.gd")
const C = preload("res://data/campaign.gd")
const Book = preload("res://data/chronicle.gd")
const Story = preload("res://src/ui/story_view.gd")
const ICONS = [33,45,4,79,38,6]
const ORDER = [C.TUTORIAL,C.DUEL,C.FLAGS,C.STORY,C.PUZZLE,C.FESTIVAL]
const MODES_RECT = Rect2(56,166,347,588)
const HERO_RECT = Rect2(510,224,410,410)
const DECKS_RECT = Rect2(1025,169,520,489)
const ROWS = 5


static func heading(h,label,x,width):
	Kit.label(h,label,x,139,width,25,Kit.GOLD,true,true)
	var gap = 17+label.length()*13
	for side in [-1,1]:
		var center = x+width*.5
		h.draw_line(Vector2(center+side*(gap+4),131),Vector2(center+side*(width*.5-9),131),Kit.LINE,1.)
		h.jewel(Vector2(center+side*gap,131),4,Kit.BRASS)


static func custom_loadout(m):
	return not C.fixed(m.strategy) and not (m.strategy == C.FESTIVAL and not m.profile.festival.is_empty())


static func mode_wheel(h):
	var origin = MODES_RECT.get_center()
	var focus = ORDER.find(h.m.strategy)
	var offset = h.mode_offset()
	var half = ORDER.size()*.5
	for i in ORDER.size():
		var slot = wrapf(i-focus+offset,-half,half)
		var distance = absf(slot)
		if distance >= 2.5:
			continue
		var emphasis = 1. - smoothstep(0.,1.,distance)
		var outer = smoothstep(1.,2.,distance)
		var size = Vector2(310,86) + Vector2(38,26)*emphasis - Vector2(34,12)*outer
		var y = minf(distance,1.)*115. + clampf(distance-1.,0.,1.)*96.
		# Fold the leaving row into the edge of the wheel, clear of the arrows.
		var exit = smoothstep(2.,2.5,distance)
		y = signf(slot)*(y+20.*exit)
		size.y -= 32.*exit
		var center = (origin + Vector2.DOWN*y).round()
		var rect = Rect2(center-size*.5,size)
		var mode = ORDER[i]
		var on = focus == i
		var hot = rect.has_point(h.mouse)
		h.choice_frame("game"+str(mode),rect,on)
		var art = Rect2(rect.position+Vector2(8,7),Vector2(size.y+14,size.y-14))
		h.source_art(ICONS[mode],art,1. if on else .74-outer*.18)
		var fade = Rect2(art.position+Vector2.RIGHT*art.size.x*.45,art.size*Vector2(.55,1))
		h.wash(fade,Color("0c1b2c00"),Kit.CHOSEN if on else (Kit.HOVER if hot else Kit.INSET))
		var font_size = roundi(24+5*emphasis-3*outer)
		var ink = Kit.TEAL if on else (Kit.SUB if outer>.5 and not hot else Kit.CREAM)
		Kit.label(h,C.MODES[mode],art.end.x+5,center.y+roundi(font_size*.36),145,font_size,ink,true,on)
		if on:
			Kit.check_seal(h,Vector2(rect.end.x-31,center.y),14.)
	for side in [-1,1]:
		var p = origin+Vector2.DOWN*side*274
		var hit = Rect2(p-Vector2(62,20),Vector2(124,40))
		h.buttons["mode_up" if side<0 else "mode_down"] = hit
		var tip = Vector2.UP*side*4
		h.draw_polyline(PackedVector2Array([p+tip+Vector2.LEFT*10,p-tip,p+tip+Vector2.RIGHT*10]),Kit.GOLD if hit.has_point(h.mouse) else Kit.SUB,3.,true)


static func tabs(h):
	var m = h.m
	heading(h,"模式",56,347)
	mode_wheel(h)
	if C.fixed(m.strategy):
		chapters(h)
	elif not custom_loadout(m):
		bracket(h)
	else:
		return false
	return true


static func chapters(h):
	var m = h.m
	var story = m.strategy == C.STORY
	var pages = C.chapters(m.strategy)
	var i = m.journey.selected(m.strategy)
	var mask = m.journey.clear_mask(m)
	var page = pages[i]
	heading(h,"章节" if story else "残局",438,407)
	heading(h,"战役" if story else "题面",879,665)
	var count = 0
	for j in pages.size():
		var done = (mask & (1 << j)) != 0
		count += int(done)
		var r = Rect2(438,171+j*73,407,64)
		var pos = r.position
		h.choice_frame("episode_"+str(j),r,i==j)
		h.mid("%02d" % (j+1),pos.x+3,pos.y+39,49,18,h.GOLD)
		h.source_art(pages[j].card,Rect2(pos.x+52,pos.y+6,58,52),1.)
		Kit.label(h,pages[j].title,pos.x+126,pos.y+40,232,21,h.CREAM,false,i==j)
		if done:
			Kit.check_seal(h,pos+Vector2(378,32),12.)
	Kit.label(h,"已通过  %d / %d" % [count,pages.size()],438,823,407,21,Kit.TEAL,true)
	Kit.panel(h,Rect2(879,171,665,581))
	var art = Rect2(888,180,647,245)
	if story:
		Story.picture(h,page.art,art)
	else:
		h.source_art(page.card,art,1.)
	h.wash(Rect2(888,241,647,184),Color("07142700"),Color("081629"),true)
	h.txt(page.get("date","制牌师的习题  /  第 %d 题" % (i+1)),912,351,20,h.GOLD)
	Kit.label(h,page.title,912,404,588,36,h.CREAM,false,true)
	for seat in 2:
		var race = page.cast[seat]
		var x = 914+290*seat
		h.art(200+race,Rect2(x,444,58,58))
		h.draw_rect(Rect2(x,444,58,58),h.BLUE if seat==0 else h.RED,false,2.)
		Kit.label(h,("我方  " if seat==0 else "对方  ")+h.H.ALL[race].name,x+74,481,202,21,h.BLUE if seat==0 else h.RED)
	h.paragraph(page.brief,913,546,592,21,h.CREAM,3)
	h.Metal.trim_line(h,626,914,592,h.EDGE)
	var label = page.get("goal","用现有手牌和棋子，在本次行动结束前击败对方英雄")
	Kit.label(h,label,913,674,595,22,h.GOLD,false,true)
	h.txt(m.Game.THEMES[page.realm]+"   ·   "+(h.D.DECKS[page.decks[0]].name if story else "固定手牌"),913,720,20,h.MUTED)
	Kit.button(h,"page_background",Rect2(879,787,263,70),"读相关故事",Kit.Role.NORMAL,false,true,22)
	Kit.button(h,"begin",Rect2(1166,782,378,78),"重演此战" if story else "解开残局",Kit.Role.PRIMARY,false,true,26)


static func stage_label(tour):
	return "%s  ·  第 %d / %d 战" % [C.ROUNDS[tour.round],tour.round+1,C.FINALS]


static func bracket(h):
	var m = h.m
	var t = m.profile.festival
	var choosing = t.choice < 0
	var choice = m.journey.route if choosing else t.choice
	var hero = h.H.ALL[t.race]
	heading(h,"参赛英雄",440,415)
	heading(h,"路线" if choosing else "本场对手",886,658)
	Kit.panel(h,Rect2(440,171,415,581))
	h.hero_portrait({"race":t.race},Rect2(450,181,395,561))
	h.wash(Rect2(450,514,395,228),Color("06122000"),Color("061220"),true)
	Kit.label(h,hero.name+"   ·   "+hero.role,468,661,360,27,h.CREAM,true,true)
	Kit.label(h,"当前生命 %d    ·    已胜 %d 场" % [t.hp,t.round],468,711,360,22,h.GOLD,true)
	Kit.panel(h,Rect2(886,171,658,581))
	Kit.label(h,"方境 %d 年大典" % m.profile.year,913,240,300,30,h.GOLD,false,true)
	Kit.label(h,stage_label(t),1210,239,300,23,Kit.TEAL,true,true)
	h.Metal.trim_line(h,277,913,605,Kit.LINE)
	for route in ([0,1] if choosing else [choice]):
		var race = m.journey.next_foe(t,route)
		var arena = m.journey.venue(m,route)
		var y = 313+route*210 if choosing else 408
		var row = Rect2(912,y,606,181)
		if choosing:
			h.choice_frame("tour_path_"+str(route),row,choice==route)
			if choice == route:
				Kit.check_seal(h,Vector2(row.end.x-33,y+34))
		else:
			Kit.field(h,row,false,false)
		h.art(200+race,Rect2(929,y+22,136,136))
		h.txt(h.H.ALL[race].name+"  ·  "+m.Game.THEMES[arena],1090,y+47,25,h.CREAM)
		h.txt(h.D.DECKS[h.D.ROUTES[race][t.round]].name,1090,y+82,21,h.MUTED)
		var hp = m.journey.health(t,route)
		var gain = hp-t.hp
		var prize = ("休整" if route==0 else "披甲")+"    恢复 %d 点生命" % gain
		if gain==0:
			prize = "生命已满" if route==0 else "披甲   ·   生命已满"
		Kit.label(h,prize if t.round else "揭幕战",1090,y+120,390,21,h.GOLD)
		var armor = "    护甲 4" if route==1 else ""
		Kit.label(h,"入场生命  %d" % hp + armor,1090,y+152,390,20,h.CREAM)
	Kit.button(h,"withdraw",Rect2(56,788,233,70),"退出本届",Kit.Role.DANGER_ACTION,false,true,22)
	Kit.button(h,"deck_list",Rect2(440,788,415,70),"本届牌组",Kit.Role.NORMAL,false,true,22)
	Kit.button(h,"begin",Rect2(1118,783,426,80),"确认出发" if choosing else "继续大典",Kit.Role.PRIMARY,false,true,27)


# Show the same objective nouns as the chapter selector. The small banner
# describes the next input, while the result screen reports what happened.
static func goal_label(g):
	var o = g.objective
	var label = o.label(g)
	match o.rule:
		"muster": label = "抵达鼓印  %d / %d" % [o.SIGNALS.size()-o.marks.size(),o.SIGNALS.size()]
		"escort": label = "护送粮车到路标"
		"gale": label = "偶数轮起风  ·  左侧筑墙"
		"return": label = "夜纱取麦壳" if 41 in o.marks else "夜纱回渡口"
	if o.limit > 0 and o.rule != "guard":
		label += "   ·   限 %d 轮" % o.limit
	return label


static func target(h):
	var m = h.m
	var g = h.g
	if g.objective == null or g.winner >= 0:
		return 21
	var label = goal_label(g)
	var r = Rect2(22,18,334,56)
	h.Metal.cut(h,r,11,h.GOLD if r.has_point(h.mouse) else h.EDGE)
	h.Metal.cut(h,r.grow(-2),10,Color("122437f0"))
	h.jewel(Vector2(42,46),7,h.GOLD)
	h.mid(label,52,53,278,18 if label.length()>15 else 20,h.CREAM)
	h.txt("›",333,55,24,h.GOLD)
	h.buttons.objective = r
	return 85


static func ground(h):
	var g = h.g
	if g.objective == null or g.winner >= 0:
		return
	var m = h.m
	var o = g.objective
	for z in o.markers(g):
		var p = m.board_c[z]
		var radius = m.tile.x*.31
		var shade = Color("ffda64")
		var pulse = .9+.1*sin(4.*m.tick) if m.animals else 1.
		var ring = PackedVector2Array()
		for i in 33:
			ring.append(p+Vector2.from_angle(TAU*i/32.)*Vector2(radius,m.tile.y*.30)*pulse)
		h.draw_polyline(ring,Color("3a2309ad"),6.,true)
		h.draw_polyline(ring,shade,2.8,true)
		if z in g.units and not g.hidden_at(z,0): continue
		if not m.can_inspect() or (z in m.rim.covenant.objectives and m.rim.covenant.objectives[z].visible): continue
		if o.rule == "flags":
			h.draw_line(p+Vector2(-7,10),p+Vector2(-7,-15),shade,3.)
			h.draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-15),p+Vector2(13,-9),p+Vector2(-7,-3)]),shade)
		elif o.rule == "return" and z==41:
			h.draw_line(p+Vector2.DOWN*14,p+Vector2.UP*10,shade,2.)
			for i in 3:
				for s in [-1,1]:
					h.draw_line(p+Vector2(0,i*6-6),p+Vector2(s*6,i*6-12),shade,3.5,true)
		else:
			h.jewel(p,10,shade)
