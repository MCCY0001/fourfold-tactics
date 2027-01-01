extends RefCounted
## Item icons are read-only. The separate consumable still needs confirmation.
const Icons=preload("res://src/ui/festival_icons.gd")
const K=preload("res://src/ui/command_theme.gd")
const Gilt=preload("res://src/ui/festival_gilt.gd")
const F=preload("res://data/festival.gd")
const FLASK=["小治疗药剂","英雄恢复 4 生命，使用后消耗一瓶。",1,0,0]
const CENTER=Vector2(800,86)
const DURATION=.52
var overflow=Rect2()
var expanded=false
var expanded_ids=[]
var answers=preload("res://src/ui/festival_answers.gd").new()
var curses=[]
var strip=Rect2()
var cells={}
var actives=[]
var flashes={}
var pinned=""
var hover_id=""
var pointer=Vector2.INF
const INFO=Rect2(1255,150,324,244)
const CANCEL=Rect2(1271,319,123,60)
const APPLY=Rect2(1405,319,156,60)
var drinking=false
var reason=""
var preview=""
var captured=false

func clear():
	answers.reset()
	reset()
	pointer=Vector2.INF
	captured=false
	flashes.clear()
	expanded=false
	expanded_ids=[]
	cells.clear()
	actives.clear()
	strip=Rect2()

func flash(id):
	# Start on the first visible frame, even when the opening hand is still up.
	flashes[id]=-1.

func reset():
	pinned=""
	hover_id=""
	drinking=false
	preview=""
	reason=""

func layout(f):
	cells.clear()
	actives.clear()
	if f.potions or "flask" in flashes:actives.append("flask")
	curses=f.get("v",{}).get("hex",{}).get("all",f.get("curses",[]))
	var passive=f.signs+f.get("treasures",[])
	var list=passive+actives+curses
	var gap=13 if not passive.is_empty() and not actives.is_empty() else 0
	var extra=13 if curses and (passive or actives) else 0
	var cramped=list.size()>16
	var w=minf(54.,((681. if cramped else 735.)-gap-extra)/maxi(1,list.size()))
	strip=Rect2(CENTER-Vector2((list.size()*w+gap+extra)*.5,21),Vector2(list.size()*w+gap+extra,42))
	overflow=Rect2(strip.end.x+8,strip.position.y,44,42) if cramped else Rect2()
	if not cramped:expanded=false
	expanded_ids=passive+curses if expanded else []
	for i in list.size():
		var x=strip.position.x+i*w+(gap if i>=passive.size() else 0)+(extra if list[i] in curses else 0)
		cells[list[i]]=Rect2(x,strip.position.y,w,42)
	for i in expanded_ids.size():
		cells[expanded_ids[i]]=Rect2(469+55*(i%12),137+56*(i/12),54,54)

func visible_in(h):
	var m=h.m
	return m.screen=="battle" and not m.g.festival.is_empty() and (not m.g.festival.signs.is_empty() or not m.g.festival.get("treasures",[]).is_empty() or not m.g.festival.curses.is_empty() or m.g.festival.potions>0 or not flashes.is_empty()) and m.g.winner<0 and not (
		m.scenic or m.confirm or m.battle_settings or m.book or h.controls_open or h.mix_open or m.intro.active or
		m.opening_hand.active or m.story_view.panel!="" or m.choice_target>=0)

func handle(h,e):
	# Use the same logical viewport coordinates for hover and activation.
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		pointer=e.position
		if e is InputEventMouseMotion:pinned=""
	elif e is InputEventScreenTouch:pointer=Vector2.INF
	if not visible_in(h):return false
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and h.m.history.panel.has_point(e.position):
		if e.pressed:reset()
		captured=false
		return false
	if not drinking and answers.input(h.m,e):return true
	if e is InputEventKey:
		if expanded and e.pressed and e.keycode==KEY_ESCAPE:expanded=false;reset();return true
		if not drinking and (pinned=="" or e.keycode!=KEY_ESCAPE):return false
		if e.pressed and e.keycode==KEY_ESCAPE:reset()
		return true
	if not (e is InputEventMouseButton or e is InputEventScreenTouch):return drinking
	if e is InputEventScreenTouch and e.index!=0:return drinking
	if not e.pressed:
		var block=captured
		captured=false
		return block or drinking
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:
		if not drinking:return false
		if e.button_index==MOUSE_BUTTON_RIGHT:reset()
		return true
	var m=h.m
	var g=m.g
	if m.dragging:return false
	if overflow.has_point(e.position):
		captured=true
		reset()
		expanded=not expanded
		return true
	for id in g.festival.signs+g.festival.get("treasures",[])+curses:
		if cells.get(id,Rect2()).has_point(e.position):
			captured=true
			var toggle=id!=pinned
			reset()
			if toggle and e is InputEventScreenTouch:pinned=id
			return true
	pinned=""
	if expanded:
		expanded=false
		captured=true
		return true
	if cells.get("flask",Rect2()).has_point(e.position):
		if g.festival.potions<=0:return true
		captured=true
		reset()
		if g.side==0 and m.wait<=0 and not m.dragging:
			drinking=true
			var probe=g.preview_copy()
			var before=g.heroes[0].hp
			if probe.act("potion"):
				preview="生命  %d → %d"%[before,probe.heroes[0].hp]
			else:reason="生命已满或有待完成动作"
		return true
	if not drinking:return false
	captured=true
	if APPLY.has_point(e.position) and preview!="":
		m.command("potion")
		reset()
	elif CANCEL.has_point(e.position) or not INFO.has_point(e.position):reset()
	return true

