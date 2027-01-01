extends RefCounted
## Each change is applied to a private copy. Only a verified save publishes it.
const Contracts=preload("res://src/app/festival_contracts.gd")
const F = preload("res://data/festival.gd")
const DB = F.DB
const Items=F.Items
const Prayers=F.Prayers
const Rules = preload("res://src/core/festival_rules.gd")
const G = preload("res://src/core/battle.gd")
const S = preload("res://data/festival_schedule.gd")
const Path = preload("res://src/app/hero_path.gd")
const LENGTHS = [3,5,8]
const Camp=preload("res://src/app/festival_camp.gd")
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

static func acquire(r,id):
	if id not in F.RELICS or id in r.relics:return false
	r.relics.append(id)
	if r.slots.size()<3:r.slots.append(id)
	return true

static func upgrade(book):
	if not book is Dictionary or book.get("version")!=1:return
	var r=book.get("run")
	if not r is Dictionary or r.is_empty() or not r.get("signs") is Array:return
	if not r.get("cards") is Array or not r.get("stage") is int or not r.get("seed") is int or r.get("race") not in F.ROSTER:return
	Camp.migrate(r)
	S.Map.migrate(r,S.PLAN,S.NAMES)
	if r.get("rules",1)==3 and not r.has("terms"):r.terms={}
	if r.has("slots"):return
	# Keep a previous battle's exact rules for one deterministic replay.
	if r.get("phase")=="battle":r.legacy_signs=r.signs.duplicate()
	r.slots=[]
	r.relics=[]
	for id in r.signs.duplicate():
		if id in F.RELICS:
			acquire(r,id)
			r.signs.erase(id)
	# A previously obtained march order remains a single playable card.
	r.penalty="burden"
	r.trophy="scroll"

