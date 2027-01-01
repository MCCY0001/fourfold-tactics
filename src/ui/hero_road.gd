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
# Example card per technique. -1 uses the combat skill icon.
const SAMPLE = [
	[-1,4,42,42,21,21,4,4,138,4,42,4],
	[-1,47,47,48,110,107,49,48,111,50,51,109],
	[-1,5,55,-1,53,13,55,5,5,-1,53,149],
	[59,-1,60,21,59,-1,60,21,60,60,-1,59],
	[-1,66,67,66,133,67,-1,67,66,67,67,0],
	[-1,76,73,-1,76,-1,76,73,73,154,76,159],
	[77,-1,79,78,-1,165,77,79,77,167,166,79],
	[-1,84,-1,84,84,84,88,84,84,84,115,88]
]
var page=""
var pick=0
var clue=0
var chosen=-1
var deck=0
var index=0
var compare=-1
var offset=0
var renaming=false
var methods_page=-1
var show_scores=false
var choosing_deck=false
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
	var representative=Path.style(a,a.featured)
	if representative: line(h,representative.name,1036,553,275,24,K.GOLD)
	if a.games: line(h,"共 %d 战   %d 胜"%[a.games,a.won],1306 if representative else 1036,553,213,20,K.SUB)
	button(h,"styles","我的流派",1028,589,243)
	button(h,"crowns","冠军构筑"+("  "+str(a.crowns.size()) if a.crowns else ""),1283,589,243)
	h.draw_line(Vector2(1033,681),Vector2(1520,681),K.LINE)
	var target=suggestion(a)
	var tip="已掌握全部战术"
	if a.mastered.size()<12:
		var shown=target in a.found or T.tiers(race)[target]<3
		tip=("复现" if target in a.found else "探索")+"   ·   "+(T.BOOK[race][target][0] if shown else "隐藏战术")
	if Path.level(book,race)<2:
		tip+="     "+("发现 1 项开启第二传承" if Path.level(book,race)==0 else "掌握 2 项开启第三传承")
	h.mid(tip,1026,733,502,20,K.TEAL)
	button(h,"focus","战术图鉴",1026,765,237,false,true,false,66)
	button(h,"tournament","方境大典",1280,765,248,false,true,true,66)

func options(h):
	var race=h.trying
	var all=D.ROUTES[race]+[0,1,2,3]
	for i in h.m.profile.decks.size():
		if D.compatible(h.m.profile.decks[i].counts,race): all.append(i+D.PRESETS)
	return all

func loadout(h):
	return h.m.profile.get_deck(deck) if deck>=D.PRESETS else D.preset(deck,h.trying)

func reset(h):
	sign_page=-1
	past_start=-1
	choosing_deck=false
	var opts=options(h)
	deck=h.m.deck if h.m.deck in opts else opts[0]
	var p=h.m.profile
	var a=Path.read(p.saga,h.trying)
	chosen=Path.linked(p,h.trying,deck)
	if chosen<0: chosen=a.featured
	pick=suggestion(a)
	score_filter=0
	extraction={}
	clue=0
	methods_page=-1
	show_scores=false
	recent_page=-1
	index=0
	compare=-1
	offset=0

func back(h):
	if page=="": return false
	match page:
		"home": page=""
		"versions","name": page="styles"
		"extract":
			page="crowns"
			extraction={}
		_: page="home"
	hide_field(h)
	h.buttons.clear()
	return true

func hide_field(h):
	h.input.release_focus()
	h.input.hide()
	h.input.placeholder_text="输入牌组名称"
	h.input.position=Vector2(1125,82)

func show(h):
	var race=h.trying
	var a=Path.read(h.m.profile.saga,race)
	h.title_bar(H.ALL[race].name+"  ·  英雄之路")
	marks(h,race,Vector2(1067,60),22)
	var tabs=[["atlas","战术图鉴"],["rivals","对决记录"],["styles","我的流派"],["crowns","冠军构筑"]]
	var current="crowns" if page=="extract" else page
	for j in tabs.size():
		button(h,tabs[j][0],tabs[j][1],52+j*216,108,205,tabs[j][0]==current)
	if page=="atlas":
		line(h,"发现  %d / 12       掌握  %d / 12"%[a.found.size(),a.mastered.size()],1116,148,409,23,K.TEAL)
	elif Path.honors(a): line(h,Path.title(a,race),1092,147,423,23,K.GOLD)
	match page:
		"atlas": atlas(h,a)
		"styles","name": styles(h,a)
		"crowns","versions","extract": versions(h,a)
		"rivals": rivals(h,a)
	if h.expiry>h.m.tick: K.badge(h,Rect2(399,27,802,58),h.notice,K.GOLD,20)

