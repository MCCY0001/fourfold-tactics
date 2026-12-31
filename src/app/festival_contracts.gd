extends RefCounted
## A sealed layer stores the entire offer. Opening it reveals information only.
const F=preload("res://data/festival.gd")
const X=F.Hex
const D=F.DB
const NAMES=["幽影宝箱","噬魂宝箱","深渊宝箱"]
const TYPES=["血咒","拥咒","净化","转咒"]

static func fresh(r):
	r.merge({"terms":{},"dark":{},"locks":{},"purged":0,"contracts":[],"depths":0,"bargain":{},"challenge":false,"feats":[],"forbidden":false})

static func rng_for(r,key):
	var gen=RandomNumberGenerator.new()
	gen.seed=hash([r.seed,key,r.stage,r.fights.size()])
	return gen

static func pick(rng,pool):
	return pool[rng.randi_range(0,pool.size()-1)]

static func risks(r,temporary,rich=false):
	var ids=F.CURSES.keys().filter(func(key):return X.allowed(r,key) and key!="scar" and (key in X.TEMP)==temporary)
	if r.slots.size()<3:ids.erase("seal")
	if not r.slots:
		ids.erase("silence")
		ids.erase("toll")
	if not r.armor:ids.erase("rust")
	if r.stage>=r.length-1:
		ids.erase("debt")
		if rich:ids.erase("levy")
	if not r.cards.any(func(a):return a.k in D.WEAPONS):ids.erase("crack")
	if not r.cards.any(func(a):return a.mod!=0):ids.erase("erosion")
	return ids

static func deal(r,quality,rng,index,exclude):
	var options=risks(r,quality==0,quality==2)
	if not options:return {}
	var cost=pick(rng,options)
	var id=""
	var arg=0
	var label=""
	var signs=X.SIGNS.keys().filter(func(k):return k not in r.signs and k not in exclude)
	var held=X.count(r.curses)+int(quality>0)
	if not held:signs=signs.filter(func(key):return key not in ["favor","wisdom","walker","crown","malice","breakpin","reborn","water","clearheart"])
	if held+maxi(0,r.length-1-r.stage)<4:signs.erase("crown")
	if held+maxi(0,r.length-1-r.stage)<3:signs.erase("walker")
	if r.stage>=r.length-1:
		if held==0:signs.erase("wash")
		if held+r.purged<2:signs.erase("clearheart")
		if r.purged>0:signs.erase("reborn")
	var relics=(X.RELICS.keys()+F.Items.SPECIAL[r.race]).filter(func(k):return k not in r.relics and k not in exclude)
	if quality==2:
		var legends=[F.HERO[r.race][1]]+X.RELICS.keys()+[F.Items.LOCAL[r.visited.back()]]
		legends=legends.filter(func(k):return k not in r.relics and k not in exclude)
		if legends:relics=legends
		var focus=["redsong","convert","walker","crown","reborn","clearheart","breakpin","transfer"].filter(func(k):return k in signs)
		if focus:signs=focus
	if quality and "censer" in relics and cost in ["debt","levy","sorrow"] and not r.curses.any(func(k):return X.permanent(k) and k not in ["debt","levy","sorrow"]):relics.erase("censer")
	if quality and index==0 and relics:
		id=pick(rng,relics)
	elif (index==1 or (quality>0 and index==2)) and signs:
		id=pick(rng,signs)
	elif index==2:
		var targets=r.cards.filter(func(a):return a.mod==0 and not a.has("rite"))
		if targets:
			var card=pick(rng,targets)
			var mods=[18,19,20,22]
			if card.k in D.ARMY:mods.append(21)
			if card.k in D.SPELLS:mods.append(23)
			arg=[card.id,pick(rng,mods)]
			id="seal_card"
			label=D.CARDS[card.k].n+" · "+F.BRANCH[arg[1]]
		else:
			id="coins"
			arg=6
			label="战勋 +6"
	else:
		id="rite"
		arg=rng.randi_range(0,7)
		label=X.CARDS[arg][1]
	return {"id":id,"arg":arg,"cost":cost,"label":label if label else F.SIGNS[id][0]}

