extends RefCounted
## Each change is applied to a private copy. Only a verified save publishes it.
const F = preload("res://data/festival.gd")
const DB = F.DB
const Rules = preload("res://src/core/festival_rules.gd")
const G = preload("res://src/core/battle.gd")
const S = preload("res://data/festival_schedule.gd")
const Path = preload("res://src/app/hero_path.gd")
const LENGTHS = [3,5,8]
const PRICE = [2,4,6,3,5,4]
const COST = {"heal":3,"clean":3,"armor":2,"train":4,"forge":3,"study":4}
const PHASES = ["gift","road","battle","reward","boon","camp","report"]
const LANES = ["延续","转型","补强"]
const REGIONS = ["林中哨所","冰巢巡礼","火口盟书","渡口魂舟","王都演武","铸城旧轨","峡谷战阵","月镜双门"]

static func fresh():
	return {"version":1,"rev":0,"run":{},"heroes":{},"history":[]}

static func hero(book,race):
	return book.heroes.get(race,{"entries":0,"wins":0,"xp":0,"best":-1,"found":[],"lanes":[],"records":[]})

static func level(stats):
	return int(stats.xp>=1)+int(stats.xp>=4)+int(stats.xp>=10)

static func active(r):
	return r.cards.filter(func(c):return not c.bench)

static func valid(book):
	if not book is Dictionary or book.get("version")!=1 or not book.get("rev") is int or not book.get("run") is Dictionary: return false
	if not book.get("heroes") is Dictionary or not book.get("history") is Array: return false
	var r = book.run
	if r.is_empty(): return true
	if r.get("phase") not in PHASES or r.get("race") not in F.HERO or r.get("length") not in LENGTHS: return false
	if not Rules.valid(r.get("cards")) or r.cards.any(func(c):return not c.get("bench") is bool) or active(r).is_empty(): return false
	for key in ["next","seed","year","stage","lane","diff","hp","cap","coins","armor","rest"]:
		if not r.get(key) is int: return false
	for key in ["fights","signs","curses","route","journal","offers","market","initial","trail","visited","relics","follow"]:
		if not r.get(key) is Array: return false
	if r.stage<0 or r.stage>r.length or r.stage!=r.visited.size():return false
	if r.get("host") not in range(8) or r.get("choice") not in [0,1] or r.hp<0 or r.hp>r.cap:return false
	if r.phase!="report" and (r.stage>=r.length or r.hp<=0):return false
	if r.initial.size()!=10 or not r.initial.all(func(k):return k in DB.LIST):return false
	if r.phase=="battle" and not node_valid(r.get("matchup")):return false
	if r.phase in ["camp","road","battle","reward","boon"]:
		if r.choice>=r.route.size() or not r.route.all(node_valid) or not node_valid(r.get("side_trip")):return false
	if r.phase=="camp":
		if r.market.size()!=PRICE.size() or not r.market.all(func(k):return k==null or k in DB.LIST or k in F.SIGNS):return false
	if r.phase in ["gift","reward","boon"]:
		if r.offers.size()!=3:return false
		for item in r.offers:
			if r.phase=="reward":
				if not item is Array or item.is_empty() or not item.all(func(k):return k in DB.LIST):return false
			elif item not in F.SIGNS and item not in ["edition","scroll","supply"]:return false
	return r.lane in range(3) and r.diff in range(3) and r.coins>=0 and r.signs.all(func(t):return t in F.SIGNS) and r.curses.all(func(t):return t in F.CURSES)

static func node_valid(node):
	return node is Dictionary and node.get("rival") in range(8) and node.get("realm") in range(8) and node.get("lane") in range(3) and node.get("seed") is int

static func rng_for(r,stream):
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([r.seed,stream,r.fights.size(),r.stage])
	return rng

static func pick(rng,items):
	return items[rng.randi_range(0,items.size()-1)]

static func give(r,k,mod=0,bench=false):
	r.next += 1
	r.cards.append({"k":k,"id":r.next,"mod":mod,"bench":bench})

