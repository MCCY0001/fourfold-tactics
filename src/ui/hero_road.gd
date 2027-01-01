extends RefCounted
const Path = preload("res://src/app/hero_path.gd")
const ForgeView=preload("res://src/ui/forge_view.gd")
const D = Path.D
const T = Path.T
const K = preload("res://src/ui/command_theme.gd")
const H = D.H
const F = Path.F
const SCORE_LABELS = ["全部","切磋","闪击","往届"]
const CARDS_PER_PAGE = 15
const REVIEW_ROWS = 6
var page=""
var chosen=-1
var deck=0
var index=0
var compare=-1
var offset=0
var archives=[]
var recent_page=-1
var score_filter=0
var extraction={}
var core_offset=0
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

func overview(h):
	var race=h.trying
	var book=h.m.profile.saga
	var a=Path.read(book,race)
	var rank=Path.honors(a)
	line(h,"英雄之路",1034,177,225,32,K.GOLD)
	line(h,"传承  %d / 3"%mini(3,Path.level(book,race)+1),1362,173,158,20,K.TEAL)
	for i in 2:
		var y=207+151*i
		var bit=i+1
		var lit=rank & bit
		var color=K.GOLD if not i else K.TEAL
		var n=a.rivals.size() if not i else Path.Forge.breadth(a)
		var goal=(7 if lit else 5) if not i else (12 if lit else 8)
		n=mini(n,goal)
		h.choice_frame("road:rivals" if not i else "road:atlas",Rect2(1025,y,505,136),false)
		seal(h,Vector2(1086,y+67),bit,37,lit)
		if lit: K.check_seal(h,Vector2(1115,y+93),12)
		var label="传奇" if not i else "宗师"
		if lit: label+="   ·   "+T.TITLES[race][i]
		line(h,label,1146,y+44,339,26,color)
		var cups="夺冠 %d 次"%a.cups if a.cups else "夺冠 0 / 1"
		var sub=(cups+"     击败" if not i else "掌握战术")+"  %d / %d"%[n,goal]
		line(h,sub,1146,y+84,340,21)
		progress(h,1146,y+105,330,n,goal,color)
		h.arrow(Vector2(1503,y+64),color)
	if a.games: line(h,"共 %d 战   %d 胜"%[a.games,a.won],1036,553,455,20,K.SUB)
	button(h,"rivals","对决记录",1028,589,243)
	button(h,"crowns","冠军构筑"+("  "+str(a.crowns.size()) if a.crowns else ""),1283,589,243)
	h.draw_line(Vector2(1033,681),Vector2(1520,681),K.LINE)
	var target=suggestion(a)
	var tip="已掌握全部战术"
	if a.mastered.size()<12:
		tip=("复现" if target in a.found else "探索")+"   ·   "+T.BOOK[race][target][0]
	if Path.level(book,race)<2:
		tip+="     "+("发现 1 项开启第二传承" if Path.level(book,race)==0 else "掌握 2 项开启第三传承")
	h.mid(tip,1026,733,502,20,K.TEAL)
	button(h,"atlas","战术图鉴",1026,765,237,false,true,false,66)
	button(h,"tournament","方境大典",1280,765,248,false,true,true,66)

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
	extraction={}
	recent_page=-1
	index=0
	compare=-1
	offset=0

func back(h):
	if page=="": return false
	match page:
		"home": page=""
		"versions":
			page=""
			h.go("decks")
		"extract":
			page="crowns"
			extraction={}
		_: page="home"
	h.buttons.clear()
	return true

func show(h):
	var race=h.trying
	var a=Path.read(h.m.profile.saga,race)
	h.title_bar(H.ALL[race].name+"  ·  英雄之路")
	marks(h,race,Vector2(1067,60),22)
	var tabs=[["atlas","战术图鉴"],["rivals","对决记录"],["crowns","冠军构筑"]]
	var current="crowns" if page=="extract" else page
	for j in tabs.size():
		button(h,tabs[j][0],tabs[j][1],52+j*216,108,205,tabs[j][0]==current)
	if page=="atlas":
		K.label(h,"掌握  %d / 12"%a.mastered.size(),1360,147,188,24,K.TEAL,true,true)
	elif Path.honors(a): line(h,Path.title(a,race),1092,147,423,23,K.GOLD)
	match page:
		"atlas": atlas(h,a)
		"crowns","extract": versions(h,a)
		"rivals": rivals(h,a)
	if h.expiry>h.m.tick: K.badge(h,Rect2(399,27,802,58),h.notice,K.GOLD,20)