static func schedule(r,trial):
	if r.get("rules",1)<3 or r.dark:return
	var guaranteed_stages={3:[1],5:[1,3],8:[1,3,5]}[r.length]
	var reserved=guaranteed_stages.filter(func(stage):return stage>r.stage).size()
	if r.depths+reserved>={3:2,5:3,8:5}[r.length]:return
	var rng=rng_for(r,"abyss")
	var guaranteed=not trial and r.stage in guaranteed_stages
	var chance=.40 if trial else (.30 if r.length==3 else .25)
	if not guaranteed and rng.randf()>=chance:return
	var phase=2 if 3*r.stage>=2*r.length else int(r.length==3 or r.stage*3>=r.length)
	var thresholds=[[70,95],[35,85],[15,70]][mini(2,phase+int(trial))]
	var roll=rng.randi_range(0,99)
	var tier=0 if roll<thresholds[0] else 1 if roll<thresholds[1] else 2
	if not risks(r,tier==0):tier=int(tier==0)
	var list=[]
	var ids=[]
	for i in 3:
		var offer=deal(r,tier,rng,i,ids)
		if not offer:return
		list.append(offer)
		ids.append(offer.id)
	r.depths+=1
	r.dark={"tier":tier,"list":list,"open":false,"source":"暗层"}

static func legacy(r):
	if r.get("rules",1)<3 or r.phase!="gift" or r.forbidden:return false
	var list=[]
	for pair in [["redsong","hunger"],["favor","lament"],["hexmark","abyss"]]:
		list.append({"id":pair[0],"cost":pair[1],"label":F.SIGNS[pair[0]][0],"arg":0})
	r.dark={"tier":1,"list":list,"open":true,"source":"禁忌传承"}
	r.forbidden=true
	return true

static func merchant(r):
	if r.get("rules",1)<3:return
	var rng=rng_for(r,"black_market")
	r.bargain={}
	if rng.randf()>=.45:return
	var offers=[]
	var treasure=deal(r,1,rng,0,r.market)
	if treasure and treasure.id in F.RELICS and X.allowed(r,"toll"):
		treasure.cost="toll"
		treasure.price=3
		offers.append(treasure)
	var blessing=deal(r,1,rng,1,r.market)
	if blessing and blessing.id in F.BLESSINGS and X.allowed(r,"levy"):
		blessing.cost="levy"
		blessing.price=3
		offers.append(blessing)
	if X.allowed(r,"burden"):
		offers.append({"id":"heir","arg":F.HERO[r.race][3],"label":F.HERO[r.race][4],"cost":"burden","price":1})
	if X.allowed(r,"dusk"):
		var high=D.LIST.filter(func(k):return D.allowed(k,r.race) and D.CARDS[k].rank>=2)
		if high:
			var k=pick(rng,high)
			offers.append({"id":"rare","arg":k,"label":D.CARDS[k].n,"cost":"dusk","price":0})
	if offers:
		r.bargain=pick(rng,offers)
		if "levy" in r.curses:r.bargain.price+=1

static func desc(r,offer):
	match offer.id:
		"rite":return str(X.CARDS[offer.arg][2])+" 能量 · "+X.CARDS[offer.arg][3]
		"coins":return "仅本届使用"
		"rare":return D.mechanic(offer.arg).replace("**","")
		"heir":return F.extra({"k":offer.arg,"mod":3})
		"seal_card":return F.EXTRAS[offer.arg[1]]
		_:return F.SIGNS[offer.id][1]

static func condition(r,offer,tier):
	var key=offer.cost
	var duration="至少承担一场正赛" if tier==2 else X.duration(key)
	return F.CURSES[key]+" · "+duration

