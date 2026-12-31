extends RefCounted
const R = preload("res://src/app/festival_run.gd")
const F = R.F
const K = preload("res://src/ui/command_theme.gd")
const H = preload("res://data/heroes.gd")
const G = R.G
const DB = F.DB
const Icons = preload("res://src/ui/festival_icons.gd")
var fx=Icons.new()
var page = ""
var race = -1
var length = 5
var lane = 0
var style_id = -1
var rest_open=false
var diff = 0
var revision = -1
var at = 0
var offset = 0
var old = -1
var prompt = ""
var confirm_text = ""
var action = ""
var separate = false
var swap_at = -1
var stage = preload("res://src/ui/festival_stage.gd").new()

func fullscreen(r):
	return not r.is_empty() and r.phase!="report" and page in ["","fire","store","deck","effects"]

func reset():
	rest_open=false
	stage.selected=-1
	stage.skip()
	style_id=-1
	page = ""
	prompt = ""
	old = -1
	offset = 0
	swap_at = -1
	separate = false
	at = 0

func back():
	if prompt!="":
		prompt = ""
		return true
	if rest_open:
		rest_open=false
		return true
	if stage.selected>=0:
		stage.selected=-1
		return true
	if page!="":
		reset()
		return true
	return false

func button(h,id,title,x,y,w,primary=false,on=false,enabled=true):
	var op=id.get_slice(":",0)
	var icon=Icons.IDS.get(op,1 if id=="branch:camp" else -1)
	var rich=Icons.tagged(title) or icon>=0
	K.button(h,"cup:"+id,Rect2(x,y,w,56),"" if rich else title,K.Role.PRIMARY if primary else K.Role.NORMAL,on,enabled,21)
	if rich:
		var pad=45 if icon>=0 else 0
		if icon>=0:Icons.glyph(h,icon,Vector2(x+28,y+28),39)
		Icons.label(h,title,x+pad+3,y+36,w-pad-8,20,(K.NAVY if primary else K.CREAM) if enabled else K.QUIET,true)

func line(h,title,x,y,width,size=21,color=K.CREAM):
	Icons.label(h,title,x,y,width,size,color)

func details(h,title,x,y,w):
	for row in h.card_lines(title,w,20):
		line(h,row,x,y,w,20,K.SUB)
		y+=28

func show(h):
	var p = h.m.profile
	var b = p.saga
	var r = b.run
	if revision!=b.rev:
		revision=b.rev
		if page=="": offset=0
	if race<0: race=p.hero if p.hero in F.ROSTER else 0
	if fullscreen(r):
		stage.show(h,self,r)
		overlay(h)
		return
	var empty = r.is_empty()
	var tab = page if page!="" else r.get("phase","join")
	var who = race if empty else r.race
	var status = "%s    ·    方境 %d 年" % [H.ALL[who].name,r.get("year",p.year)]
	if not empty:
		status+="    正赛 %d / %d"%[r.stage,r.length]
		Icons.stats(h,r,986,135)
	else: status+="     巡礼大典    ·    历届夺冠 %d 次"%p.cups
	line(h,status,444,144,920,23,K.GOLD)
	if page!="": button(h,"back","收起",1405,100,132)
	K.panel(h,Rect2(430,174,1107,563))
	match tab:
		"join": enrollment(h,b)
		"event": bargain(h,r)
		"report","archive": archive(h,b)
		"path": milestones(h,b,who)
	if page=="":
		var tabs = [["path","英雄之路"],["archive","历届战纪"]]
		for i in tabs.size():
			button(h,tabs[i][0],tabs[i][1],445+170*i,784,157)
	overlay(h)

func overlay(h):
	stage.animate(h)
	if prompt!="":
		h.buttons.clear()
		h.draw_rect(Rect2(0,0,1600,900),Color("020915ce"))
		K.panel(h,Rect2(436,300,728,278))
		line(h,prompt,483,367,635,29,K.GOLD)
		details(h,confirm_text,483,413,628)
		button(h,"cancel","取消",490,484,245)
		button(h,"yes","确认",843,484,245,true)
	fx.draw(h)