func select_deck(h):
	button(h,"deckprev","‹",53,793,65)
	button(h,"decknext","›",536,793,65)
	h.mid(loadout(h).name,122,830,410,23,K.CREAM)
	var id=Path.linked(h.m.profile,h.trying,deck)
	var style=Path.style(Path.read(h.m.profile.saga,h.trying),id)
	line(h,"未关联流派" if style.is_empty() else "记录至   "+style.name,633,830,332,20,K.SUB)
	button(h,"edit","改牌" if deck>=D.PRESETS else "复制改牌",980,791,230)
	button(h,"play","带牌练习",1230,791,314,false,true,true)

static func tactic_art(h,race,i,rect):
	var card=SAMPLE[race][i]
	if card<0:
		h.skill_art(race,rect.get_center(),rect.size.x*.47)
	else:
		h.art(card,rect)
		K.edge(h,rect,K.BRASS)

func atlas(h,a):
	var race=h.trying
	K.panel(h,Rect2(52,188,790,573),K.LINE)
	for tier in T.TIERS.size():
		var y=234+tier*137
		line(h,T.TIERS[tier],86,y,154,21,K.SUB)
		h.draw_line(Vector2(150,y-8),Vector2(810,y-8),K.LINE)
		var count=T.tiers(race).count(tier)
		var width=(738.-12.*count)/count
		for j in count:
			var i=T.tiers(race).find(tier)+j
			var x=84+j*(width+12.)
			var found=i in a.found
			var title=T.BOOK[race][i][0] if tier<3 or found else "？？？"
			h.choice_frame("road:pick:"+str(i),Rect2(x,y+16,width,76),i==pick)
			var p=Vector2(x+30,y+54)
			if i in a.mastered: K.check_seal(h,p,13)
			elif found: h.jewel(p,10,K.GOLD)
			else: h.draw_circle(p,9,K.LINE,false,2.,true)
			line(h,title,x+55,y+62,width-65,23,K.CREAM if found or i==pick else K.SUB)
	K.panel(h,Rect2(864,188,680,573))
	var row=T.BOOK[race][pick]
	if race==1 and a.has("past"):
		if past_start>=0:
			ForgeView.past(h,self,a)
			select_deck(h)
			return
		button(h,"past","往届",1379,205,121)
	var level=T.tiers(race)[pick]
	var found=a.found.get(pick,{})
	var reveal=3 if found else mini(3,3-level+clue)
	var card=SAMPLE[race][pick]
	var art_rect=Rect2(906,230,152,152)
	if reveal>=2:
		tactic_art(h,race,pick,art_rect)
	else:
		h.draw_circle(art_rect.get_center(),64,K.INSET)
		h.mid("？",906,326,152,54,K.GOLD)
	line(h,row[0] if reveal>=2 or level<3 else "未知战术",1091,275,401,34,K.GOLD)
	if reveal>=2: line(h,row[2],1091,326,401,22,K.SUB)
	if pick in a.mastered:
		K.check_seal(h,Vector2(1103,362),12)
		line(h,"已掌握",1129,370,355,21,K.TEAL)
	elif found:
		h.jewel(Vector2(1103,362),10,K.GOLD)
		line(h,"实战复现一次即可掌握",1129,370,363,21,K.GOLD)
	elif reveal>=2:
		line(h,"待发现",1091,370,401,21,K.SUB)
	h.draw_line(Vector2(906,417),Vector2(1501,417),K.LINE)
	if found and methods_page>=0:
		var start=methods_page*3
		if not found.ways and a.has("past"):line(h,"旧版记录可在「往届」查看",908,474,559,21,K.SUB)
		for j in mini(3,found.ways.size()-start):
			var label=found.ways[start+j]
			var played=a.get("plays",{}).get(label,{})
			line(h,label,908,466+39*j,366,22)
			if played:
				line(h,"已复现" if played.games>=2 else "初见",1333,466+39*j,145,20,K.TEAL)
		if found.ways.size()>3:
			var next=methods_page+1 if start+3<found.ways.size() else 0
			button(h,"ways:"+str(next),"翻页",908,575,156)
	else:
		if reveal>0:
			var parts=h.card_lines(row[3] if reveal==3 else row[1],590,24)
			for j in parts.size():
				line(h,parts[j],908,476+41*j,592,24)
		if reveal<3:
			button(h,"clue",["揭开谜面","查看机制","查看条件"][reveal],907,510 if reveal==0 else 562,594,true)
		elif card>=0:
			var copies=loadout(h).counts[card]
			line(h,"牌组内  × %d"%copies if copies else "未带参考牌",908,609,280,20,K.SUB if copies else K.GOLD)
	if found:
		button(h,"methods","返回条件" if methods_page>=0 else "打法记录  ·  %d 次"%found.count,1215,575,286)
	if reveal>=2:
		var source="参考牌   "+D.CARDS[card].n if card>=0 else "传记   "+H.ALL[race].skill
		button(h,"card",source,907,660,289)
	button(h,"styles","调整流派",1215,660,286)
	select_deck(h)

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
	line(h,"荣誉收藏",914,251,540,28,K.GOLD)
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

