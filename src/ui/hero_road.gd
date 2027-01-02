extends RefCounted
const Path = preload("res://src/app/hero_path.gd")
const ForgeView=preload("res://src/ui/forge_view.gd")
const D = Path.D
const T = Path.T
const K = preload("res://src/ui/command_theme.gd")
const H = D.H
const F = Path.F
const SCORE_LABELS = ["全部","切磋","闪击","往届"]
const Icons=preload("res://src/ui/festival_icons.gd")
const Report=preload("res://src/ui/festival_report.gd")
const PAGES={"atlas":"战术图鉴","rivals":"对决记录","crowns":"冠军构筑"}
const CARDS_PER_PAGE = 15
const REVIEW_ROWS = 6
var page=""
var chosen=-1
var deck=0
var index=0
var compare=-1
var offset=0
var archives=[]
var pick=0
var trophy=Report.new()
var score_filter=0
var sign_page=-1
var past_start=-1

func full():
	return page not in ["","home"]

static func seal(h,p,kind,r=19.,lit=true):
	var c=(K.GOLD if kind==1 else K.TEAL) if lit else K.LINE
	h.draw_circle(p,r+2,K.NAVY)
	h.draw_circle(p,r,c,false,1.8,true)
	if lit and r>=23.:
		h.festival_view.Icons.loot(h,14 if kind==1 else 9,p,r*1.78)
		return
	h.draw_arc(p,r*.80,PI*.2,PI*.8,18,c,1.6,true)
	if kind==1:
		var poly=PackedVector2Array()
		for a in [Vector2(-.63,-.35),Vector2(-.29,-.04),Vector2(0,-.65),Vector2(.29,-.04),Vector2(.63,-.35),Vector2(.46,.3),Vector2(-.46,.3)]:
			poly.append(p+a*r)
		h.draw_colored_polygon(poly,c)
		h.draw_line(p+Vector2(-.43,.46)*r,p+Vector2(.43,.46)*r,c,r*.11,true)
	else:
		for i in 8:
			var v=Vector2.from_angle(i*PI/4)
			h.draw_colored_polygon(PackedVector2Array([p+v*r*(.86 if i%2==0 else .58),p+v.orthogonal()*.17*r,p-v.orthogonal()*.17*r]),c)
		h.draw_circle(p,.21*r,K.NAVY)
		h.draw_circle(p,.12*r,c)

static func marks(h,race,pos,r=17.):
	var rank=Path.honors(Path.read(h.m.profile.saga,race))
	for bit in [1,2]:
		if rank & bit:
			seal(h,pos,bit,r)
			pos.x+=2*r+6

static func rings(h,race,center,radius):
	var rank=Path.honors(Path.read(h.m.profile.saga,race))
	for bit in [1,2]:
		if not rank & bit: continue
		var color=K.GOLD if bit==1 else K.TEAL
		var radius_now=radius+13*(bit-1)
		var spin=h.m.tick*.19*(3-2*bit) if h.m.animals else 0.
		h.draw_circle(center,radius_now,Color(color,.25),false,6.,true)
		for i in 8:
			var a=spin+i*PI/4.
			h.draw_arc(center,radius_now,a+.05,a+.72,24,color,2.,true)
			h.jewel(center+Vector2.from_angle(a)*radius_now,6,color)

func line(h,label,x,y,w,size=21,ink=K.CREAM):
	K.label(h,label,x,y,w,size,ink,false,size>=24)

func button(h,key,label,x,y,w,on=false,enabled=true,primary=false,height=56):
	K.button(h,"road:"+key,Rect2(x,y,w,height),label,K.Role.PRIMARY if primary else K.Role.NORMAL,on,enabled,20)

static func suggestion(a):
	for i in a.found:
		if i not in a.mastered: return i
	for i in T.LEVELS.size():
		if i not in a.found: return i
	return 0

static func progress(h,x,y,w,n,goal,color):
	var step=w/float(goal)
	for i in goal:
		h.draw_rect(Rect2(x+i*step,y,step-5,6),color if i<n else K.LINE)

static func overview_entry(h,id,r,accent=null):
	h.buttons[id]=r
	var hot=r.has_point(h.mouse) or h.keyboard_id==id
	var pressed=h.pressing(id)
	var ink=accent if accent!=null else K.GOLD
	if accent==null:
		K.secondary_face(h,r,hot,pressed,true)
	else:
		var fill=K.INSET.lerp(ink,.16 if hot else .04)
		K.Metal.cut(h,r,6.,ink if hot else K.LINE)
		K.Metal.cut(h,r.grow(-1.5),5.,K.NAVY if pressed else fill)
		K.edge(h,r,accent,20.,2.)
	h.arrow(Vector2(r.end.x-26,r.get_center().y),ink if hot or accent!=null else K.SUB)