# A passive checklist. Keep the same permanent tactic slots as the tracker.
func atlas(h,a):
	var levels=T.tiers(h.trying)
	for tier in T.TIERS.size():
		var x=52+758*(tier%2)
		var y=190+295*(tier/2)
		K.panel(h,Rect2(x,y,734,278),K.LINE)
		line(h,T.TIERS[tier],x+26,y+44,107,26,K.GOLD)
		for n in tier+1:
			h.jewel(Vector2(x+97+n*19,y+34),7,K.BRASS)
		var start=levels.find(tier)
		var count=levels.count(tier)
		var step=210./count
		for j in count:
			var i=start+j
			var row=T.BOOK[h.trying][i]
			var top=y+58+j*step
			var center=top+step*.5
			var done=i in a.mastered
			h.draw_line(Vector2(x+26,top),Vector2(x+708,top),Color(K.LINE,.85 if j==0 else .38))
			if done: K.check_seal(h,Vector2(x+39,center),13)
			line(h,row[0],x+66,center+8,119,24,K.TEAL if done else K.CREAM)
			var parts=h.card_lines(row[3],510,21)
			for n in parts.size():
				line(h,parts[n],x+193,center+7+26*n-13*(parts.size()-1),515,21,K.SUB)
	line(h,"首次触发后，在另一场实战中复现即可掌握",57,832,834,21,K.SUB)
	button(h,"edit","改牌" if deck>=D.PRESETS else "复制改牌",980,791,230)
	button(h,"play","带牌练习",1230,791,314,false,true,true)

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
	K.panel(h,Rect2(52,190,797,571))
	seal(h,Vector2(122,256),1,38,Path.honors(a)&1)
	line(h,"传奇",189,267,118,28,K.GOLD)
	var cups="夺冠 %d 次"%a.cups if a.cups else "夺冠 0 / 1"
	line(h,cups+"     击败 %d / 5"%mini(5,a.rivals.size()),382,265,418,23)
	var j=0
	for i in 8:
		if i==h.trying: continue
		var x=87+(j%4)*184
		var y=325+(j/4)*181
		var r=Rect2(x,y,158,112)
		var won=i in a.rivals
		h.art(200+i,r,1. if won else .45)
		K.edge(h,r,K.GOLD if won else K.LINE)
		if won: K.check_seal(h,r.end-Vector2(12,12),16)
		h.mid(H.ALL[i].name,x,y+146,158,21,K.CREAM if won else K.SUB)
		j+=1
	line(h,"同一对手只算一次。",87,723,728,20,K.SUB)
	K.panel(h,Rect2(875,190,668,571),K.LINE)
	if h.trying==1 and a.has("past"):
		if past_start>=0:
			ForgeView.past(h,self,a)
			button(h,"tournament","进入方境大典",1106,790,435,false,true,true)
			return
		button(h,"past","往届",1379,205,121)
	line(h,"荣誉收藏",914,251,400,28,K.GOLD)
	for i in 2:
		var n=a.mastered.size() if not i else a.rivals.size()
		var goal=12 if not i else 7
		var color=K.GOLD if i else K.TEAL
		var y=321+76*i
		seal(h,Vector2(942,y),2-i,26,n==goal)
		line(h,"七境制霸" if i else "全图鉴",993,y+8,161,23,color if n==goal else K.SUB)
		progress(h,1148,y-4,218,n,goal,color)
		line(h,"%d / %d"%[n,goal],1392,y+8,112,22)
	h.draw_line(Vector2(914,455),Vector2(1503,455),K.LINE)
	line(h,"上次收获",917,522,338,25,K.GOLD)
	if a.recent.is_empty():
		line(h,"暂无战绩",917,601,558,21,K.SUB)
	else:
		var next=recent_page+1
		var label="完整记录" if next==0 else "下一页"
		if next*4>=a.recent.size():
			next=-1
			label="收起"
		button(h,"recent:"+str(next),label,1306,484,197)
		if recent_page<0:
			draw_highlights(h,highlights(a.recent),917,592,586,56)
		else:
			for i in mini(4,a.recent.size()-4*recent_page):
				line(h,record_text(a.recent[i+4*recent_page]),917,586+i*43,590,20)
	button(h,"tournament","进入方境大典",1106,790,435,false,true,true)