static func open(book,race,lane,length,diff,year,number):
	if not book.run.is_empty() or race not in F.HERO or length not in LENGTHS or diff not in range(3): return false
	if lane not in range(3) or lane>Path.level(book,race): return false
	var r = {"race":race,"lane":lane,"length":length,"diff":diff,"year":year,"seed":number,"stage":0,
		"next":0,"hp":30,"cap":30,"armor":0,"coins":0,"rest":0,"fights":[],"phase":"gift",
		"cards":[],"curses":[],"signs":[],"route":[],"journal":[],"initial":F.start(race,lane),
		"offers":[F.HERO[race][0],"torch","watch"],"market":[],"trail":[],"trial":false,"tried":false,
		"event":false,"choice":0,"follow":[],"branch":"","extra":0,"free":"","opened":false,"visited":[],"relics":[],"host":G.THEME_ART.find((year-16+5)%8),"foreign":(race+1+number%7)%8,"result":"","unlocked":""}
	for k in r.initial: give(r,k)
	book.run = r
	return true

static func final_stage(r):
	return r.stage==r.length-1

static func routes(r):
	var rng = rng_for(r,"venue")
	r.route = []
	var pool = range(8)
	pool.erase(r.host)
	for realm in r.visited:pool.erase(realm)
	if final_stage(r):pool=[r.host]
	for j in mini(2,pool.size()):
		var realm = pick(rng,pool)
		pool.erase(realm)
		var rival = G.THEME_ART[realm]
		if rival==r.race:
			rival=(rival+rng.randi_range(1,7))%8
			if j and rival==r.route[0].rival:rival=(r.race+1+(rival-r.race+7)%7)%8
		if j and rival==r.route[0].rival:
			rival=(rival+1)%8
			if rival==r.race:rival=(rival+1)%8
		r.route.append({"rival":rival,"realm":realm,"lane":rng.randi_range(0,2),"seed":rng.randi()})
	r.choice = 0
	var other = r.route.back().duplicate()
	other.rival=(r.race+1+rng.randi_range(0,6))%8
	other.realm=G.THEME_ART.find(other.rival)
	other.seed=hash([r.seed,"trial",r.stage])
	r.side_trip=other

static func tier(r):
	return 1+r.fights.size()+r.diff*2

static func enemy_signs(rank):
	var result = []
	for i in [2,4,6,8,10,12,14]:
		if rank>=i: result.append(["anchor","wall","trail","banner","watch","torch","oath"][i/2-1])
	return result

static func config(r):
	var foe = r.matchup
	var rank = tier(r)
	var road = F.path(foe.rival,foe.lane)
	var plan = road.opening + road.support + road.response + road.payoff
	var keys = [4,5,16,89]+road.opening.slice(0,4)+[road.pics[0],road.pics[1]]
	for i in mini(10,rank-1):
		keys.append(plan[(i*3+2)%plan.size()])
	var signs=enemy_signs(rank)
	var final=final_stage(r) and not r.trial
	var tower=not r.trial and ((r.length==5 and r.stage==2) or (r.length==8 and r.stage==3))
	if r.stage==r.length-2 and not r.trial:keys.append_array([5,8])
	if tower and r.length==8 and "banner" not in signs: signs.append("banner")
	var enemy = []
	for k in keys: enemy.append({"k":k,"id":enemy.size()+1,"mod":0})
	return {"cards":active(r),"enemy":enemy,"signs":r.signs,"foe_signs":signs,"final":final,"tower":tower,
		"curses":r.curses+(["ban"] if r.trial else []),"limit":6 if r.trial else 0,
		"hp":r.hp,"armor":r.armor,"cap":r.cap,"enemy_hp":mini(30,12+rank*2),"difficulty":rank}

