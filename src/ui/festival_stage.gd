extends RefCounted
## Presentation only. A reveal never rolls, grants or writes an item.
const R = preload("res://src/app/festival_run.gd")
const S = R.S
const F = R.F
const D = F.DB
const H = preload("res://data/heroes.gd")
const K = preload("res://src/ui/command_theme.gd")
const G = R.G
const WORLD = preload("res://assets/festival/world_art.png")
const CAMP = preload("res://assets/festival/camp_art.png")
const SHOP = preload("res://assets/festival/shop_art.png")
const Icons = preload("res://src/ui/festival_icons.gd")
const RARITY = ["常规","精良","珍稀","传奇","荣耀"]
const ICONS = {"banner":8,"anchor":9,"scroll":10,"supply":15,"trail":9,"torch":8,"watch":11,"oath":14}
const RANKS = {"banner":3,"anchor":2,"scroll":4,"supply":0,"trail":1,"torch":1,"watch":1,"oath":3,"edition":4}
const NODE = {"market":15,"smith":1,"trial":14,"contract":3,"event":10,"supply":8,"clean":11,"forge":1,"study":9,"clinic":11}
const TERRAIN = ["草丛隐蔽","薄冰截停","火口灼伤","魂火治疗","王旗减伤","矿轨滑行","鼓位增伤","镜门传送"]
var selected=-1
var part=0
var opened_at=-100.
var sounded=-1
var flight={}
var reveal_log=[]
const Gilt=preload("res://src/ui/festival_gilt.gd")
var gilt=Gilt.new()

static func rank(item):
	if item is int: return D.CARDS[item].rank
	if item in RANKS:return RANKS[item]
	for race in F.HERO:
		if item==F.HERO[race][1]:return 4
	return 2

static func icon(item):
	for race in F.HERO:
		if item in F.HERO[race].slice(0,2):return race
	return ICONS.get(item,10)

static func tile(h,tex,id,rows,rect,shade=1.):
	var cell=tex.get_size()/Vector2(4,rows)
	h.draw_texture_rect_region(tex,rect,Rect2(Vector2(id%4,id/4)*cell,cell),Color(shade,shade,shade))

static func loot(h,id,pos,size):
	Icons.loot(h,id,pos,size)

static func center(h,t,pos,w,size=22,tint=K.CREAM):
	K.label(h,t,pos.x-w*.5,pos.y+size*.32,w,size,tint,true,size>=24)

static func plate(h,t,pos,w,lit=false):
	var box=Rect2(pos-Vector2(w*.5,21),Vector2(w,42))
	h.draw_rect(box,Color("091829f6"))
	K.edge(h,box,K.TEAL if lit else K.BRASS,8,1.5)
	Icons.label(h,t,pos.x-w*.5+6,pos.y+7,w-12,20,K.TEAL if lit else K.GOLD,true)

static func hit(h,id,box):
	h.buttons["cup:"+id]=box
	return box.has_point(h.mouse)

static func glow(h,pos,radius,tint,amount=1.):
	var extent=Vector2.ONE*radius*1.3
	h.draw_texture_rect(h.shadow_map,Rect2(pos-extent,extent*2.),false,Color(tint,minf(.85,.56*amount)))

static func backdrop(h,realm):
	# A continuous scenic crop of this venue, underneath the route.
	var cell=WORLD.get_size()/Vector2(4,2)
	var top=Vector2(realm%4,realm/4)*cell+Vector2(0,cell.y*.14)
	h.draw_texture_rect_region(WORLD,K.SHEET,Rect2(top,Vector2(cell.x,cell.x*.5625)),Color(.41,.44,.52))
	h.draw_rect(K.SHEET,Color("081b3090"))

static func emblem(h,item,pos,size):
	if item in Gilt.IDS:Gilt.still(h,item,pos,size)
	else:loot(h,icon(item),pos,size)

static func name_of(item,r):
	if item is int:return D.CARDS[item].n
	if item=="edition":return F.HERO[r.race][4]
	if item=="scroll":return "王庭行军令"
	if item=="supply":return "军需嘉奖 × 3"
	return F.SIGNS[item][0]

