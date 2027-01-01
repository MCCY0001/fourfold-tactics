extends RefCounted
const R=preload("res://src/app/festival_run.gd")
const C=R.Contracts
const F=R.F
const K=preload("res://src/ui/command_theme.gd")
const Art=preload("res://src/ui/festival_sigil.gd")
const Spring=preload("res://assets/festival/spring.png")
const LILAC=Color("e9afff")
const RED=Color("fb738e")
var start=-100.
var played=-1
var fly={}
var chosen=-1
var dragged=-1

static func rune(h,p,r,tint,t):
	h.draw_arc(p,r,0,TAU,120,Color(tint,.5),2.,true)
	h.draw_arc(p,r*.86,0,TAU,120,Color(tint,.27),1.,true)
	for j in 12:
		var k=t+TAU*j/12
		var a=Vector2.from_angle(k)
		var b=a.orthogonal()
		h.draw_polyline(PackedVector2Array([p+a*r*.76-b*7,p+a*r*.96,p+a*r*.76+b*7]),Color(tint,.72),2.,true)
		h.jewel(p+a*r,4,tint)

func chest(h,v,r):
	var s=v.stage
	var o=r.dark
	var tier=o.tier
	var reduced=h.m.profile.reduced_motion
	var t=100. if reduced else h.m.tick-start
	var tint=[Color("af76fd"),Color("dc60a7"),Color("f75176")][tier]
	s.backdrop(h,r.host)
	h.draw_rect(K.SHEET,Color("14081fd4"))
	var point=Vector2(800,478)
	s.glow(h,point,547,tint,.6)
	var title=C.NAMES[tier] if o.source=="暗层" else o.source
	s.center(h,title,Vector2(800,152),645,39,K.GOLD)
	if o.source=="禁忌传承":s.center(h,F.Hex.LINEAGE[r.race],Vector2(800,198),1130,21,LILAC)
	var u=clampf(t/1.3,0.,1.) if o.open else .0
	if not o.open or t<1.7:
		if tier==2 or u>.5:rune(h,point,258,tint,.0 if reduced else h.m.tick*.14)
		var lid=clampf((u-.77)*5.,0.,1.)
		var shake=0. if reduced else sin(t*71.)*(1.-lid)*u*13
		var at=point+Vector2(shake,-lid*34)
		s.glow(h,at,310+84*u,tint)
		s.loot(h,12 if lid<.75 else 13,at,424-lid*18)
		h.draw_circle(at,160,Color(tint,.13))
		for j in [-1,1]:
			var offset=Vector2(0,255*lid*j)
			Art.chain(h,at+Vector2(-160,-98*j)+offset,at+Vector2(154,91*j)+offset,tint,1.-lid)
		for j in 16:
			var ray=Vector2.from_angle(j*TAU/16+.33)
			var dist=46+minf(1.,3.*u)*47
			h.draw_polyline(PackedVector2Array([at+ray*23,at+ray*dist*.62+ray.orthogonal()*6,at+ray*dist]),Color(tint,.54+.39*u),2,true)
		if lid<.95:Art.draw(h,["abyss","toll","scar"][tier],at,121+u*38,Color(1,1,1,1.-lid))
		if lid:
			for j in 36:
				var a=Vector2.from_angle(-PI+j*PI/36.)
				h.draw_line(at+a*50,at+a*655*lid,Color(tint,.48*(1.-lid*.66)),4.,true)
		if not o.open:
			s.hit(h,"unlock",Rect2(565,266,470,415))
			s.center(h,"普通奖励已收下",Vector2(800,695),610,23,LILAC)
			v.button(h,"refuse","离开",537,757,211)
			v.button(h,"unlock","解开封印",776,757,282,true)
			return
	if t<1.3:
		if t>.69 and played==-1:
			h.m.sound.fx("clasp",-2.,.72)
			played=0
		v.button(h,"fastshadow","跳过动画",1310,112,201)
		return
	var seq=[]
	for i in 3:
		var entry=o.list[i]
		var item=entry.id
		if item=="rite":item=F.Hex.CARDS[entry.arg][0]
		elif item=="seal_card":item=r.cards.filter(func(a):return a.id==entry.arg[0])[0].k
		seq.append([i,0,item,0,0,{"rite":entry.arg if entry.id=="rite" else -1,"mod":entry.arg[1] if entry.id=="seal_card" else 0}])
	s.loot_scene.present(h,seq,r)
	for i in 3:
		var x=298+502*i
		var item=seq[i][2]
		var q=o.list[i]
		var card=item is int
		var w=clampf((t-1.3-.13*i)/.44,.0,1.)
		if not w:continue
		var pos=Vector2(800,655).lerp(Vector2(x,323),1.-pow(1.-w,3.))-Vector2(0,sin(w*PI)*98)
		var hot=h.mouse.distance_to(pos)<125
		var grade=maxi(s.rank(item),tier+1)
		if played<i+1 and not reduced:
			s.chime(h,grade,i)
			played=i+1
		s.glow(h,pos,165,tint,.97)
		s.aura(h,pos,126,grade,w)
		if q.id=="coins":s.loot(h,15,pos,153)
		elif card:s.loot_scene.rise(h,i,pos,157*(.4+.6*w),0,w,hot)
		else:s.emblem(h,item,pos,191*(.4+.6*w))
		if t<1.91:continue
		var rect=Rect2(x-219,458,438,255)
		K.panel(h,rect,tint if s.selected!=i else K.GOLD)
		s.center(h,q.label,Vector2(x,489),393,26,K.GOLD)
		var lines=h.card_lines(C.desc(r,q),343,19)
		for j in lines.size():s.center(h,lines[j],Vector2(x+19,527+j*24),345,19,K.CREAM)
		var seal=Vector2(x-159,639)
		Art.chain(h,Vector2(x-197,453),seal,tint)
		Art.draw(h,q.cost,seal,73)
		var warning=h.card_lines(F.CURSES[q.cost],304,18)
		for j in warning.size():v.line(h,warning[j],x-110,610+j*23,300,18,LILAC)
		v.line(h,"承担一场正赛后可净化" if tier==2 else F.Hex.duration(q.cost),x-110,688,303,17,RED)
		s.hit(h,"shadow:"+str(i),Rect2(x-220,201,440,517))
	s.loot_scene.render(h)
	if t>=1.91:
		v.button(h,"refuse","放弃交易",118,766,246)
		if s.selected>=0:v.button(h,"shadow_confirm:"+str(s.selected),"确认契约",656,766,288,true)