func overview(h):
	var race=h.trying
	var book=h.m.profile.saga
	var a=Path.read(book,race)
	var rank=Path.honors(a)
	line(h,"英雄荣誉",1034,177,225,30,K.GOLD)
	line(h,"传承  %d / 3"%mini(3,Path.level(book,race)+1),1362,173,158,20,K.TEAL)
	for i in 2:
		var y=207+151*i
		var bit=i+1
		var lit=rank & bit
		var color=K.GOLD if not i else K.TEAL
		var n=a.rivals.size() if not i else Path.Forge.breadth(a)
		var goal=5 if not i else 8
		n=mini(n,goal)
		overview_entry(h,"road:legend" if not i else "road:master",Rect2(1025,y,505,136),color)
		seal(h,Vector2(1086,y+67),bit,37,lit)
		if lit: K.check_seal(h,Vector2(1115,y+93),12)
		var label="传奇" if not i else "宗师"
		if lit: label+="   ·   "+T.TITLES[race][i]
		line(h,label,1146,y+44,339,26,color)
		var cups="夺冠 %d 次"%a.cups if a.cups else "夺冠 0 / 1"
		var sub=(cups+"     击败" if not i else "掌握战术")+"  %d / %d"%[n,goal]
		line(h,sub,1146,y+84,340,21)
		progress(h,1146,y+105,330,n,goal,color)
	for j in PAGES.size():
		var key=PAGES.keys()[j]
		var y=523+j*105
		overview_entry(h,"road:"+key,Rect2(1025,y+5,505,95))
		line(h,PAGES[key],1051,y+61,387,25)

func reset(h):
	sign_page=-1
	past_start=-1
	archives=[]
	chosen=-1
	deck=h.m.deck
	if deck not in D.ROUTES[h.trying] and deck not in [0,1,2,3]:
		if deck<D.PRESETS or not D.compatible(h.m.profile.get_deck(deck).counts,h.trying):
			deck=D.ROUTES[h.trying][0]
	score_filter=0
	pick=suggestion(Path.read(h.m.profile.saga,h.trying))
	trophy.reset()
	index=0
	compare=-1
	offset=0

func back(h):
	if page in ["","home"]: return false
	if page=="crowns" and trophy.close(): return true
	if sign_page>=0 or past_start>=0:
		sign_page=-1
		past_start=-1
		h.buttons.clear()
		return true
	if page=="versions" and compare>=0:
		compare=-1
		offset=0
		h.buttons.clear()
		return true
	if h.from_review:
		h.restore_review()
		return true
	match page:
		"versions":
			page=""
			h.go("decks")
		_: page="home"
	h.buttons.clear()
	return true

func show(h):
	var race=h.trying
	var a=Path.read(h.m.profile.saga,race)
	h.menu_backdrop()
	h.wings(Vector2(800,60),98,105,K.BRASS)
	K.label(h,PAGES[page],500,72,600,34,h.GOLD,true,true)
	match page:
		"atlas": atlas(h,a)
		"crowns": crowns(h,a)
		"rivals": rivals(h,a)
	if h.expiry>h.m.tick: K.badge(h,Rect2(399,27,802,58),h.notice,K.GOLD,20)

static func padlock(h,p,r,ink):
	h.draw_arc(p+Vector2.UP*r*.38,r*.56,PI,TAU,32,ink,r*.18,true)
	for sign_x in [-1,1]:
		var start=p+Vector2(.56*sign_x,-.38)*r
		h.draw_line(start,start+Vector2.DOWN*r*.41,ink,r*.18,true)
	K.Metal.cut(h,Rect2(p+Vector2(-.86,-.14)*r,Vector2(1.72,1.19)*r),r*.18,ink)
	h.draw_circle(p+Vector2.DOWN*r*.35,r*.17,K.NAVY)
	h.draw_line(p+Vector2.DOWN*r*.35,p+Vector2.DOWN*r*.76,K.NAVY,r*.14,true)

func section(h,label,x,y,end_x):
	line(h,label,x,y,158,24,K.GOLD)
	var width=h.bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
	h.draw_line(Vector2(x+width+20,y-8),Vector2(end_x,y-8),Color(K.LINE,.7))