func enrollment(h,b):
	var lv = R.Path.level(b,race)
	var path=R.Path.read(b,race)
	lane=mini(lane,lv)
	var road = F.path(race,lane)
	for i in F.ROSTER.size():
		var id = F.ROSTER[i]
		button(h,"hero:"+str(id),H.ALL[id].name,453+132*i,194,123,false,id==race)
	var cards=F.start(race,lane)
	h.source_art(F.HERO[race][3],Rect2(455,271,277,354),1.)
	K.edge(h,Rect2(455,271,277,354),K.BRASS)
	line(h,H.ALL[race].name+"   ·   "+H.ALL[race].skill,455,663,280,25,K.GOLD)
	line(h,"传承   /   "+road.tag,758,304,378,24,K.GOLD)
	line(h,["发现战术开放第二传承","掌握两项开放第三传承","传承已全部开放"][mini(lv,2)],1141,304,365,20,K.TEAL)
	h.road.marks(h,race,Vector2(486,592),23)
	line(h,R.Path.title(path,race),455,706,283,19,K.TEAL)
	for j in 3:
		button(h,"lane:"+str(j),F.TRACKS[race][j]+("  ·  未解锁" if lv<j else ""),758+251*j,330,239,false,lane==j,lv>=j)
	for i in 10:
		var x=758+370*(i/5)
		var y=429+39*(i%5)
		line(h,str(DB.CARDS[cards[i]].c)+"  "+DB.CARDS[cards[i]].n,x,y,345,21,K.TEAL if DB.CARDS[cards[i]].race>=0 else K.CREAM)
	line(h,R.S.HINT[length]+"（目标）",758,624,747,19,K.SUB)
	for j in 3:
		var n=R.LENGTHS[j]
		button(h,"len:"+str(n),"%d 战"%n,756+115*j,656,105,false,n==length)
		button(h,"diff:"+str(j),F.DIFFICULTY[j],1120+130*j,656,117,false,j==diff)
	button(h,"style","流派  /  "+R.Path.style(path,style_id).get("name","独立出战")+"  ›",803,784,435)
	button(h,"open","报名  ·  选祝福",1262,784,273,true)

func milestones(h,b,who):
	var stats=R.hero(b,who)
	line(h,H.ALL[who].name+"   /   英雄之路",465,236,950,32,K.GOLD)
	var path=R.Path.read(b,who)
	line(h,"已掌握 %d / 12   ·   大典夺冠 %d 次   ·   击败 %d 位对手   ·   巡礼最高难度 %s"%[path.mastered.size(),path.cups,path.rivals.size(),"尚未夺冠" if stats.best<0 else F.DIFFICULTY[stats.best]],465,287,1025,22)
	K.button(h,"road_setup",Rect2(1262,781,273,58),"进入英雄殿堂")
	for j in 3:
		var road=F.path(who,j)
		line(h,F.TRACKS[who][j]+"   ·   "+road.tag+("   ✓ 冠军" if j in stats.lanes else ""),465,348+j*89,900,24,K.TEAL)
		line(h,road.goal,465,380+j*89,1008,19,K.SUB)
	line(h,"首次发现开放第二传承   ·   掌握两项开放第三传承"+("   ·   名号「"+H.ALL[who].role+"」" if stats.xp>=10 else ""),465,610,1010,21,K.GOLD)
	line(h,"发现   "+F.effects(stats.found),465,650,1016,19)
	line(h,"挑战   "+"    ".join(stats.records)+"    ·    试炼取胜 / 以不超过 10 张牌夺冠",465,691,1016,19)