func effect_lines(h,description):
	var lines=[]
	var rest=description
	while not rest.is_empty():
		var line=h.card_lines(rest,312,20)[0]
		while line.length()>1 and h.reading.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x>312:
			line=line.left(line.length()-1)
		lines.append(line)
		rest=rest.substr(line.length())
	return lines

func tooltip(h,g,id):
	var f=g.festival
	var active=id in actives
	var data=F.Hex.text(id,f.get("v",{}).get("hex",{}).get("terms",{}),F.CURSES).split(" · ") if id in curses else FLASK if id=="flask" else (F.SIGNS[id] if f.has("v") or id in f.get("treasures",[]) else F.LEGACY_SIGNS.get(id,F.OLD.get(id)))
	if not data:return
	var effect=h.rules.effect_text(data[1])
	var lines=h.rules.lines(effect,312,20)
	var extra=""
	var hint=""
	if id in curses:
		extra=F.Hex.duration(id)
		if id not in f.curses:hint="已暂时压制"
		elif id in f.get("v",{}).get("hex",{}).get("trigger",{}):hint="本战已触发"
	if active:extra="持有 %d 瓶"%f.potions
	if id=="blood" and f.has("v") and f.v.paid>0:
		extra="下次普攻　汲取 %d"%f.v.paid
	if id=="drain" and f.has("v") and f.v.discount>0:
		extra="下次血契最多少付 %d 点生命"%f.v.discount
	if id in f.get("treasures",[]):
		if id in F.Auto.EVERY:extra="进度  %d / %d"%[f.counters.get(id,0),F.Auto.EVERY[id]]
		elif id=="wake":extra="已储存  %d / 2"%f.counters.get(id,0)
		elif id in F.Auto.EACH_TURN:
			if f.used_treasures.get(id,-1)==g.turn:extra="本回合已触发"
		elif id in f.used_treasures:extra="本战已触发"
	var details=effect_lines(h,extra)
	var notes=effect_lines(h,hint)
	var rect=Rect2(1225,72,352,85+28*(lines.size()+details.size()+notes.size()))
	K.panel(h,rect,K.GOLD if active else K.TEAL)
	K.label(h,data[0],1245,111,212,24,K.GOLD,false,true)
	K.label(h,"药剂" if id=="flask" else ("诅咒" if id in curses else "宝物"),1486,109,70,18,K.TEAL,true)
	h.draw_line(Vector2(1246,124),Vector2(1556,124),K.LINE,1.)
	h.rules.draw(h,effect,Rect2(1245,131,312,28*lines.size()),20)
	var y=151+28*lines.size()
	for line in details:
		K.label(h,line,1245,y+3,312,19,K.ARMOR)
		y+=28
	for line in notes:
		K.label(h,line,1245,y+3,312,19,K.DANGER)
		y+=28

