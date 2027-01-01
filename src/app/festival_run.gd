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
const REGIONS = ["林中哨所","冰巢巡礼","火口盟书","渡口魂舟","王都演武","铸城旧轨","峡谷战阵","月镜双门"]

static func fresh():
	return {"version":1,"rev":0,"run":{},"heroes":{},"history":[]}

static func hero(book,race):
	return book.heroes.get(race,{"entries":0,"wins":0,"xp":0,"best":-1,"found":[],"lanes":[],"records":[]})

static func level(stats):
	return int(stats.xp>=1)+int(stats.xp>=4)+int(stats.xp>=10)

static func active(r):
	# Archived results and an old battle journal retain the cards actually played.
	return r.cards.filter(func(c):return not c.get("bench",false))

static func merge_old_deck(r):
	if r.get("slots") is Array:r.slots=[]
	for card in r.cards:
		if card is Dictionary:card.erase("bench")

static func acquire(r,id):
	if id not in F.RELICS or id in r.relics:return false
	r.relics.append(id)
	return true

static func upgrade(book):
	if not book is Dictionary or book.get("version")!=1:return
	var r=book.get("run")
	if not r is Dictionary or r.is_empty() or not r.get("signs") is Array:return
	# Old saves could be sitting on the duplicate withdrawal report.
	if r.get("phase")=="report" and r.get("result")=="退赛" and book.get("history") is Array and not book.history.is_empty() and book.history.back()==r:
		book.run={}
		return
	if not r.get("cards") is Array or not r.get("stage") is int or not r.get("seed") is int or r.get("race") not in F.ROSTER:return
	if r.get("phase")!="report" and not (r.get("phase")=="battle" and (r.get("journal",[]) or r.get("follow",[]))):
		merge_old_deck(r)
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
	if not Rules.valid(r.get("cards")) or r.cards.any(func(c):return not c.get("bench",false) is bool) or active(r).is_empty(): return false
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
		if r.has("paired"):
			if r.phase!="reward" or not r.paired is Array or r.paired.size()!=3:return false
			for id in r.paired:
				if id=="supply":continue
				if r.paired.count(id)>1:return false
				if id!="edition" and (id not in F.pool(r.race) or id in r.relics or id in r.signs):return false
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

static func give(r,k,mod=0):
	r.next += 1
	r.cards.append({"k":k,"id":r.next,"mod":mod})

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
	r.offers=bonuses(r,"gift")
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
	var config_data={"terms":r.get("terms",{}).duplicate(),"purged":r.get("purged",0),"rules":r.get("rules",1),"cards":active(r),"enemy":enemy,"prepared":r.prepared,"potions":r.potions,"boosted":r.boosted,"slots":[] if r.has("legacy_signs") else r.slots,"legacy":r.has("legacy_signs"),"signs":r.get("legacy_signs",r.signs),"foe_signs":signs,"final":final,"tower":tower,
		"curses":r.curses+challenge+(["ban"] if r.trial else []),"limit":6 if r.trial else 0,
		"hp":r.hp,"armor":r.armor,"cap":r.cap,"enemy_hp":Rules.enemy_hp(rank),"difficulty":rank}
	# Only an unfinished replay can still refer to the former reserve.
	if r.cards.any(func(c):return c.has("bench")):
		config_data.reserve=r.cards.filter(func(c):return c.get("bench",false))
	elif not config_data.legacy:
		config_data.treasures=r.relics.duplicate()
		config_data.slots=[]
	if r.curses:config_data.deals=F.bindings(r)
	return config_data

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
		for tag in F.treasures(r):
			if k in F.LINK.get(tag,[]): synergy+=4
		var weight = maxi(1,9+synergy+mini(3,r.stage)-DB.CARDS[k].rank*2-2*owned)
		for j in weight: pool.append(k)
	return pick(rng,candidates if pool.is_empty() else pool)

const Rewards=preload("res://src/app/festival_rewards.gd")

static func offers(r):
	var rng=rng_for(r,"cards")
	var kind=S.bonus(r)
	r.erase("paired")
	r.offers=Rewards.packs(r,rng,kind)
	if kind=="pair":
		r.paired=pair_items(r)
	r.seen=r.offers[0]+r.offers[1]+r.offers[2]