# Deck history belongs to the deck library, outside the hero's three tabs.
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
	return a.crowns if page in ["crowns","extract"] else Path.deck_versions(Path.style(a,chosen))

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
	line(h,"牌组版本" if page=="versions" else "冠军构筑",87,252,251,28,K.GOLD)
	if page=="versions":
		button(h,"score_mode",SCORE_LABELS[score_filter]+"   ›",367,216,160,score_filter!=0)
	if list.is_empty():
		line(h,"夺冠后自动收藏",626,286,840,27,K.GOLD)
		line(h,"保留出战牌、祝福与宝物。",626,335,842,21,K.SUB)
		button(h,"tournament","进入大典",628,389,320,false,true,true)
		return
	index=clampi(index,0,list.size()-1)
	var v=list[index]
	var start=index/6*6
	for i in mini(6,list.size()-start):
		var j=start+i
		if page=="versions":
			version_entry(h,s,list[j],j,286+74*i)
		else:
			var prefix="对照   " if compare==j else ("%02d   "%(j+1))
			button(h,"record:"+str(j),prefix+list[j].name,81,289+74*i,447,j==index)
	if list.size()>6:
		button(h,"record:"+str(start-1),"上一页",81,765,209,false,start>0)
		button(h,"record:"+str(start+6),"下一页",314,765,213,false,start+6<list.size())
	if page=="extract":
		core_view(h)
		return
	var lines=[]
	var art=[]
	var modern=page=="crowns" and not v.cards.is_empty()
	var delta=compare>=0 and compare!=index and not modern
	if page=="versions" and delta:
		score_panel(h,s,list[compare],compare+1,625)
		h.arrow(Vector2(1063,254),K.SUB)
		score_panel(h,s,v,index+1,1100)
		if h.trying==1:
			var before=list[compare].counts
			var link=Path.Forge.compare(s,before,v.counts,Path.deck_key(before),Path.deck_key(v.counts),[-1,Path.C.DUEL,Path.C.FLAGS,Path.C.FESTIVAL][score_filter])
			if link: line(h,link,627,315,861,19,K.TEAL)
	else:
		var title="第 %d 版"%(index+1) if page=="versions" else v.name
		line(h,title,628,250,851,27,K.GOLD)
	if modern:
		line(h,"%d 战  ·  %s  ·  %s  ·  %d 张出战牌"%[v.length,F.DIFFICULTY[v.diff],F.TRACKS[h.trying][v.lane],v.cards.size()],626,294,872,20,K.TEAL)
		if v.get("forge_links",{}).values().any(func(link):return link.only):
			line(h,"含巡礼专属联动",1295,294,230,19,K.GOLD)
		var stacks={}
		for c in v.cards:
			var key=Vector3i(c.k,c.mod,c.get("rite",-1))
			if key not in stacks: stacks[key]=[F.title(c),0]
			stacks[key][1]+=1
		for key in stacks:
			var stack=stacks[key]
			art.append(key.x)
			lines.append(stack[0]+("  ×%d"%stack[1] if stack[1]>1 else ""))
		for id in v.signs: lines.append(("旧版宝物 · " if id in F.RELICS else "祝福 · ")+F.effects([id]))
		for id in v.get("relics",[]):
			var num=v.slots.find(id)
			lines.append(("装备 %d · "%[num+1] if num>=0 else "背包 · ")+F.effects([id]))
	elif delta:
		if page=="crowns": line(h,"第 %d 版   →   第 %d 版"%[compare+1,index+1],626,294,856,21,K.TEAL)
		lines=Path.changes(list[compare].counts,v.counts)
		for k in D.LIST:
			if list[compare].counts[k]!=v.counts[k]: art.append(k)
		if lines.is_empty(): lines.append("同牌表，战绩共享" if page=="versions" else "两版牌表相同")
	else:
		if page=="versions":
			var pair=score_for(s,v)
			line(h,"%d 胜   %d 负"%pair if pair!=[0,0] else "暂无记录",628,296,192,22)
			line(h,rate(pair),826,296,94,23,K.TEAL)
			score_bar(h,935,285,228,pair)
			if index==compare: line(h,"选择另一版",1302,295,195,20,K.GOLD)
		else:
			line(h,"选择另一版查看增减" if index==compare else "20 张出战牌",626,294,862,21,K.TEAL)
		for k in D.LIST:
			if v.counts[k]:
				art.append(k)
				lines.append(D.CARDS[k].n+"  ×%d"%v.counts[k])
	for i in mini(CARDS_PER_PAGE,lines.size()-offset):
		var n=i+offset
		var x=626+(i%3)*296
		var y=325+(i/3)*83
		if n<art.size():
			var rect=Rect2(x,y,61,61)
			h.art(art[n],rect)
			K.edge(h,rect,K.LINE,10.,1.5)
			var ink=K.CREAM
			if delta: ink=K.TEAL if lines[n].begins_with("+") else K.DANGER
			line(h,lines[n],x+74,y+39,208,20,ink)
		else:
			h.jewel(Vector2(x+19,y+31),9,K.GOLD)
			line(h,lines[n],x+43,y+39,235,20,K.GOLD)
	if lines.size()>CARDS_PER_PAGE:
		var pages=ceili(lines.size()/float(CARDS_PER_PAGE))
		button(h,"flip:"+str(lines.size()),"%d / %d   ›"%[1+offset/CARDS_PER_PAGE,pages],1324,763,177)
	if modern:
		button(h,"extract","提取核心",625,762,230)
		button(h,"test_crown","试用冠军打法",874,762,327,false,true,true)
	else:
		button(h,"compare","取消对照" if compare>=0 else "设为对照",625,762,239)
		button(h,"restore","另存并改牌",881,762,210)
		if page=="versions": button(h,"test_version","试战",1106,762,152,false,true,true)

