extends RefCounted
## Archive navigation owns no live battle state. Only start_practice may enter combat.
const Kit = preload("res://src/ui/command_theme.gd")
const DB = preload("res://data/cards.gd")
const Mastery = preload("res://data/classic_mastery.gd")
const Workshop = preload("res://src/ui/deck_workshop.gd")
const Report = preload("res://src/core/battle_report.gd")
const STAGE = ["初选","复赛","决胜"]
const TABS = ["战绩","参赛牌组","关键事件","战术","练习记录","选择回合"]
var view = "list"
var filter = 0
var run_id = 0
var list_page = 0
var tab = 0
var page = 0
var position = 0
var doc = {}
var row = {}
var rounds = []
var ready = false
var editing = false
var confirm_unpin = false
var hero = 0
var edit_name = ""
var return_to = "home"
var from_hall = false
var saved_tab = 0
var saved_page = 0
var saved_filter = 0
var saved_list_page = 0

func open_list(h, season=0):
	view = "list"
	if season!=0:
		saved_filter = filter
		saved_list_page = list_page
		list_page = 0
	elif run_id:
		filter = saved_filter
		list_page = saved_list_page
	run_id = season
	doc = {}
	editing = false
	from_hall = false
	h.go("warbook")

func open_report(h,id,section=0):
	var p = h.m.profile
	var record = p.archive.report(p,id)
	if record.is_empty():
		h.tip("战报文件不可用，已保留原成绩")
		return false
	if doc.get("id")!=id:
		edit_name = ""
		page = 0
		rounds.clear()
	doc = record
	row = p.archive.find_row(p,id)
	ready = false
	if row.full:
		var saved = p.archive.read(p,id,"turns")
		ready = h.m.classic.compatible(doc,saved)
		if ready: rounds = saved.turns.keys()
	view = "detail"
	tab = section
	position = 0
	page = 0
	confirm_unpin = false
	editing = false
	h.go("warbook")
	return true

func return_report(h,id,finished):
	if open_report(h,id,4 if finished else saved_tab) and not finished:
		page = saved_page

func back(h):
	if confirm_unpin:
		confirm_unpin = false
	elif view=="detail":
		if from_hall:
			view = "skills"
		else:
			view = "list"
			doc = {}
			h.go("warbook")
	elif view=="list" and run_id:
		open_list(h)
	else:
		h.go(return_to)
		if return_to=="heroes": h.show_model()
	h.buttons.clear()

func edit(h,counts):
	h.edit_deck(-1)
	editing = true
	for k in DB.LIST:
		for j in counts[k]: h.draft.append(k)
	h.original = h.draft.duplicate()
	h.original_name = edit_name if edit_name!="" else Workshop.free_name(h,DB.H.ALL[row.race].name+"·练习")
	h.input.text = h.original_name
	h.last_pick = h.draft[0]

static func quantities(h):
	var out = []
	out.resize(DB.CARDS.size())
	out.fill(0)
	for k in h.draft: out[k] += 1
	return out

func finish_edit(h):
	editing = false
	h.go("warbook")

func save_copy(h):
	var issue = Workshop.issue(h)
	if issue!="":
		h.tip(issue)
		return
	var p = h.m.profile
	var label = h.input.text.strip_edges()
	var cards = quantities(h)
	if not DB.compatible(cards,row.race): return
	p.decks.append(p.make_deck(label,cards))
	if not h.m.save_options():
		p.decks.pop_back()
		h.tip("保存失败，草稿仍可编辑")
		return
	edit_name = ""
	finish_edit(h)
	h.tip("已另存「"+label+"」，可在新一届报名时选用")

func start_practice(h,n,replacement=[]):
	saved_tab = tab
	saved_page = page
	if not ready or not h.m.classic.launch(h.m,row.id,n,replacement):
		h.tip("无法重练，请检查记录版本和牌组")
		return
	h.input.visible = false
	h.input.release_focus()
	editing = false

func sign_up(h):
	h.m.strategy = h.m.Campaign.FESTIVAL
	h.m.journey.resume_page(h.m)
	h.go("setup")

func result_action(h,id):
	var m = h.m
	var c = m.classic
	if not c.committed:
		if id in ["wc_retry","wc_skip"]:
			c.skip_turns = id=="wc_skip"
			m.journey.settle(m)
		return
	if id=="wc_favorite":
		if not m.profile.archive.find_row(m.profile,c.source).pinned and not m.profile.archive.pin(m,c.source): h.tip("未能修改收藏")
		return
	var origin = c.source
	var season = c.config.run
	var sample = c.counts
	var restart = c.start_round
	if not c.practice:
		from_hall = false
		return_to = "home"
		run_id = 0
		filter = 0
		list_page = 0
	m.lobby()
	if id=="wc_season":
		open_list(h,season)
	elif (view=="detail" and h.section=="warbook" and row.id==origin) or open_report(h,origin):
		if id=="wc_copy": edit(h,sample)
		if id=="wc_repeat": start_practice(h,restart,sample if restart==0 else [])
		if id=="wc_again": start_practice(h,0)