static func start_fight(r,which):
	var trial = which==2
	if r.phase not in ["road","camp"]: return false
	if trial:
		if r.phase!="camp" or r.branch!="" or "trial" not in S.places(r) or r.tried:return false
		r.branch="trial"
		r.tried=true
		r.trail.append([r.stage,"trial",r.route[r.choice].realm])
	else:
		if which not in range(r.route.size()):return false
		if r.branch!="" and r.choice!=which:return false
		if r.phase=="camp" and r.branch=="":
			r.branch="camp"
			r.trail.append([r.stage,"camp",r.route[which].realm])
		r.choice=which
	r.trial=trial
	r.matchup = (r.side_trip if trial else r.route[which]).duplicate()
	r.phase = "battle"
	r.journal = []
	r.follow = []
	r.opened=false
	return true

static func sample(r,rng,candidates,avoid):
	var pool = []
	for k in candidates:
		if k in avoid: continue
		var owned = r.cards.filter(func(c):return c.k==k).size()
		var synergy=0
		for tag in r.signs:
			if k in F.LINK.get(tag,[]): synergy+=4
		var weight = maxi(1,9+synergy+mini(3,r.stage)-DB.CARDS[k].rank*2-2*owned)
		for j in weight: pool.append(k)
	return pick(rng,candidates if pool.is_empty() else pool)

static func offers(r):
	var rng = rng_for(r,"cards")
	var lane = F.lane_for(r)
	var own = F.path(r.race,lane)
	var shift = F.path(r.race,(lane+rng.randi_range(1,2))%3)
	var previous = r.get("seen",[])
	var links=[]
	for tag in r.signs: links.append_array(F.LINK.get(tag,[]).filter(func(k):return DB.allowed(k,r.race)))
	var carry = sample(r,rng,own.payoff+own.support+own.pics+links,previous)
	var pivot = sample(r,rng,shift.opening+shift.pics,[carry])
	var useful = [4,89,90,13,14] if active(r).filter(func(c):return DB.CARDS[c.k].c<=2).size()<4 else [15,16,22,24,5,23,100]
	var answer = sample(r,rng,useful+own.response,[pivot,carry])
	r.offers = [[carry,pick(rng,own.opening)],[pivot,pick(rng,shift.payoff)],[answer]]
	var kind=S.bonus(r)
	if kind in ["basic","pair"]:
		r.offers[0]=[own.pics[0],own.pics[1],pick(rng,own.payoff)]
		r.offers[2].append(pick(rng,[4,5,89]))
		if r.race==5:r.offers[0]=[153,71,154]
		if r.race==3:r.offers[0]=[121,123,61]
	if kind in ["treasure","legend","advanced"]:
		var link=F.LINK[F.HERO[r.race][0]]
		r.offers[0]=[pick(rng,link),own.pics[0]]
	if kind in ["foreign","fusion"]:
		var other=F.path(r.foreign,0)
		r.offers[1]=[other.pics[0],other.pics[1]] if kind=="foreign" else [other.pics[2],other.payoff[0]]
	if final_stage(r) and not r.trial:
		r.offers[2]=[16,24] if r.host in [4,5] else [15,22]
	r.seen = r.offers[0]+r.offers[1]+r.offers[2]

static func next_camp(r):
	r.phase = "camp"
	if r.trial:
		r.trial = false
		return
	r.event = false
	r.branch=""
	r.free=""
	r.extra = int(S.bonus(r) in ["pair","train"])
	r.tried = false
	r.rest = 1
	routes(r)
	var rng = rng_for(r,"market")
	var road = F.path(r.race,rng.randi_range(0,2))
	r.market = [pick(rng,road.opening),pick(rng,road.payoff),"banner",23,"trail",F.HERO[r.race][3]]
	if "banner" in r.signs: r.market[2] = F.HERO[r.race][3]
	if "trail" in r.signs:r.market[4]="watch" if "watch" not in r.signs else 16
	if r.length==3:r.market[4]=null;r.market[5]=null
	r.forge = pick(rng,road.support+road.payoff)

static func add_sign(r,id):
	if id not in r.signs: r.signs.append(id)

