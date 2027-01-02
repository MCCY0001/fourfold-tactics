extends RefCounted
## The archive lives in the same atomic save as the tournament. An index in
## styles is permanent. Keep this legacy storage key for deck histories.
## Deck slots can be moved, deleted or renamed freely.
const T = preload("res://data/hero_tactics.gd")
const C = preload("res://data/campaign.gd")
const D = preload("res://data/cards.gd")
const Forge = preload("res://src/app/forge_records.gd")
const Tracker = preload("res://src/core/tactic_tracker.gd")
const F = preload("res://data/festival.gd")
const DECK_MODES = [C.DUEL,C.FLAGS,C.FESTIVAL]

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
	if race==1: Forge.migrate(book.roads[race])
	return book.roads[race]

static func honors(h):
	return int(h.cups>=1 and h.rivals.size()>=5)+2*int(Forge.breadth(h)>=8)

static func title(h,race):
	var rank=honors(h)
	return "" if rank==0 else ["传奇","宗师","传奇 · 宗师"][rank-1]+"  "+T.TITLES[race][rank-1]

# Expand only stored count vectors. Tournament card instances and the
# sorted card IDs used by deck_results have different representations.
static func expand_collections(book, width):
	if width!=169 or not book is Dictionary or not book.get("roads") is Dictionary:return
	for road in book.roads.values():
		if not road is Dictionary:continue
		if road.get("styles") is Array:
			for style in road.styles:
				if not style is Dictionary:continue
				if style.get("modern")==false:expand_counts(style.get("last"),width)
				if style.get("versions") is Array:
					for v in style.versions:
						if v is Dictionary:expand_counts(v.get("counts"),width)
		if road.get("crowns") is Array:
			for v in road.crowns:
				if v is Dictionary and v.get("cards")==[]:expand_counts(v.get("counts"),width)


static func expand_counts(counts,width):
	if counts is Array and counts.size()==width:
		while counts.size()<D.CARDS.size():counts.append(0)


static func valid(book):
	if not book.has("roads"): return not book.has("road_version")
	if book.get("road_version")!=1 or not book.roads is Dictionary: return false
	for r in book.get("history",[])+[book.get("run",{})]:
		if r is Dictionary and not Forge.valid_links(r.get("forge_links",{}),false):return false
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
			if not s.get("quick",false) is bool or not s.get("managed",false) is bool: return false
			if s.has("last"):
				if not s.get("modern") is bool or not s.last is Array: return false
				if not s.modern and not D.compatible(s.last,race): return false
			if not valid_results(s,race): return false
			for v in s.versions:
				if not v is Dictionary or not v.get("counts") is Array or not D.compatible(v.counts,race) or not v.get("name") is String: return false
			for i in s.foes:
				if i not in range(8) or not s.foes[i] is Array or s.foes[i].size()!=2: return false
				if not s.foes[i].all(func(n):return n is int and n>=0): return false
			for i in s.tactics:
				if i not in range(12) or not s.tactics[i] is int: return false
		if race==1 and not Forge.valid(h):return false
		for v in h.crowns:
			if not v is Dictionary or not v.get("name") is String or not v.get("counts") is Array or not v.get("cards") is Array or not v.get("signs") is Array: return false
			if not Forge.valid_links(v.get("forge_links",{}),false):return false
			if v.cards.is_empty() and not D.compatible(v.counts,race): return false
			if not v.cards.is_empty() and not v.counts.is_empty(): return false
			if not v.cards.is_empty() and (v.get("length") not in [3,5,8] or v.get("lane") not in range(3) or v.get("diff") not in range(3)): return false
			for c in v.cards:
				if not c is Dictionary or c.get("k") not in D.LIST or c.get("mod") not in range(F.BRANCH.size()): return false
			for sign_id in v.signs:
				if sign_id not in F.SIGNS: return false
			var slots=v.get("slots",[])
			var relics=v.get("relics",[])
			if not slots is Array or not relics is Array or slots.size()>3:return false
			for id in relics:
				if id not in F.RELICS or relics.count(id)!=1:return false
			for id in slots:
				if id not in relics or slots.count(id)!=1:return false
	return true