static func description(item):
	if item is int:return " · ".join(F.tags(item))
	if item=="edition":return F.EXTRAS[3]
	if item=="scroll":return D.CARDS[23].n+" · "+F.EXTRAS[4]
	if item=="supply":return "带到本届市集与营地"
	return F.SIGNS[item][1]

func start(h):
	opened_at=h.m.tick
	sounded=-1
	selected=-1
	part=0
	reveal_log.clear()

func skip():
	opened_at=-100.

func pickup(h,item,pos):
	if not h.m.profile.reduced_motion:flight={"time":h.m.tick,"item":item,"from":pos}

func header(h,v,r):
	h.draw_rect(Rect2(0,0,1600,93),Color("061426ed"))
	h.draw_line(Vector2(0,92),Vector2(1600,92),K.BRASS,2)
	K.button(h,"prev",Rect2(21,18,122,56),"返回")
	tile(h,h.PORTRAITS,r.race,4,Rect2(161,8,77,77))
	v.line(h,H.ALL[r.race].name,257,54,103,23,K.GOLD)
	Icons.stats(h,r,399,46)
	v.line(h,"正赛   %d / %d"%[r.stage,r.length],785,54,200,23,K.GOLD)
	h.road.marks(h,r.race,Vector2(177,68),14)
	v.button(h,"deck","出战 %d · 备牌 %d"%[R.active(r).size(),r.cards.size()-R.active(r).size()],1004,18,202)
	v.button(h,"effects","祝福与宝物",1221,18,172)
	v.button(h,"leave","退出本届",1408,18,166)
	if not flight.is_empty():
		var t=clampf((h.m.tick-flight.time)/.55,0.,1.)
		var pos=flight.from.lerp(Vector2(1100 if flight.item is int else 1300,52),t)
		pos.y-=sin(PI*t)*140
		var w=110.-70*t
		if flight.item is int:h.full_card(flight.item,Rect2(pos-Vector2(w/2,w*.667),Vector2(w,w*1.333)),true,1.,true)
		else:emblem(h,flight.item,pos,w)
		if t>=1.:flight={}

func show(h,v,r):
	if h.m.profile.reduced_motion: skip()
	if v.page=="effects":v.effects(h,r)
	elif v.page=="deck":
		h.draw_texture_rect(CAMP,K.SHEET,false)
		h.draw_rect(K.SHEET,Color("051323da"))
		v.workshop(h,r)
	elif v.page=="store": shop(h,v,r)
	elif v.page=="fire": camp(h,v,r)
	elif r.phase in ["gift","boon"] or (r.phase=="reward" and r.opened):
		backdrop(h,r.host if r.visited.is_empty() else r.visited.back())
		rewards(h,v,r)
	else:map(h,v,r)
	header(h,v,r)

static func coord(i,n):
	if n<=5:return Vector2(148+i*(848./(n-1)),368+(-1 if i%2 else 1)*79)
	return Vector2(165+272*(i if i<4 else 7-i),250 if i<4 else 491)