func core_view(h):
	line(h,"提取核心",627,254,308,28,K.GOLD)
	line(h,"%d / %d"%[extraction.picked.size(),D.DECK_SIZE],1367,254,141,25,K.TEAL)
	var keys=extraction.pool.keys()
	for i in mini(CARDS_PER_PAGE,keys.size()-core_offset):
		var k=keys[core_offset+i]
		var x=624+(i%3)*297
		var y=287+(i/3)*90
		var included=k in extraction.picked
		h.choice_frame("road:core:"+str(k),Rect2(x,y,281,80),included)
		h.art(k,Rect2(x+10,y+9,62,62),1. if included else .65)
		line(h,D.CARDS[k].n,x+84,y+48,143,21,K.CREAM if included else K.SUB)
		line(h,"×%d"%extraction.pool[k],x+233,y+48,42,19,K.SUB)
		if included: K.check_seal(h,Vector2(x+65,y+62),13)
	button(h,"core_cancel","取消",625,762,205)
	button(h,"core_edit","去组牌",849,762,344,false,not extraction.picked.is_empty(),true)
	if keys.size()>CARDS_PER_PAGE:
		var pages=ceili(keys.size()/float(CARDS_PER_PAGE))
		button(h,"core_next","%d / %d   ›"%[1+core_offset/CARDS_PER_PAGE,pages],1324,763,177)

func begin_core(h,a):
	var v=a.crowns[index]
	if v.cards.is_empty(): return
	var plan=Path.core_draft(v,h.trying)
	if plan.picked.is_empty():
		h.tip("没有可带出的常规牌")
		return
	extraction=plan
	core_offset=0
	page="extract"

func edit_core(h):
	if extraction.picked.is_empty(): return
	if h.m.profile.decks.size()>=h.m.profile.LIMIT:
		h.tip("已有 15 副自组牌，请先腾出空位")
		return
	var label=H.ALL[h.trying].name+"·"+F.TRACKS[h.trying][extraction.lane]+"核心"
	h.edit_deck(-1,false,{"name":label,"cards":extraction.picked})