static func valid(book):
	if not book is Dictionary or book.get("version")!=1 or not book.get("rev") is int or not book.get("run") is Dictionary: return false
	if not book.get("heroes") is Dictionary or not book.get("history") is Array: return false
	var r = book.run
	if r.is_empty(): return true
	if r.get("phase") not in PHASES or r.get("race") not in F.HERO or r.get("length") not in LENGTHS: return false
	if not Rules.valid(r.get("cards")) or r.cards.any(func(c):return not c.get("bench") is bool) or active(r).is_empty(): return false
	if not r.get("slots") is Array or not r.get("relics") is Array or r.slots.size()>3:return false
	for id in r.slots:
		if id not in r.relics or r.slots.count(id)!=1:return false
	for id in r.relics:
		if id not in F.RELICS or r.relics.count(id)!=1:return false
	for key in ["next","seed","year","stage","lane","diff","hp","cap","coins","armor","prepared","potions"]:
		if not r.get(key) is int: return false
	for key in ["fights","signs","curses","route","journal","offers","market","initial","trail","visited","relics","follow"]:
		if not r.get(key) is Array: return false
	if r.stage<0 or r.stage>r.length or r.stage!=r.visited.size():return false
	if r.get("host") not in range(8) or r.get("choice") not in [0,1] or r.hp<0 or r.hp>r.cap:return false
	if r.phase!="report" and (r.stage>=r.length or r.hp<=0):return false
	if not S.Map.valid(r,S.NAMES):return false
	if r.initial.size()!=10 or not r.initial.all(func(k):return k in DB.LIST):return false
	if r.get("rules",1)>=3:
		if not r.get("terms") is Dictionary or not r.get("dark") is Dictionary or not r.get("locks") is Dictionary or not r.get("contracts") is Array:return false
		if r.dark and (r.dark.get("tier") not in range(3) or not r.dark.get("list") is Array or r.dark.list.size()!=3):return false
		if not Contracts.valid(r):return false
		if F.Hex.count(r.curses)>5 or r.curses.filter(func(id):return id in F.Hex.TEMP).size()>2:return false
	if r.phase=="battle" and not node_valid(r.get("matchup")):return false
	if r.phase in ["camp","road","battle","reward","boon"]:
		if r.choice>=r.route.size() or not r.route.all(node_valid) or not node_valid(r.get("side_trip")):return false
	if r.get("activity") not in ["","legacy"]+Camp.ACTIONS or r.get("grant") not in [""]+Camp.GIFTS.values():return false
	if r.potions<0 or (r.prepared!=-1 and not active(r).any(func(card):return card.id==r.prepared)):return false
	if r.phase=="camp":
		if not r.get("stop_closed",false) is bool:return false
		if not r.get("cart") is Array or r.cart.size()!=4 or r.get("visitor") not in range(-1,12):return false
		if not r.cart.all(func(k):return k==null or k in DB.LIST or k in Camp.GOODS):return false
		if r.market.size()!=6 or not r.market.all(func(k):return k==null or k in DB.LIST or k in F.SIGNS):return false
	if r.phase in ["gift","reward","boon"]:
		if r.offers.size()!=3:return false
		for item in r.offers:
			if r.phase=="reward":
				if not item is Array or item.is_empty() or not item.all(func(k):return k in DB.LIST):return false
			elif item not in F.SIGNS and item not in ["edition","scroll","supply"]:return false
	return r.lane in range(3) and r.diff in range(3) and r.coins>=0 and r.signs.all(func(t):return t in F.BLESSINGS) and r.curses.all(func(t):return t in F.CURSES)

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
	var r = {"rules":3,"race":race,"lane":lane,"length":length,"diff":diff,"year":year,"seed":number,"stage":0,
		"next":0,"hp":30,"cap":30,"armor":0,"coins":0,"fights":[],"phase":"gift",
		"cards":[],"curses":[],"signs":[],"route":[],"journal":[],"initial":F.start(race,lane),
		"offers":[F.HERO[race][0],"torch","watch"],"market":[],"trail":[],"trial":false,"tried":false,
		"event":false,"choice":0,"follow":[],"branch":"","opened":false,"visited":[],"relics":[],"slots":[],"penalty":"burden","trophy":"scroll","host":G.THEME_ART.find((year-16+5)%8),"foreign":(race+1+number%7)%8,"result":"","unlocked":""}
	Camp.defaults(r)
	r.atlas=S.Map.generate(r,S.PLAN)
	Contracts.fresh(r)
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

const CHALLENGE_MERIT=3

# The final awards the crown instead of the regular chest and merit.
static func base_merit(r,kind):
	if kind=="final":return 0
	return (6 if kind=="trial" else 4)-int("debt" in r.curses)-int("debt" in r.get("terms",{}))

static func enemy_signs(rank):
	var result = []
	for i in [2,4,6,8,10,12,14]:
		if rank>=i: result.append(["counterguard","wall","trail","vanguard","watch","torch","oath"][i/2-1])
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
	if tower and r.length==8 and "vanguard" not in signs: signs.append("vanguard")
	var enemy = []
	for k in keys: enemy.append({"k":k,"id":enemy.size()+1,"mod":0})
	if r.has("legacy_signs"):
		signs=signs.map(func(a):return {"counterguard":"anchor","vanguard":"banner"}.get(a,a))
	var challenge=[F.Hex.BAN.keys()[foe.realm]] if r.get("challenge",false) and not r.trial else []
	return {"terms":r.get("terms",{}).duplicate(),"purged":r.get("purged",0),"rules":r.get("rules",1),"reserve":r.cards.filter(func(c):return c.bench),"cards":active(r),"enemy":enemy,"prepared":r.prepared,"potions":r.potions,"boosted":r.boosted,"slots":[] if r.has("legacy_signs") else r.slots,"legacy":r.has("legacy_signs"),"signs":r.get("legacy_signs",r.signs),"foe_signs":signs,"final":final,"tower":tower,
		"curses":r.curses+challenge+(["ban"] if r.trial else []),"limit":6 if r.trial else 0,
		"hp":r.hp,"armor":r.armor,"cap":r.cap,"enemy_hp":Rules.enemy_hp(rank),"difficulty":rank}