func map(h,v,r):
	var pending=r.phase=="reward"
	var waiting=r.phase=="camp" and r.branch==""
	var live=r.phase=="battle"
	var node=r.matchup if pending or live else r.route[r.choice]
	backdrop(h,node.realm)
	var now=r.stage-int(pending or live and r.trial)
	var order=r.visited.duplicate()
	if r.stage<r.length and (not pending or r.trial):order.append(r.route[r.choice].realm)
	for i in 8:
		if i!=r.host and i not in order and order.size()<r.length-1:order.append(i)
	if order.size()<r.length:order.append(r.host)
	v.line(h,"方境 %d 年    /    %s主办     ·     %s"%[r.year,G.THEMES[r.host],S.PLAN[r.length][now][0]],58,145,974,26,K.GOLD)
	for i in range(1,r.length):
		var a=coord(i-1,r.length)
		var b=coord(i,r.length)
		h.draw_line(a,b,K.NAVY,14,true)
		h.draw_dashed_line(a,b,K.GOLD if i<=now else K.QUIET,5,11,true,true)
		if i in S.TRIAL[r.length]:
			var alt=(a+b)*.5+Vector2(0,82 if a.y<350 else -82)
			for p in [a,b]:
				h.draw_dashed_line(p,alt,K.TEAL if i==r.stage else K.BRASS,3,7,true,true)
			h.draw_circle(alt,24,K.NAVY)
			loot(h,9,alt,44)
	for i in r.length:
		var pos=coord(i,r.length)
		var active=i==now
		var size=150 if active else (106 if r.length>4 else 140)
		var rect=Rect2(pos-Vector2.ONE*size*.5,Vector2.ONE*size)
		if active:glow(h,pos,124,K.GOLD)
		Icons.emblem(h,order[i],pos,size,active,i<r.stage,i>now)
		if active:
			Icons.portrait(h,r.race,pos-Vector2(size*.39,size*.36),25.)
		if i==r.length-1:loot(h,14,pos+Vector2(size*.35,-size*.37),57)
		plate(h,str(i+1)+" · "+G.THEMES[order[i]],pos+Vector2(0,size*.5+16),175,active)
		if active and not pending and not live and r.branch=="":hit(h,"route:"+str(r.choice),rect)
	K.panel(h,Rect2(1118,124,445,730))
	if pending:
		v.line(h,"试炼成功" if r.trial else "正赛第 %d 胜"%r.stage,1153,194,354,34,K.GOLD)
		v.line(h,Icons.MONEY+"+%d"% (6 if r.trial else 4),1154,252,345,26,K.TEAL)
		v.details(h,"卡牌三选一   /   "+S.BONUS[S.bonus(r)],1154,309,361)
		var chest=Vector2(822,683)
		glow(h,chest,210,K.GOLD,1.3)
		loot(h,12,chest,282)
		hit(h,"chest",Rect2(673,544,300,290))
		plate(h,"轻触宝箱 · 开启",Vector2(822,843),240,true)
		var f=r.fights.back()
		v.line(h,"生命 %d → %d    ·    %d 轮"%[f.start,f.hp,f.round],1154,442,362,22)
		v.details(h,"  /  ".join(f.log.slice(-4)),1154,504,350)
		return
	var rank=R.tier(r)
	var road=F.path(node.rival,node.lane)
	var pressure=S.pressure(r)
	v.line(h,G.THEMES[node.realm]+"   ·   "+TERRAIN[node.realm],1150,179,389,26,K.GOLD)
	tile(h,h.PORTRAITS,node.rival,4,Rect2(1151,208,99,99))
	v.line(h,H.ALL[node.rival].name+"  ·  强度 "+str(rank),1270,243,265,24,K.TEAL)
	v.line(h,"生命 %d    护甲 %d"%[mini(30,12+2*rank),maxi(0,rank-9)],1270,287,265)
	v.line(h,road.tag,1152,356,375,24,K.GOLD)
	v.details(h,road.goal,1152,395,374)
	v.details(h,"敌方祝福    "+(F.effects(R.enemy_signs(rank)) if rank>1 else "无"),1152,491,374)
	v.details(h,pressure,1152,584,374)
	var gain=S.BONUS["trial" if r.trial else S.PLAN[r.length][r.stage][1]]
	if r.length==8 and r.stage in [4,5]:gain+=" · "+H.ALL[r.foreign].name+" "+F.TRACKS[r.foreign][0]
	v.line(h,"胜利   /   "+gain,1152,695,375,21,K.TEAL)
	if not live and r.branch=="":
		for j in r.route.size():
			var target=r.route[j]
			v.button(h,"route:"+str(j),G.THEMES[target.realm]+" · "+H.ALL[target.rival].name,57+310*j,640,293,false,j==r.choice)
		if r.route.size()>1:v.line(h,"选定支路后锁定下一境",699,677,347,20,K.SUB)
	if waiting:
		var options=S.places(r)
		for j in options.size():
			var id=options[j]
			var p=Vector2(182+338*j,771)
			h.draw_line(Vector2(203+310*r.choice,698),p,K.BRASS,2,true)
			glow(h,p,83,K.TEAL)
			loot(h,NODE[id],p,96)
			plate(h,S.TRIAL[r.length].get(r.stage,"试炼") if id=="trial" else S.NAMES[id],p+Vector2(0,65),216)
			hit(h,"trial" if id=="trial" else "branch:"+id,Rect2(p-Vector2(113,54),Vector2(226,144)))
		v.button(h,"branch:camp","跳过支路 · 回营",1149,758,381)
	elif r.phase=="camp":
		v.button(h,"fire","篝火营地",68,774,268,true)
		if r.branch=="market":v.button(h,"store","巡游商铺",371,774,268)
		if r.branch in ["event","contract"] and not r.event:v.button(h,"event_tab","查看契约",371,774,268)
		if r.tried and not r.fights.back().win:v.line(h,"试炼未过 · 保留当前生命，未获得奖励",66,719,721,23,K.DANGER)
	if not waiting:v.button(h,"resume" if live else "fight:"+str(r.choice),"继续本战" if live else "进入战斗",1150,758,380,true)

