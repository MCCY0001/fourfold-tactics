extends RefCounted
## Illustrated contents and the two continuously scrolling collections.
const D = preload("res://data/cards.gd")
const F = preload("res://data/festival.gd")
const Kit = preload("res://src/ui/command_theme.gd")
const Metal = preload("res://src/ui/ornaments.gd")
const COVERS = [
	[preload("res://assets/valley.png"),1,1,0],
	[preload("res://assets/chronicle/legends.png"),4,2,2],
	[preload("res://assets/chronicle/passages.png"),2,2,3],
	[preload("res://assets/chronicle/memory.png"),2,2,0],
	[preload("res://assets/chronicle/memory.png"),2,2,1],
	[preload("res://assets/council_back.png"),1,1,0]
]
const VIEW = Rect2(38,238,1524,628)
const INK = Color("091829")
var scrolls = {}
var limit = 0.
var panel = ""
var dragging = false
var hovering = ""
var preview_at = 0.


func home(h,b):
	var order = [b.CARDS,b.TREASURES,b.TERMS,b.UNITS,b.BASICS,b.WORLD]
	for i in order.size():
		var id = "tab_book_"+str(order[i])
		var r = Rect2(68+i%3*498,144+i/3*356,468,324)
		h.buttons[id] = r
		var hot = r.has_point(h.mouse) or h.keyboard_id == id
		if h.pressing(id): r = r.grow(-4)
		var points = Metal.outline(r,19)
		var sheet = COVERS[i]
		var tex = sheet[0]
		var size = tex.get_size()/Vector2(sheet[1],sheet[2])
		var cell = Vector2(sheet[3]%sheet[1],sheet[3]/sheet[1])*size
		var crop = r.size*minf(size.x/r.size.x,size.y/r.size.y)*.975
		var start = cell+(size-crop)*Vector2(.94 if i==5 else .5,.45)
		var uv = PackedVector2Array()
		for p in points:
			var at = (p-r.position)/r.size
			uv.append((start+at*crop)/tex.get_size())
		h.draw_colored_polygon(points,Color.WHITE if hot else Color("fafaff"),uv,tex)
		if i==0:
			for j in [-1,1,0]:
				h.draw_set_transform(r.get_center()+Vector2(j*99,13 if j else -4),j*.32)
				var card = Rect2(-86,-121,172,242)
				h.source_art([0,2,1][j],card,1.)
				h.draw_rect(card,h.GOLD,false,3.)
			h.draw_set_transform(Vector2.ZERO,0.)
		# Shade only the caption band, leaving the scene above it bright.
		var shade = points.slice(2,8)
		shade[0].y = r.position.y+125
		shade[5].y = shade[0].y
		var dark = Color("061326")
		var clear = Color(dark,0.)
		h.draw_polygon(shade,PackedColorArray([clear,dark,dark,dark,dark,clear]))
		points.append(points[0])
		h.draw_polyline(points,Kit.TEAL if hot else Kit.BRASS,3. if hot else 1.6,true)
		for j in [0,4]:
			var d = 36 if j==0 else -36
			var prev = points[(j+7)%8]
			var corner = PackedVector2Array([points[j]+Vector2(d,0),points[j],prev,prev+Vector2(0,d)])
			h.draw_polyline(corner,Kit.TEAL if hot else h.GOLD,3.,true)
		var title = b.TABS[order[i]]
		Kit.label(h,title,r.position.x,r.end.y-40,r.size.x,41,Kit.TEAL if hot else h.CREAM,true,true)
		for sign0 in [-1,1]:
			h.jewel(Vector2(r.get_center().x+sign0*(title.length()*21+30),r.end.y-54),7,h.GOLD)


func dismiss():
	hovering = ""
	dragging = false
	if panel.is_empty(): return false
	panel = ""
	return true


func scroll(h, delta):
	var b = h.library
	if not b.grid() or panel != "": return
	hovering = ""
	scrolls[b.page] = clampf(scrolls.get(b.page,0.)+delta,0.,limit)
	h.buttons.clear()


func pick(h,id):
	var f = h.gallery_filter
	if panel == "type" and id.begins_with("tab"):
		h.m.group = int(id.trim_prefix("tab"))
		h.reset_gallery()
		panel = ""
	elif panel == "filters" and id.begins_with("pick_"):
		# Reuse the editor's selection and filter invalidation rules.
		f.menu = "filters"
		f.handle(id)
	elif panel != "":
		panel = ""
	elif id in ["type","filters"]:
		panel = id
	elif id == "resetbook":
		h.m.group = 0
		f.reset()
	elif id.begins_with("clear_"):
		if id=="clear_unit": f.tribe = ""
		elif id=="clear_rank": f.rank = -1
		elif id=="clear_race": f.race = -2
		elif id=="clear_type": h.m.group = 0
		else: return false
		h.reset_gallery()
	else:
		return f.handle(id)
	return true


