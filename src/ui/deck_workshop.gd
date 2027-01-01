extends RefCounted
## The deck in the profile is read-only until the player saves the draft.
const D = preload("res://data/cards.gd")
const H = preload("res://data/heroes.gd")
const Kit = preload("res://src/ui/command_theme.gd")
const Metal = preload("res://src/ui/ornaments.gd")
const PAGE = 14


static func taken(h, label):
	for i in D.PRESETS + h.m.profile.decks.size():
		if (h.slot < 0 or i != h.slot + D.PRESETS) and label == h.m.profile.get_deck(i).name:
			return true
	return false


static func free_name(h, stem):
	var suffix = ""
	var n = 1
	while taken(h,stem.left(12-suffix.length()) + suffix):
		n += 1
		suffix = str(n)
	return stem.left(12-suffix.length()) + suffix


static func unavailable(h, k):
	if not D.allowed(k,h.edit_race()):
		return "仅限"+H.ALL[D.CARDS[k].race].race+"使用"
	if h.draft.count(k) >= D.cap(k):
		return "「%s」最多带 %d 张" % [D.CARDS[k].n,D.cap(k)]
	if h.draft.size() >= D.DECK_SIZE:
		return "牌组已满，先从右侧移除一张"
	return ""


static func issue(h):
	var label = h.input.text.strip_edges()
	if not h.testing_deck() and label.is_empty():
		return "输入牌组名称"
	if not h.testing_deck() and taken(h,label):
		return "名称已用，请换一个"
	if not h.testing_deck() and h.slot < 0 and h.m.profile.decks.size() >= h.m.profile.LIMIT:
		return "已达牌组上限"
	for k in h.draft:
		if not D.allowed(k,h.edit_race()):
			return "移除"+H.ALL[D.CARDS[k].race].race+"专属牌"
		if h.draft.count(k) > D.cap(k):
			return "「%s」最多 %d 张" % [D.CARDS[k].n,D.cap(k)]
	if h.draft.size() != D.DECK_SIZE:
		return "还差 %d 张牌" % (D.DECK_SIZE - h.draft.size())
	return ""


# Sword, spark, tower and shield. Draw at native menu scale with a common baseline.
const TYPE_COLORS = [Kit.GOLD,Color("d9afff"),Kit.ARMOR,Kit.TEAL]
const TYPE_MARKS = [
	[-13,10,-7,4,-12,-1,-9,-4,-5,0,6,-11,14,-13,12,-5,1,6,5,10,2,13,-3,8,-9,14],
	[0,-16,4,-5,14,0,4,5,0,16,-4,5,-14,0,-4,-5],
	[-13,-13,-7,-13,-7,-7,-3,-7,-3,-13,3,-13,3,-7,7,-7,7,-13,13,-13,13,-3,10,0,10,9,13,9,13,14,3,14,3,6,-3,6,-3,14,-13,14,-13,9,-10,9,-10,0,-13,-3],
	[0,-14,13,-10,12,2,9,8,0,15,-9,8,-12,2,-13,-10]
]


static func deck_summary(h,d):
	var types = [0,0,0,0]
	var curve = []
	curve.resize(D.MAX_COST)
	curve.fill(0)
	for k in D.LIST:
		types[D.category(k)-1] += d.counts[k]
		curve[D.CARDS[k].c-1] += d.counts[k]
	Kit.panel(h,Rect2(60,551,1480,174),Kit.LINE)
	for i in types.size():
		var x = 153+i*151
		var tint = TYPE_COLORS[i]
		var center = Vector2(x-29,620)
		var points = PackedVector2Array()
		var mark = TYPE_MARKS[i]
		for j in range(0,mark.size(),2):
			points.append(center+Vector2(mark[j],mark[j+1]))
		h.draw_texture_rect(h.shadow_map,Rect2(center-Vector2.ONE*38,Vector2.ONE*76),false,Color(tint,.34))
		h.draw_colored_polygon(points,tint)
		if i == 3:
			h.draw_line(center+Vector2.UP*9,center+Vector2.DOWN*9,Kit.INSET,2.)
		Kit.label(h,str(types[i]),x-9,632,58,34,Kit.CREAM,true,true)
		Kit.label(h,D.CATEGORIES[i+1],x-60,674,120,21,Kit.SUB,true)
		if i < 3:
			h.draw_line(Vector2(x+75,610),Vector2(x+75,666),Color(Kit.LINE,.48),1.)
	h.draw_line(Vector2(704,581),Vector2(704,695),Kit.LINE,1.)
	var high = maxi(4,curve.max())
	for i in curve.size():
		var x = 766+i*64
		var height = roundf(55.*curve[i]/high)
		Metal.cut(h,Rect2(x-16,603,32,56),4,Kit.INSET)
		if curve[i]:
			Metal.cut(h,Rect2(x-16,659-height,32,height),3,Kit.CHOSEN)
			Metal.cut(h,Rect2(x-16,659-height,32,4),2,Kit.TEAL)
			Kit.label(h,str(curve[i]),x-22,650-height,44,19,Kit.CREAM,true,true)
		h.cost_badge(i+1,Vector2(x,688),17.)
	Kit.button(h,"deck_list",Rect2(1292,604,217,68),"查看牌表",Kit.Role.NORMAL,false,true,22)