static func group(r,i):
	var items=r.offers[i].duplicate() if r.phase=="reward" else [r.offers[i]]
	if r.phase=="reward" and S.bonus(r)=="pair":
		items.append([F.HERO[r.race][1],"banner","anchor"][i])
	return items

static func schedule(r):
	var seq=[]
	var clock=.15
	for i in 3:
		var items=group(r,i)
		for j in items.size():
			var item=items[j]
			var quality=rank(item)
			if quality>=3:clock+=.055
			seq.append([i,j,item,quality,clock])
			clock+=[.068,.076,.092,.135,.17][quality]
	return seq

func chime(h,quality,index):
	reveal_log.append([index,quality,h.m.tick])
	if quality<2:
		h.m.sound.fx("clasp" if quality==0 else "card",-8.,1.+quality*.16)
	else:
		h.m.sound.fx("reveal",[-9.,-9.,-6.,-2.,1.][quality],[1.,1.,1.35,1.08,.88][quality])
		if quality==4:h.m.sound.fx("magic",-7.,1.16)

static func aura(h,p,r,q,t):
	var tint=Color(D.TINT[q])
	glow(h,p,r*(1.+q*.15),tint,.5+.24*q)
	if t>=1.:return
	if q>=1:glow(h,p,r*.76,K.GOLD,.52*(1.-t))
	if q>=2:h.draw_arc(p,r*(.44+t*.84),-PI,PI,64,Color(tint,.6*pow(1.-t,2.)),1.5,true)
	if q>=3:
		for j in 22:
			var dir=Vector2.from_angle(TAU*j/22+t*.37)
			var point=p+dir*r*(.51+.72*t+sin(25*j)*.19)
			var c=Color(tint.lightened(.38),1.-t)
			h.draw_circle(point,1.+1.8*sin(t*PI),c,true,-1,true)
			if q==4:
				h.draw_line(point-dir*19*(1.-t),point,c,1.,true)
				h.draw_line(point-Vector2.UP*5,point+Vector2.UP*5,c,1.,true)

