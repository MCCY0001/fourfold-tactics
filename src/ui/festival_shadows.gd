extends RefCounted
const R=preload("res://src/app/festival_run.gd")
const C=R.Contracts
const F=R.F
const K=preload("res://src/ui/command_theme.gd")
const Icons=preload("res://src/ui/festival_icons.gd")
const Chest=preload("res://src/ui/festival_chest.gd")
const Spring=preload("res://assets/festival/spring.png")
const LILAC=Color("e9afff")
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

# One illustration per offer. The lower half is the cost of that reward.
static func offer(h,v,rect,label,reward,curse,tip):
	var mid=rect.get_center().x
	var top=rect.position.y
	var width=rect.size.x-40
	var left=mid-width*.5
	v.stage.center(h,label,Vector2(mid,top+32),width,26,K.SUCCESS)
	h.rules.effect(h,reward,Rect2(left,top+49,width,72),20,K.SUCCESS,tip)
	var split=Vector2(mid,top+128)
	h.draw_line(Vector2(left+8,split.y),Vector2(left+width-8,split.y),Color(K.BRASS,.56),1.,true)
	h.jewel(split,4,K.BRASS)
	var pair=curse.split(" · ",true,1)
	v.stage.center(h,"代价",Vector2(mid,top+158),width,22,K.DANGER)
	h.rules.effect(h,pair[1],Rect2(left,top+176,width,70),20,K.DANGER,tip)

func chest(h,v,r):
	var s=v.stage
	var o=r.dark
	var tier=o.tier
	var reduced=h.m.profile.reduced_motion
	var t=100. if reduced else h.m.tick-start
	var tint=[Color("af76fd"),Color("dc60a7"),Color("f75176")][tier]
	s.backdrop(h,r.host)
	h.draw_rect(K.SHEET,Color("14081fd4"))
	var point=Vector2(800,450)
	s.glow(h,point,547,tint,.6)
	var title=C.NAMES[tier] if o.source=="暗层" else o.source
	s.center(h,title,Vector2(800,152),645,39,K.GOLD)
	if o.source=="禁忌传承":s.center(h,F.Hex.LINEAGE[r.race],Vector2(800,198),1130,21,LILAC)
	if not o.open or t<Chest.DARK_RELEASE+.36:
		var elapsed=t if o.open else -1.
		var fade=smoothstep(Chest.DARK_RELEASE,Chest.DARK_RELEASE+.36,elapsed)
		Chest.draw(h,point+Vector2(0,fade*78),416.,true,elapsed,tint,1.-fade)
		if not o.open:
			s.hit(h,"unlock:0",Rect2(584,225,432,405))
			s.center(h,"普通奖励已收下",Vector2(800,695),610,23,LILAC)
			v.button(h,"refuse","离开",537,757,211)
			v.button(h,"unlock","解开封印",776,757,282,true)
			return
	if t<Chest.DARK_RELEASE:
		if t>.78 and played==-1:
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
	var tip={} if v.prompt=="" else null
	for i in 3:
		var x=298+502*i
		var item=seq[i][2]
		var q=o.list[i]
		var card=item is int
		var age=t-Chest.DARK_RELEASE-Chest.DARK_GAP*i
		var w=clampf(age/Chest.FLIGHT,.0,1.)
		if not w:continue
		var pos=point.lerp(Vector2(x,323),1.-pow(1.-w,3.))-Vector2(0,sin(w*PI)*74)
		var hot=h.mouse.distance_to(pos)<125
		var grade=0 if q.id=="coins" else s.rank(item)
		if played<i+1 and not reduced and t<Chest.DARK_READY:
			s.chime(h,grade,i)
			played=i+1
		Chest.arrival(h,pos,126,grade,age)
		if q.id=="coins":s.loot(h,15,pos,153)
		elif card:s.loot_scene.rise(h,i,pos,157*(.4+.6*w),0,w,hot)
		else:s.showcase(h,item,pos,191*(.4+.6*w),hot and t>=Chest.DARK_READY,1.-clampf(age/.75,0.,1.))
		if t<Chest.DARK_READY:continue
		var rect=Rect2(x-219,458,438,255)
		var over=s.hit(h,"shadow:"+str(i),Rect2(x-220,201,440,517))
		K.panel(h,rect,K.GOLD if s.selected==i else (K.BRASS if over else K.LINE))
		offer(h,v,rect,q.label,C.desc(r,q),F.CURSES[q.cost],tip)
		if s.selected==i:K.check_seal(h,rect.position+Vector2(26,28),13.)
	s.loot_scene.render(h)
	if t<Chest.DARK_READY:v.button(h,"fastshadow","跳过动画",1310,112,201)
	if t>=Chest.DARK_READY:
		v.button(h,"refuse","放弃交易",677,766,246)
		if s.selected>=0:v.button(h,"shadow_confirm:"+str(s.selected),"确认契约",1158,766,288,true)
		h.rules.effect_note(h,tip)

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
	var entries=F.inventory(r).values()
	for i in r.curses.size():
		var cell=location(r,i)+Vector2(0,5*sin(t*1.85+i))
		var id=r.curses[i]
		if dragged==i:cell=h.mouse
		s.glow(h,cell,113,LILAC,1.)
		Icons.holding(h,entries[entries.find_custom(func(a):return a.cost==id)],cell,109 if i==chosen else 86)
		if i==chosen:rune(h,cell,67,K.GOLD,t*.21)
		s.hit(h,"water:"+str(i),Rect2(cell-Vector2.ONE*60,Vector2.ONE*120))
	if chosen>=0:
		var id=r.curses[chosen]
		var allowed=F.Hex.unlocked(r,id) and (r.grant=="clean" or (R.Camp.here(r,"camp") and not r.activity))
		K.panel(h,Rect2(419,665,762,151),K.TEAL)
		h.rules.effect(h,F.curse_text(r,id).get_slice(" · ",1),Rect2(440,675,720,55),21,K.DANGER)
		var cost="上限 %d → %d · 失去断桥契印"%[r.cap,r.cap+4] if id=="scar" else "净化后保留奖励"
		if not F.Hex.unlocked(r,id):cost="完成下一场正赛后可解除"
		elif not allowed:cost="本营地已完成活动"
		s.center(h,cost,Vector2(667,762),430,21,K.CREAM)
		v.button(h,"clean:"+str(chosen),"确认净化",910,734,229,true,false,allowed)
	else:s.plate(h,"暂无可净化的代价",Vector2(800,743),453)
	v.button(h,"back" if r.grant else "fire","返回",1295,789,228)

