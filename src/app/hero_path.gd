extends RefCounted
## The archive lives in the same atomic save as both tournaments. An index in
## styles is permanent. Deck slots can be moved, deleted or renamed freely.
const T = preload("res://data/hero_tactics.gd")
const C = preload("res://data/campaign.gd")
const D = preload("res://data/cards.gd")
const Tracker = preload("res://src/core/tactic_tracker.gd")
const F = preload("res://data/festival.gd")

static func blank():
	return {"found":{},"mastered":{},"rivals":{},"cups":0,"styles":[],"presets":{},
		"featured":-1,"crowns":[],"games":0,"won":0,"recent":[],"last":""}

static func read(book,race):
	return book.get("roads",{}).get(race,blank())

static func write(book,race):
	if not book.has("roads"):
		book.roads={}
		book.road_version=1
	if not book.roads.has(race): book.roads[race]=blank()
	return book.roads[race]

static func honors(h):
	return int(h.cups>=1 and h.rivals.size()>=5)+2*int(h.mastered.size()>=8)

static func title(h,race):
	var rank=honors(h)
	return "" if rank==0 else ["传奇","宗师","传奇 · 宗师"][rank-1]+"  "+T.TITLES[race][rank-1]

static func valid(book):
	if not book.has("roads"): return not book.has("road_version")
	if book.get("road_version")!=1 or not book.roads is Dictionary: return false
	for race in book.roads:
		var h=book.roads[race]
		if race not in range(8) or not h is Dictionary: return false
		var base=blank()
		for k in base:
			if typeof(h.get(k))!=typeof(base[k]): return false
		if h.won<0 or h.games<h.won or not h.recent.all(func(row):return row is String): return false
		if h.cups<0 or h.featured < -1 or h.featured>=h.styles.size(): return false
		for i in h.found:
			var t=h.found[i]
			if i not in range(12) or not t is Dictionary or not t.get("ways") is Array or not t.get("count") is int: return false
			if t.count<1 or not t.ways.all(func(v):return v is String): return false
		for i in h.mastered:
			if i not in h.found: return false
		for i in h.rivals:
			if i not in range(8) or i==race: return false
		for s in h.styles:
			if not s is Dictionary or not s.get("name") is String or not s.get("versions") is Array: return false
			if not s.get("foes") is Dictionary or not s.get("tactics") is Dictionary: return false
			for k in ["wins","losses","trials"]:
				if not s.get(k) is int or s[k]<0: return false
			if s.has("last"):
				if not s.get("modern") is bool or not s.last is Array: return false
				if not s.modern and not D.compatible(s.last,race): return false
			for v in s.versions:
				if not v is Dictionary or not v.get("counts") is Array or not D.compatible(v.counts,race) or not v.get("name") is String: return false
			for i in s.foes:
				if i not in range(8) or not s.foes[i] is Array or s.foes[i].size()!=2: return false
				if not s.foes[i].all(func(n):return n is int and n>=0): return false
			for i in s.tactics:
				if i not in range(12) or not s.tactics[i] is int: return false
		for v in h.crowns:
			if not v is Dictionary or not v.get("name") is String or not v.get("counts") is Array or not v.get("cards") is Array or not v.get("signs") is Array: return false
			if v.cards.is_empty() and not D.compatible(v.counts,race): return false
			if not v.cards.is_empty() and not v.counts.is_empty(): return false
			if not v.cards.is_empty() and (v.get("length") not in [3,5,8] or v.get("lane") not in range(3) or v.get("diff") not in range(3)): return false
			for c in v.cards:
				if not c is Dictionary or c.get("k") not in D.LIST or c.get("mod") not in range(F.BRANCH.size()): return false
			for sign_id in v.signs:
				if sign_id not in F.SIGNS: return false
	return true

static func level(book,race):
	var h=read(book,race)
	var xp=book.heroes.get(race,{}).get("xp",0)
	return int(xp>=1 or not h.found.is_empty()) + int(xp>=4 or h.mastered.size()>=2) + int(xp>=10)

static func style(h,id):
	return h.styles[id] if id is int and id>=0 and id<h.styles.size() else {}

static func create(h,label):
	var clean=label.strip_edges().left(12)
	if clean=="" or h.styles.any(func(s):return s.name==clean): return -1
	var id=h.styles.size()
	h.styles.append({"name":clean,"wins":0,"losses":0,"trials":0,"foes":{},"tactics":{},"versions":[]})
	if h.featured<0: h.featured=id
	return id

static func link(p,race,deck,id):
	if deck<D.PRESETS:
		write(p.saga,race).presets[deck]=id
	else:
		var d=p.get_deck(deck)
		if not d.has("styles"): d.styles={}
		d.styles[race]=id

static func linked(p,race,deck):
	var h=read(p.saga,race)
	var id=h.presets.get(deck,-1) if deck<D.PRESETS else p.get_deck(deck).get("styles",{}).get(race,-1)
	return id if not style(h,id).is_empty() else -1

static func stamp(p,race,id):
	return {"style":id,"style_name":style(read(p.saga,race),id).get("name","独立出战")}

static func version(label,counts):
	return {"name":label,"counts":counts.duplicate(),"cards":[],"signs":[]}

static func changes(a,b):
	var delta=[]
	for k in D.LIST:
		var diff=b[k]-a[k]
		if diff: delta.append(("%+d  "%diff)+D.CARDS[k].n)
	return delta

