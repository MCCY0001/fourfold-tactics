extends RefCounted
## Read-only legacy report, shown over the same championship archive.
const Kit = preload("res://src/ui/command_theme.gd")
const DB = preload("res://data/cards.gd")
const Mastery = preload("res://data/classic_mastery.gd")
const Report = preload("res://src/core/battle_report.gd")
const STAGE = ["初选","复赛","决胜"]
const TABS = ["战绩","参赛牌组","关键事件","精通","练习记录"]
var doc = {}
var row = {}
var tab = 0
var page = 0
var position = 0

# Keep the live history untouched. A year can contain multiple older runs,
# including one sealed on upgrade in the current tournament year.
static func catalog(p):
	var items=[]
	var groups={}
	var races={}
	for r in p.saga.history:
		items.append({"year":r.year,"modern":true,"data":r})
	for r in p.classic.rows+p.classic.withdrawals:
		if not r is Dictionary or not r.has_all(["year","run","race"]): continue
		if not r.year is int or not r.run is int or r.race not in range(8): continue
		var key=[r.year,r.run,r.race]
		races[r.race]=true
		if key not in groups:
			groups[key]={"year":r.year,"run":r.run,"race":r.race,"modern":false,"rows":[],"status":"已封存"}
			items.append(groups[key])
		var item=groups[key]
		if r.has("stage"):
			item.rows.append(r)
			if not r.won: item.status="落败"
			elif r.stage==2: item.status="夺冠"
		elif not r.has("sealed"): item.status="退赛"
	for item in groups.values():
		item.rows.sort_custom(func(a,b):return a.stage<b.stage)
	for id in p.classic.progress:
		var hero=int(id/3)
		if not races.has(hero):
			items.append({"year":0,"run":hero,"race":hero,"modern":false,"rows":[],"status":"精通留档"})
			races[hero]=true
	items.sort_custom(func(a,b):
		if a.year!=b.year: return a.year<b.year
		if a.modern!=b.modern: return b.modern
		return a.get("run",0)<b.get("run",0))
	return items

func summary(h,view,item):
	var p=h.m.profile
	var race=item.race
	var year="方境 %d 年"%item.year if item.year else "历届"
	view.line(h,year+"   ·   "+name_of(race)+"   /   旧战纪   ·   "+item.status,465,232,854,26,Kit.GOLD)
	h.road.marks(h,race,Vector2(1330,220),18)
	for i in 3:
		var id=race*3+i
		var level=p.classic.progress.get(id,{}).get("level",0)
		var x=466+349*i
		Kit.badge(h,Rect2(x,270,101,47),Mastery.LABELS[level],[Kit.SUB,Kit.TEAL,Kit.GOLD][level],20)
		view.line(h,Mastery.title(id),x+112,301,219,20)
	for i in item.rows.size():
		var entry=item.rows[i]
		var y=362+104*i
		h.draw_line(Vector2(468,y-11),Vector2(1496,y-11),Kit.LINE)
		view.line(h,STAGE[entry.stage]+"   ·   "+h.m.Game.THEMES[entry.realm],471,y+47,369,23)
		view.line(h,name_of(entry.rival),867,y+47,140,23)
		view.line(h,"胜" if entry.won else "负",1058,y+47,95,23,Kit.TEAL if entry.won else Kit.DANGER)
		view.button(h,"legacy:"+str(entry.id),"查看战报",1238,y+7,236)

func open(h,id):
	var p=h.m.profile
	doc=p.archive.report(p,id)
	if doc.is_empty():
		h.tip("战报详情缺失，已保留原成绩")
		return
	row=p.archive.find_row(p,id)
	tab=0
	page=0
	position=0

func activate(op,i):
	match op:
		"close_report":doc={}
		"tab":tab=i;page=0
		"attempt":position=i
		"prev_page":page-=1
		"next_page":page+=1

static func button(h,id,x,y,width,label):
	Kit.button(h,"cup:"+id,Rect2(x,y,width,62),label,Kit.Role.NORMAL,false,true,22)