func spring(h,v,r):
	var s=v.stage
	var t=0. if h.m.profile.reduced_motion else h.m.tick
	h.draw_texture_rect(Spring,K.SHEET,false)
	h.draw_rect(K.SHEET,Color("04183243"))
	s.plate(h,"净化灵泉",Vector2(800,137),264,true)
	var p=Vector2(800,548)
	h.draw_set_transform(p,0,Vector2(1.,.33))
	rune(h,Vector2.ZERO,165,Color("83f7ed"),t*.23)
	for i in 4:
		var phase=fmod(t*.45+i*.25,1.)
		h.draw_arc(Vector2.ZERO,188+phase*280,0,TAU,144,Color("c9f9fd",.4*(1.-phase)),4.,true)
	h.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	v.Icons.portrait(h,r.race,p+Vector2(0,37),51)
	if chosen not in range(r.curses.size()):chosen=0 if r.curses else -1
	for i in r.curses.size():
		var cell=location(r,i)+Vector2(0,5*sin(t*1.85+i))
		var id=r.curses[i]
		if dragged==i:cell=h.mouse
		s.glow(h,cell,113,LILAC,1.)
		Art.draw(h,id,cell,109 if i==chosen else 86)
		if i==chosen:rune(h,cell,67,K.GOLD,t*.21)
		s.hit(h,"water:"+str(i),Rect2(cell-Vector2.ONE*60,Vector2.ONE*120))
	if chosen>=0:
		var id=r.curses[chosen]
		var allowed=F.Hex.unlocked(r,id) and (r.grant=="clean" or (R.Camp.here(r,"camp") and not r.activity))
		K.panel(h,Rect2(419,665,762,151),K.TEAL)
		s.center(h,F.Hex.text(id,r.get("terms",{}),F.CURSES),Vector2(800,702),718,22,LILAC)
		var cost="上限 %d → %d · 失去断桥契印"%[r.cap,r.cap+4] if id=="scar" else "净化后保留奖励"
		if not F.Hex.unlocked(r,id):cost="完成下一场正赛后可解除"
		elif not allowed:cost="本营地已完成活动"
		s.center(h,cost,Vector2(667,762),430,21,K.CREAM)
		v.button(h,"clean:"+str(chosen),"确认净化",910,734,229,true,false,allowed)
	else:s.plate(h,"泉水清澈 · 身上没有诅咒",Vector2(800,743),453)
	v.button(h,"back" if r.grant else "fire","返回",1295,789,228)

static func location(r,i):
	var x=i-(r.curses.size()-1)*.5
	return Vector2(800+x*163,299+absf(x)*32)

func animate(h,v):
	if not fly:return
	var t=(h.m.tick-fly.time)/(1.5 if fly.clean else 1.3)
	if t>1. or h.m.profile.reduced_motion:
		fly={}
		return
	var p=Vector2(800,404)
	var s=v.stage
	var tint=Color("7ffefb") if fly.clean else LILAC
	if fly.clean:
		p.y+=smoothstep(0.,.5,t)*108
		h.draw_texture_rect(Spring,K.SHEET,false,Color(1,1,1,1.-smoothstep(.72,1.,t)))
	else:p=p.lerp(Vector2(1360,43),smoothstep(.53,1.,t))
	var size=184*(1.-smoothstep(.46,.7,t) if fly.clean else 1.-.76*smoothstep(.54,1.,t))
	s.glow(h,p,258,tint,1.-t)
	if size>0:Art.draw(h,fly.id,p,size)
	if not fly.clean:
		for i in 2:
			var d=Vector2(125,42 if i else -42)*(1.-t)
			Art.chain(h,p-d,p+d,RED,1.-t)
	else:
		for i in 27:
			var a=Vector2.from_angle(i*TAU/27)
			var phase=smoothstep(.37,.98,t)
			if phase<.03 or phase>.97:continue
			h.jewel(p+a*phase*(240+i%4*37)-Vector2(0,phase*192),8*sin(PI*phase),K.GOLD if i%3==0 else tint)
		h.draw_arc(p,maxf(1.,385*t),0,TAU,96,Color(tint,1.-t),4.,true)

func handle(v,h,e):
	if v.page!="spring" or v.prompt!="":return false
	var r=h.m.profile.saga.run
	if not r:return false
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if dragged<0:return false
		h.mouse=e.position
		h.queue_redraw()
		return true
	if not (e is InputEventMouseButton or e is InputEventScreenTouch):return false
	if e.pressed:
		for i in r.curses.size():
			if e.position.distance_to(location(r,i))<62.:
				dragged=i
				chosen=i
				h.mouse=e.position
				h.queue_redraw()
				return true
	elif dragged>=0:
		dragged=-1
		if e.position.distance_to(Vector2(800,548))<140 and F.Hex.unlocked(r,r.curses[chosen]) and (r.grant=="clean" or (R.Camp.here(r,"camp") and not r.activity)):
			v.activate(h,"clean:"+str(chosen))
		return true
	return false