func filters(h, count):
	var f = h.gallery_filter
	Kit.button(h,"type",Rect2(483,115,204,74),("全部类型" if not h.m.group else D.CATEGORIES[h.m.group])+"  ﹀",Kit.Role.NORMAL,panel=="type",true,24)
	for i in D.MAX_COST:
		var r = Rect2(707+i*80,115,76,74)
		var selected = i+1 in f.costs
		h.buttons["cost_"+str(i+1)] = r
		var c = r.get_center()
		h.cost_badge(i+1,c,32.,selected,r.has_point(h.mouse))
		if selected:
			Kit.edge(h,r,Kit.TEAL,15.,3.)
			Kit.tick(h,c+Vector2(21,23),9.)
	Kit.button(h,"filters",Rect2(1363,115,182,74),"筛选",Kit.Role.NORMAL,panel=="filters",true,25)
	Kit.label(h,"共 %d 张" % count,57,225,173,21,Kit.ARMOR)
	var active = {}
	if h.m.group: active.type = D.CATEGORIES[h.m.group]
	if f.race != -2: active.race = f.race_label(f.race)
	if f.tribe != "": active.unit = f.tribe
	if f.rank >= 0: active.rank = D.RANKS[f.rank]
	var x = 230
	for key in active:
		var r = Rect2(x,195,173,42)
		Kit.button(h,"clear_"+key,r,active[key]+"  ×",Kit.Role.SECONDARY,true,true,20)
		x += 185
	if not active.is_empty() or not f.costs.is_empty() or f.text != "":
		Kit.button(h,"resetbook",Rect2(1363,193,182,46),"清空筛选",Kit.Role.SECONDARY,false,true,21)


func overlay(h,b):
	if panel == "": return
	h.buttons.clear()
	h.draw_rect(VIEW,Color("0209109e"))
	if panel == "type":
		Kit.panel(h,Rect2(481,195,210,346))
		for j in D.CATEGORIES.size():
			b.index_button(h,"tab"+str(j),Rect2(496,210+j*64,180,58),D.CATEGORIES[j],h.m.group==j)
		return
	var f = h.gallery_filter
	Kit.panel(h,Rect2(52,244,1496,397))
	for i in 3:
		var y = 273+i*91
		Kit.label(h,["职业","单位类别","稀有度"][i],84,y+41,133,23,h.GOLD)
		var items = [range(-2,8),[""]+D.TRIBES.keys(),range(-1,D.RANKS.size())][i]
		var pitch = minf(182.,1290./items.size())
		for j in items.size():
			var v = items[j]
			var name = "不限"
			if j>0:
				if i==0: name = f.race_label(v)
				elif i==1: name = v
				else: name = D.RANKS[v]
			var id = ["pick_race","pick_unit_","pick_rank"][i]+str(v)
			b.index_button(h,id,Rect2(225+j*pitch,y,pitch-6,64),name,v==[f.race,f.tribe,f.rank][i])
	Metal.trim_line(h,544,86,1428,Kit.LINE)
	Kit.button(h,"filters_done",Rect2(1230,559,270,60),"查看 %d 张" % f.cards(h.m.group).size(),Kit.Role.PRIMARY,false,true,22)