static func text_at(h,label,x,y,w,size=22,ink=Kit.CREAM,center=false):
	Kit.label(h,str(label),x,y,w,size,ink,center,size>=25)

static func name_of(r):
	return DB.H.ALL[r].name

static func pager(h,at,total):
	if total>1: Kit.pager(h,Rect2(1240,696,256,54),at,total,"cup:prev_page","cup:next_page")

func draw_report(h):
	h.buttons.clear()
	h.draw_rect(Rect2(0,0,1600,900),Color("030919e8"))
	Kit.panel(h,Rect2(54,75,1492,725))
	var d = doc.result
	var status = "胜利" if d.win else "落败"
	text_at(h,"%d 年   ·   %s     %s   对阵   %s"%[row.year,STAGE[row.stage],name_of(row.race),name_of(row.rival)],86,154,735,27,Kit.GOLD)
	text_at(h,"%s    第 %d 轮   ·   生命 %d / %d"%[status,d.rounds,d.hp[0],d.hp[1]],834,152,459,22,Kit.CREAM,true)
	button(h,"close_report",1307,110,207,"返回战纪")
	for i in TABS.size():
		Kit.tabs(h,"cup:tab:"+str(i),Rect2(86+i*240,197,229,56),TABS[i],i==tab,21)
	Kit.panel(h,Rect2(86,273,1430,487))
	match tab:
		0: draw_stats(h)
		1: draw_cards(h)
		2: draw_events(h)
		3: draw_skills(h,row.race,284)
		4: draw_attempts(h)

func draw_stats(h):
	var d = doc.result
	var metrics = Report.METRICS
	for j in 2:
		var x = 145+j*695
		text_at(h,["实战表现","行动与资源"][j],x,326,298,25,Kit.GOLD)
		for side in 2: text_at(h,["我方","对方"][side],x+310+side*144,326,138,20,Kit.TEAL,true)
		for i in mini(8,metrics.size()-8*j):
			var key = metrics[i+8*j]
			var y = 377+i*46
			text_at(h,key,x,y,295,21)
			for side in 2:
				var value = d.stats[side].get(key,0)
				if key == "攻击": value += d.stats[side].get(Report.LEGACY_ATTACK,0)
				text_at(h,value,x+310+side*144,y,138,23,Kit.CREAM,true)
	text_at(h,"入场生命 %d   ·   护甲 %d   ·   %s   ·   %s"%[doc.config.hp,doc.config.armor,h.m.Game.THEMES[row.realm],"我方先手" if doc.config.first==0 else "我方后手"],836,736,612,19,Kit.SUB)
	text_at(h,d.get("reason",""),145,736,630,20,Kit.GOLD)

func draw_cards(h):
	var keys = DB.LIST.filter(func(k):return k<doc.config.counts.size() and doc.config.counts[k]>0)
	var labels = ["携带","到手","打出","费用","伤害","抵挡","治疗","阵亡"]
	for j in labels.size(): text_at(h,labels[j],477+j*125,319,118,20,Kit.TEAL,true)
	text_at(h,"参赛卡牌",158,319,310,22,Kit.GOLD)
	for i in mini(7,keys.size()-page*7):
		var k = keys[page*7+i]
		var line = doc.result.cards.get(k,{})
		var y = 369+i*49
		text_at(h,DB.CARDS[k].n,158,y,353)
		for j in labels.size():
			var v = doc.config.counts[k] if j==0 else line.get(labels[j],0)
			text_at(h,v,477+j*125,y,118,22,Kit.SUB if not v else Kit.CREAM,true)
	text_at(h,"原局换牌 %d 张    ·    含换牌后起手，按同名牌汇总"%doc.result.get("mulligan",[]).size(),157,728,983,20,Kit.SUB)
	pager(h,page,ceili(keys.size()/7.))