func rewards(h,v,r):
	var gift=r.phase=="gift"
	var cards=r.phase=="reward"
	var short=cards and S.bonus(r)=="pair"
	var t=h.m.tick-opened_at
	var seq=schedule(r)
	var reduced=h.m.profile.reduced_motion
	if reduced:t=100.
	var opening=t<seq.back()[4]+.36
	var origin=Vector2(800,732)
	var title="起始祝福" if gift else ("选择牌包" if cards else S.BONUS[S.bonus(r)])
	if short:title="牌包与宝物 · 成套领取"
	center(h,title+"     /     三选一",Vector2(800,145),930,32,K.GOLD)
	if not gift:
		var lid=clampf(t/.19,0.,1.)
		glow(h,origin,161+30*lid,K.GOLD,1.2)
		loot(h,12 if lid<.42 else 13,origin-Vector2(0,sin(lid*PI)*17),245+30*sin(lid*PI))
		if t<.45:
			for j in 19:
				var a=Vector2.from_angle(PI*(1.12+j*.042))
				h.draw_line(origin,origin+a*420*lid,Color(K.GOLD,.62*(1.-t/.45)),6,true)
	var cue=-1
	for index in seq.size():
		var entry=seq[index]
		var i=entry[0]
		var j=entry[1]
		var item=entry[2]
		var q=entry[3]
		var age=t-entry[4]
		if age<0: continue
		if index>sounded and t<50. and age<.20:
			if cue<0 or q>=seq[cue][3]:cue=index
		sounded=maxi(sounded,index)
		var items=group(r,i)
		var midpoint=Vector2(292+508*i,353)
		var w=minf(222.,490./items.size())
		var gap=minf(205.,425./items.size())
		var offset=j-(items.size()-1)*.5
		var dest=midpoint+Vector2(gap*offset,absf(offset)*24)
		var focus=selected==i and j==part
		if focus:dest.y-=24
		var u=clampf(age/.34,0.,1.)
		var p=origin.lerp(dest,1.-pow(1.-u,3))-Vector2(0,sin(PI*u)*81)
		var size=w*(.56+.44*u+.12*sin(u*PI))
		var tint=Color(D.TINT[q])
		if item not in Gilt.IDS:aura(h,p,size*.69,q,clampf(age/.61,0.,1.))
		var box=Rect2(p-Vector2(size*.5,size*.666),Vector2(size,size*1.333))
		if item is int:
			h.draw_set_transform(p,offset*.085)
			h.full_card(item,Rect2(-box.size*.5,box.size),focus,1.,true)
			h.draw_set_transform(Vector2.ZERO)
		elif item in Gilt.IDS and selected<0 and v.prompt=="":
			gilt.draw(h,item,p,size*1.12,not opening and p.distance_to(h.mouse)<120,1.-clampf(age/.75,0.,1.))
		else:emblem(h,item,p,size*.91)
		if not opening:
			hit(h,"peek:%d:%d"%[i,j],Rect2(dest-Vector2(gap*.5,w*.67),Vector2(gap,w*1.34)))
			center(h,RARITY[q],Vector2(dest.x,526),100,18,tint)
	if cue>=0:chime(h,seq[cue][3],cue)
	if opening:
		v.button(h,"skip","跳过动画",1358,119,193)
		return
	for i in 3:
		var items=group(r,i)
		var label=(R.LANES[i]+"  ·  " if cards else "")+" / ".join(items.map(func(k):return name_of(k,r)))
		if cards and i==1 and S.bonus(r) in ["fusion","foreign"]:label=H.ALL[r.foreign].name+" · "+label
		var x=292+508*i
		plate(h,label,Vector2(x,570),473,selected==i)
		hit(h,"peek:%d:0"%i,Rect2(x-239,549,478,45))
		if not cards:v.details(h,description(items[0]),x-210,637,420)
		if selected<0:v.button(h,"peek:%d:0"%i,"查看详情",x-113,815,226)
	if cards:
		v.button(h,"bench","放入备牌" if v.separate else "加入出战",63,689,243,false,v.separate)
		v.button(h,"take:3","跳过    "+Icons.MONEY+"+2",1286,689,247)
	if selected>=0:
		var items=group(r,selected)
		var item=items[part]
		h.buttons.clear()
		h.draw_rect(K.SHEET,Color("041021ce"))
		K.panel(h,Rect2(291,145,1018,625))
		var p=Vector2(518,451)
		if item not in Gilt.IDS:aura(h,p,190,rank(item),1.)
		if item is int:h.full_card(item,Rect2(338,205,360,480),true,1.,true)
		elif item in Gilt.IDS and v.prompt=="":gilt.draw(h,item,p,306,true,0.)
		else:emblem(h,item,p,304)
		v.line(h,RARITY[rank(item)]+"    "+name_of(item,r),741,242,505,31,Color(D.TINT[rank(item)]))
		v.details(h,F.extra({"mod":3,"k":F.HERO[r.race][3]}) if item is String and item=="edition" else description(item),741,303,510)
		if item is int:
			v.details(h,D.CARDS[item].desc.replace("**",""),741,393,505)
		else:
			var examples=[]
			for c in r.cards:
				if c.k in F.LINK.get(item,[]) and c.k not in examples:examples.append(c.k)
			if examples.size():v.line(h,"可配合   "+F.name_list(examples),741,409,501,21,K.TEAL)
		if items.size()>1:
			for j in items.size():
				var width=516./items.size()
				v.button(h,"peek:%d:%d"%[selected,j],name_of(items[j],r),737+width*j,480,width-7,false,j==part)
		if cards:
			v.button(h,"bench","备牌" if v.separate else "出战",738,566,168,false,v.separate)
			v.line(h,"整组领取"+(" · 含宝物" if short else ""),927,603,316,20,K.TEAL)
		v.button(h,"dismiss","继续比较",738,660,223)
		v.button(h,"take:"+str(selected),"确认领取",978,660,269,true)

