extends RefCounted
## No new save file. A method is credited once per completed game, even
## when a match has several triggers or the player bookmarks afterwards.
const D=preload("res://data/cards.gd")
const T=preload("res://data/hero_tactics.gd")
const HINTS=preload("res://src/core/forge_tactics.gd").HINTS
const SAME=[1,2,6,10]
const MIX=[8,11,10,9,6,4,5,2,7,3,1,0]

static func migrate(h):
	if h.has("forge_version"): return
	h.forge_version=2
	if not h.found: return
	h.past={"found":h.found,"mastered":h.mastered}
	h.found={}
	h.mastered={}
	for old in h.past.found:
		if old not in SAME: continue
		var i=T.FORGE_MAP[old]
		h.found[i]={"ways":[],"count":h.past.found[old].count}
		if old in h.past.mastered: h.mastered[i]=true
	for s in h.styles:
		s.past_tactics=s.tactics
		s.tactics={}
		for old in s.past_tactics:
			if old in SAME: s.tactics[T.FORGE_MAP[old]]=s.past_tactics[old]

static func breadth(h):
	if not h.has("past"): return h.mastered.size()
	var slots=h.mastered.duplicate()
	for old in h.past.mastered: slots[T.FORGE_MAP[old]]=true
	return slots.size()

static func valid_links(links,stats=true):
	if not links is Dictionary: return false
	for key in links:
		var link=links[key]
		if not key is String or not link is Dictionary or link.get("id") not in range(12): return false
		if not link.get("cards") is Array or not link.cards.all(func(k):return k in D.LIST): return false
		if not link.get("only") is bool: return false
		if stats and (not link.get("games") is int or link.games<1): return false
	return true

static func valid(h):
	if h.get("forge_version",2)!=2 or not valid_links(h.get("plays",{})): return false
	if h.has("past"):
		if not h.past is Dictionary or not h.past.get("found") is Dictionary or not h.past.get("mastered") is Dictionary:return false
		for old in h.past.found:
			var record=h.past.found[old]
			if old not in range(12) or not record is Dictionary or not record.get("ways") is Array or not record.ways.all(func(x):return x is String): return false
		for old in h.past.mastered:
			if old not in h.past.found: return false
	for s in h.styles:
		if not valid_links(s.get("plays",{})): return false
		if s.has("signature") and (not s.has("plays") or s.signature not in s.plays or s.plays[s.signature].games<2): return false
		if s.has("core") and s.core not in D.LIST: return false
		var results=s.get("links_by_deck",{})
		if not results is Dictionary: return false
		for key in results:
			if not results[key] is Dictionary or key not in s.get("deck_results",{}): return false
			for mode in results[key]:
				var entry=results[key][mode]
				if not entry is Dictionary or not entry.get("games") is int or entry.games<1 or not entry.get("uses") is Dictionary:return false
				if mode not in s.deck_results[key] or entry.games>s.deck_results[key][mode][0]+s.deck_results[key][mode][1]:return false
				for label in entry.uses:
					if label not in s.get("plays",{}) or not entry.uses[label] is int or entry.uses[label]<1 or entry.uses[label]>entry.games:return false
	return true

static func remember(dest,links):
	if not dest.has("plays"):dest.plays={}
	for label in links:
		var prev=dest.plays.get(label,{})
		var entry=links[label].duplicate(true)
		if prev and not prev.only and entry.only: entry=prev.duplicate(true)
		entry.games=prev.get("games",0)+1
		dest.plays[label]=entry

static func signatures(s):
	var opts=[]
	for i in MIX:
		for label in s.get("plays",{}):
			var entry=s.plays[label]
			if entry.id==i and entry.games>=2 and entry.id not in [0,1]: opts.append(label)
	return opts

static func record_style(s,links,key,mode):
	remember(s,links)
	if not s.has("signature"):
		var opts=signatures(s)
		if opts:s.signature=opts[0]
	if key=="": return
	if not s.has("links_by_deck"): s.links_by_deck={}
	if key not in s.links_by_deck: s.links_by_deck[key]={}
	var data=s.links_by_deck[key]
	if mode not in data: data[mode]={"games":0,"uses":{}}
	var entry=data[mode]
	entry.games+=1
	for label in links:entry.uses[label]=entry.uses.get(label,0)+1

static func rate(s,key,mode,label):
	var count=0
	var total=0
	var stats=s.links_by_deck.get(key,{})
	for id in stats:
		if mode!=-1 and mode!=id: continue
		count+=stats[id].uses.get(label,0)
		total+=stats[id].games
	return "%d/%d"%[count,total] if total else "—"

static func compare(s,before,after,a,b,mode,current={}):
	if not s.has("links_by_deck"):return ""
	if current:
		for i in MIX:
			for label in current:
				var data=current[label]
				if data.id==i and data.cards.any(func(k):return before[k]!=after[k]):
					return "%s    %s  ›  %s 局"%[label,rate(s,a,mode,label),rate(s,b,mode,label)]
	for i in MIX:
		for label in s.plays:
			var method=s.plays[label]
			if method.id!=i or not method.cards.any(func(k):return before[k]!=after[k]):continue
			if not [a,b].any(func(key):
				var data=s.links_by_deck.get(key,{})
				return data.keys().any(func(id):return (mode==-1 or id==mode) and label in data[id].uses)
			):continue
			return "%s    %s  ›  %s 局"%[label,rate(s,a,mode,label),rate(s,b,mode,label)]
	return ""

static func priority(links):
	var ids=[]
	for i in MIX:
		for label in links:
			var entry=links[label]
			if not entry is Dictionary or entry.get("only",true) or entry.get("id")!=i:continue
			for k in entry.cards:
				if k not in ids: ids.append(k)
	return ids

static func arrange(draft,hint,core):
	var picks=[]
	var opts=HINTS[hint][2].duplicate() if hint in HINTS else []
	var partners={48:[111,109],111:[48,112],109:[51,48],51:[109,49],49:[51,107],107:[51,49],112:[111,109],110:[50,111],50:[110,51]}
	for k in [core]+draft: opts.append_array(partners.get(k,[]))
	for k in opts:
		if k not in draft and k not in picks:picks.append(k)
		if picks.size()>=2:break
	return picks