static func location(r,i):
	var x=i-(r.curses.size()-1)*.5
	return Vector2(800+x*163,299+absf(x)*32)

func receive(m,r,cost):
	var entries=F.inventory(r).values()
	var index=entries.find_custom(func(a):return a.cost==cost)
	if index>=0:fly={"entry":entries[index],"index":index,"clean":false,"time":m.tick}

func cleanse(m,r,cost):
	receive(m,r,cost)
	if fly:fly.clean=true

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
	else:
		var index=mini(fly.index,14 if s.showing_map else 20)
		var id="cup:effects"+(":"+str(index) if index>0 else "")
		if not h.buttons.has(id):
			fly={}
			return
		p=p.lerp(h.buttons[id].get_center(),smoothstep(.53,1.,t))
	var size=184*(1.-smoothstep(.46,.7,t) if fly.clean else 1.-.76*smoothstep(.54,1.,t))
	s.glow(h,p,258,tint,1.-t)
	if size>0:Icons.holding(h,fly.entry,p,size)
	if fly.clean:
		for i in 27:
			var a=Vector2.from_angle(i*TAU/27)
			var phase=smoothstep(.37,.98,t)
			if phase<.03 or phase>.97:continue
			h.jewel(p+a*phase*(240+i%4*37)-Vector2(0,phase*192),8*sin(PI*phase),K.GOLD if i%3==0 else tint)
		h.draw_arc(p,maxf(1.,385*t),0,TAU,96,Color(tint,1.-t),4.,true)

func handle(v,h,e):
	if h.section!="setup" or v.stage.peeking or v.page!="spring" or v.prompt!="":return false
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