func styles(h,a):
	var p=h.m.profile
	var s=Path.style(a,chosen)
	K.panel(h,Rect2(52,192,650,565),K.LINE)
	K.panel(h,Rect2(725,192,819,565))
	line(h,"流派  %d"%a.styles.size(),86,250,308,27,K.GOLD)
	button(h,"new","＋ 新建流派",442,211,220)
	var start=maxi(0,chosen)/5*5
	for i in mini(5,a.styles.size()-start):
		var j=i+start
		var v=a.styles[j]
		var y=288+76*i
		h.choice_frame("road:style:"+str(j),Rect2(84,y,578,65),chosen==j)
		line(h,v.name,105,y+42,332,22,K.GOLD if chosen==j else K.CREAM)
		if a.featured==j: h.jewel(Vector2(626,y+32),10,K.GOLD)
		line(h,"%d 胜   %d 负"%[v.wins,v.losses],444,y+42,163,20,K.SUB)
	if a.styles.is_empty():
		line(h,"选好下方牌组，新建流派。",92,361,550,24,K.SUB)
	if a.styles.size()>5:
		button(h,"style:"+str(start-1),"上一页",86,683,172,false,start>0)
		button(h,"style:"+str(start+5),"下一页",489,683,172,false,start+5<a.styles.size())
	if page=="name":
		line(h,"更改流派名称" if renaming else "新建流派并关联下方牌组",775,290,665,27,K.GOLD)
		line(h,"最多 12 字，已收藏的版本不改名。" if renaming else "最多 12 字",775,347,691,21,K.SUB)
		button(h,"styles","取消",773,508,251)
		button(h,"save","确认",1041,508,272,false,true,true)
	elif not s.is_empty():
		line(h,s.name,766,259,397,28,K.GOLD)
		button(h,"rename","改名",1175,215,138)
		button(h,"feature","代表流派",1328,215,174,chosen==a.featured)
		button(h,"scores","常用战术" if show_scores else "对手战绩",1288,300,214)
		if show_scores:
			line(h,"对手战绩",768,341,480,24,K.GOLD)
			for i in 8:
				var x=768+i%4*186
				var y=374+i/4*77
				var score=s.foes.get(i,[0,0])
				h.art(200+i,Rect2(x,y,59,59),1. if i in s.foes else .45)
				line(h,H.ALL[i].name,x+70,y+23,108,19)
				var text="%d 胜 %d 负"%[score[0],score[1]] if i in s.foes else "—"
				line(h,text,x+70,y+52,108,18,K.SUB)
		elif h.trying!=1 or not ForgeView.signature(h,self,s):
			line(h,"常用战术",768,341,219,24,K.GOLD)
			if s.trials: line(h,"试炼 %d 场"%s.trials,971,341,270,20,K.SUB)
			var names=s.tactics.keys()
			names.sort_custom(func(i,j):return s.tactics[i]>s.tactics[j])
			if names.is_empty(): line(h,"带牌练习后记录打法",768,448,700,22,K.SUB)
			for j in mini(3,names.size()):
				var i=names[j]
				var x=768+j*249
				var r=Rect2(x,391,94,94)
				tactic_art(h,h.trying,i,r)
				line(h,T.BOOK[h.trying][i][0],x+108,428,131,22)
				line(h,"× %d"%s.tactics[i],x+108,466,129,22,K.TEAL)
		h.draw_line(Vector2(768,546),Vector2(1501,546),K.LINE)
		var linked=Path.linked(p,h.trying,deck)==chosen
		button(h,"versions","版本对比  "+str(s.versions.size()),1256,586,244,false,not s.versions.is_empty())
		if not linked and s.get("quick",false) and s.has("last") and not s.modern:
			button(h,"choose_deck","收起牌组" if choosing_deck else "关联其他牌组",766,586,223,choosing_deck)
			if not choosing_deck:
				var cards=p.make_deck(s.name,s.last).pics
				for i in cards.size():
					h.art(cards[i],Rect2(768+69*i,665,60,60))
				line(h,"上场牌组",991,706,206,21,K.SUB)
				button(h,"latest","继续试战",1256,665,244,false,true,true)
				return
			button(h,"link","关联此牌组",1004,586,239)
		else:
			button(h,"unlink" if linked else "link","解除关联" if linked else "关联此牌组",766,586,225)
			button(h,"keep","收藏此版",1004,586,239,false,linked)
		var hint="关联下方牌组后可收藏版本" if not linked and not s.has("last") else ""
		if s.has("last") and linked:
			if s.modern: hint="上场巡礼   ·   %d 张出战牌"%s.last.size()
			else:
				var diff=Path.changes(s.last,loadout(h).counts)
				if diff: hint="较上场    "+"    ".join(diff.slice(0,3))
		if hint: line(h,hint,766,706,727,20,K.SUB)
	else:
		line(h,"从熟悉的打法开始",768,267,708,30,K.GOLD)
		for j in 3:
			var d=D.preset(D.ROUTES[h.trying][j],h.trying)
			h.art(d.pics[0],Rect2(768,319+120*j,112,97))
			line(h,d.name,909,355+120*j,550,25)
			line(h,d.get("tag",d.kind),909,393+120*j,558,20,K.TEAL)
	if page!="name": select_deck(h)