func atlas(h,a):
	var race=h.trying
	var levels=T.tiers(race)
	K.panel(h,Rect2(50,120,800,738),K.LINE)
	for tier in T.TIERS.size():
		var y=180+tier*177
		section(h,T.TIERS[tier],82,y,818)
		var start=levels.find(tier)
		var count=levels.count(tier)
		var w=(736.-12.*(count-1))/count
		for j in count:
			var i=start+j
			var r=Rect2(82+j*(w+12),y+21,w,84)
			var found=i in a.found
			var marked=not found or i in a.mastered
			h.hall_tile("road:pick:"+str(i),r,i==pick)
			var name=T.BOOK[race][i][0]
			var ink=K.TEAL if i==pick else (K.CREAM if found else K.SUB)
			var offset=34 if marked else 0
			var width=minf(w-16-offset,h.bold.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x)
			var mark=r.get_center()-Vector2(width*.5+5,0)
			if i in a.mastered: K.check_seal(h,mark,12)
			elif not found: padlock(h,mark,10,K.QUIET)
			K.label(h,name,r.position.x+8+offset,r.get_center().y+8,w-16-offset,23,ink,true,i==pick)
	K.panel(h,Rect2(870,120,680,738))
	var center=Vector2(1210,436)
	if pick not in a.found:
		h.draw_circle(center,88,K.INSET)
		h.draw_circle(center,88,K.LINE,false,2,true)
		padlock(h,center,42,K.SUB)
		K.label(h,"未解锁",894,586,632,28,K.SUB,true,true)
	else:
		var row=T.BOOK[race][pick]
		var k=T.ART[race][pick]
		var r=Rect2(1114,186,192,192)
		if k<0: h.skill_art(race,r.get_center(),96)
		else:
			h.art(k,r)
			K.edge(h,r,K.BRASS)
		K.label(h,row[0],900,444,620,34,K.GOLD,true,true)
		var text=T.highlighted(row)
		# Keep the setup and the payoff on separate lines when both fit.
		if h.rules.lines(text,580,26).size()==2:
			for split in ["。","，"]:
				var at=text.find(split)
				if at<0 or at==text.length()-1: continue
				var pair=text.insert(at+1,"\n")
				if h.rules.lines(pair,580,26).size()==2:
					text=pair
					break
		var tip={}
		h.rules.draw(h,text,Rect2(920,480,580,120),26,true,true,null,tip)
		h.draw_line(Vector2(1060,635),Vector2(1360,635),K.LINE)
		var story=h.card_lines(row[1],574,22)
		for n in story.size():
			K.label(h,story[n],916,716-(story.size()-1)*18+36*n,588,22,K.SUB,true)
		# Keep the entire condition readable when inspecting its last line.
		if tip: tip.hit.position.y=480
		h.rules.effect_note(h,tip)

# Saved records are full text. Group the headlines only when drawing the summary.
static func highlights(records):
	var groups={}
	for row in records:
		var kind=row.get_slice(" · ",0)
		var title=row.trim_prefix(kind+" · ").get_slice("   ",0)
		if not groups.has(kind): groups[kind]=[]
		groups[kind].append(title)
	var result=[]
	for kind in ["荣誉达成","发现","掌握","下届开放","首次击败","冠军构筑已收藏","变招","复现","运用"]:
		if kind not in groups: continue
		if kind=="运用" and result: break
		var names=groups[kind]
		var text="、".join(names.slice(0,3))
		if names.size()>3: text+=" 等 %d 项"%names.size()
		result.append([kind,text])
		if result.size()==3: break
	return result

static func record_text(row):
	# Earlier reports kept the first goal even after the fifth win.
	return row.replace("大典对手 6 / 5","大典对手 6 / 7").replace("大典对手 7 / 5","大典对手 7 / 7")

static func draw_highlights(h,items,x,y,w,step):
	for i in items.size():
		var item=items[i]
		var color=K.TEAL if item[0] in ["掌握","变招","运用"] else K.GOLD
		var label="冠军构筑" if item[0]=="冠军构筑已收藏" else item[0]
		var focus=i==0 and w>600
		if focus:
			K.field(h,Rect2(x-10,y-57,w+20,89),false,false)
			h.jewel(Vector2(x+23,y-12),10,color)
		var left=x+51 if w>600 else x
		K.label(h,label,left,y+step*i,99,21,color,false,true)
		K.label(h,item[1],left+118,y+step*i,w-172,30 if focus else 23,K.CREAM,false,focus)