func action(h,id):
	h.buttons.clear()
	var m = h.m
	if m.screen=="battle":
		result_action(h,id)
		return
	var p = m.profile
	var n = int(id.get_slice("_",2))
	match id.get_slice("_",1):
		"list":
			return_to = h.section
			list_page = 0
			filter = 0
			open_list(h)
		"skills":
			hero = h.trying
			from_hall = true
			return_to = "heroes"
			view = "skills"
			h.go("warbook")
		"enroll": sign_up(h)
		"filter":
			filter = n
			list_page = 0
		"open": open_report(h,n)
		"run": open_list(h,row.run)
		"tab","rounds":
			tab = n
			page = 0
			position = 0
		"older","newer":
			var delta = 1 if id=="wc_older" else -1
			if view=="list": list_page = maxi(0,list_page+delta)
			else: page = maxi(0,page+delta)
		"pin":
			var outside = p.classic.rows.filter(func(r):return not r.won).find(row)>=5
			if row.pinned and outside and not confirm_unpin:
				confirm_unpin = true
			elif p.archive.pin(m,row.id):
				open_report(h,row.id,tab)
			else: h.tip("未能修改收藏")
		"stay": confirm_unpin = false
		"practice": start_practice(h,n)
		"jump": start_practice(h,doc.result.timeline[doc.result.timeline.size()-1-page*6-n].round)
		"attempt": position = n
		"edit": edit(h,doc.config.counts)
		"copy": edit(h,doc.attempts[position].counts)
		"try":
			if editing:
				edit_name = h.input.text
				start_practice(h,0,quantities(h))
		"save":
			if editing: save_copy(h)

static func button(h,id,x,y,width,text,main=false,enabled=true):
	Kit.button(h,"wc_"+id,Rect2(x,y,width,62),text,Kit.Role.PRIMARY if main else Kit.Role.NORMAL,false,enabled,22)

static func text_at(h,label,x,y,w,size=22,ink=Kit.CREAM,center=false):
	Kit.label(h,str(label),x,y,w,size,ink,center,size>=25)

static func name_of(r):
	return DB.H.ALL[r].name

static func pager(h,at,total):
	if total>1: Kit.pager(h,Rect2(1240,696,256,54),at,total,"wc_newer","wc_older")

func draw(h):
	h.title_bar("英雄精通" if view=="skills" else ("我的战纪" if view=="list" else "经典三战  ·  战报"))
	if view=="list":
		draw_list(h)
	elif view=="skills":
		h.art(200+hero,Rect2(540,117,220,164))
		text_at(h,name_of(hero),800,205,320,32,Kit.GOLD)
		draw_skills(h,hero,320)
	elif confirm_unpin:
		h.buttons.erase("prev")
		Kit.panel(h,Rect2(321,290,958,310))
		text_at(h,"这场败局已超出最近五场",400,374,800,31,Kit.GOLD,true)
		text_at(h,"取消收藏将删除可重练的回合数据。战报、练习摘要和精通进度仍会保留。",363,435,874,22,Kit.CREAM,true)
		button(h,"stay",509,480,275,"保留收藏",true)
		button(h,"pin",815,480,275,"取消并删除回合")
	else:
		draw_report(h)