func records(a):
	return a.crowns if page in ["crowns","extract"] else Path.style(a,chosen).get("versions",[])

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
	line(h,"对照" if compare==j else "%02d"%(j+1),98,y+39,56,20,K.GOLD if compare==j else K.SUB)
	var label=v.name.rsplit(" · ",true,1)[-1]
	line(h,label,157,y+39,262,21)
	line(h,rate(score_for(s,v)),434,y+39,80,21,K.TEAL)

func versions(h,a):
	var list=records(a)
	K.panel(h,Rect2(53,195,507,651),K.LINE)
	K.panel(h,Rect2(587,195,956,651))
	var s=Path.style(a,chosen)
	line(h,"关键版本" if page=="versions" else "冠军构筑",87,252,251,28,K.GOLD)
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
		core_view(h,a,v)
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
		line(h,v.name,628,250,851,27,K.GOLD)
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

func core_view(h,a,v):
	line(h,"提取核心",627,254,308,28,K.GOLD)
	line(h,"%d / %d"%[extraction.picked.size(),D.DECK_SIZE],1367,254,141,25,K.TEAL)
	var source=Path.style(a,v.get("style",-1))
	if source:
		var label=("已关联   " if extraction.style>=0 else "关联   ")+source.name
		button(h,"core_link",label,941,217,361,extraction.style>=0)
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
	if Path.style(a,plan.style).is_empty(): plan.style=-1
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
	if extraction.style>=0: chosen=extraction.style
	page="styles"
	show_scores=false
	extraction={}
	offset=0
	compare=-1

func naming(h,rename):
	renaming=rename
	page="name"
	h.input.text=Path.read(h.m.profile.saga,h.trying).styles[chosen].name if rename else ""
	h.input.placeholder_text="输入流派名称"
	h.input.position=Vector2(773,397)
	h.input.show()
	h.input.grab_focus()