func draw(h,b):
	var related=b.page==b.TREASURES and b.festival.related
	var cards = b.page == b.CARDS or related
	var items = b.festival.rows[b.festival.selected].cards if related else h.gallery_filter.cards(h.m.group) if cards else b.festival.rows
	var stage = h.festival_view.stage
	var cols = 6 if cards else 7
	var pitch = Vector2(251,311) if cards else Vector2(215,192)
	var view = VIEW if cards else Rect2(38,290,1524,576)
	limit = maxf(0.,ceilf(float(items.size())/cols)*pitch.y-view.size.y)
	var y = clampf(scrolls.get(b.page,0.),0.,limit)
	var over = null
	var anchor = Rect2()
	var inset=(cols-items.size())*pitch.x*.5 if related and items.size()<cols else 0.
	var start = floori(y/pitch.y)*cols
	for i in range(start,mini(items.size(),start+cols*4)):
		var r = Rect2(Vector2(61+inset,view.position.y+13-y)+Vector2(i%cols,i/cols)*pitch,pitch-Vector2(26,24))
		if r.position.y>=view.end.y: break
		var k = items[i]
		# Detail and back navigation use the original group index even when filtered.
		var source = -1 if cards else b.treasure_groups[b.treasure_filter].find(k)
		var id = "item"+str(k) if cards else "treasure_pick_"+str(source)
		var hit = r.intersection(view)
		if hit.size.y>=32: h.buttons[id] = hit
		var hot = hit.size.y>=32 and hit.has_point(h.mouse) and h.inspecting_slot() and not dragging and panel==""
		if hot:
			over = k
			anchor = hit
		if cards:
			h.full_card(k,r,hot,1.,true)
			if k==h.m.entry: Kit.edge(h,r.grow(5),Kit.TEAL,24.,3.)
		else:
			Metal.cut(h,r,13,Color("0d2239"))
			var p = r.get_center()
			var tint=stage.rarity_color(k)
			stage.glow(h,p-Vector2(0,19),69,tint,.64)
			stage.emblem(h,k,p-Vector2(0,19),114)
			stage.center(h,F.SIGNS[k][0],p+Vector2(0,58),175,21,tint)
			if source==b.treasure_index or hot: Kit.edge(h,r,Kit.TEAL if source==b.treasure_index else Kit.GOLD)
	# Mask the partially visible rows and keep their hit targets inside the viewport.
	h.draw_rect(Rect2(32,0,1536,view.position.y),INK)
	h.draw_rect(Rect2(32,view.end.y,1536,900-view.end.y),INK)
	for line in [9,14,886,891]:
		h.draw_line(Vector2(32,line),Vector2(1568,line),Metal.BRASS if line in [9,891] else Metal.OXIDE,1.5)
	if limit>0.:
		var thumb = maxf(48.,view.size.y*view.size.y/(limit+view.size.y))
		h.draw_rect(Rect2(1552,view.position.y,4,view.size.y),Kit.LINE)
		h.draw_rect(Rect2(1550,view.position.y+(view.size.y-thumb)*y/limit,8,thumb),Kit.BRASS)
	if related:
		Kit.label(h,b.festival.rows[b.festival.selected].text,80,148,1440,26,h.GOLD,true)
		Kit.label(h,"共 %d 张   ·   选择卡牌查看详情"%items.size(),80,197,1440,21,Kit.SUB,true)
		Metal.trim_line(h,221,60,1480,Kit.LINE)
	elif cards:
		filters(h,items.size())
		if items.is_empty(): h.gallery_filter.empty_state(h,view)
	else:
		b.festival.tabs(h,b)
		for i in b.treasure_groups.size():
			var name = ["全部","通用","契约"][i] if i<3 else h.H.ALL[i-3].race
			var r = Rect2(54+i*136,176,130,52)
			b.index_button(h,"treasure_group_"+str(i),r,name,i==b.treasure_filter,45 if i>=3 else 0)
			if i>=3: h.profession_crest(i-3,r.position+Vector2(10,5),41)
		Metal.trim_line(h,289,60,1480,Kit.LINE)
		if items.is_empty():b.festival.empty_state(h)
	var target = str(over)
	if target!=hovering:
		hovering=target
		preview_at=h.rules.elapsed+.25
	if over != null and (h.m.touch.is_holding() or h.rules.elapsed>=preview_at):
		preview(h,over,anchor,cards)


func preview(h,k,anchor,cards):
	var pos = Vector2(anchor.end.x+22 if anchor.get_center().x<800 else anchor.position.x-416,clampf(anchor.get_center().y-211,249,437))
	var stage = h.festival_view.stage
	Kit.panel(h,Rect2(pos,Vector2(394,427)))
	if cards:
		h.full_card(k,Rect2(pos+Vector2(91,18),Vector2(212,278)),true,1.,true)
	else:
		stage.showcase(h,k,pos+Vector2(197,133),184,true)
		stage.center(h,F.SIGNS[k][0],pos+Vector2(197,267),349,26,Kit.GOLD)
	var copy = D.card_caption(k) if cards else h.rules.effect_text(stage.description(k))
	h.rules.draw(h,copy,Rect2(pos+Vector2(17,305),Vector2(360,106)),21,false,true)


func treasure_detail(h,k):
	var stage = h.festival_view.stage
	var grade = stage.rank(k)
	stage.showcase(h,k,Vector2(430,473),398,true)
	Kit.label(h,F.SIGNS[k][0],766,332,667,46,Kit.GOLD,false,true)
	var kind = "契约" if k in F.CONTRACT else stage.category(k)
	Kit.label(h,stage.RARITY[grade]+"    ·    "+kind,766,399,667,26,Color(D.TINT[grade]))
	Metal.trim_line(h,440,766,657,h.EDGE)
	# The animated treasure is a child sprite drawn above the HUD. Keep
	# definitions in the text column, off both the sprite and the rule.
	var tip={}
	var body=Rect2(766,490,657,270)
	var bottom=h.rules.draw(h,h.rules.effect_text(stage.description(k)),body,29,true,false,null,tip)
	if tip:
		var label=tip.label
		var term=h.rules.glossary_term(label)
		var height=h.rules.note_height(label,420,18)
		var x=clampf(tip.hit.get_center().x-210,body.position.x,body.end.x-420)
		var y=bottom+24 if bottom+24+height<=874 else body.position.y-24-height
		h.rules.draw_note(h,label,term,Rect2(x,y,420,height),18)