func rivals(h,a):
	var rank=Path.honors(a)
	K.panel(h,Rect2(50,120,800,738))
	seal(h,Vector2(127,201),1,36,rank&1)
	if rank&1: K.check_seal(h,Vector2(154,227),12)
	line(h,"传奇",185,211,126,29,K.GOLD)
	line(h,"夺冠  %d / 1"%mini(1,a.cups),389,209,175,23,K.TEAL if a.cups else K.SUB)
	line(h,"击败  %d / 5"%mini(5,a.rivals.size()),619,209,190,23,K.TEAL if a.rivals.size()>=5 else K.SUB)
	h.draw_line(Vector2(87,279),Vector2(813,279),K.LINE)
	var j=0
	for i in H.ALL.size():
		if i==h.trying: continue
		var pos=Vector2(177+(j%4)*182+(91 if j>=4 else 0),415+(j/4)*245)
		var won=i in a.rivals
		Icons.portrait(h,i,pos,69)
		if won: K.check_seal(h,pos+Vector2(49,49),17)
		else: h.draw_circle(pos,71,Color(K.NAVY,.5))
		K.label(h,H.ALL[i].name,pos.x-85,pos.y+111,170,23,K.CREAM if won else K.SUB,true,true)
		j+=1
	K.panel(h,Rect2(870,120,680,738),K.LINE)
	if h.trying==1 and a.has("past"):
		if past_start>=0:
			ForgeView.past(h,self,a)
			return
		K.button(h,"road:past",Rect2(905,758,140,60),"往届",K.Role.SECONDARY)
	var counts=[Path.Forge.breadth(a),a.rivals.size(),a.mastered.size()]
	for i in 3:
		var n=counts[i]
		var goal=[8,7,12][i]
		var color=K.GOLD if i==1 else K.TEAL
		var y=236+192*i
		h.draw_line(Vector2(914,y+96),Vector2(1506,y+96),Color(K.LINE,.7))
		seal(h,Vector2(959,y),1 if i==1 else 2,36,n>=goal)
		if n>=goal: K.check_seal(h,Vector2(986,y+26),12)
		line(h,["宗师","七境制霸","全图鉴"][i],1031,y-6,255,26,color)
		K.label(h,"%d / %d"%[mini(n,goal),goal],1383,y-6,135,23,K.CREAM,true)
		progress(h,1031,y+26,473,mini(n,goal),goal,color)
	button(h,"tournament","方境大典",1218,756,286,false,true,true,64)

# Deck history belongs to the deck library, outside the hero's three pages.
func open_history(h,race,id,collection=false):
	h.trying=race
	reset(h)
	if collection:
		archives=Path.collections(h.m.profile,race)
		if id<0 and archives: id=archives[0]
	var s=Path.style(Path.read(h.m.profile.saga,race),id)
	var list=Path.deck_versions(s)
	if not list:
		h.tip("暂无牌组版本")
		return
	page="versions"
	chosen=id
	index=list.size()-1
	if not collection:
		var counts=h.m.profile.get_deck(h.m.deck).counts
		for j in list.size():
			if list[j].counts==counts: index=j
	h.buttons.clear()

func history(h):
	var a=Path.read(h.m.profile.saga,h.trying)
	var s=Path.style(a,chosen)
	h.title_bar(H.ALL[h.trying].name+"  ·  "+("收藏牌组" if archives else "版本战绩"))
	line(h,s.name,73,151,443,28,K.GOLD)
	if archives:
		K.pager(h,Rect2(1266,105,270,58),archives.find(chosen),archives.size(),"road:older","road:newer")
	if h.trying==1: ForgeView.signature(h,self,s)
	versions(h,a)
	if h.expiry>h.m.tick: K.badge(h,Rect2(399,27,802,58),h.notice,K.GOLD,20)

func records(a):
	return a.crowns if page=="crowns" else Path.deck_versions(Path.style(a,chosen))

func score_for(s,v):
	var mode=-1 if score_filter==0 else Path.DECK_MODES[score_filter-1]
	return Path.score(s,v.counts,mode)

func rate(pair):
	var games=pair[0]+pair[1]
	return "%d%%"%roundi(100.*pair[0]/games) if games else "—"

func score_bar(h,x,y,w,pair):
	var games=pair[0]+pair[1]
	h.draw_rect(Rect2(x,y,w,6),K.BRASS if games else K.LINE)
	if games and pair[0]: h.draw_rect(Rect2(x,y,w*pair[0]/float(games),6),K.TEAL)

