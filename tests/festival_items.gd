extends "res://tests/festival_runs.gd"
const A=R.Rules.Relics

func position(id,modern=false):
	var p=P.new()
	R.open(p.saga,0,0,5,0,16,534)
	var r=p.saga.run
	if not modern:r.erase("rules")
	R.change(p,"take",0)
	R.acquire(r,id)
	R.start_fight(r,0)
	var g=board(r,0)
	g.confirm_opening([])
	g.grass=[]
	g.obstacles=[]
	g.realm.cells.clear()
	g.units.clear()
	var hero=g.heroes[0]
	hero.z=40
	g.units[40]=hero
	hero.hp=12
	hero.w=0
	hero.dur=1
	hero.shield=true
	hero.armor=3
	g.heroes[1].z=4
	g.units[4]=g.heroes[1]
	var a=g.spawn(32,0,39)
	a.exhaust=true
	a.used=1
	a.soul=true
	a.hp-=1
	a.shadow=30
	a.shade_end=g.turn+2
	g.spawn(4,0,37)
	g.spawn(4,0,58)
	g.spawn(10,0,48)
	g.spawn(4,0,22).phantom=true
	g.spawn(10,1,23)
	var e=g.spawn(4,1,41)
	e.shield=true
	e.hp-=1
	g.spawn(4,1,31).mark=g.turn+1
	g.players[0].energy=5
	g.festival.charges={"gear":3,"coal":4,"wake":2}
	g.festival.fallen=5
	g.freeze_ground(60,0)
	g.steps.clear()
	return g

func snapshot(g):
	return [g.players,g.units,g.traps,g.ice,g.steps,g.festival,g.winner].duplicate(true)

func check_item(id):
	var g=position(id)
	var pairs=A.options(g,id)
	check(not pairs.is_empty(),"legal target "+id)
	if pairs.is_empty():return
	var pair=pairs[0]
	var state=snapshot(g)
	check(not g.act("relic",1,pair[0],false,pair[1]) and not g.act("relic",0,-45),"reject "+id)
	check(snapshot(g)==state,"reject is free "+id)
	var belt=preload("res://src/ui/festival_belt.gd").new()
	belt.slot=0
	belt.show_result(g,pair)
	check(belt.pick==pair and not belt.preview.is_empty(),"HUD preview "+id)
	if id=="wing":check("敌血" not in belt.preview,"pushed unit is alive")
	var copy=g.preview_copy()
	check(copy.act("relic",0,pair[0],false,pair[1]),"simulate "+id)
	check(snapshot(g)==state,"isolate "+id)
	check(g.act("relic",0,pair[0],false,pair[1]),"activate "+id)
	check(snapshot(g)==snapshot(copy),"parity "+id)
	check(g.festival.uses[id]==F.Items.RELICS[id][2]-1 and A.options(g,id).is_empty(),"limit "+id)
	check(state[1]!=g.units or state[2]!=g.traps or state[3]!=g.ice or state[0][0].hand!=g.players[0].hand or id in ["wake","oil"],"real effect "+id)
	if id=="fang":
		check(not g.units[pair[0]].phantom,"distinct beast")
		g.finish_turn()
		check(pair[0] in g.units,"lasts next round")
		g.turn+=2
		g.finish_turn()
		check(pair[0] not in g.units and g.festival.fallen==5,"spirit expires")
	if id=="bell":check(g.heroes[0].hp==15 and pair[0] not in g.units,"spend phantom")
	if id=="glass":check(g.units[pair[1]].shadow==pair[0] and g.units[pair[1]].shade_end==g.turn+2,"swap real shadow")

func check_old():
	var p=P.new()
	R.open(p.saga,0,0,5,0,16,123)
	var r=p.saga.run
	R.change(p,"take",0)
	R.start_fight(r,0)
	r.signs.append_array(["anchor","lion","glass","fang"])
	R.give(r,23,4)
	for key in ["slots","relics","penalty","trophy"]:r.erase(key)
	R.upgrade(p.saga)
	R.upgrade(p.saga)
	check(R.valid(p.saga) and r.slots.size()==3 and r.relics.size()==4 and r.signs==["wall"],"upgrade once")
	check(R.config(r).slots.is_empty() and R.config(r).legacy and r.cards.back().mod==4,"old battle and scroll")
	var g=board(r)
	g.winner=0
	check(R.settle(p,g) and r.fights[0].slots.is_empty() and not r.has("legacy_signs"),"switch after old fight")
	var h=R.Path.read(p.saga,0)
	R.Path.crown(h,r,true)
	check(h.crowns.back().slots==r.slots and h.crowns.back().relics==r.relics,"champion loadout")