static func price(r,id):
	if r.free==id or (id=="train" and r.extra>0):return "赠礼"
	if r.rest>0:return Icons.REST+"1 次"
	return Icons.MONEY+str(R.COST[id])

static func shield(h,p,size,tint):
	var points=PackedVector2Array()
	for pt in [Vector2(-.44,-.33),Vector2(0,-.5),Vector2(.44,-.33),Vector2(.37,.18),Vector2(0,.52),Vector2(-.37,.18),Vector2(-.44,-.33)]:
		points.append(p+pt*size)
	h.draw_colored_polygon(points,K.INSET)
	h.draw_polyline(points,tint,size*.052,true)
	h.jewel(p,size*.23,tint)

func camp(h,v,r):
	h.draw_texture_rect(CAMP,K.SHEET,false)
	if not h.m.profile.reduced_motion:
		for j in 34:
			var d=fposmod(h.m.tick*.53+j*.713,1.)
			h.draw_circle(Vector2(814+96*sin(j*7+d*4),581-310*d),3*(1.-d),Color(K.GOLD,1.-d))
		glow(h,Vector2(820,514),202,K.GOLD,.43+.16*sin(h.m.tick*8))
	plate(h,"篝火营地    ·    训练赠礼 %d 次"%r.extra,Vector2(800,157),425)
	Icons.camp_button(h,"rest","休整","免费次数   ×  %d"%r.rest,Vector2(798,291),1)
	Icons.camp_button(h,"deck","锻炉","训练与重铸",Vector2(265,543),4)
	Icons.camp_button(h,"heal","疗愈   +%d"%mini(8,r.cap-r.hp),price(r,"heal") if r.hp<r.cap else "生命已满",Vector2(790,645),0,r.hp<r.cap)
	Icons.camp_button(h,"effects","净化泉",price(r,"clean") if r.curses else "查看祝福",Vector2(1355,497),3)
	Icons.camp_button(h,"armor","披甲   +5",price(r,"armor") if not r.armor else "已披甲",Vector2(313,718),2,not r.armor)
	Icons.camp_button(h,"study","传承修习",price(r,"study"),Vector2(1176,685),5)
	if r.free=="supply":
		v.button(h,"supply:0","领 "+D.CARDS[89].n,524,733,232)
		v.button(h,"supply:1","领取    "+Icons.MONEY+"+2",787,733,233)
	v.button(h,"back","返回路线",1309,805,244,true)
	if v.rest_open:
		h.buttons.clear()
		h.draw_rect(K.SHEET,Color("021123cf"))
		K.panel(h,Rect2(410,180,780,548))
		Icons.glyph(h,1,Vector2(494,263),92)
		v.line(h,"营地休整    /    剩余 %d 次"%r.rest,565,253,554,29,K.GOLD)
		v.line(h,"先用赠礼和免费次数，用完后按图标所示消耗战勋。",565,296,581,19,K.SUB)
		Icons.camp_button(h,"heal","疗愈",price(r,"heal") if r.hp<r.cap else "生命已满",Vector2(627,402),0,r.hp<r.cap)
		Icons.camp_button(h,"armor","披甲",price(r,"armor") if not r.armor else "已披甲",Vector2(975,402),2,not r.armor)
		Icons.camp_button(h,"deck","训练与重铸","选择卡牌",Vector2(627,525),4)
		Icons.camp_button(h,"effects","净化泉","选择契约",Vector2(975,525),3)
		v.button(h,"rest","收起",644,621,310)

