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
	if not D.allowed(k,h.m.profile.hero):
		return "仅限"+H.ALL[D.CARDS[k].race].race+"使用"
	if h.draft.count(k) >= D.cap(k):
		return "「%s」最多带 %d 张" % [D.CARDS[k].n,D.cap(k)]
	if h.draft.size() >= D.DECK_SIZE:
		return "牌组已满，先从右侧移除一张"
	return ""


static func issue(h):
	var label = h.input.text.strip_edges()
	if label.is_empty():
		return "输入牌组名称"
	if taken(h,label):
		return "名称已用，请换一个"
	if h.slot < 0 and h.m.profile.decks.size() >= h.m.profile.LIMIT:
		return "已达牌组上限"
	for k in h.draft:
		if not D.allowed(k,h.m.profile.hero):
			return "移除"+H.ALL[D.CARDS[k].race].race+"专属牌"
		if h.draft.count(k) > D.cap(k):
			return "「%s」最多 %d 张" % [D.CARDS[k].n,D.cap(k)]
	if h.draft.size() != D.DECK_SIZE:
		return "还差 %d 张牌" % (D.DECK_SIZE - h.draft.size())
	return ""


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
	Kit.button(h,"heroes",Rect2(1182,28,354,62),"英雄   ·   "+H.ALL[race].name+"     更换  ›",Kit.Role.NORMAL,false,true,21)
	Kit.label(h,"已选用" if ok else "当前牌组",132,159,136,23,Kit.SUB)
	Kit.label(h,d.name,262,159,536,27,Kit.TEAL if ok else Kit.GOLD,false,true)
	Kit.pager(h,Rect2(1202,116,263,56),int(h.page_start/4),ceili(total/4.),"earlier","later")
	for col in 4:
		var at = h.page_start + col
		var x = 131+col*339
		var r = Rect2(x,195,320,326)
		if at >= total:
			if at == total and slot_free:
				Kit.button(h,"plus",r,"＋  新建牌组",Kit.Role.NORMAL,false,true,23)
			continue
		var i = picks[at]
		var item = m.profile.get_deck(i)
		var selected = m.deck == i
		h.choice_frame("pick"+str(i),r,selected)
		h.art(item.pics[0],Rect2(x+9,205,302,178))
		Kit.badge(h,Rect2(x+15,212,111,37),item.kind)
		if selected:
			Kit.check_seal(h,Vector2(x+282,238),20.)
		Kit.label(h,item.name,x+12,426,296,25,Kit.TEAL if selected else Kit.CREAM,true,true)
		Kit.label(h,"自建" if i >= D.PRESETS else "预设",x+19,481,74,19,Kit.SUB,true)
		for j in 3:
			var piece = Rect2(x+104+66*j,450,54,54)
			h.art(item.pics[j],piece)
			h.draw_rect(piece,h.frame_color(item.pics[j]),false,1.5)
	Kit.panel(h,Rect2(132,551,1336,167),Kit.LINE)
	var types = [0,0,0,0]
	var curve = []
	curve.resize(D.MAX_COST)
	curve.fill(0)
	for k in D.LIST:
		types[D.category(k)-1] += d.counts[k]
		curve[D.CARDS[k].c-1] += d.counts[k]
	for i in types.size():
		Kit.label(h,D.CATEGORIES[i+1],166+i*126,608,120,21,Kit.SUB,true)
		Kit.label(h,str(types[i]),166+i*126,662,120,32,Kit.CREAM,true,true)
	h.draw_line(Vector2(703,581),Vector2(703,690),Kit.LINE,1.)
	Kit.label(h,"费用",737,643,72,20,Kit.SUB)
	var high = maxi(4,curve.max())
	for i in curve.size():
		var x = 838+i*50
		var height = 56.*curve[i]/high
		h.draw_rect(Rect2(x-14,654-height,28,height+1),Kit.TEAL if height>0 else Kit.LINE)
		if curve[i]:
			Kit.label(h,str(curve[i]),x-20,645-height,40,18,Kit.CREAM,true)
		h.cost_badge(i+1,Vector2(x,682),16.)
	Kit.button(h,"deck_list",Rect2(1249,600,187,69),"查看牌表",Kit.Role.NORMAL,false,true,22)
	var count = "自建牌组  %d / %d" % [m.profile.decks.size(),m.profile.LIMIT]
	if not slot_free:
		count += "     已满，删除一套后可新建"
	elif not custom:
		count += "     预设牌组可复制后编辑"
	var tipped = h.expiry > h.m.tick
	Kit.label(h,h.notice if tipped else count,135,759,898,20,Kit.GOLD if tipped else Kit.SUB)
	Kit.button(h,"new",Rect2(133,784,218,67),"＋ 新建牌组",Kit.Role.NORMAL,false,slot_free,22)
	Kit.button(h,"copy",Rect2(368,784,246,67),"复制并编辑",Kit.Role.NORMAL,false,slot_free,22)
	if custom:
		Kit.button(h,"edit",Rect2(631,784,183,67),"编辑",Kit.Role.NORMAL,false,true,22)
		Kit.button(h,"delete",Rect2(832,784,177,67),"删除",Kit.Role.DANGER_ACTION,false,true,22)
	if ok:
		Kit.button(h,"modes",Rect2(1096,779,369,75),"前往出战准备",Kit.Role.PRIMARY,false,true,26)
	else:
		var owner = H.ALL[D.owner(d.counts)]
		Kit.label(h,"这套牌需要"+owner.race+"英雄",1058,757,440,20,Kit.DANGER,true)
		Kit.button(h,"match_hero",Rect2(1096,779,369,75),"换用"+owner.name,Kit.Role.PRIMARY,false,true,26)