static func collection(h):
	var m = h.m
	var picks = h.visible_decks()
	var d = m.profile.get_deck(m.deck)
	var total = picks.size()
	var custom = m.deck >= D.PRESETS
	var slot_free = m.profile.decks.size() < m.profile.LIMIT
	var race = m.profile.hero
	var ok = D.compatible(d.counts,race)
	h.title_bar("我的牌组")
	if not h.road.Path.collections(m.profile,race).is_empty():
		h.road.button(h,"collection","收藏牌组",1311,28,229)
	h.deck_hero()
	Kit.label(h,d.name,372,157,856,27,Kit.TEAL if ok else Kit.GOLD,false,true)
	Kit.pager(h,Rect2(1277,116,263,56),int(h.page_start/4),ceili(total/4.),"earlier","later")
	for col in 4:
		var at = h.page_start + col
		var x = 372+col*296
		var r = Rect2(x,195,280,326)
		if at >= total:
			if at == total and slot_free:
				Kit.button(h,"plus",r,"＋  新建牌组",Kit.Role.NORMAL,false,true,23)
			continue
		var i = picks[at]
		var item = m.profile.get_deck(i)
		var selected = m.deck == i
		h.choice_frame("pick"+str(i),r,selected)
		h.art(item.pics[0],Rect2(x+9,205,262,178))
		Kit.badge(h,Rect2(x+15,212,111,37),item.kind)
		if selected:
			Kit.check_seal(h,Vector2(x+245,232),20.)
		Kit.label(h,item.name,x+10,426,260,24,Kit.TEAL if selected else Kit.CREAM,true,true)
		Kit.label(h,"自建" if i >= D.PRESETS else "预设",x+8,481,68,19,Kit.SUB,true)
		for j in 3:
			var piece = Rect2(x+82+62*j,450,54,54)
			h.art(item.pics[j],piece)
			h.draw_rect(piece,h.frame_color(item.pics[j]),false,1.5)
	deck_summary(h,d)
	if h.expiry > m.tick:
		Kit.label(h,h.notice,62,759,898,20,Kit.GOLD)
	Kit.button(h,"new",Rect2(61,784,218,67),"＋ 新建牌组",Kit.Role.NORMAL,false,slot_free,22)
	Kit.button(h,"copy",Rect2(296,784,246,67),"复制并编辑",Kit.Role.NORMAL,false,slot_free,22)
	if custom:
		Kit.button(h,"edit",Rect2(559,784,183,67),"编辑",Kit.Role.NORMAL,false,true,22)
		Kit.button(h,"delete",Rect2(760,784,177,67),"删除",Kit.Role.DANGER_ACTION,false,true,22)
	if ok:
		var history=h.road.Path.deck_history(m.profile,race,m.deck)
		if h.road.Path.deck_versions(history):
			h.road.button(h,"history","版本战绩",954,784,198,false,true,false,67)
		Kit.button(h,"modes",Rect2(1170,779,369,75),"前往出战准备",Kit.Role.PRIMARY,false,true,26)
	else:
		var owner = H.ALL[D.owner(d.counts)]
		Kit.label(h,"这套牌需要"+owner.race+"英雄",1132,757,440,20,Kit.DANGER,true)
		Kit.button(h,"match_hero",Rect2(1170,779,369,75),"换用"+owner.name,Kit.Role.PRIMARY,false,true,26)


# The preview follows this page of results. A card in the draft can only
# override it while the player is actually inspecting that slot.
static func result_card(view, last_pick):
	if last_pick in view:
		return last_pick
	return -1 if view.is_empty() else view[0]


