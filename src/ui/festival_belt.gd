extends RefCounted
## Item icons are read-only. The separate consumable still needs confirmation.
const Icons=preload("res://src/ui/festival_icons.gd")
const K=preload("res://src/ui/command_theme.gd")
const F=preload("res://data/festival.gd")
const FLASK=["小治疗药剂","英雄恢复 4 生命，使用后消耗一瓶。",1,0,0]
const CENTER=Vector2(800,86)
const DURATION=1.12
var overflow=Rect2()
var expanded=false
var expanded_ids=[]
var answers=preload("res://src/ui/festival_answers.gd").new()
var items={}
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
	if not flashes.has(id):flashes[id]=[]
	var times=flashes[id]
	if times.is_empty() or times.back()>=0.:times.append(-1.)

func radiance(id,now):
	var level=0.
	for start in flashes.get(id,[]):
		if start<0.:continue
		var age=now-start
		level=maxf(level,smoothstep(0.,.22,age)*(1.-smoothstep(.29,DURATION,age)))
	return level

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
	items=F.inventory(f)
	var passive=items.keys()
	var list=passive+actives
	var gap=13 if passive and actives else 0
	var cramped=list.size()>16
	var w=minf(54.,((681. if cramped else 735.)-gap)/maxi(1,list.size()))
	strip=Rect2(CENTER-Vector2((list.size()*w+gap)*.5,21),Vector2(list.size()*w+gap,42))
	overflow=Rect2(strip.end.x+8,strip.position.y,44,42) if cramped else Rect2()
	if not cramped:expanded=false
	expanded_ids=passive if expanded else []
	for i in list.size():
		var x=strip.position.x+i*w+(gap if i>=passive.size() else 0)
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
	for id in items:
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
	var entry=items[id] if not active else {"cost":"","gain":FLASK[1],"loss":"","name":FLASK[0]}
	var cost=entry.cost
	var effect=h.rules.effect_text(entry.gain)
	var lines=h.rules.lines(effect,312,20) if effect else []
	var loss=h.rules.effect_text(entry.loss)
	var rows=h.rules.lines(loss,312,20).size() if loss else 0
	var extra=""
	var hint=""
	if cost:
		if cost not in f.curses:hint="代价已暂时压制"
		elif cost in f.get("v",{}).get("hex",{}).get("trigger",{}):hint="本战已触发代价"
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
	var rect=Rect2(1225,72,352,85+28*(lines.size()+rows+details.size()+notes.size()))
	K.panel(h,rect,K.GOLD if active else K.TEAL)
	K.label(h,entry.name,1245,111,212,24,K.GOLD,false,true)
	K.label(h,"药剂" if id=="flask" else ("契约" if id==cost else "宝物"),1486,109,70,18,K.TEAL,true)
	h.draw_line(Vector2(1246,124),Vector2(1556,124),K.LINE,1.)
	if effect:h.rules.draw(h,effect,Rect2(1245,131,312,28*lines.size()),20,false,false,K.SUCCESS)
	if loss:h.rules.draw(h,loss,Rect2(1245,131+28*lines.size(),312,28*rows),20,false,false,K.DANGER)
	var y=151+28*(lines.size()+rows)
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
	var cost=items[id].cost if not active else ""
	var charge=maxf(radiance(id,m.tick),radiance(cost,m.tick) if cost else 0.)
	var tint=K.DANGER if cost else K.GOLD if active else K.TEAL
	var lift=0. if m.profile.reduced_motion else charge
	var intensity=maxf(.62 if hot else 0.,charge)
	if intensity>0.:
		var radius=31.+lift*13.
		h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,Color(tint,.96*intensity))
		h.draw_circle(p,19,Color(tint,.28*intensity))
		h.draw_arc(p,20.+lift*4,0,TAU,40,Color(tint.lerp(K.CREAM,charge),.87*intensity),1.8,true)
		if lift>0.:
			for j in 4:
				var ray=Vector2.from_angle(j*PI*.5+PI*.25+lift*.3)
				h.jewel(p+ray*(19.+10.*lift),1.5+2.1*lift,Color(K.CREAM,lift))
	size*=1.+.18*lift+(.09 if hot and not m.profile.reduced_motion else 0.)
	var light=Color(1.+lift*.65,1.+lift*.65,1.+lift*.48)
	if not active:
		Icons.holding(h,items[id],p,size,light)
		if cost and cost not in f.curses:h.draw_line(p+Vector2(-11,9),p+Vector2(11,-9),K.GOLD,3.,true)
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
		var times=flashes[id]
		if times.back()<0.:
			times[-1]=m.tick+delay
			if not m.profile.reduced_motion:delay=minf(.35,delay+.085)
		while times and m.tick-times.front()>=DURATION:times.pop_front()
		if times.is_empty():flashes.erase(id)
	layout(f)
	if cells.is_empty():return
	# One slim rail between the health globe and the first rank of units.
	var edge=strip.grow_individual(6,-2,6,-2)
	K.Metal.cut(h,edge,11,Color("061625dc"))
	h.draw_line(edge.position+Vector2(11,1),Vector2(edge.end.x-11,edge.position.y+1),Color("8bddff94"),1.3,true)
	for x in [edge.position.x,edge.end.x]:h.jewel(Vector2(x,CENTER.y),3.5,K.BRASS)
	if actives and items:h.jewel(Vector2(cells[actives[0]].position.x-6.5,CENTER.y),3.5,K.GOLD)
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