static func close(p,result):
	var b = p.saga
	var r = b.run
	if r.phase=="report": return false
	var h = hero(b,r.race).duplicate(true)
	if not h.has("relics"): h.relics=[]
	h.entries += 1
	if result=="夺冠":
		p.cups += 1
		h.wins += 1
		h.best = maxi(h.best,r.diff)
		var lane = F.lane_for(r)
		if lane not in h.lanes: h.lanes.append(lane)
	if not r.fights.is_empty() and result!="退赛" and (r.stage>0 or (r.fights[0].round>=3 and not r.fights[0].plays.is_empty())):
		for id in r.signs:
			if id not in h.found: h.found.append(id)
		for card in r.cards:
			if card.mod>=3 and F.title(card) not in h.relics:h.relics.append(F.title(card))
		for f in r.fights:
			if f.trial and f.win and "试炼者" not in h.records: h.records.append("试炼者")
		if result=="夺冠" and active(r).size()<=10 and "十牌冠军" not in h.records: h.records.append("十牌冠军")
	b.heroes[r.race] = h
	r.result = result
	r.phase = "report"
	r.journal.clear()
	r.follow.clear()
	b.history.append(r.duplicate(true))
	p.year += 1
	return true

static func settle(p,g,retreat=false):
	var r = p.saga.run
	if r.phase!="battle" or (g.winner<0 and not retreat): return false
	var win = g.winner==0 and not retreat and g.heroes[0].hp>0
	var f = r.matchup.duplicate()
	f.merge({"start":r.hp,"hp":maxi(0,g.heroes[0].hp),"win":win,"trial":r.trial,"round":g.round_number(),
		"plays":g.festival.plays.duplicate(),"log":g.festival.log.duplicate(),"reason":"撤退" if retreat else g.last,
		"rank":tier(r),"cards":active(r).duplicate(true),"signs":r.signs.duplicate(),"curses":r.curses.duplicate()})
	r.fights.append(f)
	r.hp = f.hp
	r.armor = 0
	r.curses.erase("weight")
	r.curses.erase("night")
	r.journal = []
	r.follow = []
	if not win:
		if not r.trial or r.hp<=0: return close(p,"落败")
		next_camp(r)
		return true
	if not r.trial:
		r.visited.append(f.realm)
		r.stage += 1
		if r.stage==r.length: return close(p,"夺冠")
	r.coins += 6 if r.trial else 4
	r.opened=false
	offers(r)
	r.phase = "reward"
	return true