func score_panel(h,s,v,number,x):
	var pair=score_for(s,v)
	line(h,"第 %d 版"%number,x,254,118,25,K.GOLD)
	line(h,"%d 胜  %d 负"%pair if pair!=[0,0] else "暂无记录",x+124,254,178,22,K.CREAM)
	line(h,rate(pair),x+315,254,99,26,K.TEAL)
	score_bar(h,x,281,402,pair)

func version_entry(h,s,v,j,y):
	var r=Rect2(81,y,447,61)
	h.choice_frame("road:record:"+str(j),r,j==index)
	var pair=score_for(s,v)
	var label="第 %d 版"%(j+1)
	line(h,"对照" if compare==j else label,105,y+39,112,21,K.GOLD if compare==j else K.CREAM)
	line(h,"%d 胜  %d 负"%pair if pair!=[0,0] else "暂无记录",239,y+39,179,20,K.SUB)
	line(h,rate(pair),434,y+39,80,21,K.TEAL)

func versions(h,a):
	var list=records(a)
	K.panel(h,Rect2(53,195,507,651),K.LINE)
	K.panel(h,Rect2(587,195,956,651))
	var s=Path.style(a,chosen)
	line(h,"牌组版本",87,252,251,28,K.GOLD)
	button(h,"score_mode",SCORE_LABELS[score_filter]+"   ›",367,216,160,score_filter!=0)
	index=clampi(index,0,list.size()-1)
	var v=list[index]
	var start=index/6*6
	for i in mini(6,list.size()-start):
		var j=start+i
		version_entry(h,s,list[j],j,286+74*i)
	if list.size()>6:
		button(h,"record:"+str(start-1),"上一页",81,765,209,false,start>0)
		button(h,"record:"+str(start+6),"下一页",314,765,213,false,start+6<list.size())
	var lines=[]
	var art=[]
	var delta=compare>=0 and compare!=index
	if delta:
		score_panel(h,s,list[compare],compare+1,625)
		h.arrow(Vector2(1063,254),K.SUB)
		score_panel(h,s,v,index+1,1100)
		if h.trying==1:
			var before=list[compare].counts
			var link=Path.Forge.compare(s,before,v.counts,Path.deck_key(before),Path.deck_key(v.counts),[-1,Path.C.DUEL,Path.C.FLAGS,Path.C.FESTIVAL][score_filter])
			if link: line(h,link,627,315,861,19,K.TEAL)
	else:
		line(h,"第 %d 版"%(index+1),628,250,851,27,K.GOLD)
	if delta:
		lines=Path.changes(list[compare].counts,v.counts)
		for k in D.LIST:
			if list[compare].counts[k]!=v.counts[k]: art.append(k)
		if lines.is_empty(): lines.append("同牌表，战绩共享")
	else:
		var pair=score_for(s,v)
		line(h,"%d 胜   %d 负"%pair if pair!=[0,0] else "暂无记录",628,296,192,22)
		line(h,rate(pair),826,296,94,23,K.TEAL)
		score_bar(h,935,285,228,pair)
		if index==compare: line(h,"选择另一版",1302,295,195,20,K.GOLD)
		for k in D.LIST:
			if v.counts[k]:
				art.append(k)
				lines.append(D.CARDS[k].n+"  ×%d"%v.counts[k])
	for i in mini(CARDS_PER_PAGE,lines.size()-offset):
		var n=i+offset
		var x=626+(i%3)*296
		var y=325+(i/3)*83
		if n>=art.size():
			line(h,lines[n],x,y+39,270,20,K.GOLD)
			continue
		var rect=Rect2(x,y,61,61)
		h.art(art[n],rect)
		K.edge(h,rect,K.LINE,10.,1.5)
		var ink=K.CREAM
		if delta: ink=K.TEAL if lines[n].begins_with("+") else K.DANGER
		line(h,lines[n],x+74,y+39,208,20,ink)
	if lines.size()>CARDS_PER_PAGE:
		var pages=ceili(lines.size()/float(CARDS_PER_PAGE))
		button(h,"flip:"+str(lines.size()),"%d / %d   ›"%[1+offset/CARDS_PER_PAGE,pages],1324,763,177)
	button(h,"compare","取消对照" if compare>=0 else "设为对照",625,762,239)
	button(h,"restore","另存并改牌",881,762,210)
	button(h,"test_version","试战",1106,762,152,false,true,true)