static func start_fight(r,which):
	var trial = which==2
	if r.phase not in ["road","camp"] or r.grant!="" or (r.activity=="prepare" and r.prepared<0): return false
	if trial:
		if r.phase!="camp" or r.branch!="" or "trial" not in S.places(r) or r.tried:return false
		S.Map.enter(r,"trial")
		r.branch="trial"
		r.tried=true
		r.trail.append([r.stage,"trial",r.route[r.choice].realm])
	else:
		if which not in range(r.route.size()):return false
		if r.phase=="camp" and r.branch=="":return false
		if which not in S.Map.next(r.atlas):return false
		if which!=r.choice and r.has("challenge"):r.challenge=false
		r.atlas.path.append(which)
		r.choice=which
	if r.get("rules",1)>=3:r.dark={}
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
		for tag in r.signs+r.slots:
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
	for tag in r.signs+r.slots: links.append_array(F.LINK.get(tag,[]).filter(func(k):return DB.allowed(k,r.race)))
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
	if r.fights and r.fights.back().get("win",false):Contracts.schedule(r,r.trial)
	if r.trial:
		r.trial = false
		return
	r.event = false
	r.branch=""
	r.erase("stop_closed")
	r.activity=""
	r.grant="train" if S.bonus(r) in ["pair","train"] else ""
	r.tried = false
	r.stargaze=[]
	routes(r)
	var rng = rng_for(r,"market")
	var road = F.path(r.race,rng.randi_range(0,2))
	var extra=available(r,Items.SPECIAL[r.race]+Items.GENERAL+[Items.LOCAL[r.visited.back()]])
	var treasure=pick(rng,extra) if extra else "supply"
	extra.erase(treasure)
	var blessing=pick(rng,available(r,Prayers.COMMON+Prayers.CAMP+Prayers.HERO[r.race]))
	r.market=[pick(rng,road.opening),pick(rng,road.payoff),treasure,pick(rng,extra) if extra else 23,blessing,F.HERO[r.race][3]]
	r.penalty=pick(rng,Items.PRICES.keys().filter(func(id):return id not in r.curses))
	r.trophy=pick(rng,extra) if extra else "scroll"
	var rare=DB.LIST.filter(func(k):return DB.allowed(k,r.race) and DB.CARDS[k].rank>=2)
	r.market[0]=pick(rng,rare)
	r.market[1]=pick(rng,F.path(r.foreign,r.lane).payoff)
	r.forge = pick(rng,road.support+road.payoff)
	Camp.stock(r)
	if r.has("bargain"):r.bargain={}

static func available(r,pool):
	var result=[]
	for id in pool:
		if id=="accord" and r.get("rules",1)>=2:
			var enabled=false
			for race in 8:
				if race!=r.race and Items.SPECIAL[race].any(func(a):return a in r.relics) and r.cards.any(func(c):return DB.CARDS[c.k].race==race):enabled=true
			if not enabled:continue
		if id not in r.relics and id not in r.signs and id not in result:result.append(id)
	return result

static func price(r,i):
	return Camp.price(r,i)

static func add_sign(r,id):
	if id in F.RELICS:acquire(r,id)
	elif id in F.BLESSINGS and id not in r.signs:r.signs.append(id)