static func editor(h):
	var hero = h.edit_race()
	var bar = h.deck_filter
	var cards = bar.cards(h.category,hero)
	var forge=h.testing_deck() and hero==1
	if forge:
		cards=cards.duplicate()
		for k in h.m.tryout.suggestions:
			if k in cards:
				cards.erase(k)
				cards.push_front(k)
	if h.editor_start >= cards.size():
		h.editor_start = 0
	var view = cards.slice(h.editor_start,h.editor_start+PAGE)
	h.draw_rect(Rect2(16,16,1568,868),Color("071729ac"))
	Kit.button(h,"prev",Rect2(38,29,116,55),"‹  返回",Kit.Role.LINK,false,true,22)
	Kit.label(h,H.ALL[hero].race+"组牌",162,67,161,25,Kit.GOLD,false,true)
	for j in D.CATEGORIES.size():
		Kit.tabs(h,"group"+str(j),Rect2(327+j*120,28,111,56),D.CATEGORIES[j],j==h.category,20)
	Kit.button(h,"clearfilters",Rect2(939,28,145,56),"清除筛选",Kit.Role.LINK,false,true,20)
	bar.bar(h)
	if not view.is_empty():
		Kit.label(h,"%d 张可选" % cards.size(),52,199,149,20,Kit.SUB)
	if h.expiry > h.m.tick:
		Kit.label(h,h.notice,203,199,611,20,Kit.GOLD,true)
	Kit.pager(h,Rect2(839,164,243,51),int(h.editor_start/PAGE),ceili(cards.size()/float(PAGE)),"leftpage","rightpage")
	var selected = result_card(view,h.last_pick)
	var inspected = ""
	var can_point = h.keyboard_id=="" and (h.inspecting_slot() or not h.m.handheld)
	if view.is_empty():
		bar.empty_state(h,Rect2(50,222,1032,645))
	for i in view.size():
		var k = view[i]
		var x = 50+i%7*148
		var y = 230+int(i/7)*244
		var r = Rect2(x,y,138,177)
		var action = Rect2(x,y+184,138,48)
		var inspect_id = "inspect_"+str(k)
		var add_id = "add"+str(k)
		var over = h.keyboard_id in [inspect_id,add_id] or (can_point and (r.has_point(h.mouse) or action.has_point(h.mouse)))
		h.buttons[inspect_id] = r
		if over:
			selected = k
			inspected = h.keyboard_id if h.keyboard_id!="" else (inspect_id if r.has_point(h.mouse) else add_id)
		var copies = h.draft.count(k)
		var cap = D.cap(k)
		var available = copies < cap and h.draft.size() < D.DECK_SIZE
		h.full_card(k,r,over or k == h.last_pick,1.,true)
		if forge and k in h.m.tryout.suggestions: Kit.edge(h,r,Kit.TEAL,12.,2.)
		# Even at the limit this target explains why adding would fail.
		h.buttons[add_id] = action
		if available:
			Kit.button(h,add_id,action,"＋  %d / %d" % [copies,cap],Kit.Role.NORMAL,copies>0,true,20)
		else:
			Kit.label(h,"已满  %d / %d" % [copies,cap] if copies>=cap else "%d / %d" % [copies,cap],x,action.end.y-17,138,19,Kit.GOLD if over or copies==cap else Kit.SUB,true)
	Kit.panel(h,Rect2(1103,29,453,838),Kit.LINE)
	if h.testing_deck():
		Kit.label(h,h.m.tryout.style(h.m).name,1126,68,277,23,Kit.GOLD)
		Kit.label(h,"长按标记核心" if forge else "试战改牌",1126,113,380,20,Kit.SUB)
	else:
		Kit.label(h,"牌组名称",1126,65,196,19,Kit.SUB)
	Kit.button(h,"undo",Rect2(1412,32,124,48),"撤销",Kit.Role.LINK,false,not h.undo_decks.is_empty(),19)
	Kit.label(h,"%d / %d" % [h.draft.size(),D.DECK_SIZE],1126,181,147,26,Kit.TEAL if h.draft.size()==D.DECK_SIZE else Kit.GOLD,false,true)
	Kit.button(h,"fill",Rect2(1291,140,120,58),"补满",Kit.Role.NORMAL,false,h.draft.size()<D.DECK_SIZE,20)
	Kit.button(h,"empty",Rect2(1421,140,114,58),"清空",Kit.Role.NORMAL,false,not h.draft.is_empty(),20)
	for i in D.DECK_SIZE:
		var x = 1123+(i%4)*105
		var y = 213+int(i/4)*104
		var r = Rect2(x,y,97,96)
		if i >= h.draft.size():
			Metal.cut(h,r,7.,Kit.INSET)
			Kit.label(h,"%02d" % (i+1),x,y+56,97,20,Kit.QUIET,true)
			continue
		var k = h.draft[i]
		var allowed = D.allowed(k,hero)
		var id = "cut"+str(i)
		var hot = h.keyboard_id==id or (can_point and r.has_point(h.mouse))
		h.buttons[id] = r
		var pic = Rect2(x+3,y+2,90,61)
		h.art(k,pic)
		h.draw_rect(pic,Kit.DANGER if not allowed else h.frame_color(k),false,1.5)
		Kit.badge(h,Rect2(x+64,y+1,33,31),"−",Kit.DANGER,23)
		Kit.label(h,D.CARDS[k].n,x,y+86,97,17,Kit.CREAM if allowed else Kit.DANGER,true)
		if hot:
			selected = k
			inspected = id
			if not h.m.touch.is_holding():
				Kit.badge(h,pic,"移除",Kit.DANGER,20)
		if forge and h.m.tryout.draft_core==k:
			Kit.edge(h,r,Kit.GOLD,8.,2.)
			h.jewel(pic.position+Vector2(13,13),9,Kit.GOLD)
		if i == h.last_added and h.m.tick < h.expiry:
			Kit.edge(h,r,Kit.TEAL,15.,3.)
	var ready = issue(h)
	var action="换牌试战" if h.testing_deck() else "保存并选用"
	Kit.button(h,"save",Rect2(1125,788,408,61),action if ready=="" else ready,Kit.Role.PRIMARY,false,ready=="",23)
	if selected < 0:
		h.rules.ready([],h.m.tick)
		return
	var d = D.CARDS[selected]
	Kit.panel(h,Rect2(47,731,1032,136),Kit.LINE)
	h.art(selected,Rect2(62,747,102,103))
	h.cost_badge(d.c,Vector2(79,765),17.)
	Kit.label(h,d.n,188,773,866,22,Kit.GOLD,true,true)
	var text = D.mechanic(selected)
	if text.is_empty():
		text = D.PURPOSE[selected]
	h.rules.draw(h,text,Rect2(188,787,866,71),19,false,true)
	var active = inspected != "" and bar.menu == "" and h.modal == "" and h.inspecting_slot()
	if h.rules.ready(["deck",inspected,selected] if active else [],h.m.tick):
		h.rules.notes(h,selected,h.buttons[inspected],false,1600 if inspected.begins_with("cut") else 1100,Vector2(219,721))