# Feed the same icons and descriptions as the tournament trophy. Earlier
# champions stored counts instead of individual cards and had no bench.
static func crown_view(v):
	var r=v.duplicate()
	r.cards=[]
	for c in v.cards:
		var entry=c.duplicate()
		entry.bench=false
		r.cards.append(entry)
	if not v.cards:
		for k in D.LIST:
			for i in v.counts[k]: r.cards.append({"k":k,"mod":0,"bench":false})
	r.curses=v.get("curses",[]).filter(func(id):return id in F.CURSES)
	r.rules=v.get("rules",3)
	return r

func page_turn(h,r,current,total,prev_id,next_id):
	if total<=1: return
	K.label(h,"%d / %d"%[current+1,total],r.position.x+48,r.get_center().y+7,r.size.x-96,20,K.SUB,true)
	for side in [-1,1]:
		var box=Rect2(r.position.x if side<0 else r.end.x-48,r.position.y,48,48)
		var id=prev_id if side<0 else next_id
		var enabled=current+side in range(total)
		var hot=enabled and h.hall_tile(id,box,false)
		h.arrow(box.get_center()+Vector2(4*side,0),K.GOLD if hot else (K.CREAM if enabled else K.LINE),side)

func crowns(h,a):
	var list=a.crowns
	if not list:
		K.panel(h,Rect2(50,120,1500,738),K.LINE)
		Icons.loot(h,14,Vector2(800,365),136)
		K.label(h,"夺冠后自动收藏",500,506,600,26,K.SUB,true)
		button(h,"tournament","方境大典",657,568,286,false,true,true,64)
		return
	index=clampi(index,0,list.size()-1)
	var v=list[index]
	K.panel(h,Rect2(50,120,360,738),K.LINE)
	K.panel(h,Rect2(430,120,1120,738))
	var page_no=(list.size()-1-index)/6
	var first=list.size()-1-page_no*6
	for i in mini(6,first+1):
		var j=first-i
		var entry=list[j]
		var y=150+i*98
		h.hall_tile("road:record:"+str(j),Rect2(74,y,312,82),index==j)
		var year="%d 年"%entry.year if entry.has("year") else "第 %d 届"%(j+1)
		line(h,year,105,y+49,152,24,K.TEAL if index==j else K.CREAM)
		line(h,F.TRACKS[h.trying][entry.lane] if entry.cards else "往届",299,y+49,82,22,K.TEAL if index==j else K.SUB)
	page_turn(h,Rect2(122,765,216,48),page_no,ceili(list.size()/6.),"road:record:"+str(first+6),"road:record:"+str(first-6))
	h.draw_line(Vector2(475,716),Vector2(1505,716),K.LINE)
	if v.cards: line(h,F.DIFFICULTY[v.diff]+"  ·  %d 战"%v.length,475,797,460,24,K.CREAM)
	button(h,"test_crown" if v.cards else "restore","试战" if v.cards else "另存并改牌",1218,756,286,false,true,true,64)
	crown_items(h,crown_view(v))

func crown_items(h,r):
	var groups=Report.groups(r)
	var hover=""
	var y=185
	for group in [1,0]:
		var items=groups[group]
		if not items: continue
		var count=r.cards.size() if group==1 else items.size()
		var cap=Report.CAPACITY if group==1 else 10
		var start=trophy.pages[group]*cap
		section(h,Report.LABELS[group]+"  "+str(count),475,y,1290 if items.size()>cap else 1505)
		page_turn(h,Rect2(1310,y-32,195,48),trophy.pages[group],ceili(float(items.size())/cap),"road:prev_items:"+str(group),"road:next_items:"+str(group))
		for j in mini(items.size()-start,cap):
			var id="road:item:%d:%d"%[group,start+j]
			var box=Rect2(477+104*(j%10),y+36+104*(j/10),90,90)
			h.buttons[id]=box
			if (box.has_point(h.mouse) and not h.m.handheld) or h.keyboard_id==id: hover=id
			var item=items[start+j]
			if group==1:
				h.source_art(item.card.k,box,1.)
				K.edge(h,box,K.BRASS,10.,1.)
				if item.card.mod: h.Enchant.rune(h,item.card.mod,box.position+Vector2(7,7),13)
				if item.card.get("prepared",false):h.Enchant.preparation_seal(h,box.position+Vector2(83,7),13)
				if item.count>1: K.badge(h,Rect2(box.end-Vector2(34,21),Vector2(36,24)),"×"+str(item.count),K.GOLD,18)
			else: Icons.holding(h,item,box.get_center(),84)
			if id in [hover,trophy.pinned]: K.edge(h,box.grow(3),K.TEAL,13.)
		y+=339 if items.size()>10 else 263
	trophy.inspect_item(h,r,groups,hover,"crown",index)

