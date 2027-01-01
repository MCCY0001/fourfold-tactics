extends "res://tests/festival_items.gd"
## Camp operations and enchantments use the same transaction / command as play.
func camp(lock=true):
	var p=P.new()
	R.open(p.saga,0,0,5,0,16,4)
	var r=p.saga.run
	R.change(p,"take",0)
	var realm=r.route[0].realm
	r.fights=[{"realm":realm}]
	r.visited=[realm]
	r.stage=1
	r.atlas.path.append(0)
	R.next_camp(r)
	r.hp=9
	r.coins=100
	if lock:check(R.change(p,"branch","camp"),"lock camp")
	return p

func services():
	var p=camp(false)
	var r=p.saga.run
	for op in ["heal","prepare","clean","train","buy","visit"]:
		check(not R.change(p,op,8),"no early "+op)
	r.grant="train"
	var seal=F.Enchant.offers(r,r.cards[0])[0]
	check(R.change(p,"train",0,seal) and r.activity=="" and not R.change(p,"train",0,seal),"one extra grant")
	check(R.change(p,"branch","camp"),"choose after grant")
	r.signs.append_array(F.Prayers.CAMP)
	r.curses=["sorrow"]
	check(R.change(p,"heal") and r.hp==23 and r.armor==3 and r.warmth,"rest combinations")
	check(r.grant=="train" and R.change(p,"train",1,F.Enchant.offers(r,r.cards[1])[1]),"first rest bonus")
	check(not R.change(p,"heal") and not R.change(p,"prepare",1) and r.coins==100,"no paid extra action")
	check(not R.change(p,"buy",1) and not R.change(p,"buy",8),"all stock requires market")
	check(R.change(p,"leave_stop") and not R.change(p,"leave_stop"),"leave camp once")
	check(not R.change(p,"branch","market") and not R.change(p,"visit",0),"cannot revisit")
	r.stage=2
	r.atlas.path.append(0)
	r.visited.append(r.route[0].realm)
	R.next_camp(r)
	check(R.change(p,"branch","market") and not R.change(p,"heal"),"new market, no camp services")
	for index in range(6,10):
		var cost=R.price(r,index)
		var before=r.coins
		check(R.change(p,"buy",index,2) and r.coins==before-cost and not R.change(p,"buy",index,2),"fixed merchant slot "+str(index))
	check(r.potions==1 and R.valid(p.saga),"potion and sale persisted")
	var restored=bytes_to_var(var_to_bytes(p.saga))
	R.upgrade(restored)
	check(restored.run==r and restored.run.cart==[null,null,null,null],"stock round trip")
	check(R.change(p,"leave_stop") and not R.change(p,"buy",0),"closed market refuses purchases")
	check(R.valid(p.saga) and not R.Camp.here(bytes_to_var(var_to_bytes(r)),"market"),"closed visit persists")
	var old=r.duplicate(true)
	old.erase("activity")
	old.rest=0
	old.extra=1
	R.Camp.migrate(old)
	check(old.grant=="train" and old.activity=="legacy" and not old.has("rest"),"retain spent old camp")
	var q=camp()
	q.saga.run.hp=30
	check(not R.change(q,"heal") and not R.change(q,"clean",0) and not q.saga.run.activity,"empty operation")
	q.saga.run.curses=["scar"]
	q.saga.run.signs=["oath"]
	q.saga.run.cap=26
	q.saga.run.hp=26
	check(R.change(q,"clean",0) and q.saga.run.cap==30 and q.saga.run.signs.is_empty(),"linked oath")
	for visitor in 8:
		q=camp()
		var a=q.saga.run
		var armor=a.armor
		a.visitor=visitor
		a.cards[0].k=4
		a.cards[1].k=4
		a.curses=["night"]
		R.acquire(a,"lion")
		check(R.change(q,"visit",0,1) and a.visited_guest and not a.activity,"guest "+str(visitor))
		check(not R.change(q,"visit",0,1) and R.valid(q.saga),"one guest "+str(visitor))
		if visitor==1:check(a.stargaze.size()==2,"two future matches")
		if visitor==5:check(a.armor==armor+3,"repair grants armor")
		if visitor==6:check(a.potions==1,"one potion")

