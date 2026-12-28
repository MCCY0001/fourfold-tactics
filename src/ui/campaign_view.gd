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
	h.box(Rect2(74,242,537,620),Color("0b192df5"),h.EDGE)
	h.txt("战 纪  ·  旧事重演" if story else "手 录  ·  名局残篇",105,298,27,h.GOLD,-1,false,true)
	var count = 0
	for j in pages.size():
		var done = (mask & (1 << j)) != 0
		count += int(done)
		var r = Rect2(100,322+j*64,484,54)
		var pos = r.position
		h.choice_frame("episode_"+str(j),r,i==j)
		h.mid("%02d" % (j+1),pos.x+4,pos.y+34,56,18,h.GOLD)
		h.source_art(pages[j].card,Rect2(pos.x+65,pos.y+5,50,44),1.)
		h.txt(pages[j].title,pos.x+136,pos.y+36,23,h.CREAM)
		if done:
			h.mid("已过",pos.x+406,pos.y+34,65,17,h.Metal.TEAL)
	h.mid("%d / %d" % [count,pages.size()],464,296,106,23,h.Metal.TEAL)
	var r = Rect2(636,242,890,620)
	h.box(r,Color("0b192dfa"),h.EDGE)
	var art = Rect2(645,251,872,297)
	if story:
		Story.picture(h,page.art,art)
	else:
		h.source_art(page.card,art,1.)
	h.wash(Rect2(645,327,872,223),Color("07142700"),Color("081629"),true)
	h.txt(page.get("date","制牌师的习题  /  第 %d 题" % (i+1)),681,447,21,h.GOLD)
	h.txt(page.title,680,513,43,h.CREAM,-1,false,true)
	for seat in 2:
		var race = page.cast[seat]
		var x = 1224+148*seat
		h.art(200+race,Rect2(x,466,58,58))
		h.draw_rect(Rect2(x,466,58,58),h.BLUE if seat==0 else h.RED,false,2.)
		h.txt(h.H.ALL[race].name,x+68,505,21,h.CREAM)
	h.paragraph(page.brief,680,589,792,24,h.CREAM,3)
	h.Metal.trim_line(h,661,681,799,h.EDGE)
	var label = page.get("goal","用现有手牌与棋子，在本次行动内击败对方英雄")
	h.txt(label,681,707,25,h.GOLD)
	h.txt(m.Game.THEMES[page.realm]+"   ·   "+(h.D.DECKS[page.decks[0]].name if story else "固定手牌"),682,748,20,h.MUTED)
	h.btn("page_background",Rect2(679,774,244,65),"读相关故事",false,true,22)
	h.buttons.begin = Rect2(1116,770,367,72)
	h.menu_action(h.buttons.begin,"重演此战" if story else "解开残局",h.buttons.begin.has_point(h.mouse),true)


static func bracket(h):
	var m = h.m
	var t = m.profile.festival
	var choosing = t.choice < 0
	var choice = m.journey.route if choosing else t.choice
	var hero = h.H.ALL[t.race]
	h.box(Rect2(75,246,1451,612),h.INK,h.EDGE)
	h.hero_portrait({"race":t.race},Rect2(108,279,402,542))
	h.wash(Rect2(108,567,402,254),Color("06122000"),Color("061220"),true)
	h.txt("参赛刻印  ·  "+hero.name,137,742,29,h.CREAM)
	h.txt("余下生命 %d    /    夺冠 %d 次" % [t.hp,m.profile.cups],137,791,22,h.GOLD)
	h.txt("方境 %d 年大典   /   %s" % [m.profile.year,["初选","复赛","决胜"][t.round]],572,326,37,h.GOLD)
	h.txt("选择补给和对手，出发后将锁定本场选择。" if choosing else "你的牌组和赛程已保留，可从本战继续。",574,381,24,h.CREAM)
	for route in ([0,1] if choosing else [choice]):
		var race = m.journey.next_foe(t,route)
		var arena = m.journey.venue(m,route)
		var y = 422+route*139 if choosing else 456
		var row = Rect2(573,y,888,119)
		h.choice_frame("tour_path_"+str(route),row,choice==route)
		h.art(200+race,Rect2(585,y+10,99,99))
		h.txt(h.H.ALL[race].name+"  ·  "+m.Game.THEMES[arena],711,y+47,27,h.CREAM)
		h.txt(h.D.DECKS[h.D.ROUTES[race][t.round]].name,712,y+89,21,h.MUTED)
		var prize = "休整  ·  恢复 7 生命" if route==0 else "披甲  ·  回 2 生命，得 4 护甲"
		h.txt(prize if t.round else "揭幕战",1103,y+47,22,h.GOLD)
		h.txt("入场生命  %d" % m.journey.health(t,route),1103,y+89,22,h.CREAM)
	h.Metal.trim_line(h,713,575,883,h.EDGE)
	h.btn("withdraw",Rect2(575,746,238,71),"退出本届",false,true,22)
	h.buttons.begin = Rect2(1108,740,353,83)
	h.menu_action(h.buttons.begin,"出发" if choosing else "继续大典",h.buttons.begin.has_point(h.mouse),true)


static func target(h):
	var m = h.m
	var g = h.g
	if g.objective == null or g.winner >= 0:
		return 21
	var o = g.objective
	var label = o.label(g)
	if o.limit > 0 and o.rule != "guard":
		label += "   ·   限 %d 轮" % o.limit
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