func signature(h,option):
	var p=h.m.profile
	var s=Path.style(Path.read(p.saga,h.trying),chosen)
	var opts=Path.Forge.signatures(s)
	if option not in range(opts.size()):return
	var old=p.saga
	p.saga=old.duplicate(true)
	Path.write(p.saga,h.trying).styles[chosen].signature=opts[option]
	if not h.m.save_options():
		p.saga=old
		h.tip(p.last_issue)
	sign_page=-1

func restore(h,a):
	var p=h.m.profile
	var v=records(a)[index]
	if p.decks.size()>=p.LIMIT:
		h.tip("已有 15 副自组牌，请先在我的牌组腾出空位")
		return
	if v.get("cards",[]) or not D.compatible(v.counts,h.trying):
		h.tip("这副牌无法直接复制")
		return
	var cards=[]
	for k in D.LIST:
		for n in v.counts[k]: cards.append(k)
	h.edit_deck(-1,false,{"name":H.ALL[h.trying].name+"·留档副本","cards":cards})

func activate(h,cmd):
	var m=h.m
	var p=m.profile
	var op=cmd.get_slice(":",0)
	var i=int(cmd.get_slice(":",1))
	var a=Path.read(p.saga,h.trying)
	h.buttons.clear()
	h.expiry=0
	if op not in ["sign_list","sign_next","signature"]: sign_page=-1
	if op not in ["past","past_next"]:past_start=-1
	match op:
		"past":past_start=0 if past_start<0 else -1
		"past_next":past_start=6 if past_start==0 else 0
		"sign_list":sign_page=0
		"sign_back":sign_page=-1
		"sign_next":
			sign_page+=3
			if sign_page>=Path.Forge.signatures(Path.style(a,chosen)).size():sign_page=0
		"signature":signature(h,i)
		"home","dress":
			page="home" if op=="home" else ""
			reset(h)
		"legend","master","atlas","rivals","crowns":
			page={"legend":"rivals","master":"atlas"}.get(op,op)
			trophy.reset()
			offset=0
			compare=-1
			if op=="crowns": index=maxi(0,a.crowns.size()-1)
		"pick": pick=i
		"history":open_history(h,p.hero,Path.linked(p,p.hero,m.deck))
		"collection":open_history(h,p.hero,-1,true)
		"older","newer":
			var pos=archives.find(chosen)+(1 if op=="newer" else -1)
			if pos in range(archives.size()): open_history(h,h.trying,archives[pos],true)
		"restore":restore(h,a)
		"score_mode": score_filter=(score_filter+1)%SCORE_LABELS.size()
		"test_crown":
			m.Tryout.from_crown(m,h.trying,a.crowns[index])
		"test_version":
			var s=Path.style(a,chosen)
			m.Tryout.launch(m,h.trying,records(a)[index].counts,chosen,s.name)
		"item": trophy.pinned="" if trophy.pinned=="road:"+cmd else "road:"+cmd
		"prev_items","next_items":
			trophy.close()
			trophy.pages[i]+=1 if op=="next_items" else -1
		"record":
			trophy.reset()
			index=i
			offset=0
		"flip": offset=offset+CARDS_PER_PAGE if offset+CARDS_PER_PAGE<i else 0
		"compare": compare=index if compare<0 else -1;offset=0
		"tournament":
			var old=[p.hero,m.deck]
			p.hero=h.trying
			m.deck=deck
			if not m.save_options():
				p.hero=old[0]
				m.deck=old[1]
				h.tip(p.last_issue)
				return
			m.strategy=Path.C.FESTIVAL
			h.festival_view.reset()
			h.festival_view.race=h.trying
			h.go("setup")


func after_battle(h,atlas_page):
	var m=h.m
	var tracker=m.g.research
	var race=m.g.heroes[0].race
	var id=m.journey.identity.get("style",-1)
	# Keep the settled game, review cursor and trial alive while browsing.
	m.screen="menu"
	m.world.hide()
	h.from_review=true
	if atlas_page:
		h.activate("heroes")
		h.activate("race"+str(race))
		page="atlas"
		if tracker and tracker.learned: pick=tracker.learned[0]
	else:
		h.activate("decks")
		open_history(h,race,id,id in Path.collections(m.profile,race))
	h.buttons.clear()


static func review_page(journey,full_record):
	if not full_record: return 0 if journey.review<0 else -1
	return journey.review+1 if journey.review*REVIEW_ROWS<journey.summary.size() else 0

