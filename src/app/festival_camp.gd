extends RefCounted
## Camp decisions are part of the same durable transaction as their effects.
const F=preload("res://data/festival.gd")
const D=F.DB
const VENDORS=["流浪铁匠","占星师","狐族旅商","落魄骑士","禁忌术士","矮人修理师","森林药师","暮钟引渡者"]
const GUESTS=[1,6,5,0,3,1,2,7]
const COSTS=[5,0,0,0,0,3,0,0]
const GIFTS={"supply":"supply","smith":"train","clean":"clean","study":"study","forge":"forge","clinic":"heal"}
const ACTIONS=["heal","train","clean","prepare"]
const GOODS=["flask","forge"]
const SERVICES=["小治疗药剂","重铸"]
const INFO=["战斗中主动饮用，英雄恢复 4 生命。一次性消耗，不占宝物槽。","用一张牌换取展示的牌，移除原有附魔。每营一次。"]

static func defaults(r):
	r.merge({"activity":"","prepared":-1,"grant":"","boosted":"","potions":0,"guests":[],"visitor":-1,"visited_guest":false,
		"cart":[],"stargaze":[],"warmth":false,"gift_forge":-1,"activities":[]})

static func stock(r):
	var rng=RandomNumberGenerator.new()
	rng.seed=hash([r.seed,"cart",r.stage])
	var options=D.LIST.filter(func(k):return D.allowed(k,r.race) and D.CARDS[k].rank<2)
	r.cart=[]
	for i in 2:r.cart.append(options.pop_at(rng.randi_range(0,options.size()-1)))
	r.cart.append_array(GOODS)
	if r.get("forge",-1)<0:r.cart[3]=null
	r.gift_forge=options[rng.randi_range(0,options.size()-1)]
	r.visitor=-1
	r.visited_guest=false
	if rng.randf()<.30:
		var visitors=range(8).filter(func(j):return j not in r.guests)
		if visitors:
			r.visitor=visitors[rng.randi_range(0,visitors.size()-1)]
			r.guests.append(r.visitor)

static func migrate(r):
	if r.has("activity"):return
	defaults(r)
	if r.get("phase")=="camp":
		if r.get("rest",0)==0:r.activity="legacy"
		r.grant="train" if r.get("extra",0)>0 else r.get("free","")
		stock(r)
	for key in ["extra","free","rest"]:r.erase(key)

static func ready(r):
	return r.phase=="camp" and r.branch!="" and r.grant==""

static func rest_amount(r):
	var amount=5 if "sorrow" in r.curses else 8
	if "warm" in r.signs:amount+=4
	if "wild" in r.signs and r.hp*3<r.cap:amount+=5
	return mini(r.cap-r.hp,amount)

static func service(r,op,i,arg):
	var gift=op==r.grant and op!=""
	var reseat=op=="prepare" and r.activity=="prepare" and r.prepared<0
	if not gift and (not ready(r) or (r.activity!="" and not reseat) or op not in ACTIONS):return false
	var card=r.cards[i] if i in range(r.cards.size()) else {}
	var bonus=false
	match op:
		"heal":
			if r.hp>=r.cap:return false
			r.hp+=rest_amount(r)
			if not gift:
				if "sheltercamp" in r.signs:r.armor+=3
				if "afterglow" in r.signs and not r.warmth:
					r.warmth=true
					bonus=true
		"train":
			if not card or arg not in F.Enchant.offers(r,card):return false
			card.mod=arg
		"prepare":
			if not card or card.bench:return false
			if not reseat:r.armor+=5
			r.prepared=card.id
		"clean":
			if i not in range(r.curses.size()) or r.curses[i]=="ban":return false
			purify(r,i)
		"forge":
			if not card or r.gift_forge<0:return false
			recast(r,i,r.gift_forge)
			r.gift_forge=-1
		"study":
			var id=F.HERO[r.race][1]
			if id in r.relics:
				add(r,F.HERO[r.race][3],3)
			else:
				r.relics.append(id)
				if r.slots.size()<3:r.slots.append(id)
		"supply":
			if i==0:add(r,89)
			elif i==1:r.coins+=2
			else:return false
		_:return false
	if not gift:r.activity=op
	r.activities.append([r.stage,"赠礼" if gift else ("重选" if reseat else "营地"),op,card.get("id",-1),arg])
	r.grant="train" if bonus else ""
	return true