func shop(h,v,r):
	h.draw_texture_rect(SHOP,K.SHEET,false)
	for i in (4 if r.length==3 else 6):
		var columns=2 if r.length==3 else 3
		var pos=Vector2(446+1090.*((i%columns)+.5)/columns,260+(i/columns)*301)
		var item=r.market[i]
		if item==null:
			plate(h,"售罄",pos+Vector2(0,119),147)
			continue
		var hot=hit(h,"stock:"+str(i),Rect2(pos-Vector2(134,116),Vector2(268,266)))
		if hot:glow(h,pos,150,K.GOLD)
		if item is int:h.full_card(item,Rect2(pos-Vector2(80,111),Vector2(160,213)),hot,1.,true)
		else:emblem(h,item,pos,172)
		var name=F.edition(item) if item is int and i in [2,5] else ("王庭行军令" if i==3 else name_of(item,r))
		plate(h,name+"   "+Icons.MONEY+str(R.PRICE[i]),pos+Vector2(0,128),276,hot)
	v.button(h,"back","离开商铺",1277,798,265,true)
	if selected<0:return
	h.buttons.clear()
	h.draw_rect(K.SHEET,Color("060c19bf"))
	K.panel(h,Rect2(397,171,870,554))
	var item=r.market[selected]
	var title=name_of(item,r)
	var desc=description(item)
	if item is int:
		h.full_card(item,Rect2(446,240,303,404),true,1.,true)
		desc=D.CARDS[item].desc.replace("**","")
		if selected in [2,5,3]:
			title=F.edition(item) if selected!=3 else "王庭行军令"
			desc=F.extra({"k":item,"mod":3 if selected!=3 else 4})
	else:emblem(h,item,Vector2(582,436),292)
	v.line(h,title,789,267,434,32,K.GOLD)
	v.details(h,desc,789,321,423)
	var remain=r.coins-R.PRICE[selected]
	v.line(h,Icons.MONEY+"%d  →  %d"%[r.coins,remain] if remain>=0 else "还差 "+Icons.MONEY+str(-remain),788,525,409,28,K.TEAL if remain>=0 else K.DANGER)
	v.button(h,"dismiss","放回",790,591,162)
	v.button(h,"buy:"+str(selected),"购入   "+Icons.MONEY+str(R.PRICE[selected]),969,591,237,true,false,remain>=0)

var pulse={}
const CEREMONY={
	"heal":["疗愈","67ffbc","heal"],"armor":["披甲","85d7ff","clasp"],
	"clean":["净化","75fff6","spring"],"study":["传承修习","ffd477","reveal"],
	"train":["铭刻","ffbd6a","clasp"],"forge":["重铸","ff995c","clasp"],
	"event":["契约落印","c39fff","magic"],"supply":["补给","ffda72","deal"],
	"buy":["购入","ffe890","clasp"],"remove":["永久舍弃","c8cbeb","card"],
	"move":["整备","84ded8","deal"],"swap":["交换","89e4f3","card"]
}

func feedback(h,op,i,before,r):
	if op=="take" and i<3:
		var pack=group(before,i)
		pickup(h,pack.back(),Vector2(520,438))
		h.m.sound.fx("clasp")
		return
	if op=="take" and i==3:
		pickup(h,"supply",Vector2(1379,677))
		h.m.sound.fx("clasp")
		return
	if op not in CEREMONY:return
	var row=CEREMONY[op]
	var title=row[0]
	var card=null
	var mark=null
	match op:
		"heal":title+="   +%d"%[r.hp-before.hp]
		"armor":title+="   +%d"%[r.armor-before.armor]
		"clean":title+="   "+F.CURSES[before.curses[i]].get_slice(" · ",0)
		"train","forge":
			card=r.cards[i].k
			title+="   "+F.title(r.cards[i])
		"study":
			mark=F.HERO[r.race][1]
			if mark in before.signs:card=r.cards.back().k
		"event":mark=3 if i==0 else 10
		"buy":
			pickup(h,before.market[i],Vector2(588,413))
			title+="   "+Icons.MONEY+"−%d"%R.PRICE[i]
			mark=15
		"move","swap","remove":
			card=before.cards[i].k
			if op=="move":title="移入备牌" if r.cards[i].bench else "加入出战"
		"supply":mark=15 if i else 8
	h.m.sound.fx(row[2],-2.)
	pulse={"at":h.m.tick,"op":op,"text":title,"color":Color(row[1]),"card":card,"mark":mark,
		"rested":r.rest<before.rest,"start":before.hp,"end":r.hp,"cap":r.cap,"hero":r.race}