static func detail(h):
	var k = h.last_pick
	var d = D.CARDS[k]
	var reason = unavailable(h,k)
	var simple = D.CARD_KEYWORDS.get(k,[]).is_empty() and D.mechanic(k).length() < 60
	var shift = 98 if simple else 0
	Kit.shade(h,Rect2(234,112+shift,1132,676-2*shift))
	var card_rect = Rect2(330,284,241,333) if simple else Rect2(285,206,337,488)
	h.full_card(k,card_rect,false,1.,true)
	Kit.label(h,d.n,673,201+shift,356,34,Kit.GOLD,false,true)
	Kit.label(h,"%d / %d 张" % [h.draft.count(k),D.cap(k)],1125,201+shift,200,23,Kit.SUB,true)
	Metal.trim_line(h,234+shift,670,627,Kit.BRASS)
	var text = D.card_caption(k)
	var y = h.rules.side_caption(h,text,Rect2(674,260+shift,622,160),card_rect.size.x,22)+16
	h.rules.definitions(h,k,Rect2(674,y,622,612-y),20)
	if reason != "":
		Kit.label(h,reason,676,649-shift,619,21,Kit.GOLD,true)
	Kit.button(h,"no",Rect2(671,678-shift,241,69),"返回组牌")
	if reason != "" and k in h.draft:
		Kit.button(h,"detail_remove",Rect2(952,678-shift,344,69),"移除一张",Kit.Role.DANGER_ACTION)
	else:
		Kit.button(h,"detail_add",Rect2(952,678-shift,344,69),"加入牌组",Kit.Role.PRIMARY,false,reason == "")