static func level(book,race):
	var h=read(book,race)
	var xp=book.heroes.get(race,{}).get("xp",0)
	return int(xp>=1 or not h.found.is_empty() or h.has("past")) + int(xp>=4 or Forge.breadth(h)>=2) + int(xp>=10)

static func style(h,id):
	return h.styles[id] if id is int and id>=0 and id<h.styles.size() else {}

static func create(h,label):
	var clean=label.strip_edges().left(12)
	if clean=="" or h.styles.any(func(s):return s.name==clean): return -1
	return append_history(h,clean)

static func append_history(h,label):
	var id=h.styles.size()
	h.styles.append({"name":label,"wins":0,"losses":0,"trials":0,"foes":{},"tactics":{},"versions":[]})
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

# Old profiles can have several decks mapped to the same manually named
# history. Keep that history intact, but never pool new results across slots.
static func owners(p,race):
	var ids=read(p.saga,race).presets.values()
	for d in p.decks:
		if D.compatible(d.counts,race): ids.append(d.get("styles",{}).get(race,-1))
	return ids

static func deck_history(p,race,deck):
	return style(read(p.saga,race),linked(p,race,deck))

static func collections(p,race):
	var a=read(p.saga,race)
	var used=owners(p,race)
	var ids=[]
	for i in a.styles.size():
		var s=a.styles[i]
		if i not in used and not s.get("managed",false) and deck_versions(s):
			ids.push_front(i)
	return ids

# Show an unbookmarked legacy list without altering the profile on load.
static func deck_versions(s):
	if not s.get("versions",[]) and s.has("last") and not s.modern:
		return [version(s.name,s.last)]
	return s.get("versions",[])

static func remember_version(s,counts):
	if not s.versions: s.versions=deck_versions(s)
	if s.versions.any(func(v):return v.counts==counts): return
	s.versions.append(version(s.name+" · 第%d版"%(s.versions.size()+1),counts))

# Called inside the editor/settlement save transaction, never while browsing.
static func track_deck(p,race,deck,previous=[]):
	var d=p.get_deck(deck)
	var a=write(p.saga,race)
	var id=linked(p,race,deck)
	if id<0 or owners(p,race).count(id)>1:
		# Deck names can be reused after deletion. Only the stable ID matters.
		id=append_history(a,d.name)
		a.styles[id].managed=true
		link(p,race,deck,id)
	var s=a.styles[id]
	if not previous.is_empty() and D.compatible(previous,race):
		remember_version(s,previous)
	# An archive follows its deck through renames. Old snapshots keep their names.
	s.name=d.name
	remember_version(s,d.counts)
	return id

static func stamp(p,race,id):
	return {"style":id,"style_name":style(read(p.saga,race),id).get("name","独立出战")}

static func version(label,counts):
	return {"name":label,"counts":counts.duplicate(),"cards":[],"signs":[]}

# Results follow an exact 20-card list inside one hero/style. Store only
# used card IDs in numeric order, independent of labels, slots and favorites.
static func deck_key(counts):
	var ids=PackedStringArray()
	for k in counts.size():
		for copy in counts[k]: ids.append(str(k))
	return ",".join(ids)

static func valid_results(s,race):
	var results=s.get("deck_results",{})
	if not results is Dictionary: return false
	var total=[0,0]
	for key in results:
		if not key is String or not results[key] is Dictionary: return false
		var ids=key.split(",")
		if ids.size()!=D.DECK_SIZE: return false
		var prev=-1
		var copies=0
		for id in ids:
			if not id.is_valid_int(): return false
			var k=int(id)
			if str(k)!=id or k<prev or not D.allowed(k,race): return false
			copies=copies+1 if k==prev else 1
			if copies>D.cap(k): return false
			prev=k
		for mode in results[key]:
			if not mode is int or mode not in DECK_MODES: return false
			var pair=results[key][mode]
			if not pair is Array or pair.size()!=2: return false
			for i in 2:
				if not pair[i] is int or pair[i]<0: return false
				if pair[i]>(s.wins if i==0 else s.losses)-total[i]: return false
				total[i]+=pair[i]
	return true

static func record_deck(s,counts,mode,won):
	if not s.has("deck_results"): s.deck_results={}
	var key=deck_key(counts)
	if not s.deck_results.has(key): s.deck_results[key]={}
	var scores=s.deck_results[key]
	if not scores.has(mode): scores[mode]=[0,0]
	scores[mode][int(not won)]+=1