func check_charges():
	var g=position("gear")
	A.install(g.festival,["coal","gear","wake"])
	g.hit(40,2,true,"血契")
	g.hit(40,3,true,"战斗")
	check(g.festival.charges.coal==2,"paid health only")
	for n in 3:
		g.units[39].hp=g.maxhp(g.units[39])-1
		g.heal(g.units[39],4)
		g.heal(g.units[39],4)
		check(g.festival.charges.gear==n+1,"effective repair")
	g.festival.curses=["seal"]
	g.finish_turn()
	check(not A.equipped(g.festival,"wake") and g.festival.charges.wake==0,"seal")
	g.festival.curses.clear()
	g.finish_turn()
	check(g.festival.charges.wake==3,"stored energy cap")

func check_enchant():
	var g=position("salve")
	var h=g.heroes[0]
	var p=g.players[0]
	var old=h.armor
	p.hand=[4,4,4]
	p.tags=[{"k":4,"id":80,"mod":1},{"k":4,"id":81,"mod":2},{"k":4,"id":82,"mod":0}]
	p.energy=9
	var fx=preload("res://src/ui/unit_effects.gd")
	for i in 3:
		var target=g.targets(4,0)
		check(not target.is_empty(),"valid deploy")
		if target.is_empty():return
		var cost=p.energy
		check(g.act("card",0,target[0]),"play marked copy")
		check(h.armor==old+2 and p.energy==cost-g.C[4].c+int(i==1),"only the chosen copy")
	var buffs=fx.collect(g,h,h.armor)[0]
	check(buffs.any(func(row):return row[0]=="守印") and buffs.any(func(row):return row[0]=="借势"),"real benefits")
	g.turn+=1
	g.pay_armor(h,h.armor)
	buffs=fx.collect(g,h,h.armor)[0]
	check(not buffs.any(func(row):return row[0] in ["守印","借势"]),"no stale effects")
	var item={"k":4,"id":84,"mod":1}
	g.festival.curses=["burden"]
	g.Festival.deployed(g,0,item,-1,false)
	check(h.armor==0,"burden consumes first enhancement")

func pool_coverage():
	var offered={"oath":true}
	var sample=P.new()
	R.open(sample.saga,0,0,5,0,16,600)
	var run=sample.saga.run
	check(not R.available(run,["accord"]),"foreign prerequisites")
	R.acquire(run,"fang")
	R.give(run,149)
	for id in R.available(run,["accord"]):offered[id]=true
	var curses={"ban":true,"weight":true,"scar":true,"night":true,"burden":true}
	for race in 8:
		for n in 64:
			var p=P.new()
			R.open(p.saga,race,0,5,0,16+n%8,193+n)
			var r=p.saga.run
			for id in r.offers:offered[id]=true
			R.change(p,"take",0)
			var realm=r.route[0].realm
			r.fights=[{"realm":realm}]
			r.visited=[realm]
			r.stage=1
			R.next_camp(r)
			for kind in ["basic","treasure","trial","advanced"]:
				for id in R.bonuses(r,kind):offered[id]=true
			for it in r.market:offered[it]=true
			curses[r.penalty]=true
			r.branch="event"
			check(R.change(p,"event",4) and r.trophy in r.slots and r.penalty in r.curses,"accept reward with cost")
			check(not R.change(p,"event",4) and not R.change(p,"clean",0),"no repeat or camp service at event")
			r.branch="camp"
			check(R.change(p,"clean",0) and r.curses.is_empty(),"purify at camp")
	for id in F.OLD.keys()+F.Items.RELICS.keys():check(id in offered,"missing reward "+id)
	for id in F.BASE_CURSES.keys()+F.Items.PRICES.keys():check(id in curses,"missing curse "+id)

func _initialize():
	check(F.RELICS.size()==48 and F.BLESSINGS.size()==88 and F.CURSES.size()==38,"counts")
	for id in F.RELICS:
		check(id not in F.BLESSINGS and id not in F.CURSES,"categories "+id)
		if id in F.Items.RELICS:check_item(id)
	check_old()
	check_charges()
	check_enchant()
	pool_coverage()
	print("PASS ",checks," item checks; failed ",failed)
	quit(int(failed>0))