static func bonuses(r,kind):
	var rng=rng_for(r,"boon")
	var region=r.fights.back().realm
	var core=Items.SPECIAL[r.race][0]
	var other=pick(rng,Items.SPECIAL[r.race].slice(1))
	var local=Items.LOCAL[region]
	var relic=pick(rng,Items.GENERAL)
	var owned=pick(rng,Prayers.HERO[r.race])
	var shared=pick(rng,Prayers.COMMON+Prayers.CAMP+["trail","torch","watch"])
	var prayer=Prayers.REGION[region]
	var pool=[owned,shared,prayer]+Prayers.HERO[r.race]+Prayers.COMMON
	match kind:
		"pair":pool=[core,"banner","anchor"]
		"treasure":pool=[core,other,relic,local]+Items.SPECIAL[r.race]+Items.GENERAL
		"advanced","legend":pool=[owned,local,shared,other,prayer]+pool
		"fusion":pool=[Items.SPECIAL[r.foreign][0],other,local]+Items.SPECIAL[r.foreign]+Items.GENERAL
		"trial":pool=["edition",local,other,core,relic]+Items.GENERAL
	return available(r,pool+["edition","supply","scroll"]).slice(0,3)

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
		for id in r.signs+r.relics+r.curses+r.get("contracts",[]).map(func(entry):return entry[3]):
			if id not in h.found: h.found.append(id)
		for f in r.fights:
			for id in f.get("conditions",f.curses+(["ban"] if f.trial else [])):
				if id not in h.found:h.found.append(id)
		for card in r.cards:
			if card.mod in [3,4] and F.title(card) not in h.relics:h.relics.append(F.title(card))
		for f in r.fights:
			if f.trial and f.win and "试炼者" not in h.records: h.records.append("试炼者")
		if result=="夺冠" and active(r).size()<=10 and "十牌冠军" not in h.records: h.records.append("十牌冠军")
	b.heroes[r.race] = h
	r.result = result
	Contracts.report(r,h)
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
		"slots":g.festival.slots.duplicate(),"uses":g.festival.uses.duplicate(),"relics":r.relics.duplicate(),"rank":tier(r),"cards":active(r).duplicate(true),"signs":r.signs.duplicate(),"curses":r.curses.duplicate()})
	f.initial_uses={}
	for id in f.slots:f.initial_uses[id]=(F.RELICS if g.festival.has("v") else Items.RELICS)[id][2]+int(id==r.boosted)
	f.prepared=r.prepared
	f.potions=r.potions-g.festival.potions
	r.potions=g.festival.potions
	r.boosted=""
	r.prepared=-1
	if g.Hex.active(g):
		f.hex_damage=g.festival.v.hex.damage
		f.conditions=g.festival.v.hex.all.duplicate()
		if r.challenge and not r.trial:
			if win:r.coins+=CHALLENGE_MERIT
			r.challenge=false
	r.fights.append(f)
	r.hp = f.hp
	r.armor = 0
	r.erase("legacy_signs")
	for id in F.Hex.TEMP:
		r.curses.erase(id)
		if r.has("terms"):r.terms.erase(id)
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
	r.coins += base_merit(r,S.bonus(r))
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
	if action=="forbidden" and Path.level(b,r.race)>=2:return Contracts.legacy(r)
	if action=="bargain" and not Camp.here(r,"market"):return false
	if action in ["unlock","pledge","refuse","bargain"]:return Contracts.resolve(r,action,i)
	if action=="restart_fight" and r.phase=="battle":
		# Retain the opponent, seed and pre-fight loadout. Only replayed actions reset.
		r.journal.clear()
		r.follow.clear()
		return true
	if action=="challenge" and r.get("rules",1)>=3 and (r.phase=="road" or (r.phase=="camp" and r.branch!="")) and i==r.choice:
		r.challenge=not r.challenge
		return true
	if action=="fight": return start_fight(r,i)
	if action=="chest" and r.phase=="reward" and not r.opened:
		r.opened=true
		return true
	if r.phase in ["gift","boon"] and action=="take" and i in range(r.offers.size()):
		var item = r.offers[i]
		if item=="edition": give(r,F.HERO[r.race][3],3)
		elif item=="supply": r.coins += 3
		else: add_sign(r,item)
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
			next_camp(r)
		elif kind in ["train","foreign"]:
			next_camp(r)
		else:
			r.offers=bonuses(r,kind)
			r.phase="boon"
		return true
	if r.phase not in ["camp","road"]: return false
	if action=="pass_grant" and r.phase=="camp" and r.grant!="":
		r.grant=""
		return true
	if action=="route" and r.grant=="" and (r.phase=="road" or r.branch!="") and i in range(r.route.size()) and i in S.Map.next(r.atlas):
		if r.has("challenge") and i!=r.choice:r.challenge=false
		r.choice=i
		if r.branch!="" and r.trail and r.trail.back().size()>=3 and r.trail.back()[0]==r.stage:
			r.trail.back()[2]=r.route[i].realm
		return true
	if action=="branch" and r.phase=="camp" and r.grant=="" and r.branch=="" and i in S.places(r) and i!="trial":
		S.Map.enter(r,i)
		r.branch=i
		if r.has("dark"):r.dark={}
		if i=="market":Contracts.merchant(r)
		r.trail.append([r.stage,i,r.route[r.choice].realm])
		r.grant=Camp.GIFTS.get(i,"")
		if r.grant=="heal" and r.hp==r.cap:r.grant="supply"
		if (i=="clean" and r.curses.is_empty()) or (i=="smith" and not r.cards.any(func(c):return c.mod==0)):
			r.grant="supply"
		return true
	if r.phase!="camp":return false
	if action in Camp.ACTIONS+["forge","study","supply"]:return Camp.service(r,action,i,arg)
	if not Camp.ready(r):return false
	if action=="leave_stop":
		if not (Camp.here(r,"camp") or Camp.here(r,"market")):return false
		if r.activity=="prepare" and r.prepared<0:return false
		r.stop_closed=true
		return true
	if action=="visit":
		if not Camp.here(r,"camp"):return false
		if not Camp.exchange(r,i,arg):return false
		if r.visitor==1 and r.stage+1<r.length:
			var next=r.duplicate(true)
			next.visited.append(next.route[next.choice].realm)
			next.stage+=1
			next.fights.append({})
			routes(next)
			r.stargaze.append(next.route[0])
		return true
	var card = r.cards[i] if i in range(r.cards.size()) else {}
	if action in ["move","remove","swap"]:
		if card.is_empty(): return false
		if action=="swap":
			if arg not in range(r.cards.size()) or r.cards[arg].bench==card.bench: return false
			r.cards[arg].bench = card.bench
			card.bench = not card.bench
			Camp.purge_selection(r)
			return true
		if not card.bench and active(r).size()==1: return false
		if action=="move": card.bench = not card.bench
		else: r.cards.remove_at(i)
		Camp.purge_selection(r)
		return true
	if action=="equip" and i in range(r.relics.size()):
		var id=r.relics[i]
		if id in r.slots:r.slots.erase(id)
		elif r.slots.size()<3:r.slots.append(id)
		elif arg in range(3):r.slots[arg]=id
		else:return false
		return true
	if action=="buy" and i in range(10):
		if not Camp.here(r,"market"):return false
		var shelf=r.cart if i>=6 else r.market
		var index=i-6 if i>=6 else i
		var stock=shelf[index]
		if stock==null or r.coins<price(r,i) or stock in r.signs or stock in r.relics:return false
		if stock is String and stock=="forge":
			if arg not in range(r.cards.size()) or r.forge<0:return false
			Camp.recast(r,arg,r.forge)
			r.forge=-1
		elif stock is String and stock=="flask":r.potions+=1
		elif stock is String:add_sign(r,stock)
		else:give(r,stock,3 if i in [2,5] else (4 if i==3 else 0))
		r.coins-=price(r,i)
		shelf[index]=null
		return true
	if action=="pact":return Contracts.sign(r,i,arg)
	if action=="event" and not r.event and r.branch in ["event","contract"]:
		if r.get("rules",1)>=3 and i in range(5):
			var cost_id=["scar","weight","night",F.REGION_PRICE[r.route[r.choice].realm],r.penalty][i]
			if not F.Hex.allowed(r,cost_id):return false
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
			4:
				if r.penalty in r.curses or r.trophy in r.relics:return false
				r.curses.append(r.penalty)
				acquire(r,r.trophy)
			_ : return false
		if r.get("rules",1)>=3:r.contracts.append([r.stage,"契约",str(i),r.curses.back(),0])
		r.event = true
		r.trail.append([r.stage,i,r.route[r.choice].realm])
		return true
	return false