func draw_icon(h,id,r,active):
	var m=h.m
	var g=m.g
	var f=g.festival
	var p=r.get_center()
	var hot=hover_id==id or (drinking and id=="flask")
	var size=minf(37.,r.size.x-5)
	var lit=id in flashes and flashes[id]>=0. and flashes[id]<=m.tick
	var t=1.-(m.tick-flashes[id])/DURATION if lit else 0.
	var tint=Color("ff57a3") if id in curses else K.GOLD if active else K.TEAL
	var lift=sin(t*PI) if lit and not m.profile.reduced_motion else 0.
	if lit or hot:
		h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2.ONE*39.,Vector2.ONE*78.),false,Color(tint,.9))
		h.draw_circle(p,19,Color(tint,.3))
		h.draw_arc(p,20.+lift*4,0,TAU,40,Color(K.CREAM,maxf(.35,t)),2.1,true)
		if lift>.08:
			for j in 6:h.jewel(p+Vector2.from_angle(j*TAU/6+t*.42)*(23+10*(1.-t)),3.7*lift,K.CREAM)
	size*=1.+.19*lift+(.09 if hot and not m.profile.reduced_motion else 0.)
	var light=Color(1.+lift*.85,1.+lift*.85,1.+lift*.7)
	if id in curses:
		Icons.Sigil.draw(h,id,p,size,light if id in f.curses else Color("777383"))
		if id not in f.curses:h.draw_line(p+Vector2(-11,9),p+Vector2(11,-9),K.GOLD,3.,true)
		elif id in F.Hex.TEMP:
			h.draw_circle(p+Vector2(13,10),8,K.NAVY)
			K.label(h,"1",p.x+6,p.y+15,14,14,K.CREAM,true)
		if lit and not m.profile.reduced_motion:
			if id in ["toll","hunger","thirst","lament","greed","abyss","tracks","dues","offering","erosion","backbeat","spent","dusk"]:
				var at=Vector2(540,690) if id in ["spent","dusk"] else Vector2(800,673)
				h.draw_texture_rect(h.shadow_map,Rect2(at-Vector2.ONE*74,Vector2.ONE*148),false,Color("ca39ee",.69*t))
				for j in 5:
					var ray=Vector2.from_angle(TAU*j/5)
					h.draw_polyline(PackedVector2Array([at+ray*42,at+ray*28+ray.orthogonal()*9,at+ray*19,at+ray*8]),Color("fb7dff",t),2.,true)
		return
	if not active:
		if id in Gilt.IDS:Gilt.still(h,id,p,size,light)
		else:Icons.treasure(h,id,p,size,light)
		if id in f.get("counters",{}) and (r.size.x>=32 or expanded):
			K.badge(h,Rect2(p+Vector2(4,1),Vector2(23,21)),str(f.counters[id]),K.GOLD,16)
		return
	var uses=f.potions
	Icons.treasure(h,"salve",p-Vector2(2,1),size,light)
	var seal=p+Vector2(14,10)
	h.draw_circle(seal,10,K.NAVY)
	h.draw_circle(seal,10,K.BRASS if uses else K.DANGER,false,1.3,true)
	K.label(h,str(uses),seal.x-10,seal.y+5,20,15,K.GOLD if uses else K.DANGER,true,true)

func draw(h):
	if not visible_in(h):
		reset()
		return
	var m=h.m
	var g=m.g
	var f=g.festival
	var delay=0.
	for id in flashes.keys():
		if flashes[id]<0:
			flashes[id]=m.tick+delay
			if not m.profile.reduced_motion:delay=minf(.35,delay+.085)
		elif m.tick-flashes[id]>=DURATION:flashes.erase(id)
	layout(f)
	if cells.is_empty():return
	# One slim rail between the health globe and the first rank of units.
	var edge=strip.grow_individual(6,-2,6,-2)
	K.Metal.cut(h,edge,11,Color("061625dc"))
	h.draw_line(edge.position+Vector2(11,1),Vector2(edge.end.x-11,edge.position.y+1),Color("8bddff94"),1.3,true)
	for x in [edge.position.x,edge.end.x]:h.jewel(Vector2(x,CENTER.y),3.5,K.BRASS)
	var passive=f.signs or f.get("treasures",[])
	if actives and passive:h.jewel(Vector2(cells[actives[0]].position.x-6.5,CENTER.y),3.5,K.GOLD)
	if curses and not expanded and (actives or passive):h.jewel(Vector2(cells[curses.front()].position.x-6.5,CENTER.y),3.5,K.GOLD)
	if overflow.size.x:
		K.panel(h,overflow,K.BRASS)
		K.label(h,"×" if expanded else "…",overflow.position.x,CENTER.y+7,44,22,K.GOLD,true)
	if expanded:K.panel(h,Rect2(452,120,696,32+56*ceili(expanded_ids.size()/12.)),K.BRASS)
	hover_id=pinned
	if not m.dragging and pointer.is_finite():
		for id in cells:
			if cells[id].has_point(pointer):hover_id=id
	for id in cells:draw_icon(h,id,cells[id],id in actives)
	if not drinking:
		if hover_id in cells:tooltip(h,g,hover_id)
		else:answers.draw(h)
		return
	K.panel(h,INFO)
	K.label(h,FLASK[0],1272,185,171,24,K.GOLD,false,true)
	K.label(h,"%d 瓶"%f.potions,1443,183,119,18,K.ARMOR,true)
	h.rules.draw(h,FLASK[1],Rect2(1272,202,290,72),19)
	K.label(h,reason if reason else preview,1267,303,298,19,K.TEAL if reason=="" else K.DANGER,true,true)
	K.field(h,CANCEL,false,false)
	K.label(h,"取消",1271,357,123,21,K.SUB,true)
	if preview:K.primary(h,APPLY,"饮用",false,false,23)
	else:
		K.field(h,APPLY,false,false)
		K.label(h,"饮用",1405,357,156,22,K.QUIET,true)
