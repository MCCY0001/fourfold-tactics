extends "res://tests/festival_vows.gd"

const X=F.Hex
const C=R.Contracts

func journey(length,number):
	var p=P.new()
	R.open(p.saga,number%8,0,length,0,16,number)
	R.change(p,"take",0)
	return p

func layers():
	var seen={}
	for length in [3,5,8]:
		for number in range(1,65):
			var p=journey(length,number)
			var r=p.saga.run
			for stage in range(1,length):
				r.stage=stage
				r.visited.append(stage)
				r.fights.append({"win":true})
				C.schedule(r,false)
				if stage in {3:[1],5:[1,3],8:[1,3,5]}[length]:check(r.dark.size()>0,"reserved round")
				if r.dark:
					seen[r.dark.tier]=true
					var token=bytes_to_var(var_to_bytes(r.dark))
					var before=r.duplicate(true)
					check(not R.change(p,"pledge",0) and r==before,"sealed")
					check(R.change(p,"unlock") and not R.change(p,"unlock"),"single reveal")
					check(r.dark.list==token.list and r.contracts.is_empty(),"preview")
					var item=number%3
					var offer=r.dark.list[item]
					check(R.change(p,"pledge",item) and offer.cost in r.curses,"paired")
					var held=F.inventory(bytes_to_var(var_to_bytes(r)))
					var key=offer.id if offer.id in F.SIGNS else offer.cost
					check(held[key].cost==offer.cost and held[key].gain and held[key].loss,"one priced item or receipt")
					check(held.size()==F.treasures(r).size()+int(key==offer.cost),"no extra price icon")
					check(X.unlocked(r,offer.cost)==(token.tier!=2),"lock")
					check(not R.change(p,"pledge",item),"no duplicates")
					check(R.Rules.valid(r.cards),"valid after claim")
					p.saga.run=before
					r=before
					check(R.change(p,"refuse") and not r.contracts and not r.curses,"decline")
				if stage in [2,3,5,6]:
					C.schedule(r,true)
					if r.dark:R.change(p,"refuse")
			check(r.depths<={3:2,5:3,8:5}[length],"layer limit")
	check(seen.size()==3,"all tiers")

func visits():
	for j in range(8,12):
		var p=journey(5,7)
		var r=p.saga.run
		r.stage=1
		r.visited=[2]
		R.next_camp(r)
		R.acquire(r,"gear")
		r.branch="camp"
		r.erase("atlas")
		R.upgrade(p.saga)
		r.visitor=j
		r.curses=["toll"]
		r.locks.toll=2
		check(not R.change(p,"visit",0,0),"cannot evade lock")
		r.locks.clear()
		var arr=R.Camp.trade_options(r,0)
		check(arr and arr==R.Camp.trade_options(r.duplicate(true),0),"stable trade")
		check(R.change(p,"visit",0,0) and not R.change(p,"visit",0,0),"one guest")
		check("toll" not in r.curses and not r.activity,"exchange")
		match j:
			8:check(arr[0] not in F.treasures(r) and F.treasures(r).size()==arr.size()-1 and not r.slots and r.purged==1,"collector")
			9:check(r.curses==[arr[0]] and X.count(r.curses)==1,"astrologer")
			10:check(r.curses==[arr[0]] and arr[0] in X.TEMP,"priest")
			11:check(r.cards[0].mod>=18 and not r.purged,"smith")
		check(R.valid(p.saga),"save visitor "+str(j))
	var p=journey(5,13)
	var r=p.saga.run
	r.phase="camp"
	r.branch="camp"
	r.signs=["wash","reborn","water","oath"]
	r.curses=["scar","forget"]
	r.cap=26
	r.hp=10
	check(R.change(p,"clean",0) and r.cap==30 and r.hp==14 and r.armor==5 and r.grant=="train","purification")
	check(r.purged==1 and "oath" not in r.signs and not R.change(p,"clean",0),"one main activity")
	r.curses=["scar","forget","lost","wither","tracks","alone","lament"]
	check(not X.allowed(r,"thirst") and not X.allowed(r,"weight") and X.count(r.curses+["ban","shards"])==5,"separate limits")

func loadout(id,ids,signs=[]):
	var g=state(id,signs)
	g.festival.curses=ids.duplicate()
	g.Hex.install(g,{})
	return g