func draw_list(h):
	var p = h.m.profile
	var rows = p.classic.rows.filter(func(r):
		if run_id: return r.run==run_id
		return filter==0 or (filter==1 and r.full) or (filter==2 and r.pinned))
	if run_id and rows:
		text_at(h,"本届战纪   ·   方境 %d 年   ·   %s"%[rows[0].year,name_of(rows[0].race)],96,162,1000,30,Kit.GOLD)
		rows.reverse()
	else:
		for i in 3:
			Kit.tabs(h,"wc_filter_"+str(i),Rect2(91+i*230,120,217,58),["全部战报","可重练","我的收藏"][i],filter==i,23)
		text_at(h,"最新五场败局和收藏可重练",918,157,555,21,Kit.SUB,true)
	if rows.is_empty():
		text_at(h,["参加经典三战，在这里回看每一次交锋","暂无可重练的败局","在败局战报中收藏，永久保留重练入口"][filter],241,436,1118,29,Kit.CREAM,true)
	list_page = clampi(list_page,0,maxi(0,(rows.size()-1)/6))
	for j in mini(6,rows.size()-list_page*6):
		var r = rows[list_page*6+j]
		var y = 202+j*80
		var tint = Kit.TEAL if r.won else Kit.GOLD
		Kit.panel(h,Rect2(91,y,1418,73),Color(tint,.45))
		h.profession_crest(r.race,Vector2(138,y+36),45.)
		text_at(h,"%d 年   ·   %s"%[r.year,STAGE[r.stage]],194,y+45,256)
		text_at(h,name_of(r.race)+"    对阵    "+name_of(r.rival),436,y+45,412,22,Kit.CREAM,true)
		var status = "夺冠" if r.won and r.stage==2 else ("胜" if r.won else "败")
		text_at(h,status,849,y+46,130,26,tint,true)
		text_at(h,("已收藏  " if r.pinned else ("可重练  " if r.full else ""))+("练习 %d 次"%r.tries if r.tries else ""),1000,y+45,275,20,Kit.SUB)
		button(h,"open_"+str(r.id),1300,y+5,184,"战报  ›")
	pager(h,list_page,ceili(rows.size()/6.))
	button(h,"enroll",1116,787,389,"经典三战   ·   "+("报名" if p.festival.is_empty() else "继续赛程"),true)
	var footer = "历届夺冠  %d 次       已精通  %d / 24"%[p.cups,p.classic.progress.values().filter(func(v):return v.level==2).size()]
	if p.classic.withdrawals and not run_id:
		footer += "       最近退赛  %d 年"%p.classic.withdrawals[0].year
	if run_id and rows:
		footer = name_of(rows[0].race)+"    ·    "+("三战全胜" if rows.back().stage==2 and rows.back().won else "已记录 %d 战"%rows.size())
	text_at(h,footer,101,826,970,24,Kit.GOLD)

func draw_report(h):
	var d = doc.result
	var status = "胜利" if d.win else "落败"
	text_at(h,"%d 年   ·   %s     %s   对阵   %s"%[row.year,STAGE[row.stage],name_of(row.race),name_of(row.rival)],86,154,735,27,Kit.GOLD)
	text_at(h,"%s    第 %d 轮   ·   生命 %d / %d"%[status,d.rounds,d.hp[0],d.hp[1]],834,152,459,22,Kit.CREAM,true)
	button(h,"run",1307,110,207,"本届战纪")
	for i in TABS.size():
		Kit.tabs(h,"wc_tab_"+str(i),Rect2(86+i*240,197,229,56),TABS[i],i==tab,21)
	Kit.panel(h,Rect2(86,273,1430,487))
	match tab:
		0: draw_stats(h)
		1: draw_cards(h)
		2: draw_events(h)
		3: draw_skills(h,row.race,284)
		4: draw_attempts(h)
		5: draw_rounds(h)
	if ready:
		button(h,"pin",88,791,193,"取消收藏" if row.pinned else "收藏本局")
		text_at(h,"独立练习不改正式成绩",309,832,368,21,Kit.TEAL)
		button(h,"edit",744,791,245,"改牌从头练")
		button(h,"practice_0",1006,791,238,"原局从头练")
		button(h,"rounds_5",1260,791,251,"选择回合",true,not rounds.is_empty())
	else:
		var why = "记录损坏或版本不兼容，重练不可用" if row.full else "仅保留战报和练习摘要"
		if not d.win: text_at(h,why,117,832,700,21,Kit.SUB)
		button(h,"edit",819,791,293,"查看并另存牌组")
		button(h,"enroll",1143,791,368,"返回经典三战",true)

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
				text_at(h,d.stats[side].get(key,0),x+310+side*144,y,138,23,Kit.CREAM,true)
	text_at(h,"入场生命 %d   ·   护甲 %d   ·   %s   ·   %s"%[doc.config.hp,doc.config.armor,h.m.Game.THEMES[row.realm],"我方先手" if doc.config.first==0 else "我方后手"],836,736,612,19,Kit.SUB)
	text_at(h,d.reason,145,736,630,20,Kit.GOLD)

func draw_cards(h):
	var keys = DB.LIST.filter(func(k):return doc.config.counts[k]>0)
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
	text_at(h,"原局换牌 %d 张    ·    含换牌后起手，按同名牌汇总"%doc.result.mulligan.size(),157,728,983,20,Kit.SUB)
	pager(h,page,ceili(keys.size()/7.))