static func add(r,k,mod_id=0):
	r.next+=1
	r.cards.append({"k":k,"id":r.next,"mod":mod_id,"bench":false})

static func purge_selection(r):
	if r.prepared>=0 and not r.cards.any(func(c):return not c.bench and c.id==r.prepared):r.prepared=-1

static func recast(r,i,k):
	r.next+=1
	r.cards[i]={"id":r.next,"k":k,"bench":r.cards[i].bench,"mod":0}
	purge_selection(r)

static func purify(r,i):
	if r.curses.pop_at(i)=="scar":
		r.cap+=4
		r.signs.erase("oath")

static func price(r,i):
	var stock=r.cart[i-6] if i>=6 else r.market[i]
	var value=3
	if stock is int:
		value=5 if i in [2,3,5] else 2+mini(2,D.CARDS[stock].rank)
	elif stock in F.RELICS:
		value=4 if stock in F.Items.GENERAL else (8 if stock in F.Items.LOCAL or stock==F.HERO[r.race][1] else 6)
	elif stock in F.BLESSINGS:value=5 if stock in F.Prayers.COMMON else 7
	return value+int("levy" in r.curses)

static func visitor_text(r):
	match r.visitor:
		0:return "支付 5 战勋，为一张未附魔的牌随机赋予稀有附魔。"
		1:return "预见接下来两场正赛的方境和对手。"
		2:return "以一张牌交换 "+D.CARDS[F.guest(r)].n+"，原附魔消失。"
		3:return "交出两张普通牌，换取传承牌「守誓扈从」。"
		4:return "上限 −4。每段一张手牌可补足 1 点能量差，净化同时失去契印。" if r.get("rules",1)>=2 else "承担沉重行囊，换取传奇祝福「断桥契印」。"
		5:return "支付 3 战勋，令一件宝物下一战耐久增加 1。"
		6:return "领取一瓶小治疗药剂，在对战中主动使用。"
		7:return "牺牲 3 点生命上限解除一项普通诅咒。"
	return ""

static func exchange(r,i,arg):
	var guest=r.visitor
	if not ready(r) or guest not in range(8) or r.visited_guest or r.coins<COSTS[guest]:return false
	var card=r.cards[i] if i in range(r.cards.size()) else {}
	match guest:
		0:
			if not card:return false
			var list=F.Enchant.offers(r,card,true)
			if not list:return false
			card.mod=list[0]
		1:r.stargaze=[r.route[r.choice].duplicate()]
		2:
			if not card:return false
			recast(r,i,F.guest(r))
		3:
			if not card or i==arg or arg not in range(r.cards.size()):return false
			for index in [i,arg]:
				if D.CARDS[r.cards[index].k].rank!=0 or r.cards[index].mod!=0:return false
			r.cards.remove_at(maxi(i,arg))
			r.cards.remove_at(mini(i,arg))
			add(r,137,3)
			purge_selection(r)
		4:
			var cost="scar" if r.get("rules",1)>=2 else "burden"
			if cost in r.curses or "oath" in r.signs:return false
			if cost=="scar":
				if r.cap<=8:return false
				r.cap-=4
				r.hp=mini(r.hp,r.cap)
			r.curses.append(cost)
			r.signs.append("oath")
		5:
			if i not in range(r.slots.size()):return false
			r.boosted=r.slots[i]
		6:r.potions+=1
		7:
			if i not in range(r.curses.size()) or r.curses[i] in ["ban","scar"] or r.cap<=6:return false
			r.cap-=3
			r.hp=mini(r.hp,r.cap)
			purify(r,i)
	r.coins-=COSTS[guest]
	r.visited_guest=true
	r.activities.append([r.stage,"访客",guest,i,arg])
	return true