static func score(s,counts,mode=-1):
	var scores=s.get("deck_results",{}).get(deck_key(counts),{})
	var total=[0,0]
	for id in scores:
		if mode==-1 or mode==id:
			total[0]+=scores[id][0]
			total[1]+=scores[id][1]
	return total

static func changes(a,b):
	var delta=[]
	for k in D.LIST:
		var diff=b[k]-a[k]
		if diff: delta.append(("%+d  "%diff)+D.CARDS[k].n)
	return delta

# Only ordinary, playable base cards leave the tournament. Rank the final
# lineup by investments and synergies to build the automatic trial deck.
static func core_draft(v,race):
	var path=F.path(race,v.lane)
	var pool={}
	var weight={}
	for c in v.cards:
		var k=c.k
		if c.has("rite") or c.get("bench",false) or c.mod==4 or not D.allowed(k,race): continue
		pool[k]=mini(D.cap(k),pool.get(k,0)+1)
		if not weight.has(k):
			weight[k]=int(D.CARDS[k].race==race)
			if k in path.pics or k in path.payoff: weight[k]+=4
			elif k in path.opening+path.support: weight[k]+=2
			for sign_id in v.signs:
				if k in F.LINK.get(sign_id,[]): weight[k]+=2
		weight[k]+=1+2*int(c.mod!=0)
	if race==1:
		var preferred=Forge.priority(v.get("forge_links",{}))
		for n in mini(8,preferred.size()):
			var k=preferred[n]
			if k in weight: weight[k]+=1000-100*n
	var ids=pool.keys()
	ids.sort_custom(func(a,b):return weight[a]>weight[b] if weight[a]!=weight[b] else a<b)
	var picked=[]
	for k in ids:
		if picked.size()+pool[k]<=8:
			for i in pool[k]: picked.append(k)
	return {"pool":pool,"picked":picked,"lane":v.lane}

static func core_fill(plan,race):
	var path=F.path(race,plan.lane)
	var order=[]
	for k in path.opening+path.payoff+path.support+path.response+D.FILL_ORDER+D.LIST:
		if k not in plan.pool and k not in order and D.allowed(k,race): order.append(k)
	# Unusually large archives may leave too few options outside the pool.
	if order.size()+plan.picked.size()<D.DECK_SIZE:
		for k in plan.pool:
			if k not in plan.picked: order.append(k)
	return order

static func crown(h,r,modern):
	h.cups+=1
	var label=("巡礼" if modern else "经典")+" · %d 年 · "%r.year+r.get("style_name","独立出战")
	var v=version(label,[] if modern else r.cards)
	v.merge({"year":r.year,"style":r.get("style",-1),"edition":int(modern)})
	if modern:
		v.cards=r.cards.filter(func(c):return not c.get("bench",false)).duplicate(true)
		v.signs=r.signs.duplicate()
		v.curses=r.get("curses",[]).duplicate()
		v.contracts=r.get("contracts",[]).duplicate(true)
		v.terms=r.get("terms",{}).duplicate()
		v.feats=r.get("feats",[]).duplicate()
		v.slots=r.get("slots",[]).duplicate()
		v.relics=r.get("relics",[]).duplicate()
		v.length=r.length
		v.diff=r.diff
		v.lane=r.lane
		if r.has("forge_links"): v.forge_links=r.forge_links.duplicate(true)
	h.crowns.append(v)

# Earlier styles only have aggregate wins. A linked classic crown identifies
# the enrollment. Only matching formal reports in that run can be attributed.
static func restore_results(profile,race,h):
	var entries={}
	for v in h.crowns:
		if v.cards or not v.get("year") is int: continue
		var s=style(h,v.get("style",-1))
		if s.is_empty() or s.has("deck_results"): continue
		entries[v.year]=v if not entries.has(v.year) else {}
	if entries.is_empty(): return
	var finals={}
	for row in profile.classic.rows:
		if row.race!=race or row.year not in entries or not row.won or row.stage!=C.FINALS-1: continue
		if row.year in finals: finals[row.year]=-1
		else: finals[row.year]=row.run
	var recovered={}
	var seen={}
	for row in profile.classic.rows:
		if row.race!=race or not row.won or row.run!=finals.get(row.year,-1): continue
		var v=entries[row.year]
		var key=[row.year,row.run,row.stage]
		if v.is_empty() or key in seen: continue
		var report=profile.archive.report(profile,row.id)
		var config=report.get("config",{})
		if config.get("run")!=row.run or config.get("counts")!=v.counts: continue
		seen[key]=true
		if not recovered.has(v.style): recovered[v.style]=[]
		recovered[v.style].append(v.counts)
	for id in recovered:
		var s=h.styles[id]
		if recovered[id].size()>s.wins: continue
		for counts in recovered[id]: record_deck(s,counts,C.FESTIVAL,true)