func draw_events(h):
	var events = doc.result.timeline
	if not events.size(): text_at(h,"没有已记录的事件",130,508,1340,23,Kit.SUB,true)
	for j in mini(6,events.size()-6*page):
		var e = events[events.size()-1-page*6-j]
		var y = 321+j*67
		text_at(h,"第 %d 轮"%e.round,158,y,194,21,Kit.TEAL)
		text_at(h,e.text,356,y,805,22,Kit.GOLD if e.text.begins_with("战术") else Kit.CREAM)
		if ready and e.round in rounds:
			Kit.button(h,"wc_jump_"+str(j),Rect2(1218,y-36,244,51),"从本轮练习",Kit.Role.NORMAL,false,true,20)
	text_at(h,"最新事件在前    ·    练习从该轮我方第一次能行动时开始",157,728,1022,20,Kit.SUB)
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
		if view=="detail":
			var occurrences = doc.result.feats.get(id,[])
			var line = "本场未达成" if occurrences.is_empty() else "本场达成 %d 次"%occurrences.size()
			text_at(h,line,1190,top+66,252,21,color,true)
		elif record.level>0:
			button(h,"open_"+str(record.origin),1217,top+32,216,"相关战报")
	text_at(h,"练习达成可学会，正式赛中达成即可精通，胜负均有效。",155,y+433,1300,22,Kit.SUB,true)

func draw_rounds(h):
	if not ready or rounds.is_empty():
		text_at(h,"没有可接手的己方回合",120,516,1360,25,Kit.SUB,true)
		return
	text_at(h,"保留原手牌、牌库和棋盘。从该轮我方行动前开始。",145,335,1286,22,Kit.SUB)
	for i in mini(20,rounds.size()-page*20):
		var n = rounds[page*20+i]
		button(h,"practice_"+str(n),145+i%5*267,371+i/5*81,240,"第 %d 轮"%n)
	pager(h,page,ceili(rounds.size()/20.))

func draw_attempts(h):
	text_at(h,"累计练习 %d 次    ·    %d 胜   %d 负     /     最近五次"%[row.tries,row.wins,row.tries-row.wins],141,327,1250,24,Kit.GOLD)
	if doc.attempts.is_empty():
		text_at(h,"完成独立练习后，在这里查看与原局的差异",130,512,1340,24,Kit.SUB,true)
		return
	for i in doc.attempts.size():
		var a = doc.attempts[i]
		var way = "第 %d 轮"%a.start if a.start else ("改牌" if a.changed else "从头")
		var label = "第 %d 次     %s     %s"%[a.number,way,"胜" if a.win else "败"]
		Kit.button(h,"wc_attempt_"+str(i),Rect2(140,359+i*72,384,59),label,Kit.Role.NORMAL,i==position,true,21)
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
	button(h,"copy",1195,662,249,"查看并另存")

func result_buttons(h,y):
	var m = h.m
	var c = m.classic
	if not c.committed:
		text_at(h,"未保存    "+m.profile.archive.issue,199,y,1202,22,Kit.DANGER,true)
		button(h,"retry",634,y+31,332,"重试保存",true)
		if m.profile.archive.issue=="回合记录写入失败":
			button(h,"skip",991,y+31,556,"仅存战报和成绩，放弃本局重练")
		return
	var d = c.result
	var progress = "双方余血  %d / %d"%[d.hp[0],d.hp[1]]
	if c.earned:
		progress += "     ·     "+("新学会  " if c.practice else "新精通  ")+Mastery.title(c.earned[0])
	elif d.feats: progress += "     ·     达成  "+Mastery.title(d.feats.keys()[0])
	elif not d.win:
		var task = Mastery.recommend(c.config.race,c.counts,m.profile.classic.progress)
		if task>=0: progress += "     ·     可尝试  "+Mastery.TIPS[task]
	text_at(h,progress,186,y-6,1228,22,Kit.GOLD,true)
	y += 23
	if c.practice:
		Kit.button(h,"start",Rect2(178,y,253,62),"返回原战报")
		button(h,"copy",452,y,272,"编辑并另存")
		button(h,"repeat",745,y,272,"同起点再试")
		button(h,"compare",1038,y,386,"查看练习对比",true)
		return
	Kit.button(h,"menu",Rect2(170,y,230,62),"返回大厅")
	var loss = not d.win
	var crown = d.win and m.stage==2
	button(h,"report",425,y,301,"查看战报" if d.win else "复盘与练习",loss)
	var full = m.profile.archive.find_row(m.profile,c.source).full
	if loss and full:
		button(h,"again",751,y,282,"原局从头练")
		if not m.profile.archive.find_row(m.profile,c.source).pinned:
			button(h,"favorite",688,y+72,224,"收藏本局")
		else:
			text_at(h,"已收藏，回合将保留",530,y+106,540,21,Kit.TEAL,true)
	if crown: button(h,"season",751,y,282,"本届战纪",true)
	var label = "下一届" if loss or crown else "选择下一站"
	Kit.button(h,"start",Rect2(1055 if loss or crown else 757,y,366,62),label,Kit.Role.NORMAL if loss or crown else Kit.Role.PRIMARY)