func workshop(h,r):
	at=clampi(at,0,r.cards.size()-1)
	var c=r.cards[at]
	var can=r.phase=="camp"
	var cards=R.active(r)
	var curve=[0,0,0,0]
	for item in cards:curve[mini(3,DB.CARDS[item.k].c/2)]+=1
	line(h,"构筑工坊    /    出战 %d    备牌 %d"%[cards.size(),r.cards.size()-cards.size()],57,158,463,27,K.GOLD)
	for i in 4:
		var x=560+136*i
		line(h,["0–1","2–3","4–5","6+"][i]+" 费",x,148,66,17,K.SUB)
		h.draw_rect(Rect2(x,158,105,5),K.LINE)
		h.draw_rect(Rect2(x,158,105.*curve[i]/cards.size(),5),K.TEAL)
		line(h,str(curve[i]),x+76,148,43,19,K.GOLD)
	button(h,"back","返回路线",1364,118,199)
	offset=clampi(offset,0,(r.cards.size()-1)/10)
	for i in range(offset*10,mini(r.cards.size(),offset*10+10)):
		var a=r.cards[i]
		var pos=Vector2(50+205*(i%5),202+284*((i%10)/5))
		var face=Rect2(pos,Vector2(164,218))
		var hot=stage.hit(h,"card:"+str(i),face.grow(13))
		if i==at or hot or i==swap_at:stage.glow(h,face.get_center(),145,K.TEAL)
		h.full_card(a.k,face,hot or i==at,.72 if a.bench else 1.,true)
		if i==at or i==swap_at:K.edge(h,face.grow(5),K.TEAL if i!=swap_at else K.GOLD,11,3)
		var label=("备牌" if a.bench else "出战")+"  #"+str(a.id)
		if a.mod:label+=" · "+F.BRANCH[a.mod]
		stage.center(h,label,pos+Vector2(82,243),182,18,K.GOLD if a.mod else (K.SUB if a.bench else K.TEAL))
	K.panel(h,Rect2(1077,193,475,551))
	h.full_card(c.k,Rect2(1196,213,235,313),true,1.,true)
	line(h,"#%d  %s   ·   %s"%[c.id,F.title(c),DB.PURPOSE[c.k]],1106,562,425,22,K.TEAL)
	details(h,F.extra(c) if c.mod else DB.mechanic(c.k).replace("**",""),1106,601,414)
	button(h,"less","‹",42,784,74,false,false,offset>0)
	line(h,"%d / %d"%[offset+1,(r.cards.size()+9)/10],132,821,86)
	button(h,"more","›",211,784,74,false,false,offset+1<(r.cards.size()+9)/10)
	if not can:return
	var eligible=c.bench or cards.size()>1
	button(h,"move","加入出战" if c.bench else "转入备牌",314,784,180,false,false,eligible)
	button(h,"swap","与所选交换" if swap_at>=0 else "选择交换",509,784,160,false,swap_at>=0)
	button(h,"remove","永久舍弃",683,784,160,false,false,eligible)
	var price=stage.price(r,"train")
	button(h,"train:1","守印 · "+price,862,784,221,false,false,c.mod==0)
	button(h,"train:2","借势 · "+price,1095,784,221,false,false,c.mod==0)
	button(h,"forge","重铸 · "+stage.price(r,"forge"),1328,784,227,false,false,r.forge>=0)

func bargain(h,r):
	var region=r.route[r.choice].realm
	line(h,R.REGIONS[region]+"    /    "+F.HERO[r.race][2],463,237,990,29,K.GOLD)
	for i in 4:
		var x=452+268*i
		var desc=terms(r,i)
		stage.loot(h,[3,15,10,r.race][i],Vector2(x+114,348),160)
		line(h,["断桥契印","军需悬赏","异乡传承",R.REGIONS[region]][i],x,475,246,24,K.TEAL)
		details(h,desc,x,514,246)
		button(h,"event:"+str(i),"已选择" if r.event else "查看契约",x,651,235,false,false,not r.event and (i!=0 or "scar" not in r.curses))

func terms(r,i):
	var region=r.route[r.choice].realm
	var reward=["每次行动多 1 能量","获得 4 战勋","获得"+F.edition(F.guest(r)),"获得借势 · "+DB.CARDS[F.REGION_CARD[region]].n][i]
	return reward+"。"+F.CURSES[["scar","weight","night",F.REGION_PRICE[region]][i]]

func effects(h,r):
	var items=r.curses+r.signs
	if r.trial:items.append("ban")
	stage.backdrop(h,r.host if r.visited.is_empty() else r.visited.back())
	K.panel(h,Rect2(50,129,465,696))
	K.panel(h,Rect2(553,129,995,696))
	line(h,"随行收藏  ·  %d 项"%items.size(),602,197,430,27,K.GOLD)
	button(h,"back","返回路线",1311,154,195)
	if items.is_empty():
		line(h,"尚未选择祝福",121,486,345,30,K.SUB)
		return
	offset=clampi(offset,0,(items.size()-1)/6)
	at=clampi(at,offset*6,mini(items.size()-1,offset*6+5))
	var current=items[at]
	var name=F.CURSES[current].get_slice(" · ",0) if current in F.CURSES else F.SIGNS[current][0]
	var p=Vector2(282,414)
	var category="诅咒" if current in F.CURSES else ("祝福" if current in stage.Gilt.IDS else "宝物")
	stage.center(h,category+"    /    "+name,Vector2(282,202),392,29,K.GOLD)
	if current in F.CURSES:
		stage.glow(h,p,193,K.DANGER)
		stage.loot(h,3,p,253)
	elif current in stage.Gilt.IDS and prompt=="":
		stage.gilt.draw(h,current,p,269,true,0.)
	else:stage.emblem(h,current,p,284)
	details(h,F.CURSES[current] if current in F.CURSES else F.SIGNS[current][1],99,628,364)
	var examples=[]
	for c in R.active(r):
		if c.k in F.LINK.get(current,[]) and c.k not in examples:examples.append(c.k)
	if examples.size():line(h,"联动   "+F.name_list(examples),99,750,364,19,K.TEAL)
	for i in range(offset*6,mini(items.size(),offset*6+6)):
		var id=items[i]
		var y=264+77*(i%6)
		var curse=id in F.CURSES
		var row=Rect2(586,y-34,925,67)
		var can_clean=curse and id!="ban" and r.phase=="camp"
		var hot=stage.hit(h,"effect:"+str(i),Rect2(row.position,Vector2(682 if can_clean else 925,67)))
		h.draw_rect(row,K.CHOSEN if at==i else (K.HOVER if hot else K.INSET))
		if at==i:K.edge(h,row,K.TEAL,6,1.)
		if curse:
			Icons.glyph(h,3,Vector2(633,y),54)
			line(h,F.CURSES[id],683,y+7,566,21,K.DANGER)
			if can_clean:button(h,"clean:"+str(i),"净化 · "+stage.price(r,"clean"),1279,y-28,217)
		else:
			stage.emblem(h,id,Vector2(633,y),54)
			line(h,F.SIGNS[id][0],683,y+7,175,22,K.TEAL)
			line(h,F.SIGNS[id][1],866,y+7,619,20)
	button(h,"less","上一页",602,739,169,false,false,offset>0)
	button(h,"more","下一页",792,739,169,false,false,offset+1<(items.size()+5)/6)