func patterns():
	var g=loadout("chalice",["abyss","toll"],["convert","redguard","redsong","hexmark"])
	check(not A.options(g,"chalice"),"empty chalice")
	g.Hex.hurt(g,2,"abyss",true)
	g.Hex.hurt(g,2,"abyss",true)
	check(g.heroes[0].hp==10 and g.heroes[0].armor==5 and g.players[0].energy==6 and g.festival.charges.chalice==2 and g.festival.v.hex.blood==2,"blood")
	check(play(g,50) and g.heroes[0].hp==9 and g.festival.charges.chalice==0,"discharge")
	g=loadout("reverse",["greed"],["redguard"])
	check(play(g,50),"mirror")
	g.Hex.hurt(g,1,"greed")
	check(g.heroes[0].hp==12 and g.heroes[0].armor==3 and g.units[50].hp==1,"transfer without benefit")
	g=loadout("casket",["greed","thirst","tracks","forget","ban"],["favor"])
	check(g.heroes[0].armor==6 and g.Hex.count(g)==3,"hold")
	check(play(g,41) and g.units[41].slow>0,"casket")
	g=loadout("casket",["greed","thirst","tracks","lament","fracture"],["favor"])
	check(g.heroes[0].armor==6 and g.Hex.count(g)==5,"favor caps at three armor")
	g=loadout("censer",["scar"],["oath"])
	check(play(g) and "oath" not in g.festival.signs and not g.Hex.has(g,"scar") and g.Hex.count(g)==1,"suspend")
	g.turn+=2
	g.Hex.expire(g)
	check(g.Hex.has(g,"scar") and "oath" in g.festival.signs and not g.festival.v.hex.purged,"resume")
	for i in 8:
		g=loadout("reverse",["thirst"])
		g.festival.v.hex.purged=1
		var p=g.players[0]
		var tag={"k":X.CARDS[i][0],"rite":i,"id":910+i,"mod":0}
		p.tags=[tag]
		p.hand=[tag.k]
		p.energy=10
		var options=g.card_targets(0,0)
		check(options and g.hand_cost(0,0)==X.CARDS[i][2],"rite price "+str(i))
		if not options:continue
		var z=options.front()
		var sim=g.preview_copy()
		check(sim.act("card",0,z) and g.act("card",0,z) and snapshot(sim)==snapshot(g),"rite "+str(i))
		if i in [1,2,5,6]:check(g.units[z].get("rite")==i,"piece identity")
		if i==6:check(g.units[z].shield,"cleansed defender")

func replay_curse():
	var p=journey(5,29)
	var r=p.saga.run
	r.curses=["forget","thirst","toll","abyss"]
	r.signs.append("redsong")
	R.acquire(r,"censer")
	r.slots=["censer"]
	r.cards[0].bench=false
	check(R.change(p,"challenge",0) and R.change(p,"fight",0),"challenge")
	var g=board(r,0)
	check(g.players[0].hand.size()==2,"forget")
	g.confirm_opening([])
	var pick=A.options(g,"censer")[0]
	r.journal=[["deal",[]],["relic",0,pick[0],false,pick[1]]]
	check(play(g),"lantern")
	var copy=board(r,0)
	check(J.replay(copy,bytes_to_var(var_to_bytes(r))) and snapshot(copy)==snapshot(g),"recover")
	g.winner=0
	check(R.settle(p,g) and not r.challenge and "forget" not in r.curses and r.coins==7,"challenge payout")
	check(R.change(p,"chest") and R.change(p,"take",0),"claim standard")
	if r.phase=="boon":R.change(p,"take",0)
	check(R.valid(p.saga) and R.change(p,"unlock") and R.valid(p.saga),"save revealed")
	check(R.change(p,"pledge",0) and R.valid(p.saga),"save accepted")