func opening():
	var p=camp()
	var r=p.saga.run
	check(R.change(p,"prepare",0) and r.armor==5,"prepare")
	check(not R.change(p,"move",0) and not R.change(p,"swap",0,1) and r.prepared==r.cards[0].id,"single deck")
	check(R.change(p,"remove",0) and r.prepared==-1 and not R.start_fight(r,0),"discard requires replacement")
	check(R.change(p,"prepare",1) and r.armor==5,"replace without refresh")
	check(R.change(p,"remove",1) and r.prepared==-1 and not R.change(p,"heal"),"discard prepared")
	for n in [1,2,5,22]:
		for first in [0,1]:
			p=camp()
			r=p.saga.run
			r.cards=[]
			for i in n:R.give(r,4,17 if i+1<n else 1)
			check(R.change(p,"prepare",n-1) and R.start_fight(r,0),"priority plan")
			var g=board(r,first)
			var side=g.players[0]
			check(side.tags[0].get("prepared",false) and side.tags[0].mod==1 and not r.cards.back().has("prepared"),"temporary seal coexists with a permanent one")
			check(side.tags[0].id==r.prepared and side.tags.size()==mini(n,3+first),"occupies one normal slot")
			check(g.confirm_opening([0] if n>4 else []),"mulligan")
			var ids={}
			for card in side.tags+side.stock:
				if not card:continue
				check(card.id not in ids,"unique physical card")
				ids[card.id]=true
			check(ids.size()==n and g.heroes[0].armor==5,"no duplication or missing cards")

func cast(seal,k):
	var g=position("salve")
	var player=g.players[0]
	g.festival.signs=[]
	g.units[41].shield=false
	g.units[41].hp=10
	player.energy=9
	player.hand=[k]
	player.tags=[{"id":313,"k":k,"mod":seal}]
	var target=41 if k==16 else g.targets(k,0)[0]
	var copy=g.preview_copy()
	check(copy.act("card",0,target) and g.act("card",0,target),"play seal "+str(seal))
	check(snapshot(g)==snapshot(copy),"preview "+str(seal))
	return [g,target]

func enchantments():
	var r=camp().saga.run
	var seen={}
	for k in F.DB.LIST:
		var card={"id":k+1,"mod":0,"k":k}
		var pool=F.Enchant.pool(k)
		for id in pool:seen[id]=true
		var options=F.Enchant.offers(r,card)
		check(options.size()==3 and options.all(func(id):return id in pool and options.count(id)==1),"three applicable choices")
		check(options==F.Enchant.offers(r.duplicate(true),card),"fixed preview")
		card.mod=options[0]
		check(F.Enchant.offers(r,card).is_empty(),"single enchant")
	check(seen.size()==15,"15 enchantments")
	var ordinary=cast(0,4)
	var base=ordinary[0].units[ordinary[1]]
	for seal in [1,2,5,6,7,8,9,10,11,12,13,14,15,16]:
		var k=16 if seal in [5,6,13,14] else (11 if seal==15 else (2 if seal==16 else 4))
		var state=cast(seal,k)
		var g=state[0]
		var player=g.players[0]
		var u=g.units[state[1]]
		match seal:
			1:check(g.heroes[0].armor==5,"guard")
			2,5:check(player.energy==10-g.C[k].c,"energy")
			6:
				check(player.hand==[k] and g.hand_cost(0,0)==g.C[k].c+1,"echo price")
				check(g.act("card",0,41) and player.hand.is_empty(),"no recursive echo")
			7:check(g.maxhp(u)==base.hp+2 and u.hp==g.maxhp(u),"tough")
			8:check(g.power(u,g.units[41])==g.power(base,g.units[41])+1,"edge")
			9:check(u.shield,"shield")
			10:check(u.ap==base.ap+1,"swift")
			11:
				u.hp-=1
				g.fight(u,g.units[41],false)
				check(u.hp==base.hp,"siphon")
			12:
				var z=g.adj(u.z).filter(func(a):return g.free_cell(a))[0]
				var foe=g.spawn(4,1,z)
				var hp=foe.hp
				g.hit(u.z,90)
				check(foe.hp==hp-1,"embers")
			13:check(u.hp==9-g.C[k].atk,"bonus damage")
			14:check(u.get("next_slow",0)==2,"extended slow")
			15:check(u.hp==g.maxhp(u) and u.extra_hp==3,"building")
			16:check(g.heroes[0].dur==g.C[k].dur+1,"tempered")
	var g=position("salve")
	g.festival.potions=1
	check(g.preview_copy().act("potion") and g.festival.potions==1,"potion preview")
	check(g.act("potion") and g.heroes[0].hp==16 and not g.act("potion"),"once only")

func _initialize():
	services()
	opening()
	enchantments()
	print("PASS ",checks," camp checks; failed ",failed)
	quit(int(failed>0))