# The preview follows this page of results. A card in the draft can only
# override it while the player is actually inspecting that slot.
static func result_card(view, last_pick):
	if last_pick in view:
		return last_pick
	return -1 if view.is_empty() else view[0]


static func editor(h):
	var hero = h.m.profile.hero
	var bar = h.deck_filter
	var cards = bar.cards(h.category,hero)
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
	Kit.label(h,"%d 张可选" % cards.size(),52,199,149,20,Kit.SUB)
	var hint = "" if view.is_empty() else "点卡面查看详情，按 ＋ 加入牌组"
	if h.draft.size() == D.DECK_SIZE:
		hint = "已满 20 张，点右侧卡牌可移除"
	if h.expiry > h.m.tick:
		hint = h.notice
	Kit.label(h,hint,203,199,611,20,Kit.GOLD if h.expiry > h.m.tick else Kit.SUB,true)
	Kit.pager(h,Rect2(839,164,243,51),int(h.editor_start/PAGE),ceili(cards.size()/float(PAGE)),"leftpage","rightpage")
	var selected = result_card(view,h.last_pick)
	var inspected = ""
	var can_point = h.keyboard_id=="" and (h.inspecting_slot() or not h.m.handheld)
	if view.is_empty():
		bar.empty_state(h,Rect2(50,222,1032,476),hero)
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
		# Even at the limit this target explains why adding would fail.
		h.buttons[add_id] = action
		if available:
			Kit.button(h,add_id,action,"＋  %d / %d" % [copies,cap],Kit.Role.NORMAL,copies>0,true,20)
		else:
			Kit.label(h,"已满  %d / %d" % [copies,cap] if copies>=cap else "%d / %d" % [copies,cap],x,action.end.y-17,138,19,Kit.GOLD if over or copies==cap else Kit.SUB,true)
	Kit.panel(h,Rect2(1103,29,453,838),Kit.LINE)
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
		if i == h.last_added and h.m.tick < h.expiry:
			Kit.edge(h,r,Kit.TEAL,15.,3.)
	var ready = issue(h)
	Kit.label(h,"同名牌最多 2 张，传奇、荣耀同名限 1 张",1118,767,422,18,Kit.SUB,true)
	Kit.button(h,"save",Rect2(1125,788,408,61),"保存并选用" if ready=="" else ready,Kit.Role.PRIMARY,false,ready=="",23)
	if selected < 0:
		h.rules.ready([],h.m.tick)
		return
	var d = D.CARDS[selected]
	Kit.panel(h,Rect2(47,731,1032,136),Kit.LINE)
	h.art(selected,Rect2(62,747,102,103))
	h.cost_badge(d.c,Vector2(79,765),17.)
	Kit.label(h,d.n+"   ·   "+D.type_line(selected)+"   ·   "+D.RANKS[d.rank],188,773,434,20,Kit.GOLD,false,true)
	Kit.label(h,D.info(selected),632,773,422,19,Kit.ARMOR)
	var text = D.mechanic(selected)
	if text.is_empty():
		text = D.PURPOSE[selected]
	h.rules.draw(h,text,Rect2(188,787,866,71),19)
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
	var card_rect = Rect2(330,260,241,333) if simple else Rect2(285,185,337,488)
	h.full_card(k,card_rect,false,1.,true)
	Kit.label(h,D.type_line(k)+"   ·   "+D.RANKS[d.rank],266,card_rect.end.y+53,372,22,h.frame_color(k),true)
	Kit.label(h,d.n,673,201+shift,356,34,Kit.GOLD,false,true)
	Kit.label(h,"%d / %d 张" % [h.draft.count(k),D.cap(k)],1125,201+shift,200,23,Kit.SUB,true)
	Kit.label(h,D.info(k),673,255+shift,624,23,Kit.ARMOR)
	Metal.trim_line(h,281+shift,670,627,Kit.BRASS)
	var text = D.full_rule(k)
	var y = h.rules.draw(h,text,Rect2(674,306+shift,622,135),24)+16
	h.rules.definitions(h,k,Rect2(674,y,622,612-y),20)
	if reason != "":
		Kit.label(h,reason,676,649-shift,619,21,Kit.GOLD,true)
	Kit.button(h,"no",Rect2(671,678-shift,241,69),"返回组牌")
	if reason != "" and k in h.draft:
		Kit.button(h,"detail_remove",Rect2(952,678-shift,344,69),"移除一张",Kit.Role.DANGER_ACTION)
	else:
		Kit.button(h,"detail_add",Rect2(952,678-shift,344,69),"加入牌组",Kit.Role.PRIMARY,false,reason == "")