# Existing saves only have reliable per-hero evidence in the detailed journals.
static func migrate(book,profile=null):
	if book.has("roads"):
		if 1 in book.roads:Forge.migrate(book.roads[1])
		if profile!=null:
			for race in book.roads: restore_results(profile,race,book.roads[race])
		return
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
			for k in ["signs","length","diff","lane","relics","slots"]: data[k]=r.get(k,[])
	elif m.strategy==C.DUEL and m.tryout!=null:
		data.style=m.tryout.style_id
		data.cards=m.tryout.counts.duplicate()
	elif m.strategy in [C.DUEL,C.FLAGS]:
		data.style=linked(p,race,m.deck)
		data.cards=p.get_deck(m.deck).counts.duplicate()
	return data

static func record_style(s,a,tracker,won):
	if a.trial: s.trials+=1
	else:
		if won: s.wins+=1
		else: s.losses+=1
		if a.rival not in s.foes: s.foes[a.rival]=[0,0]
		s.foes[a.rival][int(not won)]+=1
		if not a.modern: record_deck(s,a.cards,a.mode,won)
		if tracker.forge:
			Forge.record_style(s,tracker.forge.links,"" if a.modern else deck_key(a.cards),a.mode)
	s.last=a.cards.duplicate(true)
	s.modern=a.modern
	if a.modern: s.last=s.last.filter(func(c):return not c.get("bench",false))
	for i in tracker.totals:
		s.tactics[i]=s.tactics.get(i,0)+tracker.totals[i].count

static func commit_result(book,match_info,tracker,won,champion):
	var a=match_info
	var h=write(book,a.race)
	if a.key!="" and h.last==a.key: return []
	var rank=honors(h)
	var before=level(book,a.race)
	var note=[]
	var real=a.mode in DECK_MODES
	var s=style(h,a.style) if real else {}
	h.last=a.key
	if real:
		h.games+=1
		h.won+=int(won)
	if not s.is_empty(): record_style(s,a,tracker,won)
	if tracker.forge and real:
		tracker.forge.previous_hint=h.get("last_hint",-1)
		tracker.forge.mastered=h.mastered.duplicate()
		h.last_hint=tracker.forge.hint()
		Forge.remember(h,tracker.forge.links)
		if a.modern and book.get("run",{}).get("race")==1:
			var run=book.run
			if not run.has("forge_links"):run.forge_links={}
			for label in tracker.forge.links:
				var evidence=tracker.forge.links[label]
				if label not in run.forge_links or not evidence.only:
					run.forge_links[label]=evidence.duplicate(true)
			a.forge_links=run.forge_links
	for i in tracker.totals:
		var t=tracker.totals[i]
		var label=T.BOOK[a.race][i][0]
		var action="运用"
		if i not in h.found:
			h.found[i]={"ways":[],"count":0}
			action="发现"
		elif real and i in tracker.seen and i not in h.mastered:
			h.mastered[i]=true
			action="掌握"
		var saved=h.found[i]
		saved.count+=t.count
		for way in t.ways:
			# Renaming an old unarmed attack must not award a new tactic variant.
			if way=="英雄攻击" and "英雄普攻" in saved.ways: continue
			if way not in saved.ways:
				if tracker.forge and saved.ways:
					note.push_front("变招 · "+way+"   "+label)
				elif not tracker.forge and action=="运用": action="变招"
				saved.ways.append(way)
		if tracker.forge and action=="运用" and real:
			for way in t.ways:
				if h.plays.get(way,{}).get("games")==2 and i not in [0,1,3]:
					note.push_front("复现 · "+way+"   "+label)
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