static func grant(r,o,tier,source):
	if not X.allowed(r,o.cost) or o.id in r.relics or o.id in r.signs:return false
	if o.id in F.RELICS:
		r.relics.append(o.id)
		if r.slots.size()<3:r.slots.append(o.id)
	elif o.id in F.BLESSINGS:r.signs.append(o.id)
	elif o.id in ["heir","rare"]:
		r.next+=1
		r.cards.append({"id":r.next,"k":o.arg,"mod":3 if o.id=="heir" else 0,"bench":false})
	elif o.id=="rite":
		r.next+=1
		r.cards.append({"id":r.next,"k":X.CARDS[o.arg][0],"rite":o.arg,"mod":0,"bench":false})
	elif o.id=="coins":r.coins+=o.arg
	elif o.id=="seal_card":
		var cards=r.cards.filter(func(a):return a.id==o.arg[0] and a.mod==0 and not a.has("rite"))
		if not cards:return false
		cards[0].mod=o.arg[1]
	else:return false
	if source=="禁忌传承":r.terms.legacy=r.race
	r.curses.append(o.cost)
	if tier==2:r.locks[o.cost]=r.stage+1
	r.contracts.append([r.stage,source,o.label,o.cost,tier])
	return true

static func resolve(r,action,i):
	if r.get("rules",1)<3:return false
	if action=="bargain":
		if not r.bargain or r.phase!="camp" or r.branch!="market" or r.coins<r.bargain.price:return false
		if not grant(r,r.bargain,1,"珍宝商会"):return false
		r.coins-=r.bargain.price
		r.bargain={}
		return true
	if not r.dark:return false
	if action=="unlock":
		if r.dark.open:return false
		r.dark.open=true
		return true
	if action=="pledge":
		if not r.dark.open or i not in range(r.dark.list.size()):return false
		if not grant(r,r.dark.list[i],r.dark.tier,r.dark.source):return false
	elif action!="refuse":return false
	r.dark={}
	return true

static func report(r,h):
	if r.get("rules",1)<3:return
	var crown=r.result=="夺冠"
	var current=X.count(r.curses)
	var milestones={
		"无垢冠军":crown and not r.contracts and not r.curses and not r.purged and not r.fights.any(func(f):return f.curses.size()>0),
		"负咒之王":crown and current>=4,
		"深渊归来":crown and r.contracts.any(func(o):return o[1]=="暗层" and o[4]==2),
		"净魂使者":r.purged>=3,
		"以咒为刃":r.fights.any(func(f):return f.get("hex_damage",0)>=10),
		"禁忌收藏家":F.CURSES.keys().all(func(key):return key in X.BAN or key=="ban" or key in h.found),
		"与厄运同行":crown and r.length==8 and r.contracts.any(func(o):return o[1]=="禁忌传承")}
	for title in milestones:
		if milestones[title]:
			r.feats.append(title)
			if title not in h.records:h.records.append(title)

# Optional contracts on the same event node. Costs are saved against exact instances.
const TITLES=["禁忌交易","亡者馈赠","黑市赊账","破碎誓言","深渊锻造","无声王冠","镜中交易"]
const COSTS=["toll","lament","debt","sorrow","erosion","snare","forget"]

static func variants(r,kind):
	if kind not in range(7) or r.event or r.branch not in ["event","contract"] or r.get("rules",1)<3:return []
	var key=COSTS[kind]
	if not X.allowed(r,key):return []
	var rng=rng_for(r,"terms"+str(kind))
	var opts=[]
	var candidates=[]
	match kind:
		0,5:
			candidates=(F.Items.GENERAL if not kind else F.Items.SPECIAL[r.race]).filter(func(id):return id not in r.relics)
			if candidates:
				var id=pick(rng,candidates)
				opts.append([id,F.SIGNS[id][0],F.SIGNS[id][1]])
		1:
			var k=F.HERO[r.race][3]
			opts.append([k,F.edition(k),F.extra({"k":k,"mod":3})])
		2:
			if r.stage<r.length-1:opts.append([8,"战勋 +8","立即获得 8 战勋"])
		3:
			candidates=["double","boiler","shimmer","surge","wick","white","rime","still","torch","stones","rescue","vigil"].filter(func(id):return id not in r.signs)
			while candidates and opts.size()<3:
				var id=candidates.pop_at(rng.randi_range(0,candidates.size()-1))
				opts.append([id,F.SIGNS[id][0],F.SIGNS[id][1]])
		4,6:
			for c in r.cards:
				if c.mod!=0 or c.has("rite"):continue
				if kind==6:
					if not c.bench and r.cards.filter(func(a):return not a.bench).size()==1:continue
					opts.append([c.id,F.title(c)+"  #"+str(c.id),"获得一张未附魔的新副本"])
				else:
					var rare=F.Enchant.offers(r,c,true)
					if not rare:continue
					opts.append([[c.id,rare[0]],F.title(c)+"  #"+str(c.id)+" · "+F.BRANCH[rare[0]],F.EXTRAS[rare[0]]])
	return opts