func animate(h):
	if pulse.is_empty():return
	var a=pulse
	var reduced=h.m.profile.reduced_motion
	var small=a.op in ["move","swap","buy","remove"]
	var t=(h.m.tick-a.at)/(.62 if small else 1.17)
	if t>=1.:
		pulse={}
		return
	var f=1. if reduced else minf(1.,minf(t*6,(1.-t)*4))
	var u=.64 if reduced else t
	var p=Vector2(800,388 if not small else 220)
	var color=a.color
	if not small:
		h.draw_rect(K.SHEET,Color(K.NAVY,.62*f))
		h.draw_rect(K.SHEET,Color(color,.105*f))
		glow(h,p,390,color,1.38*f)
		if not reduced:
			for j in 3:
				h.draw_arc(p,149+300*fposmod(u+j*.18,1.),0,TAU,80,Color(color,.5*f),3,true)
			for j in 52:
				var q=fposmod(j*.618+u,1.)
				var loc=p+Vector2.from_angle(j*2.4+u)*(110+378*q)
				if a.op=="heal":
					loc=p+Vector2(sin(j*7.31)*575*(1.-q*.84),325-615*q)
					h.draw_line(loc-Vector2(0,10),loc+Vector2(0,10),Color(color,f*sin(q*PI)),5,true)
					h.draw_line(loc-Vector2(10,0),loc+Vector2(10,0),Color(color,f*sin(q*PI)),5,true)
				elif a.op in ["train","forge"]:
					var ray=Vector2.from_angle(-PI*.94+PI*.88*fposmod(j*.52,1.))
					loc=p+ray*q*410+Vector2(0,q*q*350)
					h.draw_line(loc,loc+ray*16,Color(color,sin(PI*q)*f),3.,true)
				elif a.op=="study":
					var v=p+Vector2(238*cos(q*TAU*2.+u*4),346.-692*q)
					h.jewel(v,maxf(1.2,6*f*sin(q*PI)),Color(color,f))
				elif 9*f*sin(q*PI)>1.2:h.jewel(loc,9*f*sin(q*PI),color)
	if a.rested:
		var ember=Vector2(800,155)
		Icons.glyph(h,1,ember,66*f)
		if not reduced:
			for j in 18:
				var travel=fposmod(j*.67+u,1.)
				var v=ember+Vector2(67*sin(j*2.19+travel)*travel,-87*travel)
				h.jewel(v,maxf(1.2,4.8*(1.-travel)),Color(K.GOLD,f))
	if small and not reduced:
		for j in 22:
			var dir=Vector2.from_angle(j*TAU/22+u)
			var spread=1.-u if a.op=="remove" else u
			h.jewel(p+dir*(64+87*spread),maxf(1.2,5*f),Color(color,f))
	if a.op=="heal":
		tile(h,h.PORTRAITS,a.hero,4,Rect2(p-Vector2(106,106),Vector2(212,212)))
		K.edge(h,Rect2(p-Vector2(106,106),Vector2(212,212)),color)
		var hp=lerpf(float(a.start),float(a.end),1. if reduced else smoothstep(.08,.77,u))
		h.draw_rect(Rect2(565,534,470,29),K.INSET)
		h.draw_rect(Rect2(565,534,470*hp/a.cap,29),color)
		center(h,"%d / %d"%[roundi(hp),a.cap],Vector2(800,549),340,22,K.NAVY)
	elif a.op=="armor":
		Icons.glyph(h,2,p,maxf(16.,231*f))
		for side in [-1,1]:
			var loc=p+Vector2(side*(125.+180.*(1.-u)),0)
			h.draw_arc(loc,76.,-1.2+(PI if side<0 else 0.),1.2+(PI if side<0 else 0.),40,Color(color,f),8,true)
	elif a.op=="clean":
		Icons.glyph(h,3,p,218)
		for j in 8:
			var pos=p+Vector2.from_angle(PI/4*j)*(112+190*u)
			h.draw_arc(pos,24,j,j+PI,18,Color(K.DANGER,1.-u),8,true)
	elif a.card!=null:
		var w=(98 if small else 220)*(.87+.13*f)
		h.full_card(a.card,Rect2(p-Vector2(w*.5,w*.666),Vector2(w,w*1.333)),true,f,true)
		if not small and not reduced:
			h.draw_line(p+Vector2(-133,280*u-140),p+Vector2(133,280*u-140),K.GOLD,7,true)
	elif a.mark is int:loot(h,a.mark,p,(92 if small else 224)*f)
	elif a.mark!=null:emblem(h,a.mark,p,222*f)
	plate(h,a.text,p+Vector2(0,107 if small else 247-33*u),405,true)
