extends RefCounted
## Only actionable sources qualify. Fold copies for ranking, but count the
## actual cards when the same action has to be performed twice or more.
const D=preload("res://data/cards.gd")
const F=preload("res://data/festival.gd")
const BLOOD=[59,60,64,121,122,194]
const TRAPS=[13,14,149,150,175]
const GHOSTS=[117,119,208]
const FROST=[77,78,81,82,161]
const RETURNS=[71,72,76,153]
const REPAIRS=[24,34,47,48,92,105,109,110,130,179,188]
const LOAD=[49,50,51,52,107,108,189]
const CLOUD=[79,80,82,163,164,178,204]

static func ids(r):
	return r.cards.filter(func(c):return not c.get("bench",false)).map(func(c):return c.k)

static func hits(cards,types):
	return cards.filter(func(k):return k in types)

static func of_kind(cards,kind):
	return cards.filter(func(k):return D.unit_type(k)==kind)

static func sources(cards,id):
	var men=hits(cards,D.ARMY)
	var buildings=hits(cards,D.BUILDINGS)
	var metal=hits(cards,D.MACHINES)+buildings
	var spells=hits(cards,D.SPELLS)
	var beasts=of_kind(men,"野兽")
	match id:
		"heat":return hits(cards,REPAIRS) if metal else []
		"cast","kiln":return buildings
		"rivet":return metal
		"boiler","gear":
			var guns=metal.filter(func(k):return D.CARDS[k].atk>0)
			if guns.size()< (2 if id=="boiler" else 1):return []
			return hits(cards,[49,50,51,52,107,108]) if hits(cards,[49,50,107,108]) or hits(cards,[51,52]) else []
		"quiver":return hits(cards,[53,54,57,146,191])
		"fang","pathfinder":return hits(cards,TRAPS)+beasts if beasts and hits(cards,TRAPS) else []
		"beast","lure":return hits(cards,TRAPS)
		"coal","blood","still","ember":return hits(cards,BLOOD)
		"drain":return hits(cards,[59,60,64,122]) if hits(cards,[18,61,62,63,64,123,195]) else []
		"pyre":return of_kind(men,"恶魔") if men.size()>=2 else []
		"drum","howl":return men.filter(func(k):return D.CARDS[k].r==1)
		"mirror","shimmer","glass":return hits(cards,RETURNS)
		"double":return hits(cards,[71,72])
		"pinch","march","white","lion","ghost","join":return men if men.size()>=2 else []
		"rime","scale":return hits(cards,FROST)
		"hatch":return of_kind(men,"龙裔") if hits(cards,FROST) else []
		"blizzard":return hits(cards,CLOUD)
		"frost":return hits(cards,FROST+CLOUD)
		"soul","chime":return hits(cards,[83,84,87,113,114,206]) if men.size()>=2 else []
		"wick":return hits(cards,GHOSTS)
		"harbor":return hits(cards,GHOSTS) if men else []
		"whisper":return hits(cards,[85,86,88,115,207])
		"dust":return spells if spells.size()>=2 else []
		"lens":return spells
		"craft":return hits(cards,D.WEAPONS) if hits(cards,D.WEAPONS).size()>=2 else []
		"banner":return men if men.size()>=3 else []
		"torch","anchor","watch","settle","wall","light","surge","rage","clan","hunt":return men
		"trail":return spells+hits(cards,D.WEAPONS)
		"attune":return cards.filter(func(k):return D.CARDS[k].c<=3)
		"wake","scroll":return cards
		_:return []

static func eligible(cards,id):
	# These also work via the hero, shop or an encounter, without a card.
	return id in ["hunt","quiver","white","light","frost","veil","vow","valor","watch","attune","stone","salve","warm","afterglow","whisper","drum","howl","double"] or not sources(cards,id).is_empty()

static func shuffled(items,rng):
	var out=items.duplicate()
	for i in range(out.size()-1,0,-1):
		var j=rng.randi_range(0,i)
		var v=out[j]
		out[j]=out[i]
		out[i]=v
	return out

static func lane(r,cards):
	var best=-1
	var chosen=r.lane
	for i in 3:
		var path=F.path(r.race,i)
		var score=0
		for k in unique(cards):
			if k in path.pics or k in path.pack:score+=4
			elif k in path.initial and D.CARDS[k].race==r.race:score+=2
			elif k in path.opening+path.support+path.payoff:score+=1
		if score>best or (score==best and i==r.lane):
			chosen=i
			best=score
	return F.path(r.race,chosen)

static func unique(cards):
	var out=[]
	for k in cards:
		if k not in out:out.append(k)
	return out

static func ranked(r,cards,pool,pack,rng,kind):
	var path=lane(r,cards)
	var scores={}
	for id in shuffled(pool,rng):
		var links=unique(sources(cards+pack,id))
		if not links or (pack and not hits(links,pack)):continue
		var roots=unique(sources(cards,id))
		var score=mini(4,roots.size())+int(id in path.gift)
		if id in path.core:score+=6
		if kind=="basic" and id in F.UNIVERSAL:score+=2
		if kind!="basic" and id in F.EXCLUSIVE[r.race]:score+=3
		if kind=="gift" and id in path.gift:score+=8
		scores[id]=score
	var order=scores.keys()
	order.sort_custom(func(a,b):return scores[a]>scores[b])
	return order

static func packs(r,rng,kind):
	var cards=ids(r)
	var current=lane(r,cards)
	var pool=[]
	for i in 3:
		var p=F.path(r.race,i)
		var shared=unique(hits(cards,p.initial+p.pics+p.pack))
		var roots=shared.filter(func(k):return k in D.ARMY or k in D.BUILDINGS)
		var weight=mini(3,roots.size())+(5 if p.id==current.id else 0)
		var candidates=unique(p.pack+p.pics+p.opening+p.payoff)
		for k in shuffled(candidates,rng):
			var combo=[k]
			for other in shuffled(p.pack+p.pics,rng):
				if combo.size()==(3 if kind in ["basic","pair"] else 2):break
				if other not in combo:combo.append(other)
			if not hits(combo,D.ARMY):continue
			var score=weight*10+hits(combo,p.pack).size()*2-hits(combo,r.get("seen",[])).size()
			if not roots and not hits(cards,D.ARMY):score-=10
			pool.append([score,combo,p])
	pool.sort_custom(func(a,b):return a[0]>b[0])
	var main=pool[0][1]
	var road=pool[0][2]
	var pivots=[road.pivot]
	for i in 3:
		var next=F.path(r.race,i)
		if next.id!=road.id:pivots.append(next.pack.slice(0,2))
	var pivot=shuffled(pivots,rng).front()
	var responses=[road.answer,[24,182],[16,176],[15,100],[171,183]]
	if cards.filter(func(k):return D.CARDS[k].c<=2).size()<4:responses=[[4,89],[169,177]]
	var answer=shuffled(responses,rng).front()
	if kind in ["foreign","fusion"]:pivot=F.Roads.GUEST[r.foreign][int(kind=="fusion")]
	return [main.duplicate(),pivot.duplicate(),answer.duplicate()]
