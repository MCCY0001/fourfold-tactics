extends RefCounted
const Path = preload("res://src/app/hero_path.gd")
const D = Path.D
const T = Path.T
const K = preload("res://src/ui/command_theme.gd")
const H = D.H
const F = Path.F
# Cards that can demonstrate each technique. Hero skills use their portrait.
const SAMPLE = [
	[-1,4,42,42,21,21,4,4,138,4,42,4],
	[11,-1,47,-1,47,11,47,47,106,47,52,106],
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

func overview(h):
	var race=h.trying
	var book=h.m.profile.saga
	var a=Path.read(book,race)
	var rank=Path.honors(a)
	line(h,"英雄之路",1034,177,225,32,K.GOLD)
	line(h,"传承  %d / 3"%mini(3,Path.level(book,race)+1),1362,173,158,20,K.TEAL)
	for i in 2:
		var y=208+138*i
		var bit=i+1
		var color=K.GOLD if not i else K.TEAL
		var r=Rect2(1025,y,505,121)
		var id="road:"+("rivals" if not i else "atlas")
		h.choice_frame(id,r,false)
		seal(h,Vector2(1086,y+60),bit,37,rank & bit)
		var label="传奇" if not i else "宗师"
		if rank & bit: label+="   ·   "+T.TITLES[race][i]
		line(h,label,1146,y+47,350,26,color)
		var sub="夺冠 %d / 1     击败 %d / 5 位对手"%[a.cups,a.rivals.size()] if not i else "掌握 %d / 8     已发现 %d / 12"%[a.mastered.size(),a.found.size()]
		line(h,sub,1146,y+88,355,20)
		h.arrow(Vector2(1503,y+40),color)
	var representative=Path.style(a,a.featured)
	line(h,"代表流派   /   "+representative.get("name","尚未选择"),1036,526,472,24,K.GOLD)
	line(h,"共 %d 场实战    %d 胜    冠军构筑 %d 份"%[a.games,a.won,a.crowns.size()],1036,568,463,20,K.SUB)
	button(h,"styles","我的流派",1028,600,243)
	button(h,"crowns","冠军构筑",1283,600,243)
	h.draw_line(Vector2(1033,683),Vector2(1520,683),K.LINE)
	var next="尝试英雄技能，发现第一项战术"
	if not a.found.is_empty(): next="在另一场实战中复现，掌握两项开放第三传承" if Path.level(book,race)<2 else "任意掌握八项战术，获得宗师荣誉"
	if a.found.is_empty() and Path.level(book,race)>=2: next="已保留旧传承，试试图鉴中的基础战术"
	if rank&2: next="十二战术全掌握" if a.mastered.size()==12 else "再掌握 %d 项即可集齐全图鉴"%(12-a.mastered.size())
	line(h,next,1033,733,482,20,K.TEAL)
	button(h,"atlas","查看战术图鉴",1026,769,502,false,true,true,66)

func options(h):
	var race=h.trying
	var all=D.ROUTES[race]+[0,1,2,3]
	for i in h.m.profile.decks.size():
		if D.compatible(h.m.profile.decks[i].counts,race): all.append(i+D.PRESETS)
	return all

func loadout(h):
	return h.m.profile.get_deck(deck) if deck>=D.PRESETS else D.preset(deck,h.trying)

func reset(h):
	var opts=options(h)
	deck=h.m.deck if h.m.deck in opts else opts[0]
	var p=h.m.profile
	var a=Path.read(p.saga,h.trying)
	chosen=Path.linked(p,h.trying,deck)
	if chosen<0: chosen=a.featured
	pick=0
	clue=0
	index=0
	compare=-1
	offset=0

func back(h):
	if page=="": return false
	match page:
		"home": page=""
		"versions","name": page="styles"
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
	for j in tabs.size():
		button(h,tabs[j][0],tabs[j][1],52+j*216,108,205,tabs[j][0]==page)
	line(h,Path.title(a,race) if Path.honors(a) else "已发现 %d 项    ·    已掌握 %d 项"%[a.found.size(),a.mastered.size()],1036,147,491,24,K.GOLD)
	match page:
		"atlas": atlas(h,a)
		"styles","name": styles(h,a)
		"crowns","versions": versions(h,a)
		"rivals": rivals(h,a)
	if h.expiry>h.m.tick: K.badge(h,Rect2(399,27,802,58),h.notice,K.GOLD,20)

func select_deck(h):
	button(h,"deckprev","‹",53,793,65)
	button(h,"decknext","›",536,793,65)
	line(h,"牌组   /   "+loadout(h).name,142,830,375,22,K.CREAM)
	var id=Path.linked(h.m.profile,h.trying,deck)
	var style=Path.style(Path.read(h.m.profile.saga,h.trying),id)
	line(h,"记录至   "+style.get("name","未关联"),633,830,310,20,K.SUB)
	button(h,"edit","改牌" if deck>=D.PRESETS else "复制改牌",980,791,230)
	button(h,"play","带牌练习  ›",1230,791,314,false,true,true)

func atlas(h,a):
	var race=h.trying
	K.panel(h,Rect2(52,188,790,573),K.LINE)
	for i in 12:
		var y=206+(i%6)*90
		var x=70+(i/6)*386
		var tier=T.LEVELS[i]
		var found=i in a.found
		var title=T.BOOK[race][i][0] if tier<3 or found else "？？？"
		var state="已掌握" if i in a.mastered else ("已发现" if found else "未发现")
		var tint=K.TEAL if i in a.mastered else (K.GOLD if found else K.SUB)
		h.choice_frame("road:pick:"+str(i),Rect2(x,y,367,80),i==pick)
		line(h,"%02d   %s"%( [i+1,T.TIERS[tier]] ),x+17,y+32,152,18,K.SUB)
		line(h,title,x+17,y+63,206,23)
		line(h,state,x+263,y+49,86,19,tint)
	K.panel(h,Rect2(864,188,680,573))
	var row=T.BOOK[race][pick]
	var level=T.LEVELS[pick]
	var reveal=3 if pick in a.found else mini(3,[3,2,1,0][level]+clue)
	var card=SAMPLE[race][pick]
	var art_rect=Rect2(898,224,148,148)
	if reveal>=2:
		h.source_art(card if card>=0 else 200+race,art_rect,1.)
		K.edge(h,art_rect,K.BRASS)
	else:
		h.draw_circle(art_rect.get_center(),62,K.INSET)
		h.mid("？",898,319,148,54,K.GOLD)
	line(h,row[0] if reveal>=2 or level<3 else "未知战术",1074,268,429,32,K.GOLD)
	line(h,row[2] if reveal>=2 else T.TIERS[level]+"   /   等待探索",1074,316,426,22,K.TEAL)
	if reveal>=2:
		line(h,"参考   "+(D.CARDS[card].n if card>=0 else H.ALL[race].skill),1074,359,430,20,K.SUB)
	line(h,row[1] if reveal>0 else "隐藏战术   ·   可主动查看线索",900,422,605,22)
	if reveal==3:
		var y=470
		for part in h.card_lines(row[3],591,22):
			line(h,part,900,y,603,22,K.TEAL)
			y+=32
	else: button(h,"clue",["揭开谜面","查看机制","查看完整条件"][reveal],900,456,600)
	var found=a.found.get(pick,{})
	if not found.is_empty():
		line(h,"已使用 %d 次   /   "%found.count+"、".join(found.ways),900,557,610,19,K.GOLD)
	line(h,"发现后，在另一场切磋、闪击或大典中复现即可掌握",900,604,609,19,K.SUB)
	button(h,"card","查看参考卡牌" if card>=0 else "英雄传记",899,650,290,false,reveal>=2)
	button(h,"styles","调整流派",1208,650,290)
	select_deck(h)

func rivals(h,a):
	K.panel(h,Rect2(52,190,797,571))
	seal(h,Vector2(122,256),1,38,Path.honors(a)&1)
	line(h,"传奇    /    大典夺冠 %d 次    ·    击败 %d / 5 位对手"%[a.cups,a.rivals.size()],189,269,602,26,K.GOLD)
	var j=0
	for i in 8:
		if i==h.trying: continue
		var x=87+(j%4)*184
		var y=325+(j/4)*181
		var r=Rect2(x,y,158,112)
		h.art(200+i,r,1. if i in a.rivals else .45)
		K.edge(h,r,K.GOLD if i in a.rivals else K.LINE)
		h.mid(H.ALL[i].name+("  已胜" if i in a.rivals else "  未胜"),x,y+146,158,19,K.TEAL if i in a.rivals else K.SUB)
		j+=1
	line(h,"经典与巡礼正赛合计，重复对手只记一次。夺冠一次并击败五位对手。",87,723,728,19,K.SUB)
	K.panel(h,Rect2(875,190,668,571),K.LINE)
	line(h,"荣誉收藏",914,251,540,28,K.GOLD)
	for i in 2:
		var ok=[a.mastered.size()==12,a.rivals.size()==7][i]
		seal(h,Vector2(942,321+76*i),2-i,26,ok)
		line(h,["全图鉴    %d / 12 项战术"%a.mastered.size(),"七境制霸    %d / 7 位对手"%a.rivals.size()][i],1003,332+76*i,484,23,K.TEAL if ok else K.SUB)
	line(h,"上次收获",917,475,526,25,K.GOLD)
	for i in mini(5,a.recent.size()): line(h,a.recent[i],917,522+i*43,590,20)
	if a.recent.is_empty(): line(h,"前往战术图鉴，选择第一项练习",917,526,558,21,K.SUB)
	button(h,"tournament","进入方境大典",1106,790,435,false,true,true)


func styles(h,a):
	var p=h.m.profile
	var s=Path.style(a,chosen)
	K.panel(h,Rect2(52,192,650,565),K.LINE)
	K.panel(h,Rect2(725,192,819,565))
	line(h,"流派    /    %d"%a.styles.size(),86,244,308,27,K.GOLD)
	button(h,"new","＋ 新建流派",442,211,220)
	var start=maxi(0,chosen)/5*5
	for i in mini(5,a.styles.size()-start):
		var j=i+start
		var v=a.styles[j]
		var y=288+76*i
		h.choice_frame("road:style:"+str(j),Rect2(84,y,578,65),chosen==j)
		line(h,v.name+("  ·  代表" if a.featured==j else ""),105,y+42,332,22,K.GOLD if chosen==j else K.CREAM)
		line(h,"%d 胜   %d 负"%[v.wins,v.losses],458,y+42,182,19,K.SUB)
	if a.styles.is_empty():
		line(h,"给自己的打法取个名字",92,361,550,27)
		line(h,"选好下方牌组，再新建流派即可开始记录。",92,415,551,21,K.SUB)
	button(h,"style:"+str(start-1),"上一页",86,683,172,false,start>0)
	button(h,"style:"+str(start+5),"下一页",489,683,172,false,start+5<a.styles.size())
	if page=="name":
		line(h,"更改流派名称" if renaming else "新建流派并关联下方牌组",775,290,665,27,K.GOLD)
		line(h,"最多十二字。已收藏的版本保留当时的名称。",775,347,691,21,K.SUB)
		button(h,"styles","取消",773,508,251)
		button(h,"save","确认",1041,508,272,false,true,true)
	elif not s.is_empty():
		line(h,s.name,766,259,397,28,K.GOLD)
		button(h,"rename","改名",1175,215,138)
		button(h,"feature","代表流派",1328,215,174,chosen==a.featured)
		line(h,"实战 %d 胜 %d 负    ·    试炼 %d 场    ·    收藏 %d 版"%[s.wins,s.losses,s.trials,s.versions.size()],768,311,727,21)
		for i in 8:
			var score=s.foes.get(i,[0,0])
			line(h,"%s   %d / %d"%[H.ALL[i].name,score[0],score[1]],768+i%4*187,368+i/4*41,179,19,K.SUB)
		var names=s.tactics.keys()
		names.sort_custom(func(i,j):return s.tactics[i]>s.tactics[j])
		var hits=[]
		for i in names.slice(0,3): hits.append(T.BOOK[h.trying][i][0]+" ×"+str(s.tactics[i]))
		line(h,"常用战术    "+"   ".join(hits),768,467,725,21,K.TEAL)
		var linked=Path.linked(p,h.trying,deck)==chosen
		line(h,"当前牌组    "+loadout(h).name+("   ·   已关联" if linked else ""),768,531,722,22)
		button(h,"unlink" if linked else "link","解除关联" if linked else "关联此牌组",766,566,225)
		button(h,"keep","收藏当前版本",1004,566,239,false,linked)
		button(h,"versions","比较与另存",1256,566,244,false,not s.versions.is_empty())
		var hint="日常改牌沿用关联，复制牌组单独出战。"
		if s.has("last"):
			if s.modern: hint="上场巡礼使用 %d 张牌   ·   冠军牌表收录在冠军构筑中"%s.last.size()
			else:
				var diff=Path.changes(s.last,loadout(h).counts)
				hint="与上次出战相同" if diff.is_empty() else "较上场    "+"    ".join(diff.slice(0,3))
		line(h,hint,766,692,727,19,K.SUB)
	else:
		line(h,"从熟悉的打法开始",768,267,708,30,K.GOLD)
		for j in 3:
			var d=D.preset(D.ROUTES[h.trying][j],h.trying)
			h.source_art(d.pics[0],Rect2(768,319+120*j,112,97),1.)
			line(h,d.name,909,355+120*j,550,25)
			line(h,d.get("tag",d.kind),909,393+120*j,558,20,K.TEAL)
	if page!="name": select_deck(h)

func records(a):
	return a.crowns if page=="crowns" else Path.style(a,chosen).get("versions",[])

func versions(h,a):
	var list=records(a)
	K.panel(h,Rect2(53,195,507,651),K.LINE)
	K.panel(h,Rect2(587,195,956,651))
	line(h,"冠军构筑" if page=="crowns" else "关键版本",87,252,422,28,K.GOLD)
	if list.is_empty():
		line(h,"夺冠后自动保留本届决赛构筑",626,286,840,27,K.GOLD)
		line(h,"经典保存报名牌表，巡礼保存上场牌与祝福。",626,335,842,21,K.SUB)
		button(h,"tournament","进入大典",628,389,320,false,true,true)
		return
	index=clampi(index,0,list.size()-1)
	var v=list[index]
	var start=index/6*6
	for i in mini(6,list.size()-start):
		var j=start+i
		var prefix="对照   " if compare==j else ("%02d   "%(j+1))
		button(h,"record:"+str(j),prefix+list[j].name,81,289+74*i,447,j==index)
	button(h,"record:"+str(start-1),"上一页",81,765,209,false,start>0)
	button(h,"record:"+str(start+6),"下一页",314,765,213,false,start+6<list.size())
	var lines=[]
	var modern=not v.cards.is_empty()
	var delta=compare>=0 and compare!=index and not modern
	line(h,v.name,628,250,851,27,K.GOLD)
	if modern:
		line(h,"%d 战  ·  %s  ·  %s  ·  %d 张出战牌"%[v.length,F.DIFFICULTY[v.diff],F.TRACKS[h.trying][v.lane],v.cards.size()],626,294,872,20,K.TEAL)
		for c in v.cards: lines.append(F.title(c))
		for id in v.signs: lines.append("祝福 · "+F.effects([id]))
	elif delta:
		line(h,"从第 %d 版改到第 %d 版    /    牌张增减"%[compare+1,index+1],626,294,856,21,K.TEAL)
		lines=Path.changes(list[compare].counts,v.counts)
		if lines.is_empty(): lines.append("两版牌表相同")
	else:
		line(h,"20 张  ·  "+("已设为对照，选择另一版查看增减" if index==compare else "选择对照版本可比较牌表"),626,294,862,21,K.TEAL)
		for k in D.LIST:
			if v.counts[k]: lines.append("%d  ×  "%v.counts[k]+D.CARDS[k].n)
	for i in mini(20,lines.size()-offset):
		line(h,lines[i+offset],628+i/10*440,349+i%10*38,422,20)
	if lines.size()>20: button(h,"flip:"+str(lines.size()),"翻页",1379,763,122)
	if modern:
		line(h,"巡礼强化仅本届有效，不能带回普通牌组。",627,803,723,20,K.SUB)
	else:
		button(h,"compare","取消对照" if compare>=0 else "设为对照",625,762,239)
		button(h,"restore","另存副本并改牌",881,762,313,false,true,true)

func naming(h,rename):
	renaming=rename
	page="name"
	h.input.text=Path.read(h.m.profile.saga,h.trying).styles[chosen].name if rename else ""
	h.input.placeholder_text="输入流派名称"
	h.input.position=Vector2(773,397)
	h.input.show()
	h.input.grab_focus()

func change(h,op):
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
			elif not v.cards.is_empty() or not D.compatible(v.counts,race): fail="本届临时构筑仅供回顾"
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
		h.return_to="home"
		h.edit_deck(m.deck)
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
	match op:
		"home","dress":
			page="home" if op=="home" else ""
			reset(h)
		"atlas","styles","rivals","crowns","versions":
			hide_field(h)
			page=op
			offset=0
			compare=-1
			if op in ["versions","crowns"]: index=maxi(0,records(a).size()-1)
		"pick": pick=i;clue=0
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
		"deckprev","decknext":
			var opts=options(h)
			deck=opts[posmod(opts.find(deck)+(1 if op=="decknext" else -1),opts.size())]
		"link","unlink","keep","feature","save","restore": change(h,op)
		"record": index=i;offset=0
		"flip": offset=offset+20 if offset+20<i else 0
		"compare": compare=index if compare<0 else -1;offset=0
		"play","edit","tournament":
			if op=="edit" and deck<D.PRESETS and p.decks.size()>=p.LIMIT:
				h.tip("已有 15 副自组牌，请先腾出空位")
				return
			var old=[p.hero,m.deck]
			p.hero=h.trying
			m.deck=deck
			if not m.save_options():
				p.hero=old[0]
				m.deck=old[1]
				h.tip(p.last_issue)
				return
			if op=="edit":
				h.return_to="home"
				h.edit_deck(deck)
			else:
				m.strategy=Path.C.FESTIVAL if op=="tournament" else Path.C.DUEL
				h.festival_view.reset()
				h.festival_view.race=h.trying
				m.journey.classic=false
				h.go("setup")


func after_battle(h,atlas_page):
	var m=h.m
	var race=m.g.heroes[0].race
	var first=-1
	var tr=m.g.research
	if tr!=null:
		if tr.learned: first=tr.learned[0]
		elif tr.totals: first=tr.totals.keys()[0]
	var association=m.journey.identity.get("style",-1)
	m.lobby()
	h.activate("heroes")
	h.activate("race"+str(race))
	reset(h)
	if association>=0: chosen=association
	if first>=0: pick=first
	page="atlas" if atlas_page else "styles"
	h.buttons.clear()


static func report(h,t):
	var m=h.m
	var race=m.g.heroes[0].race
	var a=Path.read(m.profile.saga,race)
	var summary=m.journey.summary
	var page_num=m.journey.review
	var latest=summary.front() if not summary.is_empty() else "本局暂无新战术"
	if m.journey.save_failed: latest="进度未保存，点继续重试"
	var honor=latest.begins_with("荣誉达成")
	var x=1205
	K.panel(h,Rect2(x,152,346,375),K.GOLD if honor else K.LINE)
	K.label(h,H.ALL[race].name+"  ·  英雄之路",x+23,202,295,23,K.GOLD,true,true)
	marks(h,race,Vector2(x+124,256),26)
	if not Path.honors(a):
		K.label(h,"掌握 %d / 8    ·    对手 %d / 5"%[a.mastered.size(),a.rivals.size()],x+14,261,319,20,K.TEAL,true)
	if honor and m.animals and m.g.winner==0:
		var r=32.+10.*sin(t*4.)
		h.draw_circle(Vector2(x+124,256),r,Color(K.GOLD,.5),false,2.,true)
	var y=328
	for part in h.card_lines(latest,291,21).slice(0,3):
		K.label(h,part,x+22,y,301,21,K.GOLD if honor else K.CREAM,true,true)
		y+=30
	K.button(h,"review",Rect2(x+27,439,292,60),"本局复盘   ·   %d"%summary.size(),K.Role.NORMAL,false,true,21)
	if page_num<0: return
	var pages=maxi(1,ceili(summary.size()/6.))
	if page_num>=pages: return
	h.draw_rect(Rect2(0,0,1600,900),Color("030919de"))
	h.buttons.clear()
	K.panel(h,Rect2(293,111,1014,676))
	K.label(h,H.ALL[race].name+"   /   本局复盘",345,183,642,32,K.GOLD,false,true)
	K.label(h,"已发现 %d   ·   掌握 %d / 12"%[a.found.size(),a.mastered.size()],864,183,390,22,K.TEAL,true)
	for i in mini(6,summary.size()-6*page_num):
		var row=summary[i+6*page_num]
		var baseline=256+i*58
		K.label(h,row,350,baseline,894,23,K.TEAL if row.begins_with("掌握") else K.CREAM)
		h.draw_line(Vector2(349,baseline+17),Vector2(1245,baseline+17),K.LINE)
	if summary.is_empty(): K.label(h,"试试图鉴中的基础战术，发现后在另一场实战中复现。",347,283,903,23,K.CREAM)
	K.label(h,"下一步   /   在切磋、闪击或大典复现战术。英雄殿堂可查看条件与变招。",349,635,907,20,K.SUB)
	K.button(h,"review_atlas",Rect2(344,681,263,65),"查看战术",K.Role.NORMAL,false,m.journey.settled)
	K.button(h,"review_styles",Rect2(622,681,268,65),"我的流派",K.Role.NORMAL,false,m.journey.settled)
	K.button(h,"review",Rect2(938,681,316,65),"下一页" if page_num+1<pages else "返回结算",K.Role.PRIMARY)