func change(h,op,option=-1):
	var m=h.m
	var race=h.trying
	var p=m.profile
	var saved=[p.saga,p.decks,p.hero,m.deck,chosen]
	p.saga=p.saga.duplicate(true)
	p.decks=p.decks.duplicate(true)
	var a=Path.write(p.saga,race)
	var s=Path.style(a,chosen)
	var fail=""
	var message="已保存"
	match op:
		"link","unlink": Path.link(p,race,deck,chosen if op=="link" else -1)
		"feature": a.featured=chosen
		"signature":
			var opts=Path.Forge.signatures(s)
			if option not in range(opts.size()):return
			s.signature=opts[option]
			sign_page=-1
			message="招牌 · "+s.signature
		"save":
			var label=h.input.text.strip_edges()
			if label=="" or a.styles.any(func(x):return x.name==label): fail="请输入未使用的流派名称"
			elif renaming: s.name=label
			else:
				chosen=Path.create(a,label)
				Path.link(p,race,deck,chosen)
		"keep":
			var d=loadout(h)
			var label=s.name+" · "+d.name
			s.versions.append(Path.version(label,d.counts))
			message="已收藏第 %d 版"%s.versions.size()
		"restore":
			var v=records(a)[index]
			if p.decks.size()>=p.LIMIT: fail="已有 15 副自组牌，请先在我的牌组腾出空位"
			elif v.get("cards",[]) or not D.compatible(v.counts,race): fail="请先提取核心"
			else:
				p.hero=race
				var label=h.Workshop.free_name(h,H.ALL[race].name+"·留档副本")
				p.decks.append(p.make_deck(label,v.counts))
				m.deck=D.PRESETS+p.decks.size()-1
	if fail!="" or not m.save_options():
		p.saga=saved[0]
		p.decks=saved[1]
		p.hero=saved[2]
		m.deck=saved[3]
		chosen=saved[4]
		h.tip(fail if fail!="" else p.last_issue)
		return
	if op=="save":
		page="styles"
		hide_field(h)
	if op=="restore":
		choosing_deck=true
		deck=m.deck
		h.edit_deck(deck)
		return
	h.tip(message)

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
		"signature":change(h,op,i)
		"home","dress":
			page="home" if op=="home" else ""
			reset(h)
		"atlas","styles","rivals","crowns","versions":
			hide_field(h)
			page=op
			extraction={}
			show_scores=false
			recent_page=-1
			methods_page=-1
			offset=0
			compare=-1
			if op in ["versions","crowns"]: index=maxi(0,records(a).size()-1)
		"focus":
			page="atlas"
			pick=suggestion(a)
			clue=0
			methods_page=-1
		"pick":
			pick=i
			clue=0
			methods_page=-1
		"methods": methods_page=0 if methods_page<0 else -1
		"ways": methods_page=i
		"choose_deck": choosing_deck=not choosing_deck
		"scores": show_scores=not show_scores
		"recent": recent_page=i
		"clue": clue+=1
		"card":
			var k=SAMPLE[h.trying][pick]
			m.book=true
			if k>=0: h.library.open_tale(k)
			else: h.library.open_volume(8,H.ALL[h.trying].name+" ·")
		"new","rename": naming(h,op=="rename")
		"style":
			hide_field(h)
			page="styles"
			chosen=i
			choosing_deck=false
			show_scores=false
		"deckprev","decknext":
			var opts=options(h)
			deck=opts[posmod(opts.find(deck)+(1 if op=="decknext" else -1),opts.size())]
		"link","unlink","keep","feature","save","restore": change(h,op)
		"score_mode": score_filter=(score_filter+1)%SCORE_LABELS.size()
		"test_crown":
			m.Tryout.from_crown(m,h.trying,a.crowns[index])
		"latest","test_version":
			var s=Path.style(a,chosen)
			m.Tryout.launch(m,h.trying,s.last if op=="latest" else s.versions[index].counts,chosen,s.name)
		"extract": begin_core(h,a)
		"core":
			if not Path.toggle_core(extraction,i): h.tip("最多 20 张")
		"core_link":
			extraction.style=-1 if extraction.style>=0 else a.crowns[index].style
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
	var first=-1
	var tr=m.g.research
	if tr!=null:
		if tr.learned: first=tr.learned[0]
		elif tr.totals:
			first=tr.totals.keys()[0]
			for i in tr.totals:
				var prefix="掌握 · "+T.BOOK[race][i][0]+"   "
				if m.journey.summary.any(func(row):return row.begins_with(prefix)):
					first=i
					break
	var association=m.journey.identity.get("style",-1)
	m.lobby()
	h.activate("heroes")
	h.activate("race"+str(race))
	reset(h)
	if association>=0: chosen=association
	if first>=0: pick=first
	page="atlas" if atlas_page else "styles"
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
	K.button(h,"review_styles",Rect2(622,681,268,65),"我的流派",K.Role.NORMAL,false,m.journey.settled)
	K.button(h,"review",Rect2(938,681,316,65),"返回结算",K.Role.PRIMARY)