func archive(h,b):
	if b.history.is_empty():
		line(h,"首届大典结束后，战纪将保存在这里。",520,429,950,25,K.SUB)
		return
	if old<0: old=b.history.size()-1
	var r=b.history[old]
	line(h,"方境 %d 年   ·   %s   /   %s    %d 战   ·   %s"%[r.year,H.ALL[r.race].name,F.TRACKS[r.race][r.lane],r.length,r.result],462,229,785,26,K.GOLD)
	h.road.marks(h,r.race,Vector2(1230,220),18)
	line(h,"种子 "+str(r.seed),1301,229,213,19,K.SUB)
	line(h,r.get("style_name","独立出战"),836,672,288,20,K.TEAL)
	line(h,"初始   "+F.name_list(r.initial),467,275,1033,20)
	var names=R.active(r).map(func(c):return F.title(c))
	line(h,"终局   "+"  ".join(names.slice(offset*10,offset*10+10)),467,311,1033,20,K.TEAL)
	line(h,F.effects(r.signs+r.curses),467,345,1026,20,K.GOLD)
	line(h,r.unlocked,467,376,1026,18,K.TEAL)
	if r.fights.size():
		at=clampi(at,0,r.fights.size()-1)
		var f=r.fights[at]
		line(h,"交手 %d / %d    ·    %s   %s    %s    %d 轮    生命 %d → %d"%[at+1,r.fights.size(),G.THEMES[f.realm],H.ALL[f.rival].name,"胜" if f.win else ("试炼未过" if f.trial else "负"),f.round,f.start,f.hp],467,421,1034,24)
		var used=[]
		for a in f.cards:
			if a.id in f.plays:used.append(F.title(a))
		line(h,"出牌   "+"  ".join(used),467,471,1030,20)
		line(h,"触发   "+"   /   ".join(f.log.slice(-3)),467,521,1030,19,K.SUB)
		line(h,"收场   "+f.reason,467,568,1030,20)
		var path=[]
		for fight in r.fights:
			path.append(("试炼" if fight.trial else G.THEMES[fight.realm])+"·"+str(fight.rank))
		line(h,"路线   "+"  ›  ".join(path),467,603,1030,18,K.TEAL)
		button(h,"prevfight","上一战",464,634,166,false,false,at>0)
		button(h,"nextfight","下一战",648,634,166,false,false,at+1<r.fights.size())
	button(h,"deckpage","终局牌表 · 翻页",1150,634,325,false,false,names.size()>10)
	if page=="archive":
		button(h,"older","上一届",463,785,190,false,false,old>0)
		button(h,"newer","下一届",670,785,190,false,false,old+1<b.history.size())
	else: button(h,"again","开启新一届",1250,785,274,true)

func ask(title,explain,cmd):
	prompt=title
	confirm_text=explain
	action=cmd

