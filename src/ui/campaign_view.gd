extends RefCounted
## One mode strip, a page selector for fixed casts and the live cup bracket.
const Kit = preload("res://src/ui/command_theme.gd")
const C = preload("res://data/campaign.gd")
const Book = preload("res://data/chronicle.gd")
const Story = preload("res://src/ui/story_view.gd")
const ICONS = [33,45,4,79,38]


static func tabs(h):
	var m = h.m
	for i in C.MODES.size():
		var x = 74+293*i
		var on = m.strategy == i
		var id = "game"+str(i)
		var rect = Rect2(x,110,280,91)
		h.choice_frame(id,rect,on)
		h.source_art(ICONS[i],Rect2(x+7,117,83,77),1. if on else .72)
		h.wash(Rect2(x+52,117,39,77),Color("0c1b2c00"),Kit.CHOSEN if on else (Kit.HOVER if rect.has_point(h.mouse) else Kit.INSET))
		Kit.label(h,C.MODES[i],x+104,164,148,26,Kit.CREAM if on else Kit.SUB,false,on)
		if on:
			Kit.check_seal(h,Vector2(x+254,155),13.)
	if C.fixed(m.strategy):
		chapters(h)
		return true
	if m.strategy == C.FESTIVAL and not m.profile.festival.is_empty():
		bracket(h)
		return true
	var note = "击败对方英雄" if m.strategy==C.DUEL else "先夺 4 枚旗印，或击败对方英雄"
	if m.strategy==C.DUEL and m.profile.guide_enabled:
		note = "英雄和牌组已备好，可直接出战"
	if m.strategy == C.FESTIVAL:
		note = "连胜三场夺冠，每场保留剩余生命"
	Kit.label(h,note,222,65,357,19,Kit.SUB,false)
	return false


static func chapters(h):
	var m = h.m
	var story = m.strategy == C.STORY
	var pages = C.chapters(m.strategy)
	var i = m.journey.selected(m.strategy)
	var mask = m.journey.clear_mask(m)
	var page = pages[i]
	Kit.panel(h,Rect2(74,242,537,620),Kit.LINE)
	Kit.label(h,"选择章节" if story else "选择残局",105,298,285,27,h.GOLD,false,true)
	var count = 0
	for j in pages.size():
		var done = (mask & (1 << j)) != 0
		count += int(done)
		var r = Rect2(100,322+j*64,484,54)
		var pos = r.position
		h.choice_frame("episode_"+str(j),r,i==j)
		h.mid("%02d" % (j+1),pos.x+4,pos.y+34,56,18,h.GOLD)
		h.source_art(pages[j].card,Rect2(pos.x+65,pos.y+5,50,44),1.)
		Kit.label(h,pages[j].title,pos.x+133,pos.y+36,269,22,h.CREAM,false,i==j)
		if done:
			Kit.check_seal(h,pos+Vector2(445,27),12.)
	Kit.label(h,"已通过  %d / %d" % [count,pages.size()],399,296,182,21,Kit.TEAL,true)
	var r = Rect2(636,242,890,620)
	Kit.panel(h,r)
	var art = Rect2(645,251,872,297)
	if story:
		Story.picture(h,page.art,art)
	else:
		h.source_art(page.card,art,1.)
	h.wash(Rect2(645,327,872,223),Color("07142700"),Color("081629"),true)
	h.txt(page.get("date","制牌师的习题  /  第 %d 题" % (i+1)),681,447,21,h.GOLD)
	Kit.label(h,page.title,680,513,498,43,h.CREAM,false,true)
	for seat in 2:
		var race = page.cast[seat]
		var x = 1224+148*seat
		h.art(200+race,Rect2(x,466,58,58))
		h.draw_rect(Rect2(x,466,58,58),h.BLUE if seat==0 else h.RED,false,2.)
		Kit.label(h,"我方" if seat==0 else "对方",x+68,484,74,17,h.BLUE if seat==0 else h.RED)
		Kit.label(h,h.H.ALL[race].name,x+68,519,78,21,h.CREAM)
	h.paragraph(page.brief,680,589,792,24,h.CREAM,3)
	h.Metal.trim_line(h,661,681,799,h.EDGE)
	var label = page.get("goal","用现有手牌和棋子，在本次行动结束前击败对方英雄")
	Kit.label(h,label,681,707,794,25,h.GOLD,false,true)
	h.txt(m.Game.THEMES[page.realm]+"   ·   "+(h.D.DECKS[page.decks[0]].name if story else "固定手牌"),682,748,20,h.MUTED)
	Kit.button(h,"page_background",Rect2(679,774,244,65),"读相关故事",Kit.Role.NORMAL,false,true,22)
	Kit.button(h,"begin",Rect2(1116,770,367,72),"重演此战" if story else "解开残局",Kit.Role.PRIMARY,false,true,26)