# All controls carry the persisted revision so a double tap cannot apply to a new phase.
static func change(p,action,i=0,arg=0):
	var b = p.saga
	var r = b.run
	if r.is_empty(): return false
	if action=="leave" and r.phase!="report": return close(p,"退赛")
	if action=="again" and r.phase=="report":
		b.run = {}
		return true
	if action=="fight": return start_fight(r,i)
	if action=="chest" and r.phase=="reward" and not r.opened:
		r.opened=true
		return true
	if r.phase in ["gift","boon"] and action=="take" and i in range(r.offers.size()):
		var item = r.offers[i]
		if item=="edition": give(r,F.HERO[r.race][3],3)
		elif item=="scroll":give(r,23,4)
		elif item=="supply": r.coins += 3
		else: add_sign(r,item)
		if r.phase=="boon" and S.bonus(r) in ["treasure","fusion","trial"]: r.relics.append(item)
		if r.phase=="gift":
			r.phase = "road"
			routes(r)
		else: next_camp(r)
		return true
	if r.phase=="reward" and r.opened and action=="take" and i in range(4):
		var kind=S.bonus(r)
		if i==3: r.coins += 2
		else:
			for k in r.offers[i]: give(r,k,0,arg==1)
		var core=F.HERO[r.race][1]
		if kind=="pair" and i<3:
			var pair=[core,"banner","anchor"][i]
			add_sign(r,pair)
			r.relics.append(pair)
			next_camp(r)
		elif kind in ["train","foreign"]:
			next_camp(r)
		else:
			var pool=["trail","anchor","watch","torch","wall","banner","oath"]
			match kind:
				"pair","treasure": pool=[core,"banner","anchor","scroll","gear","lion"]
				"legend","advanced": pool=["oath","banner","torch","anchor","wall","watch"]
				"fusion":pool=[F.HERO[r.foreign][1],"scroll","banner","anchor","edition"]
				"trial":pool=["edition","scroll",core,"banner","anchor"]
			var options = pool.filter(func(id):return id not in r.signs)
			for fallback in ["edition","scroll","supply"]:
				if fallback not in options:options.append(fallback)
			r.offers=options.slice(0,3)
			r.phase="boon"
		return true
	if r.phase not in ["camp","road"]: return false
	if action=="route" and r.branch=="" and i in range(r.route.size()):
		r.choice=i
		return true
	if action=="branch" and r.phase=="camp" and r.branch=="" and i in S.places(r)+["camp"] and i!="trial":
		r.branch=i
		r.trail.append([r.stage,i,r.route[r.choice].realm])
		match i:
			"supply":r.free="supply"
			"smith":r.extra+=1
			"clinic":r.free="heal"
			"clean","forge","study":r.free=i
		return true
	if action=="supply" and r.free=="supply" and i in [0,1]:
		if i==0:give(r,89)
		else:r.coins+=2
		r.free=""
		return true
	var card = r.cards[i] if i in range(r.cards.size()) else {}
	if r.phase!="camp":return false
	if action in ["move","remove","swap"]:
		if card.is_empty(): return false
		if action=="swap":
			if arg not in range(r.cards.size()) or r.cards[arg].bench==card.bench: return false
			r.cards[arg].bench = card.bench
			card.bench = not card.bench
			return true
		if not card.bench and active(r).size()==1: return false
		if action=="move": card.bench = not card.bench
		else: r.cards.remove_at(i)
		return true
	if action=="buy" and r.branch=="market" and i in range(r.market.size()):
		var stock = r.market[i]
		if stock==null or r.coins<PRICE[i] or stock in r.signs: return false
		r.coins -= PRICE[i]
		if stock is String: add_sign(r,stock)
		else: give(r,stock,3 if i in [2,5] else (4 if i==3 else 0))
		r.market[i] = null
		return true
	if action=="event" and not r.event and r.branch in ["event","contract"]:
		match i:
			0:
				if r.cap<=8 or "scar" in r.curses or "oath" in r.signs: return false
				r.cap -= 4
				r.hp = mini(r.cap,r.hp)
				r.curses.append("scar")
				add_sign(r,"oath")
			1:
				if "weight" in r.curses: return false
				r.curses.append("weight")
				r.coins += 4
			2:
				var guest = F.guest(r)
				give(r,guest,3)
				if "night" not in r.curses: r.curses.append("night")
			3:
				var region=r.route[r.choice].realm
				var cost=F.REGION_PRICE[region]
				if cost in r.curses:return false
				give(r,F.REGION_CARD[region],2)
				r.curses.append(cost)
			_ : return false
		r.event = true
		r.trail.append([r.stage,i,r.route[r.choice].realm])
		return true
	var gift = r.free==action or (action=="train" and r.extra>0)
	if action not in COST or (not gift and r.rest==0 and r.coins<COST[action]): return false
	match action:
		"heal":
			if r.hp>=r.cap: return false
			r.hp = mini(r.cap,r.hp+8)
		"armor":
			if r.armor>0: return false
			r.armor=5
		"train":
			if card.is_empty() or card.mod!=0 or arg not in [1,2]: return false
			card.mod=arg
		"forge":
			if card.is_empty() or r.forge<0: return false
			card.k=r.forge
			card.id=r.next+1
			r.next+=1
			card.mod=0
			r.forge=-1
		"clean":
			if i not in range(r.curses.size()): return false
			if r.curses.pop_at(i)=="scar":
				r.cap+=4
				r.signs.erase("oath")
		"study":
			var relic=F.HERO[r.race][1]
			if relic in r.signs:
				if not gift:return false
				give(r,F.HERO[r.race][3],3)
			else:add_sign(r,relic)
	if gift:
		if action=="train":r.extra-=1
		else:r.free=""
	elif r.rest>0: r.rest-=1
	else: r.coins-=COST[action]
	return true