func saved_deck(h):
	deck=h.m.deck
	if page!="extract": return
	page="crowns"
	extraction={}
	offset=0
	compare=-1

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
		h.tip("请先提取核心")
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
		"atlas","rivals","crowns":
			page=op
			extraction={}
			recent_page=-1
			offset=0
			compare=-1
			if op=="crowns": index=maxi(0,a.crowns.size()-1)
		"recent": recent_page=i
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
		"extract": begin_core(h,a)
		"core":
			if not Path.toggle_core(extraction,i): h.tip("最多 20 张")
		"core_next":
			core_offset+=CARDS_PER_PAGE
			if core_offset>=extraction.pool.size(): core_offset=0
		"core_edit": edit_core(h)
		"core_cancel": back(h)
		"record":
			if page=="extract": back(h)
			index=i
			offset=0
		"flip": offset=offset+CARDS_PER_PAGE if offset+CARDS_PER_PAGE<i else 0
		"compare": compare=index if compare<0 else -1;offset=0
		"edit":
			if deck<D.PRESETS and p.decks.size()>=p.LIMIT:
				h.tip("已有 15 副自组牌，请先腾出空位")
				return
			h.edit_deck(deck)
		"play","tournament":
			var old=[p.hero,m.deck]
			p.hero=h.trying
			m.deck=deck
			if not m.save_options():
				p.hero=old[0]
				m.deck=old[1]
				h.tip(p.last_issue)
				return
			m.strategy=Path.C.FESTIVAL if op=="tournament" else Path.C.DUEL
			h.festival_view.reset()
			h.festival_view.race=h.trying
			h.go("setup")


func after_battle(h,atlas_page):
	var m=h.m
	var race=m.g.heroes[0].race
	var id=m.journey.identity.get("style",-1)
	m.lobby()
	if atlas_page:
		h.activate("heroes")
		h.activate("race"+str(race))
		page="atlas"
	else:
		h.activate("decks")
		open_history(h,race,id,id in Path.collections(m.profile,race))
	h.buttons.clear()


static func review_page(journey,full_record):
	if not full_record: return 0 if journey.review<0 else -1
	return journey.review+1 if journey.review*REVIEW_ROWS<journey.summary.size() else 0

static func report(h,t):
	var m=h.m
	var race=m.g.heroes[0].race
	var a=Path.read(m.profile.saga,race)
	var summary=m.journey.summary
	var page_num=m.journey.review
	var items=highlights(summary)
	var lead=items[0] if items else ["","本局暂无新战术"]
	if race==1: lead=ForgeView.lead(m,items)
	if m.journey.save_failed: lead=["进度未保存","点继续重试"]
	if race==1 and not lead[1] and page_num<0:return
	var honor=lead[0]=="荣誉达成"
	var x=1205
	K.panel(h,Rect2(x,152,346,375),K.GOLD if honor else K.LINE)
	K.label(h,H.ALL[race].name+"  ·  英雄之路",x+23,202,295,23,K.GOLD,true,true)
	var rank=Path.honors(a)
	var center=Vector2(x+(144 if rank==3 else 173),256)
	marks(h,race,center,26)
	if not rank:
		K.label(h,"掌握 %d / 8    ·    对手 %d / %d"%[Path.Forge.breadth(a),a.rivals.size(),7 if a.rivals.size()>5 else 5],x+14,261,319,20,K.TEAL,true)
	if honor and m.animals and m.g.winner==0:
		var r=32.+10.*sin(t*4.)
		h.draw_circle(center,r,Color(K.GOLD,.5),false,2.,true)
	var evidence={}
	if race==1 and m.g.research:evidence=m.g.research.forge.links.get(lead[1],{})
	var pair=evidence and evidence.cards.size()>=2
	if pair:
		for j in 2:
			var rect=Rect2(x+94+j*96,314,61,61)
			h.art(evidence.cards[j],rect)
			K.edge(h,rect,K.BRASS)
		h.arrow(Vector2(x+172,344),K.TEAL)
	K.label(h,lead[0],x+22,305 if pair else 332,301,21,K.TEAL,true)
	var y=413 if pair else 376
	for part in h.card_lines(lead[1],293,24):
		K.label(h,part,x+22,y,301,24,K.GOLD if honor else K.CREAM,true,true)
		y+=34
	K.button(h,"review",Rect2(x+27,439,292,60),"本局复盘",K.Role.NORMAL,false,true,21)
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