static func crown(h,r,modern):
	h.cups+=1
	var label=("巡礼" if modern else "经典")+" · %d 年 · "%r.year+r.get("style_name","独立出战")
	var v=version(label,[] if modern else r.cards)
	v.merge({"year":r.year,"style":r.get("style",-1),"edition":int(modern)})
	if modern:
		v.cards=r.cards.filter(func(c):return not c.get("bench",false)).duplicate(true)
		v.signs=r.signs.duplicate()
		v.length=r.length
		v.diff=r.diff
		v.lane=r.lane
	h.crowns.append(v)

# Existing saves only have reliable per-hero evidence in the detailed journals.
static func migrate(book,profile=null):
	if book.has("roads"): return
	var rows=profile.classic.rows if profile!=null else []
	if rows.is_empty() and book.history.is_empty() and book.run.get("fights",[]).is_empty(): return
	book.road_version=1
	book.roads={}
	# The classic index contains formal games only. Practice attempts are
	# counters on those rows and must never count as wins or championships.
	var games={}
	for row in rows:
		var key=[row.year,row.run,row.stage]
		if key in games or row.rival==row.race: continue
		games[key]=true
		var hero=write(book,row.race)
		hero.games+=1
		if not row.won: continue
		hero.won+=1
		hero.rivals[row.rival]=true
		if row.stage!=C.FINALS-1: continue
		var doc=profile.archive.report(profile,row.id)
		var counts=doc.get("config",{}).get("counts",[])
		if D.compatible(counts,row.race):
			crown(hero,{"year":row.year,"cards":counts},false)
		else:
			hero.cups+=1
	var years={}
	for r in book.history+[book.run]:
		if not r is Dictionary or r.get("race") not in range(8) or not r.get("year") is int or r.year in years: continue
		if not r.get("fights") is Array: continue
		years[r.year]=true
		var h=write(book,r.race)
		for f in r.fights:
			if f is Dictionary and f.get("trial")==false and f.get("win")==true and f.get("rival") in range(8) and f.rival!=r.race:
				h.rivals[f.rival]=true
		if r.get("result")!="夺冠" or r.fights.is_empty(): continue
		var final=r.fights.back()
		if not final is Dictionary or final.get("win")!=true or final.get("trial")!=false: continue
		if final.get("rival") not in range(8) or final.rival==r.race: continue
		if not final.get("cards") is Array or not final.get("signs") is Array or final.cards.is_empty():
			h.cups+=1
			continue
		var entry=r.duplicate()
		entry.cards=final.cards
		entry.signs=final.signs
		crown(h,entry,true)

static func identity(m,modern):
	var p=m.profile
	var race=m.g.heroes[0].race
	var data={"race":race,"rival":m.g.heroes[1].race,"mode":m.strategy,"modern":modern,"trial":false,"style":-1,"key":""}
	if m.strategy==C.FESTIVAL:
		var r=p.saga.run if modern else p.festival
		data.style=r.get("style",-1)
		data.style_name=r.get("style_name","独立出战")
		data.trial=modern and r.trial
		data.year=p.year
		data.key="%s/%d/%d"%["run" if modern else "classic",p.year,r.fights.size() if modern else r.round]
		data.cards=r.cards.duplicate(true)
		if modern:
			for k in ["signs","length","diff","lane"]: data[k]=r[k]
	elif m.strategy in [C.DUEL,C.FLAGS]:
		data.style=linked(p,race,m.deck)
		data.cards=p.get_deck(m.deck).counts.duplicate()
	return data

static func commit_result(book,match_info,tracker,won,champion):
	var a=match_info
	var h=write(book,a.race)
	if a.key!="" and h.last==a.key: return []
	var rank=honors(h)
	var before=level(book,a.race)
	var note=[]
	var real=a.mode in [C.DUEL,C.FLAGS,C.FESTIVAL]
	var s=style(h,a.style) if real else {}
	h.last=a.key
	if real:
		h.games+=1
		h.won+=int(won)
	if not s.is_empty():
		if a.trial: s.trials+=1
		else:
			if won: s.wins+=1
			else: s.losses+=1
			if a.rival not in s.foes: s.foes[a.rival]=[0,0]
			s.foes[a.rival][int(not won)]+=1
		s.last=a.cards.duplicate(true)
		s.modern=a.modern
		if a.modern: s.last=s.last.filter(func(c):return not c.bench)
	for i in tracker.totals:
		var t=tracker.totals[i]
		var label=T.BOOK[a.race][i][0]
		var action="运用"
		if not s.is_empty(): s.tactics[i]=s.tactics.get(i,0)+t.count
		if i not in h.found:
			h.found[i]={"ways":[],"count":0}
			action="发现"
		elif real and i in tracker.seen and i not in h.mastered:
			h.mastered[i]=true
			action="掌握"
		var saved=h.found[i]
		saved.count+=t.count
		for way in t.ways:
			if way not in saved.ways:
				if action=="运用": action="变招"
				saved.ways.append(way)
		var line=action+" · "+label+"   "+ " / ".join(t.ways)+" ×%d"%t.count
		if action=="运用": note.append(line)
		else: note.push_front(line)
	if a.mode==C.FESTIVAL and won and not a.trial:
		if a.rival not in h.rivals and a.rival!=a.race:
			h.rivals[a.rival]=true
			note.push_front("首次击败 · "+D.H.ALL[a.rival].name+"   大典对手 %d / %d"%[h.rivals.size(),7 if h.rivals.size()>5 else 5])
		if champion:
			crown(h,a,a.modern)
			note.push_front("冠军构筑已收藏 · "+h.crowns.back().name)
	if level(book,a.race)>before:
		note.push_front("下届开放 · "+["","第二传承","第三传承"][level(book,a.race)])
	var earned=honors(h) & ~rank
	if earned: note.push_front("荣誉达成 · "+["","传奇","宗师","传奇与宗师"][earned])
	if note.size()>0: h.recent=note.duplicate()
	return note