static func report(h,t,top):
	var m=h.m
	var race=m.g.heroes[0].race
	var a=Path.read(m.profile.saga,race)
	var summary=m.journey.summary
	var page_num=m.journey.review
	var items=highlights(summary)
	var lead=items[0] if items else ["","本局暂无新战术"]
	if race==1: lead=ForgeView.lead(m,items)
	if m.journey.save_failed: lead=["进度未保存","点继续重试"]
	if not lead[1]: lead=["","本局暂无新战术"]
	var honor=lead[0]=="荣誉达成"
	# One centered ribbon between the battle summary and its actions.
	var bounds=Rect2(338,top,924,106)
	var ink=K.GOLD if honor else K.BRASS
	K.Metal.cut(h,bounds,14.,Color("08182cd9"))
	for y in [top,top+106]:
		h.draw_line(Vector2(352,y),Vector2(1248,y),ink,1.6)
		h.jewel(Vector2(800,y),5,K.GOLD)
	var center=Vector2(476,top+72)
	h.draw_line(Vector2(614,top+18),Vector2(614,top+88),K.LINE,1.5)
	h.jewel(Vector2(614,top+53),4,K.BRASS)
	K.label(h,H.ALL[race].name+"  ·  英雄之路",352,top+41,248,23,K.GOLD,true,true)
	var rank=Path.honors(a)
	if rank:
		marks(h,race,center-Vector2(22 if rank==3 else 0,0),19)
		if honor and m.animals and m.g.winner==0:
			h.draw_circle(center,25.+3.*sin(t*4.),Color(K.GOLD,.5),false,2.,true)
	else:
		var stats="掌握 %d / 8    ·    对手 %d / %d"%[Path.Forge.breadth(a),a.rivals.size(),7 if a.rivals.size()>5 else 5]
		K.label(h,stats,350,top+78,252,20,K.TEAL,true)
	var left=642
	if race==1 and m.g.research:
		var evidence=m.g.research.forge.links.get(lead[1],{})
		if evidence and evidence.cards.size()>=2:
			for j in 2:
				var rect=Rect2(left+j*81,top+25,55,55)
				h.art(evidence.cards[j],rect)
				K.edge(h,rect,K.BRASS)
			h.arrow(Vector2(left+68,top+53),K.TEAL)
			left+=155
	if lead[0]:K.label(h,lead[0],left,top+39,1041-left,20,K.TEAL)
	K.label(h,lead[1],left,top+(76 if lead[0] else 61),1041-left,24,K.GOLD if honor else K.CREAM,false,true)
	K.button(h,"review",Rect2(1066,top+22,172,62),"本局复盘",K.Role.NORMAL,false,true,22)
	if page_num<0: return
	h.draw_rect(Rect2(0,0,1600,900),Color("030919de"))
	h.buttons.clear()
	K.panel(h,Rect2(293,111,1014,676))
	K.label(h,H.ALL[race].name+"   ·   本局复盘",345,183,642,32,K.GOLD,false,true)
	var pages=ceili(summary.size()/float(REVIEW_ROWS))
	if pages:
		var label="完整记录" if page_num==0 else ("下一页   %d / %d"%[page_num,pages] if page_num<pages else "收起记录")
		K.button(h,"review_full",Rect2(1012,142,242,58),label,K.Role.NORMAL)
	if page_num==0:
		if race==1:ForgeView.review(h,items,lead)
		else:
			draw_highlights(h,items,353,297,892,94)
			if not items: K.label(h,lead[1],350,315,889,24,K.CREAM,true)
		progress(h,352,600,635,a.mastered.size(),12,K.TEAL)
		K.label(h,"掌握  %d / 12"%a.mastered.size(),1030,612,220,23,K.TEAL,true)
	else:
		var start=(page_num-1)*REVIEW_ROWS
		for i in mini(REVIEW_ROWS,summary.size()-start):
			var row=record_text(summary[i+start])
			var baseline=262+i*66
			K.label(h,row,350,baseline,894,23,K.TEAL if row.begins_with("掌握") else K.CREAM)
			h.draw_line(Vector2(349,baseline+17),Vector2(1245,baseline+17),K.LINE)
	K.button(h,"review_atlas",Rect2(344,681,263,65),"查看战术",K.Role.NORMAL,false,m.journey.settled)
	var s=Path.style(a,m.journey.identity.get("style",-1))
	if Path.deck_versions(s):
		K.button(h,"review_deck",Rect2(622,681,268,65),"版本战绩",K.Role.NORMAL,false,m.journey.settled)
	K.button(h,"review",Rect2(938,681,316,65),"返回结算",K.Role.PRIMARY)