static func pair_items(r):
	var cards=Rewards.ids(r)
	var rng=rng_for(r,"pair")
	var taken=[]
	var direct=false
	for pack in r.offers:
		var trial=r.duplicate(true)
		for k in pack:give(trial,k)
		var pool=available(trial,F.pool(r.race)).filter(func(id):return id not in taken)
		var ranked=Rewards.ranked(r,cards,pool,pack,rng,"pair")
		if ranked:direct=true
		else:ranked=Rewards.ranked(r,cards+pack,pool,[],rng,"pair")
		if not ranked:ranked=Rewards.shuffled(pool,rng)
		taken.append(ranked[0] if ranked else "supply")
	if not direct:
		# None of the remaining items links to a new card. Keep one
		# inheritance instead of treating an unrelated item as a match.
		var slot=taken.find("supply")
		taken[slot if slot>=0 else 0]="edition"
	return taken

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
	var stock=draw_items(r,rng,3,[],true)
	r.market=[pick(rng,road.opening),pick(rng,road.payoff),stock[0],stock[1],stock[2],F.HERO[r.race][3]]
	r.penalty=pick(rng,Items.PRICES.keys().filter(func(id):return id not in r.curses))
	var extra=available(r,F.pool(r.race)).filter(func(id):return id in F.RELICS)
	r.trophy=pick(rng,extra) if extra else "scroll"
	var rare=DB.LIST.filter(func(k):return DB.allowed(k,r.race) and DB.CARDS[k].rank>=2)
	for i in [2,3,4]:
		if r.market[i]=="supply":r.market[i]=null
	r.market[0]=pick(rng,rare)
	r.market[1]=pick(rng,F.path(r.foreign,r.lane).payoff)
	r.forge = pick(rng,road.support+road.payoff)
	Camp.stock(r)
	if r.has("bargain"):r.bargain={}

static func available(r,pool,market=false):
	var result=[]
	for id in pool:
		if id not in F.EXCLUSIVE[r.race] and id not in F.UNIVERSAL:continue
		if id in ["warm","afterglow"] and r.has("atlas"):
			var places=["camp","clinic"] if id=="warm" else ["camp"]
			if not S.Map.reachable(r.atlas,places,r.stage-1 if market else -1):continue
		if not Rewards.eligible(Rewards.ids(r),id):continue
		if id in ["dust","lens"] and not r.cards.any(func(c):return c.k in DB.SPELLS):continue
		if id not in r.relics and id not in r.signs and id not in result:result.append(id)
	return result

static func price(r,i):
	return Camp.price(r,i)

static func add_sign(r,id):
	if id in F.RELICS:acquire(r,id)
	elif id in F.BLESSINGS and id not in r.signs:r.signs.append(id)

# Mix a class-specific option with shared options. The seed and already
# owned items determine every pick, including the preview of a paired pack.
static func draw_items(r,rng,count,priority=[],market=false):
	var own=available(r,F.EXCLUSIVE[r.race])
	var shared=available(r,F.UNIVERSAL,market)
	var result=[]
	for id in priority:
		if id in own or id in shared or id=="edition":
			result.append(id)
			own.erase(id)
			shared.erase(id)
	for source in [own,shared]:
		if result.size()<count and source:
			result.append(source.pop_at(rng.randi_range(0,source.size()-1)))
	var rest=own+shared
	while result.size()<count and rest:
		result.append(rest.pop_at(rng.randi_range(0,rest.size()-1)))
	# Only possible with an exceptionally full collection.
	while result.size()<count:result.append("supply")
	return result

static func bonuses(r,kind):
	if kind=="pair" and r.has("paired"):return r.paired.duplicate()
	var rng=rng_for(r,kind)
	var cards=Rewards.ids(r)
	var pool=available(r,F.pool(r.race))
	var ranked=Rewards.ranked(r,cards,pool,[],rng,kind)
	var preferred=[]
	if kind=="trial":preferred.append("edition")
	if ranked:
		preferred.append(ranked.front())
		var path=Rewards.lane(r,cards)
		var mix=Rewards.shuffled(path.gift+path.core,rng)
		for id in mix:
			if id in pool and id not in preferred:
				preferred.append(id)
				break
	elif not preferred:
		# The rare inheritance is a playable companion even if every item is owned.
		preferred.append("edition")
	var result=draw_items(r,rng,3,preferred)
	return result if kind=="trial" else Rewards.shuffled(result,rng)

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
	merge_old_deck(r)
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
	if action=="leave":
		if not close(p,"退赛"):return false
		# The archived copy and the next signup belong to the same save.
		b.run = {}
		return true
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
		r.erase("legacy_signs")
		merge_old_deck(r)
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
		var paired=bonuses(r,"pair") if kind=="pair" else []
		r.erase("paired")
		if i==3: r.coins += 2
		else:
			for k in r.offers[i]: give(r,k)
		if kind=="pair" and i<3:
			var pair=paired[i]
			if pair=="supply":r.coins+=3
			elif pair=="edition":give(r,F.HERO[r.race][3],3)
			else:add_sign(r,pair)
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
	if action=="remove":
		if i not in range(r.cards.size()) or r.cards.size()==1:return false
		r.cards.remove_at(i)
		Camp.purge_selection(r)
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
		if r.get("rules",1)>=3:
			var item="oath" if i==0 else r.trophy if i==4 else ""
			var label=F.SIGNS[item][0] if item else "战勋 +4" if i==1 else F.title(r.cards.back())
			r.contracts.append([r.stage,"契约",label,r.curses.back(),0,item])
		r.event = true
		r.trail.append([r.stage,i,r.route[r.choice].realm])
		return true
	return false