func draw_events(h):
	var events = doc.result.timeline
	if not events.size(): text_at(h,"没有已记录的事件",130,508,1340,23,Kit.SUB,true)
	for j in mini(6,events.size()-6*page):
		var e = events[events.size()-1-page*6-j]
		var y = 321+j*67
		text_at(h,"第 %d 轮"%e.round,158,y,194,21,Kit.TEAL)
		text_at(h,e.text.replace(Report.LEGACY_ATTACK,"攻击"),356,y,805,22,Kit.GOLD if e.text.begins_with("战术") else Kit.CREAM)
	text_at(h,"最新事件在前",157,728,1022,20,Kit.SUB)
	pager(h,page,ceili(events.size()/6.))

func draw_skills(h,r,y):
	var p = h.m.profile
	for j in 3:
		var id = r*3+j
		var record = p.classic.progress.get(id,{"level":0})
		var color = [Kit.SUB,Kit.TEAL,Kit.GOLD][record.level]
		var top = y+128*j
		Kit.badge(h,Rect2(151,top+32,176,59),Mastery.LABELS[record.level],color,22)
		text_at(h,Mastery.title(id),377,top+48,715,25,color)
		text_at(h,Mastery.TIPS[id],377,top+89,884,21)
		var occurrences = doc.result.feats.get(id,[])
		var line = "本场未达成" if occurrences.is_empty() else "本场达成 %d 次"%occurrences.size()
		text_at(h,line,1190,top+66,252,21,color,true)

func draw_attempts(h):
	text_at(h,"累计练习 %d 次    ·    %d 胜   %d 负     /     最近五次"%[row.tries,row.wins,row.tries-row.wins],141,327,1250,24,Kit.GOLD)
	if doc.attempts.is_empty():
		text_at(h,"本局没有练习记录",130,512,1340,24,Kit.SUB,true)
		return
	for i in doc.attempts.size():
		var a = doc.attempts[i]
		var way = "第 %d 轮"%a.start if a.start else ("改牌" if a.changed else "从头")
		var label = "第 %d 次     %s     %s"%[a.number,way,"胜" if a.win else "败"]
		Kit.button(h,"cup:attempt:"+str(i),Rect2(140,359+i*72,384,59),label,Kit.Role.NORMAL,i==position,true,21)
	var sample = doc.attempts[position]
	var old = doc.result.baseline.get(sample.start,{"stats":[{},{}]}).stats[0]
	var keys = ["伤害","英雄受伤","有效治疗","抵挡","能量消耗"]
	var earlier = {}
	for attempt in doc.attempts:
		if attempt.number<sample.number and attempt.start==sample.start:
			earlier = attempt
			break
	text_at(h,"同一起点至终局",591,378,344,21,Kit.SUB)
	text_at(h,"原局",901,378,167,21,Kit.SUB,true)
	if earlier: text_at(h,"第 %d 次"%earlier.number,1092,378,167,21,Kit.SUB,true)
	text_at(h,"本次",1271,378,167,21,Kit.TEAL,true)
	for j in keys.size():
		var key = keys[j]
		var y = 425+j*42
		text_at(h,key,591,y,303,21)
		text_at(h,doc.result.stats[0].get(key,0)-old.get(key,0),901,y,167,22,Kit.CREAM,true)
		if earlier: text_at(h,earlier.stats[0].get(key,0),1092,y,167,22,Kit.CREAM,true)
		text_at(h,sample.stats[0].get(key,0),1271,y,167,22,Kit.TEAL,true)
	var diff = []
	for k in DB.LIST:
		var change = sample.counts[k]-doc.config.counts[k]
		if change>0: diff.append(DB.CARDS[k].n+"×"+str(change))
	var badges = sample.feats.keys().map(func(id):return Mastery.title(id))
	text_at(h,"达成  "+("、".join(badges) if badges else "无")+"     ·     余血 %d"%sample.hp[0],591,645,833,20,Kit.GOLD)
	text_at(h,"换入  "+("、".join(diff) if diff else "沿用原牌组"),591,696,574,19,Kit.SUB)