static func stage_label(tour):
	return "%s  ·  第 %d / %d 战" % [C.ROUNDS[tour.round],tour.round+1,C.FINALS]


static func bracket(h):
	var m = h.m
	var t = m.profile.festival
	var choosing = t.choice < 0
	var choice = m.journey.route if choosing else t.choice
	var hero = h.H.ALL[t.race]
	Kit.panel(h,Rect2(75,246,1451,612))
	h.hero_portrait({"race":t.race},Rect2(108,279,402,542))
	h.wash(Rect2(108,567,402,254),Color("06122000"),Color("061220"),true)
	Kit.label(h,hero.name+"   ·   "+hero.role,135,742,357,28,h.CREAM,false,true)
	Kit.label(h,"当前生命 %d    ·    已胜 %d 场" % [t.hp,t.round],135,793,347,22,h.GOLD)
	Kit.label(h,"方境 %d 年大典" % m.profile.year,573,319,478,35,h.GOLD,false,true)
	Kit.label(h,stage_label(t),1063,315,396,24,Kit.TEAL,true,true)
	var prompt = "选择对手和补给。出发后，本场选择就会锁定。" if choosing else "参赛牌组和对手已锁定。继续大典将从本场开局打起。"
	Kit.label(h,prompt,575,376,897,23,Kit.SUB)
	for route in ([0,1] if choosing else [choice]):
		var race = m.journey.next_foe(t,route)
		var arena = m.journey.venue(m,route)
		var y = 422+route*139 if choosing else 456
		var row = Rect2(573,y,888,119)
		if choosing:
			h.choice_frame("tour_path_"+str(route),row,choice==route)
			if choice == route:
				Kit.check_seal(h,Vector2(row.end.x-35,row.get_center().y))
		else:
			Kit.field(h,row,false,false)
		h.art(200+race,Rect2(585,y+10,99,99))
		h.txt(h.H.ALL[race].name+"  ·  "+m.Game.THEMES[arena],711,y+47,27,h.CREAM)
		h.txt(h.D.DECKS[h.D.ROUTES[race][t.round]].name,712,y+89,21,h.MUTED)
		var hp = m.journey.health(t,route)
		var gain = hp-t.hp
		var prize = ("休整" if route==0 else "披甲")+"    恢复 %d 点生命" % gain
		if gain==0:
			prize = "生命已满" if route==0 else "披甲   ·   生命已满"
		Kit.label(h,prize if t.round else "揭幕战",1093,y+47,294,22,h.GOLD)
		var armor = "    护甲 4" if route==1 else ""
		Kit.label(h,"入场生命  %d" % hp + armor,1093,y+89,295,21,h.CREAM)
	if not choosing:
		Kit.label(h,"连胜三场夺冠，战败则本届结束。",575,655,856,22,Kit.SUB)
	h.Metal.trim_line(h,713,575,883,Kit.LINE)
	Kit.button(h,"withdraw",Rect2(575,746,198,71),"退出本届",Kit.Role.DANGER_ACTION,false,true,22)
	Kit.button(h,"deck_list",Rect2(798,746,230,71),"本届牌组",Kit.Role.NORMAL,false,true,22)
	Kit.button(h,"begin",Rect2(1108,740,353,80),"确认出发" if choosing else "继续大典",Kit.Role.PRIMARY,false,true,27)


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