func activate(h,cmd):
	var m=h.m
	var p=m.profile
	var r=p.saga.run
	if revision!=p.saga.rev:return
	if prompt!="":
		if cmd=="cancel":
			prompt=""
			return
		if cmd!="yes":return
		prompt=""
		cmd=action
	var op=cmd.get_slice(":",0)
	if op=="rest":
		rest_open=not rest_open
		return
	rest_open=false
	var i=int(cmd.get_slice(":",1))
	var arg=0
	match op:
		"back": reset();return
		"skip":stage.skip();return
		"peek","stock":stage.selected=i;stage.part=int(cmd.get_slice(":",2));return
		"dismiss":stage.selected=-1;return
		"branch":
			var id=cmd.get_slice(":",1)
			if m.journey.save_change(m,revision,"branch",id):
				reset()
				page={"market":"store","event":"event","contract":"event","smith":"deck","forge":"deck","clean":"effects"}.get(id,"fire")
			return
		"effects","deck","archive","store","event_tab","path","fire":
			reset()
			page=op if op!="event_tab" else "event"
			return
		"hero":race=i;lane=0;style_id=-1;return
		"style":
			var styles=R.Path.read(p.saga,race).styles
			style_id=style_id+1 if style_id+1<styles.size() else -1
			if styles.is_empty(): h.tip("在英雄之路中创建个人流派后，可在此关联")
			return
		"lane":lane=i;return
		"len":length=i;return
		"diff":diff=i;return
		"bench":separate=not separate;return
		"card","effect":at=i;return
		"less":offset-=1;return
		"more":offset+=1;return
		"older","newer":old+=1 if op=="newer" else -1;offset=0;at=0;return
		"prevfight","nextfight":at+=1 if op=="nextfight" else -1;return
		"deckpage":offset=(offset+1)%((R.active(b_record(p)).size()+9)/10);return
		"resume":m.begin_run();return
		"open":
			if m.journey.save_change(m,revision,"open",style_id,1,[race,lane,length,diff,p.year,randi()]):
				reset()
				stage.start(h)
			return
		"swap":
			if swap_at<0:
				swap_at=at
				h.tip("选中另一栏的牌，再按交换")
				return
			arg=swap_at
			i=at
			swap_at=-1
		"trial":
			ask(R.S.TRIAL[r.length][r.stage]+" · "+G.THEMES[r.side_trip.realm]+" / "+H.ALL[r.side_trip.rival].name,"强度 %d · 封印技能，6 次行动内取胜得 6 战勋与传承。超时或撤退带伤返回，阵亡出局。"%R.tier(r),"fight:2")
			return
		"leave":
			ask("退出本届大典？","本届构筑将写入战纪，已获战术和正赛胜场保留。","quit")
			return
		"quit":op="leave"
		"remove","forge":
			ask("舍弃 "+F.title(r.cards[at])+"？","本届无法找回这张牌。" if op=="remove" else "换成"+DB.CARDS[r.forge].n+"，原强化消失。","do"+op)
			return
		"doremove","doforge":op=op.substr(2);i=at
		"move":i=at
		"heal","armor","study","clean","train":
			var cost=stage.price(r,op)
			if op=="heal" and r.hp>=r.cap: h.tip("生命已满");return
			if op=="armor" and r.armor>0: h.tip("已为下一战披甲");return
			if op=="study" and F.HERO[r.race][1] in r.signs and r.free!="study": h.tip("本届已习得这项传承");return
			if Icons.MONEY in cost and r.coins<R.COST[op]: h.tip("战勋不足，还差 %d 枚"%(R.COST[op]-r.coins));return
			var detail=""
			match op:
				"heal":detail="生命 %d → %d"%[r.hp,mini(r.cap,r.hp+8)]
				"armor":detail="下一战护甲 %d → 5"%r.armor
				"train":detail=F.title(r.cards[at])+" → "+F.BRANCH[i]+"  /  "+F.EXTRAS[i]
				"clean":detail="移除 "+F.CURSES[r.curses[i]]
				"study":
					var relic=F.HERO[r.race][1]
					detail=F.SIGNS[relic][0]+"  /  "+F.SIGNS[relic][1]
					if relic in r.signs:detail="已拥有该传承"+("，改得"+F.HERO[r.race][4] if r.free=="study" else "")
			ask(stage.CEREMONY[op][0]+"   /   "+cost,detail,"do"+cmd)
			return
		"doheal","doarmor","dostudy","doclean","dotrain":
			op=op.substr(2)
			if op=="train":arg=i;i=at
		"take":arg=int(separate)
		"event":
			ask("接受契约？",terms(r,i),"sign:"+str(i))
			return
		"sign":op="event"
	if m.journey.save_change(m,revision,op,i,arg):
		var next=p.saga.run
		stage.feedback(h,op,i,r,next)
		if op=="fight":
			reset()
			m.begin_run()
		elif op=="chest":
			m.sound.fx("clasp")
			stage.start(h)
		elif op=="buy":stage.selected=-1
		elif op in ["again","leave","take","event"]:
			reset()
			if op=="take" and next.phase=="boon":stage.start(h)

func b_record(p):
	return p.saga.history[old]