static func price_text(kind):
	var key=COSTS[kind]
	return X.SPECIAL.get(key,F.CURSES[key])+" · "+X.duration(key)

static func sign(r,kind,index):
	var options=variants(r,kind)
	if r.phase!="camp" or index not in range(options.size()):return false
	var entry=options[index]
	var arg=entry[0]
	var key=COSTS[kind]
	match kind:
		0,5:
			r.relics.append(arg)
			if r.slots.size()<3:r.slots.append(arg)
		1,6:
			var k=arg if kind==1 else r.cards.filter(func(c):return c.id==arg)[0].k
			r.next+=1
			r.cards.append({"k":k,"mod":3 if kind==1 else 0,"id":r.next,"bench":false})
		2:r.coins+=8
		3:r.signs.append(arg)
		4:r.cards.filter(func(c):return c.id==arg[0])[0].mod=arg[1]
	if key in X.SPECIAL:r.terms[key]=arg[0] if kind==4 else 1
	r.curses.append(key)
	r.event=true
	r.contracts.append([r.stage,TITLES[kind],entry[1],key,1])
	r.trail.append([r.stage,TITLES[kind],r.route[r.choice].realm])
	return true

static func valid(r):
	if not r.get("bargain") is Dictionary or not r.get("feats") is Array:return false
	if not r.get("forbidden") is bool or not r.get("challenge") is bool:return false
	if not r.get("purged") is int or r.purged<0 or not r.get("depths") is int or r.depths<0 or r.depths>{3:2,5:3,8:5}[r.length]:return false
	if not r.curses.all(func(k):return k in F.CURSES and k not in X.BAN and k!="ban" and r.curses.count(k)==1):return false
	if not r.locks.keys().all(func(k):return k in r.curses and r.locks[k] is int):return false
	for term in r.terms:
		if term=="legacy":
			if r.terms[term]!=r.race:return false
		elif term not in X.SPECIAL or term not in r.curses or not r.terms[term] is int:return false
	for row in r.contracts:
		if not row is Array or row.size()!=5 or row[3] not in F.CURSES:return false
	if r.dark:
		if r.dark.get("source") not in ["暗层","禁忌传承"] or not r.dark.get("open") is bool:return false
		if not r.dark.list.all(func(o):return valid_offer(r,o) and X.allowed(r,o.cost)):return false
	if r.bargain and (not valid_offer(r,r.bargain) or not r.bargain.get("price") is int or r.bargain.price<0):return false
	return true

static func valid_offer(r,o):
	if not o is Dictionary or not o.get("label") is String or o.get("cost") not in F.CURSES or not o.has("arg"):return false
	match o.get("id"):
		"coins":return o.arg is int and o.arg>0
		"rite":return o.arg in range(X.CARDS.size())
		"rare","heir":return o.arg in D.LIST and (o.id!="heir" or o.arg in D.ARMY)
		"seal_card":
			return o.arg is Array and o.arg.size()==2 and o.arg[1] in range(18,24) and r.cards.any(func(a):return a.id==o.arg[0] and not a.mod and not a.has("rite"))
	return o.get("id") in F.BLESSINGS or o.get("id") in F.RELICS