func event_variants():
	for kind in 7:
		var p=journey(5,17)
		var r=p.saga.run
		r.stage=1
		r.visited=[2]
		R.next_camp(r)
		r.branch="contract"
		r.erase("atlas")
		R.upgrade(p.saga)
		var opts=C.variants(r,kind)
		check(opts and opts==C.variants(r.duplicate(true),kind),"stable contract "+str(kind))
		var original=r.duplicate(true)
		check(not R.change(p,"pact",kind,-1) and r==original,"decline contract")
		check(R.change(p,"pact",kind,0) and not R.change(p,"pact",kind,0),"commit "+str(kind))
		check(C.COSTS[kind] in r.curses and R.valid(p.saga),"valid pact "+str(kind))
		if kind==3:check(opts.size()==3,"three blessings")
		if kind==4:
			check(r.cards.any(func(c):return c.mod and c.id==r.terms.erosion),"bound to an instance")
			var text=F.curse_text(r,"erosion")
			check("#" not in text and r.cards.any(func(c):return c.id==r.terms.erosion and F.title(c) in text),"show bound card name")
		if kind==5:check(F.curse_text(r,"snare")==X.SPECIAL.snare,"special contract text")
		if kind==6:check(r.cards.back().id>10 and not r.cards.back().mod,"no enchant copies")
	var p=journey(5,38)
	var r=p.saga.run
	r.stage=1
	r.visited=[2]
	R.next_camp(r)
	r.branch="market"
	r.erase("atlas")
	R.upgrade(p.saga)
	r.coins=8
	for number in 50:
		r.seed=number
		C.merchant(r)
		if r.bargain:break
	var price=r.bargain.price
	check(r.bargain and R.change(p,"bargain") and r.coins==8-price and not R.change(p,"bargain"),"black market")
	check(R.valid(p.saga),"paid once")
	var legacy=P.new()
	R.open(legacy.saga,3,0,5,0,16,52)
	check(not R.change(legacy,"forbidden"),"mastery gate")
	legacy.saga.heroes[3]=R.hero(legacy.saga,3)
	legacy.saga.heroes[3].xp=10
	check(R.change(legacy,"forbidden") and R.change(legacy,"pledge",0) and R.change(legacy,"take",0),"two opening gifts")
	check(legacy.saga.run.signs.size()+legacy.saga.run.relics.size()==2 and legacy.saga.run.cards.size()==10 and R.valid(legacy.saga),"retain ten cards")

func specialties():
	for race in 8:
		var g=loadout("casket",["greed"])
		var h=g.heroes[0]
		g.festival.v.hex.terms.legacy=race
		g.festival.v.hex.purged=1
		g.Hex.hurt(g,1,"greed")
		match race:
			0:
				g.Hex.entered(g,g.units[39])
				check(g.units[39].shield,"royal")
			1:check(g.units[39].armor>0,"rivets")
			2:check(g.units[31].mark==g.turn+2,"hunt")
			3:check(g.festival.v.hex.get("leech",false),"drain")
			4:check(g.units[39].rage==2,"rage")
			5:
				g.Hex.lineage(g,"return",40)
				check(not g.units[41].shield,"shadow")
			6:check(31 in g.ice,"ice")
			7:check(g.units[31].curse_damage==1,"soul")

func final_blow():
	var g=loadout("lion",[])
	g.units.erase(g.heroes[1].z)
	var target=g.heroes[1]
	target.z=41
	target.hp=1
	target.shield=false
	target.armor=0
	target.plate=0
	g.units[41]=target
	g.last="上一条指令"
	var copy=g.preview_copy()
	check(copy.act("hit",40,41) and copy.winner==0 and g.last=="上一条指令","lethal preview isolated")
	check(g.act("hit",40,41) and g.winner==0 and "攻击" in g.last and g.last.ends_with("−1") and g.last==copy.last,"archive killing blow")

func inventory():
	var r=journey(5,12).saga.run
	R.acquire(r,"casket")
	r.contracts=[[1,"暗层","万咒之匣","lament",1]]
	r.curses=["lament"]
	var saved=r.duplicate(true)
	var held=F.inventory(r)
	check(held.casket.cost=="lament" and not held.has("lament") and r==saved,"old deal binds by name without rewriting")
	R.Camp.purify(r,0)
	check(not F.inventory(r).casket.loss,"purification keeps base item")
	r.curses=["lament"]
	r.contracts.append([2,"契约","战勋 +4","lament",1,""])
	held=F.inventory(r)
	check(not held.casket.cost and "战勋" in held.lament.gain,"repeated cost uses latest receipt")
	r.contracts.append([2,"暗层","盾兵 · 守印","lament",1,""])
	check(F.inventory(r).lament.gain=="已为「盾兵」附魔「守印」。","enchantment receipt does not imply receiving a new card")
	r.signs.append("oath")
	r.curses.append("scar")
	check(F.inventory(r).oath.cost=="scar","implicit camp pact")
	R.Camp.purify(r,1)
	check("oath" not in F.inventory(r),"special pact removed together")

func _initialize():
	inventory()
	final_blow()
	specialties()
	event_variants()
	layers()
	visits()
	patterns()
	replay_curse()
	print("HEX_OK " if not failed else "FAIL ",checks," failed ",failed)
	quit(int(failed>0))
